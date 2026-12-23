--!strict
-- Тело бота: ходит, плывёт, прыгает и летит от удара так же, как персонаж на клиенте.
local Config = require("../../src/shared/core/Config")
local Hold = require("../../src/shared/core/Hold")
local Layout = require("../../src/shared/core/Layout")
local Move = require("../../src/shared/core/Move")
local Types = require("../../src/shared/core/Types")
local Water = require("../../src/shared/core/Water")
local Ground = require("./Ground")

export type Goal = { x: number, z: number, layer: number }
export type Legs = {
	x: number,
	y: number,
	z: number,
	vy: number,
	layer: number,
	aim: Goal?,
	shove: { vx: number, vz: number, stop: number }?,
	flight: { x: number, z: number, fx: number, fz: number, start: number, finish: number }?,
	gap: { index: number, ready: number, falls: boolean }?,
	side: number, -- с какой стороны обходит моржа: 1 или -1
}

local Legs = {}

local GRAVITY = 196.2
local SWIM = Config.player.swimDepth
local LEAP = 7.2 -- обычный прыжок
local KICK = 4.7 -- из воды прыгают на столько выше поверхности
local PUSH = 14 -- морж отодвигает человека, как в Motion на клиенте
local HOLD = Layout.hold

function Legs.new(): Legs
	return { x = 0, y = 0, z = 30, vy = 0, layer = Ground.FLOOR, side = 1 }
end

function Legs.place(b: Legs, x: number, y: number, z: number)
	b.x, b.y, b.z, b.vy = x, y, z, 0
	b.aim, b.shove, b.flight, b.gap = nil, nil, nil, nil
	b.layer = Ground.FLOOR
	if y >= Layout.gallery.bottom and Ground.onGallery(x, z) then
		b.layer = Ground.GALLERY
	elseif y > 2 and math.abs((Ground.stair(x, z) or -99) - y) < 2 then
		b.layer = Ground.STAIRS
	end
end

function Legs.surface(b: Legs, s: Types.Snapshot, now: number): number
	return Water.at(s.water, now, b.x, b.z)
end

local function support(b: Legs, s: Types.Snapshot, now: number): number
	local float = Legs.surface(b, s, now) - SWIM
	if b.layer == Ground.GALLERY then
		return Layout.gallery.top
	elseif b.layer == Ground.STAIRS then
		return math.max(Ground.stair(b.x, b.z) or 0, float)
	end
	return math.max(if b.z > Layout.door.z then Water.slip(b.z) else 0, float)
end

function Legs.jump(b: Legs, s: Types.Snapshot, now: number)
	if b.vy ~= 0 then
		return
	end
	local surface = Legs.surface(b, s, now)
	local height = if surface - b.y > 2.8 then surface + KICK - b.y else LEAP
	b.vy = math.sqrt(2 * GRAVITY * height)
end

local function slide(b: Legs, level: number, dx: number, dz: number)
	if Ground.free(level, b.x + dx, b.z + dz, b.layer) then
		b.x += dx
		b.z += dz
	elseif Ground.free(level, b.x + dx, b.z, b.layer) then
		b.x += dx
	elseif Ground.free(level, b.x, b.z + dz, b.layer) then
		b.z += dz
	end
end

-- Дорога внутри моржа: якоря бот проходит сам, разрывы — по бочкам, иногда срывается.
local function insideStep(b: Legs, goal: Goal?, speed: number, now: number, dt: number, crossing: () -> (number, boolean))
	if b.y < 0 then
		b.y -= 40 * dt
		return
	end
	if goal == nil then
		return
	end
	local s = Hold.along(b.z)
	local want = Hold.along(goal.z)
	local side = goal.x - b.x
	b.x += math.clamp(side, -speed * 0.6 * dt, speed * 0.6 * dt)
	if math.abs(want - s) < 0.3 then
		return
	end
	local dir = math.sign(want - s)
	local to = s + dir * math.min(math.abs(want - s), speed * dt)
	local gap = b.gap
	if Hold.platformAt(to) == nil then
		for i = 1, #HOLD.platforms - 1 do
			local from, upTo = HOLD.platforms[i][2], HOLD.platforms[i + 1][1]
			if to > from and to < upTo then
				if from == HOLD.gapRope.from then
					return -- этот разрыв только на канате
				end
				if gap == nil or gap.index ~= i then
					local wait, falls = crossing()
					gap = { index = i, ready = now + wait, falls = falls }
					b.gap = gap
				end
				local g = gap :: any
				if now < g.ready then
					return
				end
				if g.falls and math.abs(to - (from + upTo) / 2) < 1 then
					b.y = -0.5
					return
				end
			end
		end
	elseif gap ~= nil then
		b.gap = nil
	end
	b.z = HOLD.origin.z + to
