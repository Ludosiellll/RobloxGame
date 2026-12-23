--!strict
-- Бумажная бирка со словами: строка-подсказка, подпись кнопки, реплика моржа. Под новые слова та же бирка перерисовывается,
-- ничего не создаётся заново. Хвостик реплики — отдельный рисунок поверх края.

local Ink = require("./Ink")
local Letters = require("./Letters")

export type Kind = "hint" | "plain" | "speech"
export type Side = "down" | "left" | "right" | "up"
export type Tag = {
	holder: Frame,
	kind: Kind,
	sheet: Ink.Sheet,
	label: TextLabel,
	tails: { [string]: Frame },
	w: number,
	h: number,
	key: string,
}

local Tag = {}

local TAIL = 34 -- длина хвостика при размере букв 34

function Tag.new(parent: Instance, name: string, kind: Kind, z: number): Tag
	local holder = Ink.holder(parent, name, 0, 0, 1, 1, z)
	holder.Visible = false
	local label = Ink.text(holder, 0, 0, 1, 1, 10, Ink.color.ink, 40)
	label.LineHeight = 0.9
	return { holder = holder, kind = kind, sheet = Ink.sheet(holder, "Paper", 1), label = label, tails = {}, w = 0, h = 0, key = "" }
end

-- Контур бирки по часовой: углы скруглены, края чуть гуляют, как у вырезанного ножницами.
local function outline(kind: Kind, w: number, h: number): { number }
	local line: { number } = {}
	local function to(x: number, y: number)
		table.insert(line, x)
		table.insert(line, y)
	end
	local r = if kind == "speech" then math.min(20, h * 0.36) else 8
	local function corner(cx: number, cy: number, from: number)
		for i = 0, 4 do
			local a = from + i * math.pi / 8
			to(cx + math.cos(a) * r, cy + math.sin(a) * r)
		end
	end
	if kind == "hint" then
		-- багажная бирка: срезанный угол и дырочка под бечёвку
		to(6, h * 0.36)
		to(20, 5)
	else
		corner(4 + r, 4 + r, math.pi)
	end
	to(w * 0.3, 3)
	to(w * 0.68, 5)
	corner(w - 5 - r, 4 + r, -math.pi / 2)
	if h > r * 2 + 24 then
		to(w - 4, h * 0.5)
	end
	corner(w - 6 - r, h - 5 - r, 0)
	to(w * 0.7, h - 4)
	to(w * 0.32, h - 6)
	if kind == "hint" then
		to(20, h - 5)
		to(5, h * 0.62)
	else
		corner(4 + r, h - 4 - r, math.pi / 2)
		if h > r * 2 + 24 then
			to(5, h * 0.5)
		end
	end
	return line
end

-- Слова и размер букв. Возвращает true, если пришлось перерисовать.
function Tag.set(tag: Tag, lines: { string }, font: number): boolean
	local text = table.concat(lines, "\n")
	local key = `{font} {text}`
	if key == tag.key then
		return false
	end
	tag.key = key
	local widest = 0
	for _, line in lines do
		widest = math.max(widest, Letters.width(line, font))
	end
	local left = if tag.kind == "hint" then font * 1.05 else font * 0.55
	local right = font * 0.6
	local w = math.ceil(widest + left + right)
	local h = math.ceil(font * (0.46 + 0.92 * #lines))
	tag.w, tag.h = w, h
	tag.holder.Size = UDim2.fromOffset(w, h)
	Ink.slip(tag.sheet, w, h, outline(tag.kind, w, h), math.max(4, h * 0.1), 4.4, if tag.kind == "hint" then { 21, h / 2, 4.4 } else nil)
	local label = tag.label
	label.Text = text
	label.TextSize = math.round(font)
	label.Position = UDim2.fromOffset(math.round(left - font * 0.25), -1)
	label.Size = UDim2.fromOffset(math.round(w - left - right + font * 0.5), h - 2)
	return true
end

-- Остриё смотрит на того, кто говорит. Основание без линии: оно закрывает край бирки.
local function drawTail(parent: Frame, side: Side, size: number): Frame
	-- вниз; остальные стороны — те же точки, повёрнутые вокруг середины
	local at = { 18, 0, 28, 40, 34, 92, 56, 56, 80, 0 }
	local p = table.create(10)
	for i = 1, 9, 2 do
		local x, y = at[i], at[i + 1]
		if side == "up" then
			x, y = x, 100 - y
		elseif side == "left" then
			x, y = 100 - y, x
		elseif side == "right" then
			x, y = y, x
		end
		p[i], p[i + 1] = x, y
	end
	local body = `M{p[1]} {p[2]} C{p[1]} {p[2]} {p[3]} {p[4]} {p[5]} {p[6]} C{p[7]} {p[8]} {p[9]} {p[10]} {p[9]} {p[10]}`
	return Ink.draw(parent, { { d = body .. " Z", fill = if side == "down" then "creamDark" else "cream" }, { d = body, ink = 7 } }, 0, 0, size / 100, 30)
end

-- side nil — без хвостика. at — где вдоль края, в точках бирки.
function Tag.tail(tag: Tag, side: Side?, at: number, font: number)
	local size = math.round(TAIL * font / 34)
	for name, frame in tag.tails do
		frame.Visible = name == side
	end
	if not side then
		return
	end
	local tail = tag.tails[side]
	if not tail then
		tail = drawTail(tag.holder, side, size)
		tag.tails[side] = tail
	end
	local half, lap = size / 2, 9 -- заходит на край и закрывает его линию
	local long = if side == "down" or side == "up" then tag.w else tag.h
	local along = math.clamp(at, half + 14, math.max(half + 14, long - half - 14)) - half
	local x, y = along, tag.h - lap
	if side == "up" then
		y = lap - size
	elseif side == "left" then
		x, y = lap - size, along
	elseif side == "right" then
		x, y = tag.w - lap, along
	end
	tail.Position = UDim2.fromOffset(math.round(x), math.round(y))
end

function Tag.place(tag: Tag, x: number, y: number)
	tag.holder.Position = UDim2.fromOffset(math.round(x), math.round(y))
end

return Tag
