--!strict
-- Снимки интерфейса без Roblox: крошечный поддельный GUI, настоящий код из src/client, на выходе HTML.
--   lune run roblox/tools/hudshot.luau <папка> [сцена]   затем   node roblox/tools/hudshot.mjs <папка>
-- Каждое свойство сверяется с $ROBLOX_TOOLS/api.json: опечатка или закрытое свойство — ошибка.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local tools = assert(process.env.ROBLOX_TOOLS, "ROBLOX_TOOLS")
local here = (debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tools/hudshot%.?l?u?a?u?$", "")
if here == "" then
	here = "./"
end
local out = assert(process.args[1], "нужна папка для снимков")
local only = process.args[2]
fs.writeDir(out)

-- ---------- классы из описания API
type Member = { kind: string, writable: boolean }
local classes: { [string]: { super: string, members: { [string]: Member } } } = {}
for _, c in (serde.decode("json", fs.readFile(tools .. "/api.json")) :: any).Classes do
	local members: { [string]: Member } = {}
	for _, m in c.Members do
		local lock = if type(m.Security) == "table" then m.Security.Write else m.Security
		local readOnly = m.Tags and table.find(m.Tags, "ReadOnly") ~= nil
		members[m.Name] = { kind = m.MemberType, writable = lock == "None" and not readOnly }
	end
	classes[c.Name] = { super = c.Superclass, members = members }
end
local function member(class: string, name: string): Member?
	local c = classes[class]
	while c do
		if c.members[name] then
			return c.members[name]
		end
		c = classes[c.super]
	end
	return nil
end
local function isA(class: string, base: string): boolean
	while class ~= base do
		local c = classes[class]
		if not c then
			return false
		end
		class = c.super
	end
	return true
end

-- ---------- поддельные объекты
local function signal(): any
	local list: { any } = {}
	local s = {}
	function s:Connect(fn)
		table.insert(list, fn)
		return {
			Disconnect = function()
				local at = table.find(list, fn)
				if at then
					table.remove(list, at)
				end
			end,
		}
	end
	s.Once = s.Connect
	function s:Fire(...)
		for _, fn in table.clone(list) do
			fn(...)
		end
	end
	return s
end

local screen = { w = 844, h = 390, top = 58, side = 0 }
local defaults: { [string]: any } = {
	Name = "", Visible = true, ZIndex = 1, BackgroundTransparency = 0, Rotation = 0, Text = "", Enabled = true,
	AnchorPoint = roblox.Vector2.zero, Position = roblox.UDim2.new(), Size = roblox.UDim2.new(), DisplayOrder = 0,
	BackgroundColor3 = roblox.Color3.new(0.6, 0.6, 0.6), TextColor3 = roblox.Color3.new(), ImageTransparency = 0,
	TextXAlignment = roblox.Enum.TextXAlignment.Center, TextYAlignment = roblox.Enum.TextYAlignment.Center,
	ScreenInsets = roblox.Enum.ScreenInsets.CoreUISafeInsets, TextWrapped = false, LineHeight = 1,
}
local methods: { [string]: any } = {}
local raw = setmetatable({}, { __mode = "k" }) :: any
local instances = 0

local function rect(self: any): (number, number, number, number)
	local r = raw[self]
	if r.class == "ScreenGui" then
		if r.props.ScreenInsets == roblox.Enum.ScreenInsets.None then
			return 0, 0, screen.w, screen.h
		end
		return screen.side, screen.top, screen.w - screen.side * 2, screen.h - screen.top
	end
	if not r.parent then
		return 0, 0, 0, 0
	end
	local px, py, pw, ph = rect(r.parent)
	local size, at, anchor = self.Size, self.Position, self.AnchorPoint
	local w, h = size.X.Scale * pw + size.X.Offset, size.Y.Scale * ph + size.Y.Offset
	return px + at.X.Scale * pw + at.X.Offset - anchor.X * w, py + at.Y.Scale * ph + at.Y.Offset - anchor.Y * h, w, h
end

local meta = {}
function meta.__index(self: any, key: string): any
	local r = raw[self]
	if key == "ClassName" then
		return r.class
	elseif key == "Parent" then
		return r.parent
	elseif methods[key] then
		return methods[key]
	elseif key == "AbsoluteSize" then
		local _, _, w, h = rect(self)
		return roblox.Vector2.new(w, h)
	elseif key == "AbsolutePosition" then
		local x, y = rect(self)
		return roblox.Vector2.new(x, y)
	end
	local m = member(r.class, key)
	if not m then
		error(`{r.class}.{key} нет в API`, 2)
	end
	if m.kind == "Event" then
		r.events[key] = r.events[key] or signal()
		return r.events[key]
	end
	local v = r.props[key]
	return if v == nil then defaults[key] else v
end
function meta.__newindex(self: any, key: string, value: any)
	local r = raw[self]
	if key == "Parent" then
		if r.parent then
			table.remove(raw[r.parent].children, table.find(raw[r.parent].children, self) :: number)
		end
		r.parent = value
		if value then
			table.insert(raw[value].children, self)
		end
		return
	end
	local m = member(r.class, key)
	if not m or m.kind ~= "Property" or not m.writable then
		error(`{r.class}.{key}: такого свойства нет или его нельзя менять из скрипта`, 2)
	end
	r.props[key] = value
end

local function new(class: string): any
	assert(classes[class], class)
	local self = setmetatable({}, meta)
	raw[self] = { class = class, props = {}, children = {}, events = {}, parent = nil }
	instances += 1
	return self
end
function methods.IsA(self, base)
	return isA(raw[self].class, base)
end
function methods.GetChildren(self)
	return table.clone(raw[self].children)
end
function methods.FindFirstChild(self, name)
	for _, c in raw[self].children do
		if c.Name == name then
			return c
		end
	end
	return nil
end
methods.WaitForChild = methods.FindFirstChild
function methods.FindFirstChildOfClass(self, class)
	for _, c in raw[self].children do
		if raw[c].class == class then
			return c
		end
	end
	return nil
end
function methods.Destroy(self)
	for _, c in methods.GetChildren(self) do
		methods.Destroy(c)
	end
	self.Destroying:Fire()
	self.Parent = nil
end
function methods.GetPropertyChangedSignal(self, name)
	local key = "changed:" .. name
	raw[self].events[key] = raw[self].events[key] or signal()
	return raw[self].events[key]
end
function methods.SetControlPoints(self, points)
	assert(#points <= 50, `у Path2D слишком много точек: {#points}`)
	assert(#points >= 2, "у Path2D меньше двух точек")
	raw[self].points = points
end

-- ---------- службы и глобальные
local clock = 1000
local services: { [string]: any } = {}
local function service(name: string): any
	if services[name] then
		return services[name]
	end
	local s: any = { ClassName = name }
	services[name] = s
	return s
end
local player = new("Player")
local playerGui = new("PlayerGui")
playerGui.Name = "PlayerGui"
playerGui.Parent = player
local input: any = service("UserInputService")
input.PreferredInput = roblox.Enum.PreferredInput.Touch
input.TouchEnabled = true
for _, e in { "InputBegan", "InputEnded", "JumpRequest", "WindowFocusReleased" } do
	input[e] = signal()
end
function input:GetPropertyChangedSignal()
	return signal()
end
service("TextService").GetFamilyInfoAsync = function()
	return {}
end
local starterGui = service("StarterGui")
starterGui.SetCoreGuiEnabled = function() end
starterGui.SetCore = function() end
service("LocalizationService").RobloxLocaleId = "ru-ru"
service("GuiService").ReducedMotionEnabled = false
service("GuiService").GetGuiInset = function()
	return roblox.Vector2.new(0, screen.top), roblox.Vector2.zero
end

local camera: any = {
	ViewportSize = roblox.Vector2.new(844, 390),
	CFrame = roblox.CFrame.new(0, 9, 13) * roblox.CFrame.Angles(math.rad(-20), 0, 0),
	FieldOfView = 70,
}
function camera:WorldToViewportPoint(p)
	local o = camera.CFrame:PointToObjectSpace(p)
	local tall = math.tan(math.rad(camera.FieldOfView) / 2) * -o.Z
	return roblox.Vector3.new(
		(0.5 + o.X / tall * screen.h / screen.w / 2) * screen.w,
		(0.5 - o.Y / tall / 2) * screen.h,
		-o.Z
	), o.Z < 0
end
local world: any = {
	CurrentCamera = camera,
	GetServerTimeNow = function()
		return clock
	end,
	FindFirstChild = function()
		return nil
	end,
}

services.Workspace = world

local env: { [string]: any } = {
	game = {
		GetService = function(_, name)
			return service(name)
		end,
	},
	workspace = world,
	Instance = {
		new = function(class, parent)
			local i = new(class)
			if parent then
				i.Parent = parent
			end
			return i
		end,
	},
	Path2DControlPoint = {
		new = function(position, left, right)
			return { Position = position, LeftTangent = left, RightTangent = right }
		end,
	},
	task = {
		spawn = function(fn, ...)
			fn(...)
		end,
		defer = function(fn, ...)
			fn(...)
		end,
		delay = function() end,
		wait = function() end,
	},
}
for _, name in { "Vector2", "Vector3", "UDim", "UDim2", "Color3", "Font", "Enum", "CFrame", "Rect" } do
	env[name] = roblox[name]
end

-- ---------- подключение настоящих файлов
local loaded: { [string]: any } = {}
local function load(path: string): any
	if loaded[path] == nil then
		local dir = path:match("^(.*)/[^/]+$") :: string
		local scope = table.clone(env)
		scope.require = function(name: string)
			local target = name:gsub("^@game/ReplicatedStorage/Shared", here .. "src/shared")
			if target == name then
				local base = dir
				target = name:gsub("^%./", "")
				while target:sub(1, 3) == "../" do
					target = target:sub(4)
					base = base:match("^(.*)/[^/]+$") :: string
				end
				target = base .. "/" .. target
			end
			return load(target)
		end
		loaded[path] = luau.load(fs.readFile(path .. ".luau"), { debugName = path, environment = scope })()
	end
	return loaded[path]
end

-- ---------- в HTML
local function css(c: any, transparency: number?): string
	return string.format("rgba(%d,%d,%d,%.3f)", c.R * 255 + 0.5, c.G * 255 + 0.5, c.B * 255 + 0.5, 1 - (transparency or 0))
end
local function escape(s: string): string
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"))
end
local LINE = 1.395 -- высота строки M PLUS Rounded 1c: TextSize в Roblox — это она
local function html(node: any, parts: { string })
	local r = raw[node]
	if r.class == "UICorner" or r.class == "UIStroke" or (r.class ~= "ScreenGui" and not node.Visible) then
		return
	end
	if r.class == "Path2D" then
		if not r.points then
			return
		end
		local _, _, w, h = rect(r.parent)
		local list = {}
		for _, p in r.points do
			table.insert(list, string.format("%.2f,%.2f", p.Position.X.Scale * w + p.Position.X.Offset, p.Position.Y.Scale * h + p.Position.Y.Offset))
		end
		table.insert(parts, `<svg><polyline points="{table.concat(list, " ")}" stroke="{css(node.Color3)}" stroke-width="{node.Thickness}"/></svg>`)
		return
	end
	local x, y, w, h = rect(node)
	local px, py = 0, 0
	if r.parent and raw[r.parent].class ~= "PlayerGui" then
		px, py = rect(r.parent)
	end
	local style = string.format("left:%.2fpx;top:%.2fpx;width:%.2fpx;height:%.2fpx;", x - px, y - py, w, h)
	local text = ""
	if r.class ~= "ScreenGui" then
		if node.BackgroundTransparency < 1 then
			style ..= `background:{css(node.BackgroundColor3, node.BackgroundTransparency)};`
		end
		for _, c in r.children do
			if c.ClassName == "UICorner" then
				local radius = c.CornerRadius
				style ..= `border-radius:{math.min(w, h) * radius.Scale + radius.Offset}px;`
			elseif c.ClassName == "UIStroke" then
				style ..= `-webkit-text-stroke:{c.Thickness * 2}px {css(c.Color)};paint-order:stroke fill;`
			end
		end
		if isA(r.class, "TextLabel") or isA(r.class, "TextButton") then
			local across = ({ Left = "flex-start", Right = "flex-end", Center = "center" })[node.TextXAlignment.Name]
			local down = ({ Top = "flex-start", Bottom = "flex-end", Center = "center" })[node.TextYAlignment.Name]
			style ..= `display:flex;justify-content:{across};align-items:{down};color:{css(node.TextColor3)};text-align:center;white-space:{if node.TextWrapped then "normal" else "pre"};font-size:{(node.TextSize or 14) / LINE}px;line-height:{(node.TextSize or 14) * node.LineHeight}px;`
			text = `<span>{escape(node.Text)}</span>`
		end
	end
	table.insert(parts, `<div style="{style}">{text}`)
	local children = {}
	for i, c in r.children do
		table.insert(children, { node = c, z = if member(c.ClassName, "ZIndex") then c.ZIndex else 0, i = i })
	end
	table.sort(children, function(a, b)
		return if a.z == b.z then a.i < b.i else a.z < b.z
	end)
	for _, c in children do
		html(c.node, parts)
	end
	table.insert(parts, "</div>")
end

local HEAD = [[<!DOCTYPE html><meta charset="utf-8"><style>
@font-face{font-family:hand;src:url(font.ttf)}
html,body{height:100%}
body{margin:0;overflow:hidden;font-family:hand;font-weight:400;line-height:1;background:#7d7b93 url(back.png) center/cover}
div{position:absolute;box-sizing:border-box}
svg{position:absolute;left:0;top:0;width:1px;height:1px;overflow:visible}
polyline{fill:none;stroke-linejoin:bevel;stroke-linecap:butt}
.roblox{background:rgba(18,18,21,.6);border-radius:22px}
.pad{border:2px dashed rgba(255,255,255,.7);border-radius:50%}
</style>]]

-- То, что рисует сам Roblox: меню и чат сверху, зона джойстика, прыжок.
local function robloxParts(touch: boolean): string
	local s = `<div class="roblox" style="left:{screen.side + 12}px;top:12px;width:44px;height:44px"></div><div class="roblox" style="left:{screen.side + 64}px;top:12px;width:88px;height:44px"></div>`
	if touch then
		local small = math.min(screen.w, screen.h - screen.top) <= 500
		local size = if small then 70 else 120
		local jx = screen.w - screen.side - size * 1.5 + 10
		local jy = if small then screen.h - size - 20 else screen.h - size * 1.75
		s ..= `<div class="pad" style="left:{jx}px;top:{jy}px;width:{size}px;height:{size}px"></div>`
		s ..= `<div class="pad" style="left:{screen.side + 60}px;top:{screen.h - 170}px;width:110px;height:110px"></div>`
	end
	return s
end

local function save(name: string, touch: boolean)
	local parts = { HEAD, robloxParts(touch) }
	local guis = playerGui:GetChildren()
	table.sort(guis, function(a, b)
		return a.DisplayOrder < b.DisplayOrder
	end)
	for _, gui in guis do
		if gui.Enabled then
			html(gui, parts)
		end
	end
	fs.writeFile(`{out}/{name}-{screen.w}x{screen.h}.html`, table.concat(parts, "\n"))
	local shown, words = 0, 0
	local function count(node: any)
		if node.Visible == false then
			return
		end
		shown += 1
		if node.ClassName == "TextLabel" then
			for _ in (node.Text :: string):gmatch("[^%s%d%p]+") do
				words += 1
			end
		end
		for _, c in node:GetChildren() do
			if member(c.ClassName, "Visible") then
				count(c)
			end
		end
	end
	for _, gui in guis do
		for _, c in gui:GetChildren() do
			count(c)
		end
	end
	print(`{name} {screen.w}x{screen.h}: видно {shown} объектов, слов {words}`)
end

local scenes: { { name: string, run: () -> () } } = {}

-- Лист всех рисунков: смотреть глазами после любой правки Art.
table.insert(scenes, {
	name = "sheet",
	run = function()
		local Ink = load(here .. "src/client/hud/Ink")
		local Art = load(here .. "src/client/hud/Art")
		screen.w, screen.h, screen.top = 1440, 900, 0
		local gui = env.Instance.new("ScreenGui")
		gui.Parent = playerGui
		Ink.block(gui, Ink.color.shade, 0, 450, 1440, 450, 0)
		local n = 0
		local function put(picture, scale, name)
			local x, y = 12 + (n % 14) * 101, 12 + n // 14 * 126
			Ink.draw(gui, picture, x, y, scale, 1)
			Ink.draw(gui, picture, x + 70, y + 84, 0.3, 2)
			n += 1
		end
		for _, set in { Art.item, Art.favour, Art.action } do
			local names = {}
			for name in set do
				table.insert(names, name)
			end
			table.sort(names)
			for _, name in names do
				put(set[name], 0.8, name)
			end
		end
		for _, picture in { Art.button, Art.threads, Art.star, Art.coin, Art.clock, Art.alarm, Art.port, Art.portShut, Art.mallet, Art.pile, Art.tray, Art.rays, Art.eye[1], Art.eye[2], Art.eye[3], Art.eye[4], Art.eye[5] } do
			put(picture, 0.8, "")
		end
		save("sheet", false)
	end,
})

-- ---------- сцены: настоящий Hud с придуманным снимком захода
local Client = here .. "src/client/"
local Core = here .. "src/shared/core/"
local step: any = nil -- что подскажет Guide: сцена решает сама, стрелке нужна точка перед поддельной камерой
loaded[Core .. "Guide"] = {
	step = function()
		return step
	end,
}

type Scene = {
	name: string,
	set: (now: number) -> { [string]: any }, -- разделы снимка поверх обычных
	step: any?,
	offer: any?,
	events: { any }?,
	profile: any?,
	wait: number?, -- сколько прошло до снимка
	host: any?, -- верх головы моржа; без него он за спиной и далеко
	before: ((load: (path: string) -> any, now: number) -> ())?, -- подмена частей перед первым кадром
}

local function person(o: any): any
	local p = { state = "house", seen = 0, newcomer = false }
	for k, v in o do
		p[k] = v
	end
	return p
end

local DEVICES = {
	{ w = 844, h = 390, side = 47, touch = true },
	{ w = 1024, h = 768, side = 0, touch = true },
	{ w = 1440, h = 900, side = 0, touch = false },
}

local spots = {
	["1"] = roblox.Vector3.new(0, 3, 0),
	["2"] = roblox.Vector3.new(-9, 3, -9),
	["3"] = roblox.Vector3.new(8, 3, -14),
	["4"] = roblox.Vector3.new(-3, 3, -20),
}

local function shoot(scene: Scene)
	for _, d in DEVICES do
		for _, gui in playerGui:GetChildren() do
			gui:Destroy()
		end
		for path in loaded do
			if path:find("/client/", 1, true) then
				loaded[path] = nil
			end
		end
		screen.w, screen.h, screen.side, screen.top = d.w, d.h, d.side, 58
		camera.ViewportSize = roblox.Vector2.new(d.w, d.h)
		input.PreferredInput = if d.touch then roblox.Enum.PreferredInput.Touch else roblox.Enum.PreferredInput.KeyboardAndMouse
		clock, step, instances = 1000, scene.step, 0
		local Store = load(Client .. "Store")
		local store = Store.new({
			id = "1",
			now = function()
				return clock
			end,
			root = function(id)
				return if spots[id] then { Position = spots[id], Parent = nil } else nil
			end,
		})
		local profile = signal()
		local ctx = {
			store = store,
			net = {
				get = function()
					return { OnClientEvent = profile }
				end,
			},
			player = player,
			press = function() end,
		}
		local top = scene.host or roblox.Vector3.new(0, 14, 90)
		loaded[Client .. "HostView"] = {
			top = function()
				return top
			end,
		}
		local Hud = load(Client .. "Hud")
		Hud.start(ctx)
		if scene.profile then
			profile:Fire(scene.profile)
		end
		local now = clock
		local snapshot: { [string]: any } = {
			run = { id = 1, phase = "quiet", start = now - 40, finish = now + 60, level = 1, next = 1, cap = 1, count = 4, active = 4, buttons = 3, buttonsMax = 3, bonus = false, stage = 0 },
			host = { act = "walk", start = now, gaze = true, range = 36, belly = false, free = false, thirsty = false },
			players = { ["1"] = person({}) },
			items = { heart = { state = "chest", x = 0, y = 0, z = 0 } },
			pearls = { false, false, false },
			tea = { state = "brewing", divers = 0 },
			pepper = { state = "table" },
			wheel = { progress = 0, turning = {} },
			water = { scale = 1 },
			tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 0 },
		}
		for section, value in scene.set(now) do
			if section == "run" then
				for k, v in value do
					snapshot.run[k] = v
				end
			else
				snapshot[section] = value
			end
		end
		store.offer = scene.offer
		local before = os.clock()
		store:apply(snapshot)
		store:addPose(now, top.X, 0, top.Z, 0, 0)
		store:advance(0)
		if scene.before then
			scene.before(load, now)
		end
		Hud.step(ctx, 1 / 60)
		local first = os.clock() - before
		for _, event in scene.events or {} do
			store:emit(event)
		end
		-- карточка итога рисуется по куску за кадр: дать ей доделаться, пока время стоит
		for _ = 1, 90 do
			Hud.step(ctx, 1 / 60)
		end
		local frames = math.max(2, math.round((scene.wait or 0.2) * 60))
		local sum, worst = 0, 0
		for _ = 1, frames do
			clock += (scene.wait or 0.2) / frames
			before = os.clock()
			Hud.step(ctx, 1 / 60)
			local took = os.clock() - before
			sum += took
			worst = math.max(worst, took)
		end
		print(string.format("  первый кадр %.0f мс, обычный %.2f мс, самый долгий %.1f мс, создано %d", first * 1000, sum / frames * 1000, worst * 1000, instances))
		save(scene.name, d.touch)
	end
end

local list: { Scene } = {
	{
		name = "quiet",
		step = { x = 6, y = 1, z = -10, key = "guide.put" },
		set = function()
			return {
				run = { buttons = 2 },
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 85 },
				players = {
					["1"] = person({ holds = "teatin", seen = 0.5 }),
					["2"] = person({ holds = "tea" }),
					["3"] = person({}),
					["4"] = person({ holds = "heart" }),
				},
			}
		end,
		events = { { k = "sign", id = 3, sign = "dive" } },
	},
	{
		name = "polite",
		offer = { action = "polite", key = "btn.polite", urgent = true },
		set = function(now)
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 60 },
				players = {
					["1"] = person({ holds = "watch", seen = 1, alarm = { start = now - 0.2, finish = now + 1, trust = true } }),
					["2"] = person({}),
				},
			}
		end,
	},
	{
		name = "loud",
		step = { x = 60, y = 14, z = -6, key = "guide.wheel" },
		set = function(now)
			return {
				run = { phase = "loud", start = now - 30, finish = now + 50, buttons = 0 },
				tub = { state = "waiting", s = 0, v = 0, seats = {}, sum = 215 },
				players = {
					["1"] = person({}),
					["2"] = person({ rope = { finish = now + 1, need = 8, have = 3 } }),
					["3"] = person({}),
				},
			}
		end,
	},
	{
		name = "wheel",
		offer = { action = "wheel", key = "btn.wheel", urgent = false },
		step = { x = 6, y = 4, z = -6, key = "guide.wheel" },
		set = function(now)
			return {
				run = { phase = "loud", start = now - 30, finish = now + 50, buttons = 0 },
				tub = { state = "waiting", s = 0, v = 0, seats = {}, sum = 215 },
				wheel = { progress = 0.35, turning = { 1 }, freeAt = now - 5 },
				players = {
					["1"] = person({ turning = true }),
					["2"] = person({ rope = { finish = now + 1, need = 8, have = 3 } }),
					["3"] = person({}),
				},
			}
		end,
	},
	{
		name = "slip",
		offer = { action = "row", key = "btn.row", urgent = false },
		set = function(now)
			return {
				run = { phase = "finale", start = now - 6, finish = now + 7, buttons = 1 },
				tub = { state = "sailing", s = 40, v = 12, seats = { ["1"] = 1, ["2"] = 2 }, sum = 340 },
				players = { ["1"] = person({ state = "tub" }), ["2"] = person({ state = "tub" }) },
			}
		end,
	},
	{
		name = "rope",
		offer = { action = "struggle", key = "btn.struggle", urgent = true },
		set = function(now)
			return {
				run = { phase = "loud", start = now - 50, finish = now + 30, buttons = 1, gong = { have = 1, need = 2, finish = now + 5 } },
				players = {
					["1"] = person({ rope = { finish = now + 1.4, need = 8, have = 3 } }),
					["2"] = person({}),
				},
			}
		end,
	},
	{
		name = "speech",
		host = roblox.Vector3.new(4, 9, -26),
		wait = 1,
		set = function(now)
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 85 },
				host = { act = "chore", chore = "soup", start = now, finish = now + 9, gaze = true, range = 36, belly = false, free = true, thirsty = false },
				favour = { id = "salt", chore = "soup", state = "wait", x = -9, y = 4, z = -13, start = now - 3, finish = now + 20 },
				players = { ["1"] = person({}), ["2"] = person({}) },
			}
		end,
		events = { { k = "favour", favour = "salt", chore = "soup" } },
	},
	{
		name = "aside",
		host = roblox.Vector3.new(-26, 13, 4),
		offer = { action = "polite", key = "btn.polite", urgent = true },
		wait = 0.5,
		set = function(now)
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 60 },
				players = { ["1"] = person({ holds = "watch", seen = 1, alarm = { start = now - 0.2, finish = now + 1.4, trust = true } }) },
			}
		end,
		events = { { k = "alarm", id = 1 } },
	},
	{
		name = "favour",
		host = roblox.Vector3.new(7, 9, -26),
		offer = { action = "fetch", key = "btn.fetch", urgent = false },
		wait = 1,
		set = function(now)
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 110 },
				favour = { id = "key", chore = "clock", state = "wait", x = -6, y = 3, z = -12, start = now - 16, finish = now + 9 },
				players = { ["1"] = person({}), ["3"] = person({ holds = "pepper" }) },
			}
		end,
	},
	{
		name = "serve",
		host = roblox.Vector3.new(4, 13, -19),
		offer = { action = "serve", key = "btn.serve", urgent = false },
		step = { x = 4, y = 15, z = -19, key = "guide.serve" },
		wait = 0.4,
		set = function(now)
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 110 },
				favour = { id = "pillow", chore = "bed", state = "held", by = 1, x = -6, y = 3, z = -12, start = now - 16, finish = now + 9 },
				players = { ["1"] = person({ holds = "favour" }), ["2"] = person({}) },
			}
		end,
	},
	{
		name = "refuse",
		host = roblox.Vector3.new(30, 13, -60),
		wait = 0.4,
		before = function(use, now)
			use(Client .. "Input").refusal = function()
				return { key = "hint.handsFull", action = "take" }
			end
			use(Client .. "hud/Status").notice("hint.handsFull", now)
		end,
		set = function()
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 60 },
				players = { ["1"] = person({ holds = "globe" }), ["2"] = person({ holds = "tea" }) },
			}
		end,
	},
	{
		name = "inside",
		wait = 3,
		set = function(now)
			return {
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 60 },
				host = { act = "inhale", start = now, finish = now + 4, gaze = true, range = 36, belly = false, free = false, thirsty = false },
				players = { ["1"] = person({ state = "hold", holds = "heart", holdFinish = now + 20 }) },
			}
		end,
		events = { { k = "inhale", id = 1, finish = 1004 } },
	},
	{
		name = "rage",
		host = roblox.Vector3.new(1, 14, -15),
		wait = 0.8,
		set = function(now)
			return {
				run = { phase = "loud", start = now, finish = now + 54, buttons = 0 },
				tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 185 },
				host = { act = "rage", start = now, gaze = false, range = 36, belly = false, free = false, thirsty = false },
				players = { ["1"] = person({}), ["2"] = person({}) },
			}
		end,
		events = { { k = "loud", reason = "buttons" } },
	},
	{
		name = "opened",
		wait = 5,
		host = roblox.Vector3.new(-3, 9, -30),
		profile = { coins = 380, level = 2, shelf = { spoon = 3, watch = 1, teatin = 1, sextant = 1 } },
		set = function(now)
			return {
				run = { phase = "result", start = now, level = 1, next = 2, cap = 2, count = 2 },
				pearls = { true, true, false },
				result = {
					win = true,
					sum = load(Core .. "Score").sum({ "spoon", "watch", "teatin", "helmet", "duck", "boot", "whistle", "compass", "herring", "jam", "globe", "mug", "heart" }, true, 2),
					items = { "spoon", "watch", "teatin", "helmet", "duck", "boot", "whistle", "compass", "herring", "jam", "globe", "mug", "heart" },
					stars = { true, true, true },
					coins = { ["1"] = 402 },
					again = {},
					finish = now + 30,
					opened = 2,
				},
				players = { ["1"] = person({}), ["2"] = person({}) },
			}
		end,
	},
	{
		name = "result",
		wait = 4,
		profile = {
			coins = 1240,
			level = 3,
			shelf = { spoon = 26, watch = 12, teatin = 4, sextant = 1, helmet = 10, bell = 3, heart = 1, whistle = 2 },
		},
		set = function(now)
			return {
				run = { phase = "result", start = now, level = 2, next = 2, cap = 3 },
				pearls = { true, true, false },
				metrics = { ["1"] = { dives = 1, polite = 2, gong = 0 } },
				result = {
					win = true,
					sum = load(Core .. "Score").sum({ "spoon", "watch", "teatin", "helmet", "bell", "whistle", "bottleship", "heart" }, true, 2),
					items = { "spoon", "watch", "teatin", "helmet", "bell", "whistle", "bottleship", "heart" },
					stars = { true, true, false },
					coins = { ["1"] = 402 },
					again = {},
					finish = now + 30,
				},
				players = { ["1"] = person({}), ["2"] = person({}) },
			}
		end,
	},
}
for _, scene in list do
	table.insert(scenes, {
		name = scene.name,
		run = function()
			shoot(scene)
		end,
	})
end

for _, scene in scenes do
	if not only or only == scene.name then
		for _, gui in playerGui:GetChildren() do
			gui:Destroy()
		end
		instances = 0
		scene.run()
	end
end
