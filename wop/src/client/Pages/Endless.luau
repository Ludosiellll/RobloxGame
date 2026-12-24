--!strict
-- Бесконечная лестница: следующий соперник тенью и условие боя, свой рекорд и доска сезона. Проиграл — назад до привала.
local Climb = require("@game/ReplicatedStorage/Shared/core/Climb")
local Conds = require("@game/ReplicatedStorage/Shared/data/Conds")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local e = me.endless or { open = false, run = 0, top = 0, best = 0 }
	if not e.open then
		Ui.text(P.f, 60, 0, P.w - 120, P.h - 40, tr("Пройди всю лестницу, и она станет бесконечной."), 24, C.text, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local lw = P.w * 0.56
	local ph = P.h - 80
	local s = Climb.endless(if me.season then me.season.n else 0, e.run + 1)
	local foe: any = s.foe
	local cond = Conds.by[(s.conds :: { string })[1]]
	local left = Ui.frame(P.f, 0, 0, lw, ph, C.plate2, 6, { ClipsDescendants = true })
	local pw = 170
	Ui.frame(left, 0, 0, pw, ph, State.deep(foe.ai))
	Portrait.prompt(left, foe.prompts[1][if State.lang == "ru" then 1 else 2], foe.ai, 0, 4, pw, ph - 8, { dark = true })
	local x, w = pw + 16, lw - pw - 26
	local nick = tr(foe.nick)
	local lines = Ui.lines(nick, 24, "black", w)
	Ui.text(left, x, 8, w, lines * 29, nick, 24, C.text, "black", { TextWrapped = true })
	local y = 16 + lines * 29
	Ui.text(left, x, y, w, 28, if State.lang == "ru" then cond.ru else cond.en, 20, State.color(), "black")
	Ui.text(left, x, y + 28, w, 52, if State.lang == "ru" then cond.good else cond.goodEn, 20, C.text, "body", Ui.WRAP)
	-- до привала: пять клеток
	Ui.text(left, x, ph - 62, w, 28, tr("До привала"), 20, C.text, "bold")
	for i = 1, Climb.REST do
		Ui.frame(left, x + (i - 1) * 40, ph - 30, 34, 14, if i <= e.run % Climb.REST then State.color() else C.line, 4)
	end
	Ui.button(P.f, 0, P.h - 70, lw, 66, tr("Написать промпт"), "main", function()
		P.close()
		State.go("endless")
	end, { name = "endless-go", icon = "pen", size = 22 })

	-- доска сезона: число только у первого и у меня
	local bx = lw + 16
	local bw = P.w - bx
	Ui.icon(P.f, bx, 4, 30, "cup", State.color())
	Ui.text(P.f, bx + 40, 0, bw - 40, 38, tr("Мой рекорд: {n}", { n = e.top }), 22, C.text, "black")
	local top = (State.endless or { top = {} }).top
	if #top == 0 then
		Ui.text(P.f, bx, 50, bw, 90, tr("Доска сезона пуста. Стань первым!"), 20, C.text, "body", Ui.WRAP)
		return
	end
	local list = Ui.make("ScrollingFrame", P.f, { Name = "Top", Position = UDim2.fromOffset(bx, 46), Size = UDim2.fromOffset(bw, P.h - 46), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, #top * 46), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	for i, r in top do
		local own = r.user == State.user
		local ink = if own then C.ink else C.text
		local row = Ui.frame(list, 0, (i - 1) * 46, bw - 10, 42, if own then State.color() elseif i <= 3 then C.plate2 else nil, 4)
		if i <= 3 then
			Ui.icon(row, 10, 8, 26, if i == 1 then "crown" else "star", if own then C.ink else State.color())
		end
		Ui.text(row, 46, 0, bw - 120, 42, r.nick, 20, ink, "bold")
		if i == 1 then
			Ui.text(row, bw - 80, 0, 60, 42, Ui.num(r.points), 22, ink, "black", Ui.RIGHT)
		end
	end
end

return { title = "Без конца", draw = draw }
