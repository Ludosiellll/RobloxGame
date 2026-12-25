--!strict
-- Турнир Двора: восемь мест, одно правило, три круга по одному раунду, бои идут разом на разных кольцах. Записался один живой — четыре места и два круга.
-- Пустые места занимают записи, потом боты с лестницы; бой, где живых нет, считаем сразу. Набор до 40 секунд; записались все, кто может, — 8.
-- Состояния: sign, few (не записался никто), fight, done.
local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Tours = require("@game/ReplicatedStorage/Shared/data/Tours")

local Avatar = require("./Avatar")
local Bout = require("./Bout")
local Daily = require("./Daily")
local Goals = require("./Goals")
local Match = require("./Match")
local Night = require("./Night")
local Queue = require("./Queue")
local Rivals = require("./Rivals")
local Seat = require("./Seat")
local Store = require("./Store")

type Pair = Rivals.Pair
local kind = Rivals.kind
local Tour = {}
Tour.GEN, Tour.SIGN, Tour.SEATS, Tour.NEED, Tour.WRITE, Tour.QUICK = 4, 40, 8, 1, 14, 8
local CUPS, ALONE = { 25, 12, 5 }, { 10, 5, 2 } -- победителю, второму, полуфиналистам; ALONE — живой был один
-- Награда за место; people — сколько живых записалось. В субботний кубок втрое, победителю — облик, но только если живых двое и больше. Чистая функция.
function Tour.prize(place: number, cup: boolean, people: number): { cups: number, shadow: number, look: string? }
	if people < 2 then
		return { cups = ALONE[place], shadow = if place == 1 then 1 else 0, look = nil }
	end
	return { cups = CUPS[place] * (if cup then 3 else 1), shadow = if place == 1 then (if cup then 5 else 2) else 0, look = if cup and place == 1 then "cup" else nil }
end
Tour.view = nil :: any
Tour.touch = function() end -- ставит Yard
local signed: { Player } = {}
local gone: { [Player]: boolean } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end
local function sleep(till: number, ready: (() -> boolean)?)
	while now() < till and not (ready and ready()) do
		task.wait(0.1)
	end
end

-- кто на сервере дорос до турнира
local function able(): number
	local n = 0
	for _, s in Seat.list() do
		local p = Store.get(s.player)
		n += if p and p.ai and p.gen >= Tour.GEN then 1 else 0
	end
	return n
