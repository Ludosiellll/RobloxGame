--!strict
-- Лавка: полка коробок с картинками, листается вбок. Цена в Robux на клавише, что даёт — одной фразой.
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Prompt = require("../Prompt")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local ART: { [string]: string } = { double = "pile3", nightshift = "night", gold = "gold", album = "album", skins = "skins", finishers = "scenes", starter = "starter", tokens1 = "pile1", tokens2 = "pile2", tokens3 = "tokens2", train10 = "hurry", train60 = "hurry", train480 = "hurry", night2 = "cloth", bossback = "retry", bossword = "boss", rain = "rain", gift = "gift", plus = "plus" }
local scroll = 0

local function draw(P: any)
	local me = State.me
	local list = {}
	-- сначала разовый набор и навсегда, потом токены и остальное
	for pass = 1, 3 do
		for _, it in Goods.list do
			local group = if it.once then 1 elseif it.kind ~= "product" then 2 else 3
			if group == pass and (me.goods[it.key] or (me.owns[it.key] and it.kind ~= "product")) then
				table.insert(list, it)
			end
		end
	end
	if #list == 0 then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("Лавка пока закрыта"), 22, C.dim, "bold", Ui.MIDDLE)
		return
	end
	local w, gap = 178, 10
	local h = math.min(P.h - 6, 330)
	local row = Ui.make("ScrollingFrame", P.f, { Name = "List", Size = UDim2.fromOffset(P.w + 12, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(#list * (w + gap) + 12, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, CanvasPosition = Vector2.new(scroll, 0) })
	row:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scroll = row.CanvasPosition.X
	end)
	for i, it in list do
		local have = me.owns[it.key] == true and it.kind ~= "product"
		local ph = h - 176
		local card = Ui.sticker(row, (i - 1) * (w + gap), 0, w, h)
		card.Name = "goods-" .. it.key
		local hole = Ui.frame(card, 6, 6, w - 12, ph, C.plate2, 4)
		local side = math.min(ph - 8, w - 30)
		Ui.picture(hole, (w - 12 - side) / 2, (ph - side) / 2, side, ART[it.key] or "gift")
		if it.kind ~= "product" then
			local tag = if it.kind == "sub" then tr("каждый месяц") else tr("навсегда")
			local tw = Ui.measure(tag, 13, "bold") + 16
			Ui.text(Ui.frame(hole, 6, 6, tw, 22, State.color(), 3), 0, 0, tw, 22, tag, 13, C.ink, "bold", Ui.MIDDLE)
		end
		local name = tr(it.name)
		Ui.text(card, 10, ph + 9, w - 18, 24, name, Ui.fit(name, w - 20, 17, "black", 11), C.ink, "black")
		Ui.text(card, 10, ph + 33, w - 18, 74, tr(it.about), 12.5, C.soft, "body", Ui.WRAP)
		local price = (me.goods[it.key] or { price = it.price }).price
		local credit = (me.credits or {})[it.key]
		local mine = credit and (it.key == "rain" or it.key == "bossword") -- оплачено: осталось написать слово
		Ui.button(card, 6, h - 60, w - 12, 54, if mine then tr("Написать слово") elseif have then tr("Твоё") else `\u{E002}{price}`, if have then "label" else "main", function()
			if mine then
				P.close()
				Prompt.open({ kind = "patch", title = tr(it.name), words = 2, limit = 24, button = tr("Готово"), send = function(text)
					State.go("use", it.key, text)
				end, back = function() end })
			elseif not have then
				State.go("shop", it.key)
			end
		end, { name = "shop-" .. it.key, size = if mine then 16 else 20, sub = if credit then tr("в запасе {n}", { n = credit }) else nil })
	end
end

return { title = "Лавка", draw = draw }
