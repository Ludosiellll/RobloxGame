--!strict
-- Итог: снимок команды с добычей и ценами, звёзды, монеты, полка трофеев, выбор уровня и «Ещё раз».

local GuiService = game:GetService("GuiService")

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Score = require("@game/ReplicatedStorage/Shared/core/Score")
local Art = require("./Art")
local Button = require("./Button")
local Ink = require("./Ink")
local Place = require("./Place")
local Stage = require("./Stage")
local Store = require("../Store")

type Ctx = Store.Ctx
type Profile = { coins: number, shelf: { [string]: number }, level: number }

local Results = {}

local SETTLE = 0.8 -- на итог всех переносят, до этого под чёрным экраном показывать нечего
local ARMED = 1.6 -- раньше «Ещё раз» не нажать: палец ещё лежит на кнопке действия
local STAR = 0.35

local function metal(light: string, dark: string): { [string]: string }
	local map = {}
	for name in Ink.color do
		map[name] = if name == "ink" then "ink" elseif name:sub(-4) == "Dark" or name == "maw" or name == "rust" then dark else light
	end
	return map
end

local PALE = metal("dim", "dimDark") -- ещё не вынесли ни разу
local METAL: { [number]: { [string]: string } } = {
	[2] = metal("bronze", "bronzeDark"),
	[3] = metal("silver", "silverDark"),
	[4] = metal("gold", "goldDark"),
}

local order: { string } = {}
for _, item in Layout.items do
	table.insert(order, item.id)
end
table.insert(order, "heart")

local shownFor: string? = nil
local profile: Profile = { coins = 0, shelf = {}, level = 1 }
local root: Frame? = nil
local stars: { { won: Frame, x: number, y: number, at: number } } = {}
local coins: { label: TextLabel, value: number }? = nil
local again: { face: Frame, hit: TextButton, fuse: Ink.Cord, w: number, y: number }? = nil
local rings: { [number]: Frame } = {}
local notes: Frame? = nil
local noted = false

local function area(w: number, h: number, wobble: number): string
	-- прямоугольник от руки
	local a = wobble
	return `M{a} {a * 1.4} C{w * 0.3} {a * 0.4} {w * 0.7} {a * 1.8} {w - a} {a} C{w - a * 1.6} {h * 0.3} {w - a * 0.6} {h * 0.7} {w - a * 1.3} {h - a} C{w * 0.7} {h - a * 1.7} {w * 0.3} {h - a * 0.5} {a * 1.2} {h - a * 1.2} C{a * 0.6} {h * 0.7} {a * 1.7} {h * 0.3} {a} {a * 1.4} Z`
end

-- ---------- снимок
type Loot = { picture: Ink.Picture, price: number }

-- Что вынесли и почём. Жемчуг одной кучкой.
local function loot(ctx: Ctx, result: any): { Loot }
	local s = ctx.store.snapshot
	local pearls = 0
	for _, got in s.pearls or {} do
		pearls += if got then 1 else 0
	end
	local full = Score.sum(result.items, true, pearls) == result.sum -- полная цена у Сердца, за которым ныряли
	local list: { Loot } = {}
	for _, id in result.items do
		local price = if id == "heart" and not full then Config.prices.heartLoud else Score.price(id)
		if Art.item[id] then
			table.insert(list, { picture = Art.item[id], price = price })
		end
	end
	if pearls > 0 then
		table.insert(list, { picture = Art.action.pearl, price = pearls * Config.hold.pearlValue })
	end
	return list
end

