--!strict
-- Альбом: слева выбранный боец живьём (одно окно на всю страницу), справа список промптов. arg "guard" — выбираем охранника.
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local chosen = 1
local scroll = 0

local function draw(P: any)
	local me = State.me
	P.title(tr("Альбом"))
	if #me.album == 0 then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("Пусто. Первый боец появится после первого боя."), 22, C.text, "bold", Ui.MIDDLE)
		return
	end
	chosen = math.clamp(chosen, 1, #me.album)
	local a = me.album[chosen]
	local lw = math.min(330, P.w * 0.4)
	local floor = Ui.frame(P.f, 0, 0, lw, P.h - 74, C.plate2, 6, { ClipsDescendants = true })
	Ui.frame(floor, 0, P.h - 112, lw, 40, C.plate)
	Portrait.prompt(floor, a.p, a.ai, 0, 0, lw, P.h - 106, { live = true, avatar = me.avatar })
	Ui.text(floor, 0, P.h - 112, lw, 38, tr("побед {w} из {n}", { n = a.n, w = a.w }), 20, C.text, "bold", Ui.MIDDLE)
	local guards = me.guards or {}
	local on = table.find(guards, chosen) ~= nil
	Ui.button(P.f, 0, P.h - 66, lw, 62, if on then tr("Снять с охраны") else tr("В охрану базы"), if on then "plain" else "main", function()
		State.go("guard", chosen)
	end, { name = "guard", icon = "guard", size = 22 })
	local x = lw + 14
	local w = P.w - x
	local rh = 60
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, #me.album * rh), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasPosition = Vector2.new(0, scroll) })
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scroll = list.CanvasPosition.Y
	end)
	for i, x_ in me.album do
		local b = Ui.button(list, 0, (i - 1) * rh, w - 10, rh - 6, "", if i == chosen then "label" else "plain", function()
			chosen = i
			P.redraw()
		end, { name = `page-{i}` })
		local cap = b:FindFirstChild("Cap") :: Frame
		local guard = table.find(guards, i)
		local tw = w - 34 - (if guard then 34 else 0)
		Ui.text(cap, 14, 0, tw, rh - 10, x_.p, Ui.fit(x_.p, tw - 2, 22, "mono", 20), if i == chosen then C.ink else C.text, "mono")
		if guard then
			Ui.icon(cap, w - 46, 12, 26, "guard", if i == chosen then C.ink else State.color())
		end
	end
end

return { title = "Альбом", draw = draw }
