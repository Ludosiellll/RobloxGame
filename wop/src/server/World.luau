--!strict
-- Мир: крыша (Roof) и восемь баз, которые растут этажами. Сетки берёт со склада, ходить можно по невидимым плитам.
local Lighting = game:GetService("Lighting")

local Places = require("@game/ReplicatedStorage/Shared/Places")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Annex = require("./Annex")
local Roof = require("./Roof")
local Seat = require("./Seat")
local Stock = require("./Stock")

local World = {}
local rad, hex = math.rad, Color3.fromHex
local W, H, D = Places.FLOOR.X, Places.FLOOR.Y, Places.FLOOR.Z
local PAINT = { "teal", "rust", "navy", "teal", "navy", "rust", "teal", "rust" } -- у соседей разный цвет

type Site = { folder: Folder, floors: number, paint: string, levels: { Folder }, top: Folder?, sign: TextLabel?, sub: TextLabel?, main: TextLabel?, term: TextLabel?, key: string, annex: Folder?, rooms: string }
local sites: { [number]: Site } = {}
local root = Instance.new("Folder")
root.Name = "World"

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
-- Невидимая плита: по ней ходят и об неё ударяются.
local function solid(parent: Instance, name: string, size: Vector3, at: CFrame)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, 1
	p.Size, p.CFrame = size, at
	p.Parent = parent
end
World.solid = solid

local function lamp(parent: Instance, at: CFrame, color: string, power: number, range: number)
	local p = Instance.new("Part")
	p.Name = "Lamp"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size, p.CFrame = Vector3.one, at
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = hex(color), power, range, false
	l.Parent = p
	p.Parent = parent
end

local function text(on: BasePart, name: string, y: number, h: number, size: number, color: Color3): TextLabel
	local g = on:FindFirstChild("Gui") :: SurfaceGui?
	if not g then
		local n = Instance.new("SurfaceGui")
		n.Name, n.Face, n.SizingMode, n.PixelsPerStud = "Gui", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
		n.LightInfluence, n.Brightness, n.MaxDistance = 0, 1.6, 260
		n.Parent = on
		g = n
	end
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency, l.BorderSizePixel = 1, 0
	l.Position, l.Size = UDim2.fromScale(0.02, y), UDim2.fromScale(0.96, h)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	l.TextScaled, l.TextColor3 = true, color
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = size
	cap.Parent = l
	l.Parent = g
	return l
end

