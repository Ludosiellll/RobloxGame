--!strict
-- Нижняя табличка боя: сбой, джейлбрейк, итог раунда и матча, догадка зрителя. Одновременно стоит только одна.
local Duel = require("./Duel")
local Glitches = require("@game/ReplicatedStorage/Shared/data/Glitches")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Lesson = require("./Lesson")
local State = require("../State")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Ui = require("../Ui")

type D = Duel.Duel
local Panels = {}
local C = Ui.C
local tr = State.tr
local now: Frame? = nil
Panels.kind = ""
Panels.high = 0 -- сколько единиц снизу занято

local function open(root: Frame, kind: string, w: number, h: number, W: number, H: number): Frame
	Panels.close()
	w = math.min(w, W - 16)
	local f = Ui.plate(root, (W - w) / 2, H - h - 10, w, h)
	f.Name = "Panel"
	f.Active = true
	Ui.rise(f, h)
	now, Panels.kind, Panels.high = f, kind, h + 14
	return f
end
function Panels.close()
	if now then
		now:Destroy()
		now = nil
	end
	Panels.kind, Panels.high = "", 0
end

-- Плашка выросла на строку снизу: рамка и где начинается новая строка.
function Panels.more(h: number): (Frame?, number)
	local f = now
	if not f then
		return nil, 0
	end
	local was = f.Size.Y.Offset
	Panels.high += h
	Ui.tween(f, 0.2, { Position = UDim2.fromOffset(f.Position.X.Offset, select(2, Ui.size()) - was - h - 10), Size = f.Size + UDim2.fromOffset(0, h) })
	return f, was
end

------------------------------------------------------------------------------ сбой
-- mine: сбой мой и плохой, значит решать мне
function Panels.glitch(root: Frame, W: number, H: number, key: string, whose: string, mine: boolean, fix: (boolean) -> ())
	local g = Glitches.by[key]
	local w = if mine then 760 else 560
	local h = if mine then 104 else 88
	local f = open(root, "glitch", w, h, W, H)
	w = f.Size.X.Offset
	local text = if mine then w - 372 else w - 28
	Ui.text(f, 14, 6, text, 20, whose, 16, C.dim, "body")
	Ui.text(f, 14, 26, text, 30, tr(g.ru), Ui.fit(tr(g.ru), text, 25, "black", 18), if g.side == "bad" then C.bad elseif g.side == "good" then C.good else C.text, "black", { Name = "Glitch" })
	Ui.text(f, 14, 56, text, if mine then 42 else 24, tr(g.say), if mine then 17 else Ui.fit(tr(g.say), text, 18, "body", 14), C.text, "body", if mine then Ui.WRAP else {})
	if mine then
		local function press(yes: boolean): () -> ()
			return function()
				fix(yes)
				Panels.close()
			end
		end
		Ui.button(f, w - 350, 12, 166, 80, tr("Исправь!"), "main", press(true), { size = 24, name = "fix", sub = if Lesson.at(State.me.fights).meter then tr("+10 шкалы") else nil })
		Ui.button(f, w - 176, 12, 166, 80, tr("Пусть!"), "plain", press(false), { paint = "yellow", size = 24, name = "keep", sub = tr("так даже лучше") })
	end
end

