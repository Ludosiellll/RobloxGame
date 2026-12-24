--!strict
-- Стол вайбкодера и комната вокруг. Строится один раз при запуске сервера; подписи сразу на двух языках.
local Lighting = game:GetService("Lighting")

local Places = require("@game/ReplicatedStorage/Shared/Places")

local World = {}
local hex = Color3.fromHex
local rad = math.rad
local FONT = Font.new("rbxassetid://12188570269", Enum.FontWeight.ExtraBold)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: string, shape: Enum.PartType?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = hex(color)
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- Лежачая деталь с надписью сверху: повёрнута так, что вверх смотрит её грань Back. У неё направление текста известно точно, а на Top он лёг бы боком.
local function flat(parent: Instance, name: string, size: Vector3, cf: CFrame, color: string): Part
	return part(parent, name, Vector3.new(size.X, size.Z, size.Y), cf * CFrame.Angles(rad(-90), 0, 0), color)
end
-- стоячий цилиндр
local function tube(parent: Instance, name: string, d: number, h: number, at: Vector3, color: string, material: Enum.Material?): Part
	return part(parent, name, Vector3.new(h, d, d), CFrame.new(at) * CFrame.Angles(0, 0, rad(90)), color, Enum.PartType.Cylinder, material)
end

-- Надпись на грани. По умолчанию английская; русскую клиент берёт из атрибута.
local function write(on: BasePart, face: Enum.NormalId, en: string, ru: string, color: string, size: number, density: number): TextLabel
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = density
	g.LightInfluence = 1
	g.MaxDistance = 700
	local l = Instance.new("TextLabel")
	l.Name = "Say"
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, -8, 1, -8)
	l.Position = UDim2.fromOffset(4, 4)
	l.FontFace = FONT
	l.Text = en
	l.TextColor3 = hex(color)
	l.TextSize = size
	l.TextWrapped = true
	l:SetAttribute("ru", ru)
	l.Parent = g
	g.Parent = on
	return l
end
World.write = write

local KEY_COLOR = { plain = "#fffaf0", soft = "#7fbfae", hot = "#ef5b3a" }

