--!strict
-- Нижняя плашка боя: сбой, джейлбрейк, итог раунда и матча, догадка зрителя. Одновременно стоит только одна.
local Duel = require("./Duel")
local Glitches = require("@game/ReplicatedStorage/Shared/data/Glitches")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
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

------------------------------------------------------------------------------ сбой
-- mine: сбой мой и плохой, значит решать мне
function Panels.glitch(root: Frame, W: number, H: number, key: string, whose: string, mine: boolean, fix: (boolean) -> ())
	local g = Glitches.by[key]
	local w = if mine then 700 else 520
	local h = if mine then 92 else 70
	local f = open(root, "glitch", w, h, W, H)
	w = f.Size.X.Offset
	local text = if mine then w - 372 else w - 28
	Ui.text(f, 14, 8, text, 18, whose, 13, C.dim, "body")
	Ui.text(f, 14, 23, text, 26, tr(g.ru), Ui.fit(tr(g.ru), text, 22, "black"), if g.side == "bad" then C.bad elseif g.side == "good" then C.good else C.text, "black")
	Ui.text(f, 14, if mine then 48 else 47, text, if mine then 38 else 18, tr(g.say), if mine then 14 else Ui.fit(tr(g.say), text, 14), C.text, "body", if mine then Ui.WRAP else {})
	if mine then
		local function press(yes: boolean): () -> ()
			return function()
				fix(yes)
				Panels.close()
			end
		end
		Ui.button(f, w - 350, 12, 166, 68, tr("Исправь!"), "main", press(true), { size = 21, name = "fix", sub = tr("+10 шкалы") })
		Ui.button(f, w - 176, 12, 166, 68, tr("Пусть!"), "plain", press(false), { size = 21, name = "keep", sub = tr("так даже лучше") })
	end
end

