--!strict
-- Настройки: звук, тряска, код, смена ИИ.
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Minds = require("../Minds")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function toggle(P: any, y: number, w: number, icon: string, text: string, on: boolean, press: () -> (), name: string)
	local b = Ui.button(P.f, 0, y, w, 64, "", "plain", press, { name = name })
	local cap = b:FindFirstChild("Cap") :: Frame
	Ui.icon(cap, 14, 16, 28, icon, if on then State.color() else C.dim)
	Ui.text(cap, 54, 0, w - 130, 60, text, 20, C.text, "bold")
	-- рычажок: цвет фракции — включено
	local lane = Ui.frame(cap, w - 74, 17, 58, 28, if on then State.color() else C.line, 5)
	Ui.frame(lane, if on then 32 else 2, 2, 24, 24, C.label, 4)
end

local function draw(P: any)
	local me = State.me
	local w = P.w * 0.38
	toggle(P, 0, w, if State.mute then "mute" else "sound", tr("Звук"), not State.mute, function()
		State.mute = not State.mute
		State.changed()
		P.redraw()
	end, "sound")
	toggle(P, 72, w, "spark", tr("Тряска камеры"), State.shake, function()
		State.shake = not State.shake
		P.redraw()
	end, "shake")
	Ui.button(P.f, 0, 144, w, 64, tr("Ввести код"), "plain", function()
		P.open("codes")
	end, { icon = "code", name = "codes" })
	local x = w + 20
	local rw = P.w - x
	Ui.text(P.f, x, 0, rw, 28, tr("Сменить ИИ можно раз в неделю"), 20, C.text, "bold")
	for i, key in Factions.list do
		local a = Factions[key]
		local own = key == me.ai
		local b = Ui.button(P.f, x, 34 + (i - 1) * 57, rw, 53, "", if own then "main" else "plain", function()
			if not own then
				State.go("pick", key)
			end
		end, { name = "ai-" .. key })
		local cap = b:FindFirstChild("Cap") :: Frame
		Ui.frame(cap, 0, 0, 8, 49, Color3.fromHex(a.color), 4)
		Ui.text(cap, 20, 0, 116, 49, State.named(key), 20, if own then C.ink else C.text, "black")
		Ui.text(cap, 140, 0, rw - 146, 49, tr(Minds[key].line), 20, if own then C.ink else C.text, "body")
	end
end

return { title = "Настройки", draw = draw }
