--!strict
-- Как выглядят пристройки (data/Rooms) и свой ринг (data/Marks). Начало координат этажа — середина пола, −Z — к площадке. Крылья слева: контейнер 7 × 11 × 16, вход с балкона.
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Stock = require("./Stock")

type Tools = { solid: (Instance, string, Vector3, CFrame) -> (), lamp: (Instance, CFrame, string, number, number) -> (), stairs: (Folder, CFrame, number) -> (), text: (BasePart, string, number, number, number, Color3) -> TextLabel, nick: string, color: string }
type Site = { f: Folder, plot: CFrame, floors: number, roof: CFrame, paint: string, wings: { [number]: boolean }, t: Tools }

local Annex = {}
local rad, hex = math.rad, Color3.fromHex
local W, H, D = Places.FLOOR.X, Places.FLOOR.Y, Places.FLOOR.Z
local WIDE = 7
local WING = -W / 2 - WIDE / 2 - 0.1 -- середина крыла по X
local FRONT, SIDE = CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, rad(90), 0)

-- Простая деталь там, где модели нет.
local function part(f: Instance, size: Vector3, at: CFrame, color: string, material: Enum.Material?, round: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = if round then Enum.PartType.Cylinder else Enum.PartType.Block
	p.Size, p.CFrame = size, at
	p.Color, p.Material = hex(color), material or Enum.Material.Metal
	p.Parent = f
	return p
end
local function put(s: Site, name: string, at: CFrame, more: any?)
	Stock.put(name, at, s.f, more)
end

-- Крыло у этажа n: пол, балкон и опоры; closed — ещё стены и крыша. Вернёт середину пола.
local function wing(s: Site, n: number, closed: boolean): CFrame
	local at = s.plot * Places.floor(n) * CFrame.new(WING, 0, 0)
	local solid = s.t.solid
	put(s, "b_floor", at, { stretch = Vector3.new(WIDE / 12.965, 1, 1), shadow = false })
	put(s, "b_balcony", at * CFrame.new(-2.2 * WIDE / 30.4, 0, 0), { stretch = Vector3.new(WIDE / 30.4, 1, 1) })
	solid(s.f, "WingSlab", Vector3.new(WIDE, 0.5, D + 2.6), at * CFrame.new(0, -0.25, -1.3))
	solid(s.f, "WingRail", Vector3.new(WIDE, 3.3, 0.3), at * CFrame.new(0, 1.65, -10.5))
	solid(s.f, "WingLeft", Vector3.new(0.6, H, D + 2.6), at * CFrame.new(-WIDE / 2 + 0.3, H / 2, -1.3))
	solid(s.f, "WingBack", Vector3.new(WIDE, H, 0.6), at * CFrame.new(0, H / 2, D / 2 - 0.3))
	for i = -1, if s.wings[n - 1] then -2 else 1, 2 do -- косые опоры к стене; стоит на другом крыле — не нужны
		part(s.f, Vector3.new(0.5, 7.6, 0.5), at * CFrame.new(0.6, -2.7, i * 6) * CFrame.Angles(0, 0, rad(50)), "#4a4f52")
	end
	if closed then
		local wall = "b_wall_" .. s.paint
		put(s, "b_frame", at * FRONT, { stretch = Vector3.new(WIDE / W, 1, 1) })
		put(s, "b_roof", at * CFrame.new(0, H - 0.24, 0), { stretch = Vector3.new(WIDE / 8.667, 1, 1) })
		put(s, wall, at * CFrame.new(0, 0.4, D / 2 - 0.35) * FRONT, { stretch = Vector3.new(WIDE / 8.667, 1, 1) })
		for i = -1, 1, 2 do
			put(s, wall, at * CFrame.new(-WIDE / 2 + 0.35, 0.4, i * 4) * SIDE, { stretch = Vector3.new(8 / 8.667, 1, 1) })
		end
	end
	return at
end

local BUILD: { [string]: (Site) -> () } = {
	lights = function(s)
		for n = 2, s.floors do
			put(s, "garland", s.plot * Places.floor(n) * CFrame.new(0, 3.3, -10.8) * FRONT)
		end
		put(s, "garland", s.roof * CFrame.new(0, -0.4, -D / 2 - 0.7) * FRONT)
		s.t.lamp(s.f, s.plot * CFrame.new(0, H + 2, -13), "#ffcf7a", 1.6, 24)
	end,
	tank = function(s)
		put(s, "tank", s.roof * CFrame.new(-2.6, 0, 4.4), { scale = 0.6 })
	end,
	hangar = function(s)
		local at = wing(s, 2, true)
		put(s, "drone", at * CFrame.new(0, 5.4, -1.5) * CFrame.Angles(rad(6), rad(24), 0))
		put(s, "pallet", at * CFrame.new(0, 0, -1.5))
		put(s, "box", at * CFrame.new(0.2, 0.5, -1.5) * FRONT)
		put(s, "crates", at * CFrame.new(0, 0, 5.6) * FRONT)
		put(s, "drone", at * CFrame.new(0, 2.9, 5.6) * FRONT, { scale = 0.8 })
		s.t.lamp(s.f, at * CFrame.new(0, H - 3, -1), "#ffd9a0", 3, 18)
	end,
	lab = function(s)
		local at = wing(s, 3, true)
		put(s, "terminal", at * CFrame.new(-1.2, 0, 5.8) * FRONT)
		put(s, "d_lava", at * CFrame.new(2.2, 0, 5.8) * FRONT)
		part(s.f, Vector3.new(0.8, 4.4, 4.4), at * CFrame.new(0, 0.4, -1.6) * CFrame.Angles(0, 0, rad(90)), "#39454a", Enum.Material.DiamondPlate, true)
		local tube = part(s.f, Vector3.new(7, 3.4, 3.4), at * CFrame.new(0, 4.3, -1.6) * CFrame.Angles(0, 0, rad(90)), "#8ff0dc", Enum.Material.Glass, true)
		tube.Transparency = 0.7
		put(s, "core_deep", at * CFrame.new(0, 2.6, -1.6) * FRONT, { scale = 2.4 })
		s.t.lamp(s.f, at * CFrame.new(0, 7, -3), "#7ff0d8", 3.4, 18)
	end,
	vault = function(s)
		local at = wing(s, 3, true)
		for i, x in { -1.6, 1.6 } do
			put(s, "chest", at * CFrame.new(x, 0, 5.4) * FRONT)
			put(s, "chest", at * CFrame.new(-1.4, 0, i * 3 - 5) * CFrame.Angles(0, rad(90), 0), { scale = 0.9 })
		end
		put(s, "d_cups", at * CFrame.new(1.4, 2.4, 6) * FRONT, { scale = 0.7 })
		for i = 0, 11 do -- слитки горкой
			local row = if i < 6 then 0 elseif i < 10 then 1 else 2
			local col = if row == 0 then i - 2.5 elseif row == 1 then i - 7.5 else i - 10.5
			part(s.f, Vector3.new(1.5, 0.55, 0.7), at * CFrame.new(1.7, 0.28 + row * 0.55, col * 0.8 - 1.5), "#f2b632", Enum.Material.Metal).Reflectance = 0.25
		end
		s.t.lamp(s.f, at * CFrame.new(0, 7, -2), "#ffcc55", 3.6, 18)
	end,
	gym = function(s)
		local at = wing(s, 3, true)
		put(s, "ring", at * CFrame.new(0, 0, -2) * SIDE, { scale = 0.4 })
		put(s, "d_cups", at * CFrame.new(-1.4, 0, 6.2) * FRONT)
		put(s, "d_bust", at * CFrame.new(2, 0, 5.6) * FRONT, { scale = 0.9 })
		s.t.lamp(s.f, at * CFrame.new(0, 7.5, -2), "#fff1d8", 3.6, 18)
	end,
	terrace = function(s)
		s.t.stairs(s.f, s.plot, s.floors)
		local high = 3.4
		for _, r in { { W, 0, -D / 2 + 0.2, 0 }, { W, 0, D / 2 - 0.2, 0 }, { D, -W / 2 + 0.2, 0, 90 }, { D - 5, W / 2 - 0.2, -2.5, 90 } } do -- перила; справа сзади проход с лестницы
			local at = s.roof * CFrame.new(r[2], 0, r[3]) * CFrame.Angles(0, rad(r[4]), 0)
			s.t.solid(s.f, "RoofRail", Vector3.new(r[1], high, 0.3), at * CFrame.new(0, high / 2, 0))
			for _, y in { 1.6, 3.1 } do
				part(s.f, Vector3.new(r[1], 0.18, 0.18), at * CFrame.new(0, y, 0), "#c98a3a")
			end
			for i = 0, math.floor(r[1] / 4) do
				part(s.f, Vector3.new(0.22, 3.1, 0.22), at * CFrame.new(-r[1] / 2 + 0.1 + i * (r[1] - 0.2) / math.floor(r[1] / 4), 1.55, 0), "#4a4f52")
			end
		end
		put(s, "d_rug", s.roof * CFrame.new(2, 0.12, -2.6), { shadow = false })
		put(s, "d_sofa", s.roof * CFrame.new(2, 0.1, 0.8) * FRONT)
		put(s, "d_plant", s.roof * CFrame.new(-7.4, 0.1, -3.4))
		put(s, "d_plant", s.roof * CFrame.new(6.6, 0.1, 0.4) * FRONT, { scale = 0.8 })
		put(s, "garland", s.roof * CFrame.new(0, 6.6, D / 2 - 0.6) * FRONT)
		for i = -1, 1, 2 do
			part(s.f, Vector3.new(0.3, 6.8, 0.3), s.roof * CFrame.new(i * 12, 3.4, D / 2 - 0.6), "#4a4f52")
		end
		s.t.lamp(s.f, s.roof * CFrame.new(2, 5, -1), "#ffcf7a", 2.4, 20)
	end,
	masts = function(s)
		put(s, "mast", s.roof * CFrame.new(-11.4, 0, 6.2) * FRONT, { scale = 0.72 })
		put(s, "mast", s.roof * CFrame.new(11.4, 0, 1) * FRONT, { scale = 0.86 })
		put(s, "antenna", s.roof * CFrame.new(2.4, 0, 6.6) * CFrame.Angles(0, rad(200), 0), { scale = 0.8 })
	end,
	neon = function(s)
		local high = s.floors * H
		for i, color in { "#ff4f9a", "#35e0d0" } do
			local x = (i * 2 - 3) * (W / 2 + 0.25)
			part(s.f, Vector3.new(0.35, high, 0.35), s.plot * CFrame.new(x, high / 2, -D / 2 - 0.35), color, Enum.Material.Neon)
			s.t.lamp(s.f, s.plot * CFrame.new(x, high * 0.6, -D / 2 - 3), color, 2.4, 26)
		end
		for n = 2, s.floors do
			part(s.f, Vector3.new(W, 0.28, 0.28), s.plot * Places.floor(n) * CFrame.new(0, -0.55, -10.75), if n % 2 == 0 then "#ff4f9a" else "#35e0d0", Enum.Material.Neon)
		end
		for i = -1, 1, 2 do
			put(s, "d_neon", s.roof * CFrame.new(i * 10.6 - 0.4, 1.8, -D / 2 + 0.2) * FRONT, { scale = 1.15 })
		end
	end,
	club = function(s)
		local at = wing(s, 4, true)
		for i = 0, 7 do
			part(s.f, Vector3.new(2.6, 0.12, 2.6), at * CFrame.new(-1.35 + i % 2 * 2.7, 0.08, -6 + i // 2 * 2.7), ({ "#ff4f9a", "#35e0d0", "#ffcf4a", "#8a6bff" })[(i + i // 2) % 4 + 1], Enum.Material.Neon)
		end
		put(s, "d_disco", at * CFrame.new(0, H - 0.6, -2), { scale = 1.3 })
		put(s, "d_vending", at * CFrame.new(-1.2, 0, 6) * FRONT)
		put(s, "barrel", at * CFrame.new(2.1, 0, 5.8))
		s.t.lamp(s.f, at * CFrame.new(-1, 6, -3), "#ff5fb0", 4, 20)
		s.t.lamp(s.f, at * CFrame.new(1, 6, 3), "#4fe6ff", 3, 16)
	end,
	pier = function(s)
		local at = wing(s, 5, false)
		put(s, "drone", at * CFrame.new(0, 0.2, -4.5) * CFrame.Angles(0, rad(160), 0))
		put(s, "drone", at * CFrame.new(-0.6, 8, 1) * CFrame.Angles(rad(8), rad(215), 0))
		put(s, "pallet", at * CFrame.new(0, 0, 1))
		put(s, "box", at * CFrame.new(0, 0.5, 1) * FRONT)
		put(s, "crates", at * CFrame.new(0, 0, 5.8) * FRONT)
		for i = -1, 1, 2 do -- посадочные огни
			part(s.f, Vector3.new(0.3, 0.12, 12), at * CFrame.new(i * 3.1, 0.08, -2), "#ffb02e", Enum.Material.Neon)
		end
		s.t.lamp(s.f, at * CFrame.new(0, 6, -3), "#ffb765", 2.6, 18)
	end,
	ring = function(s) -- свой ринг: сзади, со стороны Двора, высоко; спереди низко, чтобы не закрывать бой
		local at, color = s.plot * Places.plot(1):ToObjectSpace(Places.ring(1)), s.t.color
		for i = -1, 1, 2 do
			part(s.f, Vector3.new(25.4, 0.2, 0.3), at * CFrame.new(0, 0.05, i * 7.7), color, Enum.Material.Neon)
			part(s.f, Vector3.new(0.3, 0.2, 15.4), at * CFrame.new(i * 12.7, 0.05, 0), color, Enum.Material.Neon)
			for _, z in { -7.7, 7.7 } do
				local high = if z < 0 then 6.6 else 1.5
				part(s.f, Vector3.new(0.5, high, 0.5), at * CFrame.new(i * 12.7, high / 2, z), "#33393c")
				part(s.f, Vector3.new(0.9, 0.9, 0.9), at * CFrame.new(i * 12.7, high + 0.3, z), color, Enum.Material.Neon)
			end
		end
		put(s, "garland", at * CFrame.new(0, 5.9, -7.7) * FRONT, { stretch = Vector3.new(0.96, 1, 1) })
		for i = -1, 1, 2 do -- табло видно и с базы, и со Двора
			local board = part(s.f, Vector3.new(9, 1.9, 0.2), at * CFrame.new(0, 7.2, -7.7 + i * 0.12) * (if i > 0 then FRONT else CFrame.identity), "#1c2226")
			s.t.text(board, "Nick", 0.08, 0.84, 60, hex(color)).Text = s.t.nick
		end
		s.t.lamp(s.f, at * CFrame.new(0, 6, -6), color, 2.2, 22)
	end,
	beacon = function(s)
		local at = s.roof * CFrame.new(9.4, 0, -3.2)
		for i = 0, 4 do
			local r = 3.8 - i * 0.28
			part(s.f, Vector3.new(2.6, r, r), at * CFrame.new(0, 1.3 + i * 2.6, 0) * CFrame.Angles(0, 0, rad(90)), if i % 2 == 0 then "#c23b2e" else "#f2ead8", Enum.Material.Concrete, true)
		end
		part(s.f, Vector3.new(0.4, 4.4, 4.4), at * CFrame.new(0, 13.2, 0) * CFrame.Angles(0, 0, rad(90)), "#33393c", nil, true)
		part(s.f, Vector3.new(2.6, 1.6, 1.6), at * CFrame.new(0, 14.7, 0) * CFrame.Angles(0, 0, rad(90)), "#ffe9a0", Enum.Material.Neon, true)
		part(s.f, Vector3.new(2.6, 2.7, 2.7), at * CFrame.new(0, 14.7, 0) * CFrame.Angles(0, 0, rad(90)), "#fff6d8", Enum.Material.Glass, true).Transparency = 0.7
		part(s.f, Vector3.new(0.7, 3.4, 3.4), at * CFrame.new(0, 16.3, 0) * CFrame.Angles(0, 0, rad(90)), "#c23b2e", nil, true)
		s.t.solid(s.f, "Beacon", Vector3.new(3.4, 13, 3.4), at * CFrame.new(0, 6.5, 0))
		s.t.lamp(s.f, at * CFrame.new(0, 14.7, -2), "#ffe39a", 6, 45)
	end,
}

function Annex.build(f: Folder, plot: CFrame, floors: number, have: { [string]: boolean }, paint: string, t: Tools)
	local wings = { [2] = have.hangar, [3] = have.lab or have.vault or have.gym, [4] = have.club, [5] = have.pier } :: { [number]: boolean }
	local s: Site = { f = f, plot = plot, floors = floors, roof = plot * CFrame.new(0, floors * H, 0), paint = paint, wings = wings, t = t }
	for key in have do
		local fn = BUILD[key]
		if fn then
			fn(s)
		end
	end
end
Annex.known = BUILD

return Annex
