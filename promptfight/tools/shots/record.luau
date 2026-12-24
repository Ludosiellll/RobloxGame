--!strict
-- Снимки игры без Roblox: проходит игру на поддельном движке и пишет всё видимое клиенту в <папка>/<имя>.json. Рисует draw.mjs.
--   lune run promptfight/tools/shots/record.luau <папка> <сцена> [view=1280x720] [touch] [en]
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any

local Gui = require("../../../roblox/tests/engine/Gui") :: any
local Physics = require("../../../roblox/tests/engine/Physics") :: any
local Stage = require("../../tests/Stage") :: any
local prop = Physics.prop

local out, scene = process.args[1], process.args[2]
local options: { [string]: string } = {}
for i = 3, #process.args do
	local k, v = process.args[i]:match("^(%w+)=?(.*)$")
	options[k :: string] = v :: string
end
fs.writeDir(out)
local vw, vh = (options.view or "1280x720"):match("^(%d+)x(%d+)$")
local Vector2 = (require("../../../roblox/tests/engine/Data") :: any).v2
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

local walkGui: (d: any) -> any
local surfaces: { any } = {}
local function partsOf(top: any): { any }
	local list = {}
	local function walk(d: any)
		for _, c in d.children do
			if c.desc.isa.BasePart then
				local seen = (1 - prop(c, "Transparency")) * (1 - prop(c, "LocalTransparencyModifier"))
				local size = prop(c, "Size")
				if seen > 0.02 then
					local shape = if c.desc.name == "Part" then prop(c, "Shape").Name else c.desc.name
					local s = { size.X, size.Y, size.Z }
					for _, m in c.children do
						if m.desc.name == "SpecialMesh" then
							local kind = prop(m, "MeshType").Name
							if kind == "FileMesh" then
								local k, cone = prop(m, "Scale"), tostring(prop(m, "MeshId")):find("1033714") ~= nil
								shape = if cone then "Cone" else "Ring"
								s = if cone then { k.X * 2.009, k.Y * 0.75, k.Z * 2.009 } else { k.X * 1.16, k.Y * 1.16, k.Z * 0.16 }
							else
								shape = if kind == "Sphere" then "Ball" else kind
							end
						elseif m.desc.name == "CylinderMesh" then
							local k = prop(m, "Scale")
							shape, s = "Tube", { size.X * k.X, size.Y * k.Y, size.Z * k.Z }
						end
					end
					table.insert(list, { k = shape, s = s, c = frame(c.proxy.CFrame), rgb = color(prop(c, "Color")), a = short(seen), m = prop(c, "Material").Name })
				end
			end
			walk(c)
		end
	end
	walk(top)
	return list
end

