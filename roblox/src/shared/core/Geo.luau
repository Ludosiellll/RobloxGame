--!strict
-- Геометрия на полу дома: повороты, взгляд, расстояния до стен, путь ванны.
-- Поворот yaw как в CFrame.Angles(0, yaw, 0): 0 смотрит на −z, π/2 — на −x.

export type Box = { id: string, x: number, z: number, sx: number, sz: number, y0: number, y1: number }
export type Pose = { x: number, z: number, yaw: number }

local Geo = {}

local PI = math.pi
local TAU = PI * 2
local EYE = 3 -- мебель закрывает, если её верх выше ступней на столько
local LOW = 4 -- всё, что начинается выше этого над ступнями, луч не держит

function Geo.forward(yaw: number): (number, number)
	return -math.sin(yaw), -math.cos(yaw)
end

function Geo.yawTo(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Кратчайший поворот от a к b, от −π до π.
function Geo.angleDiff(a: number, b: number): number
	return (b - a + PI) % TAU - PI
end

function Geo.turn(yaw: number, target: number, maxStep: number): number
	local d = Geo.angleDiff(yaw, target)
	if math.abs(d) <= maxStep then
		return target
	end
	return (yaw + math.sign(d) * maxStep + PI) % TAU - PI
end

function Geo.distance(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

function Geo.boxDistance(x: number, z: number, b: Box): number
	local dx = math.max(math.abs(x - b.x) - b.sx / 2, 0)
	local dz = math.max(math.abs(z - b.z) - b.sz / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- Где луч из (x, z) по направлению (dx, dz) входит в расширенный ящик. nil — мимо. Внутри ящика — 0.
local function rayBox(x: number, z: number, dx: number, dz: number, b: Box, pad: number): number?
	local t0: number, t1: number = -math.huge, math.huge
	local hx, hz = b.sx / 2 + pad, b.sz / 2 + pad
	if math.abs(dx) < 1e-9 then
		if math.abs(x - b.x) > hx then
			return nil
		end
	else
		local a: number, c: number = (b.x - hx - x) / dx, (b.x + hx - x) / dx
		t0 = math.max(t0, math.min(a, c))
		t1 = math.min(t1, math.max(a, c))
	end
	if math.abs(dz) < 1e-9 then
		if math.abs(z - b.z) > hz then
			return nil
		end
	else
		local a: number, c: number = (b.z - hz - z) / dz, (b.z + hz - z) / dz
		t0 = math.max(t0, math.min(a, c))
		t1 = math.min(t1, math.max(a, c))
	end
	if t1 < 0 or t0 > t1 then
		return nil
	end
	return math.max(t0, 0)
end

function Geo.segmentHits(ax: number, az: number, bx: number, bz: number, b: Box, pad: number): boolean
	return (rayBox(ax, az, bx - ax, bz - az, b, pad) or math.huge) <= 1
end

-- Держит ли предмет взгляд на человека, чьи ступни на высоте feet.
local function blocks(b: Box, feet: number): boolean
	return b.y1 >= feet + EYE and b.y0 < feet + LOW
end

-- Человек внутри контура предмета и ниже его верха: сидит под столом.
local function under(b: Box, x: number, y: number, z: number): boolean
	return y < b.y0 and math.abs(x - b.x) <= b.sx / 2 and math.abs(z - b.z) <= b.sz / 2
end

-- Закрывает ли что-нибудь человека в (x, z) от глаз в (ex, ez). Дальность и угол не важны.
function Geo.hidden(ex: number, ez: number, x: number, feet: number, z: number, occluders: { Box }): boolean
	for _, b in occluders do
		if b.y1 >= feet + EYE then
			if under(b, x, feet, z) or (blocks(b, feet) and Geo.segmentHits(ex, ez, x, z, b, 0)) then
				return true
			end
		end
	end
	return false
end

-- Видна ли точка (x, z) со ступнями на высоте feet из позы. angle — полный угол клина.
function Geo.sees(pose: Pose, x: number, feet: number, z: number, range: number, angle: number, occluders: { Box }, forgive: number): boolean
	local dx, dz = x - pose.x, z - pose.z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist > range - forgive then
		return false
	end
	if dist > 1e-6 then
		-- край клина прощает на столько же стадов вбок
		local soft = if forgive > 0 then math.atan2(forgive, dist) else 0
		if math.abs(Geo.angleDiff(pose.yaw, Geo.yawTo(dx, dz))) > angle / 2 - soft then
			return false
		end
	end
	return not Geo.hidden(pose.x, pose.z, x, feet, z, occluders)
end

-- Веер лучей для рисования клина: направление и длина каждого луча.
function Geo.fan(pose: Pose, range: number, angle: number, rays: number, occluders: { Box }): { { x: number, z: number, d: number } }
	local near = {}
	for _, b in occluders do
		if blocks(b, 0) and Geo.boxDistance(pose.x, pose.z, b) < range then
			table.insert(near, b)
		end
	end
	local out: { { x: number, z: number, d: number } } = {}
	for i = 1, rays do
		local dx, dz = Geo.forward(pose.yaw - angle / 2 + angle * (i - 1) / math.max(1, rays - 1))
		local d: number = range
		for _, b in near do
			local hit = rayBox(pose.x, pose.z, dx, dz, b, 0)
			if hit ~= nil and (hit :: number) < d then
				d = hit :: number
			end
		end
		table.insert(out, { x = pose.x + dx * d, z = pose.z + dz * d, d = d })
	end
	return out
end

-- Попадает ли точка в полосу длиной length и шириной width, которая начинается в (x, z) и идёт по yaw.
function Geo.inStrip(x: number, z: number, yaw: number, length: number, width: number, px: number, pz: number): boolean
	local fx, fz = Geo.forward(yaw)
	local dx, dz = px - x, pz - z
	local along = dx * fx + dz * fz
	local side = math.abs(dx * fz - dz * fx)
	return along >= 0 and along <= length and side <= width / 2
end

-- Путь ванны: точки {x, z, y}.
function Geo.railLength(rail: { { number } }): number
	local sum = 0
	for i = 2, #rail do
		sum += Geo.distance(rail[i - 1][1], rail[i - 1][2], rail[i][1], rail[i][2])
	end
	return sum
end

function Geo.railAt(rail: { { number } }, s: number): { x: number, y: number, z: number, yaw: number }
	local left = math.max(0, s)
	for i = 2, #rail do
		local a, b = rail[i - 1], rail[i]
		local len = Geo.distance(a[1], a[2], b[1], b[2])
		if left <= len or i == #rail then
			local k = math.min(1, left / len)
			return {
				x = a[1] + (b[1] - a[1]) * k,
				z = a[2] + (b[2] - a[2]) * k,
				y = a[3] + (b[3] - a[3]) * k,
				yaw = Geo.yawTo(b[1] - a[1], b[2] - a[2]),
			}
		end
		left -= len
	end
	error("a rail needs two points")
end

return Geo
