--!strict
-- Железо для одного места: три карточки — картинка, имя, что даст словами игрока (токены, учёба), цена. Нельзя — сказано почему.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware")
local Next = require("../Next")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local TITLE: { [string]: string } = { compute = "Компьютер на это место", power = "Питание для базы", cool = "Охлаждение для базы", decor = "Украшение" }
local BAD = Color3.fromHex("#b3301c")

local function floorFor(it: any): number
	local f = State.me.base.floors
	while f < Places.FLOORS and it.tier > Economy.tier(it.kind, f) do
		f += 1
	end
	return f
end
-- что случится с базой, если поставить: света не хватит или станет жарко
local function trouble(it: any, mine: string?): string?
	local b = State.me.base
	local old = if mine then Hardware.byId[mine] else nil
	if it.kind ~= "compute" then
		return nil
	elseif b.watts + it.watts - (if old then old.watts else 0) > b.power then
		return tr("Не хватит света")
	elseif b.heat + it.heat - (if old then old.heat else 0) > b.cool then
		return tr("Станет жарко")
	end
	return nil
end

-- число с одним знаком: база новичка растёт долями
local function small(n: number): string
	local s = if n >= 100 then Ui.num(n) else (string.format("%.1f", n):gsub("%.0$", ""))
	return if State.lang == "ru" then (s:gsub("%.", ",")) else s
end
-- Что изменится от покупки. Нет пользы — нет и строки.
local function gains(slot: string, it: any): { string }
	local out = {}
	local g = Next.gain(slot, it.id)
	if g.rate >= 0.05 then
		table.insert(out, tr("+{n} токенов в минуту", { n = small(g.rate) }))
	end
	if g.study >= 1.95 then
		local n = math.round(g.study * 10) / 10
		table.insert(out, tr(if n % 1 == 0 and n >= 5 then "учёба быстрее в {n} раз" else "учёба быстрее в {n} раза", { n = small(n) }))
	elseif g.study >= 1.01 then
		table.insert(out, tr("учёба быстрее на {n} %", { n = math.round((g.study - 1) * 100) }))
	end
	if g.units then
		table.insert(out, tr("потянет компьютеров: {n}, сейчас {was}", { n = g.units, was = g.had or 0 }))
	end
	return out
end

local function draw(P: any)
	local me = State.me
	local slot: string = P.arg
	local kind = (Places.parse(slot) :: any).kind
	local new = me.gen <= 2 and not me.base.slots[slot] -- новичку: только то, что можно поставить, и одна строка пользы
	P.title(tr(TITLE[kind]))
	local mine: string? = me.base.slots[slot]
	local list: { any } = {}
	local top = Economy.tier(kind, me.base.floors)
	for _, it in Hardware.list do
		if it.kind == kind and it.id ~= mine and (kind == "decor" or not mine or it.tier > Hardware.byId[mine].tier) then
			table.insert(list, it)
		end
	end
	-- три: два лучших из доступных и одно следующее, чтобы было куда расти
	if kind ~= "decor" then
		local open: number = 0
		for i, it in list do
			open = if it.tier <= top then i else open
		end
		local last: number = math.min(#list, open + 1)
		local from: number = math.max(1, last - 2)
		if new then
			from, last = 1, math.clamp(open, 1, 3)
		end
		list = table.move(list, from, last :: number, 1, {} :: { any })
	end
	local head = if mine then 58 else 0
	if mine then
		local it = Hardware.byId[mine]
		local back = math.floor(it.price * Economy.sell)
		Ui.text(P.f, 0, 0, P.w - 270, 50, tr("Сейчас: {name}", { name = tr(it.name) }), 20, C.text, "bold")
		Ui.button(P.f, P.w - 250, 0, 250, 52, tr("Продать за {n}", { n = Ui.num(back) }), "plain", function()
			State.go("sell", slot)
			P.close()
		end, { name = "sell" })
	end
	local gap = 12
	local h = math.min(P.h - head, 330)
	local n = math.max(1, #list)
	local many = n > 4
	local w = if many then 210 else math.min(264, (P.w - gap * (n - 1)) / n)
	local f = P.f
	if many then
		f = Ui.make("ScrollingFrame", P.f, { Position = UDim2.fromOffset(0, head), Size = UDim2.fromOffset(P.w + 12, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(n * (w + gap), 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, Name = "List" })
	end
	local from = if many then 0 else (P.w - n * (w + gap) + gap) / 2
	for i, it in list do
		local locked = it.tier > top
		local price = Next.cost(slot, it)
		local poor = price > me.tokens
		local card = Ui.sticker(f, from + (i - 1) * (w + gap), if many then 0 else head, w, h)
		card.Name = "item-" .. it.id
		card.ClipsDescendants = true
		local name = tr(it.name)
		local lines = Ui.lines(name, 20, "black", w - 20)
		local bad = if locked then nil else trouble(it, mine)
		local rows: { { text: string, color: Color3, lines: number } } = {}
		local rh = 0
		local function row(text: string, color: Color3)
			local k = Ui.lines(text, 20, "bold", w - 24)
			table.insert(rows, { text = text, color = color, lines = k })
			rh += k * 23 + 3
		end
		if bad then
			row(bad, BAD)
		end
		for k, text in gains(slot, it) do
			if k == 1 or not new then
				row(text, C.ink)
			end
		end
		-- замена: тёмная часть полосы — то, что стоит сейчас, цветная — прибавка
		local bar = mine ~= nil and kind == "compute"
		local ph = h - 80 - lines * 24 - rh - (if bar then 16 else 0)
		local hole = Ui.frame(card, 6, 6, w - 12, ph, C.bench, 4)
		Portrait.item(hole, it.id, 0, 2, w - 12, ph - 4, { bright = true })
		if locked then
			Ui.icon(Ui.frame(hole, w - 52, 6, 34, 34, C.ink, 17), 7, 7, 20, "lock", C.text)
		end
		Ui.text(card, 10, ph + 8, w - 18, lines * 24 + 2, name, 20, C.ink, "black", { TextWrapped = true })
		local y = ph + 10 + lines * 24
		for _, r in rows do
			Ui.text(card, 10, y, w - 18, r.lines * 23 + 2, r.text, 20, r.color, "bold", { TextWrapped = true, Name = "Gain" })
			y += r.lines * 23 + 3
		end
		if bar then
			local old = Hardware.byId[mine :: string]
			Ui.frame(card, 10, y + 2, w - 20, 10, C.label2, 3)
			Ui.frame(card, 10, y + 2, (w - 20) * it.tier / 12, 10, State.color(), 3, { Name = "Strength" })
			Ui.frame(card, 10, y + 2, (w - 20) * old.tier / 12, 10, C.soft, 3)
		end
		local label = if locked then tr("Нужен этаж {n}", { n = floorFor(it) }) elseif price > 0 then Ui.num(price) elseif price == 0 then tr("Бесплатно") else "+" .. Ui.num(-price)
		Ui.button(card, 6, h - 64, w - 12, 58, label, "main", function()
			if locked then
				State.told("say", tr("Такое железо привезут, когда будет этаж {n}", { n = floorFor(it) }))
			elseif poor then
				State.told("say", tr("Не хватает токенов: {n}", { n = Ui.num(price - me.tokens) }))
			else
				Next.buy(slot, it.id)
			end
		end, { name = "buy-" .. it.id, off = locked or poor, icon = if locked then "lock" else "token", size = 20 })
		if not locked and not poor then
			Ui.rise(card, 26, (i - 1) * 0.04)
		end
	end
end

return { title = "Железо", draw = draw }
