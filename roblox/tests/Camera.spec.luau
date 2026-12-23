--!strict
-- Камера: после поставленного кадра человек видит дом из-за своей спины, а не потолок от самого пола.
local StageKit = require("./StageKit")

local function look(s: any): (number, number, number)
	local camera = s.clients[1].world.services.Workspace.props.CurrentCamera.proxy
	local dir = camera.CFrame.LookVector
	local root = s.clients[1]:character().proxy
	return math.deg(math.asin(dir.Y)), math.deg(math.atan2(-dir.X, -dir.Z)), camera.CFrame.Position.Y - root.Position.Y
end

return function(t: any)
	t.test("after the door shot the default camera goes on from behind the player, looking at the house and a little down", function()
		local s = StageKit.stage({})
		s.till("дверь", 20, function()
			return s.run.w.phase == "door"
		end)
		s.e:run(1.2)
		local pitch = look(s)
		t.truthy(pitch > 5, `the door shot looks up at the walrus, pitch {pitch}`)
		s.till("тихая часть", 20, function()
			return s.run.w.phase == "quiet"
		end)
		s.e:run(1.5)
		for _ = 1, 5 do
			local p, yaw, height = look(s)
			t.truthy(p <= -14 and p >= -21, `pitch {p}, expected -15..-20`)
			t.truthy(math.abs(yaw) < 25, `yaw {yaw}, expected toward the house`)
			t.truthy(height > 3, `the camera is only {height} above the player`)
			s.e:run(1)
		end
		s.clean()
	end)

	t.test("after any posed shot the view keeps its direction, tips 18 degrees down and has no roll", function()
		StageKit.alone([[
			local Camera = require("./Camera")
			for _, turn in { 0, 1.5, 3, -2.4 } do
				for _, tilt in { -1.2, 0, 0.9 } do
					local posed = CFrame.new(3, 2, 1) * CFrame.Angles(0, turn, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.Angles(0, 0, 0.2)
					local after = Camera.after(posed)
					near(math.deg(math.asin(after.LookVector.Y)), -18, 0.1, "наклон")
					near(after.LookVector.X, -math.sin(turn) * math.cos(math.rad(18)), 1e-3, "сторона x")
					near(after.LookVector.Z, -math.cos(turn) * math.cos(math.rad(18)), 1e-3, "сторона z")
					near(after.RightVector.Y, 0, 1e-4, "крен")
				end
			end
		]])
	end)

	t.test("a finger that turns the camera while the shot fades out is obeyed", function()
		local s = StageKit.stage({})
		s.till("тихая часть", 40, function()
			return s.run.w.phase == "quiet"
		end)
		-- палец крутит стандартную камеру: она поворачивает то, что лежит в camera.CFrame
		local world = s.clients[1].world
		local camera = world.services.Workspace.props.CurrentCamera.proxy
		local before = world.look
		local turned = 0
		world.look = function(self: any): (number, number)
			local yaw, pitch = before(self)
			if turned < 0.8 then
				turned += 0.1
				return yaw + 0.1, pitch
			end
			return yaw, pitch
		end
		s.e:run(1.5)
		local dir = camera.CFrame.LookVector
		local yaw = math.atan2(-dir.X, -dir.Z)
		t.truthy(yaw > 0.5 and yaw < 1.1, `yaw {yaw}, expected about 0.8`)
		s.clean()
	end)
end
