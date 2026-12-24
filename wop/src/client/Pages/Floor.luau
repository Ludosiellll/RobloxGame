--!strict
-- Терминал: следующий этаж. Слева база из контейнеров, как она есть, и пунктиром — какой станет.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function box(f: Frame, y: number, w: number, h: number, n: number, have: boolean, next_: boolean)
	local b = Ui.frame(f, 0, y, w, h, if have then C.plate2 else nil, 3)
	if have then
		-- гофра контейнера и огоньки занятых мест
		for i = 1, 12 do
			Ui.frame(b, i * w / 13, 4, 2, h - 8, C.plate)
		end
		local lit = 0
		for slot in State.me.base.slots do
			if (Places.parse(slot) :: any).floor == n then
				lit += 1
			end
		end
		for i = 1, Places.count(n, "compute") do
			Ui.frame(b, 14 + (i - 1) * 18, h - 14, 11, 5, if i <= lit then State.color() else C.line, 1)
		end
	else
		Ui.make("UIStroke", b, { Color = if next_ then State.color() else C.line, Thickness = if next_ then 2.5 else 1.5 })
	end
	Ui.text(b, w - 40, 0, 30, h, tostring(n), 17, if have then C.text elseif next_ then State.color() else C.line, "black", Ui.RIGHT)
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
	if not price then
		Ui.text(P.f, x, P.h / 2 - 40, w, 80, tr("Все этажи построены. Выше только облака."), 24, C.text, "black", Ui.WRAP)
		return
	end
	Ui.text(P.f, x, 6, w, 40, tr("Этаж {n}", { n = have + 1 }), 34, C.text, "black")
	local best = Economy.tier("compute", have + 1)
	local rows = {
		{ "compute", tr("Мест под компьютеры: +{n}", { n = Places.count(have + 1, "compute") }) },
		{ "up", tr("Железо до ступени {n} из 12", { n = best }) },
		{ "power", tr("Ещё одно место под питание и охлаждение") },
		{ "star", tr("Украшений можно больше на {n}", { n = Places.count(have + 1, "decor") }) },
	}
	for i, r in rows do
		Ui.icon(P.f, x, 58 + (i - 1) * 34, 24, r[1], State.color())
		Ui.text(P.f, x + 36, 54 + (i - 1) * 34, w - 40, 32, r[2], Ui.fit(r[2], w - 44, 17, "body", 12), C.text)
	end
	local poor = price > me.tokens
	Ui.button(P.f, x, P.h - 76, math.min(w, 330), 66, tr("Построить за {n}", { n = Ui.num(price) }), "main", function()
		if poor then
			State.told("say", tr("Не хватает токенов: {n}", { n = Ui.num(price - me.tokens) }))
		else
			State.go("floor")
		end
	end, { name = "floor", off = poor, icon = "floor", size = 20, sub = if poor then tr("не хватает {n}", { n = Ui.num(price - me.tokens) }) else nil })
	if poor then
		local minutes = math.ceil((price - me.tokens) / math.max(1, me.base.rate))
		Ui.text(P.f, x, P.h - 104, w, 22, tr("база сама накопит за {t}", { t = Ui.clock(minutes * 60) }), 14, C.dim)
	end
end

return { title = "Новый этаж", draw = draw }
