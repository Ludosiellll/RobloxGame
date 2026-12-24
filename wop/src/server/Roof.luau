--!strict
-- Двор на крыше и город вокруг. Крупные плоскости — обычные детали с материалами Roblox, предметы — со склада.
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Stock = require("./Stock")

local Roof = {}
local rad, hex = math.rad, Color3.fromHex
local M = Enum.Material

type Solid = (Instance, string, Vector3, CFrame) -> ()
type Lamp = (Instance, CFrame, string, number, number) -> ()
type Text = (BasePart, string, number, number, number, Color3) -> TextLabel

local function part(parent: Instance, name: string, size: Vector3, at: CFrame, color: string, material: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanTouch, p.CastShadow = true, false, false
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.CFrame, p.Color, p.Material = size, at, hex(color), material
	p.Parent = parent
	return p
end
local function yaw(x: number, y: number, z: number, deg: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, rad(deg), 0)
end
-- лицом (+Z модели) к точке
local function face(x: number, z: number, tx: number, tz: number): CFrame
	return CFrame.new(x, 0, z) * CFrame.Angles(0, math.atan2(tx - x, tz - z), 0)
end

----------------------------------------------------------------------- крыша
local function deck(f: Instance)
	local size = Places.ROOF
	part(f, "Roof", Vector3.new(size.X, 4, size.Z), CFrame.new(0, -2, 0), "#5b5a5c", M.Concrete)
	-- рулонное покрытие полосами, дорожка к площадке, пятна и лужи
	for i = 0, 7 do
		part(f, "Felt", Vector3.new(23.4, 0.08, size.Z - 3), CFrame.new(-84 + i * 24, 0, 0), if i % 2 == 0 then "#5b5c63" else "#66656a", M.Asphalt).CanCollide = false
	end
	for _, z in { -38.5, 38.5 } do
		part(f, "Path", Vector3.new(150, 0.14, 4.4), CFrame.new(0, 0.02, z), "#94795c", M.WoodPlanks).CanCollide = false
	end
	for _, x in { -39, 39 } do
		part(f, "Path", Vector3.new(4.4, 0.14, 73), CFrame.new(x, 0.03, 0), "#94795c", M.WoodPlanks).CanCollide = false
	end
	for n, v in { { -52, 24, 11, 7 }, { 55, -20, 13, 8 }, { -30, -36, 8, 5 }, { 24, 36.4, 9, 5 }, { 66, 6, 10, 6 }, { -70, 10, 9, 6 }, { 3, 47, 7, 4 } } do
		local p = part(f, "Puddle", Vector3.new(0.12, v[3], v[4]), CFrame.new(v[1], 0.03 + n * 0.002, v[2]) * CFrame.Angles(0, rad(n * 40), rad(90)), "#1b2433", M.SmoothPlastic, Enum.PartType.Cylinder)
		p.Reflectance, p.CanCollide, p.Transparency = 0.35, false, 0.25
	end
	-- края: стоят по длине стены
	for _, s in { -1, 1 } do
		for i = 0, 11 do
			Stock.put("parapet", yaw(-88 + i * 16, 0, s * (size.Z / 2 - 0.8), if s > 0 then 180 else 0), f, { shadow = false })
		end
		for i = 0, 10 do
			Stock.put("parapet", yaw(s * (size.X / 2 - 0.8), 0, -80 + i * 16, s * -90), f, { shadow = false })
		end
		part(f, "Edge", Vector3.new(size.X, 120, 1), CFrame.new(0, 60, s * (size.Z / 2 - 0.4)), "#ffffff", M.SmoothPlastic).Transparency = 1
		part(f, "Edge", Vector3.new(1, 120, size.Z), CFrame.new(s * (size.X / 2 - 0.4), 60, 0), "#ffffff", M.SmoothPlastic).Transparency = 1
	end
end

-- Кабели по крыше от баз к площадке.
local function wires(f: Instance)
	for i = 1, Places.PLOTS do
		local at = Places.plot(i)
		local from = (at * CFrame.new(-13.6, -0.3, -9)).Position
		local side = if from.Z > 0 then 1 else -1
		local dots = { from, Vector3.new(from.X, 0.1, side * 41), Vector3.new(from.X * 0.45, 0.1, side * 36.2), Vector3.new(from.X * 0.18, 0.1, side * 27) }
		for n = 1, #dots - 1 do
			local a, b = dots[n], dots[n + 1]
			local p = part(f, "Wire", Vector3.new((b - a).Magnitude + 0.2, 0.24, 0.24), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, rad(90), 0), ({ "#1f4f8f", "#a8641c", "#26282c" })[i % 3 + 1], M.SmoothPlastic, Enum.PartType.Cylinder)
			p.CanCollide = false
		end
	end
