--!strict
-- Железо для одного места: три карточки — картинка, имя, насколько сильнее (полоса, без чисел), цена. Нельзя — сказано почему.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local TITLE: { [string]: string } = { compute = "Компьютер на это место", power = "Питание для базы", cool = "Охлаждение для базы", decor = "Украшение" }
local GAIN: { [string]: string } = { compute = "Сила", power = "Свет", cool = "Холод" }
local BAD = Color3.fromHex("#b3301c")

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

local function draw(P: any)
	local me = State.me
	local slot: string = P.arg
	local kind = (Places.parse(slot) :: any).kind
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
		if not mine and me.gen <= 2 then
			from, last = 1, math.min(#list, 3)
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
		local price = cost(slot, it)
		local poor = price > me.tokens
		local card = Ui.sticker(f, from + (i - 1) * (w + gap), if many then 0 else head, w, h)
		card.Name = "item-" .. it.id
		card.ClipsDescendants = true
		local name = tr(it.name)
		local lines = Ui.lines(name, 20, "black", w - 20)
		local bad = if locked then nil else trouble(it, mine)
		local ph = h - 70 - lines * 24 - (if kind == "decor" then 14 else 42)
		local hole = Ui.frame(card, 6, 6, w - 12, ph, C.shelf, 4)
		Portrait.item(hole, it.id, 0, 2, w - 12, ph - 4, { dark = locked })
		Ui.text(card, 10, ph + 10, w - 18, lines * 24 + 2, name, 20, C.ink, "black", { TextWrapped = true })
		local y = ph + 12 + lines * 24
		if bad then
			Ui.icon(card, 10, y + 2, 22, if bad == tr("Станет жарко") then "heat" else "power", BAD)
			Ui.text(card, 38, y, w - 42, 26, bad, 20, BAD, "bold")
		elseif kind ~= "decor" then
			-- каждая ступень заметно длиннее прошлой
			local word = tr(GAIN[kind])
			local tw = Ui.measure(word, 20, "bold") + 10
			Ui.text(card, 10, y, tw, 26, word, 20, C.ink, "bold")
			Ui.frame(card, 10 + tw, y + 8, w - 24 - tw, 12, C.label2, 4)
			Ui.frame(card, 10 + tw, y + 8, (w - 24 - tw) * it.tier / (if kind == "compute" then 12 else 6), 12, State.color(), 4, { Name = "Strength" })
		end
		local label = if locked then tr("Нужен этаж {n}", { n = floorFor(it) }) elseif price > 0 then Ui.num(price) elseif price == 0 then tr("Бесплатно") else "+" .. Ui.num(-price)
		Ui.button(card, 6, h - 64, w - 12, 58, label, "main", function()
			if locked then
				State.told("say", tr("Такое железо привезут, когда будет этаж {n}", { n = floorFor(it) }))
			elseif poor then
				State.told("say", tr("Не хватает токенов: {n}", { n = Ui.num(price - me.tokens) }))
			else
				State.go("buy", slot, it.id)
			end
		end, { name = "buy-" .. it.id, off = locked or poor, icon = if locked then "lock" else "token", size = 20 })
		if not locked and not poor then
			Ui.rise(card, 26, (i - 1) * 0.04)
		end
	end
end

return { title = "Железо", draw = draw }
