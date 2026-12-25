--!strict
-- Один раунд любого боя: промпты, рецепты, такты. Матч целиком ведёт Match, решения игроков принимает Moves.
local Players = game:GetService("Players")

local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Bot = require("@game/ReplicatedStorage/Shared/core/Bot")
local Cards = require("@game/ReplicatedStorage/Shared/Cards")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Pace = require("@game/ReplicatedStorage/Shared/core/Pace")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Base = require("./Base") :: any
local Dream = require("./Dream")
local Store = require("./Store")

-- Кто дерётся: игрок, запись (ghost) или бот. prompts — чем дерётся бот по раундам; power и skill — его сила и ум
export type Who = {
	player: Player?, nick: string, ai: string, user: number?, bot: boolean?, ghost: boolean?, prompts: { string }?, power: number?, skill: number?,
	accuracy: number?, heat: number?, fill: string?, given: string?, -- fill: промпт игрока, если промолчит (утренний боец); given: уже сдан (общий раунд)
	avatar: any?, -- вид хозяина записи (core/Avatar)
}
export type Side = Who & {
	lang: string, text: string?, recipe: Types.Recipe?, last: string?, body: string?, lost: boolean, bodies: { string }, texts: { string }, -- bodies, texts: чем дрался по раундам
	ready: boolean, kept: boolean, swapped: boolean, clawed: boolean, checking: boolean, gone: boolean, acted: boolean, idle: number, auto: boolean,
	input: Types.Input?, pressed: number?, used: { [string]: boolean }, jailed: boolean, again: boolean, wins: number,
}
export type Options = {
	kind: string, sides: { Who }, place: number?, best: number?, -- best: сколько побед нужно
	cond: string?, plain: boolean?, -- plain: без условия арены
	jail: { { key: string, chance: number } }?, own: boolean?, -- own: джейлбрейки из запаса игрока, тратятся
	teach: { [string]: boolean }?, rule: { ask: Ask.Ask, text: string, samples: { { string } } }?, write: number?, limit: number?, seed: ((m: Types.Match) -> number)?,
	over: ((d: any, i: number, won: boolean) -> any)?, again: ((d: any) -> ())?, -- over: модуль даёт свою награду стороне i и дописывает её в письмо; again: чем заменить реванш
	conds: { string }?, endless: boolean?, -- conds: условие каждого раунда; endless: бесконечная лестница
	back: { score: { number }, keep: number, cond: string?, last: { string? } }?, -- back: не с начала, а с этого счёта (Retry)
	done: number?, rung: number?, hold: boolean?, -- hold: победитель остаётся занятым, его ждёт следующий бой
}
export type Live = {
	id: number, place: number, kind: string, cond: string?, state: string, till: number, round: number, best: number, score: { number }, sides: { Side },
	began: number, o: Options, jail: { { key: string, chance: number } }, guesses: { [Player]: number }, F: any, beat: Types.Beat?, at: number, log: { { any } }, keep: number?, human: boolean, win: number?, pace: string?, -- pace: вид прошлого раунда
}

local LEFT = 45 -- секунд на сам бой, когда у него есть срок (турнир, общий раунд)
local Bout = {}
Bout.live = {} :: { [number]: Live }
Bout.inside = {} :: { [Player]: Live }

function Bout.now(): number
	return workspace:GetServerTimeNow()
end
function Bout.send(d: Live, ...: any)
	table.insert(d.log, { ... })
	Net.get("Match"):FireAllClients(...)
end

-- Свой промпт игрок видит целиком, чужие — словами словаря.
local function own(d: Live, player: Player): number?
	for i, s in d.sides do
		if s.player == player then
			return i
		end
	end
	return nil
end
local function each(fn: (player: Player) -> ())
	for _, player in Players:GetPlayers() do
		fn(player)
	end
end

