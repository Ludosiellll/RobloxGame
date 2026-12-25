--!strict
-- Декорации условий арены: свет, пол, задник, вещи вокруг ринга, что летает в воздухе и как условие действует на бойцов. Ставит их Scene.
-- Места в стадах от середины ринга: +Z к камере. Ряд за канатами z = −9 (низкое: дальше сидят зрители), углы x = ±13,3, у задника z = −12,3 (высокое).
export type Item = { n: string, x: number, z: number, k: number, size: Vector3?, y: number?, yaw: number?, pitch: number?, roll: number?, color: string?, mat: Enum.Material?, trans: number?, act: string?, a: number?, pc: boolean? }
export type Air = { shape: string, size: Vector3, colors: { string }, mat: Enum.Material?, trans: number?, how: string, n: number }
export type Set = {
	floor: { any }, line: string, ground: { any }?, wall: { any }?, -- цвет, материал (у задника ещё высота)
	key: string, rim: string, tint: string, sat: number?, dark: number?, -- свет на бойцов, свет сзади, оттенок кадра
	items: { Item }, air: Air,
	rise: number?, drag: number?, -- на сколько бойцы проваливаются или всплывают; во сколько раз медленнее ходят
	step: string?, hit: string?, -- чем пылит шаг и чем брызжет сильный удар: ключи Scene.CHIP
	jet: { { number } }?, board: boolean?, -- откуда бьёт пар; пишет ли доска счёт урона
}
local M, v = Enum.Material, Vector3.new

local function item(n: string, x: number, z: number, k: number, more: any?): Item
	local t: any = { n = n, x = x, z = z, k = k }
	for key, value in more or {} do
		t[key] = value
	end
	return t
end
-- простая деталь: форма, размер, цвет
local function own(shape: string, x: number, y: number, z: number, size: Vector3, color: string, more: any?): Item
	local t = item(shape, x, z, 1, more)
	t.size, t.y, t.color = size, y, color
	return t
end

