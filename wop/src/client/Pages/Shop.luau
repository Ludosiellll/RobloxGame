--!strict
-- Лавка: крупные картинки, имя и цена. Нажал на картинку — что внутри; нажал на цену — окно покупки Roblox.
local Boost = require("../Boost")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Ids = require("@game/ReplicatedStorage/Shared/data/Ids")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local ART: { [string]: string } = { double = "double", nightshift = "night", gold = "gold", album = "album", skins = "skins", finishers = "scenes", starter = "starter", tokens1 = "pile1", tokens2 = "pile2", tokens3 = "pile3", train10 = "hurry", train60 = "hurry", train480 = "hurry", night2 = "cloth", bossback = "retry", bossword = "boss", rain = "rain", gift = "gift", bank2 = "pile1", plus = "plus", birthbolt = "scenes", birthdrone = "scenes", birthcake = "scenes", birthglitch = "scenes", winstatue = "scenes", windisco = "scenes", winufo = "scenes", theme = "boss", retry = "retry", poster = "rain" }
local COVER: { [string]: boolean } = { birthbolt = true, birthdrone = true, birthcake = true, birthglitch = true, winstatue = true, windisco = true, winufo = true }
local scroll = 0

-- Картинка товара на плитке. У эффектов своя, со своим фоном: миниатюра пропуска во всю плитку. У товаров (не пропусков) миниатюр в документации Roblox нет, там атлас.
local function art(tile: Frame, key: string, w: number, h: number, pad: number)
	local id = Ids[key]
	if COVER[key] and id then
		Ui.make("ImageLabel", tile, { Name = "cover-" .. key, Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Image = `rbxthumb://type=GamePass&id={id}&w=150&h=150`, ScaleType = Enum.ScaleType.Crop, round = 6 })
	else
		local side = math.min(h, w) - pad
		Ui.picture(tile, (w - side) / 2, (h - side) / 2, side, ART[key] or "gift")
	end
end

-- verb: на плитке название стоит прямо над кнопкой, а на странице товара оно далеко, поэтому там «Купить» и цена
local function price(P: any, parent: Instance, it: any, x: number, y: number, w: number, h: number, verb: boolean?)
	local me = State.me
	local have = me.owns[it.key] == true and it.kind ~= "product"
	local cost = (me.goods[it.key] or { price = it.price }).price
	local paid = ((me.credits or {})[it.key] or 0) > 0
	local mine = paid and (it.key == "rain" or it.key == "bossword" or it.key == "poster") -- оплачено: осталось написать слово
	local again = paid and it.key == "retry" -- попытка в запасе
	local label = if again then tr("Переиграть") elseif mine then tr("Написать") elseif have then tr("Твоё") else (if verb then `{tr("Купить")}  \u{E002}{cost}` else `\u{E002}{cost}`)
	Ui.button(parent, x, y, w, h, label, if have then "label" else "main", function()
		if again then
			State.go("retry")
		elseif it.key == "poster" and mine then
			P.open("poster")
		elseif mine then
			P.close()
			Boost.write(it.key)
		elseif it.skip then
			P.open("train") -- «Доучить» покупают там, где видно, из чего будет выбор
		elseif not have then
			State.go("shop", it.key)
		end
	end, { name = "shop-" .. it.key, size = 22 })
end

-- Один товар крупно: картинка и что он даёт.
local function one(P: any, it: any)
	P.title(tr(it.name))
	local side = math.min(P.h, 320)
	local hole = Ui.frame(P.f, 0, 0, side, side, C.shelf, 6)
	art(hole, it.key, side, side, 20)
	local x = side + 24
	local w = P.w - x
	Ui.story(P.f, x, 0, w, side - 100, tr(it.about), 26, C.text, "bold")
	price(P, P.f, it, x, side - 78, math.min(w - 210, 280), 74, true)
	Ui.button(P.f, P.w - 196, side - 78, 196, 74, tr("Вся лавка"), "plain", function()
		P.open("shop")
	end, { name = "all", icon = "back" })
end

local function draw(P: any)
	local me = State.me
	local item = if P.arg then Goods.by[P.arg] else nil
	if item and item.skip then
		task.defer(P.open, "train")
		return
	elseif item and item.key == "poster" then
		task.defer(P.open, "poster") -- у плаката своя страница с примером
		return
	elseif item then
		one(P, item)
		return
	end
	local list = {}
	-- сначала разовый набор и навсегда, потом токены и остальное. «Доучить» продаётся на странице обучения
	for pass = 1, 3 do
		for _, it in Goods.list do
			local group = if it.once then 1 elseif it.kind ~= "product" then 2 else 3
			if group == pass and not it.skip and (me.goods[it.key] or (me.owns[it.key] and it.kind ~= "product")) then
				table.insert(list, it)
			end
		end
	end
	if #list == 0 then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("Лавка пока закрыта"), 24, C.text, "bold", Ui.MIDDLE)
		return
	end
	local w, gap = 190, 10
	local h = math.min(P.h - 4, 330)
	local row = Ui.make("ScrollingFrame", P.f, { Name = "List", Size = UDim2.fromOffset(P.w + 12, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(#list * (w + gap) + 12, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, CanvasPosition = Vector2.new(scroll, 0) })
	row:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scroll = row.CanvasPosition.X
	end)
	for i, it in list do
		local ph = h - 136
		local card = Ui.make("TextButton", row, { Name = "goods-" .. it.key, Position = UDim2.fromOffset((i - 1) * (w + gap), 0), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.label, Text = "", AutoButtonColor = false, round = 6 })
		card.Activated:Connect(function()
			State.play("tap")
			P.open("shop", it.key)
		end)
		local full = COVER[it.key] and Ids[it.key] ~= nil -- своя картинка идёт до краёв карточки
		local hole = if full then Ui.frame(card, 0, 0, w, ph + 6, C.shelf, 6) else Ui.frame(card, 6, 6, w - 12, ph, C.shelf, 4)
		art(hole, it.key, if full then w else w - 12, if full then ph + 6 else ph, 6)
		if full then -- на пёстрой картинке стрелке нужна плашка
			Ui.frame(hole, w - 42, 8, 34, 34, C.plate, 6)
		end
		Ui.icon(hole, if full then w - 37 else w - 42, if full then 13 else 6, 24, "next", C.text)
		Ui.text(card, 10, ph + 8, w - 16, 56, tr(it.name), 20, C.ink, "black", { TextWrapped = true })
		price(P, card, it, 6, h - 66, w - 12, 60)
	end
end

return { title = "Лавка", draw = draw }