local SIDE = CFrame.Angles(0, rad(90), 0)
-- Один этаж. Начало координат — середина пола.
local function level(site: Site, plot: CFrame, n: number): Folder
	local f = folder(`Floor{n}`, site.folder)
	local at = plot * Places.floor(n)
	local wall = "b_wall_" .. site.paint
	local function put(name: string, cf: CFrame, more: any?)
		Stock.put(name, at * cf, f, more)
	end
	put("b_frame", CFrame.Angles(0, math.pi, 0))
	put("b_floor", CFrame.new(-6.5, 0, 0), { shadow = false })
	put("b_floor", CFrame.new(6.5, 0, 0) * CFrame.Angles(0, math.pi, 0), { shadow = false })
	for i = -1, 1 do
		put(wall, CFrame.new(i * W / 3, 0.4, D / 2 - 0.35) * CFrame.Angles(0, math.pi, 0))
		put("b_roof", CFrame.new(i * W / 3, H - 0.24, 0))
	end
	for i = -1, 1, 2 do
		put(wall, CFrame.new(-W / 2 + 0.35, 0.4, i * 4) * SIDE, { stretch = Vector3.new(8 / 8.667, 1, 1) })
	end
	put(wall, CFrame.new(W / 2 - 0.35, 0.4, -4) * SIDE:Inverse(), { stretch = Vector3.new(8 / 8.667, 1, 1) })
	put(wall, CFrame.new(W / 2 - 0.35, 0.4, if n == 1 then 4 else 1.8) * SIDE:Inverse(), { stretch = Vector3.new((if n == 1 then 8 else 3.6) / 8.667, 1, 1) })
	put("b_lamp", CFrame.new(0, H - 1.6, 1.5))
	lamp(f, at * CFrame.new(-4, H - 3.4, -0.5), "#ffd3a0", 4.4, 27)
	solid(f, "Slab", Vector3.new(W, 0.5, D), at * CFrame.new(0, -0.25, 0))
	solid(f, "Back", Vector3.new(W, H, 0.6), at * CFrame.new(0, H / 2, D / 2 - 0.3))
	solid(f, "Left", Vector3.new(0.6, H, D), at * CFrame.new(-W / 2 + 0.3, H / 2, 0))
	solid(f, "Right", Vector3.new(0.6, H, if n == 1 then D else 11.6), at * CFrame.new(W / 2 - 0.3, H / 2, if n == 1 then 0 else -2.2))
	if n == 1 then
		put("b_door_" .. site.paint, CFrame.new(-W / 2 - 0.45, 0, -D / 2 + 3.4) * SIDE:Inverse())
		put("b_door_" .. site.paint, CFrame.new(W / 2 + 2.3, 0, -D / 2 - 1.6) * CFrame.Angles(0, rad(-148), 0))
		put("desk", Places.desk(), { done = function(m: Model)
			local s = m:FindFirstChild("screen_main")
			if s and s:IsA("BasePart") then
				site.main, site.key = text(s, "Ai", 0.18, 0.64, 60, hex("#8fd8cf")), "" -- имя ИИ на главном мониторе
			end
		end })
		solid(f, "Desk", Vector3.new(2.7, 3.2, 8.9), at * Places.desk() * CFrame.new(0, 1.6, 0) * SIDE)
		put("noteboard", Places.spot("board"))
		put("terminal", Places.spot("terminal"), { done = function(m: Model)
			local s = m:FindFirstChild("screen_main")
			if s and s:IsA("BasePart") then
				site.term, site.key = text(s, "Floors", 0.2, 0.6, 60, hex("#ffcf5a")), "" -- какой этаж уже стоит
			end
		end })
		for _, name in { "chest", "cage" } do
			put(name, Places.spot(name))
		end
		solid(f, "Terminal", Vector3.new(3, 6, 2.2), at * Places.spot("terminal") * CFrame.new(0, 3, 0))
		solid(f, "Cage", Vector3.new(4.4, 6.4, 4.4), at * Places.spot("cage") * CFrame.new(0, 3.2, 0))
		solid(f, "Chest", Vector3.new(3.3, 2.4, 2.2), at * Places.spot("chest") * CFrame.new(0, 1.2, 0))
		lamp(f, at * Places.desk() * CFrame.new(2.6, 4.6, 0.6), "#ffb765", 2.4, 13)
	else
		put("b_balcony", CFrame.identity)
		solid(f, "Balcony", Vector3.new(30.4, 0.5, 2.6), at * CFrame.new(2.2, -0.25, -9.3))
		solid(f, "Rail", Vector3.new(30.4, 3.3, 0.3), at * CFrame.new(2.2, 1.65, -10.5))
	end
	return f
end

-- Марш с этажа n на n + 1.
local function stairs(f: Folder, plot: CFrame, n: number)
	local at = plot * Places.floor(n)
	Stock.put("b_stairs", at, f)
	local run, rise = 11.5, H
	local long = math.sqrt(run * run + rise * rise)
	solid(f, "Ramp", Vector3.new(3.7, 0.5, long + 0.4), at * CFrame.new(15.3, rise / 2 - 0.33, -8 + run / 2) * CFrame.Angles(-math.atan2(rise, run), 0, 0))
	solid(f, "Landing", Vector3.new(4.4, 0.5, 4.4), at * CFrame.new(15, rise - 0.25, 5.6))
	solid(f, "LandingBack", Vector3.new(4.4, 3.4, 0.3), at * CFrame.new(15, rise + 1.7, 7.7))
	solid(f, "StairRail", Vector3.new(0.3, 3.4, 4.2), at * CFrame.new(17.2, rise + 1.7, 5.6))
	solid(f, "StairSide", Vector3.new(0.3, 3.6, long), at * CFrame.new(17.2, rise / 2 + 1.8, -8 + run / 2) * CFrame.Angles(-math.atan2(rise, run), 0, 0))
end

local function top(site: Site, plot: CFrame)
	if site.top then
		site.top:SetAttribute("Gone", true)
		site.top:Destroy()
	end
	local f = folder("Top", site.folder)
	site.top = f
	local at = plot * CFrame.new(0, site.floors * H, 0)
	solid(f, "Cap", Vector3.new(W, 0.4, D), at * CFrame.new(0, -0.1, 0))
	Stock.put("b_sign", at * CFrame.new(-1, 0.1, -D / 2 + 0.5) * CFrame.Angles(0, math.pi, 0), f, { done = function(m: Model)
		local s = m:FindFirstChild("screen_name")
		if s and s:IsA("BasePart") then
			site.sign, site.sub = text(s, "Nick", 0.02, 0.66, 52, hex("#ffe7bf")), text(s, "Gen", 0.68, 0.3, 24, hex("#8fd8cf"))
			site.key = ""
		end
	end })
	Stock.put("antenna", at * CFrame.new(-9, 0, 4) * CFrame.Angles(0, rad(40), 0), f, { scale = 0.55 })
	Stock.put("duct", at * CFrame.new(6, 0, 4.4), f, { scale = 0.7 })
