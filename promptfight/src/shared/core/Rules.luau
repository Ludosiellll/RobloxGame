--!strict
-- Боец: из любого описания получается годный. Тот же код, что prototypes/prompt-fight/core.js; сверка — tests/Golden.spec.luau.
local Kits = require("../data/Kits")
local Numbers = require("../data/Numbers") :: any
local Text = require("./Text")
local Traits = require("../data/Traits") :: any

export type Part = { s: string, on: string, at: { number }, size: { number }, rot: { number }, c: string, glow: boolean }
export type Attack = { name: string, kind: string, el: string }
export type Stats = { hp: number, power: number, speed: number, armor: number }
export type Fighter = {
	name: string, plan: string, fly: boolean, scale: number, wide: number, neck: number, nowings: boolean, body: string, skin: string?, eyes: number,
	element: string, colors: { string }, kit: { string }, extra: { Part }, stats: Stats, attacks: { Attack }, edge: number, tune: number, glitches: { string },
	headless: string?, derp: boolean?, flip: boolean?, limp: boolean?, headScale: number?,
}
export type Levels = { context: number, size: number, training: number, gpu: number }

local Rules = {}
local PLANS = Text.set("beast dragon biped bird serpent blob machine thing")
local KINDS = Text.set("melee shot beam slam swarm shield heal")
local ELEMENTS, STRONG, UP = Numbers.elements, Numbers.strong, Numbers.upgrades
local KEYS = { "hp", "power", "speed", "armor" }
Rules.KEYS = KEYS

local function clamp(v: number, a: number, b: number): number
	return math.min(b, math.max(a, v))
end
local function num(v: any, d: number): number
	return if type(v) == "number" and v == v and math.abs(v) < math.huge then v else d
end
-- как Math.round: половина вверх
local function round(v: number): number
	return math.floor(v + 0.5)
end
Rules.round = round

function Rules.against(a: string, b: string): number
	return if table.find(STRONG[a] or {}, b) then 1.2 elseif table.find(STRONG[b] or {}, a) then 0.87 else 1
end

-- величина линии прокачки на уровне 0–4
function Rules.value(line: string, level: number): number
	return UP[line].val[level + 1]
end

function Rules.maxWords(ai: string, up: Levels): number
	return Rules.value("context", up.context) + (if ai == "claw" then 2 else 0)
end

function Rules.elementOfWord(w: string): string?
	for _, k in Traits.notElements do
		if Text.starts(w, k) then
			return nil
		end
	end
	local n = Text.len(w)
	for _, row in Traits.elementStems do
		for _, k in row[2] do
			if Text.starts(w, k) then
				local kn = Text.len(k)
				if kn >= 4 or n <= kn + 5 and not (k == "лав" and n < 4) then
					return row[1]
				end
			end
		end
	end
	return nil
end

function Rules.elementOf(s: string): string?
	for _, w in Text.tokens(s) do
		local e = Rules.elementOfWord(w)
		if e then
			return e
		end
	end
	return nil
end

local function hex(c: any): boolean
	return type(c) == "string" and (c :: string):match("^#%x%x%x%x%x%x$") ~= nil
end

