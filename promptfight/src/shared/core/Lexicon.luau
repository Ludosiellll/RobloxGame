--!strict
-- Из слов игрока собирает описание бойца. Тот же код, что prototypes/prompt-fight/lexicon.js.
local Nouns = require("../data/Nouns")
local Numbers = require("../data/Numbers") :: any
local Rng = require("./Rng")
local Rules = require("./Rules")
local Text = require("./Text")
local Traits = require("../data/Traits") :: any

local starts, len, latin = Text.starts, Text.len, Text.latin
local Lexicon = {}

type Stem = { s: string, second: string?, n: number, latin: boolean, e: any }
export type Parsed = { main: any, second: any, secondWord: string?, secondLead: boolean, items: { any }, traits: { { t: any, prep: boolean } }, el: string?, en: boolean, known: number, typo: boolean, unknown: { string } }

local function index(list: { any }): { Stem }
	local out = {}
	for _, e in list do
		for _, stem in e.stems do
			local two = stem:split("-")
			table.insert(out, { s = two[1], second = two[2], n = len(two[1]), latin = latin(two[1]), e = e })
		end
	end
	return out
end
local W, T, I = index(Nouns), index(Traits.traits), index(Traits.items)
local END: { [string]: boolean } = {}
for _, e in Traits.ends do
	END[e] = true
end
local byId: { [string]: any } = {}
for _, e in Nouns do
	byId[e.id] = e
end
Lexicon.byId = byId

