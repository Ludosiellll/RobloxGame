--!strict
-- План дома моржа. По нему строятся стены, столкновения, взгляд, пути и места вещей.
-- x — вправо, z — к входной двери, y — вверх. Пол дома y = 0. Единица — стад.
-- Поворот yaw: 0 смотрит на −z, π/2 — на −x (как CFrame.Angles(0, yaw, 0)).

export type Box = { id: string, x: number, z: number, sx: number, sz: number, y0: number, y1: number }
export type Item = { id: string, size: "small" | "medium" | "large", room: string, x: number, z: number, y: number, open: number }
-- from — с какого числа игроков вещь лежит в доме
export type Extra = { id: string, size: "small" | "medium" | "large", room: string, x: number, z: number, y: number, open: number, from: number }
export type Favour = { id: string, chore: string, room: string, x: number, y: number, z: number }
export type Chore = { id: string, room: string, x: number, z: number, yaw: number, time: number, gaze: boolean }
export type Node = { id: string, x: number, z: number, to: { string } }

local Layout = {}

local T = 1 -- толщина стен
local WALL = 26 -- высота стен зала
local SIDE = 20 -- высота стен боковых комнат
local DOOR_H = 14.5
local PI = math.pi

Layout.door = { x = 0, z = 24, width = 16, height = 20 }
Layout.doorHeight = DOOR_H
Layout.doorWidth = 12

Layout.rooms = {
	{ id = "hall", x0 = -32, x1 = 32, z0 = -24, z1 = 24, ceiling = 36 },
	{ id = "galley", x0 = 32, x1 = 56, z0 = -24, z1 = 8, ceiling = SIDE },
	{ id = "study", x0 = -56, x1 = -32, z0 = -24, z1 = 8, ceiling = SIDE },
	{ id = "bedroom", x0 = -20, x1 = 20, z0 = -48, z1 = -24, ceiling = SIDE },
	{ id = "corridorEast", x0 = 33, x1 = 45, z0 = -42, z1 = -24, ceiling = 15 },
	{ id = "corridorEast", x0 = 20, x1 = 33, z0 = -42, z1 = -30, ceiling = 15 },
	{ id = "corridorWest", x0 = -45, x1 = -33, z0 = -42, z1 = -24, ceiling = 15 },
	{ id = "corridorWest", x0 = -33, x1 = -20, z0 = -42, z1 = -30, ceiling = 15 },
}

-- Проёмы. axis — вдоль какой оси тянется стена.
Layout.doors = {
	{ id = "hall-galley", x = 32, z = -8, axis = "z" },
	{ id = "hall-study", x = -32, z = -8, axis = "z" },
	{ id = "hall-bedroom", x = 0, z = -24, axis = "x" },
	{ id = "galley-corridor", x = 39, z = -24, axis = "x" },
	{ id = "study-corridor", x = -39, z = -24, axis = "x" },
	{ id = "bedroom-corridorEast", x = 20, z = -36, axis = "z" },
	{ id = "bedroom-corridorWest", x = -20, z = -36, axis = "z" },
}

local walls: { Box } = {}
Layout.walls = walls

-- Стена вдоль x на z = z0 от xa до xb с проёмами {центр, ширина, высота}.
local function wallX(id: string, z: number, xa: number, xb: number, top: number, gaps: { { number } })
	local at = xa
	for i, g in gaps do
		local a, b = g[1] - g[2] / 2, g[1] + g[2] / 2
		if a > at then
			table.insert(walls, { id = `{id}-{i}`, x = (at + a) / 2, z = z, sx = a - at, sz = T, y0 = 0, y1 = top })
		end
		if g[3] < top then
			table.insert(walls, { id = `{id}-over{i}`, x = g[1], z = z, sx = g[2], sz = T, y0 = g[3], y1 = top })
		end
		at = b
	end
	if xb > at then
		table.insert(walls, { id = `{id}-end`, x = (at + xb) / 2, z = z, sx = xb - at, sz = T, y0 = 0, y1 = top })
	end
end

