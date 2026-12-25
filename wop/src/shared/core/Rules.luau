--!strict
-- Боец: тип и сборка из описания, которое собрал Lexicon. Из любого описания получается годный, общая сила у всех одна.
local Effects = require("../data/Effects")
local Even = require("../data/Even") :: { [string]: number }
local Guards = require("../data/Guards")
local N = require("../data/Numbers")
local Special = require("./Special")
local Text = require("./Text")
local Traits = require("../data/Traits")
local Types = require("../Types")

type Order = Types.Order
export type Move = { key: string, kind: string, el: string, name: string, en: string, item: boolean?, thing: string?, blink: boolean? } -- item: приём вещи; thing: чем летит, модель — core/Shot; blink: рывок с исчезновением; kind — вид движения, список в docs/EVENTS.md
export type Orders = { hit: number, guard: number, dodge: number }
export type Fighter = {
	name: string, id: string?, plan: string, body: string?, fly: boolean, nowings: boolean, scale: number, wide: number, neck: number, eyes: number, heads: number?, skin: string?,
	mount: string?, clear: number?, pair: string?, me: boolean?, -- на ком едет: id тела или broom; прозрачность 0…1; вещь во второй руке; это сам игрок
	colors: { string }, painted: boolean, kit: { string }, mat: string?, stuff: string?, element: string, char: string?, mood: string, place: string?, count: number,
	unknown: string?, guess: boolean, typo: boolean, words: number, tags: { [string]: boolean },
	moves: { hit: Move, guard: Move, dodge: Move }, special: Special.Special, star: Order, lean: Orders, build: number, hp: number, plus: Orders, cost: number, gift: string?, even: number, -- поправка силы тела, чтобы все тела были равны
}

local Rules = {}
local PLANS = Text.set("beast dragon biped bird serpent blob machine thing")
local ELEMENTS: { [string]: any } = N.elements
-- чем боец отвечает на удар и как уходит в сторону
local GUARD = Text.set("shield heal")
local FAR = Text.set("shot throw beam cast swarm")
Rules.FAR = FAR

function Rules.elementOfWord(w: string): string?
	for _, k in Traits.notElements do
		if Text.starts(w, k) then
			return nil
		end
	end
	local n, latin = Text.len(w), Text.latin(w)
	for _, row in Traits.elementStems do
		for _, k in row[2] :: { string } do
			if Text.starts(w, k) then
				local kn = Text.len(k)
				if n == kn or kn >= 4 and (not latin or n <= kn + 6) or not latin and n <= kn + 4 and not (k == "лав" and n < 4) then
					return row[1] :: string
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

-- три приёма тела разложены по приказам: самый сильный — «Бей», защита или стойка — «Закройся», оставшийся — «Обойди»
function Rules.moves(list: { any }, el: string, own: { string }?): { hit: Move, guard: Move, dodge: Move }
	local all: { Move } = {}
	for k, a in list do
		local m: any = { key = a.key or a.en, kind = a.kind, el = a.element or el, name = a.name, en = a.en, thing = a.thing }
		all[k] = m
	end
	local function take(fit: (Move) -> boolean): Move?
		for k, a in all do
			if fit(a) then
				return table.remove(all, k)
			end
		end
		return nil
	end
	local guard = take(function(a)
		return GUARD[a.kind] == true
	end)
	local hit: Move = take(function(a)
		return not FAR[a.kind]
	end) or table.remove(all, 1) or { key = "headbutt", kind = "melee", el = el, name = "бодание", en = "headbutt" }
	local dodge: Move = table.remove(all, 1) or { key = "dash", kind = "charge", el = el, name = "рывок сбоку", en = "side dash" }
	guard = guard or table.remove(all, 1) or { key = "counter", kind = "counter", el = el, name = if own then own[1] else "ответный удар", en = if own then own[2] else "counter" }
	return { hit = hit, guard = guard :: Move, dodge = dodge }
end

-- Слово-стихия переделывает приёмы тела: «ледяной дракон» дышит льдом, а не огнём, и бьёт когтями со льдом
local ALIVE = Text.set("beast dragon bird serpent biped")
function Rules.turn(list: { any }, el: string, plan: string): { any }
	local x = (Effects.el :: any)[el]
	if not x then
		return list
	end
	local out, far, near = {}, false, false
	for k, a in list do
		local b = table.clone(a)
		b.element = el
		if a.element ~= el and not GUARD[a.kind] then
			local single = not a.name:find(" ")
			if FAR[a.kind] and not far and (a.element or a.kind == "beam") then
				far = true
				local name = if ALIVE[plan] then x.breath else x.ray
				b.name, b.en, b.kind, b.thing = name[1], name[2], "beam", nil
			elseif single then
				b.name, b.en = `{a.name} {x.with[1]}`, `{x.with[2]} {a.en}`
			elseif not near then
				near = true
				b.name, b.en = x.adj[1] .. (if FAR[a.kind] then " залп" else " удар"), x.adj[2] .. (if FAR[a.kind] then " volley" else " strike")
			end
		end
		b.key = b.en
		out[k] = b
	end
	return out