local function keyboard(parent: Instance, place: Places.Place)
	local u = place.unit
	local keys = Instance.new("Folder")
	keys.Name = "Keys"
	for i, k in Places.keys do
		local p = flat(keys, `K{i}`, Vector3.new((k.w - 0.1) * u, 0.62 * u, 1.08 * u), place.at * CFrame.new(k.x * u, -0.31 * u, k.z * u), KEY_COLOR[k.hue])
		p:SetAttribute("hue", k.hue)
		if k.ch ~= " " and place.size == 0 then
			local l = write(p, Enum.NormalId.Back, k.ch, k.ch, if k.hue == "plain" then "#6b5c4f" else "#ffffff", if #k.ch > 1 then 46 else 84, 40)
			l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
			l.Position = UDim2.fromOffset(24, 10)
			l.TextWrapped = false
		end
	end
	keys.Parent = parent
	if place.size > 0 then -- у маленькой клавиатуры все буквы на одной плёнке: так вчетверо меньше надписей
		local film = flat(parent, "Film", Vector3.new(16 * u, 0.05, 6.2 * u), place.at * CFrame.new(0, 0.03, 0), "#ffffff")
		film.Transparency = 1
		film.CanCollide, film.CanQuery, film.CastShadow = false, false, false
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 20
		g.LightInfluence = 1
		g.MaxDistance = 90
		for _, k in Places.keys do
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Text = if k.ch == " " then "" else k.ch
			l.FontFace = FONT
			l.TextSize = if #k.ch > 1 then 13 else 20
			l.TextColor3 = if k.hue == "plain" then hex("#6b5c4f") else Color3.new(1, 1, 1)
			l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
			l.Size = UDim2.fromOffset(44, 30)
			l.Position = UDim2.new(0.5, ((k.x - k.w / 2 + 0.17) * u) * 20, 0.5, ((k.z - 0.46) * u) * 20)
			l.Parent = g
		end
		g.Parent = film
	end
end

local function laptop(parent: Instance, i: number)
	local place = Places.list[i]
	local u, at = place.unit, place.at
	local m = Instance.new("Model")
	m.Name = `Base{i}`
	part(m, "Deck", Vector3.new(17.4 * u, 0.62 * u, 9.6 * u), at * CFrame.new(0, -0.81 * u, 1.1 * u), "#d9d4c8")
	part(m, "Well", Vector3.new(16 * u, 0.2 * u, 6.3 * u), at * CFrame.new(0, -0.46 * u, 0), "#a39c8d")
	part(m, "Pad", Vector3.new(4.6 * u, 0.06 * u, 1.9 * u), at * CFrame.new(0, -0.47 * u, 4.6 * u), "#c5bfb1")
	keyboard(m, place)
	-- крышка чуть откинута
	local lid = at * CFrame.new(0, -0.5 * u, -3.75 * u) * CFrame.Angles(rad(-10), 0, 0)
	part(m, "Lid", Vector3.new(17.4 * u, 9.4 * u, 0.36 * u), lid * CFrame.new(0, 4.7 * u, -0.18 * u), "#d9d4c8")
	local s = part(m, "Screen", Vector3.new(16.6 * u, 8.5 * u, 0.1 * u), lid * CFrame.new(0, 4.75 * u, 0.04 * u), "#232826")
	s.Material = Enum.Material.SmoothPlastic
	-- круглый значок на крышке: видно, где чей ноутбук
	local badge = part(m, "Badge", Vector3.new(0.1 * u, 2.2 * u, 2.2 * u), lid * CFrame.new(0, 4.8 * u, -0.4 * u) * CFrame.Angles(0, rad(90), 0), "#f4efe4", Enum.PartType.Cylinder)
	badge:SetAttribute("base", i)
	-- подставка под последнего бойца и коврик под ИИ
	part(m, "Stand", Vector3.new(0.5 * u, 4 * u, 4 * u), CFrame.new(Places.point(place, 12.2, -Places.LIFT + 0.25, 1.6)) * at.Rotation * CFrame.Angles(0, 0, rad(90)), "#c98a4a", Enum.PartType.Cylinder, Enum.Material.Wood)
	part(m, "Mat", Vector3.new(0.12 * u, 4.6 * u, 4.6 * u), CFrame.new(Places.point(place, -12.2, -Places.LIFT + 0.06, 1.6)) * at.Rotation * CFrame.Angles(0, 0, rad(90)), "#2f8f86", Enum.PartType.Cylinder, Enum.Material.Fabric)
	local seat = part(m, "Seat", Vector3.new(4, 1, 4), Places.spawn(i) * CFrame.new(0, -3, 0), "#ffffff")
	seat.Transparency, seat.CanCollide, seat.CanQuery = 1, false, false
	m.Parent = parent
end

local function centre(parent: Instance)
	local place = Places.list[0]
	local u, at = place.unit, place.at
	local m = Instance.new("Model")
	m.Name = "Centre"
	part(m, "Case", Vector3.new(16.6 * u, 0.7 * u, 6.9 * u), at * CFrame.new(0, -0.77 * u, 0), "#f4efe4")
	part(m, "Well", Vector3.new(16 * u, 0.2 * u, 6.3 * u), at * CFrame.new(0, -0.46 * u, 0), "#cfc6b4")
	-- две складные ножки как ступеньки: на клавиатуру можно забежать
	for i = 1, 3 do
		part(m, "Step", Vector3.new(16, 1.4 * i, 5), at * CFrame.new(0, -Places.LIFT * u + 0.7 * i, (3.45 * u) + 17.5 - i * 5), "#ef5b3a")
	end
	keyboard(m, place)
	part(m, "Body", Vector3.new(17.4 * u, 8.4 * u, 0.8 * u), at * CFrame.new(0, 5.2 * u, -7.6 * u), "#2d2a2b")
	part(m, "Neck", Vector3.new(3 * u, 2.4 * u, 1 * u), at * CFrame.new(0, 0.1 * u, -8.3 * u), "#2d2a2b")
	part(m, "Foot", Vector3.new(7 * u, 0.3 * u, 3 * u), at * CFrame.new(0, -0.97 * u, -8.2 * u), "#2d2a2b")
	local s = part(m, "Screen", Vector3.new(16.6 * u, 7.5 * u, 0.1 * u), at * CFrame.new(0, 5.25 * u, -7.18 * u), "#232826")
	s.Material = Enum.Material.SmoothPlastic
	local call = part(m, "Call", Vector3.new(4, 4, 4), CFrame.new(0, 3, 3.45 * u + 20), "#ffffff")
	call.Transparency, call.CanCollide, call.CanQuery = 1, false, false
	m.Parent = parent
end

local function decor(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "Decor"
	-- кружка
	local cup = Vector3.new(-74, 0, -62)
	tube(f, "Cup", 17, 18, cup + Vector3.new(0, 9, 0), "#2f8f86")
	tube(f, "Rim", 15, 0.4, cup + Vector3.new(0, 18.1, 0), "#1f6a63")
	tube(f, "Coffee", 14.4, 0.5, cup + Vector3.new(0, 18.2, 0), "#4a2513")
	for i = -3, 3 do
		local a = rad(i * 26)
		part(f, "Handle", Vector3.new(2.4, 4, 2.4), CFrame.new(cup + Vector3.new(-8 - math.cos(a) * 5.5, 9 + math.sin(a) * 5.5, 0)) * CFrame.Angles(0, 0, -a), "#2f8f86")
	end
	-- банка
	local can = Vector3.new(78, 0, -74)
	tube(f, "Can", 13, 22, can + Vector3.new(0, 11.4, 0), "#e8432e")
	tube(f, "CanTop", 11.6, 0.8, can + Vector3.new(0, 22.6, 0), "#d6dadb", Enum.Material.Metal)
	tube(f, "CanFoot", 11.6, 0.8, can + Vector3.new(0, 0.4, 0), "#d6dadb", Enum.Material.Metal)
	local wrap = part(f, "CanSign", Vector3.new(11, 9, 0.2), CFrame.new(can + Vector3.new(0, 12, 6.6)), "#ffd23c")
	write(wrap, Enum.NormalId.Back, "VIBE\n48 h no sleep", "ВАЙБ\nбез сна 48 часов", "#2d241d", 44, 22)
	-- мышь
	local mouse = part(f, "Mouse", Vector3.new(13, 9, 20), CFrame.new(60, 1.4, 14) * CFrame.Angles(0, rad(-8), 0), "#fffaf0")
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = mouse
	part(f, "Wheel", Vector3.new(1.4, 3.4, 3.4), CFrame.new(59.2, 4.6, 8) * CFrame.Angles(0, rad(-8), 0), "#ef5b3a", Enum.PartType.Cylinder)
	-- наклейки
	for _, n in {
		{ -62, 28, 12, "#ffe173", "fix the bug\n(or call it\na feature)", "починить баг\n(или назвать\nфичей)" },
		{ 74, 58, -14, "#ff9fb2", "don't forget\nto eat", "не забыть\nпоесть" },
		{ -16, 66, -8, "#a9e0c9", "password:\npassword", "пароль:\nпароль" },
		{ 100, -96, 20, "#ffe173", "it works.\nDO NOT TOUCH", "работает.\nне трогать" },
	} :: { { any } } do
		local p = flat(f, "Note", Vector3.new(17, 0.12, 17), CFrame.new(n[1], 0.06, n[2]) * CFrame.Angles(0, rad(n[3]), 0), n[4])
		p.Material = Enum.Material.Fabric
		write(p, Enum.NormalId.Back, n[5], n[6], "#3a2a20", 46, 22)
	end
	-- карандаш, книги, телефон, провод
	local pencil = CFrame.new(20, 1.6, 122) * CFrame.Angles(0, rad(12), 0)
	part(f, "Pencil", Vector3.new(62, 3.2, 3.2), pencil, "#ffc93c", Enum.PartType.Cylinder)
	part(f, "Eraser", Vector3.new(5, 3.3, 3.3), pencil * CFrame.new(-33, 0, 0), "#ff8fa8", Enum.PartType.Cylinder)
	for i, b in { { 46, "#d9573f" }, { 42, "#3f5fae" }, { 38, "#5fae3f" } } :: { { any } } do
		local cf = CFrame.new(-150, i * 7 - 3.5, -96) * CFrame.Angles(0, rad(i * 11 - 14), 0)
		part(f, "Book", Vector3.new(b[1], 7, 34), cf, b[2])
		part(f, "Pages", Vector3.new(b[1] - 2, 5.4, 34.4), cf * CFrame.new(1.4, 0, 0), "#fff6e6")
	end
	part(f, "Phone", Vector3.new(18, 1.6, 36), CFrame.new(152, 0.8, 104) * CFrame.Angles(0, rad(-24), 0), "#2b2b33")
	local screen = flat(f, "PhoneScreen", Vector3.new(16, 0.1, 32), CFrame.new(152, 1.66, 104) * CFrame.Angles(0, rad(-24), 0), "#cfe9e0")
	write(screen, Enum.NormalId.Back, "Mom\n14 missed calls", "Мама\n14 пропущенных", "#2d241d", 40, 18)
	for i = 0, 9 do
		part(f, "Wire", Vector3.new(9, 1.4, 1.4), CFrame.new(-4 - i * 3, 0.7, -46 - i * 8) * CFrame.Angles(0, rad(64 + math.sin(i) * 12), 0), "#2d2a2b", Enum.PartType.Cylinder)
	end
	f.Parent = parent
end

local function room(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "Room"
	local d = Places.DESK
	-- доски столешницы
	local tones = { "#c98a4a", "#c38344", "#cf9152", "#c58747", "#cb8d4d", "#c08041" }
	for i = 0, 7 do
		part(f, "Plank", Vector3.new(d.X, d.Y, d.Z / 8 - 0.25), CFrame.new(0, -d.Y / 2, -d.Z / 2 + (i + 0.5) * d.Z / 8), tones[i % 6 + 1], nil, Enum.Material.WoodPlanks)
	end
	part(f, "Under", Vector3.new(d.X - 1, d.Y - 1, d.Z - 1), CFrame.new(0, -d.Y / 2 - 0.6, 0), "#8a5a2c")
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			part(f, "Leg", Vector3.new(14, 170, 14), CFrame.new(x * (d.X / 2 - 14), -88, z * (d.Z / 2 - 14)), "#8a5a2c", nil, Enum.Material.Wood)
		end
	end
	part(f, "Floor", Vector3.new(900, 4, 800), CFrame.new(0, -174, 0), "#7d5a3c", nil, Enum.Material.WoodPlanks)
	part(f, "Rug", Vector3.new(420, 1, 360), CFrame.new(0, -171.5, 40), "#d9573f", nil, Enum.Material.Fabric)
	-- стены
	part(f, "Back", Vector3.new(900, 560, 6), CFrame.new(0, 100, -240), "#f0c98f")
	part(f, "Left", Vector3.new(6, 560, 800), CFrame.new(-420, 100, 0), "#eabf82")
	part(f, "Right", Vector3.new(6, 560, 800), CFrame.new(420, 100, 0), "#eabf82")
	part(f, "Front", Vector3.new(900, 560, 6), CFrame.new(0, 100, 400), "#eabf82")
	part(f, "Skirting", Vector3.new(900, 22, 8), CFrame.new(0, -161, -238), "#fff6e6")
	-- окно с вечерним небом
	local win = Vector3.new(-190, 120, -236)
	part(f, "Sky", Vector3.new(170, 190, 1), CFrame.new(win), "#8fd0ee", nil, Enum.Material.Neon)
	for _, b in { { 0, 97, 190, 12 }, { 0, -97, 200, 14 }, { -91, 0, 12, 200 }, { 91, 0, 12, 200 }, { 0, 0, 8, 190 }, { 0, 20, 170, 8 } } do
		part(f, "Frame", Vector3.new(b[3], b[4], 8), CFrame.new(win + Vector3.new(b[1], b[2], 3)), "#fff6e6")
	end
	for i, h in { 70, 110, 54, 88, 130, 62 } do
		part(f, "House", Vector3.new(24, h, 1), CFrame.new(win + Vector3.new(-98 + i * 28, -95 + h / 2, 1.2)), if i % 2 == 0 then "#5a86b8" else "#6d98c6")
	end
	-- полка и плакаты
	part(f, "Shelf", Vector3.new(230, 8, 40), CFrame.new(190, 170, -220), "#a86b34", nil, Enum.Material.Wood)
	local x = 90
	for i, w in { 14, 18, 12, 20, 14, 16, 12, 22, 14 } do
		local h = 56 + (i * 37) % 26
		part(f, "ShelfBook", Vector3.new(w, h, 30), CFrame.new(x + w / 2, 174 + h / 2, -220) * CFrame.Angles(0, 0, rad(if i == 9 then -9 else 0)), ({ "#d9573f", "#3f9b8e", "#ffd23c", "#3f5fae", "#f4efe4" })[i % 5 + 1])
		x += w + 1
	end
	local poster = part(f, "Poster", Vector3.new(110, 80, 1), CFrame.new(60, 60, -236) * CFrame.Angles(0, 0, rad(-3)), "#ffd23c")
	write(poster, Enum.NormalId.Back, "IT WORKS\nON MY MACHINE", "У МЕНЯ\nРАБОТАЕТ", "#2d241d", 74, 6)
	local poster2 = part(f, "Poster", Vector3.new(90, 110, 1), CFrame.new(250, 58, -236) * CFrame.Angles(0, 0, rad(4)), "#2f8f86")
	write(poster2, Enum.NormalId.Back, "make it\nPRETTY,\nno bugs", "сделай\nКРАСИВО,\nбез багов", "#fffaf0", 72, 6)
	f.Parent = parent
end

function World.build()
	local map = Instance.new("Folder")
	map.Name = "Desk"
	room(map)
	decor(map)
	centre(map)
	for i = 1, Places.BASES do
		laptop(map, i)
	end
	map.Parent = workspace

	Lighting.ClockTime = 15.2
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.6
	Lighting.Ambient = hex("#8f7a66")
	Lighting.OutdoorAmbient = hex("#b79c80")
	Lighting.ColorShift_Top = hex("#ffe2b8")
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ShadowSoftness = 0.25
	local air = Instance.new("Atmosphere")
	air.Density = 0.18
	air.Color = hex("#f5d9ae")
	air.Decay = hex("#e9b872")
	air.Haze = 1
	air.Parent = Lighting
end

return World
