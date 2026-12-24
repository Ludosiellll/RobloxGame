--!strict
-- Брызги: каждая — деталь из запаса с простой физикой. Куски сжимаются в конце жизни, прозрачность не трогаем: так дешевле и чётче.
local Pool = require("./Pool")
local Stuff = require("./Stuff")

type Chip = Stuff.Chip
type Grain = { b: Pool.Bit, c: Chip, p: Vector3, v: Vector3, r: CFrame, w: Vector3, life: number, left: number, size: Vector3, floor: number, phase: number, u: number, flat: boolean, shrunk: number }

local Burst = {}
local grains: { Grain } = {}
local rnd = Random.new()
Burst.floor = 0.2 -- высота настила, ставит тот, кто зовёт

-- p — точка, dir — куда летит основная масса (нулевой — во все стороны), n — сколько, u — стадов в единице боя
function Burst.throw(c: Chip, p: Vector3, dir: Vector3, n: number, color: Color3, u: number, force: number?, floor: number?)
	if Pool.small then
		n = math.ceil(n * 0.6)
	end
	local tint = if c.color then Color3.fromHex(c.color) else color
	local k = force or 1
	local aim = if dir.Magnitude > 0.01 then dir.Unit else Vector3.zero
	for _ = 1, n do
		local size = c.size * (1 - c.spread * rnd:NextNumber()) * u
		local b = Pool.take(c.shape :: any, size, tint:Lerp(Color3.new(0, 0, 0), rnd:NextNumber() * 0.18), c.mat, c.trans)
		if not b then
			return
		end
		local a, h = rnd:NextNumber() * math.pi * 2, rnd:NextNumber()
		local side = Vector3.new(math.cos(a), h * 1.1 - 0.2, math.sin(a))
		local speed = (side * 0.62 + aim * (0.35 + rnd:NextNumber() * 0.8)) * c.speed * k * (0.45 + rnd:NextNumber() * 0.75) + Vector3.new(0, c.up * k * (0.35 + rnd:NextNumber() * 0.7), 0)
		local life = c.life * (0.65 + rnd:NextNumber() * 0.5)
		table.insert(grains, {
			b = b, c = c, p = p + side * 0.2 * u, v = speed * u, r = CFrame.Angles(a, h * 6, 0), w = Vector3.new(rnd:NextNumber() - 0.5, rnd:NextNumber() - 0.5, rnd:NextNumber() - 0.5) * 2 * c.spin,
			life = life, left = life, size = size, floor = (floor or Burst.floor) + size.Y * 0.3, phase = a, u = u, flat = false, shrunk = 1,
		})
	end
end

-- Клубы: упругие белёсые комки, как глиняная пыль.
local PUFF: Chip = { shape = "ball", mat = Enum.Material.SmoothPlastic, size = Vector3.one * 0.62, spread = 0.55, speed = 4.2, up = 1.6, grav = -1.5, drag = 4.2, bounce = 0, life = 0.55, spin = 0, trans = 0.35 }
function Burst.puff(p: Vector3, n: number, color: Color3, u: number, size: number?, force: number?)
	local c = table.clone(PUFF)
	c.size *= size or 1
	Burst.throw(c, p, Vector3.zero, n, color, u, force)
end

function Burst.count(): number
	return #grains
end

function Burst.step(dt: number)
	if dt <= 0 then
		return
	end
	for i = #grains, 1, -1 do
		local g = grains[i]
		local c = g.c
		g.left -= dt
		if g.left <= 0 then
			Pool.give(g.b)
			grains[i] = grains[#grains]
			grains[#grains] = nil
			continue
		end
		if not g.flat then
			local slow = math.exp(-c.drag * dt)
			g.v = Vector3.new(g.v.X * slow, g.v.Y * slow - c.grav * g.u * dt, g.v.Z * slow)
			if c.flutter and g.v.Y < 0 then -- лист качается, пока падает
				g.v = Vector3.new(g.v.X + math.cos(g.left * 7 + g.phase) * 9 * dt * g.u, math.max(g.v.Y, -2.2 * g.u), g.v.Z + math.sin(g.left * 6 + g.phase) * 6 * dt * g.u)
			end
			g.p += g.v * dt
			if g.p.Y < g.floor and c.grav > 0 then
				g.p = Vector3.new(g.p.X, g.floor, g.p.Z)
				if c.splat then
					g.flat = true
					Pool.size(g.b, g.size * 0.8)
				elseif math.abs(g.v.Y) > 2 * g.u and c.bounce > 0 then
					g.v = Vector3.new(g.v.X * 0.7, -g.v.Y * c.bounce, g.v.Z * 0.7)
					g.w *= 0.7
				else
					g.v = Vector3.new(g.v.X * 0.6, 0, g.v.Z * 0.6)
					g.w *= 0.5
				end
			end
		end
		-- последнюю треть жизни сжимается в три шага
		local k = g.left / g.life
		local want = if k > 0.33 then 1 elseif k > 0.2 then 0.72 elseif k > 0.09 then 0.45 else 0.2
		if want ~= g.shrunk then
			g.shrunk = want
			Pool.size(g.b, g.size * want)
		end
		if c.along and g.v.Magnitude > 0.1 then
			Pool.move(g.b, CFrame.lookAt(g.p, g.p + g.v))
		else
			if c.spin > 0 then
				g.r *= CFrame.Angles(g.w.X * dt, g.w.Y * dt, g.w.Z * dt)
			end
			Pool.move(g.b, CFrame.new(g.p) * g.r)
		end
	end
end

return Burst
