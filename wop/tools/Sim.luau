--!strict
-- Прогоны тысяч боёв для tools/balance.luau и tests/Balance.spec.luau.
local Bot = require("../src/shared/core/Bot")
local Climb = require("../src/shared/core/Climb")
local Conds = require("../src/shared/data/Conds")
local Config = require("../src/shared/Config")
local Fight = require("../src/shared/core/Fight")
local Glitches = require("../src/shared/data/Glitches")
local Jails = require("../src/shared/data/Jails")
local Links = require("../src/shared/data/Links")
local N = require("../src/shared/data/Numbers")
local Nouns = require("../src/shared/data/Nouns")
local Recipe = require("../src/shared/Recipe")
local Rng = require("../src/shared/core/Rng")
local Rules = require("../src/shared/core/Rules")
local Traits = require("../src/shared/data/Traits")
local Why = require("../src/shared/core/Why")

local Sim = {}
type Row = { name: string, v: number }
local NAMES = {}
for _, x in Nouns do
	table.insert(NAMES, (x.id:gsub("%-", " ")))
end
Sim.names = NAMES
local AI = { "gpd", "claw", "deep", "gem", "grok" }
local rnd = Rng.new(20261224)
-- другие случайные бои: подгонка поправок и проверка не должны видеть одни и те же
function Sim.reseed(k: number)
	rnd = Rng.new(k)
