--!strict
-- Кирпичи экрана: плашка, наклейка, клавиша, текст, значок, полоса. Как пользоваться — docs/CLIENT.md.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Icons = require("./Icons") :: any
local State = require("./State")
local Widths = require("./Widths")

local Ui = {}
local hex = Color3.fromHex
Ui.C = {
	plate = hex("#2b363c"), plate2 = hex("#475660"), shelf = hex("#82929a"), bench = hex("#d3e2e8"), veil = hex("#33414a"), line = hex("#687a84"),
	text = hex("#f6f3ec"), dim = hex("#d3dad8"), ink = hex("#15181a"), soft = hex("#4b504d"),
	paper = hex("#f0e2b4"), label = hex("#f2efe8"), label2 = hex("#d9d5cb"), tape = hex("#dfe3df"),
	bad = hex("#ff6b57"), good = hex("#7ddc8c"), wood = hex("#a8713f"),
}
local C = Ui.C
Ui.CLEAR = 0.1 -- прозрачность плашки

local MONT, MONO = "rbxasset://fonts/families/Montserrat.json", "rbxasset://fonts/families/RobotoMono.json"
Ui.font = {
	body = Font.new(MONT, Enum.FontWeight.Medium), bold = Font.new(MONT, Enum.FontWeight.Bold), black = Font.new(MONT, Enum.FontWeight.Heavy), mono = Font.new(MONO, Enum.FontWeight.Regular),
}
export type Style = "body" | "bold" | "black" | "mono"
export type Props = { [string]: any }
export type ButtonOptions = { icon: string?, size: number?, sub: string?, name: string?, off: boolean?, left: boolean? }

---------------------------------------------------------------------------- размер
local PHONE = Vector2.new(844, 390)
local function unit(): number
	local cam = workspace.CurrentCamera
	local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local k = math.min(v.X / PHONE.X, v.Y / PHONE.Y)
	-- на большом экране вещи растут медленнее экрана, на маленьком сжимаются вместе с ним
	return if k > 1 then k ^ 0.72 else k
end

local layers: { [string]: { gui: ScreenGui, root: Frame, scale: UIScale } } = {}
local resized: { () -> () } = {}
function Ui.onSize(fn: () -> ())
	table.insert(resized, fn)
end
local function measure()
	local k = unit()
	for _, l in layers do
		l.scale.Scale = k
		l.root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	for _, fn in resized do
		fn()
	end
end

function Ui.layer(name: string, order: number): Frame
	if layers[name] then
		return layers[name].root
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder, gui.ResetOnSpawn = name, order, false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local k = unit()
	local root = Ui.make("Frame", gui, { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1 / k, 1 / k) })
	local scale = Ui.make("UIScale", root, { Scale = k })
	layers[name] = { gui = gui, root = root, scale = scale }
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return root
end
function Ui.show(name: string, on: boolean)
	if layers[name] and layers[name].gui.Enabled ~= on then
		layers[name].gui.Enabled = on
	end
end
-- Ширина и высота в единицах, без вырезов экрана.
function Ui.size(): (number, number)
	local k = unit()
	local _, any = next(layers)
	local s = if any and any.gui.AbsoluteSize.X > 0 then any.gui.AbsoluteSize else workspace.CurrentCamera.ViewportSize
	return s.X / k, s.Y / k
end
function Ui.unit(): number
	return unit()
end
-- Правее этого x верх свободен от кнопок Roblox, и высота их полосы.
function Ui.top(): (number, number)
	local r = GuiService.TopbarInset
	local k = unit()
	return math.max(r.Min.X, 0) / k + 8, math.max(r.Height, 44) / k
end
task.spawn(function()
	local cam = workspace.CurrentCamera or workspace:GetPropertyChangedSignal("CurrentCamera"):Wait() and workspace.CurrentCamera
	local queued = false
	local function later()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				measure()
			end)
		end
	end
	(cam :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(later)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(later)
end)