local function wallZ(id: string, x: number, za: number, zb: number, top: number, gaps: { { number } })
	local at = za
	for i, g in gaps do
		local a, b = g[1] - g[2] / 2, g[1] + g[2] / 2
		if a > at then
			table.insert(walls, { id = `{id}-{i}`, x = x, z = (at + a) / 2, sx = T, sz = a - at, y0 = 0, y1 = top })
		end
		if g[3] < top then
			table.insert(walls, { id = `{id}-over{i}`, x = x, z = g[1], sx = T, sz = g[2], y0 = g[3], y1 = top })
		end
		at = b
	end
	if zb > at then
		table.insert(walls, { id = `{id}-end`, x = x, z = (at + zb) / 2, sx = T, sz = zb - at, y0 = 0, y1 = top })
	end
end

wallX("front", 24, -32, 32, WALL, { { 0, 16, 20 } })
wallX("back", -24, -32, 32, WALL, { { 0, 12, DOOR_H } })
wallZ("east", 32, -24, 24, WALL, { { -8, 12, DOOR_H } })
wallZ("west", -32, -24, 24, WALL, { { -8, 12, DOOR_H } })
wallX("galley-south", 8, 32, 56, SIDE, {})
wallZ("galley-east", 56, -24, 8, SIDE, {})
wallX("galley-north", -24, 32, 56, SIDE, { { 39, 12, DOOR_H } })
wallX("study-south", 8, -56, -32, SIDE, {})
wallZ("study-west", -56, -24, 8, SIDE, {})
wallX("study-north", -24, -56, -32, SIDE, { { -39, 12, DOOR_H } })
wallX("bedroom-north", -48, -20, 20, SIDE, {})
wallZ("bedroom-east", 20, -48, -24, SIDE, { { -36, 12, DOOR_H } })
wallZ("bedroom-west", -20, -48, -24, SIDE, { { -36, 12, DOOR_H } })
wallX("corridorEast-north", -42, 20, 45, 15, {})
wallZ("corridorEast-east", 45, -42, -24, 15, {})
wallX("corridorEast-inner", -30, 20, 33, 15, {})
wallZ("corridorEast-inner2", 33, -30, -24, 15, {})
wallX("corridorWest-north", -42, -45, -20, 15, {})
wallZ("corridorWest-west", -45, -42, -24, 15, {})
wallX("corridorWest-inner", -30, -33, -20, 15, {})
wallZ("corridorWest-inner2", -33, -30, -24, 15, {})

-- Галерея: верх 17, низ 15,5. Перила 3,5 со стороны зала.
Layout.gallery = {
	top = 17,
	bottom = 15.5,
	strips = {
		{ id = "gallery-north", x0 = -32, x1 = 32, z0 = -24, z1 = -16 },
		{ id = "gallery-west", x0 = -32, x1 = -24, z0 = -16, z1 = 0 },
		{ id = "gallery-east", x0 = 24, x1 = 32, z0 = -16, z1 = 0 },
	},
	stairs = {
		{ id = "stairs-west", x0 = -32, x1 = -26, zBottom = 24, zTop = 0 },
		{ id = "stairs-east", x0 = 26, x1 = 32, zBottom = 24, zTop = 0 },
	},
}

-- Мебель. y1 — верх, на котором можно стоять. Предметы с y0 > 0 проходимы снизу.
local furniture: { Box } = {
	{ id = "table", x = 0, z = -4, sx = 18, sz = 9, y0 = 7.2, y1 = 8 },
	{ id = "table-leg", x = 0, z = -4, sx = 3, sz = 3, y0 = 0, y1 = 7.2 },
	{ id = "stool", x = -5, z = -11.5, sx = 5, sz = 4, y0 = 0, y1 = 4 },
	{ id = "chair", x = 21, z = -10.5, sx = 7, sz = 8, y0 = 0, y1 = 4 },
	{ id = "chair-back", x = 23.8, z = -10.5, sx = 1.6, sz = 8, y0 = 4, y1 = 12 },
	{ id = "stove", x = -22.5, z = -13, sx = 8, sz = 7, y0 = 0, y1 = 12 },
	{ id = "clock", x = 12, z = -23, sx = 6, sz = 2, y0 = 0, y1 = 11 },
	{ id = "gong", x = -22, z = 3, sx = 7, sz = 2, y0 = 0, y1 = 10 },
	{ id = "galley-stove", x = 50, z = -22.5, sx = 11, sz = 3, y0 = 0, y1 = 6 },
	{ id = "galley-dresser", x = 54, z = -4, sx = 3, sz = 12, y0 = 0, y1 = 11 },
	{ id = "galley-barrels", x = 36, z = 5, sx = 6, sz = 5, y0 = 0, y1 = 7 },
	{ id = "study-case", x = -48.5, z = -22.5, sx = 11, sz = 3, y0 = 0, y1 = 11 },
	{ id = "study-desk", x = -50, z = 3.5, sx = 9, sz = 5, y0 = 5.6, y1 = 6.4 },
	{ id = "telescope", x = -54, z = -8, sx = 3, sz = 3, y0 = 0, y1 = 8 },
	{ id = "bunk", x = 0, z = -45, sx = 16, sz = 6, y0 = 0, y1 = 5 },
	{ id = "bunk-canopy", x = 0, z = -46.5, sx = 16, sz = 3, y0 = 10.3, y1 = 11 },
	{ id = "bedroom-chest", x = 15, z = -45, sx = 7, sz = 5, y0 = 0, y1 = 4 },
	{ id = "bedroom-wardrobe", x = -16.5, z = -28, sx = 6, sz = 5, y0 = 0, y1 = 11 },
}
Layout.furniture = furniture

