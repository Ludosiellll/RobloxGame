--!strict
-- Нижняя плашка боя: сбой, джейлбрейк, итог раунда и матча, догадка зрителя. Одновременно стоит только одна.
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
	Ui.text(f, 14, 26, text, 30, tr(g.ru), Ui.fit(tr(g.ru), text, 25, "black", 18), if g.side == "bad" then C.bad elseif g.side == "good" then C.good else C.text, "black")
	Ui.text(f, 14, 56, text, if mine then 42 else 24, tr(g.say), if mine then 16 else Ui.fit(tr(g.say), text, 18, "body", 14), C.text, "body", if mine then Ui.WRAP else {})
	if mine then
		local function press(yes: boolean): () -> ()
			return function()
				fix(yes)
				Panels.close()
			end
		end
		Ui.button(f, w - 350, 12, 166, 80, tr("Исправь!"), "main", press(true), { size = 22, name = "fix", sub = if Lesson.at(State.me.fights).meter then tr("+10 шкалы") else nil })
		Ui.button(f, w - 176, 12, 166, 80, tr("Пусть!"), "plain", press(false), { size = 22, name = "keep", sub = tr("так даже лучше") })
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
		end, { name = "jail-" .. x.key })
		local cap = b:FindFirstChild("Cap") :: Frame
		Ui.text(cap, 10, 6, cw - 16, 48, "«" .. tr(j.ru) .. "»", if Ui.lines("«" .. tr(j.ru) .. "»", 20, "mono", cw - 20) > 2 then 17 else 20, C.ink, "mono", { TextWrapped = true })
		Ui.text(cap, 10, 60, cw - 84, 70, tr(j.say), 16, C.soft, "body", Ui.WRAP)
		Ui.text(cap, cw - 76, 92, 66, 36, `{math.floor(x.chance * 100 + 0.5)} %`, 26, if x.chance >= 0.65 then Color3.fromHex("#23703a") else Color3.fromHex("#b8381f"), "black", Ui.RIGHT)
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
	local tall = if tip then math.max(1, (Ui.lines(try, 22, "bold", most))) * 25 + 8 else 0
	local f = open(root, "round", w, 82 + tall, W, H)
	w = f.Size.X.Offset
	Ui.text(f, 0, 7, w, 36, title, size, if won or not d.mine then C.text else C.bad, "black", Ui.MIDDLE)
	Ui.text(f, 10, 44, w - 20, 28, why, Ui.fit(why, w - 24, 20, "body", 14), C.dim, "body", Ui.MIDDLE)
	if tip then
		Ui.text(f, 14, 76, w - 28, tall, try, 22, Color3.fromHex("#ffd23c"), "bold", { Name = "Tip", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
end

-- карточка «промпт против промпта»: её и снимают
function Panels.done(root: Frame, W: number, H: number, d: D, win: number, score: { number }, v: any, press: { again: () -> (), next: () -> (), share: () -> () })
	local me = d.mine or 1
	local won = win == me
	local f = open(root, "done", 760, 188, W, H)
	local w = f.Size.X.Offset
	local title = if d.mine then (if won then tr("Победа!") else tr("Поражение")) else tr("Бой окончен")
	Ui.text(f, 16, 8, w * 0.4, 34, title, 28, if won or not d.mine then C.text else C.bad, "black")
	local why = reason(v and v.why, v and v.by)
	Ui.text(f, w * 0.4, 8, w * 0.6 - 16, 34, why, Ui.fit(why, w * 0.6 - 20, 20, "body", 14), C.dim, "body", Ui.RIGHT)
	local cw = (w - 32 - 84) / 2
	for k, i in { me, 3 - me } do
		local r = if i == 1 then d.m.a else d.m.b
		local s = Ui.sticker(f, if k == 1 then 16 else w - 16 - cw, 46, cw, 62, if k == 1 then -1 else 1)
		s.Name = `Prompt{k}`
		if i ~= win then
			s.BackgroundColor3 = C.label2
		end
		Ui.text(s, 10, 3, cw - 20, 38, r.prompt, Ui.fit(r.prompt, cw - 22, 22, "mono", 16), if i == win then C.ink else C.soft, "mono", { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true })
		Ui.text(s, 10, 40, cw - 20, 19, r.nick, 16, C.soft, "body", Ui.MIDDLE)
	end
	Ui.text(f, w / 2 - 42, 46, 84, 62, `{score[me]}:{score[3 - me]}`, 30, C.text, "black", Ui.MIDDLE)
	local tip = if d.mine and not won and v then v.tip else nil
	if tip then -- проиграл: что попробовать, крупно рядом с «Реванш»; остальное ужимается до значков
		local side = 58
		local again = math.min(190, w * 0.3)
		local tw = w - 32 - again - (side + 8) * 2 - 14
		local text = if State.lang == "en" then tip.en else tip.ru
		local size = 24
		while size > 16 and Ui.lines(text, size, "bold", tw - 4) * size * 1.12 > 62 do
			size -= 1
		end
		Ui.text(f, 16, 117, tw, 64, text, size, Color3.fromHex("#ffd23c"), "bold", { TextWrapped = true, Name = "Tip" })
		local x = 16 + tw + 14
		Ui.button(f, x, 118, again, 60, tr("Реванш"), "main", press.again, { size = 24, name = "again" })
		Ui.button(f, x + again + 8, 118, side, 60, "", "plain", press.next, { icon = "next", name = "next" })
		Ui.button(f, x + again + side + 16, 118, side, 60, "", "plain", press.share, { icon = "share", name = "share" })
		return
	end
	local bw = (w - 32 - 16) / 3
	if d.mine then
		Ui.button(f, 16, 118, bw, 60, tr("Реванш"), if won then "plain" else "main", press.again, { size = 22, name = "again" })
		Ui.button(f, 16 + bw + 8, 118, bw, 60, tr("Дальше"), if won then "main" else "plain", press.next, { size = 22, name = "next" })
	end
	Ui.button(f, w - 16 - bw, 118, bw, 60, tr("Поделиться"), "plain", press.share, { icon = "share", size = 20, name = "share" })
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
		end, { name = `guess-{i}`, size = Ui.fit(names[i], bw - 24, 21, "bold", 14), sub = tr("за него: {n}", { n = s.guess[i] or 0 }) })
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
	local f = Ui.frame(root, 0, H - 92, W, 84, nil, nil, { Name = "Legend" })
	banner = f
	local size = Ui.fit(name, W - 80, 46, "black", 20)
	local top = Ui.text(f, 0, 0, W, 20, tr("Легендарный приём"), 16, C.text, "bold", Ui.MIDDLE)
	Ui.make("UIStroke", top, { Color = C.plate, Thickness = 2 })
	local t = Ui.text(f, 0, 18, W, 60, name, size, color, "black", Ui.MIDDLE)
	Ui.make("UIStroke", t, { Color = C.plate, Thickness = 3 })
	Ui.pop(t, 1.6)
	task.delay(dur, function()
		f:Destroy()
		if banner == f then
			banner = nil
		end
	end)
end

return Panels