end

--------------------------------------------------------------------- площадка
local function pad(f: Instance, solid: Solid)
	Stock.put("pad_mid", CFrame.identity, f, { shadow = false })
	for i = 0, 7 do
		Stock.put(if i % 2 == 0 then "pad_step" else "pad_rope", yaw(0, 0, 0, i * 45), f, { shadow = false })
	end
	local disc = part(f, "Pad", Vector3.new(1.2, Places.PAD * 2, Places.PAD * 2), CFrame.new(0, 0.59, 0) * CFrame.Angles(0, 0, rad(90)), "#3a3d42", M.Asphalt, Enum.PartType.Cylinder)
	disc.CanTouch = false
	for i = 0, 3 do
		local at = yaw(0, 0, 0, i * 90)
		solid(f, "Step", Vector3.new(9, 0.8, 1.2), at * CFrame.new(0, 0.4, 26.2))
		solid(f, "Step", Vector3.new(9, 0.4, 1.2), at * CFrame.new(0, 0.2, 27.2))
		local stand = yaw(0, 0, 0, 45 + i * 90)
		Stock.put("stand", stand, f)
		for k = -2, 2 do
			local a = stand * CFrame.Angles(0, rad(k * 10.8), 0)
			solid(f, "Seat1", Vector3.new(6, 1.5, 2.6), a * CFrame.new(0, 0.75, 31))
			solid(f, "Seat2", Vector3.new(6.6, 3, 2.8), a * CFrame.new(0, 1.5, 34))
			solid(f, "SeatBack", Vector3.new(7, 5, 0.3), a * CFrame.new(0, 2.5, 35.4))
		end
	end
	for n, v in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x, z = v[1] * 39.5, v[2] * 36
		Stock.put("mast", face(x, z, 0, 0), f)
		solid(f, "Mast", Vector3.new(1.6, 18, 1.6), CFrame.new(x, 9, z))
		local lamp = part(f, "Beam", Vector3.one, CFrame.lookAt(Vector3.new(x, 17, z), Vector3.new(v[1] * 4, 0, v[2] * 4)), "#ffffff", M.SmoothPlastic)
		lamp.Transparency, lamp.CanCollide = 1, false
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Brightness, s.Color = Enum.NormalId.Front, 62, 60, 13, hex(if n % 2 == 0 then "#ffe3b8" else "#d9e4ff")
		s.Shadows = n <= 2 -- две тени на всю крышу
		s.Parent = lamp
	end
end

local function screens(f: Instance, solid: Solid, text: Text)
	for n, side in { -1, 1 } do
		local at = yaw(side * 49, 0, 0, side * -90)
		Stock.put("bigscreen", at, f, { done = function(m: Model)
			m.Name = `Big{n}`
			local s = m:FindFirstChild("screen_main")
			if s and s:IsA("BasePart") then
				s:AddTag("BigScreen")
				text(s, "Idle", 0.3, 0.4, 200, hex("#ff9d5a")).Text = ">_"
			end
		end })
		for _, x in { -11, 11 } do
			solid(f, "Leg", Vector3.new(3.4, 24, 4), at * CFrame.new(x, 12, -2))
		end
	end
	-- помост для золотых
	local v = Places.vip
	part(f, "Vip", Vector3.new(14, 0.4, 6), v * CFrame.new(0, -3.2 + 2.8, 0), "#7a5230", M.WoodPlanks)
	part(f, "VipBase", Vector3.new(13.4, 2.5, 5.4), v * CFrame.new(0, -1.75, 0), "#24272c", M.DiamondPlate)
	local strip = part(f, "VipTrim", Vector3.new(14.1, 0.16, 6.1), v * CFrame.new(0, -0.64, 0), "#ffc23f", M.Neon)
	strip.CanCollide = false
	for i = 1, 2 do
		part(f, "VipStep", Vector3.new(3, 1 * i, 1.2), v * CFrame.new(-5.4, -3 + 0.5 * i, -4.8 + 1.2 * i - 0.6), "#33373d", M.DiamondPlate)
	end
