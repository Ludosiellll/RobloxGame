--!strict
-- Облики: слева что меняем, справа крупно варианты. Закрытое показывает, откуда берётся.
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local KINDS = { { "skin", "Корпус ИИ" }, { "birth", "Рождение" }, { "cheer", "Победа" }, { "base", "База" }, { "name", "Имя" }, { "title", "Титул" }, { "coat", "Охранник" }, { "fav", "Любимый приказ" } }
local ORDERS = { { "hit", "Бей" }, { "guard", "Закройся" }, { "dodge", "Обойди" } }
local chosen, scroll = 1, 0

local function options(P: any, kind: string): { any }
	local me = State.me
	local items: { any } = {}
	if kind == "fav" then
		-- звезда слов с мастерством: какой приказ усиливать
		for _, o in ORDERS do
			table.insert(items, { name = "fav-" .. o[1], text = tr(o[2]), on = me.looks.fav == o[1], press = function()
				State.go("look", "fav", o[1])
			end })
		end
		return items
	end
	for _, l in Goods.looks do
		if l.kind == kind and (not l.need or me.owns[l.need] or me.goods[l.need]) then -- чего нет в лавке, того не показываем
			local has = (not l.need or me.owns[l.need]) and (not l.earn or me.owns[l.earn])
			table.insert(items, {
				name = `look-{l.kind}-{l.key}`, text = tr(l.name), colors = l.colors, shut = not has, on = (me.looks[l.kind] or "own") == l.key,
				press = function()
					if has then
						State.go("look", l.kind, l.key)
					elseif l.about then
						State.told("say", tr(l.about))
					else
						P.open("shop", l.need)
					end
				end,
			})
		end
	end
	-- своё сверху, закрытое ниже
	local out: { any } = {}
	for _, shut in { false, true } do
		for _, it in items do
			if it.shut == shut then
				table.insert(out, it)
			end
		end
	end
	return out
end

local function draw(P: any)
	local lw = 236
	local rh = math.max(P.h / #KINDS, 68) -- на телефоне восемь строк не помещаются: список едет, нижняя видна наполовину
	local rail = Ui.make("ScrollingFrame", P.f, { Name = "Kinds", Size = UDim2.fromOffset(lw + 6, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, rh * #KINDS - 1), CanvasPosition = Vector2.new(0, scroll), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	rail:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scroll = rail.CanvasPosition.Y
	end)
	for i, k in KINDS do
		Ui.button(rail, 0, (i - 1) * rh, lw, rh - 6, tr(k[2]), "plain", function()
			chosen = i
			P.redraw()
		end, { name = "kind-" .. k[1], paint = if i == chosen then "yellow" else "white", size = 24 })
	end
	local x = lw + 16
	local items = options(P, KINDS[chosen][1])
	local cols, gap = 2, 10
	local w = (P.w - x - gap - 8) / cols
	local h = math.min(100, (P.h - gap * 2) / 3.2)
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(P.w - x, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, math.ceil(#items / cols) * (h + gap)), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	for i, it in items do
		local b = Ui.button(list, (i - 1) % cols * (w + gap), (i - 1) // cols * (h + gap), w, h, "", "plain", it.press, { name = it.name :: string, paint = if it.on then "green" elseif it.shut then "off" else "white" })
		local cap = b:FindFirstChild("Cap") :: Frame
		local pad = 18
		if it.colors then
			for n, c in it.colors do
				Ui.frame(cap, 16, 13 + (n - 1) * (h - 32) / 3, 38, (h - 32) / 3 + 1, Color3.fromHex(c))
			end
			pad = 66
		end
		local right = if it.shut or it.on then 50 else 10
		Ui.text(cap, pad, 0, w - pad - right, h - 4, it.text, 22, C.ink, "bold", { TextWrapped = true })
		if it.on then
			Ui.mark(cap, w - 50, (h - 40) / 2, 40, 36, "tick", C.ink)
		elseif it.shut then
			Ui.icon(cap, w - 42, (h - 4) / 2 - 13, 26, "lock", C.ink)
		end
	end
end

return { title = "Облики", draw = draw }
