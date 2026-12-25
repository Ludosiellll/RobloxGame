--!strict
-- Экран «пишем промпт» в матче: сверху соперник и счёт, снизу поле. Сдал — ждём; Clawde может один раз заменить слово.
local Conds = require("@game/ReplicatedStorage/Shared/data/Conds")
local Prompt = require("./Prompt")
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Write = {}
local shown = ""
local sent = "" -- что я сдал в этом раунде
local swapped = 0 -- матч × 10 + раунд, где слово уже заменил
local clock: { TextLabel } = {}
local till = 0
local again: string? = nil -- сервер не принял: вернуть набранное в поле

local function side(f: Frame, x: number, w: number, s: any, mine: boolean, rung: number?)
	local more = if mine then {} else Ui.RIGHT
	local name = if mine then tr("Ты") elseif s.bot then tr(s.nick) else s.nick
	Ui.text(f, x, 3, w, 28, name, Ui.fit(name, w - 2, 24, "black", 16), C.text, "black", more)
	local note = if s.ghost then tr("запись") elseif s.bot and rung then tr("лестница") elseif s.bot then tr("тренировка") else State.named(s.ai)
	Ui.note(f, x, 31, w, note, C.dim, more)
end

local function instead(whole: string, old: string, new: string): string
	local i = whole:find(old, 1, true) or 0
	return if i > 0 then whole:sub(1, i - 1) .. new .. whole:sub(i + #old) else whole
end

function Write.draw()
	local s: any, i = State.own()
	if not s or not i or s.state ~= "write" then
		if shown ~= "" then
			shown = ""
			Ui.show("Write", false)
			if Prompt.is("word", till) or Prompt.is("swap", till) then
				Prompt.close()
			end
		end
		return
	end
	local me, foe = s.sides[i], s.sides[3 - i]
	local sign = `{s.id} {s.round} {me.ready} {me.kept} {foe.ready} {s.till} {swapped} {foe.last}`
	if sign == shown then
		return
	end
	shown = sign
	local fresh = till ~= s.till
	till = s.till
	local root = Ui.layer("Write", 7)
	Ui.show("Write", true)
	Ui.clear(root)
	table.clear(clock)
	local W, H = Ui.size()
	local left = Ui.top()
	local w = math.min(W - left - 74, 640)
	local x = math.max(left, (W - w) / 2)
	local first = State.me.fights == 0 -- самый первый промпт: на экране только поле
	local f = Ui.plate(root, x, 5, w, 60)
	f.Visible = not first
	side(f, 14, w / 2 - 64, me, true)
	side(f, w / 2 + 50, w / 2 - 64, foe, false, if s.kind == "story" then s.rung else nil)
	if s.best ~= 1 then -- до одной победы считать нечего
		Ui.text(Ui.board(f, w / 2 - 42, 2, 84, 52, "yellow", { name = "ScoreBoard", tilt = -2 }), 0, 0, 84, 48, `{s.score[i]}:{s.score[3 - i]}`, 28, C.text, "black", Ui.MIDDLE)
	end
	local cond = if s.cond then Conds.by[s.cond] else nil
	if cond then
		-- условие раунда: кому сейчас лучше. Видно до того, как написал промпт
		local ru = State.lang == "ru"
		local text = if ru then cond.good else cond.goodEn
		local cw = math.max(Ui.measure(if ru then cond.ru else cond.en, 22, "black"), Ui.measure(text, 16)) + 30
		local c = Ui.board(root, 12, 70, cw, 60, "orange", { name = "Cond", tilt = -1.2 })
		Ui.text(c, 14, 2, cw - 20, 26, if ru then cond.ru else cond.en, 22, C.ink, "black")
		Ui.note(c, 14, 30, cw - 20, text, C.text)
	end
	if foe.last then
		-- проигравший видит, на что отвечает: наклейка с чужим промптом
		local size = Ui.fit(foe.last, w - 30, 22, "mono", 20)
		local lw = math.min(w, Ui.measure(foe.last, size, "mono") + 28)
		local l = Ui.sticker(root, x + w - lw, 70, lw, 60, 0.8)
		Ui.note(l, 12, 3, lw - 16, tr("в прошлый раз"), C.soft)
		Ui.text(l, 12, 24, lw - 22, 28, foe.last, size, C.ink, "mono")
	end
	if not first then
		Ui.button(root, W - 72, 5, 62, 60, "", "plain", function()
			State.go("leave")
		end, { icon = "leave", name = "leave", size = 24 })
	end

	if not me.ready and not me.kept then
		if fresh or not Prompt.shown then
			Prompt.open({
				kind = "word", title = if s.rule then tr(s.rule) elseif cond then (if State.lang == "ru" then cond.ru else cond.en) .. ". " .. (if foe.last then tr("Напиши ответ") else tr("Напиши что угодно!")) elseif foe.last then tr("Напиши ответ") else tr("Напиши что угодно!"), words = s.max, limit = 90, till = s.till, text = again, crowd = not cond and not foe.last,
				send = function(text)
					sent, again = text, nil
					State.go("word", text)
				end,
			})
		end
		return
	end
	if Prompt.is("word", till) then
		Prompt.close()
	end
	if Prompt.shown then
		return
	end
	-- сдано или победитель остался при своём: слова лежат наклейками
	if me.kept and me.last and swapped ~= s.id * 10 + s.round then
		sent = me.last
	end
	local wait = Ui.board(root, (W - 420) / 2, H - 124, 420, 50, "yellow")
	local line = Ui.text(wait, 16, 0, 388, 46, "", 24, C.text, "bold", Ui.MIDDLE)
	table.insert(clock, line)
	local words = Text.words(sent)
	local winner = me.kept and not me.ready
	local can = #words > 0 and (winner or (State.me.ai == "claw" and swapped // 10 ~= s.id and not foe.ready))
	line:SetAttribute("Text", if can then tr("Можно заменить одно слово") elseif foe.ready then tr("Оживляем…") else tr("{n} ещё пишет", { n = foe.nick }))
	if winner then
		Ui.button(root, (W + 420) / 2 + 8, H - 129, 140, 60, tr("Оставить"), "main", function()
			State.go("word", sent)
		end, { name = "keep", size = 24 })
	end
	local gap, all = 8, 0
	local wide = {}
	for n, word in words do
		wide[n] = Ui.measure(word, 26, "mono") + 32
		all += wide[n] + gap
	end
	local k = math.min(1, (W - 24) / math.max(1, all))
	local at = (W - all * k + gap) / 2
	for n, word in words do
		local b = Ui.button(root, at, H - 68, wide[n] * k, 60, "", "label", function()
			if can then
				Prompt.open({ kind = "swap", title = tr("Вместо «{w}»", { w = word }), words = 1, limit = 30, till = s.till, button = tr("Заменить"), send = function(text)
					swapped = s.id * 10 + s.round
					sent = instead(sent, word, text)
					State.go("swap", word, text)
				end, back = function()
					shown = ""
					Write.draw()
				end })
			end
		end, { name = "mine-" .. n })
		Ui.text(b:FindFirstChild("Cap") :: Frame, 4, 0, wide[n] * k - 8, 56, word, 26 * k, C.ink, "mono", Ui.MIDDLE)
		at += (wide[n] + gap) * k
	end
end

function Write.step()
	local head = if shown ~= "" then Ui.layer("Write", 7) else nil
	if head and head.Visible == Prompt.high then
		head.Visible = not Prompt.high -- лист над клавиатурой закрыл бы счёт наполовину
	end
	for _, l in clock do
		local t = math.max(0, math.ceil(till - State.now()))
		l.Text = `{l:GetAttribute("Text")}  {t}`
	end
	-- время вышло: сдаём, что успел набрать
	if shown ~= "" and till - State.now() < 0.1 and Prompt.is("word", till) then
		local text = Prompt.draft
		Prompt.close()
		if #Text.words(text) > 0 then
			sent = text
			State.go("word", text)
		end
	end
end
-- Сервер объяснил, что не так, а бой ещё ждёт: поле возвращается с тем же текстом.
State.tell("toast", function()
	local s, i = State.own()
	if s and i and s.state == "write" and not s.sides[i].ready and not Prompt.shown then
		again, shown = sent, ""
		Write.draw()
	end
end)
Ui.onSize(function()
	if shown ~= "" then
		shown = ""
		Write.draw()
	end
end)

return Write
