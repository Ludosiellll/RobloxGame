--!strict
-- Перо и краска: рисунки из hud/Art превращаются в Path2D (линия) и плоские Frame (заливка).
-- Path2D не умеет заливать, не слушается UIScale и не бывает полупрозрачным, поэтому размер считаем сами,
-- а прячем через Visible.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shape = require("./Shape")

type Line = Shape.Line

export type Mark = {
	d: string?, -- контур строкой, как в SVG
	round: { number }?, -- или эллипс: cx, cy, rx, ry
	fill: string?,
	shade: string?, -- вторая ступень света
	cut: { number }?, -- куда и насколько отступает свет; по умолчанию тень снизу справа
	ink: number?, -- толщина линии при размере 100, к концам линия тоньше
	bar: number?, -- ровная полоса такой толщины: канат, древко
	color: string?, -- цвет линии, по умолчанию чернила
}
export type Picture = { Mark }

local Ink = {}

local color: { [string]: Color3 } = table.clone(Look.color) :: any
color.cream = Color3.fromRGB(240, 229, 201) -- бумага и бивни на свету
color.creamDark = Color3.fromRGB(204, 184, 146)
color.leatherDark = Color3.fromRGB(51, 33, 27)
color.mustard = Color3.fromRGB(143, 104, 0) -- тень на куртке
color.goldDark = Color3.fromRGB(176, 124, 26)
color.rust = Color3.fromRGB(155, 52, 38)
color.rustDark = Color3.fromRGB(107, 32, 30)
color.maw = Color3.fromRGB(50, 24, 42)
color.bronze = Color3.fromRGB(168, 104, 62)
color.bronzeDark = Color3.fromRGB(116, 66, 42)
color.silver = Color3.fromRGB(188, 199, 206)
color.silverDark = Color3.fromRGB(126, 139, 152)
color.dim = Color3.fromRGB(110, 98, 94) -- пустое место, погасшее
color.dimDark = Color3.fromRGB(84, 73, 74)
Ink.color = color

-- M PLUS Rounded 1c ExtraBold: надпись жирным фломастером, русские буквы печатные — «т» не похожа на «m».
-- Проверено 23.12.2026: asset 12188570269, тип FontFamily, автор Roblox, есть начертание Extra Bold
-- (economy.roblox.com/v2/assets/12188570269/details; ID — из объявления devforum «Fonts in Creator Marketplace + 81 New Fonts»).
-- Кириллица: в описании asset версия шрифта 1.059.20150529, в файле этой же версии из Google Fonts есть все 66 русских букв.
-- Рукописных печатных с кириллицей в каталоге нет: Caveat пишет «т» как «m», Amatic SC — только заглавные,
-- Comic Neue, Fuzzy Bubbles, Patrick Hand и Kalam — без кириллицы.
local HAND = "rbxassetid://12188570269"
-- Запасной лежит в самом клиенте (content/fonts/SourceSansPro-Bold.ttf, все 66 букв) и почти той же ширины.
local SPARE = "rbxasset://fonts/families/SourceSansPro.json"
local face = Font.new(HAND, Enum.FontWeight.ExtraBold)
local labels: { TextLabel } = {}

function Ink.loadFont()
	local ok = pcall(function()
		game:GetService("TextService"):GetFamilyInfoAsync(HAND)
	end)
	if not ok then
		face = Font.new(SPARE, Enum.FontWeight.Bold)
		for _, label in labels do
			label.FontFace = face
		end
	end
end

local function pen(width: number, scale: number): number
	return width * (0.35 + 0.65 * math.min(scale, 1.4))
end

