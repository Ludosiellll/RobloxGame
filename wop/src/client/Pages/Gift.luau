--!strict
-- Подарок дня: семь коробок в ряд, сегодняшняя крупнее.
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
	local big = small * 2 - 0
	local h = math.min(P.h - 92, 210)
	local x = 0
	for d = 1, 7 do
		local n = if today > 7 then today - 7 + d else d
		local own = n == today
		local w = if own then big else small
		local got = n < today or (own and not ready)
		local f = Ui.frame(P.f, x, if own then 0 else 24, w, if own then h else h - 24, if own then C.label else C.plate2, 6)
		local ink = if own then C.ink elseif got then C.dim else C.text
		Ui.text(f, 0, 8, w, 22, tr("день {n}", { n = n }), if own then 17 else 14, ink, "bold", Ui.MIDDLE)
		local s = if own then 84 else 40
		Ui.icon(f, (w - s) / 2, (if own then h else h - 24) / 2 - s / 2 - 4, s, if got then "check" elseif n % 7 == 0 then "shadow" else "gift", if own then State.deep() elseif got then C.dim else State.color())
		local pay = Ui.num(Economy.gift(n, me.base.rate) * (if me.owns.plus then 2 else 1))
		Ui.text(f, 2, (if own then h else h - 24) - 36, w - 4, 26, pay, Ui.fit(pay, w - 6, if own then 24 else 15, "black", 10), ink, "black", Ui.MIDDLE)
		x += w + gap
	end
	Ui.text(P.f, 2, h + 10, P.w * 0.5, 60, tr("Приходи каждый день: подарок растёт. На седьмой день сверху три теневые монеты."), 15, C.dim, "body", Ui.WRAP)
	local b = Ui.button(P.f, P.w - 330, P.h - 74, 326, 66, if ready then tr("Забрать") else "", if ready then "main" else "plain", function()
		if ready then
			State.go("gift")
		end
	end, { name = "take-gift", icon = if ready then "gift" else nil, size = 23, off = not ready })
	if not ready then
		local title = (b :: any).Cap.Title :: TextLabel
		title.TextXAlignment, title.Position, title.Size = Enum.TextXAlignment.Center, UDim2.new(), UDim2.fromScale(1, 1)
		P.tick(function()
			title.Text = tr("следующий через {t}", { t = Ui.clock(me.daily.gift - State.now()) })
			title.TextSize = 18
		end)
	end
end

return { title = "Подарок дня", draw = draw }
