--!strict
-- Обучение: запуск, ожидание с тремя будущими уроками, выбор урока (карточки под плёнкой) и что ИИ уже умеет.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Lessons = require("@game/ReplicatedStorage/Shared/data/Lessons")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local seen = 0 -- у какого поколения плёнку уже сняли
local ICON: { [string]: string } = { context = "pen", params = "up", accuracy = "check", patches = "bag", word = "album", tokens = "token", shadow = "shadow", fame = "star" }
local PERK: { [string]: string } = { miner = "token", wide = "bag", haggle = "shop", quick = "clock", handy = "broom", calm = "cool", climber = "ladder", scholar = "album", lucky = "gift" }

local PAINT = { "white", "blue", "gold" } -- редкость видно по цвету листа
local RARE = { "обычный", "необычный", "редкий" }

local function describe(card: any): (string, string, string)
	if card.kind == "word" then
		return tr("Слово «{w}»", { w = tr(card.key) }), tr("Это слово сразу станет сильнее"), "album"
	end
	local x = Lessons.by[card.key]
	return tr(x.name), tr(x.about), ICON[card.key] or PERK[card.key] or "learn"
end

local function lessons(P: any)
	local me = State.me
	P.title(tr("Чему научить ИИ?"))
	local gap = 12
	local w = math.min(270, (P.w - gap * 2) / 3)
	local h = math.min(330, P.h - 6)
	local from = (P.w - w * 3 - gap * 2) / 2
	local fresh = seen ~= me.gen
	seen = me.gen
	local rare = false -- все обычные: про редкость сказать нечего
	for _, card in me.lessons do
		rare = rare or card.rarity > 1
	end
	for i, card in me.lessons do
		local name, about, icon = describe(card)
		local s = Ui.sticker(P.f, from + (i - 1) * (w + gap), (P.h - h) / 2, w, h, 0, PAINT[math.clamp(card.rarity, 1, 3)])
		s.Name = `lesson-{i}`
		s.ClipsDescendants = true
		Ui.pic(s, 10, 6, 62, icon)
		if rare then
			Ui.text(s, 76, 0, w - 90, 64, tr(RARE[math.clamp(card.rarity, 1, 3)]), 20, C.ink, "bold", Ui.RIGHT)
		end
		local lines = Ui.lines(name, 24, "black", w - 32)
		Ui.text(s, 14, 68, w - 26, lines * 31, name, 24, C.ink, "black", { TextWrapped = true })
		Ui.story(s, 14, 72 + lines * 31, w - 26, h - 148 - lines * 31, about, 20, C.ink, "body")
		Ui.button(s, 10, h - 74, w - 20, 62, tr("Научить"), "plain", function()
			State.play("learn")
			State.go("lesson", i)
			P.close()
			State.told("say", tr("ИИ выучила: {name}", { name = name }), icon)
		end, { name = `learn-{i}`, size = 26, tilt = 0, paint = "main" })
		if fresh then
			-- лист лежит рубашкой вверх; рубашка сползает
			local film = Ui.board(s, 0, 0, w, h, "orange", { name = "Film" })
			film.ZIndex = 8
			Ui.text(film, 0, 0, w, h - 6, "?", 90, C.ink, "black", Ui.MIDDLE)
			s.Position += UDim2.fromOffset(0, 330)
			Ui.tween(s, 0.4, { Position = s.Position - UDim2.fromOffset(0, 330) }, Enum.EasingStyle.Back, (i - 1) * 0.09)
			Ui.tween(film, 0.45, { Position = UDim2.fromOffset(0, -h - 4) }, Enum.EasingStyle.Quint, 0.5 + i * 0.28)
			task.delay(0.5 + i * 0.28, State.play, "tear", 0.9 + i * 0.12, 0.6)
			task.delay(1 + i * 0.28, function()
				film:Destroy()
			end)
		end
	end
end

-- Что ИИ уже умеет: четыре линии полосами и списком умения.
local function skills(P: any)
	local me = State.me
	P.title(tr("Что умеет ИИ"))
	local w = (P.w - 30) / 2
	for i, k in { "context", "params", "accuracy", "patches" } do
		local l = Lessons.by[k]
		local y = (i - 1) * 60
		Ui.pic(P.f, 0, y + 2, 44, ICON[k], if me.up[k] > 0 then C.ink else C.dim)
		Ui.text(P.f, 54, y, w - 54, 30, tr(l.name), 22, C.text, "bold")
		local set = Ui.bar(P.f, 56, y + 36, w - 66, 12, C.blue)
		set(me.up[k] / l.max)
	end
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Position = UDim2.fromOffset(w + 30, 0), Size = UDim2.fromOffset(w, P.h - 76), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, #me.perks * 44), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	if #me.perks == 0 then
		Ui.text(list, 0, 0, w - 10, 90, tr("Уроки с умениями попадутся на следующих поколениях."), 20, C.text, "body", Ui.WRAP)
	end
	for i, key in me.perks do
		local l = Lessons.by[key]
		Ui.pic(list, 0, (i - 1) * 44 + 2, 38, PERK[key] or "learn")
		Ui.text(list, 48, (i - 1) * 44, w - 56, 40, if l then tr(l.name) else key, 22, C.text, "bold")
	end
	Ui.button(P.f, 0, P.h - 66, 240, 62, tr("Обучение"), "plain", function()
		P.open("train")
	end, { icon = "back", name = "to-train" })
	Ui.button(P.f, P.w - 240, P.h - 66, 240, 62, tr("Большие вехи"), "plain", function()
		P.open("marks")
	end, { icon = "crown", name = "marks" })
