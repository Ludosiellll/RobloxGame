--!strict
-- Набор новичка: одно предложение за всю игру. Решает сервер (письмо offer/starter), здесь — показать на базе и больше не вспоминать.
local Gain = require("./Gain")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local State = require("./State")
local Toast = require("./Toast")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Offer = {}
local waiting: number?, seen = nil, false -- цена из письма
local price = 0
local calm = 0 -- сколько секунд игрок спокойно стоит на базе
Offer.shown = false

function Offer.close()
	Offer.shown, Toast.shut = false, false
	Ui.show("Offer", false)
end
local function show()
	local item = Goods.by.starter
	waiting, seen = nil, true
	if State.me.owns.starter then
		return
	end
	Offer.shown, Toast.shut = true, true
	local root = Ui.layer("Offer", 15)
	Ui.show("Offer", true)
	Ui.clear(root)
	local W, H = Ui.size()
	Ui.frame(root, -300, -200, W + 600, H + 400, C.veil, nil, { BackgroundTransparency = 0.25, Name = "Veil", Active = true })
	local w, h = math.min(W - 24, 700), 310
	local f = Ui.sticker(root, (W - w) / 2, math.max((H - h) / 2, 56), w, h) -- не под кнопками Roblox
	local hole = Ui.frame(f, 10, 10, 210, h - 104, C.shelf, 5)
	Ui.picture(hole, 5, 2, 200, "starter")
	Ui.text(f, 240, 12, w - 256, 44, tr(item.name), 32, C.ink, "black")
	Ui.text(f, 240, 62, w - 256, 130, tr(item.about), 22, C.ink, "body", Ui.WRAP)
	local bw = (w - 30) / 2
	Ui.button(f, 10, h - 82, bw, 72, tr("Не сейчас"), "plain", Offer.close, { name = "offer-no", size = 24 })
	Ui.button(f, 20 + bw, h - 82, bw, 72, `\u{E002}{price}`, "main", function()
		Offer.close()
		State.go("shop", "starter")
	end, { name = "offer-buy", size = 26 })
	Ui.rise(f, 40)
	State.play("open", 1, 0.6)
end

function Offer.start()
	State.tell("offer", function(o: any)
		if type(o) == "table" and o.kind == "starter" and not seen then
			waiting, price = o.price, o.price
		end
	end)
end
function Offer.step(dt: number)
	local free = State.screen == "base" and State.me ~= nil and not State.me.busy
	if Offer.shown and not free then
		-- начался бой, а ответа не было: окно уходит и покажется ещё раз на базе
		Offer.close()
		waiting, seen, calm = price, false, 0
	elseif waiting then
		calm = if free and os.clock() > Gain.quiet and not Toast.on() then calm + dt else 0
		if calm > 0.6 then
			show()
		end
	end
end

return Offer