end

-- host — где морж: сквозь него не проходят.
function Legs.step(
	b: Legs,
	s: Types.Snapshot,
	id: number,
	goal: Goal?,
	host: { x: number, z: number, y: number },
	pace: number,
	now: number,
	dt: number,
	crossing: () -> (number, boolean)
)
	local p = s.players[tostring(id)]
	if p == nil or p.state == "moving" or p.state == "wait" then
		return
	end
	local fly = b.flight
	if fly then
		local k = math.clamp((now - fly.start) / (fly.finish - fly.start), 0, 1)
		b.x, b.z = fly.fx + (fly.x - fly.fx) * k, fly.fz + (fly.z - fly.fz) * k
		if k >= 1 then
			b.flight = nil
		end
		return
	end
	local inside = Hold.inside(b.x)
	local shove = b.shove
	if shove and now >= shove.stop then
		b.shove, shove = nil, nil
	end
	if inside then
		if shove then
			b.x = math.clamp(b.x + shove.vx * dt, HOLD.origin.x - 7, HOLD.origin.x + 7)
			return
		end
		insideStep(b, goal, Move.speed(s, id, 0, now) * pace, now, dt, crossing)
		return
	end
	local level = Water.level(s.water, now)
	if shove then
		slide(b, level, shove.vx * dt, shove.vz * dt)
	elseif p.rope then
		local dx, dz = host.x - b.x, host.z - b.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d > 6 then
			local v = math.min(24, (d - 6) / math.max(0.2, p.rope.finish - now)) * dt
			b.x += dx / d * v
			b.z += dz / d * v
			if b.layer ~= Ground.FLOOR and not Ground.free(level, b.x, b.z, b.layer) then
				b.layer = Ground.FLOOR
			end
		end
	elseif goal and p.state == "house" then
		local depth = math.max(0, Legs.surface(b, s, now) - b.y)
		local left = Move.speed(s, id, depth, now) * pace * dt
		for _ = 1, 2 do
			local aim = b.aim
			if aim == nil then
				local ax, az, layer = Ground.aim(level, b.x, b.z, b.layer, goal.x, goal.z, goal.layer)
				aim = { x = ax, z = az, layer = layer }
				b.aim = aim
			end
			local a = aim :: Goal
			local dx, dz = a.x - b.x, a.z - b.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d > left then
				b.x += dx / d * left
				b.z += dz / d * left
				break
			end
			b.x, b.z = a.x, a.z
			b.layer = a.layer
			left -= d
			b.aim = nil
		end
	end
	if p.state == "house" and not p.rope then
		local dx, dz = b.x - host.x, b.z - host.z
		local d = math.sqrt(dx * dx + dz * dz)
		local reach = Config.host.radius + Config.player.radius
		if d < reach and b.y < host.y + Config.host.height - 1 then
			local go = math.min(PUSH * dt, reach - d)
			if d < 0.05 then
				dx, dz, d = 1, 0, 1
			end
			slide(b, level, dx / d * go, dz / d * go)
			-- упёрся в моржа по дороге: обходит боком, а в стену — другим боком
			if goal and (goal.x - b.x) * dx + (goal.z - b.z) * dz < 0 then
				local step = Move.speed(s, id, 0, now) * pace * dt * b.side
				local x, z = b.x, b.z
				slide(b, level, -dz / d * step, dx / d * step)
				if b.x == x and b.z == z then
					b.side = -b.side
				end
				b.aim = nil
			end
		end
	end
	local floor = support(b, s, now)
	if b.vy > 0 or b.y > floor then
		b.vy -= GRAVITY * dt
		b.y += b.vy * dt
	end
	if b.y <= floor then
		b.y, b.vy = floor, 0
	end
	-- вода подняла выше ступеней: теперь плывёт
	if b.layer == Ground.STAIRS and b.y > (Ground.stair(b.x, b.z) or 0) + 1 and Ground.free(level, b.x, b.z, Ground.FLOOR) then
		b.layer = Ground.FLOOR
	end
end

return Legs