function Bout.view(d: Live, player: Player?): Types.Stage
	local guess, sides = { 0, 0 }, {}
	for _, who in d.guesses do
		guess[who] += 1
	end
	for i, s in d.sides do
		sides[i] = { nick = s.nick, ai = s.ai, user = s.user or 0, ready = s.ready, last = if s.last then (if player and s.player == player then s.last else Public.text(s.last)) else nil, bot = s.bot == true, ghost = s.ghost == true, kept = s.kept, again = s.again, auto = s.auto } :: any
	end
	local max = Config.words
	for _, s in d.sides do
		if s.player then
			max = Base.words(s.player, d.human)
		end
	end
	return { id = d.id, place = d.place, kind = d.kind, cond = d.cond, state = d.state, till = d.till, round = d.round, score = d.score, sides = sides, guess = guess, max = max, best = d.best, rule = if d.o.rule then d.o.rule.text else nil, rung = d.o.rung, conds = d.o.conds, endless = d.o.endless, win = d.win } :: any
end
function Bout.stage(d: Live)
	local all = Bout.view(d)
	each(function(player)
		Net.get("Match"):FireClient(player, "stage", if own(d, player) then Bout.view(d, player) else all)
	end)
end
-- бойца, на которого игрок пожаловался, он видит запасным телом
function Bout.masked(player: Player, m: any): any
	local a, b = Dream.mask(player, m.a), Dream.mask(player, m.b)
	if a == m.a and b == m.b then
		return m
	end
	local out = table.clone(m)
	out.a, out.b = a, b
	return out
end
-- Начало раунда: автору его рецепт приходит с полным промптом. Боец от этого не меняется (Public.fighter).
local function open(d: Live, m: any, at: number)
	table.insert(d.log, { "open", m, at })
	each(function(player)
		local i = own(d, player)
		local x = Bout.masked(player, m)
		if i then
			x = table.clone(x)
			local side = if i == 1 then "a" else "b"
			x[side] = table.clone(x[side])
			x[side].prompt = d.sides[i].text
		end
		Net.get("Match"):FireClient(player, "open", x, at)
	end)
end
function Bout.phase(d: Live, state: string, seconds: number)
	d.state, d.till = state, Bout.now() + seconds
	Bout.stage(d)
end

function Bout.out(d: Live): number?
	for i, s in d.sides do
		if s.gone then
			return i
		end
	end
	return nil
end
-- ждём до срока, пока никто не вышел; ready говорит, что можно раньше
function Bout.pause(d: Live, till: () -> number, ready: (() -> boolean)?)
	while Bout.now() < till() and not Bout.out(d) and not (ready and ready()) do
		task.wait(0.05)
	end
end

function Bout.bodyOf(text: string): string?
	local ok, main = pcall(function()
		return Lexicon.parse(text).main
	end)
	return if ok and main then main.id else nil
end
-- Какие кнопки открыты: по одной новой за бой; первые десять боёв окно приказа длиннее. nil — открыто всё.
function Bout.teach(fights: number): { [string]: boolean }?
	if fights == 0 then
		return { hit = true, guard = true, glitch = true, led = true } -- led: первые стычки ждём верную кнопку; со второй стычки враг явно бьёт: нужна «Закройся»
	elseif fights == 1 then
		return { hit = true, guard = true, glitch = true, patch = true }
	end
	return if fights < 10 then { hit = true, guard = true, dodge = true, glitch = true, patch = true, jail = true } else nil
end