-- Offset в UDim2 целый и сломал бы плавную линию, поэтому точки задаём долями рамки. Рамка — всегда Ink.holder.
function Ink.setLine(path: Path2D, line: Line)
	local size = (path.Parent :: Frame).Size
	local w, h = size.X.Offset, size.Y.Offset
	local points = table.create(#line // 2)
	for i = 1, #line, 2 do
		table.insert(points, Path2DControlPoint.new(UDim2.fromScale(line[i] / w, line[i + 1] / h)))
	end
	path:SetControlPoints(points)
end

function Ink.path(parent: Frame, tint: Color3, width: number, z: number, line: Line?): Path2D
	local path = Instance.new("Path2D")
	path.Color3 = tint
	path.Thickness = width
	path.ZIndex = z
	path.Parent = parent
	if line then
		Ink.setLine(path, line)
	end
	return path
end

function Ink.block(parent: Instance, tint: Color3, x: number, y: number, w: number, h: number, z: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = tint
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z
	f.Parent = parent
	return f
end

function Ink.disc(parent: Instance, tint: Color3, cx: number, cy: number, r: number, z: number): Frame
	local f = Ink.block(parent, tint, math.round(cx - r), math.round(cy - r), math.round(r * 2), math.round(r * 2), z)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	return f
end

-- Прозрачная рамка-держатель. Рисунок внутри — в её пикселях.
function Ink.holder(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Position = UDim2.fromOffset(math.round(x), math.round(y))
	f.Size = UDim2.fromOffset(math.ceil(w), math.ceil(h))
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

local function lines(mark: Mark, scale: number): { Shape.Contour }
	local source: { Shape.Contour }
	if mark.round then
		local r = mark.round
		source = { Shape.ellipse(r[1], r[2], r[3], r[4] or r[3]) }
	else
		source = Shape.parse(mark.d or "")
	end
	local out = {}
	for _, c in source do
		table.insert(out, { points = Shape.transform(c.points, scale, 0, 0), closed = c.closed })
	end
	return out
end

-- Откуда брать части рисунка: новые или уже заведённые.
type Maker = {
	block: (tint: Color3, x: number, y: number, w: number, h: number, z: number) -> (),
	disc: (tint: Color3, cx: number, cy: number, r: number, z: number) -> (),
	path: (tint: Color3, width: number, z: number, line: Line) -> (),
}

local function render(make: Maker, picture: Picture, scale: number, paint: { [string]: string }?)
	local z = 0
	local function tint(name: string): Color3
		return assert(color[if paint then paint[name] or name else name], name)
	end
	for index, mark in picture do
		local contours = lines(mark, scale)
		local bodies: { Line } = {}
		for _, c in contours do
			table.insert(bodies, c.points)
		end
		if mark.fill then
			-- у пятна без контура ступеньки видны, такие кладём полосками потоньше
			local row = if not mark.ink then 1 elseif scale > 1.1 then 3 else 2
			local top, bottom = math.huge, -math.huge
			for _, body in bodies do
				local _, y0, _, y1 = Shape.bounds(body)
				top, bottom = math.min(top, y0), math.max(bottom, y1)
			end
			z += 1
			local r = mark.round
			if r and (r[4] or r[3]) == r[3] then
				make.disc(tint(mark.fill), r[1] * scale, r[2] * scale, r[3] * scale, z)
			else
				for _, s in Shape.strips(top, bottom, row, function(y)
					return Shape.spans(bodies, y)
				end) do
					make.block(tint(mark.fill), s.x, s.y, s.w, s.h, z)
				end
			end
			if mark.shade then
				local cut = mark.cut or { 8, 7 }
				local cx, cy = cut[1] * scale, cut[2] * scale
				local edge: { Line } = {}
				for _, body in bodies do
					table.insert(edge, Shape.transform(body, 1, -cx, -cy))
				end
				z += 1
				for _, s in Shape.strips(top, bottom, row, function(y)
					return Shape.minus(Shape.spans(bodies, y), Shape.spans(edge, y))
				end) do
					make.block(tint(mark.shade), s.x, s.y, s.w, s.h, z)
				end
				-- граница тени без контура, ступеньки полосок закрываем линией того же цвета
				if scale > 0.4 then
					z += 1
					for _, line in edge do
						for _, run in Shape.inside(Shape.resample(line, true, 2), bodies) do
							make.path(tint(mark.shade), row + 0.5, z, Shape.thin(run))
						end
					end
				end
			end
		end
		if mark.bar then
			z += 1
			for _, c in contours do
				make.path(tint(mark.color or "ink"), mark.bar * scale, z, Shape.thin(Shape.resample(c.points, c.closed, 4)))
			end
		end
		if mark.ink then
			z += 1
			for _, c in contours do
				for _, stroke in Shape.ink(c.points, c.closed, pen(mark.ink, scale), index * 1.7) do
					make.path(tint(mark.color or "ink"), stroke.width, z, stroke.points)
				end
			end
		end
	end
end

-- Нарисовать картинку в рамку. paint меняет цвета по имени: одна и та же вещь бывает бронзовой и золотой.
function Ink.paint(holder: Frame, picture: Picture, scale: number, paint: { [string]: string }?)
	render({
		block = function(tint, x, y, w, h, z)
			Ink.block(holder, tint, x, y, w, h, z)
		end,
		disc = function(tint, cx, cy, r, z)
			Ink.disc(holder, tint, cx, cy, r, z)
		end,
		path = function(tint, width, z, line)
			Ink.path(holder, tint, width, z, line)
		end,
	}, picture, scale, paint)
end

-- Лист, который перерисовывают на тех же частях: бирки под текст, рамка снимка. Новые заводятся, только когда не хватает.
export type Sheet = { holder: Frame, blocks: { Frame }, discs: { Frame }, paths: { Path2D } }

function Ink.sheet(parent: Instance, name: string, z: number): Sheet
	return { holder = Ink.holder(parent, name, 0, 0, 1, 1, z), blocks = {}, discs = {}, paths = {} }
end

-- Рисует теми частями, что уже есть; лишние прячет finish.
local function reuse(sheet: Sheet): (Maker, () -> ())
	local holder = sheet.holder
	local blocks, discs, paths = 0, 0, 0
	local maker: Maker = {
		block = function(tint, x, y, bw, bh, z)
			blocks += 1
			local f = sheet.blocks[blocks]
			if f then
				f.BackgroundColor3, f.Position, f.Size, f.ZIndex, f.Visible = tint, UDim2.fromOffset(x, y), UDim2.fromOffset(bw, bh), z, true
			else
				sheet.blocks[blocks] = Ink.block(holder, tint, x, y, bw, bh, z)
			end
		end,
		disc = function(tint, cx, cy, r, z)
			discs += 1
			local f = sheet.discs[discs]
			if f then
				f.BackgroundColor3, f.ZIndex, f.Visible = tint, z, true
				f.Position, f.Size = UDim2.fromOffset(math.round(cx - r), math.round(cy - r)), UDim2.fromOffset(math.round(r * 2), math.round(r * 2))
			else
				sheet.discs[discs] = Ink.disc(holder, tint, cx, cy, r, z)
			end
		end,
		path = function(tint, width, z, line)
			paths += 1
			local p = sheet.paths[paths]
			if p then
				p.Color3, p.Thickness, p.ZIndex, p.Visible = tint, width, z, true
				Ink.setLine(p, line)
			else
				sheet.paths[paths] = Ink.path(holder, tint, width, z, line)
			end
		end,
	}
	return maker, function()
		for i = blocks + 1, #sheet.blocks do
			sheet.blocks[i].Visible = false
		end
		for i = discs + 1, #sheet.discs do
			sheet.discs[i].Visible = false
		end
		for i = paths + 1, #sheet.paths do
			sheet.paths[i].Visible = false
		end
	end
end

function Ink.redraw(sheet: Sheet, w: number, h: number, picture: Picture, scale: number)
	sheet.holder.Size = UDim2.fromOffset(math.ceil(w), math.ceil(h))
	local maker, finish = reuse(sheet)
	render(maker, picture, scale)
	finish()
end

-- Бумажка по готовому контуру из пары десятков точек. Обычный рисунок того же размера в десять раз дороже,
-- а бирка с репликой меняется прямо во время игры. hole — дырочка: x, y, радиус.
function Ink.slip(sheet: Sheet, w: number, h: number, line: Line, depth: number, width: number, hole: { number }?)
	sheet.holder.Size = UDim2.fromOffset(math.ceil(w), math.ceil(h))
	local maker, finish = reuse(sheet)
	local _, top, _, bottom = Shape.bounds(line)
	local body, lit = { line }, { Shape.transform(line, 1, 0, -depth) }
	for _, s in Shape.strips(top, bottom, 2, function(y)
		return Shape.spans(body, y)
	end) do
		maker.block(color.cream, s.x, s.y, s.w, s.h, 1)
	end
	-- тень тоньше полоски: на почти ровном крае ступеньки в две точки заметны
	for _, s in Shape.strips(bottom - depth * 2, bottom, 1, function(y)
		return Shape.minus(Shape.spans(body, y), Shape.spans(lit, y))
	end) do
		maker.block(color.creamDark, s.x, s.y, s.w, s.h, 2)
	end
	local thin = width * 0.62
	local heavy = Shape.offset(line, true, function(nx, ny, _)
		return width * 0.56 * math.max(0, nx * 0.55 + ny * 0.83)
	end)
	for _, edge in { line, heavy } do
		local ring = table.clone(edge)
		table.move(edge, 1, 4, #ring + 1, ring) -- конец заходит на начало, чтобы не было шва
		maker.path(color.ink, thin, 3, ring)
	end
	if hole then
		maker.disc(color.ink, hole[1], hole[2], hole[3] * 1.35, 4)
		maker.disc(color.leather, hole[1], hole[2], hole[3], 5)
	end
	finish()
end

-- Картинка 100 × 100 с левым верхним углом в (x, y).
function Ink.draw(parent: Instance, picture: Picture, x: number, y: number, scale: number, z: number?, paint: { [string]: string }?): Frame
	local holder = Ink.holder(parent, "Drawing", x, y, 100 * scale, 100 * scale, z)
	Ink.paint(holder, picture, scale, paint)
	return holder
end

-- Редкая штриховка: n косых штрихов, каждый следующий короче.
function Ink.hatch(parent: Frame, x: number, y: number, n: number, size: number, z: number, tint: Color3?)
	for i = 0, n - 1 do
		local length = size * (1 - i * 0.55 / n)
		local left = x + i * size * 0.42
		Ink.path(parent, tint or color.ink, 1.5, z, { left, y, left + length * 0.3, y - length * 0.52, left + length * 0.55, y - length })
	end
end

-- Канат и другие подвижные линии: чернила снизу, цвет сверху.
export type Cord = { under: Path2D, over: Path2D }

function Ink.cord(parent: Frame, tint: Color3, width: number, outline: number, z: number, line: Line?): Cord
	return {
		under = Ink.path(parent, color.ink, width + outline * 2, z, line),
		over = Ink.path(parent, tint, width, z + 1, line),
	}
end

function Ink.setCord(cord: Cord, line: Line)
	Ink.setLine(cord.under, line)
	Ink.setLine(cord.over, line)
end

-- Надпись. outline — обводка чернилами для текста прямо поверх игры.
function Ink.text(parent: Instance, x: number, y: number, w: number, h: number, size: number, tint: Color3, z: number, outline: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = face
	label.TextSize = size
	label.TextColor3 = tint
	label.Text = ""
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	label.ZIndex = z
	if outline then
		local stroke = Instance.new("UIStroke")
		stroke.Color = color.ink
		stroke.Thickness = outline
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
	end
	label.Parent = parent
	table.insert(labels, label)
	label.Destroying:Once(function()
		local at = table.find(labels, label)
		if at then
			table.remove(labels, at)
		end
	end)
	return label
end

return Ink
