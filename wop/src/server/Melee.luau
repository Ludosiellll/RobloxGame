--!strict
-- Свалка на сервере: выводит бойцов, объявляет ходы, собирает приказы, рассылает события, платит. Правила — core/Brawl, что приходит на экран — docs/SERVER.md. Набор и письмо ведёт Party.
local Players = game:GetService("Players")

local Brawl = require("@game/ReplicatedStorage/Shared/core/Brawl")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Brawls")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Base = require("./Base")
local Dream = require("./Dream")
local Ghosts = require("./Ghosts")
local Goals = require("./Goals")
local Match = require("./Match")
local Rivals = require("./Rivals")
local Seat = require("./Seat")
local Store = require("./Store")

export type End = { win: number, by: string, moment: any, men: { Brawl.Man } }
type Live = { id: number, m: any, F: Brawl.Fight, people: { Match.Who }, turn: any, want: { [number]: Types.Order? }, text: { [number]: string } }
local Melee = {}
Melee.live = nil :: Live?
local nextId = 0

local function now(): number
	return workspace:GetServerTimeNow()
end
local function sleep(till: number)
	while now() < till do
		task.wait(0.05)
	end
end
local function send(player: Player, ...: any)
	Net.get("World"):FireClient(player, "brawl", ...)
end
local function all(...: any)
	for _, player in Players:GetPlayers() do
		send(player, ...)
	end
end
local function number(d: Live, player: Player): number?
	for i, w in d.people do
		if w.player == player then
			return i
		end
	end
	return nil
end
-- Своего бойца игрок видит с полным промптом, чужих — словами словаря.
local function open(d: Live, player: Player)
	local i, m = number(d, player), table.clone(d.m)
	m.f = table.clone(m.f)
	for k, x in m.f do
		local r = Dream.mask(player, x.r)
		if r ~= x.r then
			m.f[k] = table.clone(x)
			m.f[k].r = r
		end
	end
	if i then
		m.f[i] = table.clone(m.f[i])
		m.f[i].r = table.clone(m.f[i].r)
		m.f[i].r.prompt = d.text[i]
	end
	send(player, "open", m)
end
-- Зашёл посреди боя: бойцы с нынешним здоровьем и ход, который идёт.
function Melee.join(player: Player)
	local d = Melee.live
	if d then
		open(d, player)
	end
end

-- Приказ в открытом окне. Передумал — считается последний. Команда сразу видит, кто за что.
function Melee.order(player: Player, order: Types.Order)
	local d = Melee.live
	local b, i = if d then d.turn else nil, if d then number(d, player) else nil
	if not d or not b or not i or not d.F.men[i].living or now() < b.at + b.open - 0.2 or now() > b.at + b.close + Config.grace then
		return
	end
	d.want[i] = order
	local team, votes = d.F.men[i].team, {}
	for k, o in d.want do
		votes[k] = if d.F.men[k].team == team then o else nil
	end
	for k, w in d.people do
		if w.player and d.F.men[k].living and d.F.men[k].team == team then
			send(w.player, "call", d.id, b.n, team, votes)
		end
	end
end

local function pay(d: Live, i: number, win: boolean)
	local w, me = d.people[i], d.F.men[i]
	local player = w.player
	local p = if player and me.living then Store.get(player) else nil
	if not player or not p or not Seat.of(player) then
		return
	elseif me.acted == 0 then
		Seat.toast(player, "За тебя дрался бот, поэтому награды нет. Нажимай сам!")
		return
	end
	local human = false -- есть ли живые среди врагов
	for k, x in d.F.men do
		human = human or x.team ~= me.team and d.people[k].player ~= nil
	end
	local tokens = Goals.fought(player, { kind = "party", win = win, prompt = d.text[i], ai = p.ai, human = human })
	Ghosts.save(player, { texts = { d.text[i] }, ai = w.ai })
	Seat.me(player)
	Seat.tell(player, "reward", { kind = "fight", match = "brawl", win = win, tokens = tokens, prompt = d.text[i], team = me.team, cups = 0 })
end

