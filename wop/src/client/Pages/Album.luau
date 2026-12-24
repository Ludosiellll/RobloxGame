--!strict
-- Альбом: слева выбранный боец живьём (одно окно на всю страницу), справа список промптов. arg "guard" — выбираем охранника.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local chosen = 1
local scroll = 0

local function draw(P: any)
	local me = State.me
	local room = if me.owns.album then Config.albumPlus else Config.album
	P.title(tr("Альбом: {a} из {b}", { a = #me.album, b = room }))
	if #me.album == 0 then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("Пусто. Первый боец появится после первого боя."), 20, C.dim, "bold", Ui.MIDDLE)
		return
	end
	chosen = math.clamp(chosen, 1, #me.album)
	local a = me.album[chosen]
	local lw = math.min(330, P.w * 0.4)
	local floor = Ui.frame(P.f, 0, 0, lw, P.h - 74, C.plate2, 6, { ClipsDescendants = true })
	Ui.frame(floor, 0, P.h - 112, lw, 40, C.plate)
	Portrait.prompt(floor, a.p, a.ai, 0, 0, lw, P.h - 74, { live = true })
	local guards = me.guards or {}
	local on = table.find(guards, chosen) ~= nil
	Ui.button(P.f, 0, P.h - 66, lw, 62, if on then tr("Снять с охраны") else tr("Поставить охранять базу"), if on then "plain" else "main", function()
		State.go("guard", chosen)
	end, { name = "guard", icon = "guard", size = Ui.fit(tr("Поставить охранять базу"), lw - 60, 18, "black") })
	local x = lw + 14
	local w = P.w - x
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, math.ceil(#me.album / 2) * 66), ScrollBarThickness = 3, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasPosition = Vector2.new(0, scroll) })
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scroll = list.CanvasPosition.Y
	end)
	local cw = (w - 16) / 2
	for i, x_ in me.album do
		local b = Ui.button(list, (i - 1) % 2 * (cw + 8), (i - 1) // 2 * 66, cw, 60, "", if i == chosen then "label" else "plain", function()
			chosen = i
			P.redraw()
		end, { name = `page-{i}` })
		local cap = b:FindFirstChild("Cap") :: Frame
		local ink = if i == chosen then C.ink else C.text
		local guard = table.find(guards, i)
		local tw = cw - 24 - (if guard then 24 else 0)
		Ui.text(cap, 12, 6, tw, 24, x_.p, Ui.fit(x_.p, tw, 17, "mono", 11), ink, "mono")
		Ui.text(cap, 12, 30, cw - 20, 18, tr("боёв {n}, побед {w}", { n = x_.n, w = x_.w }), 13, if i == chosen then C.soft else C.dim)
		if guard then
			Ui.icon(cap, cw - 34, 8, 22, "guard", if i == chosen then C.ink else State.color())
		end
	end
end

return { title = "Альбом", draw = draw }
