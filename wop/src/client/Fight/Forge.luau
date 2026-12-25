--!strict
-- Лепка на ринге: пока сервер ждёт модель, боец сидит в картонной коробке. Туда кидают слова промпта, коробка прыгает, из неё лезут кулаки, ноги и глаза,
-- хозяин стучит по экрану и копит заряд. Модель пришла — коробку разрывает, детали бойца собираются в воздухе.
-- Письма канала Match: ("dream", бой, кто, "wait" | "out" | "swap", at, ok) — docs/SERVER.md, «Лепка бойцов».
-- Заряд только красит первый удар (Play, RUN.hit): серверу его не шлём, на итог он не влияет.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Entry = require("./Entry")
local Fx = require("../Fx")
local Kit = require("./PowerKit")
local Look = require("./Look")
local Pool = require("./Pool")
local Power = require("./Power")
local Puppet = require("../Puppet") :: any
local Shout = require("./Shout")
local State = require("../State")
local Weight = require("./Weight")
local Words = require("./Words")

type D = Duel.Duel
type Flying = { t: Words.Tag, from: Vector3, at: number, fly: number, arc: number }
type Piece = { p: BasePart, to: CFrame, from: CFrame, at: number, landed: boolean }
type Forge = {
	who: number, t: number, edge: number, span: number, out: number?, tags: { Flying }, thrown: number, words: { string }, act: any, taps: number, jolt: number, mouth: Vector3, front: Vector3, heart: Vector3, sign: Words.Tag?,
	pieces: { Piece }, shown: boolean, posed: boolean, named: Words.Tag?, entry: string?, said: number, color: Color3,
}
local Forge = {}
local V, cf, turn = Vector3.new, CFrame.new, CFrame.Angles
local tr = State.tr
local GOLD, CARD, TAPE, DARK, INK, WHITE = Color3.fromHex("#ffd23c"), Color3.fromHex("#c98f52"), Color3.fromHex("#ecd3a4"), Color3.fromHex("#4a2f1a"), Color3.fromHex("#23262b"), Color3.new(1, 1, 1)
Forge.FULL = 18 -- столько ударов по экрану до полного заряда
-- показ выхода: когда долетают части, вспышка, поза с именем, конец
Forge.FIT, Forge.FLASH, Forge.POSE, Forge.END = 0.9, 1.05, 1.95, 2.9

-- коробка по виду бойца: ширина, высота, глубина
local BOX: { [string]: Vector3 } = { person = V(2.2, 2.5, 1.8), beast = V(3, 2, 2), winged = V(2.8, 2.4, 2), car = V(3.1, 1.9, 2.1), thing = V(2.3, 2.3, 1.9) }
local PLAN: { [string]: string } = { biped = "person", beast = "beast", dragon = "winged", bird = "winged", machine = "car" }
function Forge.kind(plan: string?): string
	return PLAN[plan or ""] or "thing"
end

local function list(d: D): { [number]: Forge }
	local l = d.fx.forge
	if not l then
		l = {}
		d.fx.forge = l
	end
	return l
end
function Forge.of(d: D, who: number): Forge?
	return list(d)[who]
end

-- пол под коробкой, лицом к зрителю
local function base(d: D, who: number): CFrame
	local a = d.A[who]
	return d.cf * cf(a.x * d.u, 0, a.z * d.u) * turn(0, (if d.cam > 0 then 0 else math.pi) - a.side * 0.35 * d.cam, 0)
end
-- слова обычного рождения летят в коробку
function Forge.slot(d: D, who: number, _: number): Vector3
	return (Forge.of(d, who) :: Forge).mouth
end
local function throw(d: D, w: Forge, text: string, from: Vector3, fly: number, arc: number)
	if not d.near or #w.tags >= 3 then
		return
	end
	local t = Words.take(text, from, math.min(0.8, 4 / Words.wide(text)) * d.u, w.color)
	if t then
		w.thrown += 1
		table.insert(w.tags, { t = t, from = from, at = w.t, fly = fly, arc = arc })
	end
end
function Forge.word(d: D, who: number, _: number, text: string, from: Vector3)
	throw(d, Forge.of(d, who) :: Forge, text, from, 0, 0)
end

