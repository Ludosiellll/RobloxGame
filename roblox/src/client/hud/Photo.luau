--!strict
-- Снимок команды на итоге: бумажная рамка, в середине окно в мир, под ним добыча с ценами.
-- Рисуется один раз; на новый заход те же значки переставляются по местам.

local GuiService = game:GetService("GuiService")

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Score = require("@game/ReplicatedStorage/Shared/core/Score")
local Art = require("./Art")
local Ink = require("./Ink")
local Place = require("./Place")
local Stage = require("./Stage")
local Store = require("../Store")

type Loot = { id: string, price: number }
type Cell = { label: TextLabel, x: number, y: number }

export type Photo = {
	show: (self: Photo, snapshot: Store.Snapshot, title: string) -> (),
	count: (self: Photo, numbers: { number }?) -> (), -- счётчики проверки в углу снимка
}

local Photo = {}

local COLUMNS = 8
local MOST = COLUMNS * 2 -- остальное — числом

local names: { string } = { "heart", "pearl" }
for _, item in Layout.loot do
	table.insert(names, item.id)
end

-- прямоугольник от руки
function Photo.area(w: number, h: number, wobble: number): string
	local a = wobble
	return `M{a} {a * 1.4} C{w * 0.3} {a * 0.4} {w * 0.7} {a * 1.8} {w - a} {a} C{w - a * 1.6} {h * 0.3} {w - a * 0.6} {h * 0.7} {w - a * 1.3} {h - a} C{w * 0.7} {h - a * 1.7} {w * 0.3} {h - a * 0.5} {a * 1.2} {h - a * 1.2} C{a * 0.6} {h * 0.7} {a * 1.7} {h * 0.3} {a} {a * 1.4} Z`
end

-- Что вынесли и почём, дорогое впереди. Жемчуг одной кучкой.
local function lootOf(s: Store.Snapshot): { Loot }
	local result = s.result
	local list: { Loot } = {}
	if not result then
		return list
	end
	local pearls = 0
	for _, got in s.pearls or {} do
		pearls += if got then 1 else 0
	end
	local full = Score.sum(result.items, true, pearls) == result.sum -- полная цена у Сердца, за которым ныряли
	for _, id in result.items do
		if Art.item[id] then
			table.insert(list, { id = id, price = if id == "heart" and not full then Config.prices.heartLoud else Score.price(id) })
		end
	end
	if pearls > 0 then
		table.insert(list, { id = "pearl", price = pearls * Config.hold.pearlValue })
	end
	table.sort(list, function(a: Loot, b: Loot): boolean
		return if a.price == b.price then a.id < b.id else a.price > b.price
	end)
	return list
end