local function photo(stage: Stage.Stage, parent: Frame, x: number, y: number, w: number, h: number, items: { Loot }, title: string)
	local unit = stage.screen.unit
	local count = #items
	local perRow = math.max(6, math.ceil(count / 2))
	local rows = if count == 0 then 0 else math.ceil(count / perRow)
	local cell = math.min((w - 28) / perRow, 58 * unit)
	local price = 22 * unit
	local caption = 32 * unit
	local below = rows * (cell * 0.8 + price) + caption + 8
	local edge = 13 * unit
	local wide, tall = w - edge * 2, h - edge - below

	-- рамка из четырёх полос бумаги: в середине окно в мир
	local card = Ink.holder(parent, "Photo", x, y, w, h, 2)
	for _, b in {
		{ 0, 0, w, edge },
		{ 0, edge, edge, tall },
		{ w - edge, edge, edge, tall },
		{ 0, edge + tall, w, h - edge - tall },
	} do
		Ink.block(card, Ink.color.cream, math.round(b[1]), math.round(b[2]), math.ceil(b[3]), math.ceil(b[4]), 2)
	end
	-- булавка и немного штриха
	Ink.disc(card, Ink.color.ink, w / 2, 3, 9 * unit, 7)
	Ink.disc(card, Ink.color.gold, w / 2, 3, 6.6 * unit, 8)
	Ink.hatch(card, w - 58 * unit, h - 9, 4, 20 * unit, 4, Ink.color.creamDark)
	local window = Ink.holder(card, "Window", edge, edge, wide, tall, 3)
	Ink.paint(card, { { d = area(w, h, 1.6), ink = 4 } }, 1)
	Ink.paint(window, { { d = area(wide, tall, 1), ink = 3.2 } }, 1)
	local inset = GuiService:GetGuiInset()
	Place.window = stage.result.AbsolutePosition + inset + Vector2.new(x + edge + wide / 2, y + edge + tall / 2)
	notes = window

	-- подпись под снимком, как на карточке
	Ink.text(card, 0, edge + tall + 1, w, caption, math.round(33 * unit), Ink.color.ink, 6).Text = title
	for i, item in items do
		local r, c = (i - 1) // perRow, (i - 1) % perRow
		local inRow = math.min(perRow, count - r * perRow)
		local cx = (w - inRow * cell) / 2 + c * cell
		local cy = edge + tall + caption + r * (cell * 0.8 + price)
		local size = cell * 0.78
		Ink.draw(card, item.picture, cx + (cell - size) / 2, cy, size / 100, 5)
		Ink.text(card, cx, cy + size - 3, cell, price, math.round(23 * unit), Ink.color.ink, 6).Text = tostring(item.price)
	end
end