-- насколько слово похоже на основу: 0 — не похоже
local function fit(w: string, x: Stem): number
	if w == x.s then
		return 100 + x.n
	elseif not starts(w, x.s) then
		return 0
	elseif END[w:sub(#x.s + 1)] then
		return 50 + x.n
	end
	return if x.n >= 5 and not latin(w) then x.n else 0
end
local function find(list: { Stem }, ws: { string }, i: number): (any, number, number)
	local best, top, n = nil, 0, 1
	for _, x in list do
		local v = fit(ws[i], x)
		if v > 0 and x.second then
			v = if ws[i + 1] and starts(ws[i + 1], x.second) then v + 200 else 0
		end
		if v > top then
			top, best, n = v, x.e, if x.second then 2 else 1
		end
	end
	return best, top, n
end

local function letters(s: string): { number }
	local out = {}
	for _, c in utf8.codes(s) do
		table.insert(out, c)
	end
	return out
end
-- отличаются не больше чем на одну букву
local function near(a: { number }, an: number, b: { number }): boolean
	local bn = #b
	if math.abs(an - bn) > 1 then
		return false
	end
	local i, j, d = 1, 1, 0
	while i <= an and j <= bn do
		if a[i] == b[j] then
			i += 1
			j += 1
			continue
		end
		d += 1
		if d > 1 then
			return false
		end
		if an > bn then
			i += 1
		elseif an < bn then
			j += 1
		elseif i < an and a[i + 1] == b[j] and a[i] == b[j + 1] then
			i += 2
			j += 2
		else
			i += 1
			j += 1
		end
	end
	return d + (an - i + 1) + (bn - j + 1) <= 1
end
local function typo(w: string): any
	local wl = letters(w)
	if #wl < 5 then
		return nil
	end
	local best, top, isLatin = nil, 0, latin(w)
	for _, x in W do
		if x.second or x.n < 5 or x.n <= top or x.latin ~= isLatin then
			continue
		end
		local b = letters(x.s)
		for n = x.n - 1, x.n + 1 do
			if n <= #wl and END[w:sub(utf8.offset(w, n + 1) or #w + 1)] and near(wl, n, b) then
				best, top = x.e, x.n
				break
			end
		end
	end
	return best
end

local PREP = Text.set("с со в во на из with in on of from wearing holding riding")
local NOT = Text.set("без without no не")

function Lexicon.parse(text: string): Parsed
	local ws = Text.tokens(text)
	local out: Parsed = { main = nil, second = nil, secondWord = nil, secondLead = false, items = {}, traits = {}, el = nil, en = #ws > 0, known = 0, typo = false, unknown = {} }
	for _, w in ws do
		out.en = out.en and latin(w)
	end
	local prep, was, skip, lead = false, false, false, nil
	local nouns: { any } = {}
	local i = 0
	while i < #ws do
		i += 1
		local w = ws[i]
		if NOT[w] then
			skip = true
			continue
		end
		if PREP[w] then
			prep, was = true, true
			continue
		end
		if (w == "и" or w == "and") and was then
			prep = true
			continue
		end
		if Text.FREE[w] then
			continue
		end
		local tr, trv = find(T, ws, i)
		local it, itv = nil, 0
		if prep then
			it, itv = find(I, ws, i)
		end
		local no, nov, non = find(W, ws, i)
		local el = Rules.elementOfWord(w)
		if skip then
			if no or it then
				skip = false
			end
		elseif it and itv >= nov - 60 then
			table.insert(out.items, it)
			out.known += 1
			prep = false
		elseif tr and trv >= nov then
			table.insert(out.traits, { t = tr, prep = prep })
			if el and not prep then
				out.el = out.el or el
			end
			out.known += 1
			if #tr.attacks > 0 then
				lead = tr
			end
		elseif no and not (el and nov < 50) then
			table.insert(nouns, { e = no, w = w, prep = prep, lead = lead ~= nil and not prep and #nouns > 0 })
			lead = nil
			i += non - 1
			was = prep
			prep = false
			out.known += 1
		elseif el then
			out.el = out.el or el
			out.known += 1
		else
			local t = typo(w)
			if t then
				table.insert(nouns, { e = t, w = w, prep = prep, lead = false })
				prep = false
				out.typo = true
			else
				table.insert(out.unknown, w)
			end
		end
	end
	local pool = {}
	for _, n in nouns do
		if not n.prep and not n.lead then
			table.insert(pool, n)
		end
	end
	if #pool == 0 then
		pool = nouns
	end
	local main = pool[1]
	for _, n in pool do
		if not n.e.role then
			main = n
			break
		end
	end
	if out.en and #pool > 1 and not pool[1].e.role then -- по-английски главное слово последнее
		for k = #pool, 1, -1 do
			if not pool[k].e.role then
				main = pool[k]
				break
			end
		end
	end
	if main then
		out.main = main.e
	end
	for _, n in nouns do
		if n ~= main and n.e ~= main.e then
			out.second, out.secondWord, out.secondLead = n.e, n.w, n.lead
			break
		end
	end
	return out
end

local EL_KIT = { fire = "flames", ice = "icicles", electric = "sparks", water = "bubbles", nature = "sprouts", metal = "plates", dark = "shadow", light = "halo", poison = "ooze", wind = "swirl" }
local SKINS, HAIR = { "#f0c9a0", "#e0a878", "#b57a4c", "#8a5636" }, { "#3a2418", "#6b3f1f", "#d9a441", "#2b2b33", "#a8402a" }
local function light(c: string): boolean
	local n = tonumber(c:sub(2), 16) :: number
	return bit32.rshift(n, 16) * 0.3 + bit32.band(bit32.rshift(n, 8), 255) * 0.59 + bit32.band(n, 255) * 0.11 > 150
end

-- слова нет ни в каком словаре: существо, которого ещё не было, но у всех одинаковое
local function stranger(r: () -> number): any
	local function pick(a: { any }): any
		return a[math.floor(r() * #a) + 1]
	end
	local plan = pick({ "blob", "biped", "beast", "serpent", "bird", "dragon" })
	local colors = { pick({ "#d9573f", "#3f9b8e", "#e0a83a", "#7d5bb0", "#4d86d1", "#ff7fb0", "#5fae3f" }), pick({ "#fff1da", "#ffd23c", "#bfe8ff", "#ff9f5a" }), "#2b2b33" }
	local hp, power, speed, armor = 3 + r() * 6, 3 + r() * 6, 3 + r() * 6, 3 + r() * 6
	local attack = pick({ { name = "странный звук", en = "weird noise", kind = "beam" }, { name = "плевок", en = "spit", kind = "shot" }, { name = "прыжок", en = "jump", kind = "slam" }, { name = "малыши", en = "little ones", kind = "swarm" } })
	local top = pick({ "catears", "horns", "antenna", "feelers", "mohawk", "tuft", "roundears", "unihorn", "leaves", "bullhorns", "propeller", "longears" })
	local more = pick({ "quills", "shell", "glasses", "bigteeth", "cape", "fin", "spots", "tusks", "mustache", "shades" })
	return { plan = plan, colors = colors, stats = { hp = hp, power = power, speed = speed, armor = armor }, attacks = { { name = "бодание", en = "headbutt", kind = "melee" }, attack }, kit = { top, more }, extra = {}, eyes = if r() < 0.25 then 3 else 2 }
end

-- hint: слово словаря, которое подсказала нейросеть вместо незнакомого
function Lexicon.fromWords(text: string, hint: string?): any
	local p = Lexicon.parse(text)
	local h = Rng.hash(table.concat(Text.tokens(text), " "))
	local known = p.main or if hint then byId[hint] else nil
	local m, s = known or stranger(Rng.new(h)), p.second
	local f: any = {
		name = Text.cut(Text.trim(text), 26), plan = m.plan, fly = m.fly == true, scale = m.scale or 1, wide = 1, neck = m.neck or 0, nowings = m.nowings == true, body = m.body, eyes = m.eyes or 2,
		element = m.element, colors = table.clone(m.colors), stats = table.clone(m.stats), base = m.extra, tune = if known then m.tune else 0, guess = p.main == nil, typo = p.typo,
	}
	if f.name == "" then
		f.name = "Нечто"
	end
	if m.role then
		if m.mon then
			f.skin = m.colors[1]
		elseif light(m.colors[3]) then
			f.skin = if m.colors[3] == "#f0c9a0" then SKINS[bit32.rshift(h, 3) % 4 + 1] else m.colors[3]
			f.colors[3] = HAIR[bit32.rshift(h, 6) % 5 + 1]
		else
			f.skin = SKINS[bit32.rshift(h, 3) % 4 + 1]
		end
	end
	local own, given, add = m.kit, {}, {}
	for _, it in p.items do
		if it.kit == "WINGS" then
			f.fly = true
		else
			table.insert(given, it.kit)
		end
		table.move(it.attacks, 1, #it.attacks, #add + 1, add)
	end
	for _, x in p.traits do
		local t = x.t
		for k, v in t.add do
			f.stats[k] = math.max(1, f.stats[k] + v)
		end
		if t.color and not x.prep then
			f.colors[1] = t.color
			if m.mon then
				f.skin = t.color
			end
		end
		if t.color2 then
			f.colors[2] = t.color2
		end
		f.scale *= t.scale or 1
		f.wide *= t.wide or 1
		f.fly = f.fly or t.fly == true
		if t.element then
			p.el = p.el or t.element
		end
		table.move(t.kit, 1, #t.kit, #given + 1, given)
		if not (p.secondLead and #t.attacks > 0) then
			table.move(t.attacks, 1, #t.attacks, #add + 1, add)
		end
	end
	if s then -- второе слово отдаёт вещь, приём и цвет: «кот робот», «торнадо из коров»
		for k, name in s.kit do
			if s.role or k <= 2 then
				table.insert(given, name)
			end
		end
		f.colors[2] = s.colors[1]
		local a = s.attacks[1]
		if p.secondLead then
			table.insert(add, { name = "залп " .. (p.secondWord :: string), en = (p.secondWord :: string) .. " volley", kind = "shot", element = s.element })
		else
			table.insert(add, { name = a.name, en = a.en, kind = a.kind, element = a.element or s.element })
		end
		f.element = f.element or s.element
		for _, k in Rules.KEYS do
			f.stats[k] = f.stats[k] * 0.65 + s.stats[k] * 0.35
		end
		if s.fly and s.plan ~= "thing" then
			f.fly = true
		end
	end
	local first = table.clone(m.attacks[1])
	if p.el then
		local paint = Numbers.elements[p.el][2]
		if not m.element then
			f.colors[2] = paint
		elseif m.element ~= p.el then
			f.colors[1] = paint
		end
		f.element = p.el
		first.element = p.el
		if p.el == "metal" then
			f.stats.armor += 2
		end
		if m.element ~= p.el or #own == 0 then
			table.insert(given, 1, (EL_KIT :: any)[p.el])
		end
	end
	local all = { first }
	table.move(add, 1, #add, 2, all)
	table.move(m.attacks, 2, #m.attacks, #all + 1, all)
	f.attacks = {}
	for k = 1, math.min(3, #all) do
		f.attacks[k] = { name = if p.en and all[k].en then all[k].en else all[k].name, kind = all[k].kind, element = all[k].element }
	end
	f.kit = { own[1] }
	table.move(given, 1, #given, #f.kit + 1, f.kit)
	table.move(own, 2, #own, #f.kit + 1, f.kit)
	f.scale = math.min(1.6, math.max(0.65, f.scale))
	f.unknown = p.unknown
	return f
end

return Lexicon