-- Всё, что держит взгляд. Одинаково для проверки на сервере и для рисунка клина.
local occluders: { Box } = {}
for _, list in { walls, furniture } do
	for _, b in list do
		table.insert(occluders, b)
	end
end
Layout.occluders = occluders

-- Вещи. y — высота дна вещи на её месте. open — в какой очереди открывается (0 — сразу).
local items: { Item } = {
	{ id = "spoon", size = "small", room = "hall", x = -28, z = -20, y = 0, open = 0 },
	{ id = "watch", size = "small", room = "hall", x = 7, z = -22, y = 0, open = 0 },
	{ id = "sextant", size = "small", room = "study", x = -53, z = -3, y = 0, open = 0 },
	{ id = "whistle", size = "small", room = "bedroom", x = 15, z = -45, y = 4, open = 0 },
	{ id = "teatin", size = "small", room = "galley", x = 50, z = 4, y = 0, open = 1 },
	{ id = "bottleship", size = "medium", room = "study", x = -50, z = -18.5, y = 0, open = 1 },
	{ id = "accordion", size = "medium", room = "hall", x = 16.5, z = -16.5, y = 0, open = 2 },
	{ id = "helmet", size = "medium", room = "bedroom", x = -14, z = -34, y = 0, open = 2 },
	{ id = "harpoon", size = "medium", room = "galley", x = 42, z = -19, y = 0, open = 3 },
	{ id = "bell", size = "large", room = "study", x = -41, z = 3, y = 0, open = 3 },
	{ id = "figurehead", size = "large", room = "bedroom", x = -14, z = -44, y = 0, open = 4 },
	{ id = "safe", size = "large", room = "galley", x = 48, z = -8, y = 0, open = 4 },
}
Layout.items = items

-- Мелочь для компании: на полку трофеев не идёт. Компас и портрет — на галерее, дорогу к колесу узнают до воды.
local extras: { Extra } = {
	{ id = "compass", size = "small", room = "hall", x = -6.5, z = -21, y = 17, open = 0, from = 1 },
	{ id = "candle", size = "small", room = "corridorWest", x = -43, z = -39.5, y = 0, open = 1, from = 2 },
	{ id = "mug", size = "small", room = "study", x = -53, z = 4.5, y = 0, open = 2, from = 2 },
	{ id = "globe", size = "medium", room = "study", x = -35.5, z = 5, y = 0, open = 4, from = 2 },
	{ id = "duck", size = "small", room = "hall", x = -20, z = 21, y = 0, open = 0, from = 3 },
	{ id = "herring", size = "small", room = "hall", x = -16, z = -12.5, y = 0, open = 3, from = 3 },
	{ id = "portrait", size = "medium", room = "hall", x = -29.5, z = -9, y = 17, open = 2, from = 3 },
	{ id = "jam", size = "small", room = "galley", x = 43.5, z = 5.5, y = 0, open = 1, from = 4 },
	{ id = "boot", size = "small", room = "bedroom", x = 16.5, z = -28, y = 0, open = 3, from = 4 },
	{ id = "lantern", size = "medium", room = "corridorEast", x = 30, z = -39.5, y = 0, open = 1, from = 4 },
}
Layout.extras = extras

