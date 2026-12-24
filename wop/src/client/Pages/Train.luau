--!strict
-- Обучение: запуск, ожидание и выбор урока. Карточки урока лежат под плёнкой, плёнка слезает по очереди.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Lessons = require("@game/ReplicatedStorage/Shared/data/Lessons")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local seen = 0 -- у какого поколения плёнку уже сняли
local ICON: { [string]: string } = { context = "pen", params = "up", accuracy = "check", patches = "bag", word = "album", tokens = "token", shadow = "shadow", fame = "star" }
local PERK: { [string]: string } = { miner = "token", wide = "bag", haggle = "shop", quick = "clock", handy = "broom", calm = "cool", climber = "ladder", scholar = "album", lucky = "gift" }

local function describe(card: any): (string, string, string)
	if card.kind == "word" then
		return tr("Слово «{w}»", { w = tr(card.key) }), tr("Сразу +{n} к мастерству слова", { n = card.value or 5 }), "album"
	end
	local x = Lessons.by[card.key]
	return tr(x.name), tr(x.about), ICON[card.key] or PERK[card.key] or "learn"
end

local function lessons(P: any)
	local me = State.me
	P.title(tr("Поколение {n}: чему научить?", { n = me.gen }))
	local gap = 14
	local w = math.min(250, (P.w - gap * 2) / 3)
	local h = math.min(300, P.h - 8)
	local from = (P.w - w * 3 - gap * 2) / 2
	local fresh = seen ~= me.gen
	seen = me.gen
	for i, card in me.lessons do
		local name, about, icon = describe(card)
		local s = Ui.sticker(P.f, from + (i - 1) * (w + gap), (P.h - h) / 2, w, h, if i == 1 then -1.2 elseif i == 3 then 1.2 else 0)
		s.Name = `lesson-{i}`
		s.ClipsDescendants = true
		local head = Ui.frame(s, 0, 0, w, 86, if card.rarity >= 3 then State.color() elseif card.rarity == 2 then State.deep() else C.ink, 5)
		Ui.icon(head, 14, 16, 54, icon, if card.rarity >= 3 then C.ink elseif card.rarity == 2 then State.color() else C.label)
		Ui.text(head, 78, 0, w - 90, 86, if card.rarity >= 3 then tr("редкий урок") elseif card.rarity == 2 then tr("необычный урок") else tr("урок"), 14, if card.rarity >= 3 then C.ink else C.label2, "bold", Ui.RIGHT)
		Ui.text(s, 14, 96, w - 24, 50, name, Ui.fit(name, (w - 26) * 1.8, 21, "black", 14), C.ink, "black", { TextWrapped = true })
		Ui.text(s, 14, 148, w - 24, 72, about, 15, C.soft, "body", Ui.WRAP)
		Ui.button(s, 8, h - 66, w - 16, 58, tr("Научить"), "main", function()
			State.play("learn")
			State.go("lesson", i)
			P.close()
			State.told("say", tr("ИИ выучила: {name}", { name = name }), icon)
		end, { name = `learn-{i}`, size = 19 })
		if fresh then
			-- защитная плёнка: своего цвета, со значком; сползает вверх
			local film = Ui.frame(s, 0, 0, w, h, State.color(), 5, { Name = "Film", ZIndex = 8, ClipsDescendants = true })
			Ui.icon(film, w / 2 - 36, h / 2 - 36, 72, "learn", State.deep())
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

-- Что ИИ уже умеет: четыре линии с клетками.
local function skills(P: any, x: number, y: number, w: number)
	local up = State.me.up
	Ui.text(P.f, x, y, w, 24, tr("Чему уже научилась"), 16, C.dim, "bold")
	for i, k in { "context", "params", "accuracy", "patches" } do
		local l = Lessons.by[k]
		local row = y + 30 + (i - 1) * 40
		Ui.icon(P.f, x, row + 3, 26, ICON[k], if up[k] > 0 then State.color() else C.dim)
		local name = tr(l.name)
		Ui.text(P.f, x + 36, row - 2, w - 90, 22, name, Ui.fit(name, w - 92, 15, "bold", 11), C.text, "bold")
		Ui.text(P.f, x + w - 60, row - 2, 60, 22, `{up[k]}/{l.max}`, 14, C.dim, "bold", Ui.RIGHT)
		local set = Ui.bar(P.f, x + 36, row + 23, w - 36, 5, State.color())
		set(up[k] / l.max)
	end
	local n = #State.me.perks
	if n > 0 then
		Ui.text(P.f, x, y + 194, w, 22, tr("умений: {n}", { n = n }), 14, C.dim)
	end
