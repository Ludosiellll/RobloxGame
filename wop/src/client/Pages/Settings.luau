--!strict
-- Настройки: звук, тряска, код, смена ИИ, честная строка о том, кто рисует бойцов.
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Minds = require("../Minds")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

-- Квадратик с галочкой: стоит — включено.
local function toggle(P: any, y: number, w: number, text: string, on: boolean, press: () -> (), name: string)
	local cap = Ui.tap(P.f, 0, y, w, 62, name, "white", press)
	Ui.mark(cap, 14, 13, 34, 34, "box", C.ink)
	if on then
		Ui.mark(cap, 14, 2, 46, 42, "tick", C.good)
	end
	Ui.text(cap, 66, 0, w - 74, 58, text, 24, C.text, "bold")
end

local function draw(P: any)
	local me = State.me
	local w = math.floor(P.w * 0.36)
	toggle(P, 0, w, tr("Звук"), not State.mute, function()
		State.mute = not State.mute
		State.changed()
		P.redraw()
	end, "sound")
	toggle(P, 70, w, tr("Тряска камеры"), State.shake, function()
		State.shake = not State.shake
		P.redraw()
	end, "shake")
	Ui.button(P.f, 0, 140, w, 62, tr("Ввести код"), "plain", function()
		P.open("codes")
	end, { paint = "yellow", name = "codes", size = 24 })
	Ui.toy(P.f, 4, P.h - 62, 52, "marker")
	Ui.text(P.f, 64, P.h - 60, w - 64, 48, tr("Бойцов рисует ИИ"), 22, C.text, "bold", { Name = "Made" })
	local x = w + 22
	local rw = P.w - x
	Ui.text(P.f, x + 4, 0, rw, 30, tr("Сменить ИИ можно раз в неделю"), 22, C.text, "bold")
	-- своя сверху во всю ширину, остальные по две
	local gap = 8
	local h = math.min(96, (P.h - 34 - gap * 2 - 4) / 3)
	local n = 0
	for _, key in Factions.list do
		local own = key == me.ai
		local half = (rw - gap) / 2
		local tx, ty, tw = x, 34, rw
		if not own then
			tx, ty, tw = x + n % 2 * (half + gap), 34 + (n // 2 + 1) * (h + gap), half
			n += 1
		end
		local paint = Color3.fromHex(Factions[key].color):Lerp(Color3.new(1, 1, 1), 0.25)
		local cap = Ui.tap(P.f, tx, ty, tw, h, "ai-" .. key, paint, function()
			if not own then
				State.go("pick", key)
			end
		end, 0)
		Ui.text(cap, 16, 2, tw - 26, 34, State.named(key), 26, C.ink, "black")
		Ui.text(cap, 16, 34, tw - 26, h - 40, tr(Minds[key].line), 20, C.ink, "body", { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		if own then
			Ui.mark(cap, tw - 66, (h - 50) / 2, 54, 48, "tick", C.ink)
		end
	end
end

return { title = "Настройки", draw = draw }
