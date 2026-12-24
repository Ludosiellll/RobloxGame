--!strict
-- Подарок дня, коды, выбор ИИ, война ИИ и таблица недели. Хранилище молчит — игра живёт, очки ждут в памяти.
local Players = game:GetService("Players")

local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Net = require("@game/ReplicatedStorage/Shared/Net")

local Actions = require("./Actions")
local Base = require("./Base")
local Codes = require("./Codes")
local Log = require("./Log")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

type Profile = Store.Profile
local Daily = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

--------------------------------------------------------------------------- подарок и коды

local function gift(c: Actions.Ctx)
	local p, t = c.p, now()
	if t < p.daily.gift then
		return
	end
	local last = p.daily.gift - Economy.giftEvery
	p.daily.streak = if p.daily.gift > 0 and t - last < Economy.giftLost then p.daily.streak + 1 else 1
	p.daily.gift = math.floor(t + Economy.giftEvery)
	local k = (if Shop.has(c.player, "plus") then 2 else 1) * (if Base.perk(p, "lucky") then 1.5 else 1)
	local got = Base.pay(c.player, Economy.gift(p.daily.streak, Base.sum(c.player).rate) * k, "gift")
	local shadow = if p.daily.streak % 7 == 0 then 3 else 0
	p.shadow += shadow
	Seat.tell(c.player, "reward", { kind = "daily", tokens = got, shadow = shadow, streak = p.daily.streak })
	Log.event(c.player, "daily_gift", p.daily.streak)
	Seat.did(c.player, "gift")
	Seat.me(c.player)
end

local function lasts(till: string): boolean
	return os.date("!%Y-%m-%d", math.floor(now())) <= till
end
local tries: { [Player]: { n: number, at: number } } = {}
local function code(c: Actions.Ctx, raw: any)
	if type(raw) ~= "string" or #raw > 40 then
		return
	end
	local t = now()
	local try = tries[c.player]
	if not try or t - try.at > 60 then
		try = { n = 0, at = t }
		tries[c.player] = try
	end
	try.n += 1
	local key = ((raw :: string):gsub("%s", "")):upper()
	local x = if try.n <= 8 then Codes[key] else nil
	if try.n > 8 then
		Seat.toast(c.player, "Слишком много попыток, подожди минуту.")
	elseif not x then
		Seat.toast(c.player, "Такого кода нет.")
	elseif table.find(c.p.codes, key) then
		Seat.toast(c.player, "Этот код ты уже вводил.")
	elseif not lasts(x.till) then
		Seat.toast(c.player, "Этот код закончился.")
	else
		table.insert(c.p.codes, key)
		c.p.shadow += x.shadow or 0
		Base.give(c.player, x.tokens or 0, "code")
		Seat.tell(c.player, "reward", { kind = "code", tokens = x.tokens or 0, shadow = x.shadow or 0 })
		Seat.me(c.player)
	end
end

-------------------------------------------------------------------- война ИИ и таблица недели

local week = 0
local pending: { [string]: number } = {} -- очки ИИ, которых ещё нет в хранилище
local changed: { [number]: number } = {} -- игрок → очки недели
local board: any = { week = 0, till = 0, war = {}, top = {}, last = nil }
local names: { [number]: string } = {}

local function crown(p: Profile): boolean
	if board.last and p.ai == board.last and p.warred == week - 1 and not p.got.war then
		p.got.war = true
		return true
	end
	return false
end

local function read(store: OrderedDataStore?, most: number): { { key: string, value: number } }?
	if not store then
		return nil
	end
	local ok, page = pcall(function(): any
		return store:GetSortedAsync(false, most):GetCurrentPage()
	end)
	return if ok then page else nil
end
local function name(id: number): string
	local here = Players:GetPlayerByUserId(id)
	if here then
		names[id] = Seat.nick(here)
	elseif not names[id] then
		local ok, nick = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "?"
		end
		names[id] = nick
	end
	return names[id]
