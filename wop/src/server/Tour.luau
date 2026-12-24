--!strict
-- Турнир Двора: восемь мест, одно правило, три круга по одному раунду, бои идут разом на разных кольцах. Набор 40 секунд, нужны хотя бы двое живых.
-- Пустые места занимают записи и боты; бой, где живых нет, считаем сразу. Состояния: sign, few (не набралось), fight, done.
local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Tours = require("@game/ReplicatedStorage/Shared/data/Tours")
local Ladder = require("@game/ReplicatedStorage/Shared/data/Story")

local Bout = require("./Bout")
local Ghosts = require("./Ghosts")
local Goals = require("./Goals")
local Match = require("./Match")
local Night = require("./Night")
local Queue = require("./Queue")
local Seat = require("./Seat")
local Store = require("./Store")

type Pair = { a: Match.Who, b: Match.Who, live: Match.Live?, win: number? }
local Tour = {}
Tour.GEN, Tour.SIGN, Tour.SEATS, Tour.NEED, Tour.WRITE = 4, 40, 8, 2, 14
local CUPS = { 25, 12, 5 } -- победителю, второму, полуфиналистам
-- Награда за место. В субботний кубок втрое, победителю — облик. Чистая функция.
function Tour.prize(place: number, cup: boolean): { cups: number, shadow: number, look: string? }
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

function Tour.enter(player: Player)
	local v, seat, p = Tour.view, Seat.of(player), Store.get(player)
	if not v or v.state ~= "sign" or not seat or not p or not p.ai or seat.busy or #signed >= Tour.SEATS then
		return
	elseif p.gen < Tour.GEN then
		Seat.toast(player, "Турнир откроется на поколении {n}.", { n = Tour.GEN })
		return
	end
	table.insert(signed, player)
	Seat.busy(player, "tour")
	v.names = {}
	for i, x in signed do
		v.names[i] = Seat.nick(x)
	end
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
		Tour.touch()
	end
end

local function ask(rule: Tours.Rule): any
	return { ask = rule.ask, text = rule.text, samples = rule.prompts }
end