--------------------------------------------------------------------------- кирпичи
function Ui.make(class: string, parent: Instance?, props: Props): any
	local o = Instance.new(class :: any) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props do
		if k ~= "round" then
			o[k] = v
		end
	end
	if props.round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, props.round)
		c.Parent = o
	end
	o.Parent = parent
	return o
end
local make = Ui.make

function Ui.frame(parent: Instance?, x: number, y: number, w: number, h: number, color: Color3?, round: number?, more: Props?): Frame
	local f = make("Frame", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.plate, BackgroundTransparency = if color then 0 else 1, round = round })
	for k, v in more or {} do
		(f :: any)[k] = v
	end
	return f
end
function Ui.plate(parent: Instance?, x: number, y: number, w: number, h: number): Frame
	return Ui.frame(parent, x, y, w, h, C.plate, 6, { BackgroundTransparency = Ui.CLEAR })
end

function Ui.text(parent: Instance?, x: number, y: number, w: number, h: number, text: string, size: number, color: Color3?, style: Style?, more: Props?): TextLabel
	local props: Props = {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color or C.text, FontFace = Ui.font[style or "body"],
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for k, v in more or {} do
		props[k] = v
	end
	return make("TextLabel", parent, props)
end
Ui.MIDDLE = { TextXAlignment = Enum.TextXAlignment.Center } :: Props
Ui.RIGHT = { TextXAlignment = Enum.TextXAlignment.Right } :: Props
Ui.WRAP = { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top } :: Props

function Ui.icon(parent: Instance?, x: number, y: number, size: number, name: string, color: Color3?): ImageLabel
	local at = Icons.at[name] or error(`нет значка {name}`)
	return make("ImageLabel", parent, {
		Name = "icon-" .. name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Image = Icons.id,
		ImageRectOffset = Vector2.new(at[1], at[2]) * Icons.cell, ImageRectSize = Vector2.one * Icons.cell, ImageColor3 = color or C.text,
	})
end
-- Цветная картинка товара или приза из второго атласа.
function Ui.picture(parent: Instance?, x: number, y: number, size: number, name: string): ImageLabel
	local at = Icons.art[name] or error(`нет картинки {name}`)
	return make("ImageLabel", parent, {
		Name = "art-" .. name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Image = Icons.artId,
		ImageRectOffset = Vector2.new(at[1], at[2]) * Icons.artCell, ImageRectSize = Vector2.one * Icons.artCell,
	})
end

local function darker(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

-- Клавиша: плоский верх и тёмный нижний край. Нажал — верх садится. main — цвет фракции, plain — тёмная, quiet — без плашки, label — светлая наклейка.
-- Рамка выбора для геймпада: одна на все кнопки.
local ring = Instance.new("Frame")
ring.BackgroundTransparency = 1
ring.Position, ring.Size = UDim2.fromOffset(-4, -4), UDim2.new(1, 8, 1, 8)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 11)
corner.Parent = ring
local line = Instance.new("UIStroke")
line.Thickness, line.Color = 3, Color3.fromHex("#f4f1ea")
line.Parent = ring

function Ui.button(parent: Instance?, x: number, y: number, w: number, h: number, text: string, kind: string, press: () -> (), o: ButtonOptions?): TextButton
	local more: ButtonOptions = o or {}
	local off = more.off == true
	local face = if off then C.plate2 elseif kind == "main" then State.color() elseif kind == "label" then C.label else C.plate2
	local ink = if off then C.dim elseif kind == "main" or kind == "label" then C.ink else C.text
	local edge = if kind == "quiet" then 0 else math.clamp(math.round(h * 0.07), 3, 5)
	local b = make("TextButton", parent, {
		Name = more.name or "button", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = "", AutoButtonColor = false,
		BackgroundColor3 = darker(face, if kind == "main" and not off then 0.62 elseif kind == "label" then 0.7 else 0.55), BackgroundTransparency = if kind == "quiet" then 1 else 0, round = 8,
	})
	b.SelectionImageObject = ring
	local cap = Ui.frame(b, 0, 0, w, h - edge, if kind == "quiet" then nil else face, 8, { Name = "Cap" })
	local size = more.size or (if h >= 60 then 22 else 20)
	local tall = h - edge
	local step = if more.icon then math.min(size * 1.3, tall * 0.6) else 0
	if text == "" and more.icon then
		Ui.icon(cap, (w - step * 1.15) / 2, (tall - step * 1.15) / 2, step * 1.15, more.icon, ink)
	else
		local pad = if more.icon then step + 8 else 0
		local style: Style = if kind == "main" then "black" else "bold"
		-- значок и текст стоят вместе посередине
		local small = if more.sub then Ui.fit(more.sub, w - pad - 20, 16, "body", 10) else 0
		local wide = math.min(w - 20, pad + math.max(Ui.measure(text, size, style), if more.sub then Ui.measure(more.sub, small) else 0))
		local from = if more.left then 14 else (w - wide) / 2
		local lift = if more.sub then 8 else 0
		if more.icon then
			Ui.icon(cap, from, (tall - step) / 2 - lift * 0, step, more.icon, ink)
		end
		Ui.text(cap, from + pad, -lift, w - from - pad - (if more.left then 8 else 4), tall, text, size, ink, style, { Name = "Title", TextTruncate = Enum.TextTruncate.AtEnd })
		if more.sub then
			Ui.text(cap, from + pad, tall / 2 + size * 0.5 - 8, w - from - pad - 4, 18, more.sub, small, ink, "body", { Name = "Note" })
		end
	end
	local function sit(on: boolean)
		cap.Position = UDim2.fromOffset(0, if on then edge - 1 else 0)
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonA then
			sit(true)
		elseif i.UserInputType == Enum.UserInputType.MouseMovement and kind ~= "quiet" then
			cap.BackgroundColor3 = face:Lerp(Color3.new(1, 1, 1), 0.1)
		end
	end)
	b.InputEnded:Connect(function(i)
		sit(false)
		if i.UserInputType == Enum.UserInputType.MouseMovement and kind ~= "quiet" then
			cap.BackgroundColor3 = face
		end
	end)
	b.Activated:Connect(function()
		State.play(if off then "no" else "tap")
		press()
	end)
	return b
