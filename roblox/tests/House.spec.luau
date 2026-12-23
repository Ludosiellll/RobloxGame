--!strict
-- Дом и вещи из файла: договор docs/HOUSE_IMPORT.md. Файл здесь собирают сами проверки, до запуска игры.
local StageKit = require("./StageKit") :: any
local Engine = require("./engine/Engine") :: any
local Layout = require("../src/shared/core/Layout") :: any
local Instances = Engine.Instances

-- Дом, собранный по плану и поставленный как попало: turn — поворот, scale, shift.
local FILE = [[
	local Build = require("@game/ReplicatedStorage/Shared/Build")
	local pieces = {}
	for _, p in Build.pieces() do pieces[p.id] = p end
	local house = Instance.new("Model")
	house.Name = "WalrusHouse"
	local wrong = CFrame.new(SHIFT) * CFrame.Angles(0, TURN, 0)
	local function put(name, cf, size, parent)
		local part = Instance.new("MeshPart")
		part.Name = name
		part.Size = size * SCALE
		cf = CFrame.new(cf.Position * SCALE) * cf.Rotation
		part.CFrame = wrong * cf
		part.Parent = parent or house
		return part
	end
	for _, id in { "table", "stove", "clock", "study-desk", "bunk", "telescope", "galley-stove", "gallery-west" } do
		put(id, pieces[id].cframe, pieces[id].size)
	end
]]

local function file(o: any): string
	local head = FILE:gsub("SHIFT", o.shift or "Vector3.zero"):gsub("TURN", o.turn or "0"):gsub("SCALE", o.scale or "1")
	return `{head}\n{o.more or ""}\nhouse.Parent = workspace`
end

-- Сама деталь: клиент складывает её в одноимённую модель вида.
local function find(s: any, name: string): any
	for _, d in s.clients[1].world.services.Workspace.proxy:GetDescendants() do
		if d.Name == name and (d:IsA("BasePart") or not d:FindFirstChild(name)) then
			return d
		end
	end
	return nil
end

local function close(t: any, part: any, x: number, y: number, z: number, eps: number)
	local p = part.Position
	t.truthy((p - Engine.Data.Vector3.new(x, y, z)).Magnitude < eps, `{part.Name}: {p}, ждали {x}, {y}, {z}`)
end