end

---------------------------------------------------------------------- вещи двора
local function things(f: Instance, solid: Solid, lamp: Lamp, text: Text)
	for i = 1, Places.PLOTS do
		Stock.put("ring", Places.ring(i), f, { shadow = false })
		solid(f, "Ring", Vector3.new(25, 0.6, 15), Places.ring(i) * CFrame.new(0, -0.3, 0))
	end
	Stock.put("lift", yaw(-89, 0, 0, 90), f)
	for _, z in { -5, 5 } do
		solid(f, "LiftSide", Vector3.new(11, 13, 3), CFrame.new(-89, 6.5, z))
	end
	solid(f, "LiftBack", Vector3.new(1, 13, 7), CFrame.new(-94, 6.5, 0))
	lamp(f, CFrame.new(-88, 8, 0), "#dff0ff", 1.2, 16)
	lamp(f, CFrame.new(-79, 11, 1), "#ffca8a", 3, 24)
	Stock.put("yardsign", yaw(89, 0, 0, -90), f, { done = function(m: Model)
		local s = m:FindFirstChild("screen_name")
		if s and s:IsA("BasePart") then
			local l = text(s, "Name", 0.05, 0.9, 200, hex("#fff1d6"))
			l.Text = "THE YARD"
			l:SetAttribute("ru", "ДВОР")
			l:AddTag("Say")
		end
	end })
	lamp(f, CFrame.new(82, 13, 0), "#ff6fae", 1.6, 34)
	for _, v in { { 74, 22, 180 }, { 76, -28, 0 } } do
		Stock.put("vent", yaw(v[1], 0, v[2], v[3]), f)
		solid(f, "Vent", Vector3.new(9, 7, 7), CFrame.new(v[1], 3.5, v[2]))
	end
	for _, v in { { 60, 12, 0 }, { 64, -34, 0 }, { -60, -30, 90 }, { -92, 22, 90 } } do
		Stock.put("duct", yaw(v[1], 0, v[2], v[3]), f)
		solid(f, "Duct", if v[3] == 0 then Vector3.new(12, 3.6, 2.4) else Vector3.new(2.4, 3.6, 12), CFrame.new(v[1], 1.8, v[2]))
	end
	Stock.put("tank", yaw(-80, 0, 27, 60), f)
	for _, v in { { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } } do
		solid(f, "TankLeg", Vector3.new(0.7, 9, 0.7), CFrame.new(-80, 4.5, 27) * CFrame.Angles(0, rad(60), 0) * CFrame.new(v[1], 0, v[2]))
	end
	for _, v in { { -90, -34, 20, 1.2 }, { 90, 38, 200, 1 }, { 91, -82, 40, 1.3 }, { -91, 82, 130, 1.1 } } do
		Stock.put("antenna", yaw(v[1], 0, v[2], v[3]), f, { scale = v[4] })
	end
	Stock.put("laundry", yaw(-70, 0, -24, 65), f)
	Stock.put("laundry", yaw(59, 0, 19, -12), f)
	Stock.put("hatch", yaw(-64, 0, 26, 90), f)
	solid(f, "Hatch", Vector3.new(5, 1.4, 5), CFrame.new(-64, 0.7, 26))
	for _, v in { { -78, -12, 20 }, { -77.6, -12.3, 28, 0.55 }, { 79, 12, -30 }, { 40, 78, 10 }, { -40.5, -79, 80 }, { 0, 80, 4 }, { 0.3, 80, -8, 0.55 } } do
		Stock.put("pallet", yaw(v[1], v[4] or 0, v[2], v[3]), f)
	end
	for _, v in { { -78, -12, 30, 1.1 }, { 79, 12, -20, 0.55 }, { 0, 80, 170, 1.1 }, { -73, 12, 100, 0 }, { 40, -77, 15, 0 } } do
		Stock.put("crates", yaw(v[1], v[4], v[2], v[3]), f)
		solid(f, "Crates", Vector3.new(3.6, 3, 2.4), yaw(v[1], v[4] + 1.5, v[2], v[3]))
	end
	for n, v in { { -73.5, -14, 0 }, { 82, 15, 60 }, { 84.4, 14, 200 }, { -52, 34, 0 }, { 53, -35, 0 }, { 42, 76, 90 }, { -38, 80, 10 } } do
		Stock.put("barrel", yaw(v[1], 0, v[2], v[3]), f)
		solid(f, "Barrel", Vector3.new(2, 3.2, 2), CFrame.new(v[1], 1.6, v[2]))
		if n == 4 or n == 5 then -- у двух бочек греются
			local p = part(f, "Embers", Vector3.new(0.3, 1.7, 1.7), CFrame.new(v[1], 3.1, v[2]) * CFrame.Angles(0, 0, rad(90)), "#ff7a2a", M.Neon, Enum.PartType.Cylinder)
			p.CanCollide = false
			local fire = Instance.new("Fire")
			fire.Size, fire.Heat = 4, 6
			fire.Parent = p
			lamp(f, CFrame.new(v[1], 5, v[2]), "#ff9445", 2, 22)
		end
	end
	lamp(f, CFrame.new(-66, 8, -9), "#ffca8a", 3, 22)
	-- жители: кладовщик у груза возле лифта, Модератор сторожит площадку
	for name, at in { npc_clerk = face(-70, -13, -40, 0), npc_moderator = face(-43, 7, 0, 0) } :: { [string]: CFrame } do
		Stock.put(name, at, f, { done = function(m: Model)
			local s = m:FindFirstChild("screen_price")
			if s and s:IsA("BasePart") then
				local l = text(s, "Price", 0.1, 0.8, 60, hex("#ffcf5a"))
				l.Text = "PRICES"
				l:SetAttribute("ru", "ПРАЙС")
				l:AddTag("Say")
			end
		end })
		solid(f, "Body", Vector3.new(3, 5, 2.6), at * CFrame.new(0, 2.5, 0))
	end
	for _, at in Places.dealers do -- лавки стоят всегда, торговец приходит ночью
		Stock.put("stall", at, f, { done = function(m: Model)
			m:AddTag("Stall")
		end })
		solid(f, "Stall", Vector3.new(7.6, 3.4, 2.6), at * CFrame.new(0, 1.7, 0))
	end
