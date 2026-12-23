--!strict
-- Какая мебель стоит между головой и камерой. По Layout, без лучей: у картинки дома столкновений нет.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")

local Lens = {}

local function slab(a: number, d: number, low: number, high: number, t0: number, t1: number): (number, number)
	if math.abs(d) < 1e-9 then
		if a < low or a > high then
			return 1, 0
		end
		return t0, t1
	end
	local p, q = (low - a) / d, (high - a) / d
	return math.max(t0, math.min(p, q)), math.min(t1, math.max(p, q))
end

-- Ближайший к голове предмет на отрезке. nil — чисто.
function Lens.blocking(ax: number, ay: number, az: number, bx: number, by: number, bz: number): string?
	local best: string?, at: number = nil, math.huge
	for _, b in Layout.furniture do
		local t0, t1 = slab(ax, bx - ax, b.x - b.sx / 2, b.x + b.sx / 2, 0, 1)
		t0, t1 = slab(ay, by - ay, b.y0, b.y1, t0, t1)
		t0, t1 = slab(az, bz - az, b.z - b.sz / 2, b.z + b.sz / 2, t0, t1)
		if t0 <= t1 and t0 < at then
			best, at = b.id, t0
		end
	end
	return best
end

local GAP = 0.6

-- Принадлежит ли деталь с серединой в (x, y, z) и шириной size предмету id.
function Lens.belongs(id: string, x: number, y: number, z: number, size: number): boolean
	for _, b in Layout.furniture do
		if b.id == id then
			return math.abs(x - b.x) <= b.sx / 2 + GAP
				and math.abs(z - b.z) <= b.sz / 2 + GAP
				and y > b.y0 - 0.2
				and y < b.y1 + 1.5
				and size <= math.max(b.sx, b.sz) + 2
		end
	end
	return false
end

return Lens
