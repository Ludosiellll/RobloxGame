--!strict
-- Предложения сервера (письмо offer: starter и good): маленькая карточка слева сверху. Что, сколько стоит, крестик. Когда и что предлагать, решает server/Offers.
-- «Ещё попытка» (retry) живёт не здесь, а строкой на итоге боя: Fight/Again.
local Gain = require("./Gain")
local Panels = require("./Fight/Panels")
local Prompt = require("./Prompt")
local Round = require("./Round")
local State = require("./State")
local Toast = require("./Toast")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
type Deal = { key: string, price: number, why: string, at: number, late: boolean? }
local TELL: { [string]: { name: string, note: string, art: string } } = {
	starter = { name = "Набор новичка", note = "600 токенов, вывеска, плащ", art = "starter" },
	nightshift = { name = "Ночная смена", note = "копит 10 часов вместо 2", art = "night" },
	birthglitch = { name = "Лужа глюков", note = "новое рождение бойца", art = "scenes" },
}
local Offer = {}
Offer.retry = nil :: number? -- цена «Ещё попытки»: сервер предложил её после этого боя
Offer.busy = false -- на итоге уже стоит «Ещё попытка»: два предложения сразу не показываем. Ставит Fight/Again
Offer.FRESH = 90 -- столько секунд отложенная с итога карточка ещё к месту
local deal: Deal? = nil
local card: Frame? = nil
local met = false -- набор новичка предлагают один раз
local calm = 0 -- сколько секунд игрок спокойно стоит на базе
local H = 66

local function drop()
	if card then
		card:Destroy()
		card = nil
	end
	Toast.card = false
end
function Offer.close()
	deal = nil
	drop()
end
local function show(d: Deal)
	local x = TELL[d.key]
	local root = Ui.layer("Offer", 15)
	Ui.show("Offer", true)
	local name, note, price = tr(x.name), tr(x.note), `\u{E002}{d.price}`
	local bw = math.max(88, Ui.measure(price, 22, "black") + 28)
	local tw = math.max(Ui.measure(name, 20, "black"), Ui.measure(note, 16)) + 8
	local fight = State.screen == "fight" -- на итоге полос жизни нет, верх свободен
	local f = Ui.sticker(root, if fight then Ui.top() + 8 else 12, if fight then 8 else 66, 66 + tw + bw + 62, H)
	f.Name = "OfferCard"
	Ui.picture(Ui.frame(f, 6, 6, 54, 54, C.shelf, 4), 3, 3, 48, x.art)
	Ui.text(f, 68, 8, tw, 26, name, 20, C.ink, "black")
	Ui.note(f, 68, 35, tw, note, C.soft)
	Ui.button(f, 66 + tw, 6, bw, 54, price, "main", function()
		Offer.close()
		State.go("shop", d.key)
	end, { name = "offer-buy", size = 22 })
	Ui.button(f, 66 + tw + bw + 6, 6, 50, 54, "", "plain", Offer.close, { name = "offer-no", icon = "close", size = 18 })
	Ui.rise(f, 24)
	card = f
	Toast.card = true
end

function Offer.start()
	State.tell("offer", function(o: any)
		if type(o) ~= "table" or type(o.price) ~= "number" then
			return
		elseif o.key == "retry" then
			Offer.retry = o.price
		elseif TELL[o.key] and (o.kind == "good" or o.kind == "starter") and not State.me.owns[o.key] and not (met and o.key == "starter") then
			met = met or o.key == "starter"
			drop()
			deal, calm = { key = o.key, price = o.price, why = o.why or "", at = State.now() }, 0
		end
	end)
	Ui.onSize(drop)
end
function Offer.step(dt: number)
	local d = deal
	if not d then
		return
	end
	local me: any, y: any = State.me, State.yard
	local on = false
	if d.why == "glitch" and Offer.busy then
		d.late = true -- покажем на базе
	end
	if d.late and not card and (State.now() - d.at > Offer.FRESH or me.owns[d.key]) then
		Offer.close() -- бой со сбоем уже забыт
		return
	elseif d.late and State.screen == "fight" then
		drop()
		return
	elseif d.why == "glitch" and not d.late then -- на итоге того боя, после которого пришло
		on = State.screen == "fight" and Panels.kind == "done"
		if State.screen ~= "fight" then
			Offer.close()
			return
		end
	elseif State.screen == "write" or State.screen == "fight" then
		Offer.close() -- начал бой, ничего не ответив: больше не показываем
		return
	else
		-- место занято: обида, запись на турнир или раунд
		local free = State.screen == "base" and not me.busy and not Prompt.shown and not Round.call() and not (y and y.tour and y.tour.state == "sign") and not (me.grudge and me.grudge.till > State.now())
		calm = if card or free and os.clock() > Gain.quiet and not Toast.on() then calm + dt else 0
		on = free and (card ~= nil or calm > 0.6)
	end
	if on ~= (card ~= nil) then
		if on then
			show(d)
		else
			drop()
		end
	end
end

return Offer
