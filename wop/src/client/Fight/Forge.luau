--!strict
-- Лепка на ринге: пока сервер ждёт модель, из слов игрока стоит силуэт, на суставы прилетают заготовки, хозяин стучит по экрану и копит заряд.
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
local Things = require("./Things")
local Weight = require("./Weight")
local Words = require("./Words")

type D = Duel.Duel
export type Slot = { x: number, y: number, z: number, w: number, h: number, d: number, shape: string } -- x — от врага к зрительскому краю, y — вверх, в долях роста 3,4
type Clay = { b: Pool.Bit, ghost: Pool.Bit, slot: Slot, at: number, from: Vector3, landed: boolean }
type Piece = { p: BasePart, to: CFrame, from: CFrame, at: number, landed: boolean }
type Forge = {
	who: number, t: number, edge: number, span: number, out: number?, clay: { Clay }, tags: { { t: Words.Tag, k: number, from: Vector3, at: number } }, words: { string }, act: any, taps: number, jolt: number, beat: number,
	pieces: { Piece }, shown: boolean, posed: boolean, named: Words.Tag?, entry: string?, said: number, color: Color3,
}
local Forge = {}
local V, cf, turn = Vector3.new, CFrame.new, CFrame.Angles
local tr = State.tr
local GOLD, CLAY = Color3.fromHex("#ffd23c"), Color3.fromHex("#e9d8bd")
Forge.FULL = 18 -- столько ударов по экрану до полного заряда
-- показ выхода: когда долетают части, вспышка, поза с именем, конец
Forge.FIT, Forge.FLASH, Forge.POSE, Forge.END = 0.9, 1.05, 1.95, 2.9

local function S(x: number, y: number, z: number, w: number, h: number, d: number, shape: string?): Slot
	return { x = x, y = y, z = z, w = w, h = h, d = d, shape = shape or "ball" }
end
local BODY: { [string]: { Slot } } = {
	person = { S(0, 1.95, 0, 1.25, 1.3, 0.8), S(0.3, 0.65, 0, 0.42, 1.3, 0.42), S(-0.3, 0.65, 0, 0.42, 1.3, 0.42), S(0.82, 2.2, 0, 0.4, 0.85, 0.4), S(-0.82, 2.2, 0, 0.4, 0.85, 0.4), S(1.1, 1.5, 0.1, 0.4, 0.8, 0.42), S(-1.1, 1.5, 0.1, 0.4, 0.8, 0.42), S(0, 3, 0, 0.9, 0.9, 0.85) },
	beast = { S(0, 1.45, 0, 2.3, 1.05, 1), S(0.75, 0.55, 0.35, 0.4, 1.1, 0.4), S(0.75, 0.55, -0.35, 0.4, 1.1, 0.4), S(-0.75, 0.55, 0.35, 0.4, 1.1, 0.4), S(-0.75, 0.55, -0.35, 0.4, 1.1, 0.4), S(1.4, 1.9, 0, 1, 0.3, 0.3), S(-1.35, 2.2, 0, 1, 0.95, 0.95) },
	winged = { S(0, 1.8, 0, 1.2, 1.4, 1), S(0.3, 0.5, 0, 0.35, 1, 0.35), S(-0.3, 0.5, 0, 0.35, 1, 0.35), S(1.5, 2.5, 0, 1.9, 0.85, 0.2), S(-1.5, 2.5, 0, 1.9, 0.85, 0.2), S(0.5, 1, -0.6, 0.4, 0.4, 1.2), S(0, 3, 0, 0.9, 0.85, 0.9) },
	car = { S(0, 1, 0, 3, 0.9, 1.5, "box"), S(0.95, 0.45, 0.75, 0.9, 0.9, 0.3), S(-0.95, 0.45, 0.75, 0.9, 0.9, 0.3), S(0.95, 0.45, -0.75, 0.9, 0.9, 0.3), S(-0.95, 0.45, -0.75, 0.9, 0.9, 0.3), S(0.1, 1.75, 0, 1.7, 0.8, 1.3, "box") },
	thing = { S(0, 0.45, 0, 1.5, 0.9, 1.1), S(0, 1.15, 0, 1.7, 0.9, 1.2), S(0, 1.9, 0, 1.6, 0.9, 1.1), S(0, 2.6, 0, 1.2, 0.9, 0.9) },
}
local PLAN: { [string]: string } = { biped = "person", beast = "beast", dragon = "winged", bird = "winged", machine = "car" }
Forge.bodies = BODY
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

-- место на силуэте в мире: лицом к зрителю, чтобы слова читались
local function base(d: D, who: number): CFrame
	local a = d.A[who]
	return d.cf * cf(a.x * d.u, 0, a.z * d.u) * turn(0, (if d.cam > 0 then 0 else math.pi) - a.side * 0.35 * d.cam, 0)
end
local function place(d: D, w: Forge, s: Slot): CFrame
	local k = math.clamp(d.A[w.who].h / 3.4, 0.7, 1.6) * d.u
	return base(d, w.who) * cf(s.x * k, s.y * k, s.z * k)
