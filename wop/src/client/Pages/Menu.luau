--!strict
-- Меню: три большие таблички — куда идти сегодня, под ними остальные. Жёлтая с вспышкой — там есть что забрать или сделать сегодня.
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local rows: { { { any } } } = {
		{
			{ "ladder", "ladder", "Лестница", "green" },
			{ "daily", "day", "Задание дня", "orange", not me.daily.done and me.gen >= 5 },
			{ "gift", "gift", "Подарок", "blue", State.now() >= me.daily.gift },
		},
		{ { "season", "cup", "Сезон" }, { "week", "war", "Война ИИ" }, { "words", "star", "Слова недели" }, { "album", "album", "Альбом" } },
		{ { "cage", "cage", "Клетка", nil, me.grudge ~= nil }, { "looks", "crown", "Облики" }, { "settings", "gear", "Настройки" } },
	}
	local gap = 10
	local top = P.h * 0.4
	local low = (P.h - top - gap * 2 - 6) / 2
	local y = 0
	for r, list in rows do
		local h = if r == 1 then top else low
		local w = (P.w - gap * (#list - 1)) / #list
		for i, x in list do
			local cap = Ui.tap(P.f, (i - 1) * (w + gap), y, w, h, "menu-" .. x[1], if x[5] then "yellow" else x[4] or "white", function()
				P.open(x[1])
			end)
			local big = r == 1
			local side = math.min(h - 14, if big then 96 else 66)
			local size = if big then 32 else 24
			local text = tr(x[3])
			local room = w - side - 26
			local fit = Ui.fit(text, room, size, "black", 20)
			local two = Ui.measure(text, fit, "black") > room
			local tw = if two then room else math.min(room, Ui.measure(text, fit, "black"))
			local x0 = math.max(8, (w - side - 8 - tw) / 2)
			Ui.pic(cap, x0, (h - side) / 2 - 1, side, x[2])
			Ui.text(cap, x0 + side + 8, 0, w - x0 - side - 12, h - 4, text, fit, C.ink, "black", { TextWrapped = two })
			if x[5] then
				Ui.burst(cap, w - 38, -10, 46, "!", 24, "main").Name = "Dot"
			end
		end
		y += h + gap
	end
end

return { title = "Меню", draw = draw }
