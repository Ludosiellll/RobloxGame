--!strict
-- Терминал: следующий этаж. Слева база из контейнеров, как она есть, и пунктиром — какой станет.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local State = require("../State")
local Style = require("../Style")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function box(f: Frame, y: number, w: number, h: number, n: number, have: boolean, next_: boolean)
	if have then
		local b = Ui.board(f, 0, y, w, h, if n % 2 == 0 then "blue" else "orange", { name = "Floor" })
		-- гофра контейнера и огоньки занятых мест
		for i = 1, 12 do
			Ui.frame(b, i * w / 13, 6, 2, h - 14, C.ink, nil, { BackgroundTransparency = 0.8 })
		end
		local lit = 0
		for slot in State.me.base.slots do
			if (Places.parse(slot) :: any).floor == n then
				lit += 1
			end
		end
		for i = 1, Places.count(n, "compute") do
			Ui.frame(b, 16 + (i - 1) * 20, h / 2 - 7, 13, 11, if i <= lit then C.paper else C.ink, 2)
		end
	else
		local b = Ui.mark(f, 4, y + 2, w - 8, h - 4, "rim", if next_ then C.ink else C.line)
		local m, r = Style.slice.rim, Style.cut.rim
		b.ScaleType, b.SliceScale, b.SliceCenter = Enum.ScaleType.Slice, Style.dense, Rect.new(m[1], m[2], r[3] - m[3], r[4] - m[4])
		if next_ then
			Ui.text(b, 0, 0, w - 8, h - 6, "+", 34, C.ink, "black", Ui.MIDDLE)
		end
	end
end

local function draw(P: any)
	local me = State.me
	local have = me.base.floors
	local price = Economy.floorPrice(have)
	local lw = P.w * 0.4
	local n = Places.FLOORS
	local bh = math.min(46, (P.h - 10) / n - 5)
	local tower = Ui.frame(P.f, 8, (P.h - n * (bh + 5)) / 2, lw - 30, n * (bh + 5))
	for i = 1, n do
		box(tower, (n - i) * (bh + 5), lw - 30, bh, i, i <= have, i == have + 1)
	end
	local x, w = lw + 20, P.w - lw - 30
	if have >= 4 then -- с четвёртого этажа базу растят ещё и пристройки
		Ui.button(P.f, x + w - 160, P.h - 82, 160, 72, tr("Пристройки"), "plain", function()
			P.open("rooms")
		end, { name = "rooms", size = 20 })
	end
	if not price then
		Ui.text(P.f, x, P.h / 2 - 40, w, 80, tr("Все этажи построены. Выше только облака."), 26, C.text, "black", Ui.WRAP)
		return
	end
	Ui.text(P.f, x, 0, w, 46, tr("Ещё один этаж"), 36, C.text, "black")
	for i, r in { "Больше мест для компьютеров", "Железо мощнее прежнего", "Место под питание и холод" } do
		Ui.mark(P.f, x, 60 + (i - 1) * 42, 32, 28, "tick", C.good)
		Ui.text(P.f, x + 44, 56 + (i - 1) * 42, w - 46, 36, tr(r), 24, C.text, "bold")
	end
	local poor = price > me.tokens
	Ui.button(P.f, x, P.h - 82, math.min(if have >= 4 then w - 170 else w, 380), 72, tr("Построить за {n}", { n = Ui.num(price) }), "main", function()
		if poor then
			State.told("say", tr("Не хватает токенов: {n}", { n = Ui.num(price - me.tokens) }))
		else
			State.go("floor")
		end
	end, { name = "floor", off = poor, size = 26, under = not poor })
end

return { title = "Новый этаж", draw = draw }