walkGui = function(d: any): any
	if not d.desc.isa.GuiObject or not prop(d, "Visible") then
		return nil
	end
	local r = Gui.rectOf(d)
	local node: any = { name = d.name, x = r.x, y = r.y, w = r.w, h = r.h, z = prop(d, "ZIndex"), clip = prop(d, "ClipsDescendants"), back = color(prop(d, "BackgroundColor3")), alpha = 1 - prop(d, "BackgroundTransparency"), children = {} }
	local isa = d.desc.isa
	if isa.TextLabel or isa.TextButton or isa.TextBox then
		local empty = isa.TextBox and prop(d, "Text") == ""
		node.text = if empty then prop(d, "PlaceholderText") else prop(d, "Text")
		node.size = prop(d, "TextSize") * r.scale
		node.color, node.ink = color(prop(d, if empty then "PlaceholderColor3" else "TextColor3")), 1 - prop(d, "TextTransparency")
		node.across, node.down, node.wrap, node.line = prop(d, "TextXAlignment").Name, prop(d, "TextYAlignment").Name, prop(d, "TextWrapped"), prop(d, "LineHeight")
		node.cut = prop(d, "TextTruncate").Name ~= "None"
		node.bold = prop(d, "FontFace").Weight.Value >= 700
	end
	if d.desc.name == "ViewportFrame" then
		local cam = d.proxy.CurrentCamera
		if cam then
			node.view = { cam = frame(cam.CFrame), fov = cam.FieldOfView, parts = partsOf(d) }
		end
	end
	for _, c in d.children do
		local n = c.desc.name
		if n == "UICorner" then
			local v = prop(c, "CornerRadius")
			node.round = v.Offset * r.scale + v.Scale * math.min(r.w, r.h)
		elseif n == "UIStroke" then
			node.stroke = { color = color(prop(c, "Color")), thick = prop(c, "Thickness") * r.scale, alpha = 1 - prop(c, "Transparency"), border = prop(c, "ApplyStrokeMode").Name == "Border" or not node.text }
		elseif n == "UIPadding" then
			node.pad = { prop(c, "PaddingLeft").Offset * r.scale, prop(c, "PaddingRight").Offset * r.scale }
		else
			local x = walkGui(c)
			if x then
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
	surfaces = {}
	local boards, lamps = {}, {}
	local function walk(d: any)
		for _, x in d.children do
			if x.desc.name == "SurfaceGui" and prop(x, "Enabled") then
				local on = if x.proxy.Adornee then x.proxy.Adornee else x.proxy.Parent
				local r = Gui.rectOf(x)
				table.insert(surfaces, { c = frame(on.CFrame), s = { on.Size.X, on.Size.Y, on.Size.Z }, face = prop(x, "Face").Name, w = r.w, h = r.h, far = prop(x, "MaxDistance"), nodes = layer(x) })
			elseif x.desc.name == "BillboardGui" and prop(x, "Enabled") then
				local on = if x.proxy.Adornee then x.proxy.Adornee else x.proxy.Parent
				local p = if on:IsA("Attachment") then on.WorldPosition else on.Position
				p += x.proxy.StudsOffsetWorldSpace
				local r = Gui.rectOf(x)
				local so = prop(x, "SizeOffset")
				table.insert(boards, { p = { p.X, p.Y, p.Z }, w = r.w, h = r.h, off = { so.X, so.Y }, far = prop(x, "MaxDistance"), top = prop(x, "AlwaysOnTop"), nodes = layer(x) })
			end
			if x.desc.name == "PointLight" and prop(x, "Enabled") then
				local p = x.proxy.Parent.Position
				table.insert(lamps, { p = { p.X, p.Y, p.Z }, rgb = color(prop(x, "Color")), k = prop(x, "Brightness"), r = prop(x, "Range") })
			end
			walk(x)
		end
	end
	walk(world.workspace)
	local guis = {}
	for _, g in world.playerGui.children do
		if g.desc.name == "ScreenGui" and prop(g, "Enabled") then
			for _, n in layer(g) do
				table.insert(guis, n)
			end
		end
	end
	local shot = { view = { c.viewport.X, c.viewport.Y }, cam = frame(cam.CFrame), fov = cam.FieldOfView, parts = partsOf(world.workspace), surfaces = surfaces, boards = boards, lamps = lamps, gui = guis }
	fs.writeFile(`{out}/{name}.json`, serde.encode("json", shot))
	print(`{name}: деталей {#shot.parts}, надписей {#surfaces + #boards}`)
end

local e = Stage.new({ published = true, owns = {} })
local count = 0
local function join(name: string, more: any?): any
	count += 1
	local o: any = { name = name, locale = if options.en then "en-us" else "ru-ru", touch = options.touch ~= nil, viewport = Vector2(tonumber(vw), tonumber(vh)) }
	for k, v in more or {} do
		o[k] = v
	end
	return e:join(o)
end
local function wait(c: any, name: string, seconds: number?): boolean
	return e:run(seconds or 100, function()
		return Stage.button(c, name) ~= nil
	end)
end
local function press(c: any, name: string)
	local b = Stage.button(c, name)
	if not b then
		local seen = {}
		for _, d in c:find(function(d: any) return d.desc.isa.TextButton or d.desc.isa.TextLabel end) do
			table.insert(seen, `{d.name}:{d.props.Text}`)
		end
		print(table.concat(seen, " | ")); error(`нет кнопки {name}`)
	end
	c:click(b)
end
local function write(c: any, text: string)
	c:type(Stage.button(c, "prompt"), text)
	press(c, "send")
end
local function enter(name: string, ai: string, more: any?): any
	local c = join(name, more)
	wait(c, "pick-" .. ai, 10)
	press(c, "pick-" .. ai)
	wait(c, "prompt", 5)
	return c
