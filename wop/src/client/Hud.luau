--!strict
-- Экран базы: токены, поколение, записка, две кнопки. Поверх — страницы из Pages, подсказки и награды.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Economy = require("@game/ReplicatedStorage/Shared/core/Economy") :: any
local Guide = require("./Guide")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Nouns = require("@game/ReplicatedStorage/Shared/data/Nouns") :: any
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Hud = {}

-- Что страница получает для рисования.
export type Page = {
	f: Frame, w: number, h: number, arg: any,
	tick: (() -> ()) -> (), -- звать каждый кадр, пока страница открыта
	open: (name: string, arg: any?) -> (), close: () -> (), redraw: () -> (),
	title: (string) -> (),
}
local pages: { [string]: { title: string, draw: (Page) -> (), keep: boolean? } } = {}
for _, name in { "Menu", "Buy", "Floor", "Train", "Night", "Album", "Ladder", "Daily", "Week", "Shop", "Cage", "Dealer", "Gift", "Codes", "Settings", "Looks" } do
	local m = script.Parent.Pages:FindFirstChild(name)
	if m then
		pages[name:lower()] = (require :: any)(m)
	end
end

local base = Ui.layer("Base", 5)
local sheet = Ui.layer("Page", 10)
local over = Ui.layer("Over", 20)
local home = Ui.frame(base, 0, 0, 0, 0, nil, nil, { Name = "Home", Size = UDim2.fromScale(1, 1) })
local paper = Ui.frame(sheet, 0, 0, 0, 0, nil, nil, { Name = "Paper", Size = UDim2.fromScale(1, 1) })
local ticks: { () -> () } = {} -- база
local turns: { () -> () } = {} -- страница

Hud.page = nil :: string?
Hud.arg = nil :: any

local shownTokens = -1 -- что сейчас написано на счётчике: число доезжает до настоящего
local wallets: { TextLabel } = {}
local WALLET = Vector2.new(30, 300)

local function press(name: string, ...: any): () -> ()
	local args = table.pack(...)
	return function()
		State.go(name, table.unpack(args, 1, args.n))
	end
end
local function open(name: string, arg: any?): () -> ()
	return function()
		Hud.open(name, arg)
	end
end

------------------------------------------------------------------------------- база
local function meter(f: Frame, x: number, w: number, icon: string, text: string, k: number, bad: boolean)
	local color = if bad then C.bad else State.color()
	Ui.icon(f, x, 8, 17, icon, if bad then C.bad else C.dim)
	Ui.text(f, x + 21, 4, w - 22, 25, text, 15, if bad then C.bad else C.text, "bold", { Name = icon })
	local set = Ui.bar(f, x, 33, w - 8, 4, color)
	set(k)
end

local function bench(H: number)
	-- снизу слева: деньги и три числа базы
	local me = State.me
	local b = me.base
	local y = H - 98
	Ui.icon(home, 12, y + 2, 30, "token", State.color())
	local count = Ui.text(home, 48, y - 3, 150, 40, Ui.num(math.max(0, shownTokens)), 32, C.text, "black", { Name = "tokens" })
	Ui.make("UIStroke", count, { Color = C.plate, Thickness = 2.2, Transparency = 0.1 })
	table.insert(wallets, count)
	WALLET = Vector2.new(27, y + 17)
	local full = b.cap > 0 and b.bank >= b.cap * 0.25 and b.bank >= 20
	if full then
		local wide = 58 + Ui.measure("+" .. Ui.num(b.bank), 17, "bold")
		Ui.button(home, 12, y - 54, wide, 46, "+" .. Ui.num(b.bank), "plain", press("collect"), { icon = "bag", name = "collect", size = 17 })
	end
	local f = Ui.plate(home, 12, H - 52, 212, 44)
	f.Name = "Bench"
	meter(f, 10, 66, "compute", Ui.num(b.compute), math.min(1, math.log(b.compute + 1) / 12), false)
	meter(f, 76, 68, "power", `{math.max(0, math.round(b.watts / math.max(1, b.power) * 100))} %`, b.watts / math.max(1, b.power), b.watts > b.power)
	meter(f, 144, 66, "heat", `{math.max(0, math.round(b.heat / math.max(1, b.cool) * 100))} %`, b.heat / math.max(1, b.cool), b.heat > b.cool)
