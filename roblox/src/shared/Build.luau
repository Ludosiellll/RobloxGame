--!strict
-- Тела столкновений дома, слипа и трюма по Layout. Всегда невидимые: картинку поверх них даёт
-- либо файл Workspace.WalrusHouse (docs/HOUSE_IMPORT.md), либо серый вариант (server/Placeholder).
-- Workspace.World.CamWall — то, за что не должна уходить камера; World.Solid — мебель, лестницы, перила.

local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")

local Import = require("./Import")
local Layout = require("./core/Layout")

export type Piece = { id: string, camera: boolean, cframe: CFrame, size: Vector3, wedge: boolean? }
-- Что рисовать самим: house и hold — целиком, shore — берег со слипом, missing — подвижные детали, которых в файле нет.
export type Needs = { house: boolean, shore: boolean, hold: boolean, missing: { [string]: boolean } }

local Build = {}

Build.group = { players = "Players", wall = "CamWall", tub = "Tub", nothing = "Nothing" } :: { [string]: string }
Build.ledgeTop = 2.5 -- высота боковых уступов с жемчужинами в трюме
Build.pitDepth = 8 -- глубина разрывов в трюме, как в core/Water
Build.pier = { z0 = 157, z1 = 173, width = 28, top = Layout.seaLevel + 1.2 }

local VAULT_PARTS = 8
local WALL_TOP = Layout.walls[1].y1
local HALL = Layout.rooms[1]
local OVERLAP = 1.8 -- соседние куски слипа заходят друг на друга, чтобы на повороте не было щели
local MISMATCH = 0.5

local function box(id: string, camera: boolean, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number): Piece
	return {
		id = id,
		camera = camera,
		cframe = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		size = Vector3.new(x1 - x0, y1 - y0, z1 - z0),
	}
end

-- Плита, верх которой проходит через a и b.
local function slab(id: string, camera: boolean, a: Vector3, b: Vector3, width: number, thick: number, before: number, after: number): Piece
	local dir = (b - a).Unit
	local from, to = a - dir * before, b + dir * after
	local cf = CFrame.lookAt((from + to) / 2, to)
	return { id = id, camera = camera, cframe = cf * CFrame.new(0, -thick / 2, 0), size = Vector3.new(width, thick, (to - from).Magnitude) }
end

-- Свод зала: ломаная поперёк дома, точки слева направо. Нижняя сторона свода.
function Build.vault(): { Vector3 }
	local out = {}
	local half = (HALL.x1 - HALL.x0) / 2
	for i = 0, VAULT_PARTS do
		local x = HALL.x0 + (HALL.x1 - HALL.x0) * i / VAULT_PARTS
		table.insert(out, Vector3.new(x, WALL_TOP + (HALL.ceiling - WALL_TOP) * math.cos(x / half * math.pi / 2), 0))
	end
	return out
end

-- Точки слипа от ворот до конца.
function Build.slip(): { Vector3 }
	local out = {}
	for _, p in Layout.rail do
		if p[2] >= Layout.door.z then
			table.insert(out, Vector3.new(p[1], p[3], p[2]))
		end
	end
	return out
end

local function house(add: (Piece) -> ())
	for i, r in Layout.rooms do
		add(box(`floor-{r.id}-{i}`, true, r.x0, r.x1, -2, 0, r.z0, r.z1))
		if r ~= HALL then
			add(box(`ceiling-{r.id}-{i}`, true, r.x0, r.x1, r.ceiling, r.ceiling + 1, r.z0, r.z1))
		end
	end
	local arc = Build.vault()
	for i = 2, #arc do
		local a, b = arc[i - 1], arc[i]
		local mid, length = (a + b) / 2, (b - a).Magnitude
		local tilt = math.atan2(b.Y - a.Y, b.X - a.X)
		local cf = CFrame.new(mid.X, mid.Y, (HALL.z0 + HALL.z1) / 2) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, 0.5, 0)
		add({ id = `vault-{i - 1}`, camera = true, cframe = cf, size = Vector3.new(length + 0.6, 1, HALL.z1 - HALL.z0 + 2) })
		local top = math.max(a.Y, b.Y) + 0.5
		add(box(`gable-back-{i - 1}`, true, a.X, b.X, WALL_TOP, top, HALL.z0 - 0.5, HALL.z0 + 0.5))
		add(box(`gable-front-{i - 1}`, true, a.X, b.X, WALL_TOP, top, HALL.z1 - 0.5, HALL.z1 + 0.5))
	end
	for _, w in Layout.walls do
		add(box(w.id, true, w.x - w.sx / 2, w.x + w.sx / 2, w.y0, w.y1, w.z - w.sz / 2, w.z + w.sz / 2))
	end
	for _, f in Layout.furniture do
		add(box(f.id, false, f.x - f.sx / 2, f.x + f.sx / 2, f.y0, f.y1, f.z - f.sz / 2, f.z + f.sz / 2))
	end