end
-- сохранение посреди игры: чтобы не проходить её целиком
local RICH = { ai = "gpd", coins = 1240, up = { context = 3, size = 3, training = 2, gpu = 3 }, version = 2, rung = 4, fights = 17, wins = 12, cups = 64, album = {
	{ p = "огненный дракон", n = 5, w = 4 }, { p = "кот рыцарь", n = 3, w = 2 }, { p = "робот с лазером", n = 2, w = 1 }, { p = "гигантская пицца", n = 1, w = 1 }, { p = "акула пират", n = 4, w = 2 }, { p = "ледяной единорог", n = 1, w = 0 }, { p = "торнадо из уток", n = 1, w = 1 }, { p = "тостер ниндзя", n = 2, w = 1 },
} }
local function rich(id: number, more: any?)
	e.stores["PromptFight_v1"] = e.stores["PromptFight_v1"] or {}
	local data = table.clone(RICH) :: any
	for k, v in more or {} do
		data[k] = v
	end
	local _, store = next(e.stores)
	for _, s in e.stores do
		s[`p{id}`] = { at = 0, data = data }
	end
	local _ = store
end

local SCENES: { [string]: () -> () } = {
	pick = function()
		local c = join("Den")
		wait(c, "pick-gpd", 10)
		e:run(2.5)
		shoot(c, "pick")
	end,
	first = function()
		local c = enter("Den", "claw")
		e:run(2.5)
		c:type(Stage.button(c, "prompt"), "огненный дракон с мечом")
		e:run(0.4)
		shoot(c, "first")
	end,
	fight = function()
		rich(1)
		local c = join("Den", { id = 1 })
		wait(c, "send", 10)
		e:run(1)
		write(c, options.prompt or "ледяной рыцарь с мечом и щитом")
		wait(c, "patch-1", 10)
		e:run(1.1)
		shoot(c, "form")
		e:run(5)
		for i = 1, 6 do
			e:run(1.3)
			shoot(c, "fight" .. i)
		end
		wait(c, "lab", 90)
		e:run(0.5)
		shoot(c, "result")
	end,
	lab = function()
		rich(1)
		local c = join("Den", { id = 1 })
		wait(c, "send", 10)
		e:run(3)
		shoot(c, "lab")
		press(c, "album")
		e:run(1)
		shoot(c, "album")
		press(c, "back")
		press(c, "shop")
		e:run(0.5)
		shoot(c, "shop")
		press(c, "tab-skin")
		e:run(0.5)
		shoot(c, "skins")
		press(c, "back")
		e:run(0.5)
		press(c, "work")
		e:run(9.5)
		shoot(c, "work")
	end,
	walk = function()
		for i = 2, 6 do
			rich(i, { ai = if i % 2 == 0 then "claw" else "gpd", up = { context = i % 5, size = (i * 2) % 5, training = i % 4, gpu = i % 5 }, cups = i * 13, board = ({ "own", "dark", "berry", "forest", "sea" })[i % 5 + 1], version = i % 4 + 1 })
			join(({ "", "Ann", "Bob", "Kira", "Max", "Lev" })[i], { id = i })
		end
		rich(1)
		local c = join("Den", { id = 1 })
		wait(c, "send", 10)
		e:run(1)
		local list = e.clients
		write(list[1], "гигантская пицца")
		write(list[2], "злой кот")
		press(list[3], "queue")
		press(list[4], "queue")
		press(c, "walk")
		e:run(2)
		write(list[3], "огненный дракон")
		write(list[4], "робот с лазером")
		c.world.workspace.proxy.CurrentCamera.CameraType = Stage.Enum.CameraType.Scriptable
		local CF = (require("../../../roblox/tests/engine/Data") :: any).CFrame
		local V = (require("../../../roblox/tests/engine/Data") :: any).Vector3
		local function look(a: any, b: any, name: string)
			c.world.workspace.proxy.CurrentCamera.CFrame = CF.lookAt(a, b)
			c.world.workspace.proxy.CurrentCamera.FieldOfView = 70
			e:run(0.1)
			c.world.workspace.proxy.CurrentCamera.CFrame = CF.lookAt(a, b)
			shoot(c, name)
		end
		e:run(9)
		look(V.new(0, 90, 190), V.new(0, 0, 0), "desk")
		look(V.new(30, 20, 62), V.new(0, 12, 0), "stage")
		look(V.new(-20, 12, 60), V.new(-60, 14, 100), "bases")
	end,
}
SCENES[scene]()
if #e.errors > 0 then
	print(Stage.errors(e))
end