end

function Ui.bar(parent: Instance?, x: number, y: number, w: number, h: number, color: Color3): ((number) -> (), Frame)
	local back = Ui.frame(parent, x, y, w, h, Color3.new(1, 1, 1), 2, { BackgroundTransparency = 0.84, Name = "Bar" })
	local fill = Ui.frame(back, 0, 0, 0, h, color, 2, { Name = "Fill" })
	local was = -1
	return function(k: number)
		k = math.clamp(k, 0, 1)
		if math.abs(k - was) > 0.002 or k == 0 or k == 1 then
			was = k
			fill.Size = UDim2.new(k, 0, 0, h)
		end
	end, back
end

-- Белая наклейка с коробки: чёрная шапка, моноширинное слово. Карточка-слово, урок, товар.
function Ui.sticker(parent: Instance?, x: number, y: number, w: number, h: number, tilt: number?): Frame
	return Ui.frame(parent, x, y, w, h, C.label, 5, { Rotation = tilt or 0, Name = "Sticker" })
end

function Ui.clear(f: Instance)
	for _, c in f:GetChildren() do
		if not c:IsA("UIComponent") then
			c:Destroy()
		end
	end
end

---------------------------------------------------------------------------- числа
function Ui.measure(text: string, size: number, style: Style?): number
	return math.ceil(Widths(text, size, style or "body")) + 2
