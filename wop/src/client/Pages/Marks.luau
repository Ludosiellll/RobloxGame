--!strict
-- Большие вехи: четыре награды за обучения ИИ. Каждая меняет вид базы, и её видит весь Двор. Токенов не стоят.
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local List = require("@game/ReplicatedStorage/Shared/data/Marks")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local m = me.marks or { n = 0, have = {} }
	local w, gap, h = 236, 12, math.min(P.h, 330)
	local at = 1 -- ближайшая
	for i, x in List.list do
		at = if m.have[x.key] then math.min(i + 1, #List.list) else at
	end
	local f = Ui.make("ScrollingFrame", P.f, { Size = UDim2.fromOffset(P.w + 12, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(#List.list * (w + gap), 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, Name = "List" })
	local go = Vector2.new(math.clamp((at - 1) * (w + gap), 0, math.max(0, #List.list * (w + gap) - P.w)), 0)
	f.CanvasPosition = go
	task.defer(function() -- Roblox может сбросить прокрутку, пока размеры не посчитаны
		f.CanvasPosition = go
	end)
	for i, x in List.list do
		local own = m.have[x.key] == true
		local card = Ui.sticker(f, (i - 1) * (w + gap), 0, w, h)
		card.Name, card.ClipsDescendants = "mark-" .. x.key, true
		local name, about = tr(x.name), tr(x.about)
		local lines = Ui.lines(about, 20, "bold", w - 24)
		local ph = h - 60 - 34 - lines * 23
		local hole = Ui.frame(card, 6, 6, w - 12, ph, C.bench, 4)
		if x.look == "robot" or x.look == "guard" then
			local page = if x.look == "guard" then me.album[me.guard or 1] else nil
			Portrait.prompt(hole, if page then page.p else "робот", me.ai, 0, 2, w - 12, ph - 4, { avatar = if page then me.avatar else nil })
		else
			Portrait.item(hole, if x.look == "core" then Factions[me.ai].core else x.look, 0, 2, w - 12, ph - 4, { bright = true })
		end
		Ui.text(card, 10, ph + 8, w - 18, 26, name, Ui.fit(name, w - 22, 20, "black", 16), C.ink, "black")
		Ui.text(card, 10, ph + 34, w - 18, lines * 23 + 2, about, 20, C.ink, "bold", { TextWrapped = true })
		if own then
			Ui.icon(card, 12, h - 46, 30, "check", C.ink)
			Ui.text(card, 50, h - 56, w - 60, 50, tr("Уже на базе"), 20, C.ink, "bold")
		else
			if i == at then -- число только у ближайшей
				Ui.text(card, 12, h - 54, w - 24, 26, tr("Ещё обучений: {n}", { n = x.need - m.n }), 20, C.ink, "bold")
			end
			Ui.frame(card, 12, h - 24, w - 24, 12, C.label2, 4)
			Ui.frame(card, 12, h - 24, math.max(8, (w - 24) * math.clamp(m.n / x.need, 0, 1)), 12, State.color(), 4, { Name = "Progress" })
		end
	end
end

return { title = "Большие вехи", draw = draw }
