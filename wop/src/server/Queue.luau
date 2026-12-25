--!strict
-- Поиск соперника: 8 секунд ждём живого, потом запись живого игрока, потом бот. Здесь же вызов друга, приглашение по ссылке и «Отбить».
-- Ссылка-приглашение: LaunchData = "duel=<UserId пригласившего>". Больше ничего в ней не принимаем: ссылку можно подделать.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Ladder = require("@game/ReplicatedStorage/Shared/data/Story")
local Pace = require("@game/ReplicatedStorage/Shared/core/Pace")

local Actions = require("./Actions")
local Bout = require("./Bout")
local Capture = require("./Capture")
local Filter = require("./Filter")
local Ghosts = require("./Ghosts")
local Match = require("./Match")
local Moves = require("./Moves")
local Night = require("./Night")
local Seat = require("./Seat")
local Store = require("./Store")
local Travel = require("./Travel")

local Queue = {}
Queue.NEAR = { fights = 10, rung = 3, gen = 2 } -- первые пять боёв новичка (Pace.FROM): живой соперник не опытнее стольких боёв, ступени и поколения рядом
local ASK, CALL = 20, 10 -- секунд на ответ вызову; на ответ тому, кто пришёл по ссылке
local line: { { player: Player, at: number, hold: number? } } = {} -- hold: к нему едут, ждём до этого времени
local asked: { [Player]: { [Player]: number } } = {} -- кого зовут → кто → до какого времени
local links: { [Player]: number } = {}
local calls: { [Player]: { host: Player, yes: boolean? } } = {} -- гость по ссылке → кого зовёт и что тот ответил
local guests: { [Player]: number } = {} -- приехал с другого сервера → к кому

local function now(): number
	return workspace:GetServerTimeNow()
end
local function out(player: Player)
	for i, x in line do
		if x.player == player then
			table.remove(line, i)
			task.spawn(Travel.drop, player.UserId)
			local seat = Seat.of(player)
			if seat and seat.busy == "queue" then
				Seat.busy(player, nil)
			end
			return
		end
	end
end

function Queue.me(player: Player): Match.Who
	local p = Store.get(player) :: Store.Profile
	return { player = player, nick = Seat.nick(player), ai = p.ai or "gpd" }
end
-- Ум бота и записи: растёт с опытом игрока; с 0,4 запоминает его привычки.
function Queue.skill(level: number): number
	return 0.05 + level * 0.45
end
-- Бот для тренировки: соперник с лестницы, честно помечен. level 0…1; most — дальше этой ступени не берём
function Queue.bot(lang: string, level: number, most: number?): Match.Who
	local high = math.min(math.clamp(math.floor(level * 40) + 6, 6, 48), math.max(1, most or 48))
	local r = Ladder.rungs[math.random(math.min(math.clamp(math.floor(level * 40), 1, 42), high), high)]
	local prompts = {}
	for i, p in r.prompts do
		prompts[i] = p[if lang == "ru" then 1 else 2]
	end
	return { nick = r.nick, ai = r.ai, bot = true, prompts = prompts, skill = Queue.skill(level) }
end
-- с опытом боты умнеют, но не до предела
local function level(player: Player): number
	local p = Store.get(player)
	return if p then math.clamp(p.fights / 30, 0, 1) else 0
end
-- в первые бои соперник — из тех, до кого игрок уже дошёл по лестнице (ум ограничивает Match.begin)
local function most(player: Player): number?
	local p = Store.get(player)
	return if p and p.fights < Pace.FROM then p.rung + 1 else nil
