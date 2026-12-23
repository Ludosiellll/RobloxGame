--!strict
-- Раскрытая пасть, в которую ныряют: тёмное горло, язык, внутри блестит Сердце. Цену рядом рисует hud/Signs.
-- У модели из файла пасть своя (WalrusMaw), отсюда только Сердце.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shapes = require("./Shapes")

-- core — где Сердце у модели: тогда горло не рисуем
export type Mouth = { step: (self: Mouth, at: CFrame, open: number, full: boolean, now: number, core: CFrame?) -> () }

local Mouth = {}

local C = Look.color
local THROAT = Color3.fromRGB(92, 34, 48)
local DEEP = Color3.fromRGB(26, 12, 24)
local TONGUE = Color3.fromRGB(186, 92, 98)
local BIG = 1.7 -- у модели Сердце лежит глубже и рот шире
local BLUE = Color3.fromRGB(70, 170, 255)

function Mouth.new(view: Instance): Mouth
	local group = Shapes.group("Mouth", {
		Shapes.egg(3.9, 4.3, 1.3, 0, 0, 0.1, C.slateDark),
		Shapes.egg(3.4, 3.8, 1.3, 0, 0, -0.1, THROAT),
		Shapes.egg(2.7, 3, 1.3, 0, 0.1, -0.3, DEEP),
		Shapes.egg(2, 0.8, 1.6, 0, -1.35, -0.6, TONGUE, 16, 0, 0),
	}, view)
	local heart = Shapes.group("Glint", {
		Shapes.glow(Shapes.box(0.62, 0.62, 0.3, 0, 0, 0, BLUE, 0, 0, 45)),
		Shapes.glow(Shapes.rod(0.62, 0.3, -0.22, 0.22, 0, BLUE, 90, 0, 0)),
		Shapes.glow(Shapes.rod(0.62, 0.3, 0.22, 0.22, 0, BLUE, 90, 0, 0)),
	}, view)
	local light = Shapes.light(heart.parts[1], BLUE, 0, 16)

	local self: Mouth
	self = {
		step = function(_self: Mouth, at: CFrame, open: number, full: boolean, now: number, core: CFrame?)
			-- в щели Сердце торчало бы наружу
			local on = open > (if core then 0.35 else 0.05)
			Shapes.show(group, on and core == nil)
			Shapes.show(heart, on and full) -- забрали из сундука — второго в пасти нет
			light.Brightness = if full then 3 * open else 0
			if on and core then
				local glint = CFrame.Angles(0, 0.5 * math.sin(now * 2), 0.12 * math.sin(now * 3))
				Shapes.scale(heart, BIG)
				Shapes.place(heart, core * glint)
			elseif on then
				Shapes.scale(heart, 1)
				Shapes.scale(group, math.floor(open * 12 + 0.5) / 12)
				Shapes.place(group, at)
				local glint = CFrame.Angles(0, 0.5 * math.sin(now * 2), 0.12 * math.sin(now * 3))
				Shapes.place(heart, at * CFrame.new(0, 0.25, -1.05 * open) * glint)
			end
		end,
	}
	return self
end

return Mouth