end
local function size(d: D, w: Forge, s: Slot): Vector3
	return V(s.w, s.h, s.d) * math.clamp(d.A[w.who].h / 3.4, 0.7, 1.6) * d.u
end
local function mid(d: D, who: number): Vector3
	return (base(d, who) * cf(0, d.A[who].h * 0.5 * d.u, 0)).Position
end
-- слово с экрана ИИ встаёт на силуэт: сюда летят слова обычного рождения
function Forge.slot(d: D, who: number, k: number): Vector3
	local w = Forge.of(d, who) :: Forge
	return (place(d, w, w.clay[(k - 1) % #w.clay + 1].slot) * cf(0, 0, 0.7 * d.u)).Position
end
local function word(d: D, w: Forge, text: string, k: number, from: Vector3)
	if not d.near or #w.tags >= (if Pool.small then 5 else 7) then
		return
	end
	local t = Words.take(text, from, 0.4 * d.u, w.color)
	if t then
		table.insert(w.tags, { t = t, k = k, from = from, at = w.t })
	end
end
function Forge.word(d: D, who: number, k: number, text: string, from: Vector3)
	word(d, Forge.of(d, who) :: Forge, text, k, from)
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
		w.named = nil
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
		who = who, t = 0, edge = at, span = span, out = nil, clay = {}, tags = {}, words = d.words[who], act = nil, taps = 0, jolt = 0, beat = 0, pieces = {}, shown = false, posed = false, named = nil, entry = nil, said = 0, color = State.color(m.ai),
	}
	list(d)[who] = w
	a.x, a.z, a.hidden, a.still = a.side * 2.3, 0, true, true
	d.busy = math.max(d.busy, d.t + span)
	w.act = Acts.add(d, math.huge, function(x)
		local slots = BODY[Forge.kind(a.f.plan)]
		local gap = math.clamp((span - 4) / #slots, 0.5, 1.3)
		for i, s in slots do -- туловище первым, голова последней
			local b = x.bit(s.shape, V(0.1, 0.1, 0.1), CLAY:Lerp(w.color, if i % 2 == 0 then 0.35 else 0.18))
			local ghost = x.bit(s.shape, V(0.1, 0.1, 0.1), w.color, Enum.Material.Neon, 0.72)
			w.clay[i] = { b = b, ghost = ghost, slot = s, at = 2.3 + (i - 1) * gap, from = (base(d, who) * cf(((i % 2) * 2 - 1) * 7 * d.u, (3 + i % 3 * 2) * d.u, -4 * d.u)).Position, landed = false }
		end
		local disc, tool = x.bit("cyl", V(0.1, 0.1, 0.1), GOLD, Enum.Material.Neon, 0.35), x.thing("wrench", 1.1)
		local sparks = {}
		for i = 1, 6 do
			sparks[i] = x.bit("ball", V(0.1, 0.1, 0.1), GOLD, Enum.Material.Neon)
		end
		return function(t: number, _: number, dt: number)
			w.jolt *= math.exp(-dt * 9)
			local suck = if w.out then math.clamp((State.now() - w.out) / 0.3, 0, 1) else 0
			local c = mid(d, who)
			local charge = math.min(1, w.taps / Forge.FULL)
			for i, k in w.clay do
				local q = math.clamp((t - k.at) / 0.4, 0, 1)
				local to = place(d, w, k.slot)
				-- прозрачный силуэт виден сразу: понятно, кого лепят
				local g = Kit.pop((t - 0.9 - i * 0.08) / 0.2) * (1 - suck)
				Kit.put(k.ghost, to, if k.landed then Vector3.zero else size(d, w, k.slot) * g * (0.96 + 0.03 * math.sin(t * 4 + i)))
				if q <= 0 and suck == 0 then
					Pool.move(k.b, Pool.AWAY)
					continue
				end
				if q >= 1 and not k.landed then
					k.landed = true
					w.jolt = math.max(w.jolt, 0.7)
					Fx.star(to.Position, w.color, 1.2 * d.u, 7)
					Fx.puff(to.Position, 3, Color3.new(1, 1, 1), d.u, 0.7, 0.8)
					Duel.sound(d, "block", 0.8 + i * 0.07, 0.7)
				end
				local e = q * q
				local wob = 1 + w.jolt * 0.3 * math.sin(t * 40 + i * 2) + 0.04 * math.sin(t * 5 + i)
				local p = k.from:Lerp(to.Position, e) + V(0, math.sin(e * math.pi) * 1.5 * d.u, 0)
				p = p:Lerp(c, suck * suck)
				Kit.put(k.b, cf(p) * to.Rotation * turn((1 - e) * 6, (1 - e) * 4, 0), size(d, w, k.slot) * wob * (1 - suck * 0.75) * (if suck >= 1 then 0 else 1))
			end
			-- ключ подтягивает по кругу, пока ждём
			local spot = w.clay[math.floor(t / 1.1) % #w.clay + 1]
			local hit = (t % 1.1) / 1.1
			if spot.landed and suck == 0 then
				local at = place(d, w, spot.slot) * cf(0.55 * d.u, 0.45 * d.u, 0.9 * d.u)
				Things.put(tool, at * turn(0, 0, 0.9 - 1.5 * math.clamp((hit - 0.35) / 0.15, 0, 1) * (1 - math.clamp((hit - 0.6) / 0.4, 0, 1))), 1)
				if hit > 0.5 and w.beat ~= math.floor(t / 1.1) then
					w.beat = math.floor(t / 1.1)
					w.jolt = math.max(w.jolt, 0.3)
					Fx.star(place(d, w, spot.slot).Position, Color3.new(1, 1, 1), 0.7 * d.u, 5)
					Duel.sound(d, "tick", 0.8 + spot.slot.y * 0.15, 0.5)
				end
			else
				Things.put(tool, Pool.AWAY, 1)
			end
			-- заряд: круг под ногами растёт, искры бегут быстрее
			local foot = base(d, who).Position + V(0, 0.05 * d.u, 0)
			local r = (1.2 + 3 * charge) * d.u * (1 + 0.05 * math.sin(t * (6 + charge * 20)) + w.jolt * 0.12) * (1 - suck)
			Kit.put(disc, cf(foot) * turn(0, 0, Kit.HALF), if w.taps > 0 then V(0.05 * d.u, r, r) else Vector3.zero)
			for i, b in sparks do
				local q = t * (2 + charge * 7) + i / 6 * math.pi * 2
				local on = w.taps >= i * 2
				Kit.put(b, cf(foot + V(math.cos(q) * r * 0.55, (0.4 + (i % 3) * 0.9 * charge) * d.u, math.sin(q) * r * 0.55)), if on then Vector3.one * (0.16 + 0.2 * charge) * d.u * (1 - suck) else Vector3.zero)
			end
		end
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
	local c = w.clay[w.taps % #w.clay + 1]
	local p = place(d, w, c.slot).Position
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

-- Детали готового тела летят на свои суставы. Летят копии, сам боец до вспышки спрятан.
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
		local a2 = i * 2.4
		local from = mid(d, w.who) + V(math.cos(a2) * 6, 2 + math.sin(a2) * 3.5, 0) * d.u + d.cf:VectorToWorldSpace(V(0, 0, d.cam * (1 + i % 3) * d.u))
		table.insert(w.pieces, { p = copy, to = at * (cf(pose.Position * u) * pose.Rotation), from = cf(from) * turn(a2, a2 * 2, 0), at = 0.18 + (i - 1) / total * (Forge.FIT - 0.4), landed = false })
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
				x.from, x.at = x.t.p, -1
			end
		end
		for _, x in w.tags do -- слова уходят внутрь
			Words.put(x.t, x.from:Lerp(mid(d, w.who), Kit.smooth(t / 0.3)))
		end
		if t > 0.3 and #w.tags > 0 then
			for _, x in w.tags do
				Words.free(x.t)
			end
			table.clear(w.tags)
		end
		for i, x in w.pieces do
			local q = math.clamp((t - x.at) / 0.26, 0, 1)
			local e = q * q * (3 - 2 * q)
			local over = if q >= 1 then math.exp(-(t - x.at - 0.26) * 16) * math.sin((t - x.at) * 60) * 0.07 * d.u else 0
			Pool.shift(x.p, if t < x.at then Pool.AWAY else x.from:Lerp(x.to, e) + V(0, over, 0))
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
		w.named = Words.take(text, plate(d, w.who, 0), math.min(0.9, (if narrow() then 4.4 else 10) / ((utf8.len(text) or 15) * 0.62 + 0.5)) * d.u, Power.color(d, w.who):Lerp(Color3.new(), 0.35))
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
		-- слов мало: силуэт добираем теми же словами
		if w.t > 2.4 and #w.words > 0 then
			local k = #w.tags + 1
			if w.t > 2.4 + k * 0.12 then
				word(d, w, w.words[(k - 1) % #w.words + 1], k, mid(d, who) + V(0, 4 * d.u, 0))
			end
		end
		for i, x in w.tags do
			local q = Kit.smooth((w.t - x.at) / 0.35)
			local to = Forge.slot(d, who, x.k) + V(math.sin(w.t * 1.7 + i) * 0.08, math.sin(w.t * 2.3 + i * 2) * 0.1, 0) * d.u
			Words.put(x.t, x.from:Lerp(to, q))
		end
		-- подсказка: сразу и ещё раз, если не стучит
		if d.mine == who and (w.said == 0 and w.t > 2.6 or w.said == 1 and w.t > 9 and w.taps == 0) then
			w.said += 1
			Duel.caption(d, tr("Лепим бойца. Стучи по экрану, копи заряд"), GOLD, true)
		elseif d.mine ~= who and w.said == 0 and w.t > 3 and not (d.mine and Forge.of(d, d.mine)) then
			w.said = 1
			Duel.caption(d, tr("Соперника ещё лепят"), w.color)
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