end

-- Привести базу к нужной высоте и цвету.
local function shape(i: number, floors: number, paint: string)
	local plot = Places.plot(i)
	local s = sites[i] :: any
	if s and s.paint ~= paint then
		s.folder:SetAttribute("Gone", true)
		for _, f in s.levels do
			f:SetAttribute("Gone", true)
		end
		s.folder:Destroy()
		s = nil
	end
	if not s then
		local new: Site = { folder = folder(`Base{i}`, root), floors = 0, paint = paint, levels = {}, top = nil, sign = nil, sub = nil, main = nil, term = nil, key = "", annex = nil, rooms = "" }
		s = new
		sites[i] = new
	end
	if s.floors == floors then
		return
	end
	for n = s.floors, floors + 1, -1 do
		s.levels[n]:SetAttribute("Gone", true)
		s.levels[n]:Destroy()
		s.levels[n] = nil
	end
	for n = s.floors + 1, floors do
		s.levels[n] = level(s, plot, n)
		if n > 1 then
			stairs(s.levels[n], plot, n - 1)
		end
	end
	s.floors = floors
	top(s, plot)
end
World.shape = shape

-- Пристройки и свой ринг: перестроить, если что-то купили, открылась веха или вырос этаж.
local function annex(i: number, v: any)
	local s = sites[i]
	local have: { [string]: boolean } = if v and v.rooms then table.clone(v.rooms) else {}
	local ai = v and v.ai and Factions[v.ai]
	local color = if ai then ai.color else "#ffcf4a"
	have.ring = if v and v.marks and v.marks.ring then true else nil :: any
	local list = { tostring(s.floors) }
	for key in have do
		table.insert(list, key)
	end
	table.sort(list)
	if have.ring then
		table.insert(list, `{v.nick} {color}`)
	end
	local key = if #list > 1 then table.concat(list, "|") else ""
	if s.rooms == key then
		return
	end
	s.rooms = key
	if s.annex then
		s.annex:SetAttribute("Gone", true)
		s.annex:Destroy()
		s.annex = nil
	end
	if key ~= "" then
		local f = folder("Annex", s.folder)
		s.annex = f
		Annex.build(f, Places.plot(i), s.floors, have, s.paint, { solid = solid, lamp = lamp, stairs = stairs, text = text, nick = if v then v.nick else "", color = color })
	end
end

function World.start()
	Stock.load()
	root.Parent = workspace
	Roof.build(folder("Yard", root), solid, lamp, text)
	for i = 1, Places.PLOTS do
		shape(i, 1, PAINT[i])
	end
	Lighting.ClockTime = 17.7
end

-- Раз в секунду: кто сел, чей этаж вырос, что на вывеске.
function World.step()
	for i = 1, Places.PLOTS do
		local seat = Seat.at(i)
		local v = seat and seat.sent
		shape(i, if v then math.clamp(v.floors, 1, Places.FLOORS) else 1, if v and v.looks.base == "gold" then "gold" else PAINT[i])
		annex(i, v)
		local s = sites[i]
		local key = if v then `{v.nick}|{v.gen}|{v.ai}|{v.looks.name}|{v.floors}` else "free"
		if s.sign and s.sub and s.key ~= key then
			s.key = key
			s.sign.Text = if v then v.nick else ">_"
			s.sign.TextColor3 = if v and v.looks.name == "gold" then hex("#ffcf4a") else hex("#ffe7bf")
			local f = v and v.ai and Factions[v.ai]
			s.sub.Text = if v then `{if f then f.name else "???"}  GEN {v.gen}` else ""
			s.sub.TextColor3 = if f then hex(f.color) else hex("#8fd8cf")
			if s.term then
				s.term.Text = `LV {s.floors}`
			end
			if s.main then
				s.main.Text, s.main.TextColor3 = if f then f.name else ">_", s.sub.TextColor3
			end
		end
	end
end

return World