return function(t: any)
	t.test("the house from a file is turned, scaled and moved to the plan by its named pieces", function()
		local s = StageKit.stage({ before = file({ turn = "math.pi", scale = "0.5", shift = "Vector3.new(40, 6, -11)" }) })
		for _, id in { "stove", "bunk" } do
			for _, f in Layout.furniture do
				if f.id == id then
					close(t, find(s, id), f.x, (f.y0 + f.y1) / 2, f.z, 0.05)
				end
			end
		end
		local told = ""
		for _, line in s.e.log do
			told ..= line.text .. "\n"
		end
		t.truthy(told:find("повёрнут на 180", 1, true), told)
		t.truthy(told:find("расходятся 0", 1, true), told)
		s.clean()
	end)

	t.test("a house that already stands right is not touched", function()
		local s = StageKit.stage({ before = file({ more = 'put("nudge", CFrame.new(3, 4, 5), Vector3.one)' }) })
		close(t, find(s, "nudge"), 3, 4, 5, 1e-3)
		s.clean()
	end)

	t.test("named parts replace the drawn ones and move by the table", function()
		local s = StageKit.stage({
			before = file({
				more = [[
					for i = 1, 5 do put(`gate-{i}`, CFrame.new(0, i * 4 - 2, 23.9) * CFrame.Angles(0, 0.7, 0), Vector3.new(16.5, 3.9, 0.8)) end
					local wheel = Instance.new("Model")
					wheel.Name = "wheel"
					wheel.Parent = house
					put("rim", CFrame.new(0, 20.9, -20), Vector3.new(8, 8, 0.9), wheel)
					put("handle", CFrame.new(0, 24.5, -20), Vector3.new(0.6, 1, 0.6), wheel)
					put("gong-disc_Node", CFrame.new(-22, 5, 3), Vector3.new(5.6, 5.6, 0.7))
					put("locker-teatin", CFrame.new(50, 1.75, 4), Vector3.new(3, 3.5, 2.6))
					put("locker-teatin-left", CFrame.new(50.75, 1.75, 2.7), Vector3.new(1.5, 3.3, 0.3))
					put("locker-teatin-right", CFrame.new(49.25, 1.75, 2.7), Vector3.new(1.5, 3.3, 0.3))
					put("lamp-1", CFrame.new(-12, 18, 8), Vector3.one * 1.5).TextureID = "rbxassetid://1"
					put("lamp-2", CFrame.new(12, 18, 8), Vector3.one * 1.5)
					put("stove-fire", CFrame.new(-18.3, 4.7, -13), Vector3.new(0.5, 3, 3))
					put("slip-1", pieces["slip-1"].cframe, pieces["slip-1"].size)
				]],
			}),
		})
		local e = s.e
		s.till("тихо", 30, function()
			return s.run.w.phase == "quiet"
		end)
		e:run(2)
		-- своё не рисуется дважды
		for _, name in { "Row1", "Wheel", "Locker-teatin", "Lamp", "Shore" } do
			t.truthy(find(s, name) == nil, `лишнее: {name}`)
		end
		t.truthy(find(s, "Locker-safe"), "остальные шкафы рисует игра")
		t.truthy(find(s, "Hold"), "трюма в файле нет — серый")
		t.truthy(find(s, "clock-bob"), "маятника в файле нет — серый")
		t.truthy(find(s, "gate-1").Position.Y > 20, "ворота подняты")
		local lamp = find(s, "lamp-1")
		t.eq(lamp.TextureID, "", "текстура с лампы снята")
		t.truthy(lamp:FindFirstChildWhichIsA("PointLight"), "свет в лампе")
		local bright = lamp.Color

		-- шкаф: левая створка от правой руки к стене, если смотреть на него
		local left = find(s, "locker-teatin-left")
		close(t, left, 50.75, 1.75, 2.7, 0.05)
		s.run.w.items.teatin.state = "home"
		s.run:snapshot()
		e:run(1.5)
		t.truthy(left.Position.X > 51.4 and left.Position.Z < 2.7, `створка открыта: {left.Position}`)

		-- гонг качается, хотя назван с хвостом импорта
		local disc = find(s, "gong-disc_Node")
		s.put(1, -22, 0, 8)
		local still = disc.Position
		s.run.w.loudReason = "gong"
		s.till("громко", 10, function()
			return s.run.w.phase == "loud"
		end)
		e:run(5)
		close(t, find(s, "gate-1"), 0, 2, 23.9, 0.7)
		t.truthy(find(s, "gate-5").Position.Y < 19, "верхний ряд опустился")
		t.truthy(lamp.Color ~= bright, "лампа погасла")
		t.eq(find(s, "stove-fire").Material, Engine.Data.Enum.Material.Neon, "печь горит")
		t.truthy((disc.Position - still).Magnitude < 0.6, "диск на месте")
		-- штурвал
		local handle = find(s, "handle")
		close(t, handle, 0, 24.5, -20, 0.6)
		s.run.w.wheel.freeAt = e:serverTime()
		s.run.w.wheel.progress = 0.5
		local w = s.run.w
		e:run(0.5)
		if w.wheel.progress > 0.3 then
			t.truthy((handle.Position - Engine.Data.Vector3.new(0, 24.5, -20)).Magnitude > 1, `рукоять повернулась: {handle.Position}`)
		end
		s.clean()
	end)

	t.test("the grey house names its moving parts, and a moved gong still swings", function()
		local s = StageKit.stage({})
		for _, name in { "gong-disc", "clock-bob", "hold-bell", "hold-chest-lid", "stairs-west-rail", "stairs-east-rail", "stove-fire", "galley-stove-fire" } do
			t.truthy(find(s, name), name)
		end
		StageKit.alone([[
			local Loose = require("./Loose")
			local world = Instance.new("Model")
			world.Name = "WalrusHouse"
			local disc = Instance.new("Part")
			disc.Name = "gong-disc"
			disc.CanCollide = false
			disc.CFrame = CFrame.new(-22, 5, 9)
			disc.Parent = world
			world.Parent = workspace
			local nowhere = function() return false end
			local swing = Loose.find(Vector3.new(-22, 9, 9), nowhere, "gong-disc")
			assert(#swing.parts == 1, "нашёлся по имени")
			Loose.turn(swing, 0.5)
			assert(disc.Position.Z ~= 9, "качнулся")
			Loose.turn(swing, 0)
			near(disc.Position.Z, 9, 1e-3, "вернулся")
			Loose.turn(swing, 0.5, "z")
			near(disc.Position.Z, 9, 1e-3, "вокруг z глубина та же")
			assert(math.abs(disc.Position.X + 22) > 1, "вокруг z ушёл вбок")
		]])
		s.clean()
	end)

	t.test("a thing from Models is found anywhere inside, fitted by height, front kept", function()
		StageKit.alone([[
			local storage = game:GetService("ReplicatedStorage")
			local models = storage:FindFirstChild("Models") or Instance.new("Folder")
			models.Name = "Models"
			local pack = Instance.new("Model")
			pack.Name = "props"
			pack.Parent = models
			local long = Instance.new("MeshPart")
			long.Name = "bottleship_Node"
			long.Size = Vector3.new(10, 5, 2)
			long.CFrame = CFrame.new(70, 40, 3)
			long.Parent = pack
			models.Parent = storage
			local Shapes = require("./Shapes")
			local source = Shapes.source("bottleship") :: any
			assert(source == long, `нашлась в глубине: {source}`)
			local g = Shapes.fromModel(source, "bottleship", 2.9, workspace)
			near(g.parts[1].Size.Y, 2.9, 0.01, "высота")
			near(g.parts[1].Size.X, 5.8, 0.01, "длина")
			Shapes.place(g, CFrame.new(1, 2, 3))
			require("./Batch").flush()
			near(g.parts[1].Position.Y, 2 + 1.45, 0.01, "стоит на полу")
			assert(Shapes.source("нет такой") == nil)
		]])
	end)

	t.test("the plank at a bend of the slip does not stick out of the slip", function()
		local s = StageKit.stage({})
		local shore = find(s, "Shore")
		local V3 = Engine.Data.Vector3
		local line = {}
		for _, p in Layout.rail do
			if p[2] >= 24 then
				table.insert(line, V3.new(p[1], 0, p[2]))
			end
		end
		-- от середины каждого из двух кусков, что сходятся на ближайшем повороте
		local function away(p: any): number
			local best, corner = math.huge, 2
			for i = 2, #line - 1 do
				if (p - line[i]).Magnitude < best then
					best, corner = (p - line[i]).Magnitude, i
				end
			end
			local far = 0
			for i = corner, corner + 1 do
				local d = (line[i] - line[i - 1]).Unit
				far = math.max(far, math.abs((p - line[i]):Dot(V3.new(-d.Z, 0, d.X))))
			end
			return if best < 9.5 then far else 0
		end
		local seen = 0
		for _, part in shore:GetChildren() do
			if part.Size.X == Layout.slipWidth and part.Size.Y == 1 then
				seen += 1
				for sx = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local c = part.CFrame * Engine.Data.Vector3.new(sx * part.Size.X / 2, 0.5, sz * part.Size.Z / 2)
						if c.Z > 24 and c.Z < 150 then
							local far = away(V3.new(c.X, 0, c.Z))
							t.truthy(far < Layout.slipWidth / 2 + 0.06, `угол доски {c}: {far} от середины`)
						end
					end
				end
			end
		end
		t.truthy(seen >= 6, `досок слипа {seen}`)
	end)
end
