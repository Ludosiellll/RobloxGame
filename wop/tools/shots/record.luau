--!strict
-- Снимки экрана без Roblox: играет настоящие клиент и сервер на поддельном движке и пишет всё видимое в <папка>/<имя>.json. Рисует draw.mjs.
--   lune run tools/shots/record.luau <папка> <сцена> [view=844x390] [touch] [en] [ai=claw]
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any

local Data = require("../../../roblox/tests/engine/Data") :: any
local Gui = require("../../../roblox/tests/engine/Gui") :: any
local Physics = require("../../../roblox/tests/engine/Physics") :: any
local Scenes = require("./scenes") :: any
local Stage = require("../../tests/Stage") :: any
local prop = Physics.prop

local out, scene = process.args[1], process.args[2]
local options: { [string]: string } = {}
for i = 3, #process.args do
	local k, v = process.args[i]:match("^(%w+)=?(.*)$")
	options[k :: string] = v :: string
end
fs.writeDir(out)

local function short(n: number): number
	return math.round(n * 1000) / 1000
end
local function color(c: any): { number }
	return { short(c.R), short(c.G), short(c.B) }
end
local function frame(cf: any): { number }
	local c = { cf:GetComponents() }
	for i, v in c do
		c[i] = math.round(v * 1e4) / 1e4
	end
	return c
end

local function partsOf(top: any): { any }
	local list = {}
	local function walk(d: any)
		for _, c in d.children do
			if c.desc.isa.BasePart then
				local seen = (1 - prop(c, "Transparency")) * (1 - prop(c, "LocalTransparencyModifier"))
				if seen > 0.02 then
					local size = prop(c, "Size")
					local shape = if c.desc.name == "Part" then prop(c, "Shape").Name else c.desc.name
					table.insert(list, { k = shape, s = { size.X, size.Y, size.Z }, c = frame(c.proxy.CFrame), rgb = color(prop(c, "Color")), a = short(seen), m = prop(c, "Material").Name, glb = c.proxy:GetAttribute("Glb") or if d.name == "Puppet" then c.name .. "/main" else nil, flat = if d.proxy:GetAttribute("Plan") then true else nil, mesh = if c.desc.name == "MeshPart" then prop(c, "MeshId") else nil })
				end
			end
			walk(c)
		end
	end
	walk(top)
	return list
end

local FONTS = { Montserrat = "m", RobotoMono = "r", AmaticSC = "h", PermanentMarker = "k", SourceSansPro = "s", Oswald = "o" }
local SHEETS: { [string]: string } = {} -- номер картинки → лист из Style
for name, id in fs.readFile("src/client/Style.luau"):match("Style%.sheet = (%b{})"):gmatch('(%w+) = "([^"]+)"') do
	SHEETS[id] = name
end
local function move(node: any, dx: number, dy: number)
	node.x -= dx
	node.y -= dy
	for _, c in node.children do
		move(c, dx, dy)
	end