local swamp: Set = {
	floor = { "#8a8a45", M.Mud }, line = "#b9bd63", ground = { "#4a5a34", M.Mud }, wall = { "#3f6350", M.LeafyGrass, 10 },
	key = "#f1ffd0", rim = "#7dff9a", tint = "#f2ffe6",
	items = {
		item("=гриб", -13.4, -10.6, 6, { color = "#9a5bd0" }), item("=гриб", 13.2, -10.4, 4.6, { yaw = 40 }), item("kit:set_reed", 9, -9.4, 3.9, { yaw = 160 }),
		item("=дерев", -7.4, -12.4, 10, { color = "#4d6b3a" }), item("=дерев", 7.8, -12.4, 11.5, { yaw = 90, color = "#3f5c40" }),
		item("kit:hd_frog", -4, -9, 2.6, { color = "#7fd04a", act = "peek", yaw = 12 }), item("kit:hd_croc", 1.6, -9, 3, { color = "#4f8f4a", act = "peek", yaw = -10, a = 2 }), item("kit:set_reed", -9.4, -9.4, 4.9),
	},
	air = { shape = "ball", size = v(0.24, 0.24, 0.24), colors = { "#d8ff6a", "#fff3a0" }, mat = M.Neon, how = "fly", n = 12 },
	rise = -0.3, drag = 0.55, step = "mud", hit = "mud",
}
local jungle: Set = {
	floor = { "#8dbb5c", M.Grass }, line = "#e8f7b0", ground = { "#4a7436", M.Grass }, wall = { "#23594a", M.LeafyGrass, 10 },
	key = "#fff4c9", rim = "#a8ff9a", tint = "#fbffe9", sat = 0.06,
	items = {
		item("=дерев", -13, -11, 9), item("=дерев", 13, -11, 10, { yaw = 60 }), item("=дерев", -4.4, -12.4, 11, { yaw = 120, color = "#3c9a3f" }), item("=дерев", 5.4, -12.4, 9.4, { yaw = 200, color = "#58b53e" }),
		item("=ананас", -8.6, -8.9, 2.4), item("=цвет", 8.6, -8.9, 2.6), item("=банан", 3.6, -8.9, 2, { roll = 20 }),
		item("kit:set_vine", -9.6, -9.6, 5.6, { y = 8.8, roll = 180, act = "hang" }), item("kit:set_vine", -0.6, -10.4, 4.6, { y = 9.2, roll = 180, yaw = 30, act = "hang", a = 1 }), item("kit:set_vine", 9.8, -9.6, 6, { y = 9, roll = 180, yaw = 200, act = "hang", a = 2 }),
	},
	air = { shape = "box", size = v(0.34, 0.05, 0.52), colors = { "#9be04a", "#5fbf3f", "#ffd23c" }, how = "fall", n = 12 },
	step = "leaf", hit = "leaf",
}
local kitchen: Set = {
	floor = { "#f0e6d4", M.SmoothPlastic }, line = "#e4492b", ground = { "#b98a5e", M.WoodPlanks }, wall = { "#8fc6c4", M.CeramicTiles, 10 },
	key = "#fff2dc", rim = "#ffc48a", tint = "#fffaf2",
	items = {
		item("=холодильник", -13.3, -10.8, 8.4, { color = "#e9f1f3" }), item("kit:set_stove", 13, -10.6, 6.6, { yaw = -20 }), item("=борщ", -8.4, -9, 2.8), item("=чайник", 8.4, -9, 2.7, { act = "shake" }), item("=тостер", 3.8, -9, 2.2, { act = "shake" }), item("=сыр", -3.8, -9, 1.9, { pc = true }),
		own("box", 0, 6.1, -12.2, v(20, 0.4, 1.4), "#a4683c", { mat = M.Wood }),
		item("pan", -6, -11.4, 3.6, { y = 5.6, roll = 180, act = "hang", a = 1 }), item("=вилк", 5.6, -11.6, 3.4, { pc = true, y = 5.4, roll = 180, act = "hang" }),
		own("box", -5.65, 0.05, 3.15, v(11.3, 0.04, 6.3), "#a9d0cb"), own("box", 5.65, 0.05, -3.15, v(11.3, 0.04, 6.3), "#a9d0cb"),
	},
	air = { shape = "ball", size = v(1, 1, 1), colors = { "#ffffff", "#f3f7f8" }, trans = 0.72, how = "steam", n = 10 },
	step = nil, hit = "steam", jet = { { -8.4, 2.4, -9 }, { 8.9, 2.6, -9 }, { -11.6, 0.2, -6.4 }, { 11.6, 0.2, -6.4 } },
}
local ice: Set = {
	floor = { "#a9dcf5", M.Ice }, line = "#ffffff", ground = { "#e9f4fb", M.Snow }, wall = { "#7fb4d8", M.Glacier, 10 },
	key = "#f4fbff", rim = "#8fd0ff", tint = "#f1f8ff",
	items = {
		item("=ёлк", -13.2, -10.8, 9), item("=ёлк", 13.2, -10.8, 7.6, { yaw = 80 }), item("=гор", -5.6, -12.4, 12, { color = "#8fb4d6" }), item("=гор", 6, -12.4, 9.6, { color = "#9cc0df", yaw = 140 }),
		item("kit:so_ball+hd_snow", -0.4, -9, 2.8, { color = "#ffffff" }), item("kit:set_igloo", 8.4, -9.8, 5.8, { yaw = -20 }), item("=морожен", -8.4, -9, 2.4),
	},
	air = { shape = "ball", size = v(0.2, 0.2, 0.2), colors = { "#ffffff" }, how = "fall", n = 14 },
	step = "snow", hit = "ice",
}
local desert: Set = {
	floor = { "#e3b765", M.Sand }, line = "#fff0c4", ground = { "#cf9a4c", M.Sand }, wall = { "#d98a4e", M.Sandstone, 10 },
	key = "#fff0c8", rim = "#ffb45e", tint = "#fff6e2", sat = 0.04,
	items = {
		item("kit:set_palm", -8.4, -10.4, 7), item("=кактус", 13.2, -10.8, 6.4, { yaw = 50 }), item("=гор", -4.8, -12.6, 11, { color = "#c47540" }), item("=гор", 7, -12.6, 8.4, { color = "#d08a4c", yaw = 150 }),
		item("kit:hd_skull", 8.4, -9, 2.1, { color = "#fff1da", yaw = -25 }), item("=камен", -12.6, -9.4, 2.6, { color = "#c98f58" }), item("=сундук", 3.4, -9, 2.1, { yaw = 15 }),
		own("ball", 0, 1, -9.4, v(2, 2, 2), "#a9793c", { act = "roll", mat = M.Fabric }),
	},
	air = { shape = "box", size = v(0.9, 0.06, 0.06), colors = { "#ffe2a0", "#f3c877" }, trans = 0.25, how = "blow", n = 12 },
	rise = -0.12, drag = 0.8, step = "sand", hit = "sand",
}
local space: Set = {
	floor = { "#4a5590", M.SmoothPlastic }, line = "#6ff0ff", ground = { "#14162e", M.Slate }, wall = { "#0f1230", M.SmoothPlastic, 11 },
	key = "#f3f5ff", rim = "#9a7bff", tint = "#f2f0ff",
	items = {
		item("=ракет", -13.2, -10.8, 9), item("kit:uf_body+uf_body_glow", 12.4, -10.4, 5.4, { y = 3.6, act = "float", color = "#b9c6d6" }),
		item("kit:set_planet", 3.8, -10, 6.2, { y = 4.6, act = "float", a = 4 }), own("ball", -5, 6.6, -12.3, v(2.2, 2.2, 2.2), "#c9d2ff"),
		item("=камен", -8, -9.4, 2, { y = 2.4, act = "float", a = 1, color = "#8e86b8" }), item("=камен", 7.4, -9.2, 1.6, { y = 1.6, act = "float", a = 3, color = "#a59ccf" }), item("=чайник", 0.6, -9.6, 1.8, { y = 2.8, act = "float", a = 2, color = "#ff6fae" }),
		own("box", 0, 0.06, -3.1, v(22.4, 0.05, 0.1), "#7f6bff", { mat = M.Neon }), own("box", 0, 0.06, 3.1, v(22.4, 0.05, 0.1), "#7f6bff", { mat = M.Neon }), own("box", -5.7, 0.06, 0, v(0.1, 0.05, 12.4), "#7f6bff", { mat = M.Neon }), own("box", 5.7, 0.06, 0, v(0.1, 0.05, 12.4), "#7f6bff", { mat = M.Neon }),
	},
	air = { shape = "ball", size = v(0.2, 0.2, 0.2), colors = { "#ffffff", "#9fe8ff", "#ffe9a0" }, mat = M.Neon, how = "drift", n = 14 },
	rise = 0.22, step = nil, hit = "star",
}
local castle: Set = {
	floor = { "#8d8a94", M.Cobblestone }, line = "#ffc52e", ground = { "#4c4a55", M.Cobblestone }, wall = { "#5a5866", M.Brick, 10 },
	key = "#ffe9c4", rim = "#ff9a4a", tint = "#fff5ea",
	items = {
		own("box", -11, 10.2, -12.6, v(3, 1.8, 1), "#5a5866", { mat = M.Brick }), own("box", -3.8, 10.2, -12.6, v(3, 1.8, 1), "#5a5866", { mat = M.Brick }), own("box", 3.8, 10.2, -12.6, v(3, 1.8, 1), "#5a5866", { mat = M.Brick }), own("box", 11, 10.2, -12.6, v(3, 1.8, 1), "#5a5866", { mat = M.Brick }),
		own("box", 0, 0.06, 0, v(22.4, 0.05, 3), "#a3263a", { mat = M.Fabric }), own("box", -7.4, 5.4, -12.1, v(2.2, 4.4, 0.12), "#a3263a", { mat = M.Fabric, act = "flag" }), own("box", 7.4, 5.4, -12.1, v(2.2, 4.4, 0.12), "#2f58b0", { mat = M.Fabric, act = "flag", a = 1 }),
		item("kit:torch_own+torch_glow", -12.6, -9.8, 6, { color = "#7a4a2a", act = "fire" }), item("kit:torch_own+torch_glow", 12.6, -9.8, 6, { color = "#7a4a2a", act = "fire", a = 1 }),
		item("kit:set_throne", 0, -11, 8), item("=сундук", -7.4, -9, 2.3, { yaw = 15 }), item("shield", 7.6, -9, 2.4, { yaw = -12, pitch = -12 }), item("sword", 4.2, -9, 3, { roll = 180, y = 0.2 }),
	},
	air = { shape = "box", size = v(0.12, 0.12, 0.12), colors = { "#ffb43c", "#ff7a2b" }, mat = M.Neon, how = "rise", n = 10 },
	step = nil, hit = "stone",
}
local dump: Set = {
	floor = { "#8f7a62", M.DiamondPlate }, line = "#ffc52e", ground = { "#5a5148", M.Ground }, wall = { "#7a5a48", M.CorrodedMetal, 10 },
	key = "#fff0d4", rim = "#ffb06a", tint = "#fff8ec",
	items = {
		item("=стиральн", -13.2, -10.8, 5.6, { yaw = 14 }), item("=холодильник", 13.2, -10.8, 7.4, { roll = 12, color = "#a9b6a0" }), item("=шин", -8.6, -9, 2.4), item("=шин", -6.6, -12.2, 7.6), item("=телевизор", 8.4, -9, 2.5, { yaw = -20, act = "shake" }), item("=унитаз", 3.4, -9, 2.2),
		item("prop:crates", 6.4, -12.2, 6.4), item("prop:barrel", -3.4, -9.2, 2.2), item("kit:ca_car", 0, -12.4, 7, { color = "#c4573a", y = 3.6, roll = 14 }),
	},
	air = { shape = "box", size = v(0.5, 0.04, 0.38), colors = { "#f7f4ee", "#e6dcc4" }, how = "blow", n = 9 },
	step = "sand", hit = "junk",
}
local disco: Set = {
	floor = { "#2b2350", M.SmoothPlastic }, line = "#ffffff", ground = { "#1a1530", M.SmoothPlastic }, wall = { "#2a1c4a", M.SmoothPlastic, 10 },
	key = "#fff2fb", rim = "#ff5fd0", tint = "#fbf0ff", sat = 0.08,
	items = {
		own("box", -7.5, 0.06, -3.1, v(7.3, 0.05, 6), "#ff4fa0", { act = "tile" }), own("box", 0, 0.06, -3.1, v(7.3, 0.05, 6), "#4f7bff", { act = "tile", a = 1 }), own("box", 7.5, 0.06, -3.1, v(7.3, 0.05, 6), "#ffb02e", { act = "tile", a = 2 }),
		own("box", -7.5, 0.06, 3.1, v(7.3, 0.05, 6), "#3fc98f", { act = "tile", a = 3 }), own("box", 0, 0.06, 3.1, v(7.3, 0.05, 6), "#b45fff", { act = "tile", a = 4 }), own("box", 7.5, 0.06, 3.1, v(7.3, 0.05, 6), "#ff4fa0", { act = "tile", a = 5 }),
		item("=колонк", -13.2, -10.8, 7.4, { act = "beat" }), item("=колонк", 13.2, -10.8, 7.4, { act = "beat" }), item("=диско-шар", 0, -10.4, 4, { y = 6.8, act = "spin" }), item("=гитар", -8.2, -9, 2.8), item("=барабан", 8, -9, 2.4, { act = "beat" }),
	},
	air = { shape = "ball", size = v(0.55, 0.55, 0.1), colors = { "#ffffff", "#ff8fe0", "#8fe8ff", "#ffe27a" }, mat = M.Neon, how = "spots", n = 12 },
	step = nil, hit = "star",
}
local school: Set = {
	floor = { "#d8a869", M.WoodPlanks }, line = "#ffffff", ground = { "#8a8f7a", M.Concrete }, wall = { "#d9cfae", M.SmoothPlastic, 10 },
	key = "#fff8ea", rim = "#bfe0ff", tint = "#fffdf6",
	items = {
		own("box", 0, 5.4, -12.1, v(12.6, 4.6, 0.2), "#2f5f4a", { act = "board" }), own("box", 0, 3, -11.9, v(13, 0.3, 0.5), "#a4683c", { mat = M.Wood }),
		item("=шкаф", -13.3, -10.8, 7.6), item("=карандаш", 13.2, -10.8, 7.4), item("=книг", -8.4, -9, 2.6), item("=стул", 8.4, -9, 2.8, { yaw = 160 }), item("=калькулятор", 4, -9, 2.2), item("=будильник", -4, -9, 2.1, { act = "shake" }),
	},
	air = { shape = "box", size = v(0.6, 0.04, 0.44), colors = { "#ffffff", "#f4f7ff" }, how = "fall", n = 9 },
	step = nil, hit = "paper", board = true,
}