end

-- Гирлянды: от мачты к мачте и к вывескам.
local function string_(f: Instance, a: Vector3, b: Vector3)
	Stock.put("garland", CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, rad(90), 0), f, { stretch = Vector3.new((b - a).Magnitude / 24, 1, 1) })
end
local function garlands(f: Instance, lamp: Lamp)
	for _, z in { -37, 37 } do
		for _, x in { -13.3, 13.3 } do
			Stock.put("pole", CFrame.new(x, 0, z), f)
			lamp(f, CFrame.new(x, 10.4, z), "#ffbf7a", 3.2, 34)
		end
		local dots = { -39.5, -13.3, 13.3, 39.5 }
		for n = 1, 3 do
			string_(f, Vector3.new(dots[n], 12.8, z), Vector3.new(dots[n + 1], 12.8, z))
		end
		for _, s in { -1, 1 } do
			local edge = if z > 0 then 60 else -60 -- к углам контейнеров, мимо вывесок
			string_(f, Vector3.new(s * 39.5, 13, z), Vector3.new(s * 47, 11.3, edge))
			string_(f, Vector3.new(s * 13.3, 12.8, z), Vector3.new(s * 7, 11.3, edge))
		end
	end
end

------------------------------------------------------------------------- город
local DOWN = -112
local function city(f: Instance)
	part(f, "Mall", Vector3.new(Places.ROOF.X - 2, 108, Places.ROOF.Z - 2), CFrame.new(0, -58, 0), "#4a4650", M.Brick)
	for _, y in { -14, -40, -66 } do -- светлые пояса окон торгового центра
		local p = part(f, "Glass", Vector3.new(Places.ROOF.X - 1.6, 7, Places.ROOF.Z - 1.6), CFrame.new(0, y, 0), "#22304a", M.Glass)
		p.Reflectance = 0.1
	end
	part(f, "Ground", Vector3.new(2040, 4, 2040), CFrame.new(0, DOWN - 2, 0), "#1d2231", M.Asphalt)
	for _, v in { { 0, 128, true }, { 0, -128, true }, { 136, 0, false }, { -136, 0, false } } do -- улицы: огни машин двумя рядами
		for k, c in { "#ffd9a0", "#ff4a3a" } do
			local off = (k - 1.5) * 9
			local size = if v[3] then Vector3.new(900, 0.4, 1.2) else Vector3.new(1.2, 0.4, 900)
			local at = if v[3] then CFrame.new(0, DOWN + 0.4, (v[2] :: number) + off) else CFrame.new((v[1] :: number) + off, DOWN + 0.4, 0)
			part(f, "Traffic", size, at, c, M.Neon)
		end
	end
	local function house(name: string, x: number, z: number, scale: number, drop: number?)
		Stock.put(name, face(x, z, 0, 0) + Vector3.new(0, DOWN - (drop or 0), 0), f, { scale = scale, shadow = false })
	end
	-- первый план: крыши почти вровень с нами
	for _, v in {
		{ "city_b", -58, 178, 1 }, { "city_a", 6, 186, 1 }, { "city_d", 78, 176, 1.05 }, { "city_c", 150, 172, 0.9 },
		{ "city_a", -150, 168, 1.1 }, { "city_c", -196, 74, 1 }, { "city_d", -190, 4, 1 }, { "city_b", -194, -70, 1.15 },
		{ "city_c", -132, -182, 1.05 }, { "city_d", -52, -176, 0.95 }, { "city_a", 20, -184, 1.05 }, { "city_b", 92, -178, 1.1 },
		{ "city_a", 196, 82, 1.05 }, { "city_b", 190, 20, 1 }, { "city_d", 192, -52, 1.1 }, { "city_c", 186, -132, 0.95 },
	} :: { { any } } do
		house(v[1], v[2], v[3], v[4])
	end
	-- второй план выше, третий — общий силуэт
	for i = 0, 13 do
		local a = rad(i * 360 / 14 + 9)
		if i == 8 then -- просвет, через который смотрит глаз
			continue
		end
		house(({ "city_c", "city_a", "city_c", "city_b" })[i % 4 + 1], math.cos(a) * 320, math.sin(a) * 320, 1.35 + (i * 37 % 10) * 0.05)
	end
	for i = 0, 11 do
		local a = rad(i * 30)
		house("city_far", math.cos(a) * 560, math.sin(a) * 560, 1.5 + (i % 3) * 0.2)
	end
	house("crane", 236, 214, 1)
	house("crane", -250, -190, 1.15)
	-- ЕДИНАЯ: башня с красным глазом видна из каждой базы через площадку
	Stock.put("tower_one", face(-332, -262, 0, 0) + Vector3.new(0, DOWN, 0), f, { scale = 1.3, shadow = false, done = function(m: Model)
		m.Name = "TheOne"
		m:AddTag("TheOne")
	end })
end

function Roof.build(f: Instance, solid: Solid, lamp: Lamp, text: Text)
	deck(f)
	wires(f)
	pad(f, solid)
	screens(f, solid, text)
	things(f, solid, lamp, text)
	garlands(f, lamp)
	local town = Instance.new("Folder")
	town.Name = "City"
	town.Parent = f
	city(town)
end

return Roof
