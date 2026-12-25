--!strict
-- Живой вызов: кто зовёт, «Принять» и «Потом». Виден на базе и поверх страниц, ждёт до срока; в бою молчит.
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Call = {}
-- письмо offer: challenge (link — пришёл по моей ссылке) или live — друг, чью запись я бил, освободился
local now: any = nil
local plate: Frame? = nil
local bar: ((number) -> ())? = nil
local whole = 1

local function hide()
	Ui.clear(Ui.layer("Call", 14))
	Ui.show("Call", false)
	plate, bar = nil, nil
end
local function draw()
	local o = now
	local root = Ui.layer("Call", 14)
	Ui.clear(root)
	Ui.show("Call", true)
	local W = Ui.size()
	local live = o.kind == "live"
	local w, h = math.min(W - 24, 640), 82
	local yes, no = if live then tr("Вживую") else tr("Принять"), tr("Потом")
	local yw, nw = Ui.measure(yes, 22, "black") + 40, math.max(100, Ui.measure(no, 20, "bold") + 32)
	local f = Ui.sticker(root, (W - w) / 2, 62, w, h, 0)
	f.Name, f.Active = "Call", true
	local face = Ui.frame(f, 8, 8, 60, 60, State.color(o.ai), 5)
	Ui.icon(face, 10, 10, 40, "compute", State.deep(o.ai))
	local tw = w - 84 - yw - nw - 28
	Ui.text(f, 80, 8, tw, 32, o.nick, 24, C.ink, "black", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd })
	local text = if live then tr("освободился: дерёмся?") elseif o.link then tr("пришёл по твоей ссылке") else tr("зовёт на бой")
	Ui.text(f, 80, 40, tw, 28, text, 20, C.soft, "bold")
	Ui.button(f, w - yw - nw - 16, 8, yw, 62, yes, "main", function()
		now = nil
		hide()
		if live and State.me.busy == "queue" then
			State.go("queue", false)
		end
		State.go(if live then "challenge" else "accept", o.user)
	end, { name = "accept", size = 22 })
	Ui.button(f, w - nw - 8, 8, nw, 62, no, "plain", function()
		now = nil
		hide()
		if not live then
			State.go("decline", o.user)
		end
	end, { name = "refuse", size = 20 })
	bar = Ui.bar(f, 8, h - 8, w - 16, 4, C.ink)
	plate = f
	Ui.rise(f, -40)
end

function Call.show(o: any)
	now = o
	whole = math.max(1, o.till - State.now())
	hide()
	State.play("chime")
	Call.step()
end
-- Карточка вызова на экране.
function Call.on(): boolean
	return plate ~= nil
end
function Call.step()
	local o = now
	if o and o.till <= State.now() then
		now, o = nil, nil
	end
	local on = o ~= nil and (State.screen == "base" or State.screen == "page")
	if on and not plate then
		draw()
	elseif plate and not on then
		hide()
	end
	if bar and o then
		bar((o.till - State.now()) / whole)
	end
end
Ui.onSize(function()
	if plate then
		draw()
	end
end)

return Call
