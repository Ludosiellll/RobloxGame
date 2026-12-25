--!strict
-- Матч целиком, один ведущий на все виды боя: условие → раунды → итог → «Реванш» или «Дальше».
-- Stage.state: cond, write, born, fight, after (между раундами), done (итог матча). Раунд ведёт Bout, просьбы игроков принимает Moves.
-- Сверх Types.Stage: rung (ступень лестницы: реплики в data/Story), best (побед до конца), rule (правило турнира), win (кто выиграл матч), у сторон kept (победитель, может заменить слово), again, auto.
local Climb = require("@game/ReplicatedStorage/Shared/core/Climb")
local Conds = require("@game/ReplicatedStorage/Shared/data/Conds")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local First = require("@game/ReplicatedStorage/Shared/core/First")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Pace = require("@game/ReplicatedStorage/Shared/core/Pace")

local Base = require("./Base")
local Bout = require("./Bout")
local Goals = require("./Goals")
local Prize = require("./Prize")
local Seat = require("./Seat")
local Store = require("./Store")

export type Who = Bout.Who
export type Side = Bout.Side
export type Live = Bout.Live
export type Options = Bout.Options

local function pay(d: Live, win: number)
	for player, who in d.guesses do
		if who == win and Seat.of(player) then
			local n = Base.pay(player, Economy.guess, "guess")
			Goals.count(player, "guess")
			Seat.toast(player, "Угадал! +{n}", { n = n })
		end
	end
	d.guesses = {}
end

local function free(d: Live, s: Side)
	local player = s.player
	if player and Bout.inside[player] == d then
		Bout.inside[player] = nil
		local hold = d.o.hold and not s.gone and d.win and d.sides[d.win] == s -- победитель турнира ждёт следующего круга
		if Seat.of(player) and not hold then
			Seat.busy(player, nil)
		end
	end
end

local Match = {}
Match.MERCY = 10
Match.closed = {} :: { [number]: boolean } -- занятые Двором кольца
local nextId = 0

local function finish(d: Live, win: number)
	local left = Bout.out(d)
	d.win, d.guesses = win, {}
	for i, s in d.sides do
		if s.gone then
			free(d, s)
		elseif s.player then
			Prize.give(d, i, i == win, left ~= nil)
		end
	end
	if left then
		Bout.send(d, "over", d.id, { win = win, left = true, done = true, score = d.score })
	end
	Bout.phase(d, "done", d.o.done or Config.after)
	-- теперь выход — это «Дальше», а не бегство
	while Bout.now() < d.till do
		local all, some = true, false
		for _, s in d.sides do
			if s.player and not s.gone then
				some, all = true, all and s.again
			elseif s.player then
				all = false
			end
		end
		if all or not some then
			break
		end
		task.wait(0.05)
	end
	local again = true
	for _, s in d.sides do
		again = again and not s.gone and (s.again or not s.player)
	end
	d.log = {}
	Bout.live[d.id] = nil
	Net.get("Match"):FireAllClients("close", d.id)
	for _, s in d.sides do
		free(d, s)
	end
	if again and #d.sides > 0 then
		if d.o.again then
			d.o.again(d)
		else
			Match.begin(table.clone(d.o))
		end
	end
end

