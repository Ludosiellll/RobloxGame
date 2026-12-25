--!strict
-- Все базы заняты: что можно и без своей. База появится сама — тогда страница закроется.
local Next = require("../Next")
local Round = require("../Round")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	Ui.text(P.f, 0, 0, P.w - 8, 56, tr("Твоя база появится сама, как только место освободится. Всё остальное уже работает."), 22, C.text, "bold", { TextWrapped = true, Name = "About" })
	local list: { { any } } = {
		{ "friends", "friend", "С другом", "Позови или вызови", function()
			P.open("friends")
		end },
		{ "train", "learn", "Обучение", "Учи ИИ, как на базе", function()
			P.open("train")
		end },
		{ "buy", "compute", "Железо впрок", "Встанет сразу на базу", function()
			local buy = Next.pick()
			P.open("buy", if buy then buy.slot else "1-compute-1")
		end },
	}
	if State.me.gen >= Round.GEN then
		table.insert(list, 1, { "round", "pen", "Общий раунд", "Тема на всех и голоса", Round.plan })
	end
	local gap = 12
	local w = (P.w - gap * (#list - 1)) / #list
	local h = math.min(P.h - 72, 230)
	for i, x in list do
		local b = Ui.button(P.f, (i - 1) * (w + gap), 72, w, h, "", "label", x[5], { name = "guest-" .. x[1] })
		local cap = b:FindFirstChild("Cap") :: Frame
		local hole = Ui.frame(cap, 8, 8, w - 16, h - 136, C.bench, 4)
		Ui.icon(hole, (w - 16) / 2 - 32, (h - 136) / 2 - 32, 64, x[2], C.ink)
		Ui.text(cap, 12, h - 122, w - 20, 52, tr(x[3]), 22, C.ink, "black", { TextWrapped = true })
		Ui.text(cap, 12, h - 68, w - 20, 52, tr(x[4]), 20, C.soft, "bold", { TextWrapped = true })
	end
	P.tick(function()
		if not State.me.guest then
			P.close()
		end
	end)
end

return { title = "Пока без базы", draw = draw }
