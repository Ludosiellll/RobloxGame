--!strict
-- Простые кирпичи экрана: бумага, кнопка, строка. Плоские цвета, крупные буквы.
local TextService = game:GetService("TextService")

local Ui = {}
local hex = Color3.fromHex
Ui.C = {
	paper = hex("#fffaf0"), ink = hex("#2d241d"), soft = hex("#7a6858"), red = hex("#e4492b"), teal = hex("#1f7d74"), line = hex("#e6d9c3"), sand = hex("#f3e8d3"), mint = hex("#cfe9e0"), sun = hex("#ffd23c"),
	off = hex("#d8c9b2"), green = hex("#23794a"), brick = hex("#a93f2c"), sky = hex("#62b7ff"), white = Color3.new(1, 1, 1),
}
local C = Ui.C

-- M PLUS Rounded 1c: круглый, с кириллицей. Не нашёлся — запасной с кириллицей.
local HAND, SPARE = "rbxassetid://12188570269", "rbxasset://fonts/families/SourceSansPro.json"
Ui.bold = Font.new(HAND, Enum.FontWeight.ExtraBold)
Ui.plain = Font.new(HAND, Enum.FontWeight.Medium)
local labels: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
task.spawn(function()
	local ok = pcall(function()
		return TextService:GetFamilyInfoAsync(HAND)
	end)
	if not ok then
		Ui.bold, Ui.plain = Font.new(SPARE, Enum.FontWeight.Bold), Font.new(SPARE, Enum.FontWeight.SemiBold)
		for l, bold in labels do
			l.FontFace = if bold then Ui.bold else Ui.plain
		end
	end
end)

export type Props = { [string]: any }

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

function Ui.frame(parent: Instance?, x: number, y: number, w: number, h: number, color: Color3?, round: number?): Frame
	return make("Frame", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.paper, BackgroundTransparency = if color then 0 else 1, round = round })
end

function Ui.text(parent: Instance?, x: number, y: number, w: number, h: number, text: string, size: number, color: Color3?, bold: boolean?, more: Props?): TextLabel
	local props: Props = {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color or C.ink, FontFace = if bold then Ui.bold else Ui.plain,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for k, v in more or {} do
		props[k] = v
	end
	local l = make("TextLabel", parent, props)
	labels[l] = bold == true
	return l
end

-- press срабатывает и от мыши, и от пальца, и от пульта
function Ui.button(parent: Instance?, x: number, y: number, w: number, h: number, text: string, color: Color3, ink: Color3?, press: () -> (), size: number?): TextButton
	local b = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, Text = text, TextSize = size or 19, TextColor3 = ink or C.ink, FontFace = Ui.bold, AutoButtonColor = true, TextWrapped = true, round = 14,
	})
	labels[b] = true
	b.Activated:Connect(press)
	return b
end

function Ui.box(parent: Instance?, x: number, y: number, w: number, h: number, hint: string, most: number, enter: (string) -> (), change: ((string) -> ())?): TextBox
	local b = make("TextBox", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.white, Text = "", PlaceholderText = hint, PlaceholderColor3 = hex("#a08e7c"), TextSize = 21, TextColor3 = C.ink, FontFace = Ui.plain,
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextWrapped = true, ClipsDescendants = true, round = 14,
	})
	labels[b] = false
	make("UIPadding", b, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
	make("UIStroke", b, { Color = C.line, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	b:GetPropertyChangedSignal("Text"):Connect(function()
		local n = utf8.len(b.Text)
		if n and n > most then
			b.Text = b.Text:sub(1, (utf8.offset(b.Text, most + 1) :: number) - 1)
			return
		end
		if change then
			change(b.Text)
		end
	end)
	b.FocusLost:Connect(function(entered)
		if entered then
			enter(b.Text)
		end
	end)
	return b
end

function Ui.clear(f: Instance)
	for _, c in f:GetChildren() do
		if not c:IsA("UIComponent") then
			c:Destroy()
		end
	end
end

return Ui