-- Люди сидят как можно дальше друг от друга, остальные места — записи, потом боты.
function Tour.seats(people: { Match.Who }, rest: { Match.Who }): { Match.Who }
	local out: { any } = {}
	for i, at in { 1, 5, 3, 7, 2, 6, 4, 8 } do
		out[at] = people[i] or rest[i - #people]
	end
	return out
end
local function fill(rule: Tours.Rule, n: number, lang: string): { Match.Who }
	local out: { Match.Who } = {}
	local function fits(prompt: string): boolean
		return Ask.fits(rule.ask, prompt)
	end
	while #out < n // 2 and signed[1] do
		local g = Ghosts.pick(signed[1], fits)
		if not g then
			break
		end
		g.prompts = { g.prompts[1] }
		table.insert(out, g :: any)
	end
	local nicks = Cycle.some(math.random(1, 1e6), n, #Ladder.rungs)
	local prompts = Cycle.some(math.random(1, 1e6), n, #rule.prompts)
	while #out < n do
		local i = #out + 1
		local r = Ladder.rungs[nicks[i]]
		table.insert(out, { nick = r.nick, ai = r.ai, bot = true, prompts = { rule.prompts[prompts[i]][if lang == "ru" then 1 else 2] }, skill = 0.2 + math.random() * 0.3 })
	end
	return out
end

-- бой без живых: считаем сразу, показывать некому
function Tour.quick(a: Match.Who, b: Match.Who): number
	local function recipe(w: Match.Who): any
		return Recipe.new((w.prompts :: { string })[1], { ai = w.ai, nick = w.nick, accuracy = 0.5 })
	end
	local F = Fight.new({ id = 0, place = 0, kind = "tour", cond = nil, seed = math.random(1, 2 ^ 30), round = 1, best = 1, score = { 0, 0 }, a = recipe(a), b = recipe(b), jail = {}, teach = nil })
	for _ = 1, 40 do
		if Fight.beat(F).kind == "over" then
			break
		end
		Fight.go(F, { Fight.bot(F, 1, a.skill or 0.5), Fight.bot(F, 2, b.skill or 0.5) })
	end
	return F.win or 1
end

local function show(pairs_: { Pair })
	local v = Tour.view
	v.pairs = {}
	for i, x in pairs_ do
		v.pairs[i] = { a = x.a.nick, b = x.b.nick, win = x.win, place = if x.live then x.live.place else nil, id = if x.live then x.live.id else nil }
	end
	Tour.touch()
end

local function round(rule: Tours.Rule, list: { Match.Who }, till: number): { Match.Who }
	local pairs_: { Pair } = {}
	local people = {}
	for _, w in list do
		if w.player then
			table.insert(people, w.player)
		end
	end
	for i = 1, #list, 2 do
		local x: Pair = { a = list[i], b = list[i + 1] }
		for k, w in { x.a, x.b } do
			if w.player and gone[w.player] then
				x.win = x.win or 3 - k
			end
		end
		if x.win == nil and (x.a.player or x.b.player) then
			-- первый бой с живым — на площадке, под большими экранами
			Match.closed[0] = false
			x.live = Match.begin({
				kind = "tour", best = 1, plain = true, place = 0, rule = ask(rule), write = Tour.WRITE, limit = till - 6, done = 1.5, hold = true,
				jail = Night.shared(people), teach = Queue.teach(people), sides = { x.a, x.b }, again = function() end,
			})
			Match.closed[0] = true
			x.win = if x.live then nil else (if x.a.player then 2 else 1)
		elseif x.win == nil then
			x.win = Tour.quick(x.a, x.b)
		end
		table.insert(pairs_, x)
	end
	show(pairs_)
	local open = true
	while open do
		open = false
		for _, x in pairs_ do
			if x.live and not x.win then
				if x.live.win then
					x.win = x.live.win
					show(pairs_)
				else
					open = true
				end
			end
		end
		task.wait(0.1)
	end
	sleep(now() + 2.5) -- прочесть карточку итога; за это время матчи закрываются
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

local function crown(player: Player?, place: number, cup: boolean)
	local p = if player then Store.get(player) else nil
	if player and p and not gone[player] then
		local x = Tour.prize(place, cup)
		p.cups += x.cups
		p.shadow += x.shadow
		if x.look then
			p.got[x.look] = true
		end
		Goals.count(player, "tour")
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
		Seat.shout("Субботний кубок открыт! Он один на неделю, победителю — особый облик.")
	end
	Tour.view = v
	Tour.touch()
	sleep(v.till, function()
		return #signed >= Tour.SEATS
	end)
	if #signed < Tour.NEED then
		v.state, v.till = "few", now() + 8
		for _, player in table.clone(signed) do
			Seat.toast(player, "Турниру нужны хотя бы двое живых. Позови друга к следующему.")
			Tour.leave(player)
		end
		Tour.touch()
		sleep(v.till)
	else
		local first = Seat.of(signed[1])
		local people = {}
		for i, player in signed do
			people[i] = Queue.me(player)
		end
		local list = Tour.seats(people, fill(rule, Tour.SEATS - #people, if first then first.lang else "ru"))
		v.state = "fight"
		local semi: { Match.Who }, last: { Match.Who } = {}, {}
		for n = 1, 3 do
			local left = c.till - now()
			v.round, v.till = n, now() + left / (4 - n)
			if n == 2 then
				semi = list
			elseif n == 3 then
				last = list
			end
			list = round(rule, list, v.till)
		end
		local champ = list[1]
		v.state, v.champ, v.till = "done", champ.nick, now() + 8
		for _, w in semi do
			if not table.find(last, w) then
				crown(w.player, 3, cup)
			end
		end
		for _, w in last do
			crown(w.player, if w == champ then 1 else 2, cup)
		end
		if champ.player and not gone[champ.player] then
			Seat.busy(champ.player, nil)
		end
		if cup then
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
