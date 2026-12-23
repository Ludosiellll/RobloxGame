--!strict
-- Итог: снимок команды с добычей и ценами, звёзды, монеты, полка трофеев, выбор уровня и «Ещё раз».
-- Карточка рисуется один раз, по куску за кадр, пока идёт заход. На итоге в ней только меняются числа и видимость:
-- создать всё сразу — это тысяча рамок в одном кадре, телефон замирал.

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Score = require("@game/ReplicatedStorage/Shared/core/Score")
local Art = require("./Art")
local Button = require("./Button")
local Ink = require("./Ink")
local Photo = require("./Photo")
local Stage = require("./Stage")
local Store = require("../Store")
local Tag = require("./Tag")

type Ctx = Store.Ctx
type Profile = { coins: number, shelf: { [string]: number }, level: number }
type Trophy = { holder: Frame, size: number, drawn: { [number]: Frame }, grade: number }
type Ring = { holder: Frame, size: number, y: number, open: Frame?, shut: Frame?, chosen: Frame }
type Card = {
	page: Frame,
	photo: Photo.Photo?,
	stars: { { won: Frame, x: number, y: number } },
	need: TextLabel?,
	earned: TextLabel?,
	total: TextLabel?,
	trophies: { [string]: Trophy },
	rings: { Ring },
	again: { face: Frame, hit: TextButton, fuse: Ink.Cord, w: number, y: number }?,
	note: Tag.Tag?,
	noteX: number,
	noteY: number,
}

local Results = {}

local SETTLE = 0.8 -- на итог всех переносят, до этого под чёрным экраном показывать нечего
local ARMED = 1.6 -- раньше «Ещё раз» не нажать: палец ещё лежит на кнопке действия
local FILL = 0.5 -- к этому времени карточка заполнена: камере нужно окно снимка
local STAR = 0.35
local NOTE, NEWS = 2.5, 6 -- сколько видно объяснение и новость об уровне
local NEWS_AT = SETTLE + 1.6 -- после звёзд

local function metal(light: string, dark: string): { [string]: string }
	local map = {}
	for name in Ink.color do
		map[name] = if name == "ink" then "ink" elseif name:sub(-4) == "Dark" or name == "maw" or name == "rust" then dark else light
	end
	return map
end

local METAL: { [number]: { [string]: string } } = {
	[0] = metal("dim", "dimDark"), -- ещё не вынесли ни разу
	[2] = metal("bronze", "bronzeDark"),
	[3] = metal("silver", "silverDark"),
	[4] = metal("gold", "goldDark"),
}

local order: { string } = {}
for _, item in Layout.items do
	table.insert(order, item.id)
end
table.insert(order, "heart")

local profile: Profile = { coins = 0, shelf = {}, level = 1 }
local made = -1 -- для какого экрана нарисована карточка
local card: Card? = nil
local jobs: { () -> () } = {}
local shownFor: string? = nil
local ringsFor = ""
local noteKey: string? = nil
local noteUntil = 0
local picked: { level: number, at: number }? = nil

local function later(fn: () -> ())
	table.insert(jobs, fn)
end

