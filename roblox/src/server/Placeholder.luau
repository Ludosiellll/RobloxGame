--!strict
-- Серый вариант дома: простые тела в цветах моржа поверх невидимых стен из Build.
-- Рисует то, чего нет в файле дома: сам дом, берег, трюм или одни подвижные детали. Имена — из docs/HOUSE_IMPORT.md.
-- Только картинка: ни столкновений, ни лучей, ни касаний.

local Build = require("@game/ReplicatedStorage/Shared/Build")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")

local C = Look.color
local HALL = Layout.rooms[1]

type Furniture = Layout.Box

local Placeholder = {}

local root: Folder
local current: Instance -- куда складывать следующие тела

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function finish(part: Part, color: Color3, shadow: boolean?)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = shadow == true
	part.Material = Enum.Material.SmoothPlastic
	part.CollisionGroup = Build.group.nothing
	part.Color = color
	part.Parent = current
end

local function block(cf: CFrame, size: Vector3, color: Color3, shadow: boolean?): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cf
	finish(part, color, shadow)
	return part
end

-- Ящик по центру низа.
local function crate(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, shadow: boolean?): Part
	return block(CFrame.new(x, y + sy / 2, z), v(sx, sy, sz), color, shadow)
end

local function along(a: Vector3, b: Vector3): CFrame
	local dir = (b - a).Unit
	return CFrame.lookAt((a + b) / 2, b, if math.abs(dir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis)
end

local function beam(a: Vector3, b: Vector3, width: number, height: number, color: Color3, shadow: boolean?): Part
	return block(along(a, b), v(width, height, (b - a).Magnitude), color, shadow)
end

local function tube(a: Vector3, b: Vector3, diameter: number, color: Color3, shadow: boolean?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = v((b - a).Magnitude, diameter, diameter)
	part.CFrame = along(a, b) * CFrame.Angles(0, math.pi / 2, 0) -- ось цилиндра — x
	finish(part, color, shadow)
	return part
end

local function ball(at: Vector3, diameter: number, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = v(diameter, diameter, diameter)
	part.CFrame = CFrame.new(at)
	finish(part, color, true)
	return part
end

local function glowing(part: Part): Part
	part.Material = Enum.Material.Neon
	return part
end

local function section(name: string)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = root
	current = folder
end

-- Всё, что нарисует fn, лежит в одной модели: её ищут по имени и двигают целиком.
local function named(name: string, fn: () -> ())
	local model = Instance.new("Model")
	model.Name = name
	local outer = current
	model.Parent = outer
	current = model
	fn()
	current = outer
end

----------------------------------------------------------------- Корпус корабля

-- Доски пола с тёмными щелями, верх ровно на y = 0: клин взгляда рисуется в 0,06 над ним.
local function planks(x0: number, x1: number, z0: number, z1: number, tones: { Color3 })
	crate((x0 + x1) / 2, -1, (z0 + z1) / 2, x1 - x0, 0.85, z1 - z0, C.ink)
	local n = math.max(1, math.round((x1 - x0) / 4))
	local w = (x1 - x0) / n
	for i = 1, n do
		local x = x0 + (i - 0.5) * w
		-- стык досок в шахматном порядке
		local cut = z0 + (z1 - z0) * (if i % 2 == 0 then 0.36 else 0.62)
		for k, span in { { z0, cut }, { cut, z1 } } do
			local length = span[2] - span[1] - 0.1
			crate(x, -0.5, (span[1] + span[2]) / 2, w - 0.12, 0.5, length, tones[(i + k) % #tones + 1])
		end
	end
end

-- Обшивка: горизонтальные доски разного тона и чуть разной толщины.
local function strakes(w: Layout.Box)
	local n = math.max(1, math.round((w.y1 - w.y0) / 3.2))
	local h = (w.y1 - w.y0) / n
	local thinX = w.sx <= w.sz
	for i = 1, n do
		local extra = if i % 2 == 0 then 0.14 else 0
		local size = if thinX then v(w.sx + extra, h, w.sz) else v(w.sx, h, w.sz + extra)
		block(CFrame.new(w.x, w.y0 + (i - 0.5) * h, w.z), size, if i % 2 == 0 then C.hull else C.hullDark)
	end
end

local function hull(pieces: { Build.Piece })
	section("Hull")
	for i, r in Layout.rooms do
		planks(r.x0, r.x1, r.z0, r.z1, if i == 1 then { C.plank, C.plankDark } else { C.plankDark, C.ochreDark })
	end
	for _, w in Layout.walls do
		strakes(w)
	end
	for i, p in pieces do
		local roof = p.id:find("^vault") or p.id:find("^ceiling")
		if roof or p.id:find("^gable") then
			block(p.cframe, p.size, if i % 2 == 0 then C.hull else C.hullDark)
		end
	end
	-- киль сверху и доска с именем над входом, видны со слипа
	crate(0, HALL.ceiling + 0.8, 0, 2.6, 2.4, 54, C.ochreDark)
	crate(0, 21.6, HALL.z1 + 0.8, 15, 2.6, 0.5, C.rope)
	crate(0, 21.3, HALL.z1 + 0.65, 16, 3.2, 0.4, C.leather)
end

-- Шпангоуты зала: стойка от пола и дуга по своду. Над дверями стойка начинается выше проёма.
local function ribs()
	section("Ribs")
	local arc = Build.vault()
	for z = -22, 20, 7 do
		for i = 2, #arc do
			beam(arc[i - 1] + v(0, -0.6, z), arc[i] + v(0, -0.6, z), 1.4, 1.4, C.leather)
		end
		for side = -1, 1, 2 do
			local low = if z == -8 then Layout.doorHeight + 1.2 else 0
			beam(v(side * 31.1, low, z), v(side * 31.1, 26, z), 1.4, 1.1, C.leather)
		end
	end
	crate(0, HALL.ceiling - 2.6, 0, 2.4, 1.6, 47, C.ochreDark)
	for _, r in Layout.rooms do
		if r ~= HALL then
			for z = r.z0 + 3, r.z1 - 2, 7 do
				crate((r.x0 + r.x1) / 2, r.ceiling - 1.1, z, r.x1 - r.x0, 1.1, 1.2, C.leather)
			end
		end
	end
end

-- Рама проёма: axis — вдоль какой оси тянется стена.
local function frame(x: number, z: number, axis: string, width: number, height: number, color: Color3)
	local function put(offset: number, y: number, w: number, h: number)
		if axis == "x" then
			crate(x + offset, y, z, w, h, 1.7, color)
		else
			crate(x, y, z + offset, 1.7, h, w, color)
		end
	end
	put(-width / 2 - 0.4, 0, 1, height)
	put(width / 2 + 0.4, 0, 1, height)
	put(0, height, width + 2.8, 1.1)
end

local portholes = 0

local function porthole(x: number, y: number, z: number, axis: string, radius: number)
	local dir = if axis == "x" then Vector3.zAxis else Vector3.xAxis -- поперёк стены
	local at = v(x, y, z)
	tube(at - dir * 0.8, at + dir * 0.8, radius * 2 + 1, C.ochre)
	portholes += 1
	glowing(tube(at - dir * 0.9, at + dir * 0.9, radius * 2, C.teal)).Name = `porthole-{portholes}`
	beam(at - dir * 0.95, at + dir * 0.95, 0.3, radius * 2, C.ochreDark)
end

local function openings()
	section("Openings")
	for _, d in Layout.doors do
		frame(d.x, d.z, d.axis, Layout.doorWidth, Layout.doorHeight, C.ochreDark)
	end
	frame(Layout.door.x, Layout.door.z, "x", Layout.door.width, Layout.door.height, C.ochre)
	for side = -1, 1, 2 do
		porthole(side * 18, 13, 24, "x", 2.4)
		porthole(side * 32, 14.5, 16, "z", 2.2)
		porthole(side * 32, 23.4, 4, "z", 1.7)
		porthole(side * 12.5, 13, -48, "x", 2)
		porthole(side * 32, 9, -42, "x", 1.8)
		porthole(side * 44, 12.5, 8, "x", 2)
	end
	porthole(-56, 10.5, -8, "z", 3.4) -- сюда смотрит телескоп
	porthole(-56, 13, -18.5, "z", 1.8)
	porthole(56, 13.5, -15, "z", 2)
	porthole(56, 14.5, 5, "z", 1.6)
end

local function gallery()
	section("Gallery")
	local g = Layout.gallery
	for _, s in g.strips do
		local x, z, sx, sz = (s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2, s.x1 - s.x0, s.z1 - s.z0
		crate(x, g.bottom, z, sx, g.top - g.bottom, sz, C.ochreDark)
		-- доски настила поперёк галереи
		local n = math.round(math.max(sx, sz) / 4)
		for i = 1, n do
			local t = (i - 0.5) / n
			local px = if sx > sz then s.x0 + sx * t else x
			local pz = if sx > sz then z else s.z0 + sz * t
			local color = if i % 2 == 0 then C.plank else C.plankDark
			crate(px, g.top - 0.35, pz, (if sx > sz then sx / n else sx) - 0.1, 0.37, (if sx > sz then sz else sz / n) - 0.1, color)
		end
	end
	for _, r in Build.rails do
		local a, b = v(r.x0, g.top, r.z0), v(r.x1, g.top, r.z1)
		local along0 = if b.X - a.X > b.Z - a.Z then v(b.X - a.X, 0, 0) else v(0, 0, b.Z - a.Z)
		local start = v((a.X + b.X) / 2, g.top, (a.Z + b.Z) / 2) - along0 / 2
		beam(start + v(0, Build.railHeight - 0.2, 0), start + along0 + v(0, Build.railHeight - 0.2, 0), 0.6, 0.4, C.ochre, true)
		beam(start + v(0, 1.6, 0), start + along0 + v(0, 1.6, 0), 0.25, 0.25, C.rope)
		local n = math.max(1, math.round(along0.Magnitude / 4))
		for i = 0, n do
			local p = start + along0 * (i / n)
			tube(p, p + v(0, Build.railHeight, 0), 0.5, C.leather)
		end
	end
	for _, s in g.stairs do
		local x, width, run = (s.x0 + s.x1) / 2, s.x1 - s.x0, s.zBottom - s.zTop
		for side = -1, 1, 2 do
			local edge = x + side * (width / 2 - 0.25)
			local rail = beam(v(edge, -0.4, s.zBottom - 0.6), v(edge, g.top - 0.7, s.zTop), 0.5, 1.6, C.leather, true)
			-- перила — со стороны зала, у стены просто брус
			rail.Name = if side == (if x > 0 then -1 else 1) then `{s.id}-rail` else "beam"
		end
		local steps = 17
		for i = 1, steps do
			local t = (i - 0.5) / steps
			crate(x, g.top * t - 0.5, s.zBottom - run * t, width - 1, 0.5, run / steps + 0.25, if i % 2 == 0 then C.plank else C.plankDark, true)
		end
		crate(if x > 0 then s.x0 - 0.9 else s.x1 + 0.9, 0, s.zBottom - 2.25, 1.8, 0.7, 3.5, C.plank, true)
	end
	-- столбы под углами настила, у стен
	for side = -1, 1, 2 do
		tube(v(side * 24.4, 0, -23), v(side * 24.4, g.bottom, -23), 1.1, C.leather)
	end
end

---------------------------------------------------------------------- Мебель

local function barrel(x: number, y: number, z: number, d: number, h: number)
	tube(v(x, y, z), v(x, y + h, z), d * 0.88, C.plankDark, true)
	tube(v(x, y + h * 0.2, z), v(x, y + h * 0.8, z), d, C.plank, true)
	for _, k in { 0.17, 0.79 } do
		tube(v(x, y + h * k, z), v(x, y + h * (k + 0.05), z), d + 0.12, C.slateDark)
	end
end

-- Шкаф с полками: открытый спереди, front — куда смотрит (по x или z).
local function shelves(f: Furniture, front: Vector3, count: number)
	local h = f.y1 - f.y0
	local back = -front
	local wide = if front.X ~= 0 then f.sz else f.sx
	local deep = if front.X ~= 0 then f.sx else f.sz
	local side = v(front.Z, 0, front.X)
	local base = v(f.x, f.y0, f.z)
	local function put(offset: Vector3, w: number, height: number, d: number, color: Color3)
		local p = base + offset
		crate(p.X, p.Y, p.Z, if front.X ~= 0 then d else w, height, if front.X ~= 0 then w else d, color, true)
	end
	put(back * (deep / 2 - 0.2), wide, h, 0.4, C.hullDark)
	put(side * (wide / 2 - 0.3), 0.6, h, deep, C.leather)
	put(-side * (wide / 2 - 0.3), 0.6, h, deep, C.leather)
	put(v(0, h - 0.7, 0), wide + 0.3, 0.7, deep + 0.2, C.ochreDark)
	put(v(0, 0, 0), wide, 0.8, deep, C.ochreDark)
	for i = 1, count do
		local y = 0.8 + (h - 1.5) * i / (count + 1)
		put(v(0, y, 0), wide - 1, 0.3, deep - 0.4, C.plank)
		for k = -1, 1 do
			local p = base + side * (k * wide * 0.27) + v(0, y + 0.3, 0)
			tube(p, p + v(0, 1.1 + 0.35 * ((i + k) % 2), 0), 0.9, if (i + k) % 2 == 0 then C.slate else C.rope)
		end
	end
end

local function legs(f: Furniture, y0: number, y1: number, thick: number, inset: number, color: Color3)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local p = v(f.x + sx * (f.sx / 2 - inset), y0, f.z + sz * (f.sz / 2 - inset))
			tube(p, v(p.X, y1, p.Z), thick, color, true)
		end
	end
end

local function top(f: Furniture, thick: number, color: Color3)
	crate(f.x, f.y1 - thick, f.z, f.sx, thick, f.sz, color, true)
end

-- Подвижные детали: рисуются и вместе с серым домом, и поверх дома из файла, если в нём их нет.
local moving: { [string]: () -> () } = {}

local function piece(id: string): Furniture
	for _, f in Layout.furniture do
		if f.id == id then
			return f
		end
	end
	error(`нет мебели {id}`)
end

moving["clock-bob"] = function()
	local f = piece("clock")
	named("clock-bob", function()
		local bob = v(f.x, 3.2, f.z + f.sz / 2 - 0.1)
		beam(bob, bob + v(0, 3, 0), 0.2, 0.1, C.gold)
		tube(bob - v(0, 0, 0.1), bob + v(0, 0, 0.15), 1.3, C.gold)
	end)
end
moving["gong-disc"] = function()
	local f = piece("gong")
	named("gong-disc", function()
		local middle = v(f.x, 5, f.z)
		tube(middle - v(0, 0, 0.2), middle + v(0, 0, 0.2), 5.6, C.gold, true)
		tube(middle - v(0, 0, 0.35), middle + v(0, 0, 0.35), 2, C.ochreDark)
		for side = -1, 1, 2 do
			beam(v(f.x + side * 1.5, 7.3, f.z), v(f.x + side * 1.5, f.y1 - 0.6, f.z), 0.2, 0.2, C.rope)
		end
	end)
end
moving["hold-bell"] = function()
	local h = Layout.hold
	local bell = v(h.origin.x + h.bell.x, h.origin.y, h.origin.z + h.bell.s)
	named("hold-bell", function()
		tube(bell + v(0, 7.6, 0), bell + v(0, 8.6, 0), 0.6, C.rope)
		tube(bell + v(0, 5.8, 0), bell + v(0, 7.7, 0), 1.9, C.gold, true)
		tube(bell + v(0, 5.2, 0), bell + v(0, 5.8, 0), 2.7, C.gold, true)
		ball(bell + v(0, 5.1, 0), 0.8, C.ochreDark)
	end)
end
moving["hold-chest-lid"] = function()
	local h = Layout.hold
	local chest = v(h.origin.x + h.chest.x, h.origin.y, h.origin.z + h.chest.s)
	named("hold-chest-lid", function()
		tube(chest + v(-2.45, 1.7, 0), chest + v(2.45, 1.7, 0), 2.6, C.leather, true)
		for i = -1, 1 do
			tube(chest + v(i * 1.8 - 0.25, 1.7, 0), chest + v(i * 1.8 + 0.25, 1.7, 0), 2.75, C.ochre)
		end
		crate(chest.X, chest.Y + 1.1, chest.Z - 1.4, 1, 1, 0.3, C.gold)
	end)
end

local draw: { [string]: (Furniture) -> () } = {}

draw["table"] = function(f: Furniture)
	for i = -1, 1 do
		crate(f.x, f.y0 + 0.1, f.z + i * f.sz / 3, f.sx, f.y1 - f.y0 - 0.1, f.sz / 3 - 0.1, if i == 0 then C.plank else C.ochre, true)
	end
	crate(f.x, f.y0, f.z, f.sx - 1.5, 0.4, f.sz - 1.5, C.leather)
end
-- нога стола — старый кабестан
draw["table-leg"] = function(f: Furniture)
	local a = v(f.x, 0, f.z)
	tube(a, a + v(0, 0.8, 0), 3, C.leather, true)
	tube(a, a + v(0, f.y1, 0), 1.8, C.ochreDark, true)
	tube(a + v(0, 2.2, 0), a + v(0, 4.4, 0), 2.3, C.rope, true)
	tube(a + v(0, f.y1 - 0.8, 0), a + v(0, f.y1, 0), 3, C.leather, true)
end
draw.stool = function(f: Furniture)
	top(f, 0.9, C.ochre)
	crate(f.x, f.y1 - 0.15, f.z, f.sx - 0.8, 0.16, f.sz - 0.8, C.teal)
	legs(f, 0, f.y1 - 0.8, 0.8, 0.7, C.leather)
	crate(f.x, 1.2, f.z, f.sx - 1.4, 0.4, 0.4, C.leather)
end
draw.chair = function(f: Furniture)
	crate(f.x, 0.8, f.z, f.sx, 1.9, f.sz, C.leather, true)
	crate(f.x - 0.2, 2.7, f.z, f.sx - 0.3, 1.3, f.sz - 0.8, C.teal, true)
	legs(f, 0, 1, 1.1, 0.8, C.ochreDark)
	for i = -2, 2 do
		ball(v(f.x - f.sx / 2, 1.8, f.z + i * 1.5), 0.4, C.gold)
	end
end
draw["chair-back"] = function(f: Furniture)
	crate(f.x, f.y0 - 0.2, f.z, f.sx, f.y1 - f.y0 - 1.4, f.sz, C.leather, true)
	tube(v(f.x, f.y1 - 1.8, f.z - f.sz / 2 + 1.5), v(f.x, f.y1 - 1.8, f.z + f.sz / 2 - 1.5), 3.4, C.leather, true)
	crate(f.x - 0.75, f.y0 + 0.6, f.z, 0.4, f.y1 - f.y0 - 3, f.sz - 1.8, C.teal)
	for sy = 0, 1 do
		for sz = -1, 1 do
			ball(v(f.x - 0.95, f.y0 + 2 + sy * 2.4, f.z + sz * 1.9), 0.45, C.gold)
		end
	end
end
-- печь: топка смотрит в зал, труба уходит в свод мимо галереи
draw.stove = function(f: Furniture)
	crate(f.x, 0.9, f.z, f.sx - 0.4, f.y1 - 1.7, f.sz - 0.4, C.slateDark, true)
	crate(f.x, f.y1 - 0.9, f.z, f.sx, 0.9, f.sz, C.slate, true)
	legs(f, 0, 1, 1.2, 0.9, C.ink)
	local front = f.x + f.sx / 2 - 0.2
	crate(front, 2.4, f.z, 0.5, 4.6, 4.6, C.slate)
	glowing(crate(front + 0.1, 3, f.z, 0.5, 3.4, 3.4, C.ember)).Name = "stove-fire"
	for i = -1, 1 do
		crate(front + 0.2, 2.8, f.z + i * 1.1, 0.5, 3.8, 0.3, C.ink)
	end
	crate(front, 8.2, f.z, 0.4, 0.8, 3.4, C.gold)
	local pipe = v(f.x + 2, f.y1, f.z + 1.2)
	tube(pipe, v(pipe.X, 29.5, pipe.Z), 2, C.slate, true)
	tube(pipe, pipe + v(0, 0.8, 0), 2.8, C.slateDark)
end
draw.clock = function(f: Furniture)
	crate(f.x, 0, f.z, f.sx, 1.6, f.sz, C.leather, true)
	crate(f.x, 1.6, f.z, f.sx - 1.4, 5, f.sz - 0.3, C.hullDark, true)
	crate(f.x, 6.4, f.z, f.sx, 3.9, f.sz, C.leather, true)
	crate(f.x, f.y1 - 0.8, f.z, f.sx - 1, 0.8, f.sz, C.ochreDark, true)
	local face = v(f.x, 8.3, f.z + f.sz / 2)
	tube(face - v(0, 0, 0.3), face + v(0, 0, 0.12), 3.6, C.gold)
	tube(face - v(0, 0, 0.3), face + v(0, 0, 0.2), 3, C.rope)
	beam(face + v(0, 0, 0.25), face + v(0, 1.2, 0.25), 0.2, 0.1, C.ink)
	beam(face + v(0, 0, 0.25), face + v(0.8, 0.3, 0.25), 0.2, 0.1, C.ink)
	moving["clock-bob"]()
end
draw.gong = function(f: Furniture)
	for side = -1, 1, 2 do
		local x = f.x + side * (f.sx / 2 - 0.4)
		tube(v(x, 0, f.z), v(x, f.y1, f.z), 0.8, C.leather, true)
		crate(x, 0, f.z, 0.8, 0.7, f.sz, C.leather, true)
	end
	crate(f.x, f.y1 - 0.8, f.z, f.sx, 0.8, 0.9, C.ochreDark, true)
	moving["gong-disc"]()
end
draw["galley-stove"] = function(f: Furniture)
	crate(f.x, 0, f.z, f.sx, f.y1 - 0.5, f.sz, C.slateDark, true)
	top(f, 0.5, C.slate)
	named("galley-stove-fire", function()
		for i = -1, 1 do
			glowing(crate(f.x + i * 3.4, 1.6, f.z + f.sz / 2, 1.8, 1.6, 0.2, C.ember))
		end
	end)
	for i = -1, 1 do
		crate(f.x + i * 3.4, 3.8, f.z + f.sz / 2, 2.4, 0.4, 0.3, C.gold)
	end
	local pot = v(f.x, f.y1, f.z)
	tube(pot, pot + v(0, 2, 0), 2.7, C.ochre, true)
	tube(pot + v(0, 1.9, 0), pot + v(0, 2.2, 0), 3, C.leather)
	crate(f.x, 13, f.z, f.sx - 2, 1.6, f.sz, C.slate)
	crate(f.x, 14.6, f.z, 4, 5.4, 2, C.slateDark)
end
draw["galley-dresser"] = function(f: Furniture)
	shelves(f, v(-1, 0, 0), 3)
end
draw["galley-barrels"] = function(f: Furniture)
	barrel(f.x - 1.5, 0, f.z, 2.9, 4)
	barrel(f.x + 1.5, 0, f.z + 0.6, 2.9, 4)
	barrel(f.x, 4, f.z + 0.2, 2.8, 3)
end
draw["study-case"] = function(f: Furniture)
	shelves(f, v(0, 0, 1), 3)
end
draw["study-desk"] = function(f: Furniture)
	top(f, f.y1 - f.y0, C.ochre)
	crate(f.x, f.y1, f.z, f.sx - 2, 0.05, f.sz - 1.6, C.teal)
	for side = -1, 1, 2 do
		for z = -1, 1, 2 do
			beam(v(f.x + side * 4, 0, f.z + z * 2), v(f.x + side * 4, f.y0, f.z - z * 1.6), 0.5, 0.5, C.leather, true)
		end
	end
end
draw.telescope = function(f: Furniture)
	local pin = v(f.x, 5, f.z)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		beam(v(f.x + math.cos(a) * 1.3, 0, f.z + math.sin(a) * 1.3), pin, 0.4, 0.4, C.leather, true)
	end
	tube(pin + v(1.6, -0.4, 0), pin + v(-0.6, 2.2, 0), 1.2, C.gold, true)
	tube(pin + v(-0.4, 2, 0), pin + v(-1.4, 3, 0), 1.7, C.ochre, true)
end
draw.bunk = function(f: Furniture)
	crate(f.x, 0, f.z, f.sx, 2.6, f.sz, C.hullDark, true)
	crate(f.x, 2.6, f.z, f.sx - 1, 1.6, f.sz - 0.6, C.rope, true)
	crate(f.x + 1.8, 3, f.z + 0.1, f.sx - 4.6, 2, f.sz, C.teal, true)
	crate(f.x - f.sx / 2 + 2.4, 4.1, f.z, 3, 0.9, f.sz - 1.8, C.rope, true)
	for side = -1, 1, 2 do
		crate(f.x + side * (f.sx / 2 - 0.4), 0, f.z, 0.8, f.y1, f.sz, C.leather, true)
	end
end
draw["bunk-canopy"] = function(f: Furniture)
	crate(f.x, f.y0, f.z, f.sx, f.y1 - f.y0, f.sz, C.ochreDark, true)
	for i = -3, 3 do
		crate(f.x + i * 2.2, f.y0 - 1.1, f.z + f.sz / 2 - 0.2, 1.9, 1.2, 0.2, if i % 2 == 0 then C.teal else C.rope)
	end
	for side = -1, 1, 2 do
		tube(v(f.x + side * (f.sx / 2 - 0.4), 5, f.z), v(f.x + side * (f.sx / 2 - 0.4), f.y0, f.z), 0.7, C.leather, true)
	end
end
draw["bedroom-chest"] = function(f: Furniture)
	crate(f.x, 0, f.z, f.sx - 0.3, f.y1 - 1.2, f.sz - 0.3, C.plankDark, true)
	crate(f.x, f.y1 - 1.2, f.z, f.sx, 1.2, f.sz, C.leather, true)
	for i = -1, 1 do
		crate(f.x + i * 2.6, 0, f.z, 0.6, f.y1 + 0.02, f.sz + 0.1, C.ochre)
	end
	crate(f.x, f.y1 - 1.9, f.z + f.sz / 2, 1.1, 1.2, 0.4, C.gold)
end
draw["bedroom-wardrobe"] = function(f: Furniture)
	crate(f.x, 0.6, f.z, f.sx - 0.4, f.y1 - 1.4, f.sz - 0.4, C.hullDark, true)
	top(f, 0.9, C.ochreDark)
	crate(f.x, 0, f.z, f.sx, 0.7, f.sz, C.ochreDark, true)
	for side = -1, 1, 2 do
		crate(f.x + side * 1.35, 1.2, f.z - f.sz / 2 + 0.1, 2.4, f.y1 - 2.8, 0.4, C.plank)
		ball(v(f.x + side * 0.35, 5.4, f.z - f.sz / 2 - 0.2), 0.5, C.gold)
	end
end

local function furniture()
	section("Furniture")
	for _, f in Layout.furniture do
		local fn = draw[f.id]
		if fn then
			fn(f)
		else
			crate(f.x, f.y0, f.z, f.sx, f.y1 - f.y0, f.sz, C.plank, true)
		end
	end
end

------------------------------------------------------------------ Берег и слип

local function shore()
	section("Shore")
	crate(0, -2.8, -33, 300, 2.2, 114, C.sand)
	local points = Build.slip()
	local a, b = points[1], points[#points]
	beam(v(0, -2.6, a.Z), v(0, b.Y - 2.6, b.Z), 300, 2, C.sand)
	-- на повороте доска заходит за угол ровно настолько, чтобы закрыть щель снаружи: дальше торчал бы её край
	local function over(i: number): number
		local a, b, c = points[i - 1], points[i], points[i + 1]
		if not a or not c then
			return 0.4
		end
		local turn = math.abs(math.atan2(b.X - a.X, b.Z - a.Z) - math.atan2(c.X - b.X, c.Z - b.Z))
		return math.tan(turn / 2) * Layout.slipWidth / 2 + 0.05
	end
	for i = 2, #points do
		local p, q = points[i - 1], points[i]
		local dir = (q - p).Unit
		local across = v(-dir.Z, 0, dir.X).Unit
		beam(p - dir * over(i - 1) - v(0, 0.6, 0), q + dir * over(i) - v(0, 0.6, 0), Layout.slipWidth, 1, C.plankDark)
		for side = -1, 1, 2 do
			beam(p + across * side * 3 + v(0, -0.02, 0), q + across * side * 3 + v(0, -0.02, 0), 0.9, 0.5, C.ochre)
			-- слева у ворот борта нет: там полка с трофеями
			if not (i == 2 and side == 1) then
				local edge = across * side * (Layout.slipWidth / 2 + 0.4)
				beam(p + edge + v(0, 0.6, 0), q + edge + v(0, 0.6, 0), 0.9, 2.6, C.hull, true)
				tube(p + edge - v(0, 1, 0), p + edge + v(0, 3.2, 0), 1.2, C.leather, true)
				tube(p + edge + v(0, 2.2, 0), p + edge + v(0, 2.8, 0), 1.5, C.rope)
			end
		end
		local n = math.round((q - p).Magnitude / 5)
		for k = 1, n do
			local c = p:Lerp(q, (k - 0.5) / n) - v(0, 0.1, 0)
			tube(c - across * 7.8, c + across * 7.8, 0.7, C.leather)
		end
	end
	local pier = Build.pier
	local n = 8
	local depth = (pier.z1 - pier.z0) / n
	for i = 1, n do
		crate(b.X, pier.top - 0.6, pier.z0 + (i - 0.5) * depth, pier.width, 0.6, depth - 0.15, if i % 2 == 0 then C.plank else C.plankDark, true)
	end
	crate(b.X, b.Y, (pier.z0 + pier.z1) / 2, pier.width - 1, pier.top - b.Y - 0.6, pier.z1 - pier.z0 - 1, C.hullDark)
	for side = -1, 1, 2 do
		for _, z in { pier.z0 + 1, (pier.z0 + pier.z1) / 2, pier.z1 - 1 } do
			local p = v(b.X + side * (pier.width / 2 - 0.6), pier.top - 4, z)
			tube(p, p + v(0, 7.2, 0), 1.2, C.leather, true)
			tube(p + v(0, 5.6, 0), p + v(0, 6.4, 0), 1.6, C.rope)
		end
	end
end

------------------------------------------------------------------------- Трюм

local function hold()
	section("Hold")
	local h = Layout.hold
	local o = h.origin
	local half = h.width / 2
	local function at(x: number, y: number, s: number): Vector3
		return v(o.x + x, o.y + y, o.z + s)
	end
	for _, p in h.platforms do
		planks(o.x - half, o.x + half, o.z + p[1], o.z + p[2], { C.plankDark, C.ochreDark })
		crate(o.x, o.y - Build.pitDepth, o.z + (p[1] + p[2]) / 2, h.width, Build.pitDepth - 1, p[2] - p[1], C.hullDark)
	end
	local middle, length = o.z + h.length / 2, h.length
	crate(o.x, o.y - Build.pitDepth - 1, middle, h.width, 1, length, C.tealDark)
	crate(o.x, o.y + h.height, middle, h.width + 2, 1, length + 2, C.tealDark)
	for side = -1, 1, 2 do
		local x = o.x + side * (half + 0.5)
		local board = (h.height + Build.pitDepth) / 9
		for i = 0, 8 do
			local y = o.y - Build.pitDepth + i * board
			crate(x, y, middle, if i % 2 == 0 then 1 else 1.16, board, length, if i % 2 == 0 then C.tealDark else C.slateDark)
		end
		for s = 7, h.length - 7, 14 do
			beam(at(side * (half - 0.3), -Build.pitDepth, s), at(side * (half - 0.3), h.height - 4, s), 1.2, 0.8, C.leather)
			beam(at(side * (half - 0.3), h.height - 4, s), at(side * (half - 4), h.height - 0.4, s), 1.2, 0.8, C.leather)
			porthole(o.x + side * (half + 0.3), o.y + 9, o.z + s + 7, "z", 1.8)
		end
	end
	for s = 7, h.length - 7, 14 do
		beam(at(-half + 4, h.height - 0.5, s), at(half - 4, h.height - 0.5, s), 1.2, 0.8, C.leather)
	end
	for _, s in { -0.5, h.length + 0.5 } do
		crate(o.x, o.y - Build.pitDepth, o.z + s, h.width, h.height + Build.pitDepth, 1, C.tealDark)
	end
	for _, p in h.pearls do
		local x = if p[1] > 0 then half - 1.5 else 1.5 - half
		local low = at(x, 0, p[2])
		crate(low.X, low.Y, low.Z, 2.8, Build.ledgeTop - 0.4, 4.6, C.hull, true)
		crate(low.X, low.Y + Build.ledgeTop - 0.4, low.Z, 3, 0.4, 5, C.ochre, true)
	end

	local bell = at(h.bell.x, 0, h.bell.s)
	for side = -1, 1, 2 do
		crate(bell.X + side * 2.2, bell.Y, bell.Z, 0.8, 9, 0.8, C.leather, true)
	end
	crate(bell.X, bell.Y + 8.6, bell.Z, 6, 0.8, 1, C.ochreDark, true)
	moving["hold-bell"]()

	local chest = at(h.chest.x, 0, h.chest.s)
	crate(chest.X, chest.Y, chest.Z, 4.8, 1.9, 2.8, C.plankDark, true)
	moving["hold-chest-lid"]()
end

function Placeholder.start(world: Folder, needs: Build.Needs)
	root = Instance.new("Folder")
	root.Name = "Placeholder"
	if needs.house then
		hull(Build.pieces())
		ribs()
		openings()
		gallery()
		furniture()
	end
	if needs.shore then
		shore()
	end
	if needs.hold then
		hold()
	end
	section("Loose")
	for name, fn in moving do
		local withHold = name:sub(1, 5) == "hold-"
		if needs.missing[name] and not (if withHold then needs.hold else needs.house) then
			fn()
		end
	end
	root.Parent = world
end

return Placeholder