end

local function wait(P: any)
	local me = State.me
	local t = me.train
	P.title(tr("ИИ учится"))
	Ui.toy(P.f, 0, 0, 56, "clock")
	local big = Ui.text(P.f, 66, 0, 250, 52, "", 40, C.text, "black", { Name = "Left" })
	local set, line = Ui.bar(P.f, 330, 17, P.w - 340, 20, C.blue)
	line.Name = "TrainBar"
	P.tick(function()
		local left = t.till - State.now()
		big.Text = if left > 0 then Ui.clock(left) else tr("Готово")
		set((State.now() - t.from) / math.max(1, t.till - t.from))
	end)
	-- три урока, из которых будет выбор: видно до покупки
	local list = me.next or {}
	local y, h = 94, P.h - 94 - 72
	Ui.text(P.f, 4, 60, P.w, 28, if #list > 0 then tr("Доучится, и выберешь одно из трёх") else tr("Учится и без тебя"), 24, C.text, "bold")
	local gap = 10
	local w = (P.w - gap * 2) / 3
	for i, card in list do
		local name, about, icon = describe(card)
		local s = Ui.sticker(P.f, (i - 1) * (w + gap), y, w, h, 0, PAINT[math.clamp(card.rarity, 1, 3)])
		s.Name = `next-{i}`
		s.ClipsDescendants = true
		Ui.pic(s, 8, 6, 50, icon)
		local lines = Ui.lines(name, 20, "black", w - 82)
		Ui.text(s, 66, 4, w - 76, 54, name, 20, C.ink, "black", { TextWrapped = lines > 1 })
		Ui.story(s, 14, 60, w - 24, h - 70, about, 20, C.ink, "body")
	end
	-- доучить сразу: только если товар есть, и только подходящий по времени
	local left = t.till - State.now()
	local x = 0
	for _, g in { { "train10", 600 }, { "train60", 3600 }, { "train480", 28800 } } :: { { any } } do
		local item = (me.goods or {})[g[1]]
		if item and me.gen > 1 and x < 500 and (g[2] >= left or g[2] == 28800 or left > g[2] * 0.8) then
			local whole = g[2] >= left
			local bw = math.min(270, (P.w - 220 - gap) / 2)
			Ui.button(P.f, x, P.h - 66, bw, 62, if whole then tr("Доучить сейчас") else tr("Доучить быстрее"), if whole then "main" else "plain", function()
				State.go("shop", g[1])
			end, { name = g[1], size = 20, sub = `\u{E002}{item.price}` })
			x += bw + gap
			if whole then
				break
			end
		end
	end
	if me.gen > 1 then -- первое поколение ещё ничего не умеет
		Ui.button(P.f, P.w - 210, P.h - 66, 210, 62, tr("Что умеет ИИ"), "plain", function()
			P.open("train", "skills")
		end, { name = "skills" })
	end
end

local function draw(P: any)
	local me = State.me
	if P.arg == "skills" then
		skills(P)
		return
	elseif me.lessons then
		lessons(P)
		return
	elseif me.train then
		wait(P)
		return
	end
	local w = math.min(P.w, 560)
	local x = (P.w - w) / 2
	if me.rung >= 48 then
		P.title(tr("Вся лестница пройдена"))
		Ui.story(P.f, x, 0, w, P.h - 90, tr("Собери новую модель: поколение, уроки и лестница начнутся заново. База, облики и слова останутся, а токенов навсегда будет на 10 % больше."), 22, C.text, "body")
		Ui.button(P.f, x, P.h - 78, w, 72, tr("Собрать новую модель"), "main", function()
			State.go("model")
			P.close()
		end, { name = "model", icon = "up", size = 24 })
		return
	end
	local k = (if me.ai == "deep" then 0.85 else 1) * (if table.find(me.perks, "quick") then 0.9 else 1) * (1 - Economy.rooms(me.base.rooms, "train"))
	local time = Economy.trainTime(me.gen, me.base.compute, k)
	P.title(tr("Обучение"))
	local paper = Ui.board(P.f, x, 4, w, 122, "white", { name = "Paper", tilt = -0.6 })
	Ui.tape(paper, w / 2 - 36, -8, 72)
	Ui.text(paper, 0, 8, w, 36, tr("Поколение {n} будет готово через", { n = me.gen + 1 }), 24, C.text, "bold", Ui.MIDDLE)
	Ui.text(paper, 0, 42, w, 72, Ui.clock(time), 56, C.text, "black", Ui.MIDDLE)
	local bad = if me.base.off and next(me.base.off) then "power" elseif me.base.hot > 0 then "heat" else nil
	if bad then
		Ui.pic(P.f, x, 136, 44, bad, C.bad)
		Ui.text(P.f, x + 54, 140, w - 56, 36, if bad == "power" then tr("Часть железа стоит без света") else tr("Жарко: учится медленнее"), 20, C.bad, "bold")
	else
		Ui.text(P.f, x, 138, w, 60, tr("Учится и без тебя. Поставишь железо сильнее — закончит раньше."), 20, C.text, "body", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
	Ui.button(P.f, x, P.h - 78, if me.gen > 1 then w - 200 else w, 72, tr("Учить"), "main", function()
		State.play("learn")
		State.go("train")
		P.close()
	end, { name = "start-train", icon = "learn", size = 32, under = true })
	if me.gen > 1 then
		Ui.button(P.f, x + w - 190, P.h - 78, 190, 72, tr("Что умеет ИИ"), "plain", function()
			P.open("train", "skills")
		end, { name = "skills" })
	end
end

return { title = "Обучение", draw = draw }
