--!strict
-- Поддельный движок проверяет сам себя на маленьких скриптах: что похоже на Roblox и что он ловит.
local Engine = require("./engine/Engine")

local E: any = Engine
local D = E.Data
local Instances = E.Instances
local Enum = D.Enum
local v3 = D.v3

local FLOOR = [[
	local function block(name: any, size: any, at: any)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Anchored = name, size, CFrame.new(at), true
		p.Parent = workspace
		return p
	end
	block("Floor", Vector3.new(200, 1, 200), Vector3.new(0, -0.5, 0))
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored, spawn.CanCollide, spawn.Size, spawn.Position = true, false, Vector3.new(6, 1, 6), Vector3.new(0, 0.5, 0)
	spawn.Parent = workspace
	local Players = game:GetService("Players")
	Players.PlayerAdded:Connect(function(p: any) p:LoadCharacterAsync() end)
]]

-- Мир из двух скриптов: сервер (после пола и точки появления) и клиент.
local function world(server: string, client: string?, options: any?): any
	local o: any = table.clone(options or {})
	o.files = table.clone(o.files or {})
	o.files["src/server/Main.server.luau"] = FLOOR .. server
	o.files["src/client/Main.client.luau"] = client or "return"
	o.files["src/shared/Empty.luau"] = "return {}"
	o.files["src/shared/Spare.luau"] = o.files["src/shared/Spare.luau"] or "return {}"
	local e = E.new(o)
	e:start()
	return e
end

local function said(e: any, who: string?): { string }
	local out = {}
	for _, line in e.log do
		if not who or line.world == who then
			table.insert(out, line.text)
		end
	end
	return out
end

local function clean(e: any)
	for _, x in e.errors do
		error(`{x.world} {x.message}\n{x.trace}`, 2)
	end
end

local function fails(t: any, source: string, want: string)
	local e = world(source)
	local message = if e.errors[1] then e.errors[1].message else "no error"
	t.truthy(message:find(want, 1, true) ~= nil, `{want} expected, got: {message}`)
end

local function near(t: any, a: number, b: number, eps: number, what: string)
	t.truthy(math.abs(a - b) <= eps, `{what}: {a}, expected {b} ± {eps}`)
end

