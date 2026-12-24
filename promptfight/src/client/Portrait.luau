--!strict
-- Боец в окошке: альбом и облики.
local Mascots = require("@game/ReplicatedStorage/Shared/Mascots")
local Puppet = require("./Puppet")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Rules = require("@game/ReplicatedStorage/Shared/core/Rules")
local Shapes = require("./Shapes")
local Ui = require("./Ui")

local Portrait = {}

local function window(parent: Instance, f: Rules.Fighter, size: UDim2, at: UDim2)
	local v = Ui.make("ViewportFrame", parent, { Size = size, Position = at, BackgroundTransparency = 1, Ambient = Color3.fromHex("#c9b8a4"), LightColor = Color3.fromHex("#fff0d2"), LightDirection = Vector3.new(1, -1.6, -1.4) })
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = v
	v.CurrentCamera = cam
	local p = Puppet.new(f, 1, v, true)
	Puppet.pose(p, CFrame.Angles(0, 0.5, 0), 1, 0)
	Shapes.place()
	-- размах бойца: змею и дракона надо показать целиком
	local low: Vector3, high: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, x in p.parts do
		local c: Vector3, s: number = x.bit.part.Position, x.bit.part.Size.Magnitude * 0.3
		low = low:Min(c - Vector3.one * s) :: Vector3
		high = high:Max(c + Vector3.one * s) :: Vector3
	end
	local mid, r = (low + high) / 2, (high - low).Magnitude / 2
	cam.CFrame = CFrame.lookAt(mid + Vector3.new(0, r * 0.7, r * 3.1), mid)
end

function Portrait.draw(parent: Instance, prompt: string, hint: string?, ai: string, size: UDim2, seed: number)
	task.defer(function()
		if parent.Parent then
			window(parent, Recipe.build({ prompt = prompt, hint = hint, ai = ai, size = 4, training = 4, patches = 0, seed = seed, nick = "" }), size, UDim2.new())
		end
	end)
end

function Portrait.mascot(parent: Instance, ai: string, skin: string, size: UDim2, at: UDim2, _i: number)
	window(parent, Mascots.make(ai, skin, { context = 0, size = 0, training = 0, gpu = 0 }, 1), size, at)
end

return Portrait