end
-- Самый крупный кегль не больше size, при котором строка влезает в w.
function Ui.fit(text: string, w: number, size: number, style: Style?, least: number?): number
	local need = Ui.measure(text, size, style)
	return if need <= w then size else math.max(least or 11, math.floor(size * w / need))
end

-- Сколько строк займёт текст с переносом по словам и какой ширины самая длинная.
function Ui.lines(text: string, size: number, style: Style?, w: number): (number, number)
	local n, widest = 0, 0
	for _, part in text:split("\n") do
		n += 1
		local line = ""
		for _, word in part:split(" ") do
			local try = if line == "" then word else line .. " " .. word
			if line ~= "" and Ui.measure(try, size, style) > w then
				n += 1
				line = word
			else
				line = try
			end
			widest = math.max(widest, Ui.measure(line, size, style))
		end
	end
	return n, math.min(w, widest)
end
-- Текст в несколько строк: самый крупный кегль, при котором он влезает целиком, но не мельче 20. Не влез и так — листается пальцем.
function Ui.story(parent: Instance?, x: number, y: number, w: number, h: number, text: string, size: number, color: Color3?, style: Style?): TextLabel
	local best = size
	while best > 20 and Ui.lines(text, best, style, w) * best * 1.2 > h do
		best -= 1
	end
	local need = Ui.lines(text, best, style, w - 8) * best * 1.2 + 4
	if need <= h + 4 then
		return Ui.text(parent, x, y, w, h, text, best, color, style, Ui.WRAP)
	end
	local list = make("ScrollingFrame", parent, { Name = "Story", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, need), ScrollBarThickness = 4, ScrollBarImageColor3 = color or C.text, ScrollingDirection = Enum.ScrollingDirection.Y })
	return Ui.text(list, 0, 0, w - 8, need, text, best, color, style, Ui.WRAP)
end
-- Пояснение помельче основного текста: без него экран тоже понятен.
function Ui.note(parent: Instance?, x: number, y: number, w: number, text: string, color: Color3?, more: Props?): TextLabel
	local l = Ui.text(parent, x, y, w, 20, text, 16, color or C.dim, "body", more)
	l.Name = "Note"
	return l
end

function Ui.num(n: number): string
	n = math.floor(n + 0.5)
	local dot = if State.lang == "ru" then "," else "."
	for _, step in { { 1e9, State.tr(" млрд") }, { 1e6, State.tr(" млн") }, { 1e5, State.tr(" тыс.") } } do
		local v, name = step[1] :: number, step[2] :: string
		if n >= v then
			local base = if v == 1e5 then 1e3 else v
			local s = string.format(if n / base >= 100 then "%.0f" else "%.1f", n / base):gsub("%.0$", ""):gsub("%.", dot)
			return s .. name
		end
	end
	local s = tostring(n)
	return if #s > 4 then s:sub(1, #s - 3) .. "\u{A0}" .. s:sub(-3) else s
end
function Ui.clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	if s >= 3600 then
		return State.tr("{h} ч {m} мин", { h = s // 3600, m = s % 3600 // 60 })
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

--------------------------------------------------------------------------- движение
function Ui.tween(o: Instance, seconds: number, props: Props, style: Enum.EasingStyle?, delay: number?): Tween
	if GuiService.ReducedMotionEnabled then
		seconds = 0
	end
	local t = TweenService:Create(o, TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, delay or 0), props)
	t:Play()
	return t
end
-- Короткий толчок: вещь появилась или изменилась.
function Ui.pop(o: GuiObject, from: number?)
	local s = o:FindFirstChildOfClass("UIScale") or make("UIScale", o, {})
	s.Scale = from or 1.18
	Ui.tween(s, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- Выезжает снизу на своё место.
function Ui.rise(o: GuiObject, by: number?, delay: number?)
	local to = o.Position
	o.Position = to + UDim2.fromOffset(0, by or 40)
	Ui.tween(o, 0.3, { Position = to }, nil, delay)
end

return Ui