local function work(n: number)
	for _ = 1, math.min(n, #jobs) do
		(table.remove(jobs, 1) :: () -> ())()
	end
end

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

-- ---------- звёзды и монеты
local function starRow(c: Card, x: number, y: number, size: number)
	-- за что звезда: уехать, Сердце, столько вещей
	for i, emblem in { Art.tub, Art.heart, Art.pile } do
		local sx = x + (i - 1) * size * 1.08
		later(function()
			Ink.draw(c.page, Art.star, sx, y, size / 100, 2, METAL[0])
			local won = Ink.draw(c.page, Art.star, sx, y, size / 100, 3)
			won.Visible = false
			c.stars[i] = { won = won, x = sx, y = y }
		end)
		later(function()
			local small = size * 0.5
			Ink.draw(c.page, emblem, sx + size * 0.25, y + size * 0.68, small / 100, 4)
			if i == 3 then
				local label = Ink.text(c.page, sx + size * 0.25 + small + 2, y + size * 0.7, small, small, math.round(small), Ink.color.cream, 5, 3)
				label.TextXAlignment = Enum.TextXAlignment.Left
				c.need = label
			end
		end)
	end
end

local function coinRow(c: Card, right: number, y: number, size: number)
	later(function()
		local w = size * 2.3
		Ink.draw(c.page, Art.coin, right - w - size, y, size / 100, 3)
		local earned = Ink.text(c.page, right - w + 4, y, w, size, math.round(size * 0.92), Ink.color.cream, 4, 3)
		-- всего накоплено, помельче
		local small = size * 0.62
		Ink.draw(c.page, Art.coin, right - w - size * 0.2, y + size * 1.08, small * 0.8 / 100, 3)
		local total = Ink.text(c.page, right - w + size * 0.42, y + size * 1.02, w, small, math.round(small * 0.95), Ink.color.rope, 4, 3)
		earned.TextXAlignment, total.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
		c.earned, c.total = earned, total
	end)
end

-- ---------- полка
local function paintTrophy(id: string, t: Trophy)
	local grade = Score.metal(profile.shelf[id] or 0)
	if t.grade == grade then
		return
	end
	local old = t.drawn[t.grade]
	if old then
		old.Visible = false
	end
	t.grade = grade
	local drawn = t.drawn[grade] or Ink.draw(t.holder, Art.item[id], 0, 0, t.size / 100, 1, METAL[grade])
	t.drawn[grade] = drawn
	drawn.Visible = true
end

local function shelf(stage: Stage.Stage, c: Card, x: number, y: number, w: number, h: number)
	local holder = Ink.holder(c.page, "Shelf", x, y, w, h, 2)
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
	later(function()
		Ink.paint(holder, { { d = Photo.area(w, h, 2), fill = "hull", shade = "hullDark", cut = { 7, 7 }, ink = 4.6 } }, 1)
	end)
	later(function()
		local back: Ink.Picture = {}
		local front = Ink.holder(holder, "Boards", 0, 0, w, h, 20)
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
		Ink.paint(front, back, 1)
		for row = 1, rows do
			Ink.hatch(front, w - 40 * stage.screen.unit, rowH * row - board - 3, 4, rowH * 0.16, 38)
		end
	end)
	for i, id in order do
		local row, column = (i - 1) // columns, (i - 1) % columns
		local inRow = math.min(columns, #order - row * columns)
		local cx = 10 + (w - 20 - inRow * cell) / 2 + column * cell + (cell - size) / 2
		local cy = (row + 1) * rowH - board - size + 1
		later(function()
			local trophy = { holder = Ink.holder(holder, id, cx, cy, size, size, 40), size = size, drawn = {}, grade = -1 }
			c.trophies[id] = trophy
			paintTrophy(id, trophy)
		end)
	end
end

-- ---------- уровни и «Ещё раз»
local function say(key: string, until_: number)
	noteKey, noteUntil = key, until_
end

-- Кольцо уровня: открытое выбирает его для всех, закрытое объясняет, почему закрыто.
function Results.level(ctx: Ctx, _stage: Stage.Stage, i: number)
	local run, now = ctx.store.snapshot.run, ctx.store.now()
	if i <= run.cap then
		picked = { level = i, at = now }
		ctx.press("level", i)
	else
		say(if i > math.max(profile.level, run.cap) then "level.locked" else "level.team", now + NOTE)
	end
end

-- Заколоченный иллюминатор.
local function shut(ring: Ring)
	if not ring.shut then
		local drawn = Ink.draw(ring.holder, Art.portShut, 0, 0, ring.size / 100, 1)
		drawn.Visible = false
		ring.shut = drawn
	end
end

local function levels(ctx: Ctx, stage: Stage.Stage, c: Card, x: number, y: number, size: number)
	for i = 1, #Config.levels do
		later(function()
			local holder = Ink.holder(c.page, `Level{i}`, x + (i - 1) * size * 1.1, y, size, size, 3)
			local open = Ink.draw(holder, Art.port, 0, 0, size / 100, 1)
			local chosen = Ink.holder(open, "Chosen", 0, 0, size, size, 40)
			Ink.disc(chosen, Ink.color.ochre, size / 2, size / 2, size * 0.31, 1)
			Ink.text(open, 0, -1, size, size, math.round(size * 0.6), Ink.color.cream, 45, 2.4).Text = tostring(i)
			c.rings[i] = { holder = holder, size = size, y = y, open = open, shut = nil, chosen = chosen }
			hitArea(holder).Activated:Connect(function()
				Results.level(ctx, stage, i)
			end)
		end)
		if i > 1 then
			later(function()
				shut(c.rings[i])
			end)
		end
	end
end

local function againButton(stage: Stage.Stage, c: Card, right: number, bottom: number, w: number, h: number)
	local sink = 5
	local x, y = right - w, bottom - h - sink
	later(function()
		local under = Ink.holder(c.page, "Under", x, y + sink, w, h, 3)
		Ink.paint(under, { { d = Photo.area(w, h, 3), fill = "ink", ink = 5 } }, 1)
		local face = Ink.holder(c.page, "Again", x, y, w, h, 4)
		Ink.paint(face, {
			{ d = Photo.area(w, h, 3), fill = "ochre", shade = "mustard", cut = { 6, 7 }, ink = 5 },
			{ round = { 14, h / 2, 4 }, fill = "leather", ink = 2.4 },
			{ round = { w - 15, h / 2, 4 }, fill = "leather", ink = 2.4 },
		}, 1)
		Ink.text(face, 0, -2, w, h, math.round(h * 0.62), Ink.color.ink, 40).Text = stage.say("btn.again")
		-- фитиль: сколько осталось до следующего захода
		local fuse = Ink.holder(c.page, "Fuse", x, y - 14, w, 10, 3)
		c.again = { face = face, hit = hitArea(face), fuse = Ink.cord(fuse, Ink.color.rope, 4, 1.8, 1), w = w, y = y }
	end)
end

-- Разложить карточку по экрану. Сами рисунки встают в очередь.
local function prepare(ctx: Ctx, stage: Stage.Stage)
	if card then
		card.page:Destroy()
	end
	Button.replace(nil)
	jobs, shownFor, ringsFor, made = {}, nil, "", stage.version
	local screen = stage.screen
	local unit = screen.unit
	-- на большом экране не растягиваемся: всё собрано вокруг середины
	local w = screen.w - 24
	local h = math.min(screen.h - 16, w / 1.75)
	local x, y = (screen.w - w) / 2, (screen.h - h) / 2
	local page = Ink.holder(stage.result, "Result", 0, 0, screen.w, screen.h, 1)
	page.Visible = false
	local c: Card = { page = page, stars = {}, trophies = {}, rings = {}, noteX = 0, noteY = 0 }
	card = c

	local gap = 16 * unit
	local left = math.floor(w * 0.47)
	later(function()
		c.photo = Photo.new(stage, page, x, y, left, h, later)
	end)
	local rx, rw = x + left + gap, w - left - gap
	local star = math.min(rw * 0.19, h * 0.22)
	starRow(c, rx, y, star)
	coinRow(c, x + w, y + 4, star * 0.62)

	local buttonH = math.max(50, 54 * unit)
	local bottom = y + h
	local top = y + star * 1.25 + gap * 0.5
	shelf(stage, c, rx, top, rw, bottom - buttonH - gap * 1.5 - top)

	local buttonW = math.min(rw * 0.42, 210 * unit)
	againButton(stage, c, x + w, bottom, buttonW, buttonH)
	local port = math.min((rw - buttonW - gap) / 5.5, buttonH)
	local portY = bottom - buttonH / 2 - port / 2 - 3
	levels(ctx, stage, c, rx, portY, port)
	later(function()
		c.note = Tag.new(page, "Note", "plain", 60)
		c.noteX, c.noteY = rx, portY - 10 -- выше фитиля
	end)
end

-- Поставить числа и вещи этого захода.
local function fill(ctx: Ctx, stage: Stage.Stage, c: Card)
	local s = ctx.store.snapshot
	local result, run = s.result, s.run
	if not result then
		return
	end
	noteKey, picked = nil, nil
	if c.photo then
		c.photo:show(s, stage.say(if result.win then "result.win" else "result.lose"))
	end
	for _, star in c.stars do
		star.won.Visible = false
	end
	if c.need then
		c.need.Text = tostring(Config.score.starItems[math.clamp(run.count, 1, Config.maxPlayers)])
	end
	if result.opened then
		noteKey, noteUntil = "result.nextLevel", run.start + NEWS_AT + NEWS
	end
end

local function hide(c: Card)
	c.page.Visible = false
	Button.replace(nil)
end

function Results.start(ctx: Ctx)
	ctx.net.get("Profile").OnClientEvent:Connect(function(data: any)
		if type(data) == "table" and type(data.shelf) == "table" then
			profile = { coins = tonumber(data.coins) or 0, shelf = data.shelf, level = tonumber(data.level) or 1 }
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

-- Кольца по снимку: выбрать уровень мог любой из команды.
local function stepRings(c: Card, run: any, result: any, now: number, t: number)
	local chosen = run.next
	if picked then
		if run.next == picked.level or now - picked.at > 1 then
			picked = nil
		else
			chosen = picked.level -- сервер ещё не ответил
		end
	end
	local mark = `{chosen} {run.cap} {#c.rings}`
	if mark ~= ringsFor then
		ringsFor = mark
		for i, ring in c.rings do
			local free = i <= run.cap
			if not free then
				shut(ring)
			end
			if ring.shut then
				ring.shut.Visible = not free
			end
			if ring.open then
				ring.open.Visible = free
			end
			ring.chosen.Visible = free and i == chosen
		end
	end
	local fresh = if result.opened then c.rings[result.opened] else nil
	if fresh then
		-- новый уровень подпрыгивает, пока о нём написано
		local hop = if t > NEWS_AT and t < NEWS_AT + NEWS and not Stage.calm() then math.abs(math.sin(t * 5)) * 8 else 0
		fresh.holder.Position = UDim2.fromOffset(fresh.holder.Position.X.Offset, math.round(fresh.y - hop))
	end
end

local function stepNote(c: Card, stage: Stage.Stage, now: number, t: number)
	local note = c.note
	if not note then
		return
	end
	local key = noteKey
	local on = key ~= nil and now < noteUntil and (key ~= "result.nextLevel" or t > NEWS_AT)
	note.holder.Visible = on
	if key and on then
		Tag.set(note, { stage.say(key) }, 24 * stage.screen.unit)
		Tag.place(note, c.noteX, c.noteY - note.h)
	end
end

function Results.step(ctx: Ctx, stage: Stage.Stage)
	local s = ctx.store.snapshot
	local run, result = s.run, s.result
	if made ~= stage.version then
		prepare(ctx, stage)
	end
	local c = card
	if not c then
		return
	end
	if run.phase ~= "result" or not result then
		if shownFor then
			shownFor = nil
			hide(c)
		end
		work(1)
		return
	end
	local now = ctx.store.now()
	local t = now - run.start
	if t < FILL then
		work(3) -- под чёрным экраном доделываем, что не успели
		return
	end
	work(#jobs) -- первая порция могла добавить ещё
	work(#jobs)
	local key = tostring(run.id)
	if key ~= shownFor then
		shownFor = key
		fill(ctx, stage, c)
	end
	for id, trophy in c.trophies do
		paintTrophy(id, trophy) -- полка приходит позже итога
	end
	if c.total then
		c.total.Text = tostring(profile.coins)
	end
	c.page.Visible = t > SETTLE
	-- нажатие ловит Input, как и у остальных действий
	Button.replace(if t > SETTLE and c.again then c.again.hit else nil)
	local row = (s :: any).metrics
	row = row and row[ctx.store.id]
	if c.photo then
		-- счётчики нужны на проверке с людьми, игроку они ни о чём не говорят
		c.photo:count(if row and not Config.autoAgain then { row.dives, row.polite, row.gong } else nil)
	end
	local nth = 0
	for i, star in c.stars do
		if result.stars[i] then
			local k = math.clamp((t - SETTLE - 0.4 - nth * STAR) / 0.25, 0, 1)
			nth += 1
			star.won.Visible = k > 0
			star.won.Position = UDim2.fromOffset(math.round(star.x), math.round(star.y - math.sin(k * math.pi) * 14))
		end
	end
	if c.earned then
		local k = math.clamp((t - SETTLE - 0.4) / 1.2, 0, 1)
		c.earned.Text = `+{math.floor((result.coins[ctx.store.id] or 0) * k + 0.5)}`
	end
	stepRings(c, run, result, now, t)
	stepNote(c, stage, now, t)
	local a = c.again
	if a then
		local pressed = table.find(result.again, ctx.store.id) ~= nil
		a.face.Position = UDim2.fromOffset(a.face.Position.X.Offset, math.round(a.y + (if pressed then 5 else 0)))
		local share = math.clamp((result.finish - now) / math.max(1, result.finish - run.start), 0, 1)
		local lit = share > 0.03
		a.fuse.under.Visible, a.fuse.over.Visible = lit, lit
		if lit then
			Ink.setCord(a.fuse, { 2, 5, a.w * share * 0.5, 3, math.max(4, a.w * share - 2), 5 })
		end
	end
end

return Results