-- вариант того же набора: чем отличается
local function like(from: Set, more: any): Set
	local t = table.clone(from) :: any
	for key, value in more do
		t[key] = value
	end
	return t
end
local RAIN: Air = { shape = "box", size = v(0.05, 1.1, 0.05), colors = { "#cfe6ff" }, trans = 0.35, how = "rain", n = 16 }

local Sets: { [string]: Set } = {
	swamp = swamp, jungle = jungle, kitchen = kitchen, ice = ice, sand = desert, space = space, castle = castle, junkyard = dump, disco = disco, school = school,
	flood = like(swamp, {
		floor = { "#3f9fd0", M.Glass }, line = "#dff6ff", ground = { "#2a78ac", M.Glass }, wall = { "#3b6f94", M.Concrete, 10 }, rim = "#8fdcff", tint = "#eef8ff", rise = -0.42, hit = "water", step = "water",
		items = { item("=ванн", -13, -10.4, 6, { act = "float" }), item("lifebuoy", 8.4, -9, 2.6, { y = 0.6, act = "float", pitch = 60 }), item("kit:sh_boat", 12.6, -10.6, 6.4, { act = "float", color = "#e4492b", yaw = -60 }), item("kit:fi_shark", -5, -9, 3.6, { act = "swim", color = "#6f8ba3", yaw = 90 }), item("=холодильник", 5, -12.2, 7, { act = "float", a = 2, roll = 24 }), item("=чемодан", -8.6, -9, 2.2, { act = "float", a = 1 }) },
		air = { shape = "ball", size = v(0.34, 0.34, 0.34), colors = { "#e8fbff", "#bfeaff" }, trans = 0.35, how = "rise", n = 10 },
	}),
	rain = like(jungle, {
		floor = { "#4f7f93", M.Slate }, line = "#dff1ff", ground = { "#46606c", M.Slate }, wall = { "#3d5361", M.Concrete, 10 }, key = "#eef6ff", rim = "#8fb8ff", tint = "#eaf2ff", sat = -0.06, step = "water", hit = "water", air = RAIN,
		items = { item("=зонт", -13.2, -10.6, 7), item("=зонт", 13.2, -10.6, 6, { color = "#ffc52e", yaw = 30 }), item("kit:so_cloud", -6, -12, 8, { y = 6.4, act = "float", color = "#8d9cab" }), item("kit:so_cloud", 6, -12, 9.4, { y = 6.8, act = "float", a = 2, color = "#7d8c9c" }), item("kit:hd_duck", -8, -9, 2, { color = "#ffd23c" }), item("kit:hd_frog", 8, -9, 2.4, { color = "#7fd04a", act = "peek" }) },
	}),
	fog = like(swamp, { floor = { "#8f9aa6", M.Slate }, line = "#e8eef4", ground = { "#6e7884", M.Slate }, wall = { "#aab4be", M.SmoothPlastic, 10 }, rim = "#dfe9ff", tint = "#f4f7fb", sat = -0.12, rise = 0, drag = 1, step = nil, hit = "steam", air = { shape = "ball", size = v(3.4, 1.5, 2.4), colors = { "#eef3f7" }, trans = 0.72, how = "fog", n = 10 } }),
	wind = like(jungle, { floor = { "#9cc06a", M.Grass }, line = "#f2ffd0", wall = { "#6fa7b8", M.SmoothPlastic, 10 }, rim = "#d8f4ff", air = { shape = "box", size = v(1.3, 0.05, 0.05), colors = { "#ffffff", "#e4f6ff" }, trans = 0.3, how = "blow", n = 14 } }),
	open = like(jungle, { floor = { "#8fc552", M.Grass }, line = "#ffffff", wall = { "#6fb8d8", M.SmoothPlastic, 10 }, rim = "#e6f6ff" }),
	hungry = like(kitchen, { floor = { "#f3c98a", M.SmoothPlastic }, line = "#ffffff", wall = { "#c9553f", M.CeramicTiles, 10 }, rim = "#ff9a6a", items = { item("=бургер", -13, -10.6, 6.4), item("=фри", 13.2, -10.8, 7.4), item("=пицц", -5.4, -12.2, 7.6), item("=попкорн", 5.6, -12.2, 8.4), item("=пончик", -8.4, -9, 2.5), item("=хот-дог", 8.4, -9, 2.7), item("=помидор", 3.6, -9, 1.9) }, hit = "food" }),
	heat = like(desert, { key = "#ffe2b0", rim = "#ff7a3a", tint = "#fff0d8", floor = { "#d9803f", M.Sandstone }, ground = { "#a85a30", M.Sandstone }, wall = { "#b8502e", M.Sandstone, 10 }, items = { item("=вулкан", -5.6, -12.4, 12), item("=вулкан", 8, -12.4, 8.6, { yaw = 120 }), item("=кактус", 13.2, -10.8, 6), item("=вентилятор", -13.2, -10.8, 6.4, { act = "shake" }), item("=морожен", -8.4, -9, 2.6), item("=камен", 8.4, -9, 2, { color = "#8f4a30" }) }, air = castle.air, rise = 0, step = "sand" }),
	noon = like(desert, { key = "#fffbe8", rim = "#ffe27a", tint = "#fffbea", floor = { "#f0d08a", M.Sand }, wall = { "#8cc9ea", M.SmoothPlastic, 10 }, rise = 0, drag = 1 }),
	lowgrav = like(space, { rise = 0.4 }),
	magnet = like(dump, { floor = { "#5f6a86", M.DiamondPlate }, line = "#8fb8ff", wall = { "#3a4468", M.Metal, 10 }, ground = { "#3a4055", M.Metal }, rim = "#6f8fff", tint = "#f0f3ff", hit = "star", air = { shape = "box", size = v(0.08, 0.08, 0.7), colors = { "#9fc0ff", "#ffffff" }, mat = M.Neon, how = "drift", n = 12 } }),
	darkness = like(castle, { floor = { "#4d4668", M.Cobblestone }, wall = { "#1c1830", M.Brick, 10 }, ground = { "#15121f", M.Cobblestone }, rim = "#8a5cff", tint = "#efe8ff", dark = -0.03, line = "#9a7bff" }),
	building = like(dump, { floor = { "#b5aa98", M.Concrete }, line = "#ffc52e", ground = { "#8f8576", M.Ground }, wall = { "#c98a3a", M.WoodPlanks, 10 }, hit = "stone", items = { item("kit:ca_excav", -12.8, -10.6, 7.4, { color = "#ffc52e", yaw = 40 }), item("prop:crates", 6, -12.2, 6.6), item("prop:pallet", -6.6, -9.2, 2.6), item("=светофор", 13.2, -10.8, 7), item("conehat", -9.2, -9, 2), item("conehat", 9.2, -9, 2), item("=молот", 4, -9, 2.4), item("kit:ladder", -3, -12.2, 8, { color = "#ffc52e", pitch = 90 }) } }),
	tight = like(dump, { floor = { "#a08a70", M.WoodPlanks }, wall = { "#6b4f3c", M.WoodPlanks, 10 }, items = { item("=шкаф", -13, -10.4, 9), item("=холодильник", 13, -10.4, 8.6), item("=кроват", -7, -11.8, 6.6), item("=чемодан", 0, -12, 7), item("=телевизор", 6.8, -12, 7), item("=стул", -8.4, -9, 2.6), item("=чемодан", 8.4, -9, 2.4), item("=рюкзак", 3.6, -9, 2.2) } }),
	library = like(school, { floor = { "#8f5a38", M.WoodPlanks }, line = "#ffe2a0", ground = { "#5a3a28", M.WoodPlanks }, wall = { "#5f3b28", M.WoodPlanks, 10 }, rim = "#ffc48a", tint = "#fff4e4", items = { item("=шкаф", -13.2, -10.8, 9), item("=шкаф", 13.2, -10.8, 9), item("=книг", -7, -12.2, 7), item("=книг", 7, -12.2, 7.6, { yaw = 24, color = "#2f7cff" }), item("=книг", -8.4, -9, 2.3, { yaw = 30 }), item("=ламп", 8.4, -9, 2.8), item("=свеч", 3.8, -9, 2.3), item("=книг", 0, -12.4, 6, { yaw = -12, color = "#3fa06a" }) }, board = false }),
}
return Sets
