--!strict
-- Праздник победителя. Обычное конфетти у всех, остальное продаётся: на силу бойца не влияет.
local Fx = require("./Fx")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Shapes = require("./Shapes")
local Sound = require("./Sound")

local Cheer = {}
local COLORS = { "#ffd23c", "#ef5b3a", "#2f8f86", "#fffaf0" }

local function any(): Color3
	return Color3.fromHex(COLORS[math.random(#COLORS)])
end

function Cheer.play(kind: string, at: number, x: number, z: number, loud: number)
	local place = Places.list[at]
	local u = place.unit
	local function spot(w: number, y: number): Vector3
		return Places.point(place, x + (math.random() - 0.5) * w, y, z + (math.random() - 0.5) * 2)
	end
	if kind == "rockets" then
		task.spawn(function()
			for _ = 1, 7 do
				local p = spot(9, 4 + math.random() * 2.5)
				Fx.burst(p, any(), 22, 8, u, 0.2, 0.9)
				Sound.play("crash", 1.7, loud * 0.4)
				task.wait(0.28)
			end
		end)
	elseif kind == "ducks" then
		task.spawn(function()
			for _ = 1, 12 do
				local m = Instance.new("Model")
				local k = u * (0.7 + math.random() * 0.5)
				local c = spot(9, 6)
				local list = {}
				for _, p in { { "ball", "#ffd23c", 0, 0.4, 0, 0.9, 0.7, 1.1 }, { "ball", "#ffd23c", 0, 0.95, 0.3, 0.6, 0.6, 0.6 }, { "box", "#ff8a2b", 0, 0.9, 0.7, 0.3, 0.12, 0.34 }, { "ball", "#2b2b33", 0.2, 1.05, 0.52, 0.12, 0.14, 0.1 }, { "ball", "#2b2b33", -0.2, 1.05, 0.52, 0.12, 0.14, 0.1 } } :: { { any } } do
					local b = Shapes.make(p[1], Vector3.new(p[6], p[7], p[8]) * k, Color3.fromHex(p[2]), false, m)[1]
					b.part.CFrame = CFrame.new(c + Vector3.new(p[3], p[4], p[5]) * k)
					table.insert(list, b.part)
				end
				Fx.fall(m, list, u, Places.point(place, 0, 0, 0).Y)
				Sound.play("pop", 0.8 + math.random() * 0.6, loud * 0.6)
				task.wait(0.14)
			end
		end)
	elseif kind == "errors" then
		task.spawn(function()
			for _, s in { "404", "ERROR", "NaN", "undefined", "OK?", "500", "SEGFAULT", "404" } do
				Fx.float(spot(8, 1.5 + math.random() * 3), s, "big", 1.6)
				Fx.burst(spot(8, 3), Color3.fromHex("#5a7fd1"), 8, 5, u)
				Sound.play("chime", 0.7 + math.random(), loud * 0.5)
				task.wait(0.2)
			end
		end)
	else
		for _ = 1, 5 do
			Fx.burst(spot(8, 3 + math.random() * 3), any(), 20, 6, u)
		end
	end
end

return Cheer
