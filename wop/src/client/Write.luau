--!strict
-- Экран «пишем промпт» в матче: сверху соперник и счёт, снизу поле. Сдал — ждём; Clawde может один раз заменить слово.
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
	Ui.text(f, x, 6, w, 24, name, Ui.fit(name, w - 2, 18, "black", 12), C.text, "black", more)
	local ai = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
	local note = if s.ghost then tr("запись") elseif s.bot and rung then tr("ступень {n}", { n = rung }) elseif s.bot then tr("тренировка") else (ai[s.ai] and ai[s.ai].name or "")
	Ui.text(f, x, 28, w, 18, note, 13, State.color(s.ai), "bold", more)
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
	local w = math.min(W - left - 66, 470)
	local x = math.max(left, (W - w) / 2)
	local f = Ui.plate(root, x, 7, w, 52)
	f.BackgroundTransparency = 0.1
	side(f, 14, w * 0.36, me, true)
	side(f, w - 14 - w * 0.36, w * 0.36, foe, false, if s.kind == "story" then s.rung else nil)
	Ui.text(f, w / 2 - 50, 0, 100, 52, `{s.score[i]} : {s.score[3 - i]}`, 28, C.text, "black", Ui.MIDDLE)
	if foe.last then
		-- проигравший видит, на что отвечает: наклейка с чужим промптом
		local size = Ui.fit(foe.last, w - 150, 18, "mono", 12)
		local lw = math.min(w, Ui.measure(foe.last, size, "mono") + 28)
		local l = Ui.sticker(root, x + w - lw, 66, lw, 46, -0.8)
		Ui.text(l, 12, 3, lw - 24, 16, tr("в прошлый раз"), 12, C.soft)
		Ui.text(l, 12, 18, lw - 24, 24, foe.last, size, C.ink, "mono")
	end
	Ui.button(root, W - 66, 7, 54, 48, "", "plain", function()
		State.go("leave")
	end, { icon = "leave", name = "leave", size = 20 })

	if not me.ready and not me.kept then
		if fresh or not Prompt.shown then
			Prompt.open({
				kind = "word", title = if s.rule then tr(s.rule) elseif foe.last then tr("Напиши ответ") else tr("Кого создаём?"), words = s.max, limit = 90, till = s.till, text = again,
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
	local wait = Ui.plate(root, (W - 420) / 2, H - 118, 420, 46)
	local line = Ui.text(wait, 16, 0, 388, 46, "", 17, C.text, "bold", Ui.MIDDLE)
	table.insert(clock, line)
	local words = Text.words(sent)
	local winner = me.kept and not me.ready
	local can = #words > 0 and (winner or (State.me.ai == "claw" and swapped // 10 ~= s.id and not foe.ready))
	line:SetAttribute("Text", if can then tr("Можно заменить одно слово") elseif foe.ready then tr("Оживляем…") else tr("{n} ещё пишет", { n = foe.nick }))
	if winner then
		Ui.button(root, (W + 420) / 2 + 8, H - 121, 120, 52, tr("Оставить"), "main", function()
			State.go("word", sent)
		end, { name = "keep", size = 16 })
	end
	local gap, all = 8, 0
	local wide = {}
	for n, word in words do
		wide[n] = Ui.measure(word, 19, "mono") + 28
		all += wide[n] + gap
	end
	local k = math.min(1, (W - 24) / math.max(1, all))
	local at = (W - all * k + gap) / 2
	for n, word in words do
		local b = Ui.button(root, at, H - 62, wide[n] * k, 50, "", "label", function()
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
		Ui.text(b:FindFirstChild("Cap") :: Frame, 4, 0, wide[n] * k - 8, 46, word, 19 * k, C.ink, "mono", Ui.MIDDLE)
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
