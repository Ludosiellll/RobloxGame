--!strict
-- Эффекты боя одной дверью: удары, стихии, лучи, вспышки света, надписи, обломки. Мелочь лежит в Fight/Burst, Fight/Words, Fight/Things.
local Lighting = game:GetService("Lighting")

local Burst = require("./Fight/Burst")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Pool = require("./Fight/Pool")
local Stuff = require("./Fight/Stuff")
local Things = require("./Fight/Things")
local Words = require("./Fight/Words")

local Fx = {}
Fx.folder = Pool.folder
Fx.rate = 1 -- во сколько раз идёт время главного боя: замирает и замедляется вместе с ним
Fx.float, Fx.say, Fx.sayAt = Words.float, Words.say, Words.sayAt
Fx.puff = Burst.puff
Fx.shift = Pool.shift
Fx.thing, Fx.put, Fx.free = Things.make, Things.put, Things.free

local V, WHITE, NEON = Vector3.new, Color3.new(1, 1, 1), Enum.Material.Neon
local rnd = Random.new()

function Fx.color(el: string?): Color3
	local e = Numbers.elements[el or "normal"] or Numbers.elements.normal
	return Color3.fromHex(e[2])
end

------------------------------------------------------------------ вспышка на детали
type Ray = { b: Pool.Bit, a: number, long: number, wide: number }
type Star = { p: Vector3, rays: { Ray }, core: Pool.Bit?, left: number, life: number, size: number, turn: CFrame }
local stars: { Star } = {}
-- Лучистая звезда лицом к камере: живёт 0,16 с, во время остановки кадра горит вся.
function Fx.star(p: Vector3, color: Color3, size: number, n: number?)
	local cam = workspace.CurrentCamera
	local s: Star = { p = p, rays = {}, core = nil, left = 0.17, life = 0.17, size = size, turn = if cam then cam.CFrame.Rotation else CFrame.identity }
	local count, from = n or 9, rnd:NextNumber() * 6
	for i = 1, count do
		local b = Pool.take("wedge", V(0.05, 0.05, 0.05), if i % 3 == 0 then WHITE else color, NEON)
		if b then
			table.insert(s.rays, { b = b, a = from + i / count * math.pi * 2 + rnd:NextNumber() * 0.3, long = 0.55 + rnd:NextNumber() * 0.7, wide = 0.1 + rnd:NextNumber() * 0.1 })
		end
	end
	s.core = Pool.take("ball", Vector3.one * size * 0.26, WHITE, NEON) -- маленькая: бойцов за ней видно
	table.insert(stars, s)
end
local function stepStars(dt: number)
	for i = #stars, 1, -1 do
		local s = stars[i]
		s.left -= dt
		if s.left <= 0 then
			for _, r in s.rays do
				Pool.give(r.b)
			end
			if s.core then
				Pool.give(s.core)
			end
			table.remove(stars, i)
			continue
		end
		local k = 1 - s.left / s.life
		local out = 1 - (1 - k) ^ 3
		for _, r in s.rays do
			local long, far = s.size * r.long * (1 - k * 0.75), s.size * (0.18 + out * 0.75)
			Pool.size(r.b, V(0.06 * s.size, s.size * r.wide * (1 - k * 0.8), long))
			Pool.move(r.b, CFrame.new(s.p) * s.turn * CFrame.Angles(0, 0, r.a) * CFrame.new(far + long / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0))
		end
		if s.core then
			Pool.size(s.core, Vector3.one * s.size * 0.28 * (1 - k * 0.85))
			Pool.move(s.core, CFrame.new(s.p))
		end
	end
end

--------------------------------------------------------------- кольцо по полу и трещины
type Ring = { b: Pool.Bit, p: Vector3, r: number, left: number, life: number }
local rings: { Ring } = {}
function Fx.ring(p: Vector3, color: Color3, r: number, life: number?)
	local b = Pool.take("ring", V(0.1, 0.1, 0.1), color, NEON)
	if b then
		table.insert(rings, { b = b, p = p, r = r, left = life or 0.36, life = life or 0.36 })
	end