end

-- Перила стоят у края со стороны зала; на лестницу оставлен проход.
Build.rails = {
	{ id = "rail-north", x0 = -24, x1 = 24, z0 = -16.4, z1 = -16 },
	{ id = "rail-west", x0 = -24.4, x1 = -24, z0 = -16, z1 = 0 },
	{ id = "rail-east", x0 = 24, x1 = 24.4, z0 = -16, z1 = 0 },
	{ id = "rail-west-end", x0 = -26, x1 = -24, z0 = -0.4, z1 = 0 },
	{ id = "rail-east-end", x0 = 24, x1 = 26, z0 = -0.4, z1 = 0 },
}
Build.railHeight = 3.5

-- Низ лестницы сплошной, верх — плита: под ней проходит морж. Перед первой ступенью приступок, вход сбоку.
local STAIR_SOLID = 2 / 3

local function gallery(add: (Piece) -> ())
	local g = Layout.gallery
	for _, s in g.strips do
		add(box(s.id, true, s.x0, s.x1, g.bottom, g.top, s.z0, s.z1))
	end
	for _, r in Build.rails do
		add(box(r.id, false, r.x0, r.x1, g.top, g.top + Build.railHeight, r.z0, r.z1))
	end
	for _, s in g.stairs do
		local x, width = (s.x0 + s.x1) / 2, s.x1 - s.x0
		local run = (s.zBottom - s.zTop) * STAIR_SOLID
		local rise = g.top * STAIR_SOLID
		-- у WedgePart высокая сторона на +Z, а лестница поднимается к −Z
		add({
			id = s.id,
			camera = false,
			cframe = CFrame.new(x, rise / 2, s.zBottom - run / 2) * CFrame.Angles(0, math.pi, 0),
			size = Vector3.new(width, rise, run),
			wedge = true,
		})
		add(slab(`{s.id}-top`, false, Vector3.new(x, rise, s.zBottom - run), Vector3.new(x, g.top, s.zTop), width, 1.2, 0.5, 0))
		local inner = if x > 0 then s.x0 - 1.8 else s.x1
		add(box(`{s.id}-step`, false, inner, inner + 1.8, 0, 0.7, s.zBottom - 4, s.zBottom - 0.5))
	end
end