end
local function one(list: { any }): any
	return list[math.floor(rnd() * #list) + 1]
end
local function seed(): number
	return math.floor(rnd() * 2 ^ 31)
end

export type Options = { cond: string?, more: any?, setup: ((F: any) -> ())?, play: ((F: any, who: number) -> any)?, foe: ((F: any, who: number) -> any)?, skill: number? }
local function fight(a: any, b: any, o: Options?): any
	local x: any = o or {}
	local m: any = { id = 1, place = 0, kind = "duel", cond = x.cond, seed = seed(), round = 1, best = 3, score = { 0, 0 }, a = a, b = b, jail = {} }
	for k, v in x.more or {} do
		m[k] = v
	end
	local F = Fight.new(m)
	if x.setup then
		x.setup(F)
	end
	local skill = x.skill or 0.6
	while true do
		local beat = Fight.beat(F)
		if beat.kind == "over" then
			return F
		end
		local input = { Fight.bot(F, 1, skill), Fight.bot(F, 2, skill) }
		if x.play then
			input[1] = x.play(F, 1) or input[1]
		end
		if x.foe then
			input[2] = x.foe(F, 2)
		end
		Fight.go(F, input)
	end
end
Sim.fight = fight
local function body(ai: string?): any
	return Recipe.new(one(NAMES), { ai = ai or one(AI) })
end
-- доля побед первого
Sim.fight, Sim.body = fight, body
local function rate(n: number, make: () -> (any, any, Options?)): number
	local w = 0
	for _ = 1, n do
		local a, b, o = make()
		if fight(a, b, o).win == 1 then
			w += 1
		end
	end
	return w / n
end
Sim.rate = rate

function Sim.bodies(n: number, part: number, parts: number): { Row }
	local out = {}
	for k, name in NAMES do
		if k % parts == part - 1 then
			local a = Recipe.new(name)
			table.insert(out, { name = name, v = rate(n, function()
				a.ai = one(AI)
				return a, body()
			end) })
		end
	end
	return out
end

function Sim.adv(a: string, b: string): (number, any)
	local f, g = Recipe.build(Recipe.new(a)), Recipe.build(Recipe.new(b))
	local why, v = Why.of(f, g, f.element, g.element)
	return v, why
end
local adv = Sim.adv

-- средний перевес тела над всеми остальными: от него и зависит поправка
function Sim.mean(): { { name: string, adv: number, star: string, build: number, hp: number } }
	local out = {}
	for _, name in NAMES do
		local f = Recipe.build(Recipe.new(name))
		local sum = 0
		for _, foe in NAMES do
			sum += adv(name, foe)
		end
		table.insert(out, { name = name, adv = sum / #NAMES, star = f.star, build = f.build, hp = f.hp })
	end
	return out
end

function Sim.answers(n: number): any
	-- проигравший видит бойца и берёт из шести пришедших в голову слов лучшее по смыслу
	local function best(foe: string, tries: number, want: number?): string?
		local top, name = -1, nil
		for _ = 1, tries do
			local x = one(NAMES)
			local v = adv(x, foe)
			if want then
				if math.abs(v - want) < 0.001 then
					return x
				end
			elseif v > top then
				top, name = v, x
			end
		end
		return name
	end
	local function against(want: number?, tries: number): number
		return rate(n, function()
			local foe, a
			repeat
				foe = one(NAMES)
				a = best(foe, tries, want)
			until a
			return Recipe.new(a, { ai = one(AI), fresh = true }), Recipe.new(foe, { ai = one(AI) })
		end)
	end
	return { cap = against(N.why.cap, 60), reply = against(N.why.link, 60), el = against(N.why.el, 60) }
end

function Sim.factions(n: number): { Row }
	local out = {}
	for _, ai in AI do
		table.insert(out, { name = ai, v = rate(n, function()
			local other = ai
			while other == ai do
				other = one(AI)
			end
			return body(ai), body(other)
		end) })
	end
	return out
end

-- Без сбоев против «сбой у первого»; общий сбой сравнивается с собой же и должен давать половину
function Sim.glitches(n: number): { Row }
	local out = {}
	for _, g in Glitches.list do
		table.insert(out, { name = g.key .. " " .. g.side, v = rate(n, function()
			return body(), body(), { more = { force = { { key = g.key, who = if g.side == "all" then 0 else 1 } } } }
		end) })
	end
	return out
end

function Sim.jails(n: number): { Row }
	local out = {}
	for _, j in Jails.list do
		table.insert(out, { name = j.key, v = rate(n, function()
			return body(), body(), { play = function(F: any)
				return if F.kind == "patch" then { jail = j.key, luck = rnd() } else nil
			end }
		end) })
	end
	return out
end

function Sim.patches(n: number): { Row }
	local out = {}
	for _, text in { "shield", "heal", "rocket", "grow", "faster", "friends", "fire", "blorp" } do
		table.insert(out, { name = text, v = rate(n, function()
			return body(), body(), { play = function(F: any)
				return if F.kind == "patch" then { patch = text } else nil
			end }
		end) })
	end
	return out
end

-- Лестница ума: первый против второго при равных промптах. nil — жмёт наугад
function Sim.minds(n: number): { Row }
	local order = { "hit", "guard", "dodge" }
	local out = {}
	for _, x in { { "умный против обычного", 1, 0.6 }, { "умный против случайного", 1, nil }, { "обычный против новичка", 0.6, 0.2 }, { "обычный против случайного", 0.6, nil }, { "умный против умного", 1, 1 }, { "0,8 против обычного", 0.8, 0.6 }, { "0,4 против новичка", 0.4, 0.2 } } :: { any } do
		table.insert(out, { name = x[1], v = rate(n, function()
			local same = body() -- промпты равные: решает только ум
			return same, same, { skill = x[2], foe = function(F: any, who: number)
				if x[3] then
					return Fight.bot(F, who, x[3])
				elseif F.kind == "clash" then
					return { order = order[math.floor(rnd() * 3) + 1] }
				end
				return Fight.bot(F, who, 0)
			end }
		end) })
	end
	return out
end

-- Манеры игры против обычного бота
function Sim.styles(n: number): { Row }
	local order = { "hit", "guard", "dodge" }
	local plays: { [string]: (F: any, who: number) -> any } = {
		["только Бей"] = function()
			return { order = "hit" }
		end,
		["только Закройся"] = function()
			return { order = "guard" }
		end,
		["только Обойди"] = function()
			return { order = "dodge" }
		end,
		["всегда по замаху"] = function(F, who)
			return { order = F.tell[who] }
		end,
		["ничего не жать"] = function()
			return {}
		end,
		["наугад"] = function()
			return { order = order[math.floor(rnd() * 3) + 1] }
		end,
		["отвечать на замах"] = function(F, who)
			return { order = N.counter[F.tell[3 - who]] }
		end,
		["бот сильнее"] = function(F, who)
			return Bot.input(F, who, 1)
		end,
	}
	local out = {}
	for name, fn in plays do
		table.insert(out, { name = name, v = rate(n, function()
			return body(), body(), { play = function(F, who)
				return if F.kind == "clash" then fn(F, who) else nil
			end }
		end) })
	end
	return out
end

local ADD = { "angry {}", "sly {}", "coward {}", "lazy {}", "giant {}", "tiny {}", "red {}", "iron {}", "ice {}", "rubber {}", "gold {}", "paper {}", "{} with sword", "{} with shield", "{} with bow", "{} with crown", "{} with wings", "dancing {}", "singing {}", "space {}",
	"two {}", "iron {} with sword", "angry giant iron {} with sword from hell", "blorpy {}" }
-- слова одного вида: стихии или все вещи
function Sim.kinds(what: string): { string }
	local out, seen = {}, {}
	if what == "els" then
		for _, w in { "fire", "water", "ice", "electric", "nature", "iron", "dark", "holy", "poison", "windy" } do
			table.insert(out, w .. " {}")
		end
	else
		for _, x in Traits.all do
			if x.slot == "item" and x.order and not seen[x.id] then
				seen[x.id] = true
				table.insert(out, "{} с " .. x.stems[1]:gsub("%-", " "))
			end
		end
	end
	return out
end

function Sim.words(n: number, list: { string }?): { Row }
	local out = {}
	for _, t in list or ADD do
		table.insert(out, { name = t, v = rate(n, function()
			local x, ai = one(NAMES), one(AI)
			return Recipe.new((t:gsub("{}", x)), { ai = ai }), Recipe.new(x, { ai = ai })
		end) })
	end
	return out
end

-- Простые манеры: игрок ничего не читает, жмёт по одному правилу. Ни одна не должна заменять чтение
local BUTTONS = { "hit", "guard", "dodge" }
local function shown(F: any, i: number): string
	return F.ask[3 - i].order or F.tell[i]
end
Sim.manners = {
	hit = function()
		return "hit"
	end,
	guard = function()
		return "guard"
	end,
	dodge = function()
		return "dodge"
	end,
	cycle = function(F) -- по кругу
		return BUTTONS[F.clash % 3 + 1]
	end,
	back = function(F) -- по кругу в другую сторону
		return BUTTONS[3 - F.clash % 3]
	end,
	tell = function(F, i) -- всегда свой замах
		return F.tell[i]
	end,
	answer = function(F, i) -- всегда ответ на замах
		return if F.ask[3 - i].order then N.counter[F.ask[3 - i].order] else F.tell[i]
	end,
	same = shown, -- та же кнопка, что показал враг
	samew = function(F, i) -- та же, пока у врага есть воля, дальше ответ
		return if F.who[3 - i].will > 0 or not F.ask[3 - i].order then shown(F, i) else N.counter[shown(F, i)]
	end,
	third = function(F, i) -- третья: ни та, что показал, ни ответ на неё
		return if F.ask[3 - i].order then N.counter[N.counter[F.ask[3 - i].order]] else F.tell[i]
	end,
	mine = function(F, i) -- снова своя прошлая
		return F.who[i].last[1] or shown(F, i)
	end,
	his = function(F, i) -- прошлая врага
		return F.who[3 - i].last[1] or shown(F, i)
	end,
	hisback = function(F, i) -- ответ на прошлую врага
		return N.counter[F.who[3 - i].last[1] or shown(F, i)]
	end,
} :: { [string]: (F: any, i: number) -> string }

-- Лестница: матч до двух побед против соперника ступени. who: число — ум игрока, "read" — идеальный чтец: примета и привычка, "cue" — одна примета, "luck" — наугад, "kid" — видит примету, но каждый четвёртый раз жмёт что попало, остальное — Sim.manners
function Sim.rung(n: number, rung: number, who: any): number
	local s = Climb.at(0, rung - 1)
	local manner = Sim.manners[who]
	local w = 0
	for _ = 1, n do
		local score, round = { 0, 0 }, 0
		local best = if rung <= 3 then 1 else 2
		while score[1] < best and score[2] < best do
			round += 1
			local foe = Recipe.new(s.foe.prompts[(round - 1) % #s.foe.prompts + 1][1], { ai = s.foe.ai, nick = s.foe.nick, power = s.power, lie = Bot.lies(s.skill) })
			local F = fight(body(), foe, {
				more = { kind = "story", round = round, score = table.clone(score), teach = if rung <= 1 then { hit = true, guard = true, glitch = true, patch = true } else nil },
				foe = function(F, i)
					return Bot.input(F, i, s.skill)
				end,
				skill = if type(who) == "number" then who else 0.6,
				play = if type(who) == "number" then nil else function(F, i)
					if F.kind ~= "clash" then
						return nil
					elseif manner then
						return { order = manner(F, i) }
					elseif who == "luck" or who == "kid" and rnd() < 0.25 then
						return { order = one(BUTTONS) }
					end
					return { order = Fight.read(F, i, who ~= "read") }
				end,
			})
			score[F.win] += 1
		end
		w += if score[1] > score[2] then 1 else 0
	end
	return w / n
end

function Sim.conds(n: number): { Row }
	local out = {}
	for _, c in Conds.list do
		local up = {}
		for _, name in NAMES do
			local f = Recipe.build(Recipe.new(name))
			for _, t in c.up do
				if f.tags[t] then
					table.insert(up, name)
					break
				end
			end
		end
		table.insert(out, { name = `{c.key} ({#up})`, v = rate(n, function()
			return Recipe.new(one(up), { ai = one(AI) }), body(), { cond = c.key }
		end) })
	end
	return out
end

function Sim.time(n: number): any
	local T, clashes, matches = { clash = 0, round = 0, match = 0, rounds = 0, legend = 0, last = 0 }, {}, {}
	for _ = 1, n do
		local score, sec, round = { 0, 0 }, Config.cond, 0
		local a, b = body(), body()
		while score[1] < 2 and score[2] < 2 do
			round += 1
			local F = fight(a, b, { more = { round = round } })
			-- один сдаёт промпт за 6–14 с, второму остаётся не больше восьми
			local limit = if round == 1 then Config.write else Config.writeNext
			local first = 6 + rnd() * (limit - 6)
			sec += math.min(limit, first + rnd() * Config.hurry) + Config.born + F.t
			score[F.win] += 1
			T.rounds += 1
			T.clash += F.clash
			T.round += F.t
			T.legend += F.who[1].legends + F.who[2].legends
			T.last += if F.who[1].hp > 0 and F.who[2].hp > 0 then 1 else 0
			table.insert(clashes, F.clash)
			if F.win == 1 then
				b = body(b.ai)
			else
				a = body(a.ai)
			end
		end
		T.match += sec
		table.insert(matches, sec)
	end
	table.sort(clashes)
	table.sort(matches)
	local function at(list: { number }, k: number): number
		return list[math.max(1, math.floor(#list * k))]
	end
	local r = T.rounds
	return { clash = T.clash / r, round = T.round / r, match = T.match / n, rounds = r / n, legend = T.legend / r, last = T.last / r, low = at(clashes, 0.05), high = at(clashes, 0.95), mlow = at(matches, 0.05), mhigh = at(matches, 0.95) }
end

function Sim.speed(n: number): any
	local t = os.clock()
	for _ = 1, n do
		fight(body(), body())
	end
	local fights = (os.clock() - t) * 1000 / n
	local Lexicon = require("../src/shared/core/Lexicon")
	t = os.clock()
	for k = 1, n do
		Rules.fighter(Lexicon.fromWords("big angry iron " .. NAMES[k % #NAMES + 1] .. " with a flaming swrod from space"))
	end
	return { fight = fights, build = (os.clock() - t) * 1000 / n }
end

-- метки, до которых не дотягивается ни одна связь, и метки связей, которых нет ни у кого
function Sim.tags(): ({ [string]: number }, { string })
	local used: { [string]: number } = {}
	for _, name in NAMES do
		for t in Recipe.build(Recipe.new(name)).tags do
			used[t] = (used[t] or 0) + 1
		end
	end
	local missing = {}
	for _, x in Links.list do
		for _, t in { x.a, x.b } do
			if not used[t] and not table.find(missing, t) then
				table.insert(missing, t)
			end
		end
	end
	return used, missing
end

return Sim
