--!strict
-- Кирпичи экрана: табличка, кнопка, текст маркером, наклейка, полоса. Краски и картинки — в Style. Как пользоваться — docs/CLIENT.md.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Icons = require("./Icons") :: any
local State = require("./State")
local Style = require("./Style")
local Widths = require("./Widths")

local Ui = {}
Ui.C = Style.C -- краски, шрифты и картинки лежат в Style: сменить вид — сменить его
local C = Ui.C

export type Style = "body" | "bold" | "black" | "mono" | "loud"
export type Props = { [string]: any }
export type ButtonOptions = { icon: string?, size: number?, sub: string?, name: string?, off: boolean?, left: boolean?, paint: (string | Color3)?, tilt: number?, shape: string?, corner: boolean?, under: boolean? }
export type BoardOptions = { tilt: number?, shape: string?, name: string? }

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

-- Вырезка с листа картинок: линия маркером, скотч, вспышка. Тянется целиком.
local function sprite(parent: Instance?, x: number, y: number, w: number, h: number, sheet: string, cut: { number }, color: Color3?, more: Props?): ImageLabel
	local o = make("ImageLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Image = Style.sheet[sheet], ImageColor3 = color or Color3.new(1, 1, 1),
		ImageRectOffset = Vector2.new(cut[1], cut[2]), ImageRectSize = Vector2.new(cut[3], cut[4]),
	})
	for k, v in more or {} do
		o[k] = v
	end
	return o
end
function Ui.mark(parent: Instance?, x: number, y: number, w: number, h: number, name: string, color: Color3?, more: Props?): ImageLabel
	local o = sprite(parent, x, y, w, h, "paper", Style.cut[name], color or C.ink, more)
	if not (more and more.Name) then
		o.Name = "mark-" .. name
	end
	return o
