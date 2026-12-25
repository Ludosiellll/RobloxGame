--!strict
-- То, что летит между бойцами: снаряды по стихиям, брошенные вещи, лучи, рои и волна по полу.
local Burst = require("./Burst")
local Fx = require("../Fx")
local Items = require("./Items")
local Pool = require("./Pool")
local Things = require("./Things")

type Point = () -> Vector3
type Fly = { t: number, dur: number, from: Vector3, to: Point, up: number, bits: { { b: Pool.Bit, at: CFrame } }, thing: Things.Thing?, el: string, u: number, spin: number, trail: number, miss: boolean, color: Color3, wait: number, side: number, low: boolean, k: number }
type Ray = { way: number, t: number, dur: number, from: Point, to: Point, beam: Fx.Beam, u: number, el: string, spark: number }
type Bee = { b: Pool.Bit?, thing: Things.Thing?, off: number, r: number, h: number, w: number, lag: number }
type Cloud = { t: number, dur: number, from: Vector3, to: Point, bees: { Bee }, u: number, way: number }
type Wave = { t: number, dur: number, from: Vector3, to: Point, bits: { { b: Pool.Bit, k: number, turn: CFrame, size: Vector3, side: number } }, u: number, floor: number, el: string, done: number }

local Strikes = {}
local flies: { Fly }, rays: { Ray }, clouds: { Cloud }, waves: { Wave } = {}, {}, {}, {}
local rnd = Random.new()
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)

-- снаряд по стихии: форма, материал, размер, добавки { форма, размер, сдвиг, поворот, цвет? }
local BODY: { [string]: { any } } = {
	fire = { { "ball", M.Neon, V(0.62, 0.62, 0.62) }, { "ball", M.Neon, V(0.4, 0.4, 0.4), V(0, 0, -0.35), "#ffd23c" } },
	water = { { "ball", M.Glass, V(0.7, 0.7, 0.7) }, { "ball", M.SmoothPlastic, V(0.3, 0.3, 0.3), V(0, 0.1, -0.45), "#e8f6ff" } },
	ice = { { "wedge", M.Ice, V(0.34, 0.34, 1.3) }, { "wedge", M.Ice, V(0.24, 0.3, 0.8), V(0.14, -0.1, -0.3), "#ffffff" } },
	electric = { { "ball", M.Neon, V(0.44, 0.44, 0.44), V(0, 0, 0), "#ffffff" } },
	nature = { { "ball", M.SmoothPlastic, V(0.55, 0.55, 0.55) }, { "box", M.SmoothPlastic, V(0.5, 0.06, 0.3), V(0, 0.32, 0), "#8fd35c" } },
	metal = { { "cyl", M.Metal, V(1, 0.3, 0.3), nil, nil, 90 }, { "ball", M.Metal, V(0.34, 0.34, 0.34), V(0, 0, 0.5) } },
	dark = { { "ball", M.SmoothPlastic, V(0.66, 0.66, 0.66), nil, "#1e1430" }, { "box", M.Neon, V(0.9, 0.08, 0.08), nil, "#c58bff" }, { "box", M.Neon, V(0.08, 0.9, 0.08), nil, "#c58bff" } },
	light = { { "box", M.Neon, V(0.16, 0.16, 1.7) }, { "box", M.Neon, V(0.6, 0.6, 0.1), nil, "#ffffff" } },
	poison = { { "ball", M.Glass, V(0.66, 0.66, 0.66) }, { "ball", M.SmoothPlastic, V(0.26, 0.26, 0.26), V(0.2, 0.2, -0.2) } },
	wind = { { "box", M.SmoothPlastic, V(1.3, 0.1, 0.24) }, { "box", M.SmoothPlastic, V(0.9, 0.1, 0.2), V(0, 0, -0.35) } },
	normal = { { "ball", M.SmoothPlastic, V(0.56, 0.56, 0.56), nil, "#e4492b" }, { "box", M.SmoothPlastic, V(0.6, 0.12, 0.6), nil, "#fffaf0" } },
}
-- вещь со стихией: что держится вокруг неё. Огонь хвостом, иней коркой, капли, искры.
local WRAP: { [string]: { any } } = {
	fire = { { "wedge", M.Neon, V(0.5, 0.5, 1.5), V(0.1, 0.1, -0.9), "#ff5a1f" }, { "wedge", M.Neon, V(0.3, 0.3, 1), V(-0.16, -0.1, -0.7), "#ffd23c" } },
	ice = { { "wedge", M.Ice, V(0.3, 0.3, 0.9), V(0.42, 0.2, -0.2) }, { "wedge", M.Ice, V(0.26, 0.3, 0.8), V(-0.42, -0.1, -0.1), "#ffffff" }, { "ball", M.Glass, V(1.5, 1.5, 1.5), V(0, 0, 0), "#bfe9ff" } },
	water = { { "ball", M.Glass, V(1.5, 1.5, 1.5) }, { "ball", M.SmoothPlastic, V(0.3, 0.3, 0.3), V(0.3, 0.3, -0.8), "#e8f6ff" } },
	electric = { { "ball", M.Neon, V(0.3, 0.3, 0.3), V(0, 0.5, -0.5), "#ffffff" } },
	nature = { { "box", M.SmoothPlastic, V(0.6, 0.06, 0.34), V(0.3, 0.4, -0.3), "#8fd35c" }, { "box", M.SmoothPlastic, V(0.34, 0.06, 0.6), V(-0.36, 0, -0.5), "#5fae3c" } },
	metal = { { "box", M.Metal, V(1.1, 0.16, 0.16), V(0, 0, -0.2), "#dfe6ea" } },
	dark = { { "ball", M.Neon, V(1.5, 1.5, 1.5), V(0, 0, -0.1), "#4a2a7a" } },
	light = { { "box", M.Neon, V(0.1, 0.1, 2), V(0, 0, -0.9) }, { "box", M.Neon, V(1.7, 0.08, 0.08), V(0, 0, 0), "#ffffff" } },
	poison = { { "ball", M.SmoothPlastic, V(0.4, 0.4, 0.4), V(0.3, 0.3, -0.5) }, { "ball", M.SmoothPlastic, V(0.28, 0.28, 0.28), V(-0.3, 0, -0.8) } },
	wind = { { "ring", M.SmoothPlastic, V(1.7, 1.7, 0.6), V(0, 0, -0.5) } },
}
local CLEAR: { [string]: number } = { ice = 0.6, water = 0.5, dark = 0.6 } -- оболочка не должна прятать саму вещь