local function free(w: Forge)
	Acts.stop(w.act)
	w.act = nil
	for _, x in w.tags do
		Words.free(x.t)
	end
	table.clear(w.tags)
	for _, x in w.pieces do
		x.p:Destroy()
	end
	table.clear(w.pieces)
	if w.named then
		Words.free(w.named)
	end
	if w.sign then
		Words.free(w.sign)
	end
	w.named, w.sign = nil, nil
end

-- Пока ждём, в коробке кто-то живёт: сценки идут по кругу и к концу всё чаще.
local GAGS = { "fist", "eyes", "hop", "feet", "roll", "steam" }
local LAST: { [string]: number } = { fist = 1.3, eyes = 2, hop = 1.1, feet = 2, roll = 1.2, steam = 1.3 }
local BURST = 0.26 -- на этой секунде выхода коробку рвёт

local function box(d: D, w: Forge, x: Acts.Act): (t: number, k: number, dt: number) -> ()
	local a = d.A[w.who]
	local full = BOX[Forge.kind(a.f.plan)] * math.clamp(a.h / 3.4, 0.8, 1.3)
	local tiny, skin = V(0.1, 0.1, 0.1), CARD:Lerp(w.color, 0.6)
	local function card(color: Color3, mat: Enum.Material?): Pool.Bit
		return x.bit("box", tiny, color, mat)
	end
	local body, hole, tape, band = card(CARD), card(DARK), card(TAPE), card(w.color)
	local flaps = { card(CARD:Lerp(DARK, 0.12)), card(CARD:Lerp(DARK, 0.12)) }
	local seams = { card(GOLD, Enum.Material.Neon), card(GOLD, Enum.Material.Neon) }
	local limb, fist = x.bit("cyl", tiny, skin), x.bit("ball", tiny, skin)
	local eyes = { x.bit("ball", tiny, WHITE), x.bit("ball", tiny, WHITE) }
	local dots = { x.bit("ball", tiny, INK), x.bit("ball", tiny, INK) }
	local feet = { x.bit("ball", tiny, w.color:Lerp(INK, 0.35)), x.bit("ball", tiny, w.color:Lerp(INK, 0.35)) }
	local disc = x.bit("cyl", tiny, GOLD, Enum.Material.Neon, 0.35)
	local sparks, all = {}, { limb, fist, eyes[1], eyes[2], dots[1], dots[2], feet[1], feet[2], hole, tape, band, seams[1], seams[2] }
	for i = 1, 6 do
		sparks[i] = x.bit("ball", tiny, GOLD, Enum.Material.Neon)
	end
	local gag: string, began: number, next: number, turnNo: number, beat: number = "", 0, 3.4 + w.who * 0.9, w.who * 2, 0
	local fell, torn, rip = false, false, CFrame.identity
	local u = d.u
	local function thud(p: Vector3, k: number)
		w.jolt = math.max(w.jolt, k)
		Fx.puff(p, 3, TAPE, u, 0.8, 0.9)
		Duel.sound(d, "block", 0.8 + k * 0.3, 0.35 + k * 0.4)
	end
	return function(t: number, _: number, dt: number)
		w.jolt *= math.exp(-dt * 9)
		local charge = math.min(1, w.taps / Forge.FULL)
		local out = if w.out then State.now() - w.out else -1
		local ground = base(d, w.who)
		if out >= BURST then -- разорвало: стенки летят в стороны
			if not torn then
				torn = true
				for _, b in all do
					Kit.away(b)
				end
				Fx.star(w.heart, WHITE, 2.6 * u, 11)
				Fx.puff(w.heart, 6, TAPE, u, 1.2, 1.5)
				Duel.punch(d, V(0, 0.4, 0), 0.4)
				Duel.sound(d, "boom", 1.5, 0.7)
			end
			local q = out - BURST
			for i, b in { flaps[1], flaps[2], body, disc } do
				local way = math.pi * (0.25 + i * 0.5)
				local go = V(math.cos(way) * 7, 6.5 + i % 2 * 2, math.sin(way) * 4 - 2) * q - V(0, 11 * q * q, 0)
				Kit.put(b, rip * cf(go * u) * turn(q * 7 + i, q * 5, q * 6 * (i % 2 * 2 - 1)), V(full.X * 0.8, full.Y * 0.7, 0.08) * u * math.clamp((0.8 - q) * 4, 0, 1))
			end
			for _, b in sparks do
				Kit.away(b)
			end
			return
		end
		local swell = if out > 0 then out / BURST else 0

		-- падает сверху, потом живёт
		local drop = math.clamp((t - 0.35) / 0.32, 0, 1)
		if drop >= 1 and not fell then
			fell = true
			thud(ground.Position, 1)
			Duel.punch(d, V(0, -0.4, 0), 0.2)
		end
		local hurry = math.clamp(w.t / w.span, 0, 1)
		if gag == "" and t > next and swell == 0 then
			turnNo += 1
			gag, began, beat = GAGS[turnNo % #GAGS + 1], t, 0
		end
		local g = if gag == "" then 0 else (t - began) / LAST[gag]
		if g >= 1 then
			gag, next, g = "", t + 1.5 - hurry, 0
		end
		local bell = math.sin(g * math.pi)
		local up, side, tilt, open, shake = 0, 0, 0, 0.35 + 0.12 * math.sin(t * 5), 0.012 + 0.03 * hurry + w.jolt * 0.07 + swell * 0.12
		if #w.tags > 0 then
			open = 1.9
		end
		local step: number = 0 -- раз в удар сценки: стук, пыль
		if gag == "hop" then
			up = math.abs(math.sin(g * math.pi * 2)) * 0.9
			step = math.floor(g * 2)
		elseif gag == "roll" then
			tilt = math.sin(math.min(1, g * 1.25) * math.pi) * 0.42
			step = if g > 0.8 then 1 else 0
		elseif gag == "feet" then
			up, side, tilt = 0.42 * Kit.smooth(bell * 3), math.sin(g * math.pi * 2) * 0.8, math.sin(g * 40) * 0.05
		elseif gag == "steam" then
			shake += 0.07 * bell
			open = 0.5 + 0.6 * math.abs(math.sin(t * 22))
			step = math.floor(g * 6)
		elseif gag == "eyes" then
			open = math.max(open, 1.7 * math.min(1, bell * 2))
		elseif gag == "fist" then
			step = math.floor(g * 3 + 0.5)
			tilt = -0.07 * math.abs(math.sin(g * math.pi * 3))
		end
		-- к врагу: ось X коробки может смотреть и от него
		local foe = d.cf:VectorToWorldSpace(V(-a.side, 0, 0))
		local to = if ground.RightVector:Dot(foe) > 0 then 1 else -1
		local fat = 1 + 0.16 * w.jolt + 0.2 * swell
		local s = V(full.X * fat, full.Y * (1 - 0.2 * w.jolt + 0.2 * swell), full.Z * fat) * u * (if t < 0.35 then 0 else 1)
		local floor = ground * cf(side * u, (up + (1 - drop * drop) * 9) * u, 0)
		local edge = to * s.X / 2 -- кренится через ближний к врагу угол
		local at = floor * cf(edge, 0, 0) * turn(0, 0, -to * tilt) * cf(-edge, 0, 0) * turn(math.sin(t * 47) * shake, math.sin(t * 3) * 0.03, math.sin(t * 53) * shake)
		w.mouth, w.heart, w.front = (at * cf(0, s.Y + 0.5 * u, 0)).Position, (at * cf(0, s.Y / 2, 0)).Position, (at * cf(0, s.Y * 0.52, s.Z / 2 + 0.3 * u)).Position
		rip = at * cf(0, s.Y / 2, 0)
		if step > beat then
			beat = step
			if gag == "steam" then
				Fx.puff(w.mouth, 2, WHITE, u, 0.7, 1.4)
				Duel.sound(d, "pop", 0.7, 0.3)
			else
				thud(if gag == "fist" then w.heart + foe * (s.X / 2 + 1.2 * u) else floor.Position, 0.55)
			end
		end

		Kit.put(body, rip, s)
		Kit.put(hole, at * cf(0, s.Y, 0), V(s.X * 0.93, 0.05 * u, s.Z * 0.93))
		Kit.put(tape, at * cf(0, s.Y / 2, 0), V(0.34 * u, s.Y * 0.995, s.Z + 0.05 * u))
		Kit.put(band, at * cf(0, 0.17 * u, 0), V(s.X + 0.06 * u, 0.3 * u, s.Z + 0.06 * u))
		for i, b in flaps do
			local e = i * 2 - 3
			Kit.put(b, at * cf(e * s.X / 2, s.Y + 0.04 * u, 0) * turn(0, 0, -e * open) * cf(-e * s.X / 4, 0, 0), V(s.X / 2, 0.07 * u, s.Z))
		end
		for i, b in seams do -- трещины светятся тем выше, чем полнее заряд
			local e = i * 2 - 3
			Kit.put(b, at * cf(e * s.X * 0.31, s.Y * charge / 2, s.Z / 2 + 0.02 * u) * turn(0, 0, e * 0.09), V(0.09 * u, s.Y * charge * 0.96, 0.05 * u))
		end

		local reach = if gag == "fist" then math.abs(math.sin(g * math.pi * 3)) else 0
		if reach > 0.05 then
			local from, far = w.heart + V(0, 0.2 * u, 0), w.heart + V(0, 0.35 * u, 0) + foe * (s.X / 2 + 1.5 * reach * u)
			Kit.rope(limb, from, far, 0.4 * u)
			Kit.put(fist, cf(far), V(0.95, 0.9, 0.95) * u)
		else
			Kit.away(limb)
			Kit.away(fist)
		end
		local peek = if gag == "eyes" then math.min(1, bell * 2.2) else 0
		for i, b in eyes do
			local e = i * 2 - 3
			local ball = at * cf(e * 0.42 * u, s.Y + (peek * 1.1 - 0.5) * u, s.Z * 0.22)
			local blink = if math.abs(g - 0.55) < 0.03 then 0.15 else 1
			Kit.put(b, ball, V(0.82, 0.95 * blink, 0.7) * u * (if peek > 0 then 1 else 0))
			Kit.put(dots[i], ball * cf(math.sin(g * math.pi * 4) * 0.2 * u, 0, 0.27 * u), V(0.36, 0.42 * blink, 0.3) * u * (if peek > 0 then 1 else 0))
		end
		for i, b in feet do
			local e = i * 2 - 3
			local walk = if gag == "feet" then math.max(0, math.sin(g * 40) * e) * 0.3 else 0
			Kit.put(b, floor * cf(e * s.X * 0.22, (0.22 - up + walk) * u, s.Z * 0.25), if gag == "feet" and up > 0.1 then V(0.6, 0.45, 0.95) * u else Vector3.zero)
		end

		if w.sign == nil and fell and out < 0 and d.near then
			local text = tr(if d.mine == w.who then "Не стучать!" else "Хрупкое")
			w.sign = Words.take(text, w.front, math.min(0.62, full.X * 0.86 / Words.wide(text)) * u, INK)
		end
		if w.sign then
			Words.put(w.sign, w.front)
		end
		-- заряд: круг под коробкой растёт, искры бегут быстрее
		local foot = ground.Position + V(0, 0.05 * u, 0)
		local r = (1.6 + 2.8 * charge) * u * (1 + 0.05 * math.sin(t * (6 + charge * 20)) + w.jolt * 0.12)
		Kit.put(disc, cf(foot) * turn(0, 0, Kit.HALF), if w.taps > 0 then V(0.05 * u, r, r) else Vector3.zero)
		for i, b in sparks do
			local q = t * (2 + charge * 7) + i / 6 * math.pi * 2
			Kit.put(b, cf(foot + V(math.cos(q) * r * 0.6, (0.4 + (i % 3) * 0.9 * charge) * u, math.sin(q) * r * 0.6)), if w.taps >= i * 2 then Vector3.one * (0.16 + 0.2 * charge) * u else Vector3.zero)
		end
	end
end

-- at — крайний срок по часам сервера
function Forge.wait(d: D, who: number, at: number)
	local a = d.A[who]
	local old = Forge.of(d, who)
	if old or a.gone then
		return
	end
	local m = if who == 1 then d.m.a else d.m.b
	local span = math.max(1, at - State.now())
	local w: Forge = {
		who = who, t = 0, edge = at, span = span, out = nil, tags = {}, thrown = 0, words = d.words[who], act = nil, taps = 0, jolt = 0, mouth = Vector3.zero, front = Vector3.zero, heart = Vector3.zero, sign = nil, pieces = {}, shown = false, posed = false, named = nil, entry = nil, said = 0, color = State.color(m.ai),
	}
	list(d)[who] = w
	a.x, a.z, a.hidden, a.still = a.side * 2.3, 0, true, true
	d.busy = math.max(d.busy, d.t + span)
	local at0 = base(d, who) * cf(0, 2.8 * d.u, 0)
	w.mouth, w.heart, w.front = at0.Position, at0.Position, at0.Position
	w.act = Acts.add(d, math.huge, function(x)
		return box(d, w, x)
	end)
end

-- выход: at — когда показать, ok — с моделью или запасным телом
function Forge.out(d: D, who: number, at: number, ok: boolean)
	local a = d.A[who]
	if a.gone then
		return
	end
	local own = table.clone(a.own)
	own.dream = if ok then Look.wish(if who == 1 then d.m.a else d.m.b) else nil
	Actor.swap(a, own)
	local w = Forge.of(d, who)
	if not w then
		return
	elseif State.now() > at + Forge.END or not d.near then
		Forge.finish(d, who)
		return
	end
	w.out = at
	d.busy = math.max(d.busy, d.t + math.max(0, at - State.now()) + Forge.END)
end
-- модель догнала между стычками
function Forge.swap(d: D, who: number, at: number)
	Duel.cue(d, math.max(0, at - State.now()), function()
		local a = d.A[who]
		if a.gone then
			return
		end
		local own = table.clone(a.own)
		own.dream = Look.wish(if who == 1 then d.m.a else d.m.b)
		if d.near then
			local p, color = Duel.body(d, who, 0.5), State.color((if who == 1 then d.m.a else d.m.b).ai)
			Fx.star(p, Color3.new(1, 1, 1), 3 * d.u, 12)
			Fx.ring(Duel.point(d, a.x, 0.1, a.z), color, 3 * d.u, 0.45)
			Fx.puff(p, 9, color, d.u, 1.2, 1.3)
			Duel.sound(d, "chime", 1.2, 0.8)
		end
		Puppet.squash(a.P, 0.9)
		Actor.swap(a, own)
	end)
end

-- снять всё и оставить готового бойца
function Forge.finish(d: D, who: number)
	local w = Forge.of(d, who)
	if not w then
		return
	end
	list(d)[who] = nil
	free(w)
	if not next(list(d)) and d.shot and d.shot.kind == "close" and d.shot.left > 5 then
		d.shot = nil
	end
	local a = d.A[who]
	a.hidden, a.still = false, false
	if w.taps > 0 then
		d.fx.charge = d.fx.charge or {}
		d.fx.charge[who] = math.min(1, w.taps / Forge.FULL)
	end
end
function Forge.stop(d: D)
	for who in table.clone(list(d)) do
		Forge.finish(d, who)
	end
end

-- хозяин стучит по экрану
function Forge.tap(d: D?): boolean
	local w = if d and d.mine then Forge.of(d, d.mine) else nil
	if not d or not w or w.out and State.now() > w.out or w.taps >= Forge.FULL then
		return false
	end
	w.taps += 1
	w.jolt = 1
	local k = w.taps / Forge.FULL
	local p = w.front + V(math.sin(w.taps * 2.4) * 0.8, math.cos(w.taps * 1.7) * 0.7, 0) * d.u
	Fx.star(p, GOLD, (0.8 + k) * d.u, 7)
	Fx.puff(p, 2, GOLD, d.u, 0.6, 0.9)
	Duel.punch(d, V(0, -0.3, 0), 0.08 + 0.12 * k)
	Duel.sound(d, "hit_metal", 0.7 + k * 0.9, 0.6)
	if w.taps == Forge.FULL then
		Fx.ring(base(d, w.who).Position + V(0, 0.1 * d.u, 0), GOLD, 5 * d.u, 0.6)
		Fx.light(p, GOLD, 5, 18 * d.u, 0.4)
		Duel.sound(d, "charge", 1.4, 1)
		Duel.caption(d, tr("Заряд полный! Первый удар будет громким"), GOLD, true)
	end
	return true
end

-- Детали готового тела вылетают из коробки и садятся на суставы. Летят копии, сам боец до вспышки спрятан.
local function gather(d: D, w: Forge)
	local a = d.A[w.who]
	local P = a.P
	local n: { { p: BasePart, q: any, v: number } } = {}
	for i, q in P.rig.pieces do
		local p = P.parts[i]
		if p and p.Transparency < 0.9 then
			table.insert(n, { p = p, q = q, v = q.size.X * q.size.Y * q.size.Z * (if q.dream then 1000 else 1) })
		end
	end
	table.sort(n, function(x: any, y: any): boolean
		return x.v > y.v
	end)
	local at = d.cf * cf(a.x * d.u, 0, a.z * d.u) * turn(0, -a.side * math.pi / 2, 0)
	local u = P.unit * P.k
	local total = math.min(#n, if Pool.small then 10 else 14)
	for i = 1, total do
		local x = n[i]
		local copy = x.p:Clone()
		copy.Size = x.q.size * u
		copy.Parent = d.folder
		local pose = P.F[x.q.node] * x.q.cf
		table.insert(w.pieces, { p = copy, to = at * (cf(pose.Position * u) * pose.Rotation), from = cf(w.heart) * turn(i * 2.4, i * 4.8, 0), at = BURST + (i - 1) / total * (Forge.FIT - BURST - 0.28), landed = false })
	end
end

local function title(d: D, who: number): string
	local m = if who == 1 then d.m.a else d.m.b
	local text = m.prompt
	if (utf8.len(text) or 99) > 28 then -- длинный промпт: первые слова, сколько влезло
		local out = ""
		for word2 in text:gmatch("%S+") do
			if (utf8.len(out .. word2) or 99) > 26 then
				break
			end
			out ..= (if out == "" then "" else " ") .. word2
		end
		local first, tail = out:match("^(.-)%s+(%S+%s+%S+)$")
		if first and tail and first ~= "" and (utf8.len(tail:match("^%S+") or "") or 9) <= 3 then -- «Ниндзя с оранжевыми» обрывается: лучше просто «Ниндзя»
			out = first
		end
		text = if out == "" then m.nick else out
	end
	return Shout.big(text)
end

-- табличка с именем у ног: над головой великана её закрыли бы полосы здоровья
local function narrow(): boolean -- телефон стоймя
	local cam = workspace.CurrentCamera
	return cam ~= nil and cam.ViewportSize.X < cam.ViewportSize.Y
end
local function plate(d: D, who: number, g: number): Vector3
	local a = d.A[who]
	return Duel.point(d, a.x, 0.75 * g - 0.4 * (1 - g), a.z + d.cam * (a.r + 0.9))
end
local function show(d: D, w: Forge, t: number)
	local a = d.A[w.who]
	if t < Forge.FLASH then
		if #w.pieces == 0 then
			gather(d, w)
			Duel.sound(d, "charge", 1.2, 0.9)
			Duel.look(d, "glitch", w.who, Forge.END) -- сначала он один крупно, потом оба
			for _, x in w.tags do
				Words.free(x.t)
			end
			table.clear(w.tags)
			if w.sign then
				Words.free(w.sign)
				w.sign = nil
			end
		end
		for i, x in w.pieces do
			local q = math.clamp((t - x.at) / 0.26, 0, 1)
			local e = q * q * (3 - 2 * q)
			local over = if q >= 1 then math.exp(-(t - x.at - 0.26) * 16) * math.sin((t - x.at) * 60) * 0.07 * d.u else 0
			Pool.shift(x.p, if t < x.at then Pool.AWAY else x.from:Lerp(x.to, e) + V(0, over + math.sin(e * math.pi) * (1.4 + i % 3 * 0.7) * d.u, 0))
			if q >= 1 and not x.landed then
				x.landed = true
				Fx.star(x.to.Position, Color3.new(1, 1, 1), 0.9 * d.u, 6)
				Duel.sound(d, "block", 0.9 + i * 0.05, 0.6)
			end
		end
	elseif not w.shown then -- вспышка, встал
		w.shown = true
		for _, x in w.pieces do
			x.p:Destroy()
		end
		table.clear(w.pieces)
		Acts.stop(w.act)
		w.act = nil
		local charge = math.min(1, w.taps / Forge.FULL)
		a.hidden = false
		local p = Duel.body(d, w.who, 0.5)
		if w.entry then
			Entry.start(d, w.who, w.entry, a.f.scale or 1)
		end
		Actor.play(a, "born", { fade = 0 })
		Puppet.squash(a.P, 1.1)
		Puppet.flash(a.P)
		Fx.star(p, Color3.new(1, 1, 1), (3 + 2 * charge) * d.u, 13)
		Fx.ring(Duel.point(d, a.x, 0.1, a.z), w.color, (3 + 3 * charge) * d.u, 0.5)
		Fx.light(p, w.color, 6, 20 * d.u, 0.4)
		Fx.puff(p, 10, Color3.fromHex("#fbf3e4"), d.u, 1.3, 1.6)
		Fx.tint(0.12, 0.1, 0, nil, 6)
		Duel.cue(d, 0.12, function()
			Fx.tint(0, 0, 0, nil, 5)
		end)
		Duel.punch(d, V(0, -0.6, 0), 0.5 + Weight.quake(a.mass) * 2 + 0.4 * charge)
		Duel.sound(d, "boom", 1.2, 0.9)
	end
	if t >= Forge.POSE and not w.posed then -- поза и имя
		w.posed = true
		Actor.play(a, "taunt", { fade = 0.12 })
		local text = title(d, w.who)
		w.named = Words.take(text, plate(d, w.who, 0), math.min(0.9, (if narrow() then 4.4 else 10) / Words.wide(text)) * d.u, Power.color(d, w.who):Lerp(Color3.new(), 0.35))
		if w.named then
			w.named.gui.AlwaysOnTop = true
		end
		Power.ward(d, w.who, 0.4) -- и сразу видно, чем он силён
		Duel.sound(d, "chime", 1, 0.9)
	end
	if w.named then
		local g = Kit.pop((t - Forge.POSE) / 0.2)
		Words.put(w.named, plate(d, w.who, g))
	end
end

function Forge.step(d: D, dt: number)
	local l = d.fx.forge
	if not l then
		return
	end
	for who, w: Forge in table.clone(l) do
		w.t += dt
		local a = d.A[who]
		if w.out then
			local t = State.now() - w.out
			if t >= Forge.END then
				Forge.finish(d, who)
				continue
			elseif t >= 0 then
				show(d, w, t)
				continue
			end
		elseif State.now() > w.edge + 4 then -- письма о выходе нет: сервер ушёл вперёд
			Forge.finish(d, who)
			continue
		end
		-- фанаты закидывают слова обратно по одному
		if w.t > 3 and #w.words > 0 and #w.tags == 0 and math.floor(w.t / 2.1) ~= math.floor((w.t - dt) / 2.1) then
			local e = if w.thrown % 2 == 0 then 1 else -1
			local text = w.words[w.thrown % #w.words + 1]
			if (utf8.len(text) or 9) < 3 then -- «на», «в»: кидаем следующее
				text = w.words[(w.thrown + 1) % #w.words + 1]
			end
			throw(d, w, text, (base(d, who) * cf(e * 5 * d.u, 2.6 * d.u, -6 * d.u)).Position, 0.75, 2.6)
		end
		for i = #w.tags, 1, -1 do
			local x = w.tags[i]
			local q = if x.fly > 0 then math.clamp((w.t - x.at) / x.fly, 0, 1) else 1
			local sink = math.clamp((w.t - x.at - x.fly) / 0.28, 0, 1) -- провалилось внутрь
			Words.put(x.t, x.from:Lerp(w.mouth, q):Lerp(w.heart, sink * sink) + V(0, math.sin(q * math.pi) * x.arc * d.u, 0))
			if sink >= 1 then
				Words.free(x.t)
				table.remove(w.tags, i)
				w.jolt = math.max(w.jolt, 0.6)
				Fx.puff(w.mouth, 2, w.color, d.u, 0.6, 0.8)
				Duel.sound(d, "pop", 0.9 + w.thrown % 5 * 0.08, 0.5)
			end
		end
		-- подсказка: сразу и ещё раз, если не стучит
		if d.mine == who and (w.said == 0 and w.t > 2.6 or w.said == 1 and w.t > 9 and w.taps == 0) then
			w.said += 1
			Duel.caption(d, tr("Боец в коробке. Стучи по экрану, копи заряд"), GOLD, true)
		elseif d.mine ~= who and w.said == 0 and w.t > 3 and not (d.mine and Forge.of(d, d.mine)) then
			w.said = 1
			Duel.caption(d, tr("Соперник ещё в коробке"), w.color)
		end
		-- второй уже готов: дразнится, чтобы сцена не стояла
		local foe = d.A[3 - who]
		if not Forge.of(d, 3 - who) and not foe.gone and not foe.hidden and d.birth == nil and math.floor(w.t / 5) ~= math.floor((w.t - dt) / 5) then
			Actor.play(foe, "taunt", { fade = 0.15 })
		end
		a.hidden, a.still = true, true
	end
	if next(l) and not d.birth and (d.shot == nil or d.shot.kind == "birth") then
		Duel.look(d, "close", 0, 60) -- табло прочитано: камера подъезжает к тем, кого лепят
	end
end
return Forge
