--!strict
-- Настройки: звук, музыка, тряска, любимый приказ, смена ИИ, приглашение.
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Social = require("../Social")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function toggle(P: any, x: number, y: number, w: number, icon: string, text: string, on: boolean, press: () -> (), name: string)
	local b = Ui.button(P.f, x, y, w, 60, "", "plain", press, { name = name })
	local cap = b:FindFirstChild("Cap") :: Frame
	Ui.icon(cap, 14, 15, 26, icon, if on then State.color() else C.dim)
	Ui.text(cap, 52, 0, w - 130, 56, text, 18, C.text, "bold")
	-- рычажок: цвет фракции — включено
	local lane = Ui.frame(cap, w - 70, 16, 52, 24, if on then State.color() else C.line, 5)
	Ui.frame(lane, if on then 28 else 2, 2, 22, 20, C.label, 4)
end

local function draw(P: any)
	local me = State.me
	local w = (P.w - 20) / 2
	toggle(P, 0, 0, w, if State.mute then "mute" else "sound", tr("Звук"), not State.mute, function()
		State.mute = not State.mute
		State.changed()
		P.redraw()
	end, "sound")
	toggle(P, 0, 68, w, "spark", tr("Тряска камеры"), State.shake, function()
		State.shake = not State.shake
		P.redraw()
	end, "shake")
	Ui.button(P.f, 0, 136, w, 60, tr("Позвать друга"), "plain", Social.invite, { icon = "friend", name = "invite", size = 18 })
	local x = w + 20
	Ui.text(P.f, x, 0, w, 24, tr("Твоя ИИ: {name}", { name = Factions[me.ai].name }), 18, C.text, "black")
	Ui.text(P.f, x, 25, w, 40, tr("Сменить можно раз в неделю. База, токены и альбом останутся."), 14, C.dim, "body", Ui.WRAP)
	for i, key in Factions.list do
		local a = Factions[key]
		local y = 68 + (i - 1) * 48
		local own = key == me.ai
		local b = Ui.button(P.f, x, y, w, 44, "", if own then "main" else "plain", function()
			if not own then
				State.go("pick", key)
			end
		end, { name = "ai-" .. key })
		local cap = b:FindFirstChild("Cap") :: Frame
		Ui.frame(cap, 0, 0, 8, 41, Color3.fromHex(a.color), 4)
		Ui.text(cap, 22, 0, 110, 41, a.name, 17, if own then C.ink else C.text, "black")
		local plus = tr(a.plus)
		Ui.text(cap, 134, 0, w - 142, 41, plus, Ui.fit(plus, w - 146, 13, "body", 9), if own then C.ink else C.dim)
	end
end

return { title = "Настройки", draw = draw }