end

local function generation()
	-- сверху: поколение и полоса обучения. Нажал — страница обучения
	local me = State.me
	local x = Ui.top()
	local w = 226
	local ready = me.lessons ~= nil
	local b = Ui.make("TextButton", home, { Name = "train", Position = UDim2.fromOffset(x, 7), Size = UDim2.fromOffset(w, 46), Text = "", AutoButtonColor = false, BackgroundColor3 = if ready then State.color() else C.plate, BackgroundTransparency = if ready then 0 else Ui.CLEAR, round = 6 })
	b.Activated:Connect(function()
		State.play("tap")
		Hud.open("train")
	end)
	local ink = if ready then C.ink else C.text
	Ui.text(b, 12, 4, 130, 26, tr("Поколение {n}", { n = me.gen }), 17, ink, "bold", { Name = "gen" })
	local right = Ui.text(b, w - 112, 4, 100, 26, "", 15, if ready then C.ink else C.dim, "bold", Ui.RIGHT)
	local set, line = Ui.bar(b, 12, 33, w - 24, 5, if ready then C.ink else State.color())
	if ready then
		right.Text = tr("выбери урок")
		line.Visible = false
		Ui.text(b, 12, 23, w - 24, 18, tr("ИИ доучилась"), 13, C.ink, "body")
	elseif me.train then
		local t = me.train
		table.insert(ticks, function()
			local left = t.till - State.now()
			right.Text = if left > 0 then Ui.clock(left) else tr("почти")
			set((State.now() - t.from) / math.max(1, t.till - t.from))
		end)
	else
		right.Text = tr("начать")
		right.TextColor3 = State.color()
		set(0)
	end
	return x + w
end

-- Что сейчас идёт во Дворе: одна плашка, нажал — участвуешь.
local YARD: { [string]: { string } } = { boss = { "boss", "Босс Двора" }, tour = { "cup", "Турнир" }, night = { "moon", "Торговец" } }
local function yard(x: number, W: number)
	local y = State.yard
	local v = y and YARD[y.phase]
	if not y or not v or W - x < 240 or State.me.gen < (if y.phase == "night" then 5 else 4) then
		return
	end
	local b = Ui.make("TextButton", home, { Name = "yard", Position = UDim2.fromOffset(x + 8, 7), Size = UDim2.fromOffset(148, 46), Text = "", AutoButtonColor = false, BackgroundColor3 = C.plate, BackgroundTransparency = Ui.CLEAR, round = 6 })
	Ui.icon(b, 10, 11, 24, v[1], State.color())
	Ui.text(b, 42, 5, 104, 20, tr(v[2]), 14, C.text, "bold")
	local time = Ui.text(b, 42, 23, 100, 18, "", 13, C.dim, "body")
	table.insert(ticks, function()
		time.Text = tr("ещё {t}", { t = Ui.clock(y.till - State.now()) })
	end)
	b.Activated:Connect(function()
		State.play("tap")
		if y.phase == "night" then
			Hud.open("dealer")
		else
			State.go("join", y.phase)
		end
	end)
end

