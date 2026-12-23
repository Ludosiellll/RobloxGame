--!strict
-- Свет: числа частей захода и то, что гаснет, а что нет.
local StageKit = require("./StageKit") :: any

return function(t: any)
	t.test("every phase is bright enough for a phone and follows the rules of Lighting", function()
		StageKit.alone([[
			local Mood = require("./Mood")
			local Look = require("@game/ReplicatedStorage/Shared/Look")
			-- средний тон дома (доска в тени) на экране: цвет × общий свет × оттенок × выдержка. Умножать можно
			-- прямо числа 0–255: степень у экрана общая
			local board = Look.color.plankDark
			local need = { quiet = 70, loud = 50, finale = 55, hold = 58, result = 70 }
			for name, tone in Mood.tones do
				local expose = 2 ^ (tone.exposure / 2.2)
				local function shown(channel: string): number
					return (board :: any)[channel] * (tone.ambient :: any)[channel] * (tone.tint :: any)[channel] * 255 * expose
				end
				local luma = 0.299 * shown("R") + 0.587 * shown("G") + 0.114 * shown("B")
				assert(luma >= need[name], `{name}: доска в тени {luma}, надо {need[name]}`)
				for _, c in { "R", "G", "B" } do
					-- справка: OutdoorAmbient меньше Ambient движок не берёт
					assert((tone.outdoor :: any)[c] >= (tone.ambient :: any)[c] - 1e-6, `{name}: OutdoorAmbient темнее Ambient`)
				end
				assert(math.abs(tone.exposure) <= 5 and tone.brightness > 0 and tone.fogEnd > tone.fogStart and tone.clock >= 0 and tone.clock < 24, name)
				-- даль не должна съедать комнату: из угла в угол зала 70 стадов
				assert(name == "hold" or tone.fogStart >= 60, `{name}: туман с {tone.fogStart}`)
			end
			assert(Look.lighting.ShadowSoftness == nil, "ShadowSoftness действует только со стилем Realistic")
			assert(not game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere"), "с Atmosphere туман не виден")
		]])
	end)

	t.test("in the loud part lamps die one by one, the stove stays, the way up is lit", function()
		local s = StageKit.stage({ players = 1 })
		local Instances = (require("./engine/Engine") :: any).Instances
		local space = s.clients[1].world.services.Workspace
		local function lights(folder: any): number
			local n = 0
			for _, d in folder.proxy:GetDescendants() do
				if d:IsA("PointLight") and d.Brightness > 0.2 then
					n += 1
				end
			end
			return n
		end
		local function lit(): number
			local n = 0
			for _, d in (s.folder("Way").proxy :: any):GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.5 then
					n += 1
				end
			end
			return n
		end
		s.till("тихо", 30, function()
			return s.run.w.phase == "quiet"
		end)
		s.e:run(1.5)
		t.eq(lights(s.folder("Lamps")), 8)
		t.eq(lit(), 0, "в тихой части ступени не светятся")
		s.run.w.loudReason = "gong"
		s.till("громко", 10, function()
			return s.run.w.phase == "loud"
		end)
		s.e:run(0.4)
		t.truthy(lit() > 4, `огни на лестнице {lit()}`)
		s.e:run(3.5)
		t.eq(lights(s.folder("Lamps")), 0)
		local fire = Instances.find(space, "stove-fire", true)
		t.truthy(lights(fire) == 1, "печь светит")
		-- ворота открыты — вести наверх уже незачем
		s.run.w.wheel.openAt = s.e:serverTime()
		s.e:run(1)
		t.eq(lit(), 0, "огни погасли")
		s.clean()
	end)

	t.test("in the hold platform edges, barrels and anchors have a light rim", function()
		local s = StageKit.stage({ players = 1 })
		local holder = s.folder("HoldView")
		local bright, edges = false, 0
		for _, d in holder.proxy:GetDescendants() do
			if d:IsA("Highlight") then
				local c = d.OutlineColor
				bright = bright or 0.299 * c.R + 0.587 * c.G + 0.114 * c.B > 0.6
			elseif d:IsA("BasePart") and d.Name == "edge" then
				edges += 1
				t.truthy(d.Color.G > 0.6, "край светлый")
			end
		end
		t.truthy(bright, "контур бочек и якорей светлый")
		local Layout = require("../src/shared/core/Layout") :: any
		t.eq(edges, 2 * #Layout.hold.platforms - 2, "края у каждого разрыва")
		s.clean()
	end)
end