end

local function draw(P: any)
	local me = State.me
	if me.lessons then
		lessons(P)
		return
	end
	local lw = P.w * 0.52
	local x = lw + 40
	skills(P, x, 8, P.w - x - 10)
	local t = me.train
	if t then
		P.title(tr("Учит поколение {n}", { n = me.gen + 1 }))
		local big = Ui.text(P.f, 4, 0, lw, 78, "", 66, C.text, "black", { Name = "Left" })
		local set, line = Ui.bar(P.f, 6, 84, lw - 10, 12, State.color())
		line.Name = "TrainBar"
		P.tick(function()
			local left = t.till - State.now()
			big.Text = if left > 0 then Ui.clock(left) else tr("Готово")
			set((State.now() - t.from) / math.max(1, t.till - t.from))
		end)
		Ui.text(P.f, 6, 108, lw - 10, 44, tr("Учится и без тебя. Поставишь железо сильнее — закончит раньше."), 16, C.dim, "body", Ui.WRAP)
		-- доучить сразу: только если товар есть, и только подходящий по времени
		local left = t.till - State.now()
		local shown = 0
		for _, g in { { "train10", 600 }, { "train60", 3600 }, { "train480", 28800 } } :: { { any } } do
			local item = (me.goods or {})[g[1]]
			if item and shown < 2 and (g[2] >= left or g[2] == 28800 or left > g[2] * 0.8) then
				local w = (lw - 20) / 2
				Ui.button(P.f, 6 + shown * (w + 8), P.h - 66, w, 58, `\u{E002}{item.price}`, "plain", function()
					State.go("shop", g[1])
				end, { name = g[1], size = 19, sub = if g[2] >= left then tr("доучить сейчас") else tr("минус {t}", { t = Ui.clock(g[2]) }) })
				shown += 1
			end
		end
		return
	end
	if me.rung >= 48 then
		P.title(tr("Вся лестница пройдена"))
		Ui.text(P.f, 6, 0, lw - 10, 110, tr("Собери новую модель: поколение, уроки и лестница начнутся заново. База, облики и слова останутся, а токенов навсегда будет на 10 % больше."), 18, C.text, "body", Ui.WRAP)
		Ui.button(P.f, 4, P.h - 76, math.min(lw, 340), 66, tr("Собрать новую модель"), "main", function()
			State.go("model")
			P.close()
		end, { name = "model", icon = "up", size = 19 })
		return
	end
	P.title(tr("Поколение {n}", { n = me.gen + 1 }))
	local k = (if me.ai == "deep" then 0.85 else 1) * (if table.find(me.perks, "quick") then 0.9 else 1)
	local time = Economy.trainTime(me.gen, me.base.compute, k)
	Ui.text(P.f, 6, 0, lw, 78, Ui.clock(time), 66, C.text, "black")
	Ui.text(P.f, 6, 80, lw - 10, 24, tr("столько займёт учёба при {n} вычислений", { n = Ui.num(me.base.compute) }), 16, C.dim)
	if me.base.off and next(me.base.off) then
		Ui.icon(P.f, 6, 112, 22, "power", C.bad)
		Ui.text(P.f, 34, 110, lw - 40, 26, tr("Часть железа стоит без света"), 16, C.bad, "bold")
	elseif me.base.hot > 0 then
		Ui.icon(P.f, 6, 112, 22, "heat", C.bad)
		Ui.text(P.f, 34, 110, lw - 40, 26, tr("Жарко: вычислений меньше на {n} %", { n = math.ceil(me.base.hot * 50) }), 16, C.bad, "bold")
	end
	Ui.button(P.f, 4, P.h - 76, math.min(lw, 340), 66, tr("Учить"), "main", function()
		State.play("learn")
		State.go("train")
		P.close()
	end, { name = "start-train", icon = "learn", size = 24 })
end

return { title = "Обучение", draw = draw }
