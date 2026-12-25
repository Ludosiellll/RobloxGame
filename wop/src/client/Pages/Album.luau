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
	local ph = P.h - 82
	local floor = Ui.photo(P.f, 0, 8, lw, ph, "blue")
	Portrait.prompt(floor, a.p, a.ai, 0, 0, lw - 16, ph - 58, { live = true, avatar = me.avatar })
	Ui.text(Ui.frame(floor, 0, ph - 58, lw - 16, 38, C.label), 0, 0, lw - 16, 38, tr("побед {w} из {n}", { n = a.n, w = a.w }), 22, C.text, "bold", Ui.MIDDLE)
	local guards = me.guards or {}
	local on = table.find(guards, chosen) ~= nil
	Ui.button(P.f, 0, P.h - 66, lw, 62, if on then tr("Снять с охраны") else tr("В охрану базы"), if on then "plain" else "main", function()
		State.go("guard", chosen)
	end, { name = "guard", icon = "guard", size = 24 })
	local x = lw + 14
	local w = P.w - x
	local rh = 66
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, #me.album * rh), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasPosition = Vector2.new(0, scroll) })
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scroll = list.CanvasPosition.Y
	end)
	for i, x_ in me.album do
		local b = Ui.button(list, 0, (i - 1) * rh, w - 10, rh - 6, "", "plain", function()
			chosen = i
			P.redraw()
		end, { name = `page-{i}`, paint = if i == chosen then "yellow" else "white", tilt = 0 })
		local cap = b:FindFirstChild("Cap") :: Frame
		local guard = table.find(guards, i)
		local tw = w - 34 - (if guard then 34 else 0)
		Ui.text(cap, 14, 0, tw, rh - 10, x_.p, Ui.fit(x_.p, tw - 2, 24, "mono", 20), C.ink, "mono")
		if guard then
			Ui.toy(cap, w - 52, 10, 38, "shield")
		end
	end
end

return { title = "Альбом", draw = draw }
