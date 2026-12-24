--!strict
-- Облики: пять рядов, в каждом что надеть. Закрытое показывает, откуда берётся.
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local KINDS = { { "skin", "Корпус ИИ" }, { "cheer", "Победа" }, { "base", "База" }, { "name", "Имя" }, { "coat", "Охранник" } }

local function draw(P: any)
	local me = State.me
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Size = UDim2.fromOffset(P.w, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, (#KINDS + 1) * 66), ScrollBarThickness = 3, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	local y = 0
	local function row(title: string, items: { any })
		Ui.text(list, 2, y, 120, 58, tr(title), 16, C.dim, "bold", { TextWrapped = true })
		local x = 128
		local w = math.min(170, (P.w - 136) / math.max(4, #items) - 8)
		for _, it in items do
			local b = Ui.button(list, x, y, w, 58, "", if it.on then "main" else "plain", it.press, { name = it.name :: string })
			local cap = b:FindFirstChild("Cap") :: Frame
			local ink = if it.on then C.ink elseif it.shut then C.dim else C.text
			local pad = 12
			if it.shut then
				Ui.icon(cap, 10, 16, 20, "lock", C.dim)
				pad = 36
			elseif it.colors then
				for i, c in it.colors do
					Ui.frame(cap, 10, 9 + (i - 1) * 12, 16, 12, Color3.fromHex(c), if i == 1 or i == 3 then 2 else nil)
				end
				pad = 36
			end
			Ui.text(cap, pad, 0, w - pad - 6, 54, it.text, Ui.fit(it.text, (w - pad - 8) * 1.7, 15, "bold", 11), ink, "bold", { TextWrapped = true })
			x += w + 8
		end
		y += 66
	end
	for _, k in KINDS do
		local items = {}
		for _, l in Goods.looks do
			if l.kind == k[1] then
				local has = (not l.need or me.owns[l.need]) and (not l.earn or me.owns[l.earn])
				table.insert(items, {
					name = `look-{l.kind}-{l.key}`, text = tr(l.name), colors = l.colors, shut = not has, on = (me.looks[l.kind] or "own") == l.key,
					press = function()
						if has then
							State.go("look", l.kind, l.key)
						elseif l.about then
							State.told("say", tr(l.about))
						else
							P.open("shop")
						end
					end,
				})
			end
		end
		row(k[2], items)
	end
	-- звезда слов с мастерством: какой приказ усиливать
	local items = {}
	for _, o in { { "hit", "Бей" }, { "guard", "Закройся" }, { "dodge", "Обойди" } } do
		table.insert(items, { name = "fav-" .. o[1], text = tr(o[2]), on = me.looks.fav == o[1], press = function()
			State.go("look", "fav", o[1])
		end })
	end
	row("Любимый приказ", items)
end

return { title = "Облики", draw = draw }