-- Всё, что можно унести, кроме Сердца: и трофеи, и мелочь.
local loot: { Item | Extra } = {}
for _, it in items do
	table.insert(loot, it)
end
for _, it in extras do
	table.insert(loot, it)
end
Layout.loot = loot

-- Что хозяин просит подать за делом. Лежит в другой комнате: за этим надо сходить.
local favours: { Favour } = {
	{ id = "salt", chore = "soup", room = "hall", x = -5, y = 4, z = -11.5 },
	{ id = "key", chore = "clock", room = "study", x = -47.5, y = 6.4, z = 2.5 },
	{ id = "cloth", chore = "telescope", room = "galley", x = 36, y = 7, z = 4.5 },
	{ id = "pillow", chore = "bed", room = "hall", x = 20.5, y = 4, z = -10.5 },
}
Layout.favours = favours

local chores: { Chore } = {
	{ id = "tea", room = "hall", x = 0, z = 5, yaw = 0, time = 7, gaze = true },
	{ id = "soup", room = "galley", x = 50, z = -16, yaw = 0, time = 10, gaze = true },
	{ id = "telescope", room = "study", x = -48, z = -8, yaw = PI / 2, time = 10, gaze = true },
	{ id = "clock", room = "hall", x = 12, z = -17, yaw = 0, time = 6, gaze = true },
	{ id = "accordion", room = "hall", x = 13.3, z = -8, yaw = PI / 2, time = 9, gaze = false },
	{ id = "bed", room = "bedroom", x = 0, z = -38, yaw = 0, time = 7, gaze = true },
}
Layout.chores = chores

-- Если украли эту вещь, дело пропускается, и морж её ищет.
Layout.choreNeeds = { tea = "teatin", accordion = "accordion" }

-- Точки пути моржа, радиус 4. Ребро должно быть свободно от стен и мебели.
local nav: { Node } = {
	{ id = "tea", x = 0, z = 5, to = { "frontEast", "frontWest" } },
	{ id = "frontEast", x = 15, z = 6, to = { "tea", "chair", "galleyDoorHall" } },
	{ id = "frontWest", x = -13.5, z = 8, to = { "tea", "west" } },
	{ id = "chair", x = 13.3, z = -8, to = { "frontEast", "clock" } },
	{ id = "clock", x = 12, z = -17, to = { "chair", "backDoorHall" } },
	{ id = "backDoorHall", x = 0, z = -19.5, to = { "clock", "backWest", "bedroomSouth" } },
	{ id = "backWest", x = -11.8, z = -18, to = { "backDoorHall", "west" } },
	{ id = "west", x = -14, z = -4, to = { "backWest", "frontWest", "studyDoorHall" } },
	{ id = "studyDoorHall", x = -27.5, z = -4.4, to = { "west", "studyDoor" } },
	{ id = "studyDoor", x = -32, z = -7, to = { "studyDoorHall", "studyMid" } },
	{ id = "studyMid", x = -41, z = -10, to = { "studyDoor", "telescope", "studyNorth" } },
	{ id = "telescope", x = -48, z = -8, to = { "studyMid" } },
	{ id = "studyNorth", x = -39, z = -19, to = { "studyMid", "corridorWestTop" } },
	{ id = "corridorWestTop", x = -39, z = -28, to = { "studyNorth", "corridorWestTurn" } },
	{ id = "corridorWestTurn", x = -39, z = -36, to = { "corridorWestTop", "bedroomWestDoor" } },
	{ id = "bedroomWestDoor", x = -20, z = -36, to = { "corridorWestTurn", "bed" } },
	{ id = "galleyDoorHall", x = 28, z = -4.25, to = { "frontEast", "galleyDoor" } },
	{ id = "galleyDoor", x = 32, z = -8, to = { "galleyDoorHall", "galleyMid" } },
	{ id = "galleyMid", x = 41, z = -10, to = { "galleyDoor", "soup", "galleyNorth" } },
	{ id = "soup", x = 50, z = -16, to = { "galleyMid" } },
	{ id = "galleyNorth", x = 39, z = -19, to = { "galleyMid", "corridorEastTop" } },
	{ id = "corridorEastTop", x = 39, z = -28, to = { "galleyNorth", "corridorEastTurn" } },
	{ id = "corridorEastTurn", x = 39, z = -36, to = { "corridorEastTop", "bedroomEastDoor" } },
	{ id = "bedroomEastDoor", x = 20, z = -36, to = { "corridorEastTurn", "bed" } },
	{ id = "bedroomSouth", x = 0, z = -29, to = { "backDoorHall", "bed" } },
	{ id = "bed", x = 0, z = -37, to = { "bedroomSouth", "bedroomEastDoor", "bedroomWestDoor" } },
}
Layout.nav = nav

