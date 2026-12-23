--!strict
-- Раскрытая пасть, в которую ныряют: тёмное горло, язык, внутри блестит Сердце и висит цена.
-- Одна и та же у заглушки и у модели из файла.

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shapes = require("./Shapes")

export type Mouth = { step: (self: Mouth, at: CFrame, open: number, label: boolean, now: number) -> () }

local Mouth = {}

local C = Look.color
local THROAT = Color3.fromRGB(92, 34, 48)
local DEEP = Color3.fromRGB(26, 12, 24)
local TONGUE = Color3.fromRGB(186, 92, 98)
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

	local sign = Instance.new("BillboardGui")
	sign.Name = "Price"
	sign.Size = UDim2.fromScale(3.4, 1.7)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	sign.LightInfluence = 0
	sign.MaxDistance = 90
	sign.Adornee = heart.parts[1]
	sign.Enabled = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = tostring(Config.prices.heart)
	text.TextScaled = true
	text.Font = Enum.Font.LuckiestGuy
	text.TextColor3 = C.rope
	text.Parent = sign
	local ink = Instance.new("UIStroke")
	ink.Color = C.ink
	ink.Thickness = 3
	ink.Parent = text
	sign.Parent = heart.parts[1]

	local self: Mouth
	self = {
		step = function(_self: Mouth, at: CFrame, open: number, label: boolean, now: number)
			local on = open > 0.05
			Shapes.show(group, on)
			Shapes.show(heart, on)
			sign.Enabled = on and label and open > 0.6
			light.Brightness = 3 * open
			if on then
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