-- people — бойцы (given — промпт живого), team — их команды. away(player) — ушёл: за него дерётся бот. limit — к этому времени бой кончен.
local function run(people: { Match.Who }, team: { number }, ais: { string }?, theme: string, away: (Player) -> boolean, limit: number): End
	local place = if Match.at(0) then Match.ring(nil, people) else 0
	local T = Numbers.time
	local seat, f, text = { 0, 0 }, {}, {}
	local list: { any } = {}
	Dream.settle()
	for i, w in people do
		text[i] = w.given or (w.prompts :: { string })[1]
		local living = w.player ~= nil and not away(w.player)
		local r: Types.Recipe = if w.player and living
			then Base.recipe(w.player, text[i], nil, true)
			else Recipe.new(text[i], { ai = w.ai, nick = w.nick, user = w.user or 0, bot = w.bot == true, ghost = w.ghost == true, avatar = w.avatar, seed = math.random(1, 2 ^ 30) })
		if not living then
			if not w.player then
				Dream.order(nil, text[i])
			end
			r = Dream.dress(Public.recipe(r), w.player, text[i])
		end
		local k = team[i]
		seat[k] += 1
		list[i] = { team = k, seat = seat[k], nick = w.nick, f = Recipe.build(r), living = living, skill = math.min(w.skill or 0.35, 0.5) }
		f[i] = { team = k, seat = seat[k], user = if w.player then w.player.UserId elseif w.ghost then w.user or 0 else 0, nick = w.nick, ai = w.ai, kind = Rivals.kind(w), r = r, down = false }
	end
	local F = Brawl.new(math.random(1, 2 ^ 30), list)
	local late: { [number]: string } = {} -- модель ещё делается: подменит тело перед ходом
	for i, m in F.men do
		f[i].hp, f[i].max = m.hp, m.max
		local key = f[i].r.dream
		late[i] = if key and Dream.state(key) ~= "ready" then key else nil :: any
	end
	nextId += 1
	local at = now() + T.lead
	local m: any = {
		id = nextId, place = place, at = at, first = at + T.enter, turns = Numbers.turns, theme = theme,
		teams = { { ai = if ais then ais[1] else nil }, { ai = if ais then ais[2] else nil } }, f = f, turn = nil,
	}
	local d: Live = { id = nextId, m = m, F = F, people = people, turn = nil, want = {}, text = text }
	Melee.live = d
	if place ~= 0 then
		Match.closed[place] = true
	end
	for _, player in Players:GetPlayers() do
		open(d, player)
	end
	at += T.enter
	sleep(at - Config.lead)
	while not F.win do
		local b = Brawl.turn(F) :: Brawl.Turn
		local turn: any = table.clone(b)
		turn.at = at
		d.want, d.turn, m.turn = {}, turn, turn
		for i, key in late do
			local state = Dream.state(key)
			if state == "ready" then
				all("dream", d.id, i, "swap", at)
			end
			late[i] = if state == nil or state == "ready" then nil :: any else key
		end
		all("turn", d.id, turn)
		sleep(at + b.close + Config.grace)
		for i, x in F.men do
			local player = people[i].player
			if x.living and player and away(player) then
				x.living = false
			end
		end
		d.turn = nil
		local g: any = Brawl.go(F, d.want)
		g.n, g.at = b.n, math.max(now() + 0.1, at + b.close)
		if not F.win and now() > limit then
			Brawl.stop(F)
		end
		all("go", d.id, g)
		for i, x in F.men do
			f[i] = table.clone(f[i]) -- письма уже ушли, но прежние таблицы не трогаем
			f[i].hp, f[i].down = x.hp, x.down
		end
		m.turn = nil
		at = g.at + b.dur - b.close
		sleep(at - Config.lead)
	end
	local win = F.win :: number
	local out: End = { win = win, by = F.by :: string, moment = Brawl.best(F), men = F.men }
	all("over", d.id, { win = win, by = out.by, moment = out.moment })
	for i, x in F.men do
		pay(d, i, x.team == win)
	end
	sleep(now() + T.over)
	all("close", d.id)
	Melee.live = nil
	if place ~= 0 then
		Match.closed[place] = nil :: any
	end
	return out
end

-- Сломалось посреди боя: ринг свободен, экран закрыт, раунд идёт дальше без итога.
function Melee.run(people: { Match.Who }, team: { number }, ais: { string }?, theme: string, away: (Player) -> boolean, limit: number): End?
	local ok, out = pcall(run, people, team, ais, theme, away, limit)
	local d = Melee.live
	if ok then
		return out
	end
	warn(`[Свалка] {out}`)
	if d then
		all("close", d.id)
		if d.m.place ~= 0 then
			Match.closed[d.m.place] = nil :: any
		end
		Melee.live = nil
	end
	return nil
end

return Melee