-- не сдал: две первые карточки
local function cards(d: Live, s: Side): string
	local rule = d.o.rule
	if rule then
		local x = rule.samples[math.random(#rule.samples)]
		return if s.lang == "ru" then x[1] else x[2]
	end
	for try = 1, 12 do
		local text = ""
		for _ = 1, 2 do
			text = Cards.add(text, Cards.deal(text, s.lang, math.random(1, 9999))[1])
		end
		if Bout.bodyOf(text) ~= s.body or try == 12 then
			return text
		end
	end
	return "кот"
end
local function botText(d: Live, s: Side): string
	local list = s.prompts or {}
	local text = list[(d.round - 1) % math.max(1, #list) + 1]
	return text or cards(d, s)
end

----------------------------------------------------------------------------- промпты

function Bout.write(d: Live)
	local back = d.o.back
	local first = d.round == (if back then back.score[1] + back.score[2] else 0) + 1
	local time = if first then d.o.write or Config.write else math.min(d.o.write or 99, Config.writeNext)
	for i, s in d.sides do
		s.kept = d.keep == i
		s.text = if s.kept then s.last else nil
		s.ready, s.swapped, s.acted, s.checking = false, false, false, false
		if s.given and d.round == 1 then
			s.text, s.ready, s.acted = s.given, true, true
		elseif not s.player or s.auto then
			s.text = s.text or botText(d, s)
			s.ready = true
			if not s.player then
				Dream.order(nil, s.text :: string)
			end
		end
	end
	local foe = d.keep and d.sides[3 - d.keep]
	if foe and foe.ready and not first then -- соперник ответит сразу: победителю хватит времени заменить слово
		time = Config.hurry
	end
	Bout.phase(d, "write", time)
	Bout.pause(d, function()
		return d.till + 0.6 -- в последний миг клиент сам шлёт набранное
	end, function()
		return d.sides[1].ready and d.sides[2].ready
	end)
	for _, s in d.sides do
		s.text = s.text or s.fill or cards(d, s)
		s.ready = true
		if s.player and not s.gone and not s.acted then -- промолчал, оставил бойца или за него бот: тело всё равно нужно
			Dream.order(s.player, s.text :: string)
		end
	end
end

local function recipe(d: Live, s: Side): Types.Recipe
	local text = s.text :: string
	local r: any
	if s.player then
		r = Base.recipe(s.player, text, nil, d.human)
		r.power = s.power or r.power -- первый бой: своя сила (core/First)
		local p = Store.get(s.player)
		local body = Bout.bodyOf(text)
		local used: { string } = if p and type(p.more.bodies) == "table" then p.more.bodies :: any else {}
		r.fresh = body ~= nil and not table.find(used, body)
	else
		-- обманные замахи с приметой и привычкой — только у соперников лестницы и не раньше шестого боя: на равных бот врёт без примет, как живой
		local foe = d.sides[if s == d.sides[1] then 2 else 1].player
		local p = if foe then Store.get(foe) else nil
		local lie = if d.o.teach or not d.o.rung or p and p.fights < 5 then nil else Bot.lies(s.skill or 0.4)
		r = Recipe.new(text, { avatar = s.avatar, lie = lie, ai = s.ai, nick = s.nick, user = s.user or 0, bot = s.bot == true, ghost = s.ghost == true, power = s.power or 1, accuracy = s.accuracy or 0.5, heat = s.heat or 0, seed = math.random(1, 2 ^ 30) })
		if s.ghost then -- в записи осталось слово «я»: показывать его нельзя
			r = Public.recipe(r)
		end
		Dream.dress(r, nil, text)
	end
	return r
end

----------------------------------------------------------------------------- бой

local function decide(d: Live, i: number): Types.Input
	local s = d.sides[i]
	if not s.player or s.auto then
		return Fight.bot(d.F, i, s.skill or 0.4)
	end
	return s.input or {}
end

function Bout.fight(d: Live): (number, any)
	Dream.settle()
	local a, b = recipe(d, d.sides[1]), recipe(d, d.sides[2])
	for i, s in d.sides do
		s.recipe = if i == 1 then a else b
		s.body = Bout.bodyOf(s.text :: string)
		table.insert(s.bodies, s.body or "?")
		table.insert(s.texts, s.text :: string)
	end
	local jailed = d.sides[1].jailed or d.sides[2].jailed
	local m: Types.Match = {
		id = d.id, place = d.place, kind = d.kind, cond = d.cond, seed = math.random(1, 2 ^ 30), round = d.round, best = d.best, score = table.clone(d.score), a = a, b = b,
		jail = if jailed then {} else d.jail, teach = d.o.teach, used = { table.clone(d.sides[1].used), table.clone(d.sides[2].used) },
	} :: any
	local early = d.o.teach ~= nil
	for _, s in d.sides do
		local p = if s.player then Store.get(s.player) else nil
		early = early or p ~= nil and p.fights < Pace.FROM
	end
	d.pace = if early then nil else Pace.pick(m.seed, d.pace)
	m.pace = d.pace
	if d.o.seed then
		m.seed = d.o.seed(m)
	end
	d.F = Fight.new(m)
	d.log = {}
	local at = Bout.now() + Config.lead
	-- чьей модели ещё нет: рождение тянется, но не дольше Dream.BIRTH; не дождались — модель придёт между стычками
	local late: { [number]: string }, wait: { [number]: string } = {}, {}
	for i, s in d.sides do
		local key = (s.recipe :: any).dream
		local state = if key then Dream.state(key) else nil
		if state and state ~= "ready" then
			late[i] = key
			wait[i] = if Dream.soon(key) then key else nil :: any
		end
	end
	local edge = at + (if d.o.limit then math.clamp(d.o.limit - LEFT - at, 0, Dream.BIRTH) else Dream.BIRTH)
	local function human(): boolean -- ради одного бота никто не ждёт
		for i in wait do
			if d.sides[i].player then
				return true
			end
		end
		return false
	end
	wait = if human() and edge > at + Config.born then wait else {}
	Bout.phase(d, "born", if next(wait) then edge - at + Dream.GROW else Config.born)
	open(d, m, at)
	for i in wait do
		Bout.send(d, "dream", d.id, i, "wait", edge)
	end
	at += Config.born
	Bout.pause(d, function()
		return if next(wait) then edge - Config.lead else at - Config.lead
	end, function()
		local on = human()
		for i, key in wait do
			local ready = Dream.state(key) == "ready"
			if ready or not Dream.soon(key) or not on then
				local out = Bout.now() + Config.lead
				wait[i], late[i] = nil :: any, if ready then nil :: any else key
				Bout.send(d, "dream", d.id, i, "out", out, ready)
				at = math.max(at, out + Dream.GROW)
			end
		end
		return false
	end)
	for i in wait do
		Bout.send(d, "dream", d.id, i, "out", edge, false)
		at = math.max(at, edge + Dream.GROW)
	end
	Bout.pause(d, function()
		return at - Config.lead
	end)
	d.state = "fight"
	Bout.stage(d)
	while not Bout.out(d) do
		local beat = Fight.beat(d.F)
		for _, s in d.sides do
			s.input = nil
		end
		for i, key in late do
			local state = Dream.state(key)
			if state == "ready" and beat.kind ~= "over" then
				Bout.send(d, "dream", d.id, i, "swap", at)
			end
			late[i] = if state == nil or state == "ready" then nil :: any else key
		end
		d.beat, d.at = beat, at
		Bout.send(d, "beat", d.id, beat, at)
		if beat.kind == "over" then
			d.beat = nil
			return d.F.win, Fight.reason(d.F)
		end
		local lead = Config.lead
		if beat.close > beat.open then
			Bout.pause(d, function()
				return at + beat.close + Config.grace
			end, function()
				local must = Fight.must(d.F, 1) or Fight.must(d.F, 2) -- ждём верную кнопку: нажал — дальше сразу
				lead = Config.lead
				local pressed = 0 -- до какого времени ждём после последнего нажатия
				for i, s in d.sides do
					if s.player and not s.auto then
						if not s.input then
							return false -- второй ещё думает: ждём окно и первому не говорим
						end
						-- нажал свой замах, а воля есть: полсекунды окно ещё открыто, новое нажатие отсчитывает их заново
						local free = beat.kind == "clash" and s.input.order == d.F.tell[i] and d.F.who[i].will > 0
						lead = if free then 0.1 else lead
						pressed = math.max(pressed, (s.pressed or 0) + Config.press - (if free then 0 else Config.lead))
					end
				end
				if beat.kind ~= "clash" or must then
					return Bout.now() > at + (if must then beat.open + 0.6 else 1)
				elseif pressed == 0 then -- за живого дерётся бот: обычный ход
					return false
				end
				return Bout.now() >= math.max(pressed, at + beat.open)
			end)
		end
		if Bout.out(d) then
			break
		end
		d.beat = nil
		local inputs = { decide(d, 1), decide(d, 2) }
		local events = Fight.go(d.F, inputs)
		local start = if beat.close > beat.open then math.max(Bout.now() + 0.1, math.min(at + beat.close, Bout.now() + lead)) else at + beat.close
		Bout.send(d, "go", d.id, beat.n, inputs, start)
		local last = events[#events]
		at = math.max(start + beat.dur - beat.close, start + (if last then last.t + 0.2 else 0))
		Bout.pause(d, function()
			return at - Config.lead
		end)
		if d.o.limit and Bout.now() > d.o.limit and not d.F.win then -- время турнира вышло: у кого больше здоровья
			local x, y = d.F.who[1], d.F.who[2]
			return if x.hp / x.max >= y.hp / y.max then 1 else 2, nil
		end
	end
	d.beat = nil
	return 0, nil
end

return Bout