local function run(d: Live)
	if d.cond then
		Bout.phase(d, "cond", Config.cond)
		Bout.pause(d, function()
			return d.till
		end)
	end
	while not Bout.out(d) do
		d.round += 1
		d.cond = if d.o.conds then d.o.conds[(d.round - 1) % #d.o.conds + 1] else d.cond
		Bout.write(d)
		if Bout.out(d) then
			break
		end
		local win, why = Bout.fight(d)
		if Bout.out(d) or win == 0 then
			break
		end
		d.score[win] += 1
		pay(d, win)
		local done = d.score[win] >= d.best
		for i, s in d.sides do
			s.last, s.lost = s.text, i ~= win
			s.wins += if i == win then 1 else 0
			if s.player then -- промолчал два раунда подряд — дальше играет бот
				s.idle = if s.acted then 0 else s.idle + 1
				s.auto = s.idle >= 2
			end
		end
		d.keep = win
		Bout.send(d, "over", d.id, { win = win, why = why, done = done, score = d.score })
		Bout.phase(d, "after", 3)
		Bout.pause(d, function()
			return d.till
		end)
		if done then
			finish(d, win)
			return
		end
	end
	local gone = Bout.out(d)
	finish(d, if gone then 3 - gone else 1)
end

-- Свободное кольцо: какое просят, потом площадка, потом кольца игроков боя, потом любое.
function Match.ring(want: number?, sides: { Who }): number
	local list = { want or -1 }
	for _, s in sides do
		local seat = if s.player then Seat.of(s.player) else nil
		if seat and seat.plot > 0 then
			table.insert(list, seat.plot)
		end
	end
	for i = 1, Config.plots do
		table.insert(list, i)
	end
	table.insert(list, 0)
	for _, place in list do
		local ok = place >= 0 and not Match.closed[place]
		for _, d in Bout.live do
			ok = ok and d.place ~= place
		end
		if ok then
			return place
		end
	end
	return 1
end

function Match.begin(o: Options): Live?
	local sides: { Side } = {}
	local humans = 0
	for i, w in o.sides do
		local seat = if w.player then Seat.of(w.player) else nil
		if w.player and (not seat or Bout.inside[w.player]) then
			return nil -- вышел или уже дерётся
		end
		humans += if w.player then 1 else 0
		local s: any = table.clone(w) :: any
		for k, v in { lost = false, ready = false, kept = false, swapped = false, clawed = false, checking = false, gone = false, acted = false, idle = 0, auto = false, jailed = false, again = false, wins = 0 } :: any do
			s[k] = v
		end
		s.lang = if seat then seat.lang else "ru"
		s.bodies, s.texts, s.used, s.last = {}, {}, {}, nil
		s.user = if w.player then w.player.UserId else w.user
		sides[i] = s
	end
	for i, s in sides do -- первые бои: бот слабее, после поражения ещё слабее; бот и запись не умнее ступени игрока, пока нет пяти боёв
		local foe = sides[3 - i]
		local p = if not s.player and foe.player then Store.get(foe.player) else nil
		if p and o.kind ~= "tutorial" then
			if s.bot then
				s.power, s.skill = First.foe(s.power or 1, s.skill or 0.4, p.fights, p.more.fell == true)
			end
			if p.fights < Pace.FROM then
				s.skill = math.min(s.skill or 0.4, Climb.at(p.models, p.rung).skill)
			end
		end
	end
	if not sides[1].player and sides[2].player then
		sides[1].lang = sides[2].lang
	elseif not sides[2].player then
		sides[2].lang = sides[1].lang
	end
	nextId += 1
	local d: Live = {
		id = nextId, place = Match.ring(o.place, o.sides), kind = o.kind, cond = o.cond or o.conds and o.conds[1], state = "cond", till = 0, round = 0, best = o.best or 2, score = { 0, 0 }, sides = sides,
		began = Bout.now(), o = o, jail = o.jail or {}, guesses = {}, F = nil, beat = nil, at = 0, log = {}, keep = nil, human = humans == 2 or o.kind == "daily" or o.kind == "duel" or o.kind == "tour" or o.kind == "party" or o.kind == "friend" or o.kind == "revenge", win = nil,
	}
	local back = o.back
	if back then
		d.score, d.round, d.keep = table.clone(back.score), back.score[1] + back.score[2], back.keep
		d.cond = back.cond
		for i, s in sides do
			s.last, s.lost, s.wins = back.last[i], i ~= back.keep, back.score[i]
		end
	end
	if not d.cond and not o.plain then
		d.cond = Conds.list[math.random(#Conds.list)].key
	end
	Bout.live[d.id] = d
	for _, s in sides do
		if s.player then
			Bout.inside[s.player] = d
			Seat.busy(s.player, o.kind)
		end
	end
	task.spawn(function()
		local ok, err = (xpcall :: any)(run, debug.traceback, d)
		if not ok then -- игроки не должны застрять в сломанном бою
			warn(`[Бой {d.kind}] {err}`)
			Bout.live[d.id] = nil
			Net.get("Match"):FireAllClients("close", d.id)
			for _, s in d.sides do
				free(d, s)
			end
		end
	end)
	return d
end

-- идёт ли ещё этот бой
function Match.runs(d: Live): boolean
	return Bout.live[d.id] == d
end
function Match.of(player: Player): Live?
	return Bout.inside[player]
end
function Match.at(place: number): Live?
	for _, d in Bout.live do
		if d.place == place then
			return d
		end
	end
	return nil
end

-- Вышел или нажал «Дальше»: пока матч идёт, это поражение, после итога — просто свободен.
-- on: сам нажал. Связь оборвалась в первые секунды — не проигрыш.
function Match.leave(player: Player, on: boolean?)
	local d = Bout.inside[player]
	for i, s in if d then d.sides else {} do
		if d and s.player == player and not s.gone then
			s.gone = true
			if d.state == "done" then
				free(d, s)
			else
				if on or Bout.now() - d.began >= Match.MERCY then
					Prize.quit(d, i)
				end -- сразу, пока профиль не закрыт: закрыть игру не выгоднее, чем проиграть
			end
		end
	end
end
-- Вошёл посреди боя: получает всё, что было в этом раунде, и догоняет.
function Match.join(player: Player)
	for _, d in Bout.live do
		Net.get("Match"):FireClient(player, "stage", Bout.view(d, player))
		for _, message in d.log do
			if message[1] == "open" then
				Net.get("Match"):FireClient(player, "open", Bout.masked(player, message[2]), message[3])
			else
				Net.get("Match"):FireClient(player, table.unpack(message))
			end
		end
	end
end

return Match
