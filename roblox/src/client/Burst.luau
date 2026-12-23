--!strict
-- Летящая мелочь: брызги, пар, пыль, искры, перец, щепки, пуговицы. Части заведены заранее и ходят по кругу.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Batch = require("./Batch")
local Shapes = require("./Shapes")

type Kind = {
	count: number,
	spec: Shapes.Spec,
	gravity: number,
	life: number,
	fade: boolean, -- тает под конец; иначе исчезает, коснувшись пола
	drag: number,
	bounce: number,
}
type Bit = { part: BasePart, pos: Vector3, vel: Vector3, spin: Vector3, turn: Vector3, age: number, life: number, floor: number, alive: boolean }

local Burst = {}

local C = Look.color
local PARKED = CFrame.new(0, -220, 0)
local FOAM = Color3.fromRGB(226, 240, 232)

local KINDS: { [string]: Kind } = {
	drop = { count = 90, spec = Shapes.egg(0.5, 0.8, 0.5, 0, 0, 0, C.glow), gravity = 70, life = 1.6, fade = false, drag = 0.4, bounce = 0 },
	foam = { count = 52, spec = Shapes.egg(1.3, 1, 1.3, 0, 0, 0, FOAM), gravity = 46, life = 1.1, fade = true, drag = 1.6, bounce = 0 },
	steam = { count = 16, spec = Shapes.egg(0.8, 0.8, 0.8, 0, 0, 0, C.rope), gravity = -5, life = 1.3, fade = true, drag = 1.4, bounce = 0 },
	dust = { count = 20, spec = Shapes.egg(1.3, 0.9, 1.3, 0, 0, 0, C.sand), gravity = -2, life = 0.7, fade = true, drag = 4, bounce = 0 },
	spark = { count = 26, spec = Shapes.glow(Shapes.ball(0.3, 0, 0, 0, C.gold)), gravity = 30, life = 0.8, fade = false, drag = 1, bounce = 0.4 },
	pepper = { count = 24, spec = Shapes.box(0.2, 0.2, 0.2, 0, 0, 0, C.ink), gravity = 9, life = 1.6, fade = false, drag = 2.4, bounce = 0 },
	splinter = { count = 20, spec = Shapes.box(0.25, 0.2, 1.3, 0, 0, 0, C.plank), gravity = 80, life = 1.4, fade = false, drag = 0.4, bounce = 0.3 },
	button = { count = 3, spec = Shapes.rod(0.9, 0.3, 0, 0, 0, C.gold), gravity = 60, life = 2.6, fade = false, drag = 0.2, bounce = 0.55 },
}

local pools: { [string]: { next: number, bits: { Bit } } } = {}
local random = Random.new()

function Burst.start(view: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Bits"
	for name, kind in KINDS do
		local bits: { Bit } = {}
		for _ = 1, kind.count do
			local part = Shapes.part(kind.spec, folder)
			part.CFrame = PARKED
			table.insert(bits, {
				part = part,
				pos = Vector3.zero,
				vel = Vector3.zero,
				spin = Vector3.zero,
				turn = Vector3.zero,
				age = 0,
				life = 1,
				floor = 0,
				alive = false,
			})
		end
		pools[name] = { next = 1, bits = bits }
	end
	folder.Parent = view
end

-- count кусочков из точки at: скорость along, разброс spread в каждую сторону. Ниже floor не падают.
function Burst.spray(name: string, count: number, at: Vector3, along: Vector3, spread: number, floor: number?)
	local pool, kind = pools[name], KINDS[name]
	if not pool then
		return
	end
	for _ = 1, math.min(count, #pool.bits) do
		local bit = pool.bits[pool.next]
		pool.next = pool.next % #pool.bits + 1
		bit.pos = at
		bit.vel = along + random:NextUnitVector() * spread * random:NextNumber(0.35, 1)
		bit.spin = random:NextUnitVector() * random:NextNumber(4, 14)
		bit.turn = random:NextUnitVector() * math.pi
		bit.age = 0
		bit.life = kind.life * random:NextNumber(0.75, 1.15)
		bit.floor = floor or -100
		bit.alive = true
		bit.part.Transparency = 0
	end
end

function Burst.step(dt: number)
	for name, pool in pools do
		local kind = KINDS[name]
		for _, bit in pool.bits do
			if not bit.alive then
				continue
			end
			bit.age += dt
			bit.vel = bit.vel * math.exp(-kind.drag * dt) - Vector3.new(0, kind.gravity * dt, 0)
			bit.pos += bit.vel * dt
			bit.turn += bit.spin * dt
			if bit.pos.Y < bit.floor then
				if kind.bounce > 0 and bit.vel.Y < -6 then
					bit.pos = Vector3.new(bit.pos.X, bit.floor, bit.pos.Z)
					bit.vel = Vector3.new(bit.vel.X * 0.6, -bit.vel.Y * kind.bounce, bit.vel.Z * 0.6)
				elseif kind.bounce > 0 then
					bit.pos = Vector3.new(bit.pos.X, bit.floor, bit.pos.Z)
					bit.vel, bit.spin = Vector3.zero, Vector3.zero
				else
					bit.age = bit.life
				end
			end
			if bit.age >= bit.life then
				bit.alive = false
				Batch.move(bit.part, PARKED)
				continue
			end
			if kind.fade then
				bit.part.Transparency = math.max(0, bit.age / bit.life - 0.45) / 0.55
			end
			Batch.move(bit.part, CFrame.new(bit.pos) * CFrame.Angles(bit.turn.X, bit.turn.Y, bit.turn.Z))
		end
	end
end

return Burst