return function(t: any)
	t.test("engine: wrong members, classes, enums and value types are errors with the real line", function()
		fails(t, [[ workspace.Floor.Sizee = 1 ]], "Sizee is not a valid member of Part")
		fails(t, [[ workspace.Floor:Explode() ]], "Explode is not a valid member of Part")
		fails(t, [[ Instance.new("Prat") ]], `Unable to create an Instance of type "Prat"`)
		fails(t, [[ print(Enum.Material.Wodo) ]], "Wodo is not a valid member")
		fails(t, [[ workspace.Floor.Size = 5 ]], "Size")
		fails(t, [[ workspace.Floor.Transparency = "x" ]], "Transparency")
		fails(t, [[ print(unknownThing) ]], "unknown global 'unknownThing'")
		fails(t, [[ workspace.Floor.CFrame = Vector3.zero ]], "CFrame")
		local e = world("\n\n error('boom')")
		t.truthy(e.errors[1].message:find("Main.server.luau", 1, true) ~= nil, e.errors[1].message)
	end)

	t.test("engine: unfinished parts say so", function()
		fails(t, [[ workspace.Floor:SubtractAsync({}) ]], "not implemented in mock: Part.SubtractAsync")
	end)

	t.test("engine: require understands ./ ../ and @game, caches per world, refuses circles", function()
		local files = {
			["src/shared/Spare.luau"] = [[ local n = 0; return { add = function() n += 1; return n end } ]],
			["src/server/A.luau"] = [[ return require("./B") + 1 ]],
			["src/server/B.luau"] = [[ return 1 ]],
			["src/server/deep/C.luau"] = [[ return require("../B") ]],
			["src/server/X.luau"] = [[ return require("./Y") ]],
			["src/server/Y.luau"] = [[ return require("./X") ]],
		}
		local e = world(
			[[
			local S = require("@game/ReplicatedStorage/Shared/Spare")
			S.add()
			print(require("./A"), require("./deep/C"), S.add())
			]],
			[[ print(require("@game/ReplicatedStorage/Shared/Spare").add()) ]],
			{ files = files }
		)
		e:join({})
		e:run(2)
		clean(e)
		t.eq(said(e, "server")[1], "2 1 2")
		t.eq(said(e, "client1")[1], "1")
		local bad = world([[ require("./X") ]], nil, { files = files })
		t.truthy(bad.errors[1].message:find("recursively", 1, true) ~= nil, bad.errors[1].message)
	end)

	t.test("engine: task library keeps the order and the time", function()
		for _, deferred in { false, true } do
			local e = world(
				[[
				local t0 = os.clock()
				local out = {}
				task.delay(0.5, function() print("delay", math.floor((os.clock() - t0) * 100 + 0.5) / 100) end)
				task.defer(function() table.insert(out, "defer") end)
				task.spawn(function() table.insert(out, "spawn") end)
				table.insert(out, "main")
				local th = task.delay(0.2, function() print("never") end)
				task.cancel(th)
				task.wait(0.1)
				print(table.concat(out, " "))
				]],
				nil,
				{ deferredSignals = deferred }
			)
			e:run(1)
			clean(e)
			t.eq(said(e)[1], "spawn main defer")
			t.eq(said(e)[2], "delay 0.5")
			t.eq(#said(e), 2)
		end
	end)

	t.test("engine: a character lands, walks at WalkSpeed, is stopped by a wall and climbs a ramp", function()
		local e = world([[
			block("Wall", Vector3.new(1, 20, 40), Vector3.new(30, 10, 0))
			local w = Instance.new("WedgePart")
			w.Anchored, w.Size, w.CFrame = true, Vector3.new(10, 6, 12), CFrame.new(0, 3, 40)
			w.Parent = workspace
			block("Top", Vector3.new(10, 6, 10), Vector3.new(0, 3, 51))
		]])
		local c = e:join({})
		e:run(4)
		clean(e)
		local root = c:character()
		t.truthy(root ~= nil, "no character")
		local size = root.props.Size.Y
		local hip = Instances.findClass(root.parent, "Humanoid").proxy.HipHeight
		near(t, root.proxy.Position.Y, hip + size / 2, 0.15, "standing height")
		c:walk(v3(1, 0, 0))
		local x0 = root.proxy.Position.X
		e:run(1)
		near(t, root.proxy.Position.X - x0, 16, 1.5, "one second of walking")
		e:run(3)
		near(t, root.proxy.Position.X, 29.5 - 1, 0.6, "stopped by the wall")
		root.proxy.CFrame = D.CFrame.new(0, 4, 25)
		c:walk(v3(0, 0, 1))
		e:run(1.6)
		c:walk(D.Vector3.zero)
		e:run(0.5)
		near(t, root.proxy.Position.Y, 6 + hip + size / 2, 0.3, "on top of the ramp")
		-- сервер видит то же с задержкой
		local twin = e.server.workspace.proxy:FindFirstChild(c.name).HumanoidRootPart
		near(t, twin.Position.Z, root.proxy.Position.Z, 0.5, "server copy")
	end)

	t.test("engine: jump height follows JumpHeight", function()
		local e = world("game:GetService('StarterPlayer').CharacterUseJumpPower = false")
		local c = e:join({})
		e:run(3)
		local root, hum = c:character()
		local base, top = root.proxy.Position.Y, 0
		c:key(Enum.KeyCode.Space, true)
		e:run(0.05)
		c:key(Enum.KeyCode.Space, false)
		e:run(1.2, function()
			top = math.max(top, root.proxy.Position.Y - base)
			return nil
		end)
		near(t, top, hum.proxy.JumpHeight, 0.6, "jump")
		near(t, root.proxy.Position.Y, base, 0.1, "landed")
	end)

	t.test("engine: remotes arrive after half the ping, copy tables, drop functions, keep instances", function()
		local e = world(
			[[
			local r = Instance.new("RemoteEvent"); r.Name = "R"; r.Parent = game.ReplicatedStorage
			r.OnServerEvent:Connect(function(p: any, data: any)
				print("got", data.a, typeof(data.f), data.part == workspace.Floor, p.Name)
				r:FireClient(p, data)
			end)
			]],
			[[
			local r = game.ReplicatedStorage:WaitForChild("R")
			local mine = { a = 1, f = print, part = workspace:WaitForChild("Floor") }
			local t0 = os.clock()
			r.OnClientEvent:Connect(function(data: any) print(data ~= mine, data.part == mine.part, os.clock() - t0) end)
			r:FireServer(mine)
			]]
		)
		e:join({ name = "Anna", ping = 200 })
		e:run(3)
		clean(e)
		t.eq(said(e, "server")[1], "got 1 nil true Anna")
		local back = said(e, "client1")[1]:split(" ")
		t.eq(back[1] .. back[2], "truetrue")
		near(t, tonumber(back[3]) :: number, 0.2, 0.06, "round trip")
	end)

	t.test("engine: unreliable events are lost sometimes and refuse big payloads", function()
		local e = world(
			[[
			local r = Instance.new("UnreliableRemoteEvent"); r.Name = "U"; r.Parent = game.ReplicatedStorage
			local n = 0
			r.OnServerEvent:Connect(function() n += 1 end)
			task.delay(6, function() print(n) end)
			]],
			[[
			local r = game.ReplicatedStorage:WaitForChild("U")
			for i = 1, 200 do r:FireServer(i) task.wait() end
			r:FireServer(string.rep("x", 1200))
			]]
		)
		local c = e:join({})
		e:run(7)
		local n = tonumber(said(e, "server")[1]) :: number
		t.truthy(n >= 175 and n < 200, `{n} of 200`)
		t.truthy(#e.errors > 0 or next(e.notes) ~= nil, "big payload was not noticed")
		t.truthy(c.traffic.up > 0, "traffic is not counted")
	end)

	t.test("engine: property and tree changes reach clients, changes made by clients stay there", function()
		local e = world(
			[[
			task.wait(2)
			local m = Instance.new("Model"); m.Name = "Late"
			local p = Instance.new("Part"); p.Name = "P"; p.Anchored = true; p.Parent = m
			m.PrimaryPart = p
			m:SetAttribute("n", 7)
			m.Parent = workspace
			task.wait(1)
			p.Transparency = 0.5
			print(workspace.Floor.Transparency)
			task.wait(1)
			m:Destroy()
			]],
			[[
			workspace:WaitForChild("Floor").Transparency = 1
			local m = workspace:WaitForChild("Late")
			local p = m:WaitForChild("P")
			print(m.PrimaryPart and m.PrimaryPart.Name, m:GetAttribute("n"))
			p:GetPropertyChangedSignal("Transparency"):Wait()
			print(p.Transparency)
			m.AncestryChanged:Wait()
			print(m.Parent)
			]]
		)
		e:join({})
		e:run(6)
		clean(e)
		t.eq(table.concat(said(e, "client1"), "|"), "P 7|0.5|nil")
		t.eq(said(e, "server")[1], "0")
	end)

	t.test("engine: an occupied seat moves the player, jumping leaves it", function()
		local e = world([[
			local s = Instance.new("Seat"); s.Anchored = true; s.Size = Vector3.new(4, 1, 4); s.CFrame = CFrame.new(20, 3, 0); s.Parent = workspace
			task.wait(3)
			local hum = Players:GetPlayers()[1].Character.Humanoid
			s:Sit(hum)
			task.wait(1)
			print(s.Occupant == hum, hum.Sit)
			s.CFrame = CFrame.new(20, 3, 30)
			task.wait(2)
			print(s.Occupant, hum.Sit)
		]])
		local c = e:join({})
		e:run(5)
		local root = c:character()
		near(t, root.proxy.Position.Z, 30, 1, "moved with the seat")
		c:key(Enum.KeyCode.Space, true)
		e:run(0.1)
		c:key(Enum.KeyCode.Space, false)
		e:run(1.5)
		clean(e)
		t.eq(table.concat(said(e), "|"), "true true|nil false")
	end)

	t.test("engine: a seat takes whoever steps on it, but not with CanTouch off", function()
		for _, touchable in { true, false } do
			local source = ([[
				local s = Instance.new("Seat"); s.Anchored = true; s.CanCollide = false; s.CanTouch = TOUCH; s.Size = Vector3.new(4, 1, 4); s.CFrame = CFrame.new(0, 0.5, -20); s.Parent = workspace
				task.wait(6)
				print(s.Occupant ~= nil)
			]]):gsub("TOUCH", tostring(touchable))
			local e = world(source)
			local c = e:join({})
			e:run(3)
			c:walk(v3(0, 0, -1))
			e:run(4)
			t.eq(table.concat(said(e), "|"), tostring(touchable))
		end
	end)

	t.test("engine: AlignPosition carries an unanchored part to its goal", function()
		local e = world([[
			local p = Instance.new("Part"); p.Size = Vector3.new(6, 2, 6); p.CFrame = CFrame.new(0, 10, 20)
			local a = Instance.new("Attachment"); a.Parent = p
			local f = Instance.new("AlignPosition")
			f.Mode, f.Attachment0, f.MaxForce, f.Responsiveness, f.Position = Enum.PositionAlignmentMode.OneAttachment, a, math.huge, 40, Vector3.new(10, 12, 20)
			f.Parent = p
			p.Parent = workspace
			p:SetNetworkOwner(nil)
			task.wait(2)
			print((p.Position - f.Position).Magnitude < 0.3)
		]])
		e:run(3)
		clean(e)
		t.eq(said(e)[1], "true")
	end)

	t.test("engine: interface layout, clicks and the reset on respawn", function()
		local e = world(
			"",
			[[
			local gui = Instance.new("ScreenGui"); gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false; gui.Name = "Hud"
			local b = Instance.new("TextButton"); b.Name = "Go"; b.Size = UDim2.fromOffset(100, 40); b.AnchorPoint = Vector2.new(1, 1); b.Position = UDim2.new(1, -10, 1, -20)
			b.Parent = gui
			gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
			b.Activated:Connect(function() print("go") end)
			print(b.AbsolutePosition, b.AbsoluteSize)
			local old = Instance.new("ScreenGui"); old.Name = "Old"; old.Parent = gui.Parent
			]]
		)
		local c = e:join({ viewport = D.v2(800, 600) })
		e:run(3)
		clean(e)
		t.eq(said(e, "client1")[1], "690, 540 100, 40")
		c:click(c.world.playerGui.proxy.Hud.Go._)
		t.eq(said(e, "client1")[2], "go")
	end)

	t.test("engine: tweens, stored data and the locked store of an unpublished place", function()
		local source = [[
			local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local tween = game:GetService("TweenService"):Create(workspace.Floor, info, { Transparency = 1 })
			tween:Play()
			tween.Completed:Wait()
			print(workspace.Floor.Transparency)
			local ok, err = pcall(function()
				local s = game:GetService("DataStoreService"):GetDataStore("a")
				s:UpdateAsync("k", function(old: any) return { n = (old and old.n or 0) + 1 } end)
				return s:GetAsync("k").n
			end)
			print(ok, err)
		]]
		local e = world(source)
		e:run(2)
		clean(e)
		t.eq(said(e)[1], "1")
		t.truthy(said(e)[2]:find("false", 1, true) ~= nil and said(e)[2]:find("publish", 1, true) ~= nil, said(e)[2])
		local open = world(source, nil, { published = true })
		open:run(3)
		clean(open)
		t.eq(said(open)[2], "true 1")
	end)

	t.test("engine: Changed of a value object brings the new value", function()
		local e = world([[
			local v = Instance.new("IntValue")
			v.Changed:Connect(function(got) print(got) end)
			v.Value = 7
			v.Name = "другое"
		]])
		e:run(0.2)
		clean(e)
		t.eq(table.concat(said(e), "|"), "7")
	end)

	t.test("engine: an optional file in the project is skipped when it is not there", function()
		local project: any = E.Project.read()
		project.tree.ReplicatedStorage.Clips = {
			["$className"] = "Folder",
			Here = { ["$path"] = { optional = "src/client/Here.luau" } },
			Gone = { ["$path"] = { optional = "src/client/Gone.luau" } },
		}
		local e = E.new({ project = project, files = {
			["src/server/Main.server.luau"] = 'local c = game.ReplicatedStorage.Clips print(c:FindFirstChild("Here") ~= nil, c:FindFirstChild("Gone") ~= nil)',
			["src/client/Main.client.luau"] = "",
			["src/client/Here.luau"] = "return 1",
			["src/shared/X.luau"] = "return 1",
		} })
		e:start()
		e:run(0.2)
		clean(e)
		t.eq(table.concat(said(e), "|"), "true false")
	end)

	t.test("engine: a player who leaves takes the character along", function()
		local e = world([[ Players.PlayerRemoving:Connect(function(p: any) print("bye", p.Name) end) ]])
		local a = e:join({ name = "Anna" })
		local b = e:join({ name = "Boris" })
		e:run(3)
		t.truthy(b.world.workspace.proxy:FindFirstChild("Anna") ~= nil, "Boris does not see Anna")
		e:leave(a)
		e:run(1)
		clean(e)
		t.eq(said(e)[1], "bye Anna")
		t.truthy(b.world.workspace.proxy:FindFirstChild("Anna") == nil, "Anna is still there")
		t.eq(#b.world.services.Players.children, 1)
	end)

	-- Настоящая BaseCamera не помнит угол: каждый кадр читает его из camera.CFrame.
	t.test("engine: the default camera goes on from whatever rotation a script left in camera.CFrame", function()
		local e = world("", [[
			local RunService = game:GetService("RunService")
			local left = 30
			RunService:BindToRenderStep("Shot", Enum.RenderPriority.Camera.Value + 1, function()
				left -= 1
				local camera = workspace.CurrentCamera
				if left > 0 then
					camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.Angles(0, 1.2, 0) * CFrame.Angles(0.3, 0, 0)
				elseif left == -20 then
					local look = camera.CFrame.LookVector
					print(math.round(math.asin(look.Y) * 100), math.round(math.atan2(-look.X, -look.Z) * 100))
				end
			end)
		]])
		e:join({})
		e:run(3)
		clean(e)
		t.eq(said(e, "client1")[1], "30 120")
	end)

	t.test("engine: Path2D refuses more than 100 points and warns above 50", function()
		local source = [[
			local gui = Instance.new("ScreenGui")
			gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
			local path = Instance.new("Path2D")
			path.Parent = gui
			local points = table.create(COUNT, Path2DControlPoint.new(UDim2.fromScale(0, 0)))
			path:SetControlPoints(points)
			print(path:GetMaxControlPoints())
		]]
		local function run(count: number): any
			local e = world("", (source:gsub("COUNT", tostring(count))))
			e:join({})
			e:run(2)
			return e
		end
		local fine = run(50)
		clean(fine)
		t.eq(said(fine, "client1")[1], "100")
		t.eq(fine.notes["path-points"], nil)
		local many = run(51)
		clean(many)
		t.truthy(many.notes["path-points"] ~= nil, "no note above 50")
		local over = run(101)
		t.truthy(over.errors[1] ~= nil and over.errors[1].message:find("100", 1, true) ~= nil, "101 points were accepted")
	end)

	-- Ошибка движка с форума: Humanoid.SeatPart остаётся после того, как человек встал. Occupant верен.
	t.test("engine: staleSeatPart keeps SeatPart after leaving, the weld and Occupant tell the truth", function()
		local e = world([[
			local s = Instance.new("Seat"); s.Anchored = true; s.Size = Vector3.new(4, 1, 4); s.CFrame = CFrame.new(20, 3, 0); s.Parent = workspace
			task.wait(3)
			local hum = Players:GetPlayers()[1].Character.Humanoid
			print(hum.SeatPart)
			s:Sit(hum)
			task.wait(1)
			s:FindFirstChild("SeatWeld"):Destroy()
			task.wait(1)
			print(hum.SeatPart == s, s.Occupant, s:FindFirstChild("SeatWeld"), hum.Sit)
		]], [[
			task.wait(6)
			local hum = game.Players.LocalPlayer.Character.Humanoid
			print(hum.SeatPart ~= nil, hum.Sit)
		]], { staleSeatPart = true })
		e:join({})
		e:run(8)
		clean(e)
		t.eq(table.concat(said(e, "server"), "|"), "nil|true nil nil false")
		t.eq(said(e, "client1")[1], "true false")
	end)
end