end

local function sync()
	local at = week
	local war, top = Store.sorted(`WoP_war_{at}`), Store.sorted(`WoP_week_{at}`)
	if war then
		local send = pending
		pending = {}
		for ai, n in send do
			local ok = pcall(function()
				war:IncrementAsync(ai, n)
			end)
			if not ok then
				pending[ai] = (pending[ai] or 0) + n
			end
		end
	end
	if top then
		local send = changed
		changed = {}
		for id, points in send do
			local ok = pcall(function()
				top:SetAsync(tostring(id), points)
			end)
			if not ok then
				changed[id] = math.max(changed[id] or 0, points)
			end
		end
	end
	if not board.last then
		local old = read(Store.sorted(`WoP_war_{at - 1}`), 1)
		if old and old[1] then
			board.last = old[1].key
			for _, s in Seat.list() do
				local p = Store.get(s.player)
				if p and crown(p) then
					Seat.me(s.player)
				end
			end
		end
	end
	local sums, best = read(war, 5), read(top, 20)
	if at ~= week then
		return -- неделя сменилась, пока ждали
	end
	if sums then
		board.war = {}
		for _, x in sums do
			board.war[x.key] = x.value
		end
	end
	if best then
		local list = {}
		for _, x in best do
			local id = tonumber(x.key) or 0
			table.insert(list, { user = id, nick = name(id), points = x.value })
		end
		board.top = list
	end
	Net.get("World"):FireAllClients("week", board)
end

local function turn(t: number)
	week = Economy.week(t)
	pending, changed = {}, {} -- не успело записаться в прошлую — не путаем с новой
	board = { week = week, till = Economy.weekEnd(t), war = {}, top = {}, last = nil }
end

local function fresh(p: Profile)
	if p.week ~= week then
		p.week, p.points = week, 0
	end
end

-- Очки недели: игроку в таблицу и его ИИ в войну.
function Daily.point(player: Player, n: number)
	local p = Store.get(player)
	if p and p.ai and n > 0 then
		fresh(p)
		crown(p)
		p.points += n
		p.warred = week
		changed[player.UserId] = p.points
		pending[p.ai] = (pending[p.ai] or 0) + n
		board.war[p.ai] = (board.war[p.ai] or 0) + n
		Seat.me(player)
	end
end

local function pick(c: Actions.Ctx, ai: any)
	local p = c.p
	if type(ai) ~= "string" or not table.find(Factions.list, ai) or ai == p.ai or c.seat.busy then
		return
	elseif p.ai and p.aiWeek == week then
		Seat.toast(c.player, "Сменить ИИ можно раз в неделю.")
		return
	end
	if not p.ai then
		Log.funnel(c.player, 2)
	else
		p.aiWeek = week -- первый выбор не считается: можно сразу передумать
	end
	p.ai = ai
	Log.event(c.player, `pick_{ai}`)
	Seat.me(c.player)
end

------------------------------------------------------------------------------ жизнь модуля

function Daily.start()
	turn(now())
	game:BindToClose(sync) -- очки последней минуты
	Actions.on("gift", gift)
	Actions.on("code", code)
	Actions.on("pick", pick)
	Seat.view(function(_, p, me)
		me.daily = { done = p.daily.day == Economy.day(now()), streak = p.daily.streak, gift = p.daily.gift }
	end)
end
function Daily.join(player: Player, _seat: Seat.Seat, p: Profile)
	fresh(p)
	crown(p)
	Net.get("World"):FireClient(player, "week", board)
end
function Daily.leave(player: Player)
	tries[player] = nil
end

local nextSync = 0
function Daily.step(t: number)
	if Economy.week(t) ~= week then
		turn(t)
		for _, s in Seat.list() do
			local p = Store.get(s.player)
			if p then
				fresh(p)
				Seat.me(s.player)
			end
		end
	end
	if t >= nextSync then
		nextSync = t + 75
		sync()
	end
end

return Daily
