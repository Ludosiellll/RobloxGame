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
		local card = Ui.board(P.f, (i - 1) % cols * (cw + gap), (i - 1) // cols * (ch + gap), cw, ch, if done then "green" else ({ "white", "yellow" })[(i + (i - 1) // cols) % 2 + 1], { name = "word-" .. x.en, tilt = ({ -0.8, 0.6, 1, -0.5 })[i % 4 + 1] })
		local text = if State.lang == "ru" then x.ru else x.en
		Ui.text(card, 12, 6, cw - (if done then 48 else 20), ch - 46, text, Ui.fit(text, cw - (if done then 52 else 24), 30, "mono", 20), C.ink, "mono")
		if done then
			Ui.mark(card, cw - 46, 8, 36, 32, "tick", C.ink)
		end
		for s = 1, 5 do -- звёзды слова: сколько уже есть
			if s <= (me.stars[x.key] or 0) then
				Ui.toy(card, 10 + (s - 1) * 27, ch - 44, 30, "star")
			else
				Ui.icon(card, 14 + (s - 1) * 27, ch - 40, 22, "star", C.ink).ImageTransparency = 0.78
			end
		end
	end
	local line = Ui.text(P.f, 2, P.h - foot + 6, P.w - 120, foot - 6, "", 20, C.text, "body", { TextWrapped = true })
	P.tick(function()
		local left = math.max(0, w.till - State.now())
		local t = { t = if left > 86400 then tr("{d} дн.", { d = math.ceil(left / 86400) }) else Ui.clock(left) }
		line.Text = if w.paid then tr("Все слова собраны. Новые через {t}", t) else tr("Победи с таким словом, и оно сразу получит звезду. Осталось {t}", t)
	end)
	if not w.paid then -- что дадут за все восемь
		Ui.toy(P.f, P.w - 104, P.h - 54, 52, "ghost")
		Ui.text(P.f, P.w - 46, P.h - 54, 46, 52, tostring(Economy.weekly.shadow), 28, C.text, "black")
	end
end

return { title = "Слова недели", draw = draw }