end

-- звезда и телосложение от тела: крепкий держит, сильный бьёт, быстрый обходит
local MEAN = { hit = 6.7, guard = 5.2, dodge = 5.8 }
local ORDERS: { Order } = { "hit", "guard", "dodge" }
function Rules.shape(s: any): (Order, number)
	local by = { hit = s.power / MEAN.hit, guard = (s.hp + s.armor) / 2 / MEAN.guard, dodge = s.speed / MEAN.dodge }
	local best: Order = "hit"
	for _, o in ORDERS do
		if (by :: any)[o] > (by :: any)[best] then
			best = o
		end
	end
	local tough = (s.hp + s.armor - s.power - s.speed + 1.8) * 1.1
	return best, math.clamp(math.floor(100 + tough + 0.5), N.build[1], N.build[2])
end

function Rules.fighter(raw: any): Fighter
	local el = if ELEMENTS[raw.element] then raw.element else "normal"
	local star, build = Rules.shape(raw.stats)
	local colors = {}
	for i, d in { ELEMENTS[el][2], "#fff6e6", "#2b2b33" } do
		colors[i] = raw.colors[i] or d
	end
	local moves = Rules.moves(if raw.turn then Rules.turn(raw.attacks, el, raw.plan) else raw.attacks, el, raw.id and Guards[raw.id])
	for _, m in raw.moves or {} do -- приём из слова меняет один приказ
		(moves :: any)[m.order] = { key = m.key or m.en, kind = m.kind, el = m.element or el, name = m.name, en = m.en, item = m.item, thing = m.thing, blink = m.blink }
	end
	for _, m in moves :: any do -- бросок и выстрел без стихии не бывает пустым
		if (m.kind == "throw" or m.kind == "shot") and m.el == "normal" then
			m.thing = m.thing or "rock"
		end
	end
	local f: Fighter = {
		name = Text.cut(raw.name, 26), id = raw.id, plan = if PLANS[raw.plan] then raw.plan else "blob", body = raw.body, fly = raw.fly == true, nowings = raw.nowings == true,
		scale = math.clamp(raw.scale or 1, 0.65, 1.6), wide = math.clamp(raw.wide or 1, 0.8, 1.4), neck = math.clamp(raw.neck or 0, 0, 1.4), eyes = raw.eyes or 2, heads = raw.heads, skin = raw.skin,
		mount = raw.mount, clear = raw.clear, pair = raw.pair, me = raw.me,
		colors = colors, painted = raw.painted == true, kit = raw.kit, mat = raw.mat, stuff = raw.stuff, element = el, char = raw.char, mood = raw.mood or "calm", place = raw.place, count = raw.count or 1,
		unknown = raw.unknown, guess = raw.guess == true, typo = raw.typo == true, words = raw.words or 1, tags = raw.tags,
		moves = moves, special = nil :: any, star = star, lean = raw.lean or { hit = 1, guard = 1, dodge = 1 }, build = build, hp = 0, gift = raw.gift, plus = raw.plus or { hit = 0, guard = 0, dodge = 0 }, cost = raw.cost or 0, even = 1 + (Even[raw.id or ""] or 0) / 1000,
	}
	-- след стихии и польза вещи не бесплатны: на столько же процентов слабее урон, иначе сила бойцов разная
	local price = N.giftCost[f.gift or ""] or 0
	for _, m in moves :: any do
		price += if N.effect[m.el] then N.effect[m.el].cost else 0
	end
	f.even -= price / 100
	f.hp = N.hp * build / 100 - f.cost
	local t = f.tags
	t[el] = true
	-- метка есть или её нет: false в таблице связи приняли бы за метку
	t.flying = if t.flying or f.fly then true else nil :: any
	t.small = if t.small or f.scale <= 0.8 then true else nil :: any
	t.giant = if t.giant or f.scale >= 1.35 then true else nil :: any
	t.heavy = if t.heavy or f.scale >= 1.25 then true else nil :: any
	if FAR[moves.hit.kind] or FAR[moves.dodge.kind] and FAR[moves.guard.kind] then
		t.shooter = true
	else
		t.close = true
	end
	f.special = Special.of(f)
	return f
end

return Rules
