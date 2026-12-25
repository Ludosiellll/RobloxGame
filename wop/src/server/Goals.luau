--!strict
-- Итог боя одним вызовом, альбом с охраной и восемь дел первого дня.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")

local Actions = require("./Actions")
local Base = require("./Base")
local Daily = require("./Daily")
local Log = require("./Log")
local Marks = require("./Marks")
local Offers = require("./Offers")
local Season = require("@game/ReplicatedStorage/Shared/core/Season")
local Seasons = require("./Seasons")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")
local Weekly = require("./Weekly")
local Words = require("./Words")

export type Over = { kind: string, win: boolean, prompt: string, ai: string?, human: boolean?, ghost: boolean?, foe: number?, rung: number? }

local Goals = {}
local LIST = {
	{ key = "win", text = "Выиграй первый бой", pay = 60 },
	{ key = "card", text = "Поставь первое железо", pay = 40 },
	{ key = "train", text = "Доучи ИИ до второго поколения", pay = 60 },
	{ key = "collect", text = "Забери токены из копилки", pay = 40 },
	{ key = "chore", text = "Почини что-нибудь на базе", pay = 60 },
	{ key = "duel", text = "Сразись на большой площадке", pay = 100 },
	{ key = "floor", text = "Построй второй этаж", pay = 100 },
	{ key = "night", text = "Оставь ИИ учиться на ночь", pay = 150 },
}

Goals.count = Seat.did

local function done(player: Player, key: string)
	local p = Store.get(player)
	if not p or p.goals[key] then
		return
	end
	for _, g in LIST do
		if g.key == key then
			p.goals[key] = 1
			local got = Base.pay(player, g.pay, "goal")
			Seat.tell(player, "reward", { kind = "goal", key = key, text = g.text, tokens = got })
			Log.event(player, `goal_{key}`)
			Seat.me(player)
		end
	end
end

------------------------------------------------------------------------------ альбом

local function room(player: Player): number
	return if Shop.has(player, "album") or not Shop.knows(player, "album") then Config.albumPlus else Config.album
end

-- Боец попал в альбом: новый — наверх, старый прибавил бой. Охрану не вытесняем.
local function remember(player: Player, p: Store.Profile, r: Over)
	local page: Store.Page = { p = r.prompt, n = 0, w = 0, ai = r.ai or p.ai or "gpd" }
	for i, a in p.album do
		if a.p == r.prompt then
			page = table.remove(p.album, i) :: Store.Page
			break
		end
	end
	page.n += 1
	page.w += if r.win then 1 else 0
	table.insert(p.album, 1, page)
	local i = #p.album
	while #p.album > room(player) and i > 1 do
		if not table.find(p.guards, p.album[i].p) then
			table.remove(p.album, i)
		end
		i -= 1
	end
end

-- Поставить бойца из альбома на охрану или снять. Мест одно, с «Большим альбомом» три, веха добавляет ещё одно.
local function guard(c: Actions.Ctx, index: any)
	local page = if type(index) == "number" then c.p.album[index] else nil
	if not page then
		return
	end
	local at = table.find(c.p.guards, page.p)
	if at then
		table.remove(c.p.guards, at)
	else
		table.insert(c.p.guards, page.p)
		local most = (if Shop.has(c.player, "album") or not Shop.knows(c.player, "album") then 3 else 1) + (if Marks.has(c.player, "guard") then 1 else 0)
		while #c.p.guards > most do
			table.remove(c.p.guards, 1)
		end
	end
	Seat.me(c.player)
end

--------------------------------------------------------------------------- итог боя

-- Звать один раз на игрока в конце матча. Вернёт, сколько токенов он получил.
function Goals.fought(player: Player, r: Over): number
	local p = Store.get(player)
	if not p then
		return 0
	end
	local pay = Economy.fight(r.kind, r.win, r.rung or p.rung, Base.sum(player).rate)
	if r.kind == "story" and Base.perk(p, "climber") then
		pay *= 1.25
	end
	pay *= 1 + Economy.rooms(p.rooms, "fight")
	local counted = r.human == true
	local points = (if counted then Season.human else Season.bot)[if r.win then 1 else 2]
	if r.foe then -- друг другу подыгрывать весь день невыгодно
		local today, foe = Economy.day(workspace:GetServerTimeNow()), tostring(r.foe)
		if p.foes.day ~= today then
			p.foes = { day = today, n = {} }
		end
		p.foes.n[foe] = (p.foes.n[foe] or 0) + 1
		if p.foes.n[foe] > Economy.sameLimit then
			pay *= Economy.samePay
			counted, points = false, 0
		end
	end
	p.fights += 1
	p.wins += if r.win then 1 else 0
	p.more.fell = if r.win then nil else true -- новичку после поражения соперник слабее (core/First)
	if p.fights == 1 then
		Log.funnel(player, 4)
	end
	if r.human then
		Log.funnel(player, 8)
	end
	Log.event(player, `fight_{r.kind}`, if r.win then 1 else 0)
	remember(player, p, r)
	for _, key in Words.add(p, Words.keys(r.prompt), (if r.win then 2 else 1) * (if Base.perk(p, "scholar") then 2 else 1)) do
		Seat.tell(player, "reward", { kind = "star", word = key, stars = Economy.stars(p.words[key]) })
	end
	if r.win then
		Weekly.won(player, p, r.prompt)
	end
	if counted then
		Daily.point(player, if r.win then 3 else 1)
	elseif r.ghost and r.win then -- живых рядом нет: победа над записью тоже идёт в войну ИИ
		Daily.point(player, 1)
	end
	Seasons.add(player, points)
	if r.win then
		Seat.did(player, "win")
	end
	if r.kind == "duel" then
		Seat.did(player, "duel")
	end
	Seat.me(player)
	return Base.pay(player, pay, "fight")
end

function Goals.start()
	Actions.on("guard", guard)
	Actions.on("step", function(c, n)
		if type(n) == "number" and n == math.floor(n) and n > c.p.step and n <= 60 then
			c.p.step = n
			Seat.me(c.player)
		end
	end)
	Seat.onDid(done)
	Seat.view(function(_, p, me)
		local list, left = {}, 0
		for _, g in LIST do
			local ok = p.goals[g.key] ~= nil
			left += if ok then 0 else 1
			table.insert(list, { key = g.key, text = g.text, pay = g.pay, done = ok })
		end
		me.goals = if left > 0 then list else nil
		me.guards = {}
		for _, prompt in p.guards do
			for i, page in p.album do
				if page.p == prompt then
					table.insert(me.guards, i)
				end
			end
		end
		me.guard = me.guards[1]
	end)
end

function Goals.join(player: Player, _seat: Seat.Seat, p: Store.Profile)
	if p.fights == 0 and not p.ai then
		Log.funnel(player, 1)
	end
end

-- Набор новичка: одно предложение за всё время, после второй победы и трёх боёв, когда человек уже вернулся на базу.
function Goals.step(_: number)
	for _, seat in Seat.list() do
		local p = Store.get(seat.player)
		local price = if p and p.wins >= 2 and not p.goals.offer and not seat.busy and Offers.can(p) then Shop.price(seat.player, p, "starter") else nil
		if p and price then
			p.goals.offer = 1
			Offers.mark(p, "starter")
			Seat.tell(seat.player, "offer", { kind = "starter", key = "starter", price = price })
			Log.event(seat.player, "starter_offer")
		end
	end
end

return Goals