-- ---------- звёзды и монеты
local function starRow(parent: Frame, x: number, y: number, size: number, result: any, count: number)
	stars = {}
	local need = Config.score.starItems[math.clamp(count, 1, Config.maxPlayers)]
	local emblem: { Ink.Picture } = { Art.tub, Art.heart, Art.item.teatin }
	for i = 1, 3 do
		local sx = x + (i - 1) * size * 1.08
		Ink.draw(parent, Art.star, sx, y, size / 100, 2, PALE)
		local won = Ink.draw(parent, Art.star, sx, y, size / 100, 3)
		won.Visible = false
		if result.stars[i] then
			table.insert(stars, { won = won, x = sx, y = y, at = SETTLE + 0.4 + #stars * STAR })
		end
		-- за что эта звезда: уехать, Сердце, столько вещей
		local small = size * 0.44
		Ink.draw(parent, emblem[i], sx + size * 0.28, y + size * 0.72, small / 100, 4)
		if i == 3 then
			local label = Ink.text(parent, sx + size * 0.28 + small, y + size * 0.72, small, small, math.round(small * 0.95), Ink.color.cream, 5, 3)
			label.Text = tostring(need)
			label.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
end

local function coinRow(parent: Frame, right: number, y: number, size: number, earned: number)
	local w = size * 2.1
	Ink.draw(parent, Art.coin, right - w - size, y, size / 100, 3)
	local label = Ink.text(parent, right - w + 4, y, w, size, math.round(size * 0.98), Ink.color.cream, 4, 3)
	label.TextXAlignment = Enum.TextXAlignment.Left
	coins = { label = label, value = earned }
	-- всего накоплено, помельче
	local small = size * 0.62
	Ink.draw(parent, Art.coin, right - w - size * 0.2, y + size * 1.08, small * 0.8 / 100, 3)
	local total = Ink.text(parent, right - w + size * 0.42, y + size * 1.02, w, small, math.round(small), Ink.color.rope, 4, 3)
	total.TextXAlignment = Enum.TextXAlignment.Left
	total.Text = tostring(profile.coins)
end

-- ---------- полка
local function shelf(stage: Stage.Stage, parent: Frame, x: number, y: number, w: number, h: number)
	local holder = Ink.holder(parent, "Shelf", x, y, w, h, 2)
	local board = 9 * stage.screen.unit
	-- сколько полок, решает место: вещи должны выйти покрупнее
	local rows, size = 2, 0
	for try = 2, 3 do
		local fits = math.min((w - 20) / math.ceil(#order / try) * 0.9, (h - 8) / try - board - 5)
		if fits > size then
			rows, size = try, fits
		end
	end
	local rowH, columns = (h - 8) / rows, math.ceil(#order / rows)
	local cell = (w - 20) / columns
	local back: Ink.Picture = { { d = area(w, h, 2), fill = "hull", shade = "hullDark", cut = { 7, 7 }, ink = 4.6 } }
	for row = 1, rows do
		local edge = rowH * row
		-- щель между досками задней стенки
		table.insert(back, { d = `M8 {edge - rowH * 0.5} C{w * 0.3} {edge - rowH * 0.5 - 2} {w * 0.7} {edge - rowH * 0.5 + 2} {w - 10} {edge - rowH * 0.5}`, color = "hullDark", ink = 3 })
		table.insert(back, {
			d = `M4 {edge - board} C{w * 0.4} {edge - board - 2} {w * 0.6} {edge - board + 2} {w - 4} {edge - board} L{w - 4} {edge} L4 {edge} Z`,
			fill = "plank",
			shade = "plankDark",
			cut = { 0, board * 0.4 },
			ink = 3,
		})
	end
	Ink.paint(holder, back, 1)
	for row = 1, rows do
		Ink.hatch(holder, w - 40 * stage.screen.unit, rowH * row - board - 3, 4, rowH * 0.16, 38)
	end
	for i, id in order do
		local row, column = (i - 1) // columns, (i - 1) % columns
		local inRow = math.min(columns, #order - row * columns)
		local cx = 10 + (w - 20 - inRow * cell) / 2 + column * cell + (cell - size) / 2
		local cy = (row + 1) * rowH - board - size + 1
		local grade = Score.metal(profile.shelf[id] or 0)
		local paint = if grade == 0 then PALE else METAL[grade]
		Ink.draw(holder, Art.item[id], cx, cy, size / 100, 40, paint)
	end
end

-- ---------- уровни и «Ещё раз»
local function hitArea(holder: Frame): TextButton
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.Selectable = false
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 50
	hit.Parent = holder
	return hit
end

local function levels(ctx: Ctx, parent: Frame, x: number, y: number, size: number, chosen: number, open: number)
	rings = {}
	for i = 1, #Config.levels do
		local holder = Ink.holder(parent, "Level", x + (i - 1) * size * 1.1, y, size, size, 3)
		local free = i <= open
		Ink.paint(holder, if free then Art.port else Art.portShut, size / 100)
		if not free then
			continue
		end
		local ring = Ink.holder(holder, "Chosen", 0, 0, size, size, 40)
		Ink.disc(ring, Ink.color.ochre, size / 2, size / 2, size * 0.31, 1)
		ring.Visible = i == chosen
		rings[i] = ring
		Ink.text(holder, math.round(-size * 0.05), -1, size, size, math.round(size * 0.66), Ink.color.cream, 45, 2.4).Text = tostring(i)
		hitArea(holder).Activated:Connect(function()
			ctx.press("level", i)
			for n, r in rings do
				r.Visible = n == i
			end
		end)
	end
end

local function againButton(stage: Stage.Stage, parent: Frame, right: number, bottom: number, w: number, h: number)
	local sink = 5
	local x, y = right - w, bottom - h - sink
	local under = Ink.holder(parent, "Under", x, y + sink, w, h, 3)
	Ink.paint(under, { { d = area(w, h, 3), fill = "ink", ink = 5 } }, 1)
	local face = Ink.holder(parent, "Again", x, y, w, h, 4)
	Ink.paint(face, {
		{ d = area(w, h, 3), fill = "ochre", shade = "mustard", cut = { 6, 7 }, ink = 5 },
		{ round = { 14, h / 2, 4 }, fill = "leather", ink = 2.4 },
		{ round = { w - 15, h / 2, 4 }, fill = "leather", ink = 2.4 },
	}, 1)
	local text = Ink.text(face, 0, -2, w, h, math.round(h * 0.72), Ink.color.ink, 40)
	text.Text = stage.say("btn.again")
	-- фитиль: сколько осталось до следующего захода
	local fuse = Ink.holder(parent, "Fuse", x, y - 14, w, 10, 3)
	again = { face = face, hit = hitArea(face), fuse = Ink.cord(fuse, Ink.color.rope, 4, 1.8, 1), w = w, y = y }
end

-- Счётчики проверки: сколько раз сам нырнул, сказал «Вежливо» и ударил в гонг.
local function counters(stage: Stage.Stage, parent: Frame, row: any)
	local size = 24 * stage.screen.unit
	local x = 8
	for _, pair in { { Art.mouth, row.dives }, { Art.action.polite, row.polite }, { Art.action.gong, row.gong } } do
		Ink.draw(parent, pair[1], x, 7, size / 100, 5)
		local label = Ink.text(parent, x + size + 3, 7, size, size, math.round(size), Ink.color.cream, 6, 2.4)
		label.Text = tostring(pair[2])
		label.TextXAlignment = Enum.TextXAlignment.Left
		x += size * 2
	end
end

function Results.clear()
	if root then
		root:Destroy()
	end
	root, again, coins, notes, stars = nil, nil, nil, nil, {}
	Button.replace(nil)
end

local function build(ctx: Ctx, stage: Stage.Stage)
	local s = ctx.store.snapshot
	local result, run = s.result, s.run
	Results.clear()
	if not result then
		return
	end
	local screen = stage.screen
	local unit = screen.unit
	-- на большом экране не растягиваемся: всё собрано вокруг середины
	local w = screen.w - 24
	local h = math.min(screen.h - 16, w / 1.75)
	local x, y = (screen.w - w) / 2, (screen.h - h) / 2
	local page = Ink.holder(stage.result, "Result", 0, 0, screen.w, screen.h, 1)
	page.Visible = false
	root, noted = page, false

	local gap = 16 * unit
	local left = math.floor(w * 0.47)
	photo(stage, page, x, y, left, h, loot(ctx, result), stage.say(if result.win then "result.win" else "result.lose"))

	local rx, rw = x + left + gap, w - left - gap
	local star = math.min(rw * 0.19, h * 0.22)
	starRow(page, rx, y, star, result, run.count)
	coinRow(page, x + w, y + 4, star * 0.62, result.coins[ctx.store.id] or 0)

	local buttonH = math.max(50, 54 * unit)
	local bottom = y + h
	local top = y + star * 1.2 + gap * 0.5
	shelf(stage, page, rx, top, rw, bottom - buttonH - gap * 1.5 - top)

	local buttonW = math.min(rw * 0.42, 210 * unit)
	againButton(stage, page, x + w, bottom, buttonW, buttonH)
	local port = math.min((rw - buttonW - gap) / 5.5, buttonH)
	levels(ctx, page, rx, bottom - buttonH / 2 - port / 2 - 3, port, run.next, math.max(profile.level, run.level))
end

function Results.start(ctx: Ctx)
	ctx.net.get("Profile").OnClientEvent:Connect(function(data: any)
		if type(data) == "table" and type(data.shelf) == "table" then
			profile = { coins = tonumber(data.coins) or 0, shelf = data.shelf, level = tonumber(data.level) or 1 }
			shownFor = nil -- полка и монеты пришли позже итога: рисуем заново
		end
	end)
end

-- «Ещё раз»: палец, клавиша или геймпад. На сервер уходит один раз.
function Results.again(ctx: Ctx)
	local run, result = ctx.store.snapshot.run, ctx.store.snapshot.result
	if run and result and ctx.store.now() - run.start > ARMED and not table.find(result.again, ctx.store.id) then
		ctx.press("again")
	end
end

function Results.step(ctx: Ctx, stage: Stage.Stage)
	local run, result = ctx.store.snapshot.run, ctx.store.snapshot.result
	local key = if run and run.phase == "result" and result then `{run.id} {stage.version}` else nil
	if key ~= shownFor then
		shownFor = key
		if key then
			build(ctx, stage)
		else
			Results.clear()
		end
	end
	local page = root
	if not page or not run or not result then
		return
	end
	local t = ctx.store.now() - run.start
	page.Visible = t > SETTLE
	-- нажатие ловит Input, как и у остальных действий
	Button.replace(if t > SETTLE and again then again.hit else nil)
	local row = (ctx.store.snapshot :: any).metrics
	row = row and row[ctx.store.id]
	if row and notes and not noted then
		noted = true
		counters(stage, notes, row)
	end
	for _, star in stars do
		local k = math.clamp((t - star.at) / 0.25, 0, 1)
		star.won.Visible = k > 0
		star.won.Position = UDim2.fromOffset(math.round(star.x), math.round(star.y - math.sin(k * math.pi) * 14))
	end
	if coins then
		local k = math.clamp((t - SETTLE - 0.4) / 1.2, 0, 1)
		coins.label.Text = `+{math.floor(coins.value * k + 0.5)}`
	end
	local a = again
	if a then
		local pressed = table.find(result.again, ctx.store.id) ~= nil
		a.face.Position = UDim2.fromOffset(a.face.Position.X.Offset, math.round(a.y + (if pressed then 5 else 0)))
		local share = math.clamp((result.finish - ctx.store.now()) / math.max(1, result.finish - run.start), 0, 1)
		local lit = share > 0.03
		a.fuse.under.Visible, a.fuse.over.Visible = lit, lit
		if lit then
			Ink.setCord(a.fuse, { 2, 5, a.w * share * 0.5, 3, math.max(4, a.w * share - 2), 5 })
		end
	end
end

return Results
