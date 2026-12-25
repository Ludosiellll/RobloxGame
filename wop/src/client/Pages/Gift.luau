--!strict
-- Подарок дня: семь коробок в ряд, сегодняшняя крупнее и единственная с числом.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local t = State.now()
	local ready = t >= me.daily.gift
	local alive = me.daily.gift > 0 and t < me.daily.gift - Economy.giftEvery + Economy.giftLost
	-- streak — уже забранные подряд
	local streak = if alive or not ready then me.daily.streak else 0
	local today = if ready then streak + 1 else streak
	local gap = 8
	local small = (P.w - gap * 6) / 8
	local big = small * 2
	local h = math.min(P.h - 96, 220)
	local x = 0
	for d = 1, 7 do
		local n = if today > 7 then today - 7 + d else d
		local own = n == today
		local w = if own then big else small
		local got = n < today or (own and not ready)
		local bh = if own then h else h - 60
		local f = Ui.board(P.f, x, (h - bh) / 2 + 4, w, bh, if own then "yellow" elseif got then "white" elseif n % 7 == 0 then "blue" else "card", { name = "Day", tilt = ({ -1.5, 1, 1.6, -1 })[d % 4 + 1] * (if own then 0.6 else 1) })
		local s = if own then math.min(w - 30, 124) else math.min(w - 14, 70)
		local sy = (bh - s) / 2 - (if own then 26 else 2)
		if got then
			Ui.mark(f, (w - s) / 2, sy + s * 0.06, s, s * 0.88, "tick", C.good)
		else
			Ui.toy(f, (w - s) / 2, sy, s, if n % 7 == 0 then "ghost" else "gift")
		end
		if own then
			local pay = Ui.num(Economy.gift(n, me.base.rate) * (if me.owns.plus then 2 else 1))
			Ui.text(f, 4, bh - 66, w - 8, 50, pay, Ui.fit(pay, w - 16, 40, "black", 20), C.ink, "black", Ui.MIDDLE)
		end
		x += w + gap
	end
	Ui.text(P.f, 4, P.h - 82, P.w - 364, 78, tr("Приходи каждый день: подарок растёт. На седьмой день будут теневые монеты."), 22, C.text, "bold", { TextWrapped = true })
	local b = Ui.button(P.f, P.w - 340, P.h - 78, 336, 72, if ready then tr("Забрать") else "", if ready then "main" else "plain", function()
		if ready then
			State.go("gift")
		end
	end, { name = "take-gift", size = 32, off = not ready, under = ready })
	if not ready then
		local title = (b :: any).Cap.Title :: TextLabel
		title.TextXAlignment, title.Position, title.Size = Enum.TextXAlignment.Center, UDim2.new(), UDim2.new(1, 0, 1, -4)
		P.tick(function()
			Ui.write(title, tr("Следующий через {t}", { t = Ui.clock(me.daily.gift - State.now()) }), 22, "bold")
		end)
	end
end

return { title = "Подарок дня", draw = draw }