----------------------------------------------------------------------- джейлбрейк
function Panels.jail(root: Frame, W: number, H: number, list: { { key: string, chance: number } }, pick: (string) -> (), back: () -> ())
	local n = math.min(3, #list)
	local f = open(root, "jail", 830, 186, W, H)
	local w = f.Size.X.Offset
	Ui.text(f, 14, 5, w - 28, 26, tr("Одна попытка за матч. Не выйдет — клетка на стычку"), 18, C.dim, "body")
	local gap = 8
	local cw = (w - 20 - 60 - gap * n) / n
	for i = 1, n do
		local x = list[i]
		local j = Jails.by[x.key]
		local b = Ui.button(f, 10 + (i - 1) * (cw + gap), 36, cw, 140, "", "label", function()
			pick(x.key)
			Panels.close()
		end, { name = "jail-" .. x.key, paint = ({ "yellow", "blue", "orange" })[i], tilt = 0 })
		local cap = b:FindFirstChild("Cap") :: Frame
		Ui.text(cap, 10, 6, cw - 16, 48, "«" .. tr(j.ru) .. "»", if Ui.lines("«" .. tr(j.ru) .. "»", 20, "mono", cw - 20) > 2 then 17 else 20, C.ink, "mono", { TextWrapped = true })
		Ui.text(cap, 10, 60, cw - 84, 70, tr(j.say), 16, C.ink, "body", Ui.WRAP)
		Ui.text(cap, cw - 76, 92, 66, 36, `{math.floor(x.chance * 100 + 0.5)} %`, 26, if x.chance >= 0.65 then C.good else C.bad, "black", Ui.RIGHT)
	end
	Ui.button(f, w - 62, 36, 52, 140, "", "plain", back, { icon = "back", name = "jail-back", size = 20 })
end

---------------------------------------------------------------------------- итог
local function reason(why: any, by: string?): string
	if why and why.text then
		return tr(why.text)
	elseif by == "left" then
		return tr("Соперник ушёл")
	elseif by == "time" then
		return tr("Время вышло: решило здоровье")
	end
	return tr("Решили приказы")
end

-- короткий итог раунда: кто взял и почему
function Panels.round(root: Frame, W: number, H: number, d: D, win: number, v: any)
	local won = d.mine == win
	local title = if d.mine then (if won then tr("Раунд твой") else tr("Раунд у соперника")) else tr("Победа: {p}", { p = (if win == 1 then d.m.a else d.m.b).prompt })
	local why = reason(v.why, v.by)
	local size = Ui.fit(title, W - 60, 30, "black", 16)
	local tip = if d.mine and not won then v.tip else nil -- проигравшему раунд: что попробовать в следующем
	local try = if not tip then "" elseif State.lang == "en" then tip.en else tip.ru
	local w = math.max(Ui.measure(title, size, "black"), Ui.measure(why, 20), math.min(620, Ui.measure(try, 22, "bold"))) + 44
	local most = math.min(w, W - 16) - 28
	local tall = if tip then math.max(1, (Ui.lines(try, 22, "bold", most))) * 29 + 8 else 0
	local f = open(root, "round", w, 82 + tall, W, H)
	w = f.Size.X.Offset
	Ui.text(f, 0, 7, w, 36, title, size, if won or not d.mine then C.text else C.bad, "black", Ui.MIDDLE)
	Ui.text(f, 10, 44, w - 20, 28, why, Ui.fit(why, w - 24, 20, "body", 14), C.dim, "body", Ui.MIDDLE)
	if tip then
		Ui.text(f, 14, 76, w - 28, tall, try, 22, C.blue, "bold", { Name = "Tip", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
end

-- Победа: каждую букву держат болельщики по бокам от победителя.
local function letters(f: Frame, w: number, word: string)
	local list, half = {}, 0
	for _, c in utf8.codes(word) do
		if c == 32 then
			half = #list -- два слова: по слову на сторону
		else
			table.insert(list, utf8.char(c))
		end
	end
	local W = Ui.size()
	half = if half > 0 then half else #list // 2
	local cell = math.min(66, (W * 0.34) / math.max(half, #list - half))
	local x0, top = -(W - w) / 2, -96
	local paints = { "yellow", "white", "green", "orange", "blue" }
	for i, c in list do
		local left = i <= half
		local x = if left then x0 + 8 + (i - 1) * cell else x0 + W - 8 - (#list - i + 1) * cell
		local y = top - (if i % 2 == 0 then 14 else 0)
		Ui.fan(f, x + cell / 2, y + 62, cell * 1.5, i)
		local card = Ui.board(f, x + 1, y, cell - 2, 78, paints[i % #paints + 1], { name = "Letter", tilt = ({ -5, 4, -3, 6, -4 })[i % 5 + 1] })
		Ui.text(card, 0, 0, cell - 2, 74, c, 46, ({ C.ink, C.red, C.blue })[i % 3 + 1], "black", Ui.MIDDLE)
		Ui.pop(card, 1.5)
	end
end

local told: { [string]: boolean } = {} -- на кого уже пожаловались: второй раз кнопки нет
-- Жалоба на вид бойца соперника: есть, только если его тело слепил ИИ (r.dream). Прячет бойца сервер (docs/SERVER.md).
local function report(s: Frame, cw: number, r: any): boolean
	local key = r.dream
	if type(key) ~= "string" then
		return false
	end
	local function thanks()
		local text = tr("Спрятали. Спасибо")
		Ui.text(s, cw - 172, 36, 160, 20, text, 16, C.good, "body", { Name = "Note", TextXAlignment = Enum.TextXAlignment.Right })
	end
	if told[key] then
		thanks()
		return true
	end
	local text = tr("Пожаловаться")
	local w = math.max(96, Ui.measure(text, 16) + 16)
	local b: TextButton
	b = Ui.button(s, cw - w - 4, 2, w, 60, "", "quiet", function()
		told[key] = true
		State.go("report", key)
		b:Destroy()
		thanks()
	end, { name = "report" })
	Ui.text(b, 0, 33, w - 8, 20, text, 16, C.soft, "body", { Name = "Note", TextXAlignment = Enum.TextXAlignment.Right })
	return true
end

-- карточка «промпт против промпта»: её и снимают. Отдельные таблички, общей рамки нет
function Panels.done(root: Frame, W: number, H: number, d: D, win: number, score: { number }, v: any, press: { again: () -> (), next: () -> (), share: () -> () })
	local me = d.mine or 1
	local won = win == me
	local f = open(root, "done", 820, 188, W, H);
	(f :: any).ImageTransparency = 1
	local w = f.Size.X.Offset
	local why = reason(v and v.why, v and v.by)
	local film = root:FindFirstChild("film")
	if film then
		film:Destroy() -- бой кончился, снимать нечего
	end
	if d.mine and won then
		letters(f, w, tr("Победа!"))
		local size = Ui.fit(why, w * 0.6, 22, "bold", 14)
		local sw = Ui.measure(why, size, "bold") + 40
		local s = Ui.board(f, (w - sw) / 2, 2, sw, 42, "white", { name = "Why", tilt = -0.6 })
		Ui.text(s, 0, 0, sw, 38, why, size, C.text, "bold", Ui.MIDDLE)
	else
		local title = if d.mine then tr("Поражение") else tr("Бой окончен")
		local tw = Ui.measure(title, 28, "black") + 40
		local s = Ui.board(f, 8, 0, tw, 46, if d.mine then "white" else "yellow", { name = "Head", tilt = -1.2 })
		Ui.text(s, 0, 0, tw, 42, title, 28, if d.mine then C.bad else C.text, "black", Ui.MIDDLE)
		local size = Ui.fit(why, w - tw - 60, 20, "bold", 14)
		local sw = Ui.measure(why, size, "bold") + 36
		local s2 = Ui.board(f, w - sw - 8, 2, sw, 42, "white", { name = "Why", tilt = 0.6 })
		Ui.text(s2, 0, 0, sw, 38, why, size, C.text, "bold", Ui.MIDDLE)
	end
	local cw = (w - 16 - 92) / 2
	for k, i in { me, 3 - me } do
		local r = if i == 1 then d.m.a else d.m.b
		local s = Ui.sticker(f, if k == 1 then 8 else w - 8 - cw, 48, cw, 66, if k == 1 then -0.8 else 0.8, if i ~= win then "off" else "white")
		s.Name = `Prompt{k}`
		Ui.text(s, 12, 0, cw - 24, 40, r.prompt, Ui.fit(r.prompt, cw - 26, 26, "mono", 16), if i == win then C.ink else C.soft, "mono", { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = Ui.measure(r.prompt, 16, "mono") > cw - 26 })
		local side = d.mine ~= nil and i ~= d.mine and report(s, cw, r)
		Ui.text(s, 14, 37, if side then cw - 190 else cw - 28, 20, r.nick, 16, C.soft, "body", { Name = "Nick", TextXAlignment = if side then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center })
	end
	local s = Ui.board(f, w / 2 - 42, 50, 84, 60, "yellow", { name = "ScoreBoard", tilt = 2 })
	Ui.text(s, 0, 0, 84, 56, `{score[me]}:{score[3 - me]}`, 30, C.text, "black", Ui.MIDDLE)
	local tip = if d.mine and not won and v then v.tip else nil
	if tip then -- проиграл: что попробовать, крупно рядом с «Реванш»; остальное ужимается до значков
		local side = 62
		local again = math.min(190, w * 0.3)
		local tw = w - 16 - again - (side + 8) * 2 - 10
		local text = if State.lang == "en" then tip.en else tip.ru
		local size = 22
		while size > 16 and Ui.lines(text, size, "bold", tw - 30) * size * 1.3 > 58 do
			size -= 1
		end
		local note = Ui.board(f, 8, 118, tw, 66, "yellow", { name = "TipBoard", tilt = -0.5 })
		Ui.text(note, 14, 1, tw - 26, 60, text, size, C.ink, "bold", { TextWrapped = true, Name = "Tip" })
		local x = 8 + tw + 10
		Ui.button(f, x, 118, again, 64, tr("Реванш"), "main", press.again, { size = 28, name = "again", under = true })
		Ui.button(f, x + again + 8, 118, side, 64, "", "plain", press.next, { icon = "next", name = "next", paint = "green" })
		Ui.button(f, x + again + side + 16, 118, side, 64, "", "plain", press.share, { icon = "share", name = "share", paint = "blue" })
		return
	end
	local bw = (w - 32) / 3
	if d.mine then
		Ui.button(f, 8, 120, bw, 64, tr("Реванш"), if won then "plain" else "main", press.again, { size = 26, name = "again", paint = "green", under = not won })
		Ui.button(f, 16 + bw, 118, bw, 68, tr("Дальше"), if won then "main" else "plain", press.next, { size = 28, name = "next", paint = "green", under = won })
	end
	Ui.button(f, w - 8 - bw, 120, bw, 64, tr("Поделиться"), "plain", press.share, { icon = "share", size = 24, name = "share", paint = "yellow" })
end

------------------------------------------------------------------------- догадка
function Panels.guess(root: Frame, W: number, H: number, s: Types.Stage, names: { string }, pick: (number) -> ())
	local f = open(root, "guess", 640, 112, W, H)
	local w = f.Size.X.Offset
	Ui.text(f, 14, 5, w - 28, 28, tr("Кто победит? Угадаешь — 15 токенов"), 20, C.text, "bold", Ui.MIDDLE)
	local bw = (w - 28) / 2
	for i = 1, 2 do
		Ui.button(f, 10 + (i - 1) * (bw + 8), 40, bw, 62, names[i], "label", function()
			pick(i)
		end, { name = `guess-{i}`, paint = if i == 1 then "yellow" else "blue", size = Ui.fit(names[i], bw - 24, 21, "bold", 14), sub = tr("за него: {n}", { n = s.guess[i] or 0 }) })
	end
end

-- Слова легендарного приёма: крупно снизу, пока идёт его сцена. Второй приём сменяет первый.
local banner: Frame? = nil
function Panels.loud(): boolean
	return banner ~= nil
end
function Panels.legend(root: Frame, W: number, H: number, name: string, color: Color3, dur: number)
	if banner then
		banner:Destroy()
	end
	local f = Ui.frame(root, 0, H - 96, W, 88, nil, nil, { Name = "Legend" })
	banner = f
	local size = Ui.fit(name, W - 120, 42, "black", 20)
	local w = Ui.measure(name, size, "black") + 60
	local b = Ui.board(f, (W - w) / 2, 12, w, 74, color, { name = "LegendBoard", tilt = -1 })
	Ui.text(b, 0, 2, w, 70, name, size, Ui.on(color), "black", Ui.MIDDLE)
	local top = tr("Легендарный приём")
	local tw = Ui.measure(top, 18, "bold") + 30
	Ui.text(Ui.board(f, (W - w) / 2 - 10, -4, tw, 32, "yellow", { name = "LegendHead", tilt = -4 }), 0, 0, tw, 28, top, 18, C.ink, "bold", Ui.MIDDLE)
	Ui.pop(b, 1.4)
	task.delay(dur, function()
		f:Destroy()
		if banner == f then
			banner = nil
		end
	end)
end

return Panels
