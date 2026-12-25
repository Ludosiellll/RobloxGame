--!strict
-- Меню: десять крупных клавиш. Точка — там есть что забрать или сделать сегодня.
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local list: { { any } } = {
		{ "season", "cup", "Сезон" },
		{ "ladder", "ladder", "Лестница" },
		{ "daily", "day", "Задание дня", not me.daily.done and me.gen >= 5 },
		{ "gift", "gift", "Подарок", State.now() >= me.daily.gift },
		{ "week", "war", "Война ИИ" },
		{ "words", "star", "Слова недели" },
		{ "album", "album", "Альбом" },
		{ "cage", "cage", "Клетка", me.grudge ~= nil },
		{ "looks", "crown", "Облики" },
		{ "settings", "gear", "Настройки" },
	}
	local gap = 10
	local h = math.min(150, (P.h - gap) / 2)
	local i = 0
	for r, n in { 5, 5 } do
		local w = (P.w - gap * (n - 1)) / n
		for k = 1, n do
			i += 1
			local x = list[i]
			local b = Ui.button(P.f, (k - 1) * (w + gap), (r - 1) * (h + gap), w, h, "", "plain", function()
				P.open(x[1])
			end, { name = "menu-" .. x[1] })
			local cap = b:FindFirstChild("Cap") :: Frame
			Ui.icon(cap, (w - 60) / 2, 18, 60, x[2], State.color())
			-- длинное имя (по-английски) — в две строки, мельче не делаем
			local two = Ui.measure(tr(x[3]), 22, "bold") > w - 12
			Ui.text(cap, 4, h - 64, w - 8, 50, tr(x[3]), if two then 20 else 22, C.text, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
			if x[4] then
				Ui.frame(cap, w - 28, 12, 16, 16, State.color(), 8, { Name = "Dot" })
			end
		end
	end
end

return { title = "Меню", draw = draw }