local function slip(add: (Piece) -> ())
	local points = Build.slip()
	local half = Layout.slipWidth / 2
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local before = if i == 2 then 0 else OVERLAP
		add(slab(`slip-{i - 1}`, true, a, b, Layout.slipWidth, 1, before, OVERLAP))
		-- борта высокие, чтобы через них не выпрыгнуть, но камеру они не держат
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local length = flat.Magnitude + before + OVERLAP
		local mid = Vector3.new((a.X + b.X) / 2, (a.Y + b.Y) / 2, (a.Z + b.Z) / 2) + flat.Unit * (OVERLAP - before) / 2
		local cf = CFrame.lookAt(mid, mid + flat)
		local height = 16 + math.abs(b.Y - a.Y)
		for side, name in { [-1] = "left", [1] = "right" } do
			-- взгляд вдоль +z, поэтому правая сторона плиты — это −x мира
			local wall = cf * CFrame.new(-side * (half + 0.5), height / 2 - 3, 0)
			add({ id = `slip-{name}-{i - 1}`, camera = false, cframe = wall, size = Vector3.new(1, height, length) })
		end
	end
	local last = points[#points]
	local pier = Build.pier
	local x0, x1 = last.X - pier.width / 2, last.X + pier.width / 2
	add(box("slip-end", true, last.X - half, last.X + half, last.Y - 1, last.Y, last.Z, pier.z0))
	add(box("slip-end-left", false, last.X - half - 1, last.X - half, last.Y, 2, last.Z, pier.z0))
	add(box("slip-end-right", false, last.X + half, last.X + half + 1, last.Y, 2, last.Z, pier.z0))
	add(box("pier", true, x0, x1, last.Y - 1, pier.top, pier.z0, pier.z1))
	add(box("pier-left", false, x0 - 1, x0, pier.top, pier.top + 14, pier.z0, pier.z1))
	add(box("pier-right", false, x1, x1 + 1, pier.top, pier.top + 14, pier.z0, pier.z1))
	add(box("pier-back", false, x0, x1, pier.top, pier.top + 14, pier.z1, pier.z1 + 1))
	add(box("pier-front-left", false, x0, last.X - half, pier.top, pier.top + 14, pier.z0 - 1, pier.z0))
	add(box("pier-front-right", false, last.X + half, x1, pier.top, pier.top + 14, pier.z0 - 1, pier.z0))
end

local function hold(add: (Piece) -> ())
	local h = Layout.hold
	local o = h.origin
	local half, bottom = h.width / 2, o.y - Build.pitDepth
	local z0, z1 = o.z, o.z + h.length
	add(box("hold-bottom", true, o.x - half, o.x + half, bottom - 1, bottom, z0, z1))
	add(box("hold-ceiling", true, o.x - half, o.x + half, o.y + h.height, o.y + h.height + 1, z0, z1))
	add(box("hold-west", true, o.x - half - 1, o.x - half, bottom, o.y + h.height, z0, z1))
	add(box("hold-east", true, o.x + half, o.x + half + 1, bottom, o.y + h.height, z0, z1))
	add(box("hold-start", true, o.x - half, o.x + half, bottom, o.y + h.height, z0 - 1, z0))
	add(box("hold-finish", true, o.x - half, o.x + half, bottom, o.y + h.height, z1, z1 + 1))
	for i, p in h.platforms do
		add(box(`hold-platform-{i}`, true, o.x - half, o.x + half, bottom, o.y, z0 + p[1], z0 + p[2]))
	end
	for i, p in h.pearls do
		local x0 = if p[1] > 0 then o.x + half - 3 else o.x - half
		add(box(`hold-ledge-{i}`, false, x0, x0 + 3, o.y, o.y + Build.ledgeTop, z0 + p[2] - 2.5, z0 + p[2] + 2.5))
	end
	local bell, chest = h.bell, h.chest
	for side = -1, 1, 2 do
		local x, z = o.x + bell.x + side * 2.2, z0 + bell.s
		add(box(`hold-bell-{if side < 0 then 1 else 2}`, false, x - 0.4, x + 0.4, o.y, o.y + 9, z - 0.4, z + 0.4))
	end
	add(box("hold-chest", false, o.x + chest.x - 2.5, o.x + chest.x + 2.5, o.y, o.y + 3, z0 + chest.s - 1.5, z0 + chest.s + 1.5))
end

function Build.pieces(): { Piece }
	local out: { Piece } = {}
	local function add(piece: Piece)
		table.insert(out, piece)
	end
	house(add)
	gallery(add)
	slip(add)
	hold(add)
	return out
end

local function registerGroups()
	for _, name in Build.group do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	local g = Build.group
	PhysicsService:CollisionGroupSetCollidable(g.players, g.players, false)
	for _, other in { "Default", g.players, g.wall, g.tub, g.nothing } do
		PhysicsService:CollisionGroupSetCollidable(g.tub, other, false)
		PhysicsService:CollisionGroupSetCollidable(g.nothing, other, false)
	end
end

local function solid(piece: Piece, parent: Instance): BasePart
	local part: BasePart = if piece.wedge then Instance.new("WedgePart") else Instance.new("Part")
	part.Name = piece.id
	part.Anchored = true
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Material = Enum.Material.SmoothPlastic
	part.CollisionGroup = if piece.camera then Build.group.wall else "Default"
	part.Size = piece.size
	part.CFrame = piece.cframe
	part.Parent = parent
	return part
end

local gate: BasePart? = nil

-- Заслонка ворот: рисует её клиент, здесь только столкновение.
function Build.setGate(open: boolean)
	local part = gate
	if part and part.CanCollide == open then
		part.CanCollide = not open
		part.CanQuery = not open
	end
end

-- Высота слипа под точкой у ворот, где появляются игроки.
function Build.slipHeight(z: number): number
	local points = Build.slip()
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if z <= b.Z then
			return a.Y + (b.Y - a.Y) * math.clamp((z - a.Z) / (b.Z - a.Z), 0, 1)
		end
	end
	return points[#points].Y
end

-- Габариты повёрнутого ящика по осям мира.
local function bounds(cf: CFrame, size: Vector3): (Vector3, Vector3)
	local x, y, z = cf.RightVector * size.X, cf.UpVector * size.Y, cf.LookVector * size.Z
	local half = Vector3.new(
		math.abs(x.X) + math.abs(y.X) + math.abs(z.X),
		math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y),
		math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)
	) / 2
	return cf.Position - half, cf.Position + half
end