end
-- Цветная наклейка с белым краем.
function Ui.toy(parent: Instance?, x: number, y: number, size: number, name: string, tilt: number?): ImageLabel
	local n = (table.find(Style.toys, name) or error(`нет наклейки {name}`)) - 1
	return sprite(parent, x, y, size, size, "toys", { n % 5 * Style.cell, n // 5 * Style.cell, Style.cell, Style.cell }, nil, { Name = "toy-" .. name, Rotation = tilt or 0 })
end
-- Болельщик по пояс, руки вверх. x — середина, y — где его кулаки. Рисуется под табличкой, если позвать раньше неё.
function Ui.fan(parent: Instance?, x: number, y: number, size: number, n: number): ImageLabel
	n = (n - 1) % #Style.fans
	return sprite(parent, x - size / 2, y, size, size, "fans", { n % 4 * Style.fan, n // 4 * Style.fan, Style.fan, Style.fan }, nil, { Name = "Fan" })
end

-- Одинаковых табличек рядом не бывает: форма и наклон зависят от места.
local function pick(x: number, y: number, w: number, n: number): number
	return math.floor(math.abs(x) * 0.37 + math.abs(y) * 0.83 + w * 0.11) % n + 1
end
function Ui.lean(x: number, y: number, w: number): number
	return Style.tilt[pick(x, y, w, #Style.tilt)] * math.clamp(170 / w, 0.25, 1)
end
local function paintOf(paint: (string | Color3)?): Color3
	return if typeof(paint) == "Color3" then paint :: Color3 else Style.paint[(paint or "white") :: string]
end
Ui.paintOf = paintOf
-- Табличка из картона: кривые края и тень уже на картинке, краску даёт paint — имя из Style.paint или цвет.
function Ui.board(parent: Instance?, x: number, y: number, w: number, h: number, paint: (string | Color3)?, o: BoardOptions?): Frame
	local more: BoardOptions = o or {}
	local shape = more.shape or (if h < 40 then "strip" else "board")
	local m = Style.slice[shape]
	local cut = Style.cut[if shape == "board" then "board" .. pick(x, y, w, Style.boards) else shape]
	return sprite(parent, x, y, w, h, "paper", cut, paintOf(paint), {
		Name = more.name or "Board", ScaleType = Enum.ScaleType.Slice, SliceScale = Style.dense, SliceCenter = Rect.new(m[1], m[2], cut[3] - m[3], cut[4] - m[4]), Rotation = more.tilt or 0,
	}) :: any
end
function Ui.paint(board: GuiObject, paint: string | Color3)
	(board :: any).ImageColor3 = paintOf(paint)
end
-- Чем писать на листе такого цвета
function Ui.on(paint: Color3): Color3
	return if paint.R * 0.3 + paint.G * 0.59 + paint.B * 0.11 < 0.36 then C.light else C.ink
end
function Ui.plate(parent: Instance?, x: number, y: number, w: number, h: number): Frame
	return Ui.board(parent, x, y, w, h, "white")
end

-- Чем писать эту строку: рукой или печатно, и каким почерком (в маркере нет русских букв).
function Ui.face(text: string, style: Style?): any
	local way = Style.write[style or "body"]
	if way == "print" then
		return Style.faces.print
	elseif not text:find("[\208\209]") and (State.lang == "en" or text:find("%d") and not text:find("%a")) then -- числа маркером и по-русски
		return Style.faces.marker
	end
	return if way == "loud" then Style.faces.poster else Style.faces.brush
end
-- Настоящий кегль надписи: почерк крупнее названного числа, потому что буквы узкие.
function Ui.scale(text: string, style: Style?, wrapped: boolean?): number
	local face = Ui.face(text, style)
	return if wrapped then face.wrap else face.k
end
-- Обводка своим же цветом делает тонкий почерк маркером. Идёт следом за цветом и прозрачностью надписи.
local function fatten(l: TextLabel, fat: number)
	local s = l:FindFirstChild("Fat") :: UIStroke?
	if fat <= 0 then
		if s then
			s:Destroy()
		end
		return
	end
	if not s then
		local new = make("UIStroke", l, { Name = "Fat", Color = l.TextColor3, Transparency = l.TextTransparency })
		l:GetPropertyChangedSignal("TextColor3"):Connect(function()
			new.Color = l.TextColor3
		end)
		l:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			new.Transparency = l.TextTransparency
		end)
		s = new
	end
	(s :: UIStroke).Thickness = math.max(0.5, l.TextSize * fat)
end
-- Поменять слова или кегль у готовой надписи: size — в тех же числах, что и в Ui.text.
function Ui.write(l: any, text: string?, size: number, style: Style?)
	local face = Ui.face(text or l.Text, style)
	if text then
		l.Text = text
	end
	l.FontFace = face.font
	l.TextSize = math.round(size * (if l.TextWrapped then face.wrap else face.k))
	fatten(l, face.fat)
end

function Ui.text(parent: Instance?, x: number, y: number, w: number, h: number, text: string, size: number, color: Color3?, style: Style?, more: Props?): TextLabel
	local props: Props = {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, TextColor3 = color or C.text,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for k, v in more or {} do
		props[k] = v
	end
	local l = make("TextLabel", parent, props)
	Ui.write(l, text, size, style)
	-- строка выше своего места: место растёт в обе стороны, буквы остаются посередине
	local need = l.TextSize + 2
	if not l.TextWrapped and h > 0 and h < need and l.TextYAlignment == Enum.TextYAlignment.Center then
		l.Position -= UDim2.fromOffset(0, (need - h) / 2)
		l.Size += UDim2.fromOffset(0, need - h)
	end
	return l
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

-- Рамка выбора для геймпада: одна на все кнопки.
local ring = Instance.new("Frame")
ring.BackgroundTransparency = 1
ring.Position, ring.Size = UDim2.fromOffset(-4, -4), UDim2.new(1, 8, 1, 8)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 4)
corner.Parent = ring
local line = Instance.new("UIStroke")
line.Thickness, line.Color = 4, Style.C.ink
line.Parent = ring

-- Кнопка — табличка. Нажал — её прижали пальцем. main — главная, одна на экран; plain — белая или paint; label — белый лист; quiet — без таблички.
function Ui.button(parent: Instance?, x: number, y: number, w: number, h: number, text: string, kind: string, press: () -> (), o: ButtonOptions?): TextButton
	local more: ButtonOptions = o or {}
	local off = more.off == true
	local face = paintOf(if off then "off" elseif kind == "main" then "main" else more.paint or "white")
	local ink = if off then C.quiet else C.ink
	local b = make("TextButton", parent, {
		Name = more.name or "button", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Rotation = if kind == "quiet" then 0 else more.tilt or Ui.lean(x, y, w),
	})
	b.SelectionImageObject = ring
	local cap = if kind == "quiet" then Ui.frame(b, 0, 0, w, h, nil, nil, { Name = "Cap" }) else Ui.board(b, 0, 0, w, h, face, { name = "Cap", shape = more.shape })
	local size = more.size or (if h >= 60 then 22 else 20)
	local tall = h - 3
	local toy = if more.icon and kind ~= "quiet" then Style.toy[more.icon] else nil
	local corner = more.corner and toy ~= nil and text ~= "" -- наклейка на верхнем углу: тексту вся ширина
	local step = if corner then 0 else if toy then math.min(tall * 0.86, 66) elseif more.icon then math.min(size * 1.3, tall * 0.6) else 0
	local function picture(px: number, py: number, s: number)
		if toy then
			Ui.toy(cap, px, py, s, toy, -6)
		else
			Ui.icon(cap, px, py, s, more.icon :: string, ink)
		end
	end
	if corner then
		local s = math.min(tall * 0.8, 62)
		Ui.toy(cap, w - s * 0.66, -s * 0.36, s, toy :: string, 8)
	end
	if text == "" and more.icon then
		local s = if toy then step else step * 1.15
		picture((w - s) / 2, (tall - s) / 2, s)
	else
		local pad = if more.icon and not corner then step + 6 else 0
		local style: Style = if kind == "main" then "black" else "bold"
		-- наклейка и текст стоят вместе посередине
		local small = if more.sub then Ui.fit(more.sub, w - pad - 16, 16, "body", 10) else 0
		local wide = math.min(w - 16, pad + math.max(Ui.measure(text, size, style), if more.sub then Ui.measure(more.sub, small) else 0))
		local from = if more.left then 14 else (w - wide) / 2
		local lift = if more.sub then 9 else 0
		if more.icon and not corner then
			picture(from, (tall - step) / 2, step)
		end
		Ui.text(cap, from + pad, -lift, w - from - pad - (if more.left then 8 else 4), tall, text, size, ink, style, { Name = "Title", TextTruncate = Enum.TextTruncate.AtEnd })
		if more.under then
			Ui.mark(cap, from + pad, tall / 2 + size * 0.52, wide - pad, 12, "under", ink)
		end
		if more.sub then
			Ui.text(cap, from + pad, tall / 2 + size * 0.5 - 6, w - from - pad - 4, 18, more.sub, small, ink, "body", { Name = "Note" })
		end
	end
	local function sit(on: boolean)
		cap.Position = UDim2.fromOffset(if on then 2 else 0, if on then 3 else 0)
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonA then
			sit(true)
		end
	end)
	b.InputEnded:Connect(function()
		sit(false)
	end)
	b.Activated:Connect(function()
		State.play(if off then "no" else "tap")
		press()
	end)
	return b
end

-- Табличка со своим содержимым: рисуй в возвращённом листе.
function Ui.tap(parent: Instance?, x: number, y: number, w: number, h: number, name: string, paint: (string | Color3)?, press: () -> (), tilt: number?): (Frame, TextButton)
	local b = Ui.button(parent, x, y, w, h, "", "plain", press, { name = name, paint = paint, tilt = tilt })
	return b:FindFirstChild("Cap") :: Frame, b
end

-- Полоса от руки: обводка и штриховка маркером. Тонкая (до 9) — просто линия.
function Ui.bar(parent: Instance?, x: number, y: number, w: number, h: number, color: Color3, right: boolean?): ((number) -> (), Frame)
	local thin = h < 9
	local back = Ui.frame(parent, x, y, w, h, if thin then C.ink else C.light, 2, { BackgroundTransparency = if thin then 0.82 else 0, Name = "Bar" })
	local side = if right then 1 else 0
	local fill = Ui.frame(back, 0, 0, 0, h, if thin then color else nil, 2, { Name = "Fill", AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0) })
	-- штриховка не растягивается и не обрезается рамкой (на наклонных листах Roblox не обрезает): берём с картинки кусок нужной длины
	local cut = Style.cut.scribble
	local long = math.min(cut[3], w / h * cut[4] * 1.15)
	local ink: ImageLabel? = nil
	if not thin then
		ink = sprite(fill, 0, 0, 0, h, "paper", cut, color, { Name = "Ink", Size = UDim2.fromScale(1, 1) })
		local m, r = Style.slice.rim, Style.cut.rim
		sprite(back, -3, -3, w + 6, h + 6, "paper", r, C.ink, { Name = "Rim", ZIndex = 3, ScaleType = Enum.ScaleType.Slice, SliceScale = Style.dense, SliceCenter = Rect.new(m[1], m[2], r[3] - m[3], r[4] - m[4]) })
	end
	local was = -1
	return function(k: number)
		k = math.clamp(k, 0, 1)
		if math.abs(k - was) > 0.002 or k == 0 or k == 1 then
			was = k
			fill.Size = UDim2.new(k, 0, 0, h)
			if ink then
				ink.ImageRectSize = Vector2.new(long * k, cut[4])
				ink.ImageRectOffset = Vector2.new(cut[1] + (if right then long * (1 - k) else 0), cut[2])
			end
		end
	end, back
end

-- Клочок скотча и звезда-вспышка с коротким словом.
function Ui.tape(parent: Instance?, x: number, y: number, w: number, tilt: number?): ImageLabel
	return Ui.mark(parent, x, y, w, w * 0.25, "tape", Color3.new(1, 1, 1), { Name = "Tape", Rotation = tilt or -3, ZIndex = 2 })
end
function Ui.burst(parent: Instance?, x: number, y: number, size: number, text: string, letter: number, paint: string?): (ImageLabel, TextLabel)
	local f = Ui.mark(parent, x, y, size, size, "burst", paintOf(paint or "gold"), { Name = "Burst" })
	return f, Ui.text(f, 0, 0, size, size, text, letter, C.ink, "black", Ui.MIDDLE)
end

-- Белый лист: карточка-слово, урок, товар.
function Ui.sticker(parent: Instance?, x: number, y: number, w: number, h: number, tilt: number?, paint: string?): Frame
	return Ui.board(parent, x, y, w, h, paint or "white", { tilt = tilt or 0, name = "Sticker" })
end

-- Картон во весь экран: фон страниц
function Ui.wall(parent: Instance?, x: number, y: number, w: number, h: number): ImageLabel
	return make("ImageLabel", parent, { Name = "Veil", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Active = true, BackgroundColor3 = C.veil, Image = Style.sheet.wall, ScaleType = Enum.ScaleType.Crop })
end
-- Снимок на скотче: белые поля и цветной фон. Рисуй в возвращённом окне: оно меньше на 16 по ширине и на 20 по высоте.
function Ui.photo(parent: Instance?, x: number, y: number, w: number, h: number, paint: (string | Color3)?, name: string?): Frame
	local f = Ui.board(parent, x, y, w, h, "white", { name = "Photo" })
	local hole = Ui.frame(f, 8, 8, w - 16, h - 20, paintOf(paint or "blue"), 2, { Name = name or "Hole", ClipsDescendants = true })
	Ui.tape(f, w / 2 - 30, -8, 60)
	return hole
end
-- Наклейка по имени значка; нет такой наклейки — значок маркером.
function Ui.pic(parent: Instance?, x: number, y: number, size: number, name: string, color: Color3?): ImageLabel
	local toy = Style.toy[name]
	return if toy then Ui.toy(parent, x, y, size, toy) else Ui.icon(parent, x + size * 0.12, y + size * 0.12, size * 0.76, name, color or C.ink)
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
	local face = Ui.face(text, style)
	return math.ceil(Widths(text, size * face.k + 0.5, face.width)) + 3
end
-- Самый крупный кегль не больше size, при котором строка влезает в w.
function Ui.fit(text: string, w: number, size: number, style: Style?, least: number?): number
	local need = Ui.measure(text, size, style)
	return if need <= w then size else math.max(least or 11, math.floor(size * w / need))
end

-- Сколько строк займёт текст с переносом по словам и какой ширины самая длинная.
function Ui.lines(text: string, size: number, style: Style?, w: number): (number, number)
	local n, widest = 0, 0
	local face = Ui.face(text, style)
	local function long(t: string): number
		return math.ceil(Widths(t, size * face.wrap + 0.5, face.width)) + 3
	end
	for _, part in text:split("\n") do
		n += 1
		local line = ""
		for _, word in part:split(" ") do
			local try = if line == "" then word else line .. " " .. word
			if line ~= "" and long(try) > w then
				n += 1
				line = word
			else
				line = try
			end
			widest = math.max(widest, long(line))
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
