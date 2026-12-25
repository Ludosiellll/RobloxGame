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
		local card = Ui.sticker(f, (i - 1) * (w + gap), 0, w, h, 0, if own then "green" elseif i == at then "yellow" else "white")
		card.Name, card.ClipsDescendants = "mark-" .. x.key, true
		local name, about = tr(x.name), tr(x.about)
		local lines = Ui.lines(about, 20, "bold", w - 32)
		local ph = h - 74 - 36 - lines * 25
		local hole = Ui.frame(card, 6, 6, w - 12, ph, nil, nil, { Name = "Hole" })
		if x.look == "robot" or x.look == "guard" then
			local page = if x.look == "guard" then me.album[me.guard or 1] else nil
			Portrait.prompt(hole, if page then page.p else "робот", me.ai, 0, 2, w - 12, ph - 4, { avatar = if page then me.avatar else nil })
		else
			Portrait.item(hole, if x.look == "core" then Factions[me.ai].core else x.look, 0, 2, w - 12, ph - 4, { bright = true })
		end
		Ui.text(card, 14, ph + 6, w - 24, 30, name, Ui.fit(name, w - 30, 24, "black", 20), C.ink, "black")
		Ui.text(card, 14, ph + 36, w - 26, lines * 25 + 2, about, 20, C.ink, "bold", { TextWrapped = true })
		if own then
			Ui.mark(card, 12, h - 62, 44, 38, "tick", C.ink)
			Ui.text(card, 64, h - 64, w - 74, 46, tr("Уже на базе"), 24, C.ink, "bold")
		else
			if i == at then -- число только у ближайшей
				Ui.text(card, 14, h - 70, w - 26, 30, tr("Ещё обучений: {n}", { n = x.need - m.n }), 22, C.ink, "bold")
			end
			local set, back = Ui.bar(card, 14, h - 34, w - 28, 14, C.blue)
			set(math.clamp(m.n / x.need, 0.03, 1));
			(back:FindFirstChild("Fill") :: Frame).Name = "Progress"
		end
	end
end

return { title = "Большие вехи", draw = draw }
