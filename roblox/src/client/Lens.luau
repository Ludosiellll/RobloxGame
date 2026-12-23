--!strict
-- Какая мебель стоит между головой и камерой. По Layout, без лучей: у картинки дома столкновений нет.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")

local Lens = {}

-- Штурвал — не мебель: ходить сквозь него можно, но у стены камера смотрит на балкон как раз через него.
local wheel = Layout.spots.wheel
local SCREENS = table.clone(Layout.furniture)
table.insert(SCREENS, { id = "wheel", x = wheel.x, z = wheel.z, sx = 7, sz = 2.4, y0 = wheel.y, y1 = wheel.y + 7.4 } :: any)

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

-- Проходит ли отрезок a — b через ящик или кончается в нём.
function Lens.hits(ax: number, ay: number, az: number, bx: number, by: number, bz: number, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number): boolean
	local t0, t1 = slab(ax, bx - ax, x0, x1, 0, 1)
	t0, t1 = slab(ay, by - ay, y0, y1, t0, t1)
	t0, t1 = slab(az, bz - az, z0, z1, t0, t1)
	return t0 <= t1
end

-- Ближайший к голове предмет на отрезке. nil — чисто.
function Lens.blocking(ax: number, ay: number, az: number, bx: number, by: number, bz: number): string?
	local best: string?, at: number = nil, math.huge
	for _, b in SCREENS do
		local t0, t1 = slab(ax, bx - ax, b.x - b.sx / 2, b.x + b.sx / 2, 0, 1)
		t0, t1 = slab(ay, by - ay, b.y0, b.y1, t0, t1)
		t0, t1 = slab(az, bz - az, b.z - b.sz / 2, b.z + b.sz / 2, t0, t1)
		if t0 <= t1 and t0 < at then
			best, at = b.id, t0
		end
	end
	return best
end

-- Под чем или в чём стоит сама камера: столешница перед объективом закрывает весь зал, хотя голову видно.
function Lens.under(x: number, y: number, z: number): string?
	for _, b in Layout.furniture do
		if b.y0 > 0 and y > b.y0 - 4 and y < b.y1 + 0.6 and math.abs(x - b.x) < b.sx / 2 + 1 and math.abs(z - b.z) < b.sz / 2 + 1 then
			return b.id
		end
	end
	return nil
end

-- Насколько прозрачна своя вещь в руках. У стены камера стоит вплотную, и крупная вещь закрыла бы полэкрана.
function Lens.near(distance: number): number
	return math.clamp((7 - distance) / 4, 0, 0.7)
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