-- Записка на скотче: шаг обучения или ближайшая цель. Одна.
local function note(W: number)
	local n = Guide.note()
	if not n then
		return
	end
	local w = 214
	local lines = if Ui.measure(n.title, 16, "bold") > w - 52 then 2 else 1
	local h = 22 + lines * 20 + (if n.sub then 18 else 0)
	local f = Ui.frame(home, W - w - 16, 66, w, h, C.paper, 2, { Name = "Note", Rotation = 1.2 })
	Ui.frame(f, w / 2 - 34, -8, 68, 16, C.tape, 1, { Rotation = -3, BackgroundTransparency = 0.25, Name = "Tape" })
	local tick = Ui.frame(f, 13, 13, 18, 18, nil, 3)
	Ui.make("UIStroke", tick, { Color = C.ink, Thickness = 2 })
	Ui.text(f, 42, 10, w - 52, lines * 20 + 4, n.title, 16, C.ink, "bold", { TextWrapped = true, Name = "Goal" })
	if n.sub then
		Ui.text(f, 42, 14 + lines * 20, w - 52, 18, n.sub, 13, C.soft, "body")
	end
	if n.k then
		local set, line = Ui.bar(f, 0, h - 4, w, 4, C.ink)
		line.BackgroundColor3 = C.ink
		set(n.k)
	end
	if n.act then
		local hit = Ui.make("TextButton", f, { Name = "goal", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
		hit.Activated:Connect(n.act)
	end
end

-- Обида: твоего бойца держит другой игрок.
local function grudge()
	local g = State.me.grudge
	if not g or State.now() > g.till then
		return
	end
	local title = tr("Твой «{p}» у {n}", { p = g.p, n = g.nick })
	local w = math.clamp(Ui.measure(title, 15, "bold") + 24, 190, 300)
	local f = Ui.plate(home, 12, 66, w, 84)
	f.Name = "Grudge"
	Ui.text(f, 12, 6, w - 24, 24, title, 15, C.text, "bold")
	Ui.button(f, 10, 32, w - 20, 44, tr("Отбить"), "plain", press("revenge"), { icon = "cage", name = "revenge" })
end

local function rung(): string
	local me = State.me
	return tr("лестница, ступень {n}", { n = me.rung + 1 })
end

Hud.queued = nil :: number? -- с какого времени ищем соперника
local function keys(W: number, H: number)
	local me = State.me
	local jump = if State.touch then 104 else 12
	local pad = UserInputService.GamepadEnabled and not State.touch
	local seen = Guide.allows
	local wide = seen("duel")
	local mw, dw = 282, 150
	local total = mw + (if wide then dw + 10 else 0)
	local left, right = 236, W - jump
	local x = math.max(left, math.min((W - total) / 2, right - total))
	if x + total > right then
		mw -= x + total - right
	end
	Ui.button(home, x, H - 74, mw, 66, tr("Написать промпт"), "main", function()
		Hud.story()
	end, { icon = "pen", sub = rung(), name = "story", size = Ui.fit(tr("Написать промпт"), mw - 60, 22, "black") })
	if wide then
		if me.busy == "queue" then
			local b = Ui.button(home, x + mw + 10, H - 74, dw, 66, tr("Ищу…"), "plain", press("queue", false), { name = "queue", size = 19, sub = tr("нажми, чтобы не ждать") })
			local title = (b :: any).Cap.Title :: TextLabel
			local from = Hud.queued or State.now()
			Hud.queued = from
			table.insert(ticks, function()
				title.Text = tr("Ищу, {n} с", { n = math.max(0, math.ceil(8 - (State.now() - from))) })
			end)
		else
			Hud.queued = nil
			Ui.button(home, x + mw + 10, H - 74, dw, 66, tr("В бой"), "plain", press("queue", true), { icon = "fight", name = "queue", size = 21, sub = tr("против людей") })
		end
	end
	if pad then
		Ui.text(home, x, H - 92, 200, 16, tr("X — написать, Y — в бой"), 13, C.dim)
	end
end

-- Вызов от человека: одна плашка сверху, ответ одним нажатием.
Hud.call = nil :: any -- письмо offer/challenge
local function call(W: number)
	local o = Hud.call
	if not o or o.till < State.now() then
		return
	end
	local title = tr("{n} зовёт на бой", { n = o.nick })
	local w = 400
	local f = Ui.plate(home, (W - w) / 2, 64, w, 60)
	f.Name, f.BackgroundTransparency = "Call", 0.05
	Ui.frame(f, 0, 0, 7, 60, State.color(o.ai), 3)
	Ui.text(f, 20, 7, w - 200, 26, title, Ui.fit(title, w - 206, 17, "black", 12), C.text, "black")
	local time = Ui.text(f, 20, 31, w - 200, 20, "", 14, C.dim)
	table.insert(ticks, function()
		local left = o.till - State.now()
		time.Text = tr("ждёт {n} с", { n = math.max(0, math.ceil(left)) })
		if left <= 0 then
			Hud.call = nil
			f.Visible = false
		end
	end)
	Ui.button(f, w - 178, 5, 118, 50, tr("Принять"), "main", function()
		Hud.call = nil
		State.go("accept", o.user)
	end, { name = "accept", size = 18 })
	Ui.button(f, w - 54, 5, 48, 50, "", "plain", function()
		Hud.call = nil
		f:Destroy()
	end, { name = "refuse", icon = "close", size = 18 })
end

local signs = ""
local function sign(): string
	local me = State.me
	local b = me.base
	local g = Guide.note()
	return table.concat({
		State.screen, me.gen, if me.lessons then 1 else 0, if me.train then me.train.till else 0, b.bank // math.max(1, b.cap // 40), b.compute, b.watts, b.power, b.heat, b.cool, me.rung, me.busy or "", me.fights, me.step,
		if me.grudge then me.grudge.p else "", if State.yard then State.yard.phase else "", if g then g.title .. (g.sub or "") .. tostring(g.k) else "", me.daily.gift,
	}, "|")
end
local function drawBase(force: boolean?)
	local on = State.screen == "base" or State.screen == "page"
	Ui.show("Base", State.screen == "base")
	if not on or not State.me then
		return
	end
	local s = sign()
	if s == signs and not force then
		return
	end
	signs = s
	Ui.clear(home)
	table.clear(ticks)
	table.clear(wallets)
	local W, H = Ui.size()
	if shownTokens < 0 then
		shownTokens = State.me.tokens
	end
	bench(H)
	if Guide.allows("train") then
		local x = generation()
		yard(x, W - 70)
	end
	grudge()
	note(W)
	call(W)
	keys(W, H)
	if Guide.allows("menu") then
		local gift = State.now() >= State.me.daily.gift
		local m = Ui.button(home, W - 66, 7, 54, 48, "", "plain", open("menu"), { icon = "menu", name = "menu", size = 22 })
		if gift then
			Ui.frame(m, 42, -4, 15, 15, State.color(), 8, { Name = "Dot" })
		end
	end
end

--------------------------------------------------------------------------- страницы
local function drawPage()
	Ui.clear(paper)
	table.clear(turns)
	local name = Hud.page
	Ui.show("Page", name ~= nil)
	if not name then
		return
	end
	local W, H = Ui.size()
	local p = pages[name]
	-- комната темнеет целиком, окна посреди экрана нет
	Ui.frame(paper, -300, -200, W + 600, H + 400, C.veil, nil, { BackgroundTransparency = 0.07, Name = "Veil", Active = true })
	local x, top = Ui.top()
	local bar = math.max(54, top + 6)
	local title = Ui.text(paper, x, 0, W - x - 230, bar, tr(p.title), 26, C.text, "black", { Name = "Title" })
	Ui.button(paper, W - 66, 6, 54, 46, "", "plain", Hud.back, { icon = "close", name = "back", size = 20 })
	local money = Ui.text(paper, W - 236, 0, 158, bar, Ui.num(math.max(0, shownTokens)), 21, C.text, "black", { TextXAlignment = Enum.TextXAlignment.Right, Name = "tokens" })
	local coin = Ui.icon(paper, 0, bar / 2 - 12, 24, "token", State.color())
	local function place()
		coin.Position = UDim2.fromOffset(W - 84 - Ui.measure(money.Text, 21, "black") - 26, bar / 2 - 12)
	end
	place()
	table.insert(turns, place)
	table.insert(wallets, money)
	local w, h = W - 24, H - bar - 12
	local f = Ui.frame(paper, 12, bar + 4, w, h, nil, nil, { Name = "Body" })
	local P: Page = {
		f = f, w = w, h = h, arg = Hud.arg,
		tick = function(fn)
			table.insert(turns, fn)
		end,
		open = Hud.open, close = Hud.back, redraw = drawPage,
		title = function(s)
			title.Text = s
			title.TextSize = Ui.fit(s, W - x - 230, 26, "black", 16)
		end,
	}
	p.draw(P)
	if UserInputService.GamepadEnabled then
		GuiService:Select(paper)
	end
end
function Hud.open(name: string, arg: any?)
	if not pages[name] then
		return
	end
	local fresh = Hud.page ~= name
	Hud.page, Hud.arg = name, arg
	if State.screen == "base" or State.screen == "page" then
		State.screen = "page"
		drawBase()
		drawPage()
		if fresh then
			State.play("open", 1, 0.6)
			local body = paper:FindFirstChild("Body") :: Frame?
			if body then
				Ui.rise(body, 18)
			end
		end
		State.changed()
	end
end
function Hud.back()
	if Hud.page then
		Hud.page = nil
		State.play("back")
		if State.screen == "page" then
			State.screen = "base"
		end
		drawPage()
		drawBase(true)
		State.changed()
	end
end
-- Матч начался: страница закрывается молча.
function Hud.drop()
	Hud.page = nil
	drawPage()
end

---------------------------------------------------------------------- тосты и награды
local toasts: { Frame } = {}
function Hud.toast(text: string, icon: string?)
	local W = Ui.size()
	local size = Ui.fit(text, math.min(W - 60, 560) - 34 - (if icon then 28 else 0), 17, "bold", 13)
	local w = Ui.measure(text, size, "bold") + 34 + (if icon then 28 else 0)
	for i, t in toasts do
		if i <= #toasts - 1 then
			t:Destroy()
		end
	end
	toasts = { toasts[#toasts] }
	local f = Ui.frame(over, (W - w) / 2, 62, w, 40, C.plate, 6, { BackgroundTransparency = 0.05, Name = "Toast" })
	if icon then
		Ui.icon(f, 13, 9, 22, icon, State.color())
	end
	Ui.text(f, if icon then 43 else 16, 0, w - 20, 40, text, size, C.text, "bold")
	local old = toasts[1]
	if old and old.Parent then
		Ui.tween(old, 0.2, { Position = old.Position + UDim2.fromOffset(0, 46) })
	end
	table.insert(toasts, f)
	f.Position -= UDim2.fromOffset(0, 70)
	Ui.tween(f, 0.3, { Position = f.Position + UDim2.fromOffset(0, 70) }, Enum.EasingStyle.Back)
	task.delay(3.4, function()
		if f.Parent then
			Ui.tween(f, 0.25, { Position = f.Position - UDim2.fromOffset(0, 110) })
			task.wait(0.26)
			f:Destroy()
		end
	end)
end

-- Токены вылетают из точки (в единицах экрана) и летят в кошелёк.
local flights: { { o: ImageLabel, from: Vector2, mid: Vector2, t: number } } = {}
function Hud.fly(n: number, x: number?, y: number?)
	local W, H = Ui.size()
	local from = Vector2.new(x or W / 2, y or H * 0.45)
	for i = 1, math.clamp(math.floor(4 + math.log(math.max(1, n)) * 1.6), 5, 18) do
		local o = Ui.icon(over, from.X - 13, from.Y - 13, 26, "token", State.color())
		o.Name = "Flying"
		local a = i * 2.4
		table.insert(flights, { o = o, from = from, mid = from + Vector2.new(math.cos(a), math.sin(a)) * (46 + i * 5), t = -i * 0.035 })
	end
	State.play("coins")
end
local function flying(dt: number)
	for i = #flights, 1, -1 do
		local f = flights[i]
		f.t += dt / 0.85
		if f.t >= 1 then
			f.o:Destroy()
			table.remove(flights, i)
		elseif f.t > 0 then
			local goal = if State.screen == "page" then Vector2.new(select(1, Ui.size()) - 150, 26) else WALLET
			local t = f.t
			local p = if t < 0.35 then f.from:Lerp(f.mid, 1 - (1 - t / 0.35) ^ 3) else f.mid:Lerp(goal, ((t - 0.35) / 0.65) ^ 2)
			f.o.Position = UDim2.fromOffset(p.X - 13, p.Y - 13)
		end
	end
end

-- Награда: крупное число посреди экрана и токены в кошелёк. r — { tokens, word?, stars?, why? }.
function Hud.reward(r: any)
	local W, H = Ui.size()
	local y = H * 0.32
	local n = r.tokens or 0
	if n > 0 then
		local text = "+" .. Ui.num(n)
		local l = Ui.text(over, W / 2 - 200, y - 34, 400, 68, text, 56, State.color(), "black", { TextXAlignment = Enum.TextXAlignment.Center, Name = "Gain" })
		Ui.make("UIStroke", l, { Color = C.plate, Thickness = 4 })
		if r.why then
			local w = Ui.text(l, 0, 62, 400, 24, tr(r.why), 16, C.text, "bold", Ui.MIDDLE)
			Ui.make("UIStroke", w, { Color = C.plate, Thickness = 2 })
		end
		Ui.pop(l, 0.4)
		task.delay(0.55, Hud.fly, n, W / 2, y)
		task.delay(1.5, function()
			Ui.tween(l, 0.2, { TextTransparency = 1 })
			task.wait(0.22)
			l:Destroy()
		end)
	end
end

---------------------------------------------------------------------------- наружу
-- Есть ли железо лучше того, что стоит на этом месте, и пускает ли его этаж.
function Hud.improves(slot: string): boolean
	local now = Hardware.byId[State.me.base.slots[slot]]
	return now ~= nil and now.tier < Economy.tier(now.kind, State.me.base.floors) and now.tier < (if now.kind == "compute" then 12 else 5)
end
-- Сервер называет слово основой («собак»). Показываем, как его писал сам игрок.
function Hud.word(key: string): string
	local stems = { key }
	for _, n in Nouns do
		if n.id == key then
			stems = n.stems
		end
	end
	for _, a in State.me.album do
		for _, w in Text.words(a.p) do
			for _, s in stems do
				if Text.starts(Text.tokens(w)[1] or "", s) then
					return w
				end
			end
		end
	end
	for _, s in stems do
		if Text.latin(s) == (State.lang == "en") then
			return s
		end
	end
	return key
end
Hud.story = function()
	State.go("story")
end
-- Страница перерисовывается, только когда поменялось что-то своё; где печатают (keep) — никогда.
local version = 0
function Hud.draw(force: boolean?)
	drawBase(force)
	if Hud.page and State.screen == "page" and (force or version ~= State.version) and not pages[Hud.page].keep then
		version = State.version
		drawPage()
	end
end
function Hud.step(dt: number)
	local me = State.me
	if not me then
		return
	end
	if shownTokens ~= me.tokens and shownTokens >= 0 then
		-- пока токены летят, число ждёт первых
		if #flights == 0 or flights[1].t > 0.8 or me.tokens < shownTokens then
			local d = me.tokens - shownTokens
			shownTokens = if math.abs(d) < 2 then me.tokens else shownTokens + d * math.min(1, dt * 9)
		end
		for _, l in wallets do
			l.Text = Ui.num(math.max(0, shownTokens))
		end
	end
	if State.screen == "base" then
		for _, fn in ticks do
			fn()
		end
	elseif State.screen == "page" then
		for _, fn in table.clone(turns) do
			fn()
		end
	end
	flying(dt)
end
Ui.onSize(function()
	if State.me then
		signs = ""
		Hud.draw(true)
	end
end)

return Hud