-- hidden from: откуда; to — функция, цель двигается. up — навес в единицах боя
function Strikes.shot(kind: string, el: string, from: Vector3, to: Point, dur: number, u: number, o: { up: number?, miss: boolean?, item: Items.Item?, k: number?, wait: number?, side: number?, low: boolean? }?)
	local more: any = o or {}
	local color = Fx.color(el)
	local x: Fly = { t = 0, dur = dur, from = from, to = to, up = more.up or (if kind == "throw" then 1.3 else 0.15), bits = {}, thing = nil, el = el, u = u, spin = 0, trail = 0, miss = more.miss == true, color = color, wait = more.wait or 0, side = more.side or 0, low = more.low == true, k = more.k or 1 }
	local item = more.item
	if item then
		x.thing = Things.make(item.key, u, item.color or color)
		x.spin = if kind == "throw" then 11 else 0
	end
	do
		for _, r in if item then WRAP[el] or {} else BODY[el] or BODY.normal do
			local clear = if item and r[1] == "ball" and r[3].X > 1 then CLEAR[el] or 0 elseif r[2] == M.Glass then 0.2 else 0
			local b = Pool.take(r[1], r[3] * u * x.k, if r[5] then Color3.fromHex(r[5]) else color, r[2], clear, true) :: Pool.Bit
			table.insert(x.bits, { b = b, at = CFrame.new((r[4] or Vector3.zero) * u * x.k) * CFrame.Angles(0, math.rad(r[6] or 0), 0) })
		end
		x.spin = if item then x.spin elseif el == "fire" or el == "light" or el == "ice" or el == "metal" or el == "water" then 0 else 9
	end
	table.insert(flies, x)
end

-- way: 1 — прямо, 2 — метёт от пола вверх, 3 — столбом с неба
function Strikes.beam(el: string, from: Point, to: Point, dur: number, u: number, way: number?)
	table.insert(rays, { way = way or 1, t = 0, dur = dur, from = from, to = to, beam = Fx.beam(Fx.color(el)), u = u, el = el, spark = 0 })
end