end
-- самый неопытный решает, какие кнопки открыты обоим
function Queue.teach(players: { Player }): { [string]: boolean }?
	local least = 99
	for _, player in players do
		local p = Store.get(player)
		least = math.min(least, if p then p.fights else 0)
	end
	return Bout.teach(if #players > 1 then math.max(if least == 0 then 1 else 2, least) else least) -- гость друга в первом бою: без «Обойди» и джейлбрейков
end

function Queue.duel(a: Player, b: Player?, foe: Match.Who?, kind: string, over: ((d: any, i: number, won: boolean) -> any)?): Match.Live?
	local seat = Seat.of(a)
	if not seat then
		return nil
	end
	local both = if b then { a, b } else { a }
	local first = false -- пришёл по ссылке в первый раз: один раунд
	for _, player in both do
		local p = Store.get(player)
		first = first or p ~= nil and p.fights == 0
	end
	if foe then
		foe.skill = Queue.skill(level(a))
	end
	return Match.begin({
		kind = kind, place = if kind == "duel" then 0 else nil, jail = Night.shared(both), teach = Queue.teach(both),
		over = over, best = if first then 1 else 2,
		sides = { Queue.me(a), if b then Queue.me(b) else foe or Queue.bot(seat.lang, level(a), most(a)) },
	})
end

-- Ровня ли они. Опытным годится любой, новичку — только близкий по силе: иначе его ждёт бот.
function Queue.near(a: Store.Profile, b: Store.Profile): boolean
	if math.min(a.fights, b.fights) >= Pace.FROM then
		return true
	end
	local N = Queue.NEAR
	return math.max(a.fights, b.fights) <= N.fights and math.abs(a.rung - b.rung) <= N.rung and math.abs(a.gen - b.gen) <= N.gen
end
-- первый в очереди, кто ровня ждущему one
local function mate(one: { player: Player }): number?
	local p = Store.get(one.player)
	for i, x in line do
		local q = if x ~= one then Store.get(x.player) else nil
		if p and q and Queue.near(p, q) then
			return i
		end
	end
	return nil
end

function Queue.enter(player: Player)
	local seat, p = Seat.of(player), Store.get(player)
	if not seat or not p or not p.ai or seat.busy then
		return
	elseif p.fights == 0 then
		Seat.toast(player, "Сначала проведи первый бой на базе.")
		return
	end
	local at = now()
	table.insert(line, { player = player, at = at })
	Seat.busy(player, "queue")
	if #line == 1 and p.fights >= Pace.FROM then -- новичка на чужой сервер не зовём: там не проверить, ровня ли он
		task.spawn(Travel.post, player, at)
	end
end

-- Пригласивший здесь и свободен: зовём его самого. true — согласился и всё ещё свободен.
local function call(player: Player, host: Player): boolean
	local x: { host: Player, yes: boolean? } = { host = host }
	calls[player] = x
	local list = asked[host] or {}
	asked[host] = list
	local till = now() + CALL
	list[player] = till
	local p = Store.get(player)
	Seat.tell(host, "offer", { kind = "challenge", user = player.UserId, nick = Seat.nick(player), ai = if p then p.ai else nil, till = till, link = true })
	Seat.toast(player, "Зовём {nick}. Ждём ответа 10 секунд.", { nick = Seat.nick(host) })
	while x.yes == nil and now() < till and Seat.of(player) and Seat.of(host) do
		task.wait(0.1)
	end
	calls[player] = nil
	list[player] = nil :: any
	local seat = Seat.of(host)
	return x.yes == true and seat ~= nil and (not seat.busy or seat.busy == "queue")
end

-- Приглашение: дерёмся с другом, если он здесь и ответил, иначе с его записью. true — бой начался.
function Queue.invited(player: Player): boolean
	local id, p, seat = links[player], Store.get(player), Seat.of(player)
	if not id or not p or not p.ai or not seat or seat.busy then
		return false
	end
	links[player] = nil
	Seat.busy(player, "friend")
	local host = Seat.user(id)
	local hp = if host then Store.get(host.player) else nil
	if host and host.ready and hp and hp.ai and hp.fights > 0 and (not host.busy or host.busy == "queue") then
		local yes = call(player, host.player)
		if Seat.of(player) ~= seat then
			return true
		elseif yes then
			out(host.player)
			Seat.busy(player, nil)
			Seat.did(player, "friend")
			Seat.did(host.player, "friend")
			return Queue.duel(host.player, player, nil, "friend") ~= nil
		end
		Seat.toast(player, "{nick} не смог. Дерёшься с его записью.", { nick = Seat.nick(host.player) })
	end
	local busy = host ~= nil and host.busy ~= nil and host.busy ~= "queue"
	local foe = Ghosts.of(player, id)
	if Seat.of(player) ~= seat then
		return true
	end
	Seat.busy(player, nil)
	if not foe then
		return false
	end
	host = Seat.user(id)
	if host then
		Seat.toast(host.player, "{nick} пришёл по твоей ссылке и дерётся с твоим бойцом.", { nick = Seat.nick(player) })
	end
	return Queue.duel(player, nil, foe :: any, "friend", function()
		local here = Seat.user(id)
		local x = if here then Store.get(here.player) else nil
		if busy and here and x then -- друг был занят: теперь можно позвать его самого
			Seat.tell(player, "offer", { kind = "live", user = id, nick = Seat.nick(here.player), ai = x.ai, till = now() + 60 })
		end
		return nil
	end) ~= nil
end

local function challenge(c: Actions.Ctx, id: any)
	local foe = if type(id) == "number" then Seat.user(id) else nil
	local p = if foe then Store.get(foe.player) else nil
	if not foe or not p or foe.player == c.player or not c.p.ai or c.seat.busy and c.seat.busy ~= "queue" then
		return
	elseif not foe.ready or not p.ai or foe.busy and foe.busy ~= "queue" then
		Seat.toast(c.player, "{nick} сейчас занят. Позови чуть позже.", { nick = Seat.nick(foe.player) })
		return
	end
	if c.p.fights == 0 or p.fights == 0 then -- первый бой у каждого свой: там учат кнопкам
		Seat.toast(c.player, if c.p.fights == 0 then "Сначала проведи первый бой на базе." else "{nick} ещё не провёл первый бой.", { nick = Seat.nick(foe.player) })
		return
	end
	local mine = asked[c.player]
	if mine and (mine[foe.player] or 0) > now() then -- он уже звал: значит, согласие
		Queue.accept(c.player, foe.player)
		return
	end
	local list = asked[foe.player] or {}
	asked[foe.player] = list
	if (list[c.player] or 0) > now() then
		return
	end
	list[c.player] = now() + ASK
	Seat.tell(foe.player, "offer", { kind = "challenge", user = c.player.UserId, nick = Seat.nick(c.player), ai = c.p.ai, till = now() + ASK })
	Seat.toast(c.player, "Вызов отправлен: {nick}", { nick = Seat.nick(foe.player) })
end
function Queue.accept(player: Player, from: Player)
	local list = asked[player]
	if not list or (list[from] or 0) < now() then
		return
	end
	if calls[from] and calls[from].host == player then
		calls[from].yes = true
		return
	end
	list[from] = nil
	local a, b = Seat.of(from), Seat.of(player)
	if not a or not b or a.busy and a.busy ~= "queue" or b.busy and b.busy ~= "queue" then
		return
	end
	out(from)
	out(player)
	Queue.duel(from, player, nil, "friend")
	Seat.did(from, "friend")
	Seat.did(player, "friend")
end

-- Отбить своего: бой с записью того, кто его держит.
local function revenge(c: Actions.Ctx)
	local g = c.p.grudge
	if not g or c.seat.busy or g.till <= now() then
		return
	end
	Seat.busy(c.player, "revenge")
	local foe = Filter.stored(c.player, g.foe) -- ждёт фильтр
	if Seat.of(c.player) ~= c.seat then
		return
	end
	Seat.busy(c.player, nil)
	Match.begin({
		kind = "revenge", best = 1, jail = Night.shared({ c.player }), teach = Queue.teach({ c.player }),
		sides = { Queue.me(c.player), { nick = g.nick, ai = g.ai, user = c.p.more.grudgeUser, ghost = true, prompts = { foe }, skill = Queue.skill(level(c.player)) } },
		over = function(_, _, won)
			if won then
				Capture.back(c.player)
			end
			return nil
		end,
		again = function() -- отбил — второй раз не отобьёшь; не отбил — пробуй ещё
			local seat, p = Seat.of(c.player), Store.get(c.player)
			if seat and p then
				revenge({ player = c.player, seat = seat, p = p })
			end
		end,
	})
end

function Queue.start()
	Actions.on("queue", function(c, on)
		if on == true then
			Queue.enter(c.player)
		else
			out(c.player)
		end
	end)
	Actions.on("challenge", challenge)
	Actions.on("accept", function(c, id)
		local from = if type(id) == "number" then Seat.user(id) else nil
		if from then
			Queue.accept(c.player, from.player)
		end
	end)
	Actions.on("decline", function(c, id)
		local from = if type(id) == "number" then Seat.user(id) else nil
		local x = if from then calls[from.player] else nil
		if from and x and x.host == c.player then
			x.yes = false
		elseif from and asked[c.player] then
			asked[c.player][from.player] = nil
		end
	end)
	Actions.on("revenge", revenge)
	table.insert(Moves.leaves, function(c)
		out(c.player)
	end)
end

function Queue.join(player: Player)
	local ok, data = pcall(function()
		return player:GetJoinData()
	end)
	local bag: any = if ok and type(data) == "table" then data.TeleportData else nil -- подделать можно, но дальше это лишь «к кому из ждущих»
	local from = if type(bag) == "table" then bag.duel else nil
	if type(from) == "number" and Config.travel then
		guests[player] = from
	end
	local text = if ok and type(data) == "table" then data.LaunchData else nil
	local id = if type(text) == "string" then tonumber((text :: string):match("^duel=(%d+)$")) else nil
	if id and id ~= player.UserId then
		links[player] = id
	end
end
function Queue.leave(player: Player)
	out(player)
	asked[player], links[player], guests[player] = nil, nil, nil
	for _, list in asked do
		list[player] = nil
	end
end

function Queue.step(t: number)
	for player in links do
		local seat = Seat.of(player)
		if seat and seat.ready then
			task.spawn(Queue.invited, player)
		end
	end
	for player, id in guests do -- приехал к тому, кто ждёт; уже не ждёт — в общую очередь
		local seat, host = Seat.of(player), Seat.user(id)
		if seat and seat.ready then
			guests[player] = nil
			if not seat.busy and host and host.busy == "queue" then
				out(host.player)
				Queue.duel(host.player, player, nil, "duel")
			else
				Queue.enter(player)
			end
		end
	end
	for i = #line, 1, -1 do -- ушёл или занялся другим
		local seat = Seat.of(line[i].player)
		if not seat or seat.busy ~= "queue" then
			table.remove(line, i)
		end
	end
	local i = 1
	while i < #line do -- кто раньше встал, тот раньше и дерётся
		local a = line[i]
		local k = mate(a)
		if k then
			local b = table.remove(line, k) :: any
			table.remove(line, table.find(line, a))
			task.spawn(Travel.drop, a.player.UserId)
			task.spawn(Travel.drop, b.player.UserId)
			Queue.duel(a.player, b.player, nil, "duel")
		else
			i += 1
		end
	end
	for _, one in table.clone(line) do
		local p = Store.get(one.player)
		if not p or not table.find(line, one) or t - one.at < Config.queue or (one.hold or 0) >= t then
			continue
		end
		local new = p.fights < Pace.FROM
		if Travel.on() and not one.hold and not new then
			local how = Travel.seek(one.player, one.at)
			if how == "gone" or not table.find(line, one) then
				continue
			elseif how == "hold" then
				one.hold = now() + Travel.HOLD
				continue
			end
		end
		local ghost = if new then nil else Ghosts.pick(one.player) -- новичку — бот по силе. Ждёт фильтр: за это время мог прийти живой или уйти сам игрок
		local seat = Seat.of(one.player)
		if seat and seat.busy == "queue" and table.find(line, one) and not mate(one) then
			out(one.player)
			Queue.duel(one.player, nil, ghost :: any, "duel")
		end
	end
end

return Queue
