--!strict
-- Пристройки: карточки в ряд, ближайшая первой. Своя — с галочкой в конце, для чужого этажа — замок.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local List = require("@game/ReplicatedStorage/Shared/data/Rooms")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local have = me.base.rooms or {}
	local list = table.clone(List.list)
	local function place(r: List.Room): number
		return (if have[r.key] then 1000 else 0) + (table.find(List.list, r) :: number)
	end
	table.sort(list, function(a, b)
		return place(a) < place(b)
	end)
	local w, gap, h = 236, 12, math.min(P.h, 330)
	local f = Ui.make("ScrollingFrame", P.f, { Size = UDim2.fromOffset(P.w + 12, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(#list * (w + gap), 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, Name = "List" })
	for i, r in list do
		local own, locked = have[r.key] == true, me.base.floors < r.floor
		local price, old = Economy.roomPrice(have, r.key)
		local poor = price > me.tokens
		local card = Ui.sticker(f, (i - 1) * (w + gap), 0, w, h)
		card.Name, card.ClipsDescendants = "card-" .. r.key, true
		local name, about = tr(r.name), if old and not own then tr("Вместо комнаты «{name}», одна на базу", { name = tr(List.by[old].name) }) else tr(r.about)
		local lines = Ui.lines(about, 20, "bold", w - 24)
		local ph = h - 74 - 30 - lines * 23
		local hole = Ui.frame(card, 6, 6, w - 12, ph, C.bench, 4)
		Portrait.item(hole, r.look, 0, 2, w - 12, ph - 4, { bright = true, near = if r.look == "garland" then 0.62 else nil })
		if locked then
			Ui.icon(Ui.frame(hole, w - 52, 6, 34, 34, C.ink, 17), 7, 7, 20, "lock", C.text)
		end
		Ui.text(card, 10, ph + 8, w - 18, 26, name, Ui.fit(name, w - 22, 20, "black", 16), C.ink, "black")
		Ui.text(card, 10, ph + 34, w - 18, lines * 23 + 2, about, 20, C.ink, "bold", { TextWrapped = true, Name = "Gain" })
		if own then
			Ui.icon(card, 12, h - 52, 30, "check", C.ink)
			Ui.text(card, 50, h - 64, w - 60, 54, tr("Уже стоит"), 20, C.ink, "bold")
			continue
		end
		Ui.button(card, 6, h - 64, w - 12, 58, if locked then tr("Нужен этаж {n}", { n = r.floor }) else Ui.num(price), "main", function()
			if locked then
				State.told("say", tr("Сначала нужен этаж {n}", { n = r.floor }))
			elseif poor then
				State.told("say", tr("Не хватает токенов: {n}", { n = Ui.num(price - me.tokens) }))
			else
				State.go("room", r.key)
			end
		end, { name = "room-" .. r.key, off = locked or poor, icon = if locked then "lock" else "token", size = 20 })
	end
end

return { title = "Пристройки", draw = draw }