-- item — рой из вещей: монеты, утята. way: 1 — туча, 2 — из-под ног, 3 — с неба
function Strikes.swarm(el: string, from: Vector3, to: Point, dur: number, u: number, item: Items.Item?, way: number?)
	local color = Fx.color(el)
	local x: Cloud = { t = 0, dur = dur, from = from, to = to, bees = {}, u = u, way = way or 1 }
	for i = 1, if item then (if Pool.small then 6 else 9) elseif Pool.small then 9 else 16 do
		if item then
			local t = Things.make(item.key, u * (0.55 + rnd:NextNumber() * 0.2), item.color or color)
			table.insert(x.bees, { thing = t, off = i * 1.3, r = 0.7 + rnd:NextNumber() * 0.8, h = rnd:NextNumber() * 2 - 1, w = 7 * (if i % 2 == 0 then 1 else -1), lag = (i - 1) * 0.02 })
			continue
		end
		local tint = if i % 3 == 0 then Color3.fromHex("#23262b") else color
		local b = Pool.take(if i % 4 == 0 then "wedge" else "ball", Vector3.one * (0.2 + rnd:NextNumber() * 0.16) * u, tint, M.SmoothPlastic)
		if b then
			table.insert(x.bees, { b = b, off = rnd:NextNumber() * 6.28, r = 0.4 + rnd:NextNumber() * 0.8, h = rnd:NextNumber() * 2 - 1, w = (9 + rnd:NextNumber() * 8) * (if i % 2 == 0 then 1 else -1), lag = rnd:NextNumber() * 0.16 })
		end
	end
	table.insert(clouds, x)
end

-- Волна по полу: из настила по очереди лезут шипы своей стихии.
function Strikes.wave(el: string, from: Vector3, to: Point, dur: number, u: number, floor: number)
	local color = Fx.color(el)
	local x: Wave = { t = 0, dur = dur, from = from, to = to, bits = {}, u = u, floor = floor, el = el, done = 0 }
	local n = if Pool.small then 9 else 14
	local round = el == "water" or el == "poison" or el == "wind" or el == "dark"
	for i = 1, n do
		local k = i / n
		local size = (if round then V(0.9, 1.3, 0.9) else V(0.4, 1.6, 0.6)) * (0.6 + k * 0.9) * u
		local b = Pool.take(if round then "ball" else "wedge", size, if i % 3 == 0 then color:Lerp(WHITE, 0.4) else color, if el == "fire" or el == "electric" or el == "light" then M.Neon elseif el == "ice" then M.Ice else M.SmoothPlastic)
		if b then
			table.insert(x.bits, { b = b, k = k, turn = CFrame.Angles(rnd:NextNumber() * 0.6 - 0.3, rnd:NextNumber() * 6.28, rnd:NextNumber() * 0.6 - 0.3), size = size, side = (i % 2 - 0.5) * 0.7 * k * u })
		end
	end
	table.insert(waves, x)
end

local function stepFlies(dt: number)
	for i = #flies, 1, -1 do
		local x = flies[i]
		if x.wait > 0 then
			x.wait -= dt
			continue
		end
		x.t += dt
		local k = x.t / x.dur
		local to = x.to()
		if x.miss and k > 1 then -- мимо: улетает дальше и гаснет
			k = math.min(k, 1.6)
		end
		if k >= 1 and (not x.miss or k >= 1.6) then
			for _, r in x.bits do
				Pool.give(r.b)
			end
			if x.thing then
				Things.free(x.thing)
			end
			table.remove(flies, i)
			continue
		end
		local function at(q: number): Vector3
			local p = x.from:Lerp(to, q)
			if x.low then -- рикошетом от пола
				local h = if q < 0.55 then 1 - q / 0.55 else math.min(1, (q - 0.55) / 0.45)
				return V(p.X, (to.Y - 1.4 * x.u) + 1.4 * x.u * h, p.Z)
			end
			local bend = if x.side ~= 0 then (to - x.from):Cross(V(0, 1, 0)) * x.side * q * (1 - q) else Vector3.zero -- дугой сбоку
			return p + V(0, x.up * 4 * q * (1 - q) * x.u, 0) + bend
		end
		local p, ahead = at(k), at(k + 0.02)
		local cf = CFrame.lookAt(p, ahead) * CFrame.Angles(0, math.pi, 0)
		local spun = if x.spin > 0 then cf * CFrame.Angles(x.t * x.spin, 0, x.t * x.spin * 0.6) else cf
		for _, r in x.bits do -- у вещи стихия тянется следом, а крутится она сама
			Pool.move(r.b, (if x.thing then cf else spun) * r.at)
		end
		if x.thing then
			Things.put(x.thing, spun, x.k)
		end
		x.trail -= dt
		if x.trail <= 0 then -- хвост
			x.trail = 0.045
			if x.el == "electric" then
				Fx.bolt(at(math.max(0, k - 0.3)), p, x.color, 0.09 * x.u, 0.07)
			elseif x.el ~= "normal" and x.el ~= "metal" then
				Burst.puff(p, 1, x.color, x.u, 0.55, 0.3)
			else
				Burst.puff(p, 1, WHITE, x.u, 0.4, 0.2)
			end
		end
	end
