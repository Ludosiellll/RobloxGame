--!strict
-- Экран: бумажные карточки снизу, кнопки по бокам, полоски боя сверху. Всё меряется в своих единицах и растягивается под экран.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Arena = require("./Arena")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Portrait = require("./Portrait")
local Rivals = require("@game/ReplicatedStorage/Shared/Rivals")
local Sound = require("./Sound")
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("./Ui")
local Work = require("@game/ReplicatedStorage/Shared/core/Work")

local tr, C = State.tr, Ui.C
local Hud = {}
-- что делают кнопки, решает Main
Hud.on = {} :: { [string]: (...any) -> () }
Hud.dock = 0 -- доля экрана под нижней карточкой
Hud.roof = 0 -- и под верхней полосой
Hud.result = nil :: any
Hud.duel = nil :: any
Hud.work = function(): any
	return nil
end

local gui = Ui.make("ScreenGui", nil, { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })
local root = Ui.make("Frame", gui, { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
local scale = Ui.make("UIScale", root, {})
local page = Ui.make("Frame", root, { Name = "Page", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
local notes = Ui.make("Frame", root, { Name = "Notes", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9 })
local W, H = 1000, 520
local ticks: { () -> () } = {} -- что в этой странице меняется каждый кадр
local card: Frame? = nil

local function on(name: string, ...: any): () -> ()
	local args = table.pack(...)
	return function()
		Sound.play("pop", 1.1, 0.5)
		Hud.on[name](table.unpack(args, 1, args.n))
	end
end

local function measure()
	local s = gui.AbsoluteSize
	local k = math.clamp(math.min(s.X / 1000, s.Y / 420), 0.6, 1.4)
	scale.Scale = k
	W, H = s.X / k, s.Y / k
	root.Size = UDim2.fromOffset(W, H)
end

local function bottom(w: number, h: number): Frame
	w = math.min(w, W - 20)
	local f = Ui.frame(page, (W - w) / 2, H - h - 10, w, h, C.paper, 22)
	f.Name = "Card"
	f.Active = true
	card = f
	return f
end
local function middle(w: number, h: number): Frame
	w = math.min(w, W - 20)
	h = math.min(h, H - 12)
	local f = Ui.frame(page, (W - w) / 2, (H - h) / 2, w, h, C.paper, 22)
	f.Name = "Card"
	f.Active = true
	card = nil
	return f
end

local function comma(v: number): string
	local s = tostring(v)
	return if State.lang == "ru" then (s:gsub("%.", ",")) else s
end
local function coins(n: number): string
	return tr("{n} токенов", { n = n })
end

----------------------------------------------------------------------- первая встреча
local function pick()
	local f = bottom(900, 176)
	Ui.text(f, 20, 8, 860, 34, tr("Кем будет твоя ИИ?"), 25, C.ink, true)
	local w = (f.Size.X.Offset - 52) / 2
	for i, key in { "gpd", "claw" } do
		local a = Numbers.ais[key]
		local b = Ui.button(f, 20 + (i - 1) * (w + 12), 46, w, 118, "", if key == "gpd" then C.mint else Color3.fromHex("#ffdccb"), C.ink, on("pick", key))
		b.Name = "pick-" .. key
		Ui.text(b, 16, 6, w - 32, 32, a.name, 25, C.ink, true)
		Ui.text(b, 16, 37, w - 32, 36, tr(a.about), 16, C.ink, false, { TextYAlignment = Enum.TextYAlignment.Top })
		Ui.text(b, 16, 74, w - 32, 20, tr("Плюс: ") .. tr(a.plus), 15, C.green, true)
		Ui.text(b, 16, 94, w - 32, 20, tr("Минус: ") .. tr(a.minus), 15, C.brick, true)
	end
end

-------------------------------------------------------------------------- мастерская
local TIPS = { "злой кот", "огненный дракон", "робот с лазером", "гигантская пицца", "ледяной рыцарь", "чайник ниндзя" }
local LINES = { "context", "size", "training", "gpu" }

local function side(left: boolean, list: { any })
	for i, b in list do
		local x = if left then 10 else W - 176
		local o = Ui.button(page, x, 52 + (i - 1) * 48, 166, 42, b[2], b[4] or C.paper, b[5] or C.ink, on(b[1], b[3]), 17)
		o.Name = b[1]
	end
end
local function chip(x: number, text: string, w: number, color: Color3?): TextLabel
	local f = Ui.frame(page, x, 8, w, 34, color or C.paper, 14)
	return Ui.text(f, 12, 0, w - 24, 34, text, 18, C.ink, true, { TextWrapped = false })
end
local function purse()
	local me = State.me
	local c = chip(10, coins(me.coins), 166)
	c.Name = "coins"
	if me.cups > 0 or me.version > 1 then
		chip(184, tr("Кубков: {n}", { n = me.cups }), 140)
	end
	Ui.button(page, W - 116, 8, 106, 34, if State.mute then tr("Без звука") else tr("Звук"), C.paper, C.soft, on("mute"), 15)
end

local function promptBox(f: Frame, y: number, hint: string, button: string, name: string, most: () -> number, check: (string) -> string?): TextBox
	local w = f.Size.X.Offset
	local go: TextButton
	local count = Ui.text(f, 34, y + 50, w - 60, 20, "", 15, C.soft, true)
	local function look()
		local s = Text.trim(State.draft)
		local n, m = #Text.words(s), most()
		local bad = if n > m then tr("Контекст переполнен, убери слов: {n}", { n = n - m }) elseif n > 0 then check(s) else nil
		count.Text = bad or tr("Слов в контексте: {n} из {m}", { n = n, m = m })
		count.TextColor3 = if bad then C.brick else C.soft
		local ok = n > 0 and not bad
		go.BackgroundColor3 = if ok then C.red else C.off
		go.Active = ok
		go.AutoButtonColor = ok
		return ok
	end
	local function send()
		if look() then
			Sound.play("pop", 0.8)
			Hud.on[name](Text.trim(State.draft))
		end
	end
	local box = Ui.box(f, 18, y, w - 36 - 166, 48, hint, Config.promptLimit, send, function(s)
		if s ~= State.draft then
			State.draft = s
			Hud.on.typed()
		end
		look()
	end)
	box.Name = "prompt"
	go = Ui.button(f, w - 18 - 156, y, 156, 48, button, C.red, C.white, send, 21)
	go.Name = "send"
	box.Text = State.draft
	look()
	return box
end

local function upgrades(f: Frame, y: number)
	local me = State.me
	local w = (f.Size.X.Offset - 36 - 24) / 4
	if me.up.context + me.up.size + me.up.training + me.up.gpu >= 16 then
		Ui.text(f, 20, y + 6, f.Size.X.Offset - 330, 52, tr("Модель прокачана целиком. Новая версия начнёт прокачку заново, но токенов будет на 10 % больше всегда."), 16, C.ink)
		Ui.button(f, f.Size.X.Offset - 298, y + 4, 280, 56, tr("Выпустить версию {n}", { n = me.version + 1 }), C.sun, C.ink, on("version"), 20).Name = "version"
		return
	end
	for i, line in LINES do
		local u, l = Numbers.upgrades[line], me.up[line]
		local cost = u.cost[l + 2]
		local can = cost ~= nil and me.coins >= cost
		local more = if line == "context" and me.ai == "claw" then 2 else 0
		local b = Ui.button(f, 18 + (i - 1) * (w + 8), y, w, 66, "", if can then C.mint else C.sand, C.ink, on("up", line))
		b.Name = "up-" .. line
		b.Active, b.AutoButtonColor = can, can
		Ui.text(b, 10, 4, w - 20, 22, tr(u.name), 17, C.ink, true, { TextWrapped = false })
		local now = u.val[l + 1] + more
		Ui.text(b, 10, 25, w - 20, 17, tr(u.what), 13, C.soft, false, { TextWrapped = false })
		Ui.text(b, 10, 42, w * 0.5, 20, if cost then `{comma(now)} → {comma(u.val[l + 2] + more)}` else comma(now), 16, C.ink, true, { TextWrapped = false })
		Ui.text(b, w * 0.4, 42, w * 0.6 - 10, 20, if cost then coins(cost) else tr("максимум"), 14, if can then C.teal else C.soft, true, { TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	end
end

local function lab()
	local me = State.me
	local new = me.fights == 0
	local today = Work.day(math.floor(State.now()))
	local index, daily = Work.daily(today)
	local f = bottom(980, if new or State.daily then 118 else 192)
	local w = f.Size.X.Offset
	if State.daily then
		Ui.text(f, 20, 8, w - 150, 32, tr(daily.text), 19, C.ink, true, { TextWrapped = false })
		Ui.button(f, w - 118, 8, 100, 32, tr("Назад"), C.sand, C.ink, on("lab"), 16)
	else
		local r = Rivals.at(me.rung)
		local prompt = tr(r.prompt)
		local hidden = Text.words(prompt)
		Ui.text(f, 20, 8, w - 40, 32, tr("Соперник {n}: {nick}", { n = me.rung + 1, nick = r.nick }), 19, C.ink, true, { TextWrapped = false })
		local about = if me.seen == me.rung then tr("Его промпт: «{p}»", { p = prompt }) else tr("Его ИИ {ai}, слов в промпте: {n}, первое «{p}»", { ai = Numbers.ais[r.ai].name, n = #hidden, p = hidden[1] })
		Ui.text(f, w * 0.4, 8, w * 0.6 - 20, 32, about, 16, C.soft, true, { TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	end
	promptBox(f, 42, tr("Например: ") .. tr(TIPS[me.fights % #TIPS + 1]), tr("Создать"), "make", function()
		return me.words
	end, function(s)
		return if State.daily and not Work.fits(index, s) then tr(daily.hint) else nil
	end)
	if not new and not State.daily then
		upgrades(f, 116)
	end
	purse()
	if not new and not State.daily then
		local done = me.day == today
		side(true, { { "walk", tr("Гулять") }, { "album", tr("Альбом: {n}", { n = #me.album }) }, { "shop", tr("Магазин") } })
		side(false, { { "queue", if me.queued then tr("Не искать") else tr("Бой с людьми"), not me.queued, C.red, C.white }, { "work", tr("Взять заказ") }, { "daily", if done then tr("Задание сделано") else tr("Задание дня"), nil, if done then C.paper else C.sun } })
	end
end

------------------------------------------------------------------------------- бой
local function bars(s: Arena.Show)
	local w = math.min(330, W / 2 - 84)
	for i = 1, 2 do
		local r = if i == 1 then s.m.a else s.m.b
		local x = if i == 1 then 10 else W - w - 10
		local f = Ui.frame(page, x, 8, w, 62, C.paper, 14)
		local mine = r.user == State.user
		Ui.text(f, 12, 3, w - 24, 21, if mine then tr("Ты") else r.nick, 17, if mine then C.teal else C.ink, true, { TextWrapped = false })
		local back = Ui.frame(f, 12, 25, w - 24, 13, C.line, 7)
		local hp = Ui.frame(back, 0, 0, w - 24, 13, C.red, 7)
		local shield = Ui.frame(back, 0, 0, 0, 5, C.sky, 3)
		Ui.text(f, 12, 39, w - 24, 20, r.prompt, 14, C.soft, false, { TextWrapped = false })
		table.insert(ticks, function()
			local a = s.F.who[i]
			hp.Size = UDim2.fromOffset((w - 24) * math.max(0, a.hp / a.hpMax), 13)
			shield.Size = UDim2.fromOffset((w - 24) * math.min(1, a.shield / 60), 5)
		end)
	end
end

local function patches(s: Arena.Show)
	local me = s.mine :: number
	local left = s.F.who[me].patches
	local f = bottom(820, if left > 0 then 104 else 44)
	local w = f.Size.X.Offset
	if left > 0 then
		local words = { "щит", "лечение", "быстрее", "больше", "ракета" }
		local cw = (w - 36 - 32) / 5
		for i, word in words do
			Ui.button(f, 18 + (i - 1) * (cw + 8), 8, cw, 38, "+ " .. tr(word), C.sand, C.ink, on("patch", tr(word)), 17).Name = "patch-" .. i
		end
		local box: TextBox
		local function send()
			if #Text.words(box.Text) > 0 then
				Hud.on.patch(Text.trim(box.Text))
				box.Text = ""
			end
		end
		box = Ui.box(f, 18, 52, w - 36 - 186, 44, tr("Допиши промпт прямо в бою"), Config.patchLimit, send)
		box.Name = "patch"
		Ui.button(f, w - 18 - 178, 52, 178, 44, tr("Дописать ({n})", { n = left }), C.red, C.white, send, 19)
	else
		Ui.text(f, 18, 0, w - 36, 44, tr("Видеокарты заняты. Дальше боец сам."), 17, C.soft, true, { TextXAlignment = Enum.TextXAlignment.Center })
	end
	table.insert(ticks, function()
		if s.F.who[me].patches ~= left or s.F.win then
			Hud.draw()
		end
	end)
end

local function fight()
	local s = Arena.own()
	if s then
		bars(s)
		if s.F.win then
			card = nil
		else
			patches(s)
		end
	end
end

----------------------------------------------------------------------------- итоги
local function row(f: Frame, y: number, list: { any })
	local w, gap = 220, 12
	local x = (f.Size.X.Offset - #list * w - (#list - 1) * gap) / 2
	for i, b in list do
		Ui.button(f, x + (i - 1) * (w + gap), y, w, 46, b[2], if i == 1 then C.red else C.sand, if i == 1 then C.white else C.ink, on(b[1], b[3]), 19).Name = b[1]
	end
end
local function res()
	local r = Hud.result
	local lines: { string } = {}
	local title, buttons
	if r.kind == "fight" then
		local s = Arena.own()
		title = if r.win then tr("Победа!") else tr("В этот раз сильнее {nick}", { nick = r.foe.nick })
		table.insert(lines, tr("Токенов: +{n}", { n = r.gain }) .. (if r.daily and r.win then ". " .. tr("Дней подряд: {n}", { n = r.streak }) else ""))
		if not r.win and not r.daily then
			table.insert(lines, tr("Его промпт: «{p}». Теперь можно написать ответ.", { p = r.foe.prompt }))
		end
		local f = if s then s.F.who[s.mine or 1].f else nil
		if f and #f.glitches > 0 then
			local list = {}
			for _, g in f.glitches do
				table.insert(list, tr(g))
			end
			table.insert(lines, tr("Галлюцинации: {list}. Их убирает «Обучение».", { list = table.concat(list, ", ") }))
		end
		buttons = { { "lab", if not r.win then tr("Переписать промпт") elseif r.daily then tr("К соперникам") else tr("Следующий соперник"), r.daily and not r.win } }
	elseif r.kind == "work" then
		title = tr("Заказ сдан, оценка {n} из 5", { n = r.stars })
		table.insert(lines, tr("Заказчик: «{t}»", { t = tr(if r.stars > 2 then Numbers.orders[r.order][2] else "Открыл. Закрыл. Оно моргает.") }))
		table.insert(lines, tr("Токенов: +{n}. Багов убито {a}, в код пролезло {b}.", { n = r.tokens, a = r.hit, b = r.eaten }))
		buttons = { { "lab", tr("К бойцам") }, { "work", tr("Ещё заказ") } }
	else
		title = if r.win then tr("Бой с {nick} за тобой", { nick = r.foe }) else tr("Бой выиграл {nick}", { nick = r.foe })
		if r.left then
			table.insert(lines, tr("Соперник ушёл."))
		end
		table.insert(lines, tr("Счёт {a} : {b}. Токенов: +{n}", { a = r.score[1], b = r.score[2], n = r.gain }) .. (if r.cups ~= 0 then ", " .. tr("кубков: {n}", { n = (if r.cups > 0 then "+" else "") .. r.cups }) else ""))
		buttons = { { "queue", tr("Ещё бой"), true }, { "lab", tr("К ноутбуку") } }
	end
	local f = bottom(760, 104 + #lines * 24)
	local w = f.Size.X.Offset
	Ui.text(f, 18, 8, w - 36, 36, title, 26, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	for i, l in lines do
		local n = utf8.len(l) or 0
		Ui.text(f, 18, 20 + i * 24, w - 36, 24, l, if n > 84 then 14 else 17, C.soft, false, { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	end
	row(f, f.Size.Y.Offset - 56, buttons)
	purse()
end

------------------------------------------------------------------------------ заказ
Hud.ask = nil :: any
local function work()
	local f = bottom(760, if Hud.ask then 108 else 52)
	local w = f.Size.X.Offset
	if Hud.ask then
		Ui.text(f, 18, 6, w - 36, 40, tr(Hud.ask[1]), 19, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center })
		for i = 1, 2 do
			Ui.button(f, 18 + (i - 1) * ((w - 48) / 2 + 12), 50, (w - 48) / 2, 48, tr(Hud.ask[1 + i][1]), C.sand, C.ink, on("answer", i), 18).Name = "answer-" .. i
		end
	else
		Ui.text(f, 18, 0, w - 36, 52, if UserInputService.TouchEnabled then tr("Бей жуков, пока они не добежали до ИИ.") else tr("Бей жуков мышкой или клавишей, на которой они сидят."), 18, C.soft, true, { TextXAlignment = Enum.TextXAlignment.Center })
	end
	local t = Ui.frame(page, W / 2 - 170, 8, 340, 34, C.paper, 14)
	local back = Ui.frame(t, 12, 11, 180, 12, C.line, 6)
	local bar = Ui.frame(back, 0, 0, 180, 12, C.teal, 6)
	local count = Ui.text(t, 204, 0, 130, 34, "", 16, C.ink, true, { TextWrapped = false })
	table.insert(ticks, function()
		local o = Hud.work()
		if o then
			bar.Size = UDim2.fromOffset(180 * math.max(0, 1 - o.t / Work.TIME), 12)
			count.Text = tr("убито: {n}", { n = o.hit })
		end
	end)
	Ui.button(page, 10, 8, 120, 34, tr("Бросить"), C.paper, C.soft, on("quit"), 16).Name = "quit"
end

------------------------------------------------------------------------ бой с людьми
local function clock(x: number, y: number, till: number): TextLabel
	local l = Ui.text(page, x, y, 60, 44, "", 30, C.white, true, { TextXAlignment = Enum.TextXAlignment.Center })
	Ui.make("UIStroke", l, { Color = C.ink, Thickness = 3 })
	table.insert(ticks, function()
		l.Text = tostring(math.max(0, math.ceil(till - State.now())))
	end)
	return l
end
local function duel()
	local d = Hud.duel
	if not d then
		return
	end
	local s = Arena.own()
	if d.state == "fight" then
		if s then
			bars(s)
			if s.F.win then
				card = nil
			else
				patches(s)
			end
		end
		return
	end
	local mine = if d.sides[1].user == State.user then 1 else 2
	local me, foe = d.sides[mine], d.sides[3 - mine]
	local head = Ui.frame(page, W / 2 - 230, 8, 460, 44, C.paper, 16)
	Ui.text(head, 14, 0, 160, 44, tr("Ты"), 20, C.teal, true)
	Ui.text(head, 180, 0, 100, 44, `{me.wins} : {foe.wins}`, 26, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center })
	Ui.text(head, 286, 0, 160, 44, foe.nick, 20, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	if d.state == "write" then
		clock(W / 2 - 30, 54, d.till)
		if me.ready then
			local f = bottom(620, 60)
			Ui.text(f, 18, 0, f.Size.X.Offset - 36, 60, tr("Промпт сдан. {nick} ещё пишет.", { nick = foe.nick }), 20, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center })
		else
			local f = bottom(900, 120)
			local w = f.Size.X.Offset
			local line = if foe.last then tr("Раунд {n}. В прошлый раз он написал: «{p}»", { n = d.round, p = foe.last }) else tr("Раунд {n}. Чужой промпт увидишь после боя.", { n = d.round })
			Ui.text(f, 20, 6, w - 40, 34, line, 18, C.ink, true, { TextWrapped = false })
			local box = promptBox(f, 42, tr("Кто выйдет на клавиатуру?"), tr("Сдать"), "write", function()
				return d.words + (if State.me.ai == "claw" then 2 else 0)
			end, function()
				return nil
			end)
			if not UserInputService.TouchEnabled then
				box:CaptureFocus()
			end
		end
	else
		local f = bottom(760, 92)
		for i, x in { me, foe } do
			Ui.text(f, 18, 8 + (i - 1) * 38, f.Size.X.Offset - 36, 36, `{if i == 1 then tr("Ты") else x.nick}: {x.last or ""}`, 19, if i == 1 then C.teal else C.ink, true, { TextWrapped = false })
		end
	end
	Ui.button(page, 10, 8, 120, 34, tr("Сдаться"), C.paper, C.soft, on("leave"), 16).Name = "leave"
end

--------------------------------------------------------------------------- прогулка
local function walk()
	purse()
	local me = State.me
	side(true, { { "lab", tr("К ноутбуку"), nil, C.sun } })
	side(false, { { "queue", if me.queued then tr("Не искать") else tr("Бой с людьми"), not me.queued, C.red, C.white } })
	local d = State.stage
	if d and (d.state == "write" or d.state == "fight") then
		local f = bottom(620, 92)
		local w = f.Size.X.Offset
		Ui.text(f, 18, 4, w - 36, 32, tr("Кто победит? Угадаешь: +{n} токенов", { n = Config.duelPay.guess }), 18, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center })
		for i = 1, 2 do
			Ui.button(f, 18 + (i - 1) * ((w - 48) / 2 + 12), 38, (w - 48) / 2, 44, `{d.sides[i].nick}  ({d.guess[i]})`, if Hud.guessed == d.round .. ":" .. i then C.sun else C.sand, C.ink, on("guess", i, d.round), 18).Name = "guess-" .. i
		end
	end
end
Hud.guessed = nil :: string?

----------------------------------------------------------------------------- альбом
local albumAt = 0
local function album()
	local me = State.me
	local f = middle(960, 470)
	local w, h = f.Size.X.Offset, f.Size.Y.Offset
	Ui.text(f, 22, 10, 400, 40, tr("Альбом бойцов"), 26, C.ink, true)
	Ui.button(f, w - 132, 12, 114, 38, tr("Назад"), C.sand, C.ink, on("lab"), 18).Name = "back"
	local pages = math.max(1, math.ceil(#me.album / 8))
	albumAt = math.clamp(albumAt, 0, pages - 1)
	if pages > 1 then
		for i, d in { -1, 1 } do
			Ui.button(f, w - 330 + (i - 1) * 96, 12, 90, 38, if d < 0 then "←" else "→", C.sand, C.ink, function()
				albumAt = (albumAt + d) % pages
				Hud.draw()
			end, 20)
		end
	end
	Ui.text(f, 22, 46, w - 40, 24, if #me.album > 0 then tr("Нажми на бойца, чтобы собрать его заново.") else tr("Пока пусто."), 16, C.soft)
	local cw, ch = (w - 44 - 30) / 4, (h - 78 - 26) / 2
	for i = 1, 8 do
		local a = me.album[albumAt * 8 + i]
		if a then
			local x, y = (i - 1) % 4, (i - 1) // 4
			local b = Ui.button(f, 22 + x * (cw + 10), 76 + y * (ch + 10), cw, ch, "", C.sand, C.ink, on("again", a.p))
			b.Name = "page-" .. i
			b.ClipsDescendants = true
			Portrait.draw(b, a.p, a.h, me.ai, UDim2.new(1, 0, 1, -46), albumAt * 8 + i)
			Ui.text(b, 10, ch - 46, cw - 20, 24, a.p, 16, C.ink, true, { TextWrapped = false })
			Ui.text(b, 10, ch - 24, cw - 20, 20, tr("побед {w} из {n}", { w = a.w, n = a.n }), 13, C.soft, false, { TextWrapped = false })
		end
	end
end

---------------------------------------------------------------------------- магазин
local shopTab = "goods"
local prices: { [string]: string } = {}
local function price(item: Config.Item): string
	if item.id == 0 or item.id == "" then
		return tr("Скоро")
	end
	if not prices[item.key] then
		prices[item.key] = "…"
		task.spawn(function()
			local ok, text = pcall(function(): string
				if item.kind == "sub" then
					return (MarketplaceService:GetSubscriptionProductInfoAsync(item.id) :: any).DisplayPrice
				end
				local kind = if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
				return `{(MarketplaceService:GetProductInfoAsync(item.id, kind) :: any).PriceInRobux} Robux`
			end)
			prices[item.key] = if ok and text then text else tr("Купить")
			if State.mode == "shop" then
				Hud.draw()
			end
		end)
	end
	return prices[item.key]
end
local LOOKS: { any } = { { "skin", "Облики ИИ", Config.skins, "skins" }, { "board", "Клавиатуры", Config.boards, "boards" }, { "cheer", "Победы", Config.cheers, "cheers" } }
local function shop()
	local me = State.me
	local f = middle(960, 470)
	local w, h = f.Size.X.Offset, f.Size.Y.Offset
	Ui.button(f, w - 132, 12, 114, 38, tr("Назад"), C.sand, C.ink, on("lab"), 18).Name = "back"
	for i, t in { { "goods", "Магазин" }, { "skin", "Облики ИИ" }, { "board", "Клавиатуры" }, { "cheer", "Победы" } } do
		local b = Ui.button(f, 22 + (i - 1) * 168, 12, 160, 38, tr(t[2]), if shopTab == t[1] then C.sun else C.sand, C.ink, function()
			shopTab = t[1]
			Sound.play("pop", 1.1, 0.5)
			Hud.draw()
		end, 17)
		b.Name = "tab-" .. t[1]
	end
	local cw, ch = (w - 44 - 30) / 4, (h - 66 - 44) / 2
	if shopTab == "goods" then
		for i, item in Config.shop do
			local x, y = (i - 1) % 4, (i - 1) // 4
			local b = Ui.frame(f, 22 + x * (cw + 10), 60 + y * (ch + 10), cw, ch, if item.kind == "sub" then C.mint else C.sand, 16)
			Ui.text(b, 14, 8, cw - 28, 30, tr(item.name), 22, C.ink, true, { TextWrapped = false })
			Ui.text(b, 14, 40, cw - 28, ch - 94, tr(item.about), 15, C.ink, false, { TextYAlignment = Enum.TextYAlignment.Top })
			local own = me.owns[item.key]
			local soon = item.id == 0 or item.id == ""
			Ui.button(b, 14, ch - 50, cw - 28, 40, if own then tr("Есть") else price(item), if own or soon then C.off else C.red, if own or soon then C.soft else C.white, on("buy", item.key), 18).Name = "buy-" .. item.key
		end
		Ui.text(f, 22, h - 32, w - 44, 24, tr("Силу в бою с людьми купить нельзя: там у всех поровну слов и уровней."), 15, C.soft)
	else
		for _, look in LOOKS do
			if look[1] == shopTab then
				local open = me.owns[look[4]]
				for i, o in look[3] do
					local x, y = (i - 1) % 4, (i - 1) // 4
					local on_ = me[look[1]] == o.key
					local free = open or o.key == "own"
					local b = Ui.button(f, 22 + x * (cw + 10), 60 + y * (ch + 10), cw, ch, "", if on_ then C.sun else C.sand, C.ink, on("look", look[1], o.key, free, look[4]))
					b.Name = "look-" .. o.key
					Ui.text(b, 14, 8, cw - 28, 28, tr(o.name), 20, C.ink, true, { TextWrapped = false })
					if look[1] == "skin" then
						Portrait.mascot(b, me.ai, o.key, UDim2.new(1, 0, 1, -66), UDim2.fromOffset(0, 34), i)
					elseif look[1] == "board" then
						for n = 0, 11 do
							local s = (cw - 28 - 18) / 4
							Ui.frame(b, 14 + (n % 4) * (s + 6), 44 + (n // 4) * 32, s, 27, Color3.fromHex(if n == 0 then o.hot elseif n == 3 or n == 8 then o.soft else o.plain), 7)
						end
					end
					Ui.text(b, 14, ch - 30, cw - 28, 22, if on_ then tr("Выбрано") elseif free then tr("Выбрать") else tr("Закрыто"), 15, C.soft, true)
				end
			end
		end
	end
end

local PAGES: { [string]: () -> () } = { pick = pick, lab = lab, fight = fight, res = res, work = work, duel = duel, walk = walk, album = album, shop = shop }

function Hud.draw()
	measure()
	-- пишут — не выдёргиваем поле из-под пальцев
	local focus = UserInputService:GetFocusedTextBox()
	local again = focus ~= nil and focus:IsDescendantOf(page) and State.mode ~= "fight"
	Ui.clear(page)
	table.clear(ticks)
	card = nil
	if State.me or State.mode == "wait" then
		local fn = PAGES[State.mode]
		if fn then
			fn()
		end
	end
	if State.me and State.me.queued then
		local q = Ui.frame(page, W / 2 - 130, 8, 260, 34, C.sun, 14)
		Ui.text(q, 12, 0, 236, 34, tr("Ищу соперника"), 18, C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center })
	end
	if again then
		local box = page:FindFirstChild("prompt", true)
		if box and box:IsA("TextBox") then
			box:CaptureFocus()
		end
	end
	for _, fn in ticks do
		fn()
	end
end

------------------------------------------------------------------------- короткие вести
local queueY: { Frame } = {}
function Hud.toast(text: string)
	local n = utf8.len(text) or 20
	local w = math.clamp(n * 10 + 44, 200, W - 40)
	local f = Ui.frame(notes, (W - w) / 2, 78, w, 42, C.ink, 14)
	Ui.text(f, 16, 0, w - 32, 42, text, 18, C.white, true, { TextXAlignment = Enum.TextXAlignment.Center })
	for _, o in queueY do
		o.Position += UDim2.fromOffset(0, 48)
	end
	table.insert(queueY, f)
	task.delay(3.2, function()
		table.remove(queueY, table.find(queueY, f) or 1)
		f:Destroy()
	end)
end

local lift = 0
function Hud.step()
	for _, fn in ticks do
		fn()
		if not card and #ticks == 0 then
			break
		end
	end
	-- клавиатура телефона закрыла бы поле: карточка поднимается над ней
	local up = 0
	if card and UserInputService.OnScreenKeyboardVisible then
		local top = UserInputService.OnScreenKeyboardPosition.Y
		up = math.max(0, (gui.AbsolutePosition.Y + gui.AbsoluteSize.Y - top) / scale.Scale)
	end
	if card and up ~= lift then
		lift = up
		card.Position = UDim2.fromOffset(card.Position.X.Offset, H - card.Size.Y.Offset - 10 - up)
	end
	Hud.roof = if State.mode == "fight" or State.mode == "duel" then 78 / H elseif State.mode == "work" then 58 / H elseif State.mode == "pick" then 0 else 48 / H
	Hud.dock = if card then (card.Size.Y.Offset + 14) / H else 0
end

function Hud.start()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	measure()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		Hud.draw()
	end)
	GuiService.TouchControlsEnabled = false
end

return Hud
