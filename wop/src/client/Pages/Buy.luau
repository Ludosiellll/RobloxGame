--!strict
-- Железо для одного места: что станет лучше, сколько стоит и почему пока нельзя.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local TITLE: { [string]: string } = { compute = "Компьютер на это место", power = "Питание для базы", cool = "Охлаждение для базы", decor = "Украшение" }

local function count(slots: { [string]: string }, id: string): number
	local n = 0
	for _, x in slots do
		n += if x == id then 1 else 0
	end
	return n
end
-- та же цена, что посчитает сервер: подаренное даром, торг, возврат за прежнее
local function cost(slot: string, it: any): number
	local b = State.me.base
	local free = b.free or {}
	local price = if count(b.slots, it.id) < (free[it.id] or 0) then 0 elseif table.find(State.me.perks, "haggle") then math.ceil(it.price * 0.95) else it.price
	local old = b.slots[slot]
	if old then
		price -= if count(b.slots, old) <= (free[old] or 0) then 0 else math.floor(Hardware.byId[old].price * Economy.sell)
	end
	return price
end
local function floorFor(it: any): number
	local f = State.me.base.floors
	while f < Places.FLOORS and it.tier > Economy.tier(it.kind, f) do
		f += 1
	end
	return f
end

local function line(f: Frame, y: number, w: number, icon: string, text: string, color: Color3?)
	Ui.icon(f, 10, y + 2, 17, icon, color or C.soft)
	Ui.text(f, 32, y, w - 38, 21, text, Ui.fit(text, w - 40, 15, "bold", 11), color or C.ink, "bold")
end

local function draw(P: any)
	local me = State.me
	local slot: string = P.arg
	local at = Places.parse(slot) :: any
	local kind = at.kind
	P.title(tr(TITLE[kind]))
	local mine: string? = me.base.slots[slot]
	local list: { any } = {}
	local top = Economy.tier(kind, me.base.floors)
	for _, it in Hardware.list do
		if it.kind == kind and it.id ~= mine and (kind == "decor" or not mine or it.tier > Hardware.byId[mine].tier) then
			table.insert(list, it)
		end
	end
	-- показываем до пяти: лучшие из доступных и одну следующую, чтобы было куда расти
	if kind ~= "decor" then
		local open: number = 0
		for i, it in list do
			open = if it.tier <= top then i else open
		end
		local last: number = math.min(#list, open + 1)
		local from: number = math.max(1, last - 4)
		if not mine and me.gen <= 2 then
			from, last = 1, math.min(#list, 3)
		end
		list = table.move(list, from, last :: number, 1, {} :: { any })
	end
	local head = if mine then 54 else 0
	if mine then
		local it = Hardware.byId[mine]
		local back = math.floor(it.price * Economy.sell)
		Ui.text(P.f, 0, 0, P.w - 250, 44, tr("Сейчас: {name}", { name = tr(it.name) }), 17, C.dim, "bold")
		Ui.button(P.f, P.w - 220, 0, 220, 46, tr("Продать за {n}", { n = Ui.num(back) }), "plain", function()
			State.go("sell", slot)
			P.close()
		end, { name = "sell", size = 16 })
	end
	local gap = 10
	local h = math.min(P.h - head, 330)
	local n = math.max(1, #list)
	local w = math.min(if n <= 3 then 236 else 190, (P.w - gap * (math.min(n, 5) - 1)) / math.min(n, 5))
	local f = P.f
	if n > 5 then
		f = Ui.make("ScrollingFrame", P.f, { Position = UDim2.fromOffset(0, head), Size = UDim2.fromOffset(P.w, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(n * (w + gap), 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, Name = "List" })
	end
	local from = if n > 5 then 0 else (P.w - n * (w + gap) + gap) / 2
	for i, it in list do
		local y = if n > 5 then 0 else head
		local locked = it.tier > top
		local price = cost(slot, it)
		local poor = price > me.tokens
		local card = Ui.sticker(f, from + (i - 1) * (w + gap), y, w, h)
		card.Name = "item-" .. it.id
		card.ClipsDescendants = true
		local ph = h - 172
		local hole = Ui.frame(card, 6, 6, w - 12, ph, C.shelf, 4)
		Portrait.item(hole, it.id, 0, 2, w - 12, ph - 4, { dark = locked })
		local name = tr(it.name)
		local fits = Ui.fit(name, w - 20, 17, "black", 14)
		local two = Ui.measure(name, fits, "black") > w - 20 -- длинное имя — в две строки помельче
		Ui.text(card, 10, ph + (if two then 6 else 10), w - 16, if two then 32 else 24, name, if two then 14 else fits, C.ink, "black", { TextWrapped = true })
		local y2 = ph + 36
		if it.kind == "compute" then
			line(card, y2, w, "compute", tr("+{n} вычислений", { n = Ui.num(it.tf) }))
			local b = me.base
			local old = if mine then Hardware.byId[mine] else nil
			local watts = b.watts + it.watts - (if old then old.watts else 0)
			local heat = b.heat + it.heat - (if old then old.heat else 0)
			line(card, y2 + 23, w, "power", tr("{n} Вт", { n = Ui.num(it.watts) }) .. (if watts > b.power then tr(", не хватит света") else ""), if watts > b.power then Color3.fromHex("#b3301c") else C.soft)
			line(card, y2 + 46, w, "heat", tr("жар {n}", { n = Ui.num(it.heat) }) .. (if heat > b.cool then tr(", будет жарко") else ""), if heat > b.cool then Color3.fromHex("#b3301c") else C.soft)
		else
			line(card, y2, w, if it.kind == "power" then "power" elseif it.kind == "cool" then "cool" else "star", if it.kind == "power" then tr("+{n} Вт", { n = Ui.num(it.supply) }) elseif it.kind == "cool" then tr("уносит жара {n}", { n = Ui.num(it.cool) }) else tr("слава +{n}", { n = it.fame }))
			Ui.text(card, 10, y2 + 25, w - 18, 42, tr(it.about), 13, C.soft, "body", Ui.WRAP)
		end
		local need = if locked then tr("Нужен этаж {n}", { n = floorFor(it) }) else nil
		local label = need or (if price > 0 then Ui.num(price) elseif price == 0 then tr("Бесплатно") else "+" .. Ui.num(-price))
		Ui.button(card, 6, h - 64, w - 12, 58, label, "main", function()
			if locked then
				State.told("say", tr("Такое железо привезут, когда будет этаж {n}", { n = floorFor(it) }))
			elseif poor then
				State.told("say", tr("Не хватает токенов: {n}", { n = Ui.num(price - me.tokens) }))
			else
				State.go("buy", slot, it.id)
			end
		end, { name = "buy-" .. it.id, off = locked or poor, icon = if need then "lock" else "token", size = Ui.fit(label, w - 60, 20, "black", 13), sub = if poor and not locked then tr("не хватает {n}", { n = Ui.num(price - me.tokens) }) else nil })
		if not locked and not poor then
			Ui.rise(card, 26, (i - 1) * 0.04)
		end
	end
end

return { title = "Железо", draw = draw }