end

local function stepRays(dt: number)
	for i = #rays, 1, -1 do
		local x = rays[i]
		x.t += dt
		local k = x.t / x.dur
		if k >= 1.25 then
			Fx.unbeam(x.beam)
			table.remove(rays, i)
			continue
		end
		local from, to = x.from(), x.to()
		if x.way == 2 then
			to += V(0, (math.min(1, k) - 0.75) * 1.7 * x.u, 0)
		elseif x.way == 3 then
			from = to + V((from.X - to.X) * 0.15, 9 * x.u, (from.Z - to.Z) * 0.15)
		end
		local grow = math.min(1, k / 0.22) -- луч вырастает из руки, а в конце истончается
		local tip = from:Lerp(to, grow)
		local thick = (0.5 + math.sin(x.t * 70) * 0.08) * x.u * (if k > 1 then (1.25 - k) * 4 else 1)
		Fx.aim(x.beam, from, tip, math.max(0.05, thick))
		x.spark -= dt
		if x.spark <= 0 and grow >= 1 then
			x.spark = 0.05
			Fx.element(x.el, to, from - to, 0.3, x.u)
			if x.el == "electric" then
				Fx.bolt(from, to, Fx.color("electric"), 0.08 * x.u, 0.06)
			end
		end
	end
end

local function stepClouds(dt: number)
	for i = #clouds, 1, -1 do
		local x = clouds[i]
		x.t += dt
		if x.t > x.dur + 0.55 then
			for _, b in x.bees do
				if b.b then
					Pool.give(b.b)
				end
				if b.thing then
					Things.free(b.thing)
				end
			end
			table.remove(clouds, i)
			continue
		end
		local to = x.to()
		for _, b in x.bees do
			local k = math.clamp((x.t - b.lag) / x.dur, 0, 1)
			local e = k * k * (3 - 2 * k)
			local mid = if x.way == 2 then to + V(0, (e - 1) * 4 * x.u, 0) elseif x.way == 3 then to + V(0, (1 - e) * 8 * x.u, 0) else x.from:Lerp(to, e) + V(0, math.sin(k * math.pi) * (1.2 + b.h) * x.u, 0)
			local a = b.off + x.t * b.w
			local r = b.r * x.u * (0.35 + k)
			local out = math.max(0, x.t - x.dur) * 5 * x.u -- укусили и разлетелись
			local at = CFrame.new(mid + V(math.cos(a) * (r + out), b.h * r * 0.8 + math.sin(a * 1.7) * 0.2, math.sin(a) * (r + out))) * CFrame.Angles(a, a, 0)
			if b.b then
				Pool.move(b.b, at)
			end
			if b.thing then
				Things.put(b.thing, at)
			end
		end
	end
end

local function stepWaves(dt: number)
	for i = #waves, 1, -1 do
		local x = waves[i]
		x.t += dt
		if x.t > x.dur + 0.6 then
			for _, r in x.bits do
				Pool.give(r.b)
			end
			table.remove(waves, i)
			continue
		end
		local to = x.to()
		local a, z = V(x.from.X, x.floor, x.from.Z), V(to.X, x.floor, to.Z)
		local side = (z - a):Cross(V(0, 1, 0))
		side = if side.Magnitude > 0.01 then side.Unit else V(0, 0, 1)
		for n, r in x.bits do
			local since = x.t - r.k * x.dur
			local h = if since < 0 then 0 elseif since < 0.09 then since / 0.09 * 1.15 elseif since < 0.34 then 1 else math.max(0, 1 - (since - 0.34) / 0.18)
			if h > 0 then
				local p = a:Lerp(z, 0.14 + r.k * 0.86) + side * r.side
				Pool.move(r.b, CFrame.new(p + V(0, r.size.Y * (h - 0.5) * 0.8, 0)) * r.turn)
				if n > x.done then
					x.done = n
					Burst.puff(p, 1, WHITE, x.u, 0.6, 0.5)
				end
			elseif since > 0.5 then
				Pool.move(r.b, Pool.AWAY)
			end
		end
	end
end

function Strikes.step(dt: number)
	if dt > 0 then
		stepFlies(dt)
		stepRays(dt)
		stepClouds(dt)
		stepWaves(dt)
	end
end

return Strikes
