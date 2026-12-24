--!strict
-- Экран базы: токены и железо снизу слева, поколение сверху, записка на скотче, две кнопки.
local UserInputService = game:GetService("UserInputService")

local Gain = require("./Gain")
local Guide = require("./Guide")
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Home = {}
local base = Ui.layer("Base", 5)
local home = Ui.frame(base, 0, 0, 0, 0, nil, nil, { Name = "Home", Size = UDim2.fromScale(1, 1) })
local ticks: { () -> () } = {}
Home.open = function(_name: string, _arg: any?) end -- ставит Hud
Home.story = function()
	State.go("story")
end

local function press(name: string, ...: any): () -> ()
	local args = table.pack(...)
	return function()
		State.go(name, table.unpack(args, 1, args.n))
	end
end

local function meter(f: Frame, x: number, w: number, icon: string, text: string, k: number, bad: boolean)
	local color = if bad then C.bad else State.color()
	Ui.icon(f, x, 52, 17, icon, if bad then C.bad else C.dim)
	Ui.text(f, x + 21, 48, w - 22, 25, text, 15, if bad then C.bad else C.text, "bold", { Name = icon })
	local set = Ui.bar(f, x, 76, w - 8, 4, color)
	set(k)
end

local function bench(H: number)
	-- снизу слева: деньги и три числа базы
	local me = State.me
	local b = me.base
	local f = Ui.plate(home, 12, H - 96, 212, 88)
	f.Name = "Bench"
	Ui.icon(f, 10, 9, 28, "token", State.color())
	Gain.wallets.base = Ui.text(f, 46, 3, 160, 40, Ui.num(math.max(0, Gain.shown)), 30, C.text, "black", { Name = "tokens" })
	Gain.goal = Vector2.new(36, H - 73)
	local full = b.cap > 0 and b.bank >= b.cap * 0.12 and b.bank >= 20
	if full then
		local wide = 58 + Ui.measure("+" .. Ui.num(b.bank), 17, "bold")
		Ui.button(home, 12, H - 150, wide, 48, "+" .. Ui.num(b.bank), "plain", press("collect"), { icon = "bag", name = "collect", size = 17 })
	end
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
		Home.open("train")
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
			Home.open("dealer")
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
	local title = tr("Твой боец в клетке у {n}", { n = g.nick })
	local w = math.clamp(math.max(Ui.measure(title, 14, "bold"), Ui.measure(g.p, 14, "mono")) + 24, 200, 270)
	local f = Ui.plate(home, 12, 66, w, 104)
	f.Name = "Grudge"
	Ui.text(f, 12, 5, w - 24, 22, title, Ui.fit(title, w - 24, 14, "bold", 11), C.text, "bold")
	Ui.text(f, 12, 26, w - 24, 22, g.p, Ui.fit(g.p, w - 24, 14, "mono", 11), State.color(), "mono")
	Ui.button(f, 10, 52, w - 20, 44, tr("Отбить"), "plain", press("revenge"), { icon = "cage", name = "revenge" })
end

local function rung(): string
	local me = State.me
	return tr("лестница, ступень {n}", { n = me.rung + 1 })
end

Home.queued = nil :: number? -- с какого времени ищем соперника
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
		Home.story()
	end, { icon = "pen", sub = rung(), name = "story", size = Ui.fit(tr("Написать промпт"), mw - 60, 22, "black") })
	if wide then
		if me.busy == "queue" then
			local b = Ui.button(home, x + mw + 10, H - 74, dw, 66, tr("Ищу…"), "plain", press("queue", false), { name = "queue", size = 19, sub = tr("нажми, чтобы не ждать") })
			local title = (b :: any).Cap.Title :: TextLabel
			local from = Home.queued or State.now()
			Home.queued = from
			table.insert(ticks, function()
				title.Text = tr("Ищу, {n} с", { n = math.max(0, math.ceil(8 - (State.now() - from))) })
			end)
		else
			Home.queued = nil
			Ui.button(home, x + mw + 10, H - 74, dw, 66, tr("В бой"), "plain", press("queue", true), { icon = "fight", name = "queue", size = 21, sub = tr("против людей") })
		end
	end
	if pad then
		for name, key in { story = "X", queue = "Y" } :: { [string]: string } do -- кнопка геймпада на самой кнопке
			local b = home:FindFirstChild(name) :: GuiObject?
			if b then
				Ui.text(Ui.frame(b, -7, -9, 26, 26, C.label, 7, { ZIndex = 5 }), 0, 0, 26, 26, key, 15, C.ink, "black", Ui.MIDDLE)
			end
		end
	end
end

-- Вызов от человека: одна плашка сверху, ответ одним нажатием.
Home.call = nil :: any -- письмо offer/challenge
local function call(W: number)
	local o = Home.call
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
			Home.call = nil
			f.Visible = false
		end
	end)
	Ui.button(f, w - 178, 5, 118, 50, tr("Принять"), "main", function()
		Home.call = nil
		State.go("accept", o.user)
	end, { name = "accept", size = 18 })
	Ui.button(f, w - 54, 5, 48, 50, "", "plain", function()
		Home.call = nil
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
function Home.draw(force: boolean?)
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
	local W, H = Ui.size()
	if Gain.shown < 0 then
		Gain.shown = State.me.tokens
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
		local m = Ui.button(home, W - 66, 7, 54, 48, "", "plain", function()
			Home.open("menu")
		end, { icon = "menu", name = "menu", size = 22 })
		if gift then
			Ui.frame(m, 42, -4, 15, 15, State.color(), 8, { Name = "Dot" })
		end
	end
end

function Home.step()
	for _, fn in ticks do
		fn()
	end
end

return Home