function Rules.normalize(raw: any, size: number, name: string?): Fighter
	raw = if type(raw) == "table" then raw else {}
	local st = raw.stats or {}
	local s, sum = {}, 0
	for i, k in KEYS do
		s[i] = clamp(num(st[k], 5), 1, 10)
		sum += s[i]
	end
	local budget = Numbers.budget[size + 1]
	local k, mean = budget / sum, budget / 4
	local stats: any = {}
	for i, key in KEYS do
		stats[key] = clamp(mean + (s[i] * k - mean) * 0.7, 1, 10) -- крайности сглажены: слово помогает, но не решает бой
	end
	local element = if ELEMENTS[raw.element] then raw.element else "normal"
	local colors = {}
	for i, d in { ELEMENTS[element][2], "#fff6e6", "#2b2b33" } do
		local c = raw.colors and raw.colors[i]
		colors[i] = if hex(c) then c else d
	end
	local extra: { Part } = {}
	local function add(p: any, on: string)
		local at = if hex(p.c) then p.c else colors[(tonumber(p.c) or 1) + 1] or colors[2]
		table.insert(extra, { s = p.s, on = on, at = p.at, size = p.size, rot = p.rot, c = at, glow = p.glow == true })
	end
	for _, p in raw.base or {} do
		add(p, "body")
	end
	local kit: { string } = {}
	for _, name in raw.kit or {} do -- вещей тем больше, чем крупнее модель
		if #kit < Rules.value("size", size) and Kits[name] and not table.find(kit, name) then
			table.insert(kit, name)
		end
	end
	for _, name in kit do
		for _, p in Kits[name].parts do
			add(p, Kits[name].on)
		end
	end
	local attacks: { Attack }, hits = {}, false
	for _, a in raw.attacks or {} do
		if #attacks < 3 and KINDS[a.kind] then
			table.insert(attacks, { name = Text.cut(a.name or "удар", 28), kind = a.kind, el = if ELEMENTS[a.element] then a.element else element })
			hits = hits or a.kind ~= "shield" and a.kind ~= "heal"
		end
	end
	if not hits then
		table.insert(attacks, 1, { name = "удар с разбега", kind = "melee", el = element })
	end
	if #attacks < 2 then
		table.insert(attacks, { name = "прыжок", kind = "slam", el = element })
	end
	attacks[4] = nil
	return {
		name = Text.cut(raw.name or name or "Боец", 26), plan = if PLANS[raw.plan] then raw.plan else "blob", fly = raw.fly == true,
		scale = clamp(num(raw.scale, 1), 0.65, 1.6), wide = clamp(num(raw.wide, 1), 0.8, 1.4), neck = clamp(num(raw.neck, 0), 0, 1.4),
		nowings = raw.nowings == true, body = if raw.body == "fish" or raw.body == "puddle" then raw.body else "round", skin = if hex(raw.skin) then raw.skin else nil,
		eyes = if raw.eyes == 3 then 3 else 2, element = element, colors = colors, kit = kit, extra = extra, stats = stats, attacks = attacks,
		edge = 0, tune = clamp(num(raw.tune, 0), -0.4, 0.5), glitches = {},
	}
end

-- ошибки ИИ видно на бойце
local GLITCHES: { { any } } = {
	{ "вместо головы дорожный конус", function(f: Fighter) f.headless = "cone" end },
	{ "вместо головы тостер", function(f: Fighter) f.headless = "toaster" end },
	{ "лишняя нога на спине", function(f: Fighter)
		table.insert(f.extra, { s = "cyl", on = "body", at = { 0.1, 2.05, -0.2 }, size = { 0.24, 0.9, 0.24 }, rot = { 0, 0, 12 }, c = f.colors[1], glow = false })
		table.insert(f.extra, { s = "box", on = "body", at = { 0, 2.5, -0.1 }, size = { 0.3, 0.16, 0.46 }, rot = { 0, 0, 12 }, c = f.colors[2], glow = false })
	end },
	{ "глаза смотрят в разные стороны", function(f: Fighter) f.derp = true end },
	{ "голова перевёрнута", function(f: Fighter) f.flip = true end },
	{ "три глаза", function(f: Fighter) f.eyes = 3 end },
	{ "половина бойца розовая", function(f: Fighter) f.colors = { f.colors[1], "#ff8fc0", "#ff8fc0" } end },
	{ "ноги разной длины", function(f: Fighter) f.limp = true end },
	{ "крошечная голова", function(f: Fighter) f.headScale = 0.5 end },
	{ "огромная голова", function(f: Fighter) f.headScale = 1.6 end },
}

function Rules.hallucinate(f: Fighter, ai: string, training: number, r: () -> number): Fighter
	local want = Rules.value("training", training) + (if ai == "gpd" then 0.5 else 0)
	local pool = table.clone(GLITCHES)
	while want > 0 and #pool > 0 do
		if r() < math.min(1, want) then
			local g = table.remove(pool, math.floor(r() * #pool) + 1) :: any
			g[2](f)
			table.insert(f.glitches, g[1])
		end
		want -= 1
	end
	return f
end

return Rules