----------------------------------------------------------------------- джейлбрейк
function Panels.jail(root: Frame, W: number, H: number, list: { { key: string, chance: number } }, pick: (string) -> (), back: () -> ())
	local n = math.min(3, #list)
	local f = open(root, "jail", 830, 152, W, H)
	local w = f.Size.X.Offset
	Ui.text(f, 14, 5, w - 90, 24, tr("Одна попытка за матч. Не выйдет — клетка на стычку"), 14, C.dim, "body")
	local gap = 8
	local cw = (w - 20 - 60 - gap * n) / n
	for i = 1, n do
		local x = list[i]
		local j = Jails.by[x.key]
		local b = Ui.button(f, 10 + (i - 1) * (cw + gap), 34, cw, 108, "", "label", function()
			pick(x.key)
			Panels.close()
		end, { name = "jail-" .. x.key })
		local cap = b:FindFirstChild("Cap") :: Frame
		Ui.text(cap, 10, 5, cw - 20, 40, "«" .. tr(j.ru) .. "»", if (utf8.len(tr(j.ru)) or 20) > 22 then 14 else 17, C.ink, "mono", { TextWrapped = true })
		Ui.text(cap, 10, 46, cw - 84, 52, tr(j.say), 12, C.soft, "body", Ui.WRAP)
		Ui.text(cap, cw - 74, 54, 64, 40, `{math.floor(x.chance * 100 + 0.5)} %`, 26, if x.chance >= 0.65 then Color3.fromHex("#23703a") else Color3.fromHex("#b8381f"), "black", Ui.RIGHT)
	end
	Ui.button(f, w - 62, 34, 52, 108, "", "plain", back, { icon = "back", name = "jail-back", size = 20 })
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
	local w = math.max(Ui.measure(title, size, "black"), Ui.measure(why, 16)) + 44
	local f = open(root, "round", w, 74, W, H)
	w = f.Size.X.Offset
	Ui.text(f, 0, 7, w, 36, title, size, if won or not d.mine then C.text else C.bad, "black", Ui.MIDDLE)
	Ui.text(f, 10, 42, w - 20, 22, why, Ui.fit(why, w - 24, 16), C.dim, "body", Ui.MIDDLE)
end

-- карточка «промпт против промпта»: её и снимают
function Panels.done(root: Frame, W: number, H: number, d: D, win: number, score: { number }, v: any, press: { again: () -> (), next: () -> (), share: () -> () })
	local me = d.mine or 1
	local won = win == me
	local f = open(root, "done", 720, 176, W, H)
	local w = f.Size.X.Offset
	local title = if d.mine then (if won then tr("Победа!") else tr("Поражение")) else tr("Бой окончен")
	Ui.text(f, 16, 8, w * 0.4, 34, title, 28, if won or not d.mine then C.text else C.bad, "black")
	local why = reason(v and v.why, v and v.by)
	Ui.text(f, w * 0.4, 8, w * 0.6 - 16, 34, why, Ui.fit(why, w * 0.6 - 20, 16), C.dim, "body", Ui.RIGHT)
	local cw = (w - 32 - 84) / 2
	for k, i in { me, 3 - me } do
		local r = if i == 1 then d.m.a else d.m.b
		local s = Ui.sticker(f, if k == 1 then 16 else w - 16 - cw, 46, cw, 50, if k == 1 then -1 else 1)
		s.Name = `Prompt{k}`
		if i ~= win then
			s.BackgroundColor3 = C.label2
		end
		Ui.text(s, 10, 2, cw - 20, 28, r.prompt, Ui.fit(r.prompt, cw - 22, 18, "mono", 10), if i == win then C.ink else C.soft, "mono", Ui.MIDDLE)
		Ui.text(s, 10, 28, cw - 20, 18, r.nick, 12, C.soft, "body", Ui.MIDDLE)
	end
	Ui.text(f, w / 2 - 42, 46, 84, 50, `{score[me]}:{score[3 - me]}`, 30, C.text, "black", Ui.MIDDLE)
	local bw = (w - 32 - 16) / 3
	if d.mine then
		Ui.button(f, 16, 106, bw, 60, tr("Реванш"), if won then "plain" else "main", press.again, { size = 20, name = "again" })
		Ui.button(f, 16 + bw + 8, 106, bw, 60, tr("Дальше"), if won then "main" else "plain", press.next, { size = 20, name = "next" })
	end
	Ui.button(f, w - 16 - bw, 106, bw, 60, tr("Поделиться"), "plain", press.share, { icon = "share", size = 18, name = "share" })
end

------------------------------------------------------------------------- догадка
function Panels.guess(root: Frame, W: number, H: number, s: Types.Stage, names: { string }, pick: (number) -> ())
	local f = open(root, "guess", 560, 104, W, H)
	local w = f.Size.X.Offset
	Ui.text(f, 14, 5, w - 28, 24, tr("Кто победит? Угадаешь — 15 токенов"), 15, C.text, "bold", Ui.MIDDLE)
	local bw = (w - 28) / 2
	for i = 1, 2 do
		Ui.button(f, 10 + (i - 1) * (bw + 8), 34, bw, 60, names[i], "label", function()
			pick(i)
		end, { name = `guess-{i}`, size = Ui.fit(names[i], bw - 24, 19, "bold", 12), sub = tr("за него: {n}", { n = s.guess[i] or 0 }) })
	end
end

-- Слова легендарного приёма: крупно снизу, пока идёт его сцена.
function Panels.legend(root: Frame, W: number, H: number, name: string, color: Color3, dur: number)
	local f = Ui.frame(root, 0, H - 118, W, 84, nil, nil, { Name = "Legend" })
	local size = Ui.fit(name, W - 80, 46, "black", 20)
	Ui.text(f, 0, 0, W, 20, tr("Легендарный приём"), 15, C.text, "bold", Ui.MIDDLE)
	local t = Ui.text(f, 0, 18, W, 60, name, size, color, "black", Ui.MIDDLE)
	Ui.make("UIStroke", t, { Color = C.plate, Thickness = 3 })
	Ui.pop(t, 1.6)
	task.delay(dur, function()
		f:Destroy()
	end)
end

return Panels