end
local function stepRings(dt: number)
	for i = #rings, 1, -1 do
		local x = rings[i]
		x.left -= dt
		if x.left <= 0 then
			Pool.give(x.b)
			table.remove(rings, i)
			continue
		end
		local k = 1 - x.left / x.life
		local d = x.r * 2 * (1 - (1 - k) ^ 2.6)
		Pool.size(x.b, V(d, d, 0.5 * (1 - k) * math.min(1.6, x.r * 0.3)))
		Pool.move(x.b, CFrame.new(x.p) * CFrame.Angles(math.pi / 2, 0, 0))
	end
end

---------------------------------------------------------------------------- лучи и молнии
export type Beam = { core: Pool.Bit?, shell: Pool.Bit? }
function Fx.beam(color: Color3): Beam
	return { core = Pool.take("cyl", Vector3.one * 0.1, WHITE, NEON, 0, true), shell = Pool.take("cyl", Vector3.one * 0.1, color, NEON, 0.45, true) }
end
function Fx.aim(b: Beam, from: Vector3, to: Vector3, thick: number)
	local long = (to - from).Magnitude
	if long < 0.05 then
		return
	end
	local at = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0)
	for k, x in { b.core, b.shell } :: { any } do
		if x then
			local w = thick * (if k == 1 then 0.5 else 1)
			Pool.size(x, V(long, w, w))
			Pool.move(x, at)
		end
	end
end
function Fx.unbeam(b: Beam)
	for _, x in { b.core, b.shell } :: { any } do
		if x then
			Pool.give(x)
		end
	end
	b.core, b.shell = nil, nil
end
-- Молния: тонкая ломаная, внутри белая нить, вокруг цветное свечение.
type Bolt = { core: { Pool.Bit }, glow: { Pool.Bit }, left: number, from: Vector3, to: Vector3, thick: number, jig: number }
local bolts: { Bolt } = {}
local BENDS = 7
function Fx.bolt(from: Vector3, to: Vector3, color: Color3, thick: number, life: number?)
	local x: Bolt = { core = {}, glow = {}, left = life or 0.22, from = from, to = to, thick = thick, jig = 0 }
	for _ = 1, BENDS do
		local a, b = Pool.take("box", Vector3.one * 0.1, WHITE, NEON), Pool.take("box", Vector3.one * 0.1, color, NEON, 0.6)
		if a then
			table.insert(x.core, a)
		end
		if b then
			table.insert(x.glow, b)
		end
	end
	table.insert(bolts, x)
