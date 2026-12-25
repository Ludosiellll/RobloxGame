--!strict
-- Слова недели: восемь слов, за победу с каждым — сразу следующая звезда. Собрал все — теневые монеты. Меняются в понедельник.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local State = require("../State")
local Ui = require("../Ui")
local Weeks = require("@game/ReplicatedStorage/Shared/data/Weeks")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local w = me.weekly
	if not w then
		return
	end
	local week = Weeks.at(w.n)
	P.title(tr(week.name))
	local foot = 60
	local gap, cols = 10, 4
	local cw, ch = (P.w - gap * (cols - 1)) / cols, math.min(118, (P.h - foot - gap) / 2)
	for i, x in week.words do
		local done = w.done[x.key] == true
		local card = Ui.frame(P.f, (i - 1) % cols * (cw + gap), (i - 1) // cols * (ch + gap), cw, ch, if done then State.color() else C.plate2, 6, { Name = "word-" .. x.en })
		local text = if State.lang == "ru" then x.ru else x.en
		Ui.text(card, 12, 6, cw - (if done then 48 else 20), ch - 46, text, Ui.fit(text, cw - (if done then 52 else 24), 24, "mono", 16), if done then C.ink else C.text, "mono")
		if done then
			Ui.icon(card, cw - 36, 12, 24, "check", C.ink)
		end
		for s = 1, 5 do -- звёзды слова: сколько уже есть
			Ui.icon(card, 12 + (s - 1) * 25, ch - 36, 22, "star", if s <= (me.stars[x.key] or 0) then (if done then C.ink else State.color()) elseif done then State.color():Lerp(C.ink, 0.18) else C.line)
		end
	end
	local line = Ui.text(P.f, 2, P.h - foot + 6, P.w - 100, foot - 6, "", 20, C.text, "body", { TextWrapped = true })
	P.tick(function()
		local left = math.max(0, w.till - State.now())
		local t = { t = if left > 86400 then tr("{d} дн.", { d = math.ceil(left / 86400) }) else Ui.clock(left) }
		line.Text = if w.paid then tr("Все слова собраны. Новые через {t}", t) else tr("Победи с таким словом, и оно сразу получит звезду. Осталось {t}", t)
	end)
	if not w.paid then -- что дадут за все восемь
		Ui.icon(P.f, P.w - 80, P.h - 42, 28, "shadow", State.color())
		Ui.text(P.f, P.w - 46, P.h - 54, 46, 52, tostring(Economy.weekly.shadow), 22, C.text, "black")
	end
end

return { title = "Слова недели", draw = draw }
