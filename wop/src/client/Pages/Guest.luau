--!strict
-- Все базы заняты: что можно и без своей. База появится сама — тогда страница закроется.
local Next = require("../Next")
local Round = require("../Round")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	Ui.text(P.f, 4, 0, P.w - 8, 60, tr("Твоя база появится сама, как только место освободится. Всё остальное уже работает."), 22, C.text, "bold", { TextWrapped = true, Name = "About" })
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
		local b = Ui.button(P.f, (i - 1) * (w + gap), 72, w, h, "", "plain", x[5], { name = "guest-" .. x[1], paint = ({ "yellow", "blue", "green", "white" })[i] })
		local cap = b:FindFirstChild("Cap") :: Frame
		local side = math.min(100, h - 128)
		Ui.pic(cap, (w - side) / 2, 8, side, x[2])
		Ui.text(cap, 14, h - 122, w - 26, 52, tr(x[3]), 24, C.ink, "black", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		Ui.text(cap, 14, h - 70, w - 26, 54, tr(x[4]), 20, C.ink, "body", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
	P.tick(function()
		if not State.me.guest then
			P.close()
		end
	end)
end

return { title = "Пока без базы", draw = draw }