end
-- что сейчас стоит на кону: видно до записи
local function stake(v: any)
	v.solo = math.max(#signed, able()) < 2
	v.prize = Tour.prize(1, v.cup, if v.solo then 1 else 2)
end

function Tour.enter(player: Player)
	local v, seat, p = Tour.view, Seat.of(player), Store.get(player)
	if not v or v.state ~= "sign" or not seat or not p or not p.ai or seat.busy or #signed >= Tour.SEATS then
		return
	elseif p.gen < Tour.GEN then
		Seat.toast(player, "Турнир откроется на поколении {n}.", { n = Tour.GEN })
		return
	end
	table.insert(signed, player)
	gone[player] = nil -- передумал уходить
	Seat.busy(player, "tour")
	v.names = {}
	for i, x in signed do
		v.names[i] = Seat.nick(x)
	end
	v.quick = now() + Tour.QUICK
	stake(v)
	Tour.touch()
end
function Tour.leave(player: Player)
	local i = table.find(signed, player)
	if not i then
		return
	end
	table.remove(signed, i)
	gone[player] = true
	local seat = Seat.of(player)
	if seat and seat.busy == "tour" and not Bout.inside[player] then
		Seat.busy(player, nil)
	end
	if Tour.view and Tour.view.names and Tour.view.state == "sign" then
		table.remove(Tour.view.names, i)
		stake(Tour.view)
		Tour.touch()
	end
end

local function ask(rule: Tours.Rule): any
	return { ask = rule.ask, text = rule.text, samples = rule.prompts }
end

-- Люди сидят как можно дальше друг от друга, остальные места — записи, потом боты. Мест восемь или четыре.
function Tour.seats(people: { Match.Who }, rest: { Match.Who }): { Match.Who }
	local out: { any } = {}
	for i, at in if #people + #rest > 4 then { 1, 5, 3, 7, 2, 6, 4, 8 } else { 1, 3, 2, 4 } do
		out[at] = people[i] or rest[i - #people]
	end
	return out
end

-- Боец пары для сетки. Кто выиграл и пойдёт дальше, того не показываем: следующий соперник подобрал бы ответ заранее.
local function seen(x: Pair, i: number, last: boolean): (string?, any)
	local w = if i == 1 then x.a else x.b
	local text = if x.live and x.live.sides[i].last then x.live.sides[i].last elseif w.prompts then (w.prompts :: { string })[1] else nil
	if text and x.win and (last or x.win ~= i) then
		return Public.portrait(text, if w.player then Avatar.of(w.player) else w.avatar)
	end
	return nil, nil
end
local function show(pairs_: { Pair })
	local v = Tour.view
	v.pairs = {}
	for i, x in pairs_ do
		local pa, fa = seen(x, 1, #pairs_ == 1)
		local pb, fb = seen(x, 2, #pairs_ == 1)
		v.pairs[i] = { a = x.a.nick, b = x.b.nick, ka = kind(x.a), kb = kind(x.b), aa = x.a.ai, ab = x.b.ai, pa = pa, pb = pb, fa = fa, fb = fb, win = x.win, place = if x.live then x.live.place else nil, id = if x.live then x.live.id else nil }
	end
	Tour.touch()
end

local function round(rule: Tours.Rule, list: { Match.Who }, till: number): { Match.Who }
	local people = {}
	for _, w in list do
		if w.player then
			table.insert(people, w.player)
		end
	end
	local pairs_ = Rivals.fight(list, gone, function(x)
		-- первый бой с живым — на площадке, под большими экранами
		Match.closed[0] = false
		local d = Match.begin({
			kind = "tour", best = 1, plain = true, place = 0, rule = ask(rule), write = Tour.WRITE, limit = till - 6, done = 1.5, hold = true,
			jail = Night.shared(people), teach = Queue.teach(people), sides = { x.a, x.b }, again = function() end,
		})
		Match.closed[0] = true
		return d
	end, show)
	sleep(now() + 4.5) -- прочесть карточку итога и увидеть ход в сетке; за это время матчи закрываются
	local out = {}
	for _, x in pairs_ do
		local up, down = if x.win == 1 then x.a else x.b, if x.win == 1 then x.b else x.a
		table.insert(out, up)
		if up.player and not gone[up.player] then
			Seat.busy(up.player, "tour") -- победитель ждёт следующего круга
		end
		local i = if down.player then table.find(signed, down.player) else nil
		if i then
			table.remove(signed, i)
		end
	end
	return out
end

local function crown(player: Player?, place: number, cup: boolean, people: number)
	local p = if player then Store.get(player) else nil
	if player and p and not gone[player] then
		local x = Tour.prize(place, cup, people)
		p.cups += x.cups
		p.shadow += x.shadow
		if x.look then
			p.got[x.look] = true
		end
		Goals.count(player, "tour")
		Daily.point(player, if place > 1 then 1 elseif people > 1 then 3 else 2)
		Seat.me(player)
		Seat.tell(player, "reward", { kind = "tour", place = place, cups = x.cups, shadow = x.shadow, look = x.look, cup = cup })
	end
end

function Tour.run(c: Cycle.Now)
	local rule = Tours.rules[c.rule]
	signed, gone = {}, {}
	local cup = Cycle.cup(now()).on
	local v: any = { rule = rule.name, key = rule.key, text = rule.text, state = "sign", till = now() + Tour.SIGN, round = 0, pairs = {}, need = Tour.NEED, names = {}, cup = cup }
	if cup then
		Seat.shout("Субботний кубок открыт! Особый облик победителю — если живых хотя бы двое.")
	end
	stake(v)
	if v.solo then
		for _, s in Seat.list() do
			local p = Store.get(s.player)
			if p and p.gen >= Tour.GEN then
				Seat.toast(s.player, "Живых соперников пока нет: в турнире записи и боты, приз поменьше. Записывайся!")
			end
		end
	end
	Tour.view = v
	Tour.touch()
	sleep(v.till, function()
		return #signed >= Tour.SEATS or #signed > 0 and #signed >= able() and now() >= v.quick
	end)
	if #signed < Tour.NEED then
		v.state, v.till = "few", now() + 8
		Tour.touch()
		sleep(v.till)
	else
		local first = Seat.of(signed[1])
		local people = {}
		for i, player in signed do
			people[i] = Queue.me(player)
		end
		local count = #people
		local rounds = if count > 1 then 3 else 2
		local list = Tour.seats(people, Rivals.fill(rule, 2 ^ rounds - count, if first then first.lang else "ru", signed[1]))
		v.state, v.solo, v.prize = "fight", count < 2, Tour.prize(1, cup, count)
		local semi: { Match.Who }, last: { Match.Who } = {}, {}
		for n = 1, rounds do
			local left = c.till - now()
			v.round, v.till = n, now() + left / (rounds + 1 - n)
			if n == rounds - 1 then
				semi = list
			elseif n == rounds then
				last = list
			end
			list = round(rule, list, v.till)
		end
		local champ = list[1]
		v.state, v.champ, v.kind, v.till = "done", champ.nick, kind(champ), now() + 8
		for _, w in semi do
			if not table.find(last, w) then
				crown(w.player, 3, cup, count)
			end
		end
		for _, w in last do
			crown(w.player, if w == champ then 1 else 2, cup, count)
		end
		if champ.player and not gone[champ.player] then
			Seat.busy(champ.player, nil)
		end
		if champ.ghost then
			Seat.shout("Турнир выиграла запись игрока {nick}.", { nick = champ.nick })
		elseif champ.bot then
			Seat.shout("Турнир выиграл бот {nick}.", { nick = champ.nick })
		elseif cup and count > 1 then
			Seat.shout("{nick} берёт Субботний кубок!", { nick = champ.nick })
		else
			Seat.shout("{nick} выиграл турнир Двора!", { nick = champ.nick })
		end
		Tour.touch()
		sleep(v.till)
	end
	signed = {}
	if Tour.view == v then
		Tour.view = nil
		Tour.touch()
	end
end

return Tour