end
local function walkGui(d: any): any
	if not d.desc.isa.GuiObject or not prop(d, "Visible") then
		return nil
	end
	local r = Gui.rectOf(d)
	local node: any = { name = d.name, x = r.x, y = r.y, w = r.w, h = r.h, z = prop(d, "ZIndex"), clip = prop(d, "ClipsDescendants"), back = color(prop(d, "BackgroundColor3")), alpha = 1 - prop(d, "BackgroundTransparency"), turn = prop(d, "Rotation"), children = {} }
	local isa = d.desc.isa
	if isa.TextLabel or isa.TextButton or isa.TextBox then
		local empty = isa.TextBox and prop(d, "Text") == ""
		node.text = if empty then prop(d, "PlaceholderText") else prop(d, "Text")
		node.size = prop(d, "TextSize") * r.scale
		node.color, node.ink = color(prop(d, if empty then "PlaceholderColor3" else "TextColor3")), 1 - prop(d, "TextTransparency")
		node.across, node.down, node.wrap = prop(d, "TextXAlignment").Name, prop(d, "TextYAlignment").Name, prop(d, "TextWrapped")
		node.cut = prop(d, "TextTruncate").Name ~= "None"
		local face = prop(d, "FontFace")
		node.font, node.weight = FONTS[(tostring(face.Family):match("(%w+)%.json") or "") :: string] or "m", face.Weight.Value
		node.focus = isa.TextBox and d.proxy:IsFocused()
	elseif isa.ImageLabel and d.name:sub(1, 6) == "cover-" then -- миниатюра Roblox: показываем ту же картинку из store/img
		node.cover = d.name:sub(7)
	elseif isa.ImageLabel then
		local at, size = prop(d, "ImageRectOffset"), prop(d, "ImageRectSize")
		node.img = { art = d.name:sub(1, 4) == "art-", x = at.X, y = at.Y, s = size.X, t = size.Y, sheet = SHEETS[prop(d, "Image")], rgb = color(prop(d, "ImageColor3")), a = 1 - prop(d, "ImageTransparency") }
		if prop(d, "ScaleType").Name == "Slice" then
			local m = prop(d, "SliceCenter")
			node.img.slice = { m.Min.Y, size.X - m.Max.X, size.Y - m.Max.Y, m.Min.X, prop(d, "SliceScale") * r.scale }
		end
	elseif d.desc.name == "ViewportFrame" then
		local cam = d.proxy.CurrentCamera
		if cam then
			node.view = { cam = frame(cam.CFrame), fov = cam.FieldOfView, parts = partsOf(d), ambient = color(prop(d, "Ambient")), light = color(prop(d, "LightColor")) }
		end
	end
	for _, c in d.children do
		local n = c.desc.name
		if n == "UICorner" then
			local v = prop(c, "CornerRadius")
			node.round = v.Offset * r.scale + v.Scale * math.min(r.w, r.h)
		elseif n == "UIStroke" then
			node.stroke = { color = color(prop(c, "Color")), thick = prop(c, "Thickness") * r.scale, alpha = 1 - prop(c, "Transparency"), border = not node.text }
		else
			local x = walkGui(c)
			if x then
				if isa.ScrollingFrame then
					local by = prop(d, "CanvasPosition") -- движок проверок прокрутку не вычитает
					move(x, by.X * r.scale, by.Y * r.scale)
				end
				table.insert(node.children, x)
			end
		end
	end
	return node
end
local function layer(g: any): { any }
	local list = {}
	for _, c in g.children do
		local x = walkGui(c)
		if x then
			table.insert(list, x)
		end
	end
	return list
end

local function shoot(c: any, name: string)
	local world = c.world
	local cam = world.workspace.proxy.CurrentCamera
	local boards, lamps = {}, {}
	local function walk(d: any)
		for _, x in d.children do
			if x.desc.name == "BillboardGui" and prop(x, "Enabled") then
				local on = x.proxy.Adornee or x.proxy.Parent
				if on and on:IsA("BasePart") then
					local p = on.Position + x.proxy.StudsOffsetWorldSpace
					local r = Gui.rectOf(x)
					local off = prop(x, "SizeOffset")
					table.insert(boards, { p = { p.X, p.Y, p.Z }, ox = off.X, oy = off.Y, w = r.w, h = r.h, x = r.x, y = r.y, nodes = layer(x) })
				end
			elseif x.desc.name == "PointLight" and prop(x, "Enabled") then
				local p = x.proxy.Parent.Position
				table.insert(lamps, { p = { p.X, p.Y, p.Z }, rgb = color(prop(x, "Color")), k = prop(x, "Brightness"), r = prop(x, "Range") })
			end
			walk(x)
		end
	end
	walk(world.workspace)
	local layers = {}
	for _, g in world.playerGui.children do
		if g.desc.name == "ScreenGui" and prop(g, "Enabled") then
			table.insert(layers, { order = prop(g, "DisplayOrder"), nodes = layer(g) })
		elseif g.desc.name == "BillboardGui" and prop(g, "Enabled") and g.proxy.Adornee then
			local p = g.proxy.Adornee.Position + g.proxy.StudsOffsetWorldSpace
			local r = Gui.rectOf(g)
			local off = prop(g, "SizeOffset")
					table.insert(boards, { p = { p.X, p.Y, p.Z }, ox = off.X, oy = off.Y, w = r.w, h = r.h, x = r.x, y = r.y, nodes = layer(g) })
		end
	end
	table.sort(layers, function(a: any, b: any): boolean
		return a.order < b.order
	end)
	local shot = { view = { c.viewport.X, c.viewport.Y }, cam = frame(cam.CFrame), fov = cam.FieldOfView, parts = partsOf(world.workspace), boards = boards, lamps = lamps, layers = layers, touch = options.touch ~= nil }
	fs.writeFile(`{out}/{name}.json`, serde.encode("json", shot))
	print(`{name}: деталей {#shot.parts}`)
end

local w, h = (options.view or "844x390"):match("^(%d+)x(%d+)$")
local ok, err = xpcall(Scenes, debug.traceback, scene, { shoot = shoot, options = options, view = Data.v2(tonumber(w), tonumber(h)), Data = Data, Stage = Stage })
if not ok then
	print(err)
end