Layout.spots = {
	chairMouth = { x = 13, z = -10.5 }, -- отсюда считается дальность «Нырнуть»
	hostChair = { x = 19, z = -10.5, yaw = PI / 2 }, -- морж сидит, лицом в зал
	kettle = { x = 5, z = -4, y = 8 },
	pepper = { x = -5, z = -4, y = 8 },
	gong = { x = -22, z = 6 },
	wheel = { x = 0, z = -20, y = 17 },
	lateJoin = { x = 6, z = -20, y = 17 },
	shelf = { x = -8.5, z = 34 },
	greet = { x = 0, z = 5, yaw = PI } -- встречает лицом к двери,
}

-- Куда вылетают после чиха: четыре свободные точки в каждой комнате.
Layout.landing = {
	hall = { { -8, 14 }, { 9, 13 }, { -12, 4 }, { 14, 3 } },
	galley = { { 40, -2 }, { 46, 2 }, { 38, -14 }, { 46, -14 } },
	study = { { -38, -14 }, { -50, -14 }, { -38, 0 }, { -50, -2 } },
	bedroom = { { -8, -30 }, { 8, -30 }, { -10, -38 }, { 10, -38 } },
	corridorEast = { { 39, -28 }, { 39, -36 }, { 30, -36 }, { 24, -36 } },
	corridorWest = { { -39, -28 }, { -39, -36 }, { -30, -36 }, { -24, -36 } },
}

-- Появление у двери: по местам команды.
Layout.spawn = { { -5, 38 }, { 5, 38 }, { -5, 44 }, { 5, 44 } }

-- Ванна едет по этим точкам: {x, z, высота дна слипа}. В доме высота — уровень воды.
Layout.rail = {
	{ 0, 17, 0 },
	{ 0, 24, 0 },
	{ 0, 40, -1.2 },
	{ 6, 62, -4 },
	{ 9, 84, -7 },
	{ 3, 106, -10 },
	{ -5, 128, -12.5 },
	{ -5, 150, -14 },
}
Layout.slipWidth = 16
Layout.seaLevel = -9

-- Трюм внутри моржа. Дорога идёт вдоль +z от origin. s — пройденный путь.
Layout.hold = {
	origin = { x = 400, y = 0, z = 0 },
	length = 98,
	width = 16,
	height = 20,
	start = { { -3, 3 }, { 3, 3 }, { -3, 6 }, { 3, 6 } },
	swallowed = { { 0, 57 }, { 3, 57 }, { 0, 60 }, { 3, 60 } }, -- сюда попадает проглоченный, рядом с колоколом
	bell = { x = -5, s = 60 },
	chest = { x = 0, s = 92 },
	-- площадки {от, до}; между ними вода, упал — вернулся на прошлую
	platforms = { { 0, 18 }, { 27, 42 }, { 54, 72 }, { 82, 98 } },
	-- плавающие бочки в разрывах: {x, s, период качания, размах по x}
	barrels = { { -3, 20.5, 4, 2 }, { 2, 24, 5, 2 }, { 0, 45, 4.5, 3 }, { -1, 48.2, 5.5, 3 }, { 2, 51.4, 4, 2 } },
	-- последний разрыв не перепрыгнуть: у края жмёшь «Раскачаться» и перелетаешь на канате (в обе стороны)
	gapRope = { x = 0, from = 72, to = 82, range = 5, time = 0.9 },
	-- якорь качается поперёк дороги: {s, период, размах, радиус}
	anchors = { { 34, 3.2, 7, 2 }, { 64, 2.8, 7, 2 } },
	pearls = { { 7, 14 }, { -7, 38 }, { 7, 68 } },
}

-- В какой комнате точка. Коридоры — тоже комнаты. Вне дома nil.
function Layout.roomAt(x: number, z: number): string?
	for _, r in Layout.rooms do
		if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then
			return r.id
		end
	end
	return nil
end

return Layout