end
local function stepBolts(dt: number)
	for i = #bolts, 1, -1 do
		local x = bolts[i]
		x.left -= dt
		x.jig -= dt
		if x.left <= 0 then
			for _, list in { x.core, x.glow } do
				for _, b in list do
					Pool.give(b)
				end
			end
			table.remove(bolts, i)
		elseif x.jig <= 0 then -- ломаная меняется 20 раз в секунду
			x.jig = 0.05
			local line = x.to - x.from
			local long = math.max(0.05, line.Magnitude)
			local side = line:Cross(V(rnd:NextNumber() - 0.5, rnd:NextNumber() - 0.5, rnd:NextNumber() - 0.5))
			side = if side.Magnitude > 0.001 then side.Unit else V(1, 0, 0)
			local n, was = math.max(#x.core, 1), x.from
			for k = 1, n do
				-- изломы по очереди в разные стороны, шаг неровный
				local p = if k == n then x.to else x.from:Lerp(x.to, (k + (rnd:NextNumber() - 0.5) * 0.5) / n) + side * long * (0.05 + rnd:NextNumber() * 0.09) * (if k % 2 == 0 then 1 else -1)
				local step = math.max(0.05, (p - was).Magnitude)
				local at = CFrame.lookAt((was + p) / 2, p + V(0, 0.001, 0))
				for w, b in { [0.34] = x.core[k], [1.25] = x.glow[k] } :: { [number]: Pool.Bit } do
					Pool.size(b, V(x.thick * w, x.thick * w, step + x.thick * w * 0.6))
					Pool.move(b, at)
				end
				was = p
			end
		end
	end
end

----------------------------------------------------------------------------- свет
type Lamp = { part: Part, light: PointLight, left: number, life: number, power: number }
local lamps: { Lamp } = {}
local turn = 0
function Fx.light(p: Vector3, color: Color3, power: number, range: number, life: number?)
	turn = turn % #lamps + 1
	local l = lamps[turn]
	l.part.Position = p
	l.light.Color, l.light.Range = color, range
	l.life = life or 0.25
	l.left, l.power = l.life, power
	l.light.Brightness = power
	l.light.Enabled = true
end
local function stepLamps(dt: number)
	for _, l in lamps do
		if l.left > 0 then
			l.left -= dt
			l.light.Brightness = l.power * math.max(0, l.left / l.life)
			if l.left <= 0 then
				l.light.Enabled = false
			end
		end
	end
end

-- Свет ринга на время боя: тёплый со стороны камеры, холодный контур сзади. cf — середина ринга, nil — выключить.
local studio: { { part: Part, light: PointLight } } = {}
local STUDIO = { { V = Vector3.new(-5, 9, 9), color = "#ffe6c4", power = 2.2, range = 34 }, { V = Vector3.new(6, 8, -8), color = "#a9c0ff", power = 1.7, range = 26 } }
function Fx.studio(cf: CFrame?, u: number, side: number)
	for i, s in studio do
		s.light.Enabled = cf ~= nil
		if cf then
			local at = STUDIO[i].V
			s.part.CFrame = cf * CFrame.new(Vector3.new(at.X * side, at.Y, at.Z * side) * u)
			s.light.Range = STUDIO[i].range * u
		end
	end
end

-- цвет света ринга под условие арены
function Fx.mood(key: Color3, rim: Color3)
	if studio[2] then
		studio[1].light.Color, studio[2].light.Color = key, rim
	end
end

-- Затемнение и окраска кадра. b, c, s — яркость, контраст, насыщенность; speed — как быстро.
local tint: ColorCorrectionEffect
local mood = { 0, 0, 0, WHITE, 6 } :: { any }
function Fx.tint(b: number, c: number, s: number, color: Color3?, speed: number?)
	mood = { b, c, s, color or WHITE, speed or 6 }
end
local function stepTint(dt: number)
	local k = math.min(1, dt * mood[5])
	local far = math.abs(tint.Brightness - mood[1]) + math.abs(tint.Contrast - mood[2]) + math.abs(tint.Saturation - mood[3])
	if far > 0.004 or tint.TintColor ~= mood[4] then
		tint.Brightness += (mood[1] - tint.Brightness) * k
		tint.Contrast += (mood[2] - tint.Contrast) * k
		tint.Saturation += (mood[3] - tint.Saturation) * k
		tint.TintColor = if far <= 0.01 then mood[4] else tint.TintColor:Lerp(mood[4], k)
	end
	tint.Enabled = far > 0.004 or mood[1] ~= 0 or mood[2] ~= 0 or mood[3] ~= 0
end

---------------------------------------------------------------------- удар по материалу
-- f — кого ударили, dir — куда летит удар, power 0.4…2, el — стихия удара
function Fx.hit(f: any, p: Vector3, dir: Vector3, power: number, el: string?, u: number, paint: Color3?)
	local kind = Stuff.of(f)
	local own = paint or Color3.fromHex(f.colors[1])
	local n = math.ceil(kind.n * power)
	Burst.throw(kind.main, p, dir + V(0, 0.25, 0), n, own, u, 0.8 + power * 0.35)
	if kind.extra and power > 0.6 then
		Burst.throw(kind.extra, p, dir, math.ceil(n * 0.4), own, u, 0.8 + power * 0.35)
	end
	Fx.star(p, Fx.color(el), u * (0.55 + power * 0.75))
	if el and el ~= "normal" then
		Fx.element(el, p, dir, power * 0.7, u, 0.3)
	end
end

-- Знак стихии: не путается с другими даже без цвета.
local function chip(shape: string, mat: Enum.Material, size: Vector3, more: any): Stuff.Chip
	local c: any = { shape = shape, mat = mat, size = size, spread = 0.6, speed = 6, up = 4, grav = 10, drag = 1.5, bounce = 0, life = 0.8, spin = 5 }
	for k, x in more do
		c[k] = x
	end
	return c
end
local PLAIN = Enum.Material.SmoothPlastic
local EL: { [string]: { Stuff.Chip } } = {
	fire = { chip("ball", NEON, V(0.42, 0.42, 0.42), { grav = -9, up = 3, speed = 5, drag = 3, life = 0.55 }), chip("box", NEON, V(0.07, 0.07, 0.07), { grav = -5, speed = 7, life = 1, color = "#ffd23c" }) },
	water = { chip("ball", Enum.Material.Glass, V(0.26, 0.26, 0.26), { grav = 28, up = 8, speed = 7, splat = true, trans = 0.2 }), chip("ball", PLAIN, V(0.13, 0.13, 0.13), { grav = 24, up = 9, speed = 8, color = "#e8f6ff" }) },
	ice = { chip("wedge", Enum.Material.Ice, V(0.12, 0.6, 0.26), { grav = 24, up = 6, speed = 8, spin = 10, bounce = 0.3 }), chip("ball", PLAIN, V(0.14, 0.14, 0.14), { grav = 3, drag = 3, life = 1.2, color = "#ffffff" }) },
	electric = { chip("box", NEON, V(0.05, 0.05, 0.55), { grav = 0, drag = 5, speed = 14, up = 2, life = 0.24, along = true }) },
	nature = { chip("box", PLAIN, V(0.24, 0.05, 0.4), { grav = 5, up = 6, flutter = true, life = 1.5, drag = 2.4 }), chip("ball", PLAIN, V(0.16, 0.16, 0.16), { grav = 18, color = "#ff8fc0", bounce = 0.3 }) },
	metal = { Stuff.spark },
	dark = { chip("ball", PLAIN, V(0.5, 0.5, 0.5), { grav = -3, drag = 3.4, speed = 5, up = 2, life = 0.8 }), chip("box", NEON, V(0.06, 0.06, 0.4), { grav = -2, drag = 2, speed = 6, along = true, life = 0.6, color = "#c58bff" }) },
	light = { chip("box", NEON, V(0.05, 0.05, 0.8), { grav = 0, drag = 6, speed = 13, life = 0.4, along = true }), chip("box", NEON, V(0.13, 0.13, 0.13), { grav = -2, drag = 2, life = 1, color = "#ffffff" }) },
	poison = { chip("ball", Enum.Material.Glass, V(0.34, 0.34, 0.34), { grav = -5, drag = 2.4, speed = 4, up = 3, life = 1, trans = 0.25 }), chip("ball", PLAIN, V(0.18, 0.18, 0.18), { grav = 24, up = 6, splat = true }) },
	wind = { chip("box", PLAIN, V(0.05, 0.05, 1), { grav = 0, drag = 2.6, speed = 12, up = 2, life = 0.4, along = true }) },
	normal = { chip("ball", PLAIN, V(0.3, 0.3, 0.3), { grav = -1, drag = 4, speed = 5, up = 2, life = 0.5 }) },
}
-- glow — доля света: на самом теле слабый, иначе боец белеет
function Fx.element(el: string, p: Vector3, dir: Vector3, power: number, u: number, glow: number?)
	local color = Fx.color(el)
	for k, c in EL[el] or EL.normal do
		Burst.throw(c, p, dir, math.ceil((if k == 1 then 9 else 7) * power), color, u, 0.8 + power * 0.3)
	end
	if el == "electric" then
		for _ = 1, math.ceil(power * 2) do
			local a = rnd:NextNumber() * 6.28
			Fx.bolt(p, p + V(math.cos(a), rnd:NextNumber() - 0.3, math.sin(a)) * u * 1.7, color, 0.07 * u, 0.2)
		end
	end
	Fx.light(p, color, (1.2 + power) * (glow or 1), 7 * u, 0.3)
end
function Fx.throw(c: Stuff.Chip, p: Vector3, dir: Vector3, n: number, color: Color3, u: number, force: number?)
	Burst.throw(c, p, dir, n, color, u, force)
end
Fx.chip = chip

---------------------------------------------------------------------------- обломки
type Shard = { part: BasePart, cf: CFrame, v: Vector3, w: Vector3, floor: number, left: number }
local shards: { Shard } = {}
-- Детали бойца летят от удара, скачут по полу и лежат, пока идёт итог. words — слова промпта, на которые он рассыпался.
function Fx.shatter(parts: { BasePart }, words: { string }, p: Vector3, dir: Vector3, u: number, floor: number, color: Color3?)
	for _, part in parts do
		local out = part.Position - p
		local v = (V(out.X, math.abs(out.Y) + 1.2 * u, out.Z) * (1.6 + rnd:NextNumber() * 1.6) + dir * u * (3 + rnd:NextNumber() * 6)) + V(rnd:NextNumber() - 0.5, rnd:NextNumber(), rnd:NextNumber() - 0.5) * 5 * u
		table.insert(shards, { part = part, cf = part.CFrame, v = v, w = V(rnd:NextNumber() - 0.5, rnd:NextNumber() - 0.5, rnd:NextNumber() - 0.5) * 18, floor = floor + math.min(part.Size.X, part.Size.Y, part.Size.Z) * 0.4, left = 5 })
	end
	Words.heap(words, p, V(dir.X * 2.4, 3.4, dir.Z * 2.4) * u, 0.72 * u, floor, 3.4, color)
end
local function stepShards(dt: number)
	for i = #shards, 1, -1 do
		local s = shards[i]
		s.left -= dt
		if s.left <= 0 or not s.part.Parent then
			s.part:Destroy()
			shards[i] = shards[#shards]
			shards[#shards] = nil
			continue
		end
		if s.v.Magnitude < 0.5 and s.cf.Position.Y <= s.floor + 0.05 then
			continue -- улёгся
		end
		s.v -= V(0, 62 * dt, 0)
		local p = s.cf.Position + s.v * dt
		if p.Y < s.floor then
			p = V(p.X, s.floor, p.Z)
			s.v = V(s.v.X * 0.62, if math.abs(s.v.Y) > 6 then math.abs(s.v.Y) * 0.36 else 0, s.v.Z * 0.62)
			s.w *= 0.55
		end
		s.cf = CFrame.new(p) * s.cf.Rotation * CFrame.Angles(s.w.X * dt, s.w.Y * dt, s.w.Z * dt)
		Pool.shift(s.part, s.cf)
	end
end

------------------------------------------------------------------------------ шаг
function Fx.start()
	Pool.start()
	Words.start()
	for _ = 1, 5 do -- три вспышки и два света ринга
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency = true, false, false, false, false, 1
		part.Size = Vector3.one * 0.1
		part.Name = "Flash"
		local light = Instance.new("PointLight")
		light.Shadows, light.Enabled = false, false
		light.Parent = part
		part.Parent = Pool.folder
		table.insert(lamps, { part = part, light = light, left = 0, life = 1, power = 0 })
	end
	for i = 1, 2 do
		local l = lamps[i + 3]
		l.part.Name, l.light.Color, l.light.Brightness = "Studio", Color3.fromHex(STUDIO[i].color), STUDIO[i].power
		studio[i] = { part = l.part, light = l.light }
	end
	lamps[4], lamps[5] = nil, nil
	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "FightTint"
	tint.Enabled = false
	tint.Parent = Lighting
end

function Fx.step(dt: number)
	if not tint then
		return
	end
	local slow = dt * Fx.rate
	Burst.step(slow)
	stepShards(slow)
	stepStars(dt * math.max(0.35, Fx.rate)) -- звезда горит и в остановленном кадре
	stepRings(slow)
	stepBolts(dt)
	stepLamps(dt)
	stepTint(dt)
	Words.step(dt, Fx.rate)
	Pool.flush()
end

return Fx