-- later — отложить рисование: каждый кусок попадает в свой кадр.
function Photo.new(stage: Stage.Stage, parent: Frame, x: number, y: number, w: number, h: number, later: (fn: () -> ()) -> ()): Photo
	local unit = stage.screen.unit
	local cell = math.min((w - 28) / COLUMNS, 58 * unit)
	local size = cell * 0.8
	local price, caption, edge = 21 * unit, 32 * unit, 13 * unit

	local card = Ink.holder(parent, "Photo", x, y, w, h, 2)
	local paper: { Frame } = {}
	for i = 1, 4 do
		paper[i] = Ink.block(card, Ink.color.cream, 0, 0, 1, 1, 2)
	end
	local title = Ink.text(card, 0, 0, w, caption, math.round(30 * unit), Ink.color.ink, 6)
	local window = Ink.holder(card, "Window", edge, edge, w - edge * 2, 10, 3)
	local frame = Ink.sheet(window, "Edge", 1)
	local more = Ink.text(card, 0, 0, cell, size, math.round(27 * unit), Ink.color.ink, 6)
	later(function()
		-- булавка и немного штриха
		Ink.disc(card, Ink.color.ink, w / 2, 3, 9 * unit, 7)
		Ink.disc(card, Ink.color.gold, w / 2, 3, 6.6 * unit, 8)
		Ink.hatch(card, w - 58 * unit, h - 9, 4, 20 * unit, 4, Ink.color.creamDark)
		Ink.paint(Ink.holder(card, "Rim", 0, 0, w, h, 9), { { d = Photo.area(w, h, 1.6), ink = 4 } }, 1)
	end)

	local icons: { [string]: Frame } = {}
	local function icon(id: string): Frame
		local drawn = icons[id]
		if not drawn then
			drawn = Ink.draw(card, Art.thing(id) :: Ink.Picture, 0, 0, size / 100, 5)
			drawn.Visible = false
			icons[id] = drawn
		end
		return drawn
	end
	for _, id in names do
		later(function()
			icon(id)
		end)
	end
	local prices: { TextLabel } = {}
	for i = 1, MOST do
		prices[i] = Ink.text(card, 0, 0, cell, price, math.round(21 * unit), Ink.color.ink, 6)
	end

	-- окно выше, когда добычи мало
	local tall = 0
	local function open(rows: number)
		local below = rows * (size + price - 2) + caption + 8
		if tall == h - edge - below then
			return
		end
		tall = h - edge - below
		for i, b in { { 0, 0, w, edge }, { 0, edge, edge, tall }, { w - edge, edge, edge, tall }, { 0, edge + tall, w, h - edge - tall } } do
			paper[i].Position = UDim2.fromOffset(math.round(b[1]), math.round(b[2]))
			paper[i].Size = UDim2.fromOffset(math.ceil(b[3]), math.ceil(b[4]))
		end
		window.Size = UDim2.fromOffset(math.ceil(w - edge * 2), math.ceil(tall))
		Ink.redraw(frame, w - edge * 2, tall, { { d = Photo.area(w - edge * 2, tall, 1), ink = 3.2 } }, 1)
		title.Position = UDim2.fromOffset(0, math.round(edge + tall + 1))
	end
	later(function()
		open(1)
	end)

	local tallies: { TextLabel } = {}
	local self = {} :: Photo

	function self.show(_: Photo, snapshot: Store.Snapshot, text: string)
		local list = lootOf(snapshot)
		local shown = if #list > MOST then MOST - 1 else #list
		local cells = math.min(#list, MOST)
		local rows = math.max(1, math.ceil(cells / COLUMNS))
		open(rows)
		title.Text = text
		for _, drawn in icons do
			drawn.Visible = false
		end
		local function at(i: number): (number, number)
			local row, column = (i - 1) // COLUMNS, (i - 1) % COLUMNS
			local inRow = math.min(COLUMNS, cells - row * COLUMNS)
			return (w - inRow * cell) / 2 + column * cell, edge + tall + caption + row * (size + price - 2)
		end
		for i = 1, MOST do
			local item, label = if i <= shown then list[i] else nil, prices[i]
			label.Visible = item ~= nil
			if item then
				local cx, cy = at(i)
				local drawn = icon(item.id)
				drawn.Position = UDim2.fromOffset(math.round(cx + (cell - size) / 2), math.round(cy))
				drawn.Visible = true
				label.Position = UDim2.fromOffset(math.round(cx), math.round(cy + size - 3))
				label.Text = tostring(item.price)
			end
		end
		more.Visible = #list > shown
		if more.Visible then
			local cx, cy = at(MOST)
			more.Position = UDim2.fromOffset(math.round(cx), math.round(cy))
			more.Text = `+{#list - shown}`
		end
		local inset = GuiService:GetGuiInset()
		Place.window = stage.result.AbsolutePosition + inset + Vector2.new(x + w / 2, y + edge + tall / 2)
		Place.frame = Vector2.new(w - edge * 2, tall)
	end

	-- сколько раз сам нырнул, сказал «Вежливо» и ударил в гонг
	function self.count(_: Photo, numbers: { number }?)
		if #tallies == 0 and numbers then
			local s = 22 * unit
			for i, picture in { Art.mouth, Art.action.polite, Art.action.gong } do
				local tx = 8 + (i - 1) * s * 2
				Ink.draw(window, picture, tx, 7, s / 100, 5)
				local label = Ink.text(window, tx + s + 3, 7, s, s, math.round(s), Ink.color.cream, 6, 2.4)
				label.TextXAlignment = Enum.TextXAlignment.Left
				table.insert(tallies, label)
			end
		end
		for i, label in tallies do
			label.Text = if numbers then tostring(numbers[i]) else ""
		end
	end
	return self
end

return Photo