-- Насколько края предмета из файла разошлись с Layout. Пусто — сошлось.
function Build.mismatch(piece: Piece, cf: CFrame, size: Vector3): { string }
	local wantLow, wantHigh = bounds(piece.cframe, piece.size)
	local low, high = bounds(cf, size)
	local out = {}
	for _, axis in { "X", "Y", "Z" } do
		local a = (low :: any)[axis] - (wantLow :: any)[axis]
		local b = (high :: any)[axis] - (wantHigh :: any)[axis]
		if math.abs(a) > MISMATCH or math.abs(b) > MISMATCH then
			table.insert(out, string.format("%s: %+.1f…%+.1f", axis:lower(), a, b))
		end
	end
	return out
end

-- Подвижное и светящееся: без этого игра рисует своё.
local MOVING = { "gong-disc", "clock-bob", "hold-bell", "hold-chest-lid", "stove-fire", "galley-stove-fire" }
local OWN = { "gate-1", "gate-2", "gate-3", "gate-4", "gate-5", "wheel", "wheel-stand", "wheel-lock", "chain", "lamp-1" }

-- Ставит файл на план и сверяет с ним. Сам файл — только картинка.
local function adopt(root: Instance, pieces: { Piece })
	Import.still(root)
	local goals: { [string]: Import.Goal } = {}
	for _, p in pieces do
		local low, high = bounds(p.cframe, p.size)
		goals[p.id] = { at = (low + high) / 2, size = high - low }
	end
	local quarter, scale, shift = Import.fit(root, goals)
	if not quarter then
		print(`[Дом] {root.Name}: опорных деталей мало или они не по плану, стоит как есть`)
	elseif quarter ~= 0 or scale ~= 1 or shift.Magnitude > 0.3 then
		Import.move(root, quarter, scale, shift)
		print(string.format("[Дом] %s: повёрнут на %d°, масштаб %.3f, сдвиг %.1f; %.1f; %.1f", root.Name, quarter * 90, scale, shift.X, shift.Y, shift.Z))
	end
	local compared, wrong = 0, 0
	for _, p in pieces do
		local found = Import.within(root, p.id)
		if found then
			compared += 1
			local low, high = Import.bounds(found)
			local diff = Build.mismatch(p, CFrame.new((low + high) / 2), high - low)
			if #diff > 0 then
				wrong += 1
				print(`[Дом] {p.id} не совпадает с планом: {table.concat(diff, ", ")}`)
			end
		end
	end
	print(`[Дом] {root.Name}: сверено с планом {compared}, расходятся {wrong}`)
end

local function needs(): Needs
	local bare = Workspace:FindFirstChild("WalrusHouse") == nil
	local missing: { [string]: boolean }, given: { string }, drawn: { string } = {}, {}, {}
	for _, list in { MOVING, OWN } do
		for _, name in list do
			local there = Import.given(name) ~= nil
			missing[name] = not there
			table.insert(if there then given else drawn, name)
		end
	end
	for _, item in Layout.loot do
		if Import.given(`locker-{item.id}-left`) and Import.given(`locker-{item.id}-right`) then
			table.insert(given, `locker-{item.id}`)
		end
	end
	if #Import.files() > 0 then
		print(`[Дом] взято из файла: {table.concat(given, ", ")}`)
		print(`[Дом] нарисовано игрой: {table.concat(drawn, ", ")}`)
	end
	return { house = bare, shore = not Import.any("slip-"), hold = not Import.any("hold-"), missing = missing }
end

-- Строит мир. Второй ответ — чего нет в файлах и что рисовать серым.
function Build.start(): (Folder, Needs)
	registerGroups()
	local pieces = Build.pieces()
	local world = Instance.new("Folder")
	world.Name = "World"
	local walls, solids = Instance.new("Folder"), Instance.new("Folder")
	walls.Name, solids.Name = "CamWall", "Solid"
	walls.Parent, solids.Parent = world, world
	for _, p in pieces do
		solid(p, if p.camera then walls else solids)
	end
	local d = Layout.door
	gate = solid(box("gate", true, d.x - d.width / 2, d.x + d.width / 2, 0, d.height, d.z - 0.5, d.z + 0.5), walls)

	local spawnAt = Instance.new("SpawnLocation")
	spawnAt.Name = "spawn"
	spawnAt.Anchored = true
	spawnAt.CanCollide = false
	spawnAt.CanQuery = false
	spawnAt.CanTouch = false
	spawnAt.Transparency = 1
	spawnAt.Duration = 0
	spawnAt.Size = Vector3.new(10, 1, 6)
	local z = (Layout.spawn[1][2] + Layout.spawn[#Layout.spawn][2]) / 2
	spawnAt.CFrame = CFrame.new(0, Build.slipHeight(z), z)
	spawnAt.Parent = world

	world.Parent = Workspace
	for _, root in Import.files() do
		adopt(root, pieces)
	end
	return world, needs()
end

return Build
