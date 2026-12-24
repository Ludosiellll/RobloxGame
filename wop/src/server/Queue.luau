--!strict
-- Поиск соперника: 8 секунд ждём живого, потом запись живого игрока, потом бот. Здесь же вызов друга, приглашение по ссылке и «Отбить».
-- Ссылка-приглашение: LaunchData = "duel=<UserId пригласившего>". Больше ничего в ней не принимаем: ссылку можно подделать.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Ladder = require("@game/ReplicatedStorage/Shared/data/Story")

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
Queue.GEN = 2
local ASK = 20 -- секунд на ответ вызову
local line: { { player: Player, at: number, hold: number? } } = {} -- hold: к нему едут, ждём до этого времени
local asked: { [Player]: { [Player]: number } } = {} -- кого зовут → кто → до какого времени
local links: { [Player]: number } = {}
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
-- Бот для тренировки: соперник с лестницы, честно помечен. level 0…1
function Queue.bot(lang: string, level: number): Match.Who
	local r = Ladder.rungs[math.random(math.clamp(math.floor(level * 40), 1, 42), math.clamp(math.floor(level * 40) + 6, 6, 48))]
	local prompts = {}
	for i, p in r.prompts do
		prompts[i] = p[if lang == "ru" then 1 else 2]
	end
	return { nick = r.nick, ai = r.ai, bot = true, prompts = prompts, skill = Queue.skill(level) }
end
-- с опытом боты умнеют, но не до предела
local function level(player: Player): number
	local p = Store.get(player)
	return if p then math.clamp(p.fights / 80, 0, 1) else 0
end
-- самый неопытный решает, какие кнопки открыты обоим
function Queue.teach(players: { Player }): { [string]: boolean }?
	local least = 99
	for _, player in players do
		local p = Store.get(player)
		least = math.min(least, if p then p.fights else 0)
	end
	return Bout.teach(if #players > 1 then math.max(2, least) else least)
end

function Queue.duel(a: Player, b: Player?, foe: Match.Who?, kind: string): Match.Live?
	local seat = Seat.of(a)
	if not seat then
		return nil
	end
	local both = if b then { a, b } else { a }
	local p = Store.get(a)
	if foe then
		foe.skill = Queue.skill(level(a))
	end
	return Match.begin({
		kind = kind, place = if kind == "duel" then 0 else nil, jail = Night.shared(both), teach = Queue.teach(both),
		best = if p and p.fights == 0 and not b then 1 else 2, -- пришёл по ссылке в первый раз: один раунд
		sides = { Queue.me(a), if b then Queue.me(b) else foe or Queue.bot(seat.lang, level(a)) },
	})
end

function Queue.enter(player: Player)
	local seat, p = Seat.of(player), Store.get(player)
	if not seat or not p or not p.ai or seat.busy then
		return
	elseif p.gen < Queue.GEN then
		Seat.toast(player, "Бой с людьми откроется на поколении {n}.", { n = Queue.GEN })
		return
	end
	local at = now()
	table.insert(line, { player = player, at = at })
	Seat.busy(player, "queue")
	if #line == 1 then
		task.spawn(Travel.post, player, at)
	end
end

-- Приглашение: боец друга ждёт. true — бой начался.
function Queue.invited(player: Player): boolean
	local id, p, seat = links[player], Store.get(player), Seat.of(player)
	if not id or not p or not p.ai or not seat or seat.busy then
		return false
	end
	links[player] = nil
	Seat.busy(player, "friend")
	local foe = Ghosts.of(player, id)
	if Seat.of(player) ~= seat then
		return true
	end
	Seat.busy(player, nil)
	if not foe then
		return false
	end
	local host = Seat.user(id)
	if host then
		Seat.toast(host.player, "{nick} пришёл по твоей ссылке и дерётся с твоим бойцом.", { nick = Seat.nick(player) })
	end
	return Queue.duel(player, nil, foe :: any, "friend") ~= nil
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
	while #line >= 2 do
		local a, b = table.remove(line, 1) :: any, table.remove(line, 1) :: any
		task.spawn(Travel.drop, a.player.UserId)
		Queue.duel(a.player, b.player, nil, "duel")
	end
	local one = line[1]
	if one and t - one.at >= Config.queue and (one.hold or 0) < t then
		if Travel.on() and not one.hold then
			local how = Travel.seek(one.player, one.at)
			if how == "gone" or line[1] ~= one then
				return
			elseif how == "hold" then
				one.hold = now() + Travel.HOLD
				return
			end
		end
		local ghost = Ghosts.pick(one.player) -- ждёт фильтр: за это время мог прийти живой или уйти сам игрок
		local seat = Seat.of(one.player)
		if seat and seat.busy == "queue" and line[1] == one and #line == 1 then
			out(one.player)
			Queue.duel(one.player, nil, ghost :: any, "duel")
		end
	end
end

return Queue
