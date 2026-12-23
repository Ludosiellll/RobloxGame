--!strict
-- Трюм внутри моржа: места в координатах мира, якоря и бочки по часам сервера.
-- s — путь по дороге, 0 у входа.
local Layout = require("./Layout")

export type Place = { x: number, y: number, z: number }

local Hold = {}

local H = Layout.hold
local O = H.origin
local TAU = math.pi * 2

local function place(x: number, s: number): Place
	return { x = O.x + x, y = O.y, z = O.z + s }
end

Hold.bell = place(H.bell.x, H.bell.s)
Hold.chest = place(H.chest.x, H.chest.s)
Hold.pearls = {} :: { Place }
for i, p in H.pearls do
	Hold.pearls[i] = place(p[1], p[2])
end

function Hold.inside(x: number): boolean
	return x > O.x - 100
end

function Hold.along(z: number): number
	return z - O.z
end

function Hold.start(slot: number): Place
	local p = H.start[slot]
	return place(p[1], p[2])
end

function Hold.swallowed(slot: number): Place
	local p = H.swallowed[slot]
	return place(p[1], p[2])
end

function Hold.platformAt(s: number): number?
	for i, p in H.platforms do
		if s >= p[1] and s <= p[2] then
			return i
		end
	end
	return nil
end

-- Куда вернуть сорвавшегося: середина площадки по ширине, ближе к разрыву, через который он шёл.
function Hold.back(platform: number, s: number): Place
	local p = H.platforms[platform]
	return place(0, math.clamp(s, p[1] + 3, p[2] - 3))
end

-- Якорь качается поперёк дороги. v — скорость по x, нужна для толчка.
function Hold.anchor(i: number, now: number): { x: number, z: number, r: number, v: number }
	local a = H.anchors[i]
	local w = TAU / a[2]
	local k = (now % a[2]) * w
	return { x = O.x + a[3] * math.sin(k), z = O.z + a[1], r = a[4], v = a[3] * w * math.cos(k) }
end

function Hold.barrel(i: number, now: number): { x: number, z: number, v: number }
	local b = H.barrels[i]
	local w = TAU / b[3]
	local k = (now % b[3]) * w
	return { x = O.x + b[1] + b[4] * math.sin(k), z = O.z + b[2], v = b[4] * w * math.cos(k) }
end

-- Канат через последний разрыв: куда долетит человек. nil — далеко от каната.
function Hold.swing(x: number, y: number, z: number): Place?
	local r = H.gapRope
	local s = z - O.z
	if math.abs(x - O.x - r.x) > r.range or math.abs(y - O.y) > 6 then
		return nil
	end
	if s <= r.from + 1 and s >= r.from - r.range then
		return place(r.x, r.to + 2.5)
	elseif s >= r.to - 1 and s <= r.to + r.range then
		return place(r.x, r.from - 2.5)
	end
	return nil
end

return Hold
