--!strict
-- То, что игрок видит в мире: поза моржа на экране, позы тела, рисунок ударов, целый заход без ошибок и лишних частей.
local Engine = require("./engine/Engine") :: any
local Config = require("../src/shared/core/Config")
local Geo = require("../src/shared/core/Geo")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")

local fs = (require)("@lune/fs") :: any
local ROOT = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tests/View%.spec%.?l?u?a?u?$", "")
local Instances, Data = Engine.Instances, Engine.Data

local function sources(path: string, into: { [string]: string }): { [string]: string }
	for _, name in fs.readDir(ROOT .. path) do
		local inner = `{path}/{name}`
		if fs.isDir(ROOT .. inner) then
			sources(inner, into)
		elseif name:sub(-5) == ".luau" then
			into[inner] = fs.readFile(ROOT .. inner)
		end
	end
	return into
end

-- Скрипт клиента рядом с настоящими модулями, без сервера.
local function alone(body: string)
	local files = sources("src", {})
	files["src/client/Main.client.luau"] = [[
		local function near(a: number, b: number, eps: number, text: string)
			if math.abs(a - b) > eps then error(`{text}: {a}, ждали {b} ± {eps}`, 2) end
		end
	]] .. body .. '\nprint("ГОТОВО")'
	files["src/server/Main.server.luau"] = "return"
	local e = Engine.new({ files = files })
	e:start()
	e:join({ name = "A" })
	e:run(1)
	for _, x in e.errors do
		error(x.message, 2)
	end
	assert(e.log[#e.log] and e.log[#e.log].text == "ГОТОВО", "сценарий не дошёл до конца")
end

-- Настоящая игра, но заход у проверки в руках: людей можно ставить куда угодно, а вещи и моржа — трогать прямо.
local function stage(o: any): any
	local files: { [string]: string }? = nil
	if o.models then
		files = sources("src", { ["src/server/Models.server.luau"] = o.models })
	end
	local e = Engine.new({ seed = 5, fps = o.fps or 30, files = files })
	e:start()
	local function module(path: string): any
		local d = e.server:resolve("@game/" .. path)
		return e.server.modules[d].value
	end
	local Run, Characters = module("ReplicatedStorage/Shared/core/Run"), module("ServerScriptService/Server/Characters")
	local s: any = { e = e }
	local new = Run.new
	Run.new = function(options: any): any
		s.run = new(options)
		return s.run
	end
	Characters.watch = function() end -- перенос человека проверкой не жульничество
	s.clients = {}
	for i = 1, o.players or 1 do
		s.clients[i] = e:join({ name = `P{i}`, touch = o.touch })
	end
	function s.till(what: string, limit: number, fn: () -> any)
		if not e:run(limit, function()
			return if fn() then true else nil
		end) then
			error(`за {limit} с не случилось: {what} (часть {s.run.w.phase}, морж {s.run.w.host.act})`, 2)
		end
	end
	function s.put(i: number, x: number, y: number, z: number)
		s.clients[i]:character().proxy.CFrame = Data.CFrame.new(x, y + 3, z)
		e:run(0.4)
	end
	function s.press(i: number, action: string, arg: any?): boolean
		return s.run:press(e:serverTime(), s.clients[i].player.props.UserId, action, arg)
	end
	-- Только ошибки и части того, кто на экране первый
	function s.folder(name: string?): any
		local view = Instances.find(s.clients[1].world.services.Workspace, "View", false)
		return if name then Instances.find(view, name, false) else view
	end
	function s.clean()
		for _, x in e.errors do
			error(`{x.world}: {x.message}`, 2)
		end
		for _, line in e.log do
			if line.kind == "warn" and line.world ~= "server" then
				error(`{line.world}: {line.text}`, 2)
			end
		end
	end
	s.till("начало", 20, function()
		return s.run
	end)
	s.clean()
	return s
end

-- Сколько тел создал клиент, пока шла fn. Спрятанное просто вынуто из дерева, поэтому считаем не дерево, а создание.
local SOLID: { [string]: boolean } = { Part = true, WedgePart = true, Model = true, SpecialMesh = true, Highlight = true, Sound = true, Beam = true, PointLight = true }
local function made(world: any, fn: () -> ()): number
	local make, n = Instances.make, 0
	Instances.make = function(where: any, class: string): any
		if where == world and SOLID[class] then
			n += 1
		end
		return make(where, class)
	end
	local ok, err = pcall(fn)
	Instances.make = make
	if not ok then
		error(err, 0)
	end
	return n
end

return function(t: any)
	t.test("the drawn walrus is 0.15 s behind, guesses 0.2 s ahead at most and jumps over 12 studs", function()
		alone([[
			local Store = require("./Store")
			local now = 100
			local store = Store.new({ id = "1", now = function() return now end, root = function() return nil end })
			assert(store:me() == nil and not store:ready() and not store.pose().known, "до снимка ничего нет")
			local sent, last = 0, 0
			local function frames(seconds: number, link: boolean, each: (() -> ())?)
				for _ = 1, math.round(seconds * 60) do
					now += 1 / 60
					if link and now - sent >= 1 / 15 then
						sent, last = now, 10 * (now - 100)
						store:addPose(now, last, 0, 0, 0, 0)
					end
					store:advance(1 / 60)
					if each then each() end
				end
			end
			frames(3, true)
			near(10 * (now - 100) - store.pose().x, 1.5, 0.25, "отставание")
			near(store.pose().speed, 10, 0.6, "скорость")
			frames(2, false)
			near(store.pose().x, last + 2, 0.05, "без связи")
			near(store.pose().speed, 0, 0.05, "встал")
			store:addPose(sent - 0.01, 500, 0, 0, 0, 0)
			frames(0.5, false)
			near(store.pose().x, last + 2, 0.05, "старая посылка не нужна")
			local from = store.pose().x
			store:addPose(now, last + 60, 0, 0, 0, 0)
			frames(1, false, function()
				local x = store.pose().x
				assert(math.abs(x - from) < 2.1 or math.abs(x - last - 60) < 0.1, `по дороге между местами: {x}`)
			end)
			near(store.pose().x, last + 60, 0.05, "перенёсся")
		]])
	end)

	t.test("a listener that breaks does not take the event from others", function()
		alone([[
			local Store = require("./Store")
			local store = Store.new({ id = "1", now = os.clock, root = function() return nil end })
			local got = 0
			store:onEvent("boom", function() error("нарочно") end)
			local off = store:onEvent("boom", function() got += 1 end)
			store:emit({ k = "boom" })
			off()
			store:emit({ k = "boom" })
			assert(got == 1, "дошло " .. got)
			local seen: any = "нет"
			store:changed("result", function(value) seen = value end)
			store:apply({ result = { win = true } })
			assert(seen.win, "раздел пришёл")
			store:apply({ result = false })
			assert(seen == nil and store.snapshot.result == nil, "false убирает раздел")
		]])
	end)

	t.test("every act gives a whole finite pose at any moment", function()
		alone([[
			local HostPose = require("./HostPose")
			local rest = HostPose.rest() :: any
			local acts = { "idle", "walk", "greet", "look", "search", "stare", "take", "putback", "sip", "yawn", "hiccup", "inhale", "sneeze",
				"stun", "rage", "swim", "slam", "rope", "reel", "ram", "wave", "chore", "нет такого" }
			local current = HostPose.rest()
			for _, act in acts do
				for _, chore in if act == "chore" then { "tea", "soup", "telescope", "clock", "accordion", "bed", "нет такого" } else { "" } do
					for i = 0, 60 do
						local now = i * 0.2
						local p = HostPose.rest() :: any
						HostPose.at(p, { act = act, t = now, left = math.max(0, 9 - now), chore = chore, speed = i % 16, gait = i * 0.7, seated = i % 5 == 0,
							wet = i % 3 / 2, attack = if i % 2 == 0 then { kind = act, warn = 1.4, toHit = 1.4 - now } else nil })
						for name in rest do
							local v = p[name]
							assert(type(v) == "number" and v == v and math.abs(v) < 400, `{act} {chore} {now}: {name} = {v}`)
						end
						HostPose.follow(current, p, 1 - math.exp(-HostPose.rate(act) / 30))
					end
				end
			end
		]])
	end)

	t.test("the warning is full exactly at the hit, at 60 and at 12 frames", function()
		for _, fps in { 60, 12 } do
			local s = stage({ fps = fps })
			s.till("тихо", 30, function()
				return s.run.w.phase == "quiet"
			end)
			s.run.w.loudReason = "gong"
			s.e:run(1)
			for _, kind in { "slam", "ram" } do
				local w = s.run.w
				local now = s.e:serverTime()
				local radius, len = Config.attack.slam.radius, 24
				w.now = now
				-- рисунок зависит только от раздела host, поэтому удар можно вписать самим
				local a = { kind = kind, x = -13, z = 8, yaw = 0, start = now, hit = now + 1.4, seq = 900 + #kind, len = if kind == "slam" then 0 else len, latencyMax = 0 }
				local function size(): number
					local best, total = 0, 0
					for _, part in s.folder("Attack").children do
						if part.desc.isa.BasePart and part.proxy.Position.Y > -50 then
							local v = part.proxy.Size
							best = math.max(best, if v.X < 0.1 then v.Y / 2 else 0) -- круг
							total += if math.abs(v.X - (Config.attack.ram.width - 0.4)) < 0.01 then v.Z else 0 -- заливка полосы
						end
					end
					return if kind == "slam" then best / radius else total / len
				end
				s.run.snapshot = (function(original: any)
					return function(self: any): any
						local snap = original(self)
						local host = table.clone(snap.host)
						host.attack, host.act, host.start = table.clone(a), kind, a.start
						snap = table.clone(snap)
						snap.host = host
						return snap
					end
				end)(getmetatable(s.run).__index.snapshot)
				s.till("половина", 3, function()
					return s.clients[1].world.engine:serverTime() >= a.start + 0.7
				end)
				local half = size()
				t.truthy(half > 0.3 and half < 0.62, `{kind} {fps}: на половине {half}`)
				s.till("удар", 3, function()
					return s.e:serverTime() >= a.hit + 0.12
				end)
				local full = size()
				t.truthy(math.abs(full - 1) < 0.03, `{kind} {fps}: в удар {full}`)
				s.run.snapshot = nil
				s.e:run(1.5)
			end
			s.clean()
		end
	end)

	t.test("a whole visit and the next one: no errors, nothing is created on the way", function()
		local s = stage({ players = 2, touch = true })
		local function w(): any
			return s.run.w
		end
		local function visit()
			s.till("тихо", 30, function()
				return w().phase == "quiet"
			end)
			s.put(1, 5, 0, 1)
			s.till("чайник", Config.tea.first + 30, function()
				return w().tea.state == "ready"
			end)
			t.truthy(s.press(1, "tea"), "взял чай")
			s.till("зевок", 90, function()
				local h = w().host
				if w().tea.state ~= "drunk" and h.act ~= "yawn" and h.act ~= "sip" then
					s.clients[1]:character().proxy.CFrame = Data.CFrame.new(h.x - 5, 3, h.z + 3)
					s.press(1, "give")
				end
				return h.act == "yawn" and s.e:serverTime() > h.start + 1.5
			end)
			local h = w().host
			s.put(1, h.x - 5, 0, h.z)
			t.truthy(s.press(1, "dive"), "нырнул")
			s.e:run(2.5)
			s.put(1, Hold.chest.x, 0, Hold.chest.z)
			t.truthy(s.press(1, "heart"), "взял Сердце")
			s.e:run(1)
			s.put(1, Hold.bell.x, 0, Hold.bell.z)
			for id, item in w().items do
				if item.state == "locked" and id ~= "bell" then
					item.state = "shelf" -- все дверцы разом
				end
			end
			t.truthy(s.press(1, "bell"), "позвонил")
			s.till("вычихнул", 20, function()
				return w().list[1].state == "house"
			end)
			w().loudReason = "gong"
			s.till("канат", 60, function()
				s.clients[2]:character().proxy.CFrame = Data.CFrame.new(2, 6, 8)
				w().host.kind = "rope"
				return w().list[1].rope or w().list[2].rope
			end)
			s.e:run(3)
			for _, p in w().list do
				p.rope, p.state, p.safe = nil, "house", w().now + 1000
			end
			w().wheel.openAt = w().now
			s.e:run(2)
			for i = 1, 2 do
				s.put(i, 4 - i * 3, 6, 14)
				t.truthy(s.press(i, "sit"), "сел " .. i)
			end
			s.till("итог", 60, function()
				return w().phase == "result"
			end)
			s.e:run(2)
		end
		s.till("всё на месте", 30, function()
			return w().phase == "quiet"
		end)
		local new = made(s.clients[1].world, function()
			visit()
			s.clean()
			local first = s.run
			for i = 1, 2 do
				s.press(i, "again")
			end
			s.till("второй заход", 60, function()
				return s.run ~= first
			end)
			visit()
		end)
		s.clean()
		t.eq(new, 0)
	end)

	-- Модель из файла стоит лицом к +z, маленькая, руки в стороны — как из Blender.
	local MODELS = [[
		local models = game:GetService("ReplicatedStorage").Models
		local walrus = Instance.new("Model")
		walrus.Name = "Walrus"
		local mesh = Instance.new("MeshPart")
		mesh.Name, mesh.Size, mesh.Anchored = "Body", Vector3.new(5, 7.2, 3), true
		mesh.CFrame = CFrame.new(20, 30, -4)
		mesh.Parent = walrus
		walrus.PrimaryPart = mesh
		local function bone(name: string, parent: Instance, x: number, y: number, z: number): Bone
			local b = Instance.new("Bone")
			b.Name, b.CFrame = name, CFrame.new(x, y, z)
			b.Parent = parent
			return b
		end
		local hips = bone("Hips", mesh, 0, -0.6, 0)
		local spine = bone("Spine", hips, 0, 1, 0)
		bone("Jaw", bone("Head", spine, 0, 2, 0.2), 0, -0.2, 0.6)
		for side, x in { L = 1, R = -1 } do
			bone("Hand." .. side, bone("Forearm." .. side, bone("UpperArm." .. side, spine, x * 1.6, 1.2, 0), x, 0, 0), x, 0, 0)
			bone("Thigh." .. side, hips, x * 0.8, -0.4, 0)
		end
		walrus.Parent = models
		local spoon = Instance.new("Part")
		spoon.Name, spoon.Size, spoon.Anchored = "spoon", Vector3.new(1, 9, 1), true
		spoon.Parent = models
	]]

	t.test("mashing the button on the rope does not start the flight again", function()
		local s = stage({})
		s.till("тихо", 30, function()
			return s.run.w.phase == "quiet"
		end)
		local r, o = Layout.hold.gapRope, Layout.hold.origin
		local id = s.clients[1].player.props.UserId
		local me = s.run.w.players[id]
		me.state, me.holdFinish = "hold", s.e:serverTime() + 45
		s.put(1, o.x + r.x, o.y, o.z + r.from - 1)
		s.e:run(0.5)
		local from = s.e.t
		local last = -math.huge
		s.e:run(r.time + 0.4, function()
			local k = s.e.t - from
			s.clients[1]:key(Data.Enum.KeyCode.E, math.floor(k / 0.15) % 2 == 0 and k < r.time * 0.9)
			local z = s.clients[1]:character().proxy.Position.Z
			t.truthy(z > last - 0.5, `отбросило назад: {last} → {z}`)
			last = math.max(last, z)
		end)
		t.truthy(last > o.z + r.to, `не долетел: {last - o.z}, другой берег {r.to}`)
		s.clean()
	end)

	t.test("the owner's models replace the drawn ones: right height, right way round, animated by code", function()
		local s = stage({ models = MODELS })
		s.till("тихо", 30, function()
			return s.run.w.phase == "quiet" and s.run.w.host.act ~= "greet"
		end)
		local mesh = Instances.find(s.folder("Host"), "Body", true)
		t.truthy(mesh, "морж из файла не взят")
		local head = Instances.find(mesh, "Head", true)
		local bent = 0
		for _ = 1, 20 do
			s.e:run(1)
			bent = math.max(bent, math.acos(math.clamp(head.proxy.Transform.LookVector.Z * -1, -1, 1)))
		end
		t.near(mesh.proxy.Size.Y, 13, 0.01)
		t.truthy(bent > 0.02, "голова не двигается")
		-- у файла перёд +z, у моржа — туда, куда он смотрит на сервере
		local h = s.run.w.host
		s.till("стоит на месте", 60, function()
			return h.act == "chore" and s.e:serverTime() > h.start + 2
		end)
		local fx, fz = Geo.forward(h.yaw)
		local face = mesh.proxy.CFrame.LookVector * -1
		t.truthy(face.X * fx + face.Z * fz > 0.9, `лицом не туда: {face.X * fx + face.Z * fz}`)
		t.near(mesh.proxy.Position.Y - 6.5, 0, 0.6)
		local spoon = Instances.find(s.folder("Items"), "spoon", true)
		t.truthy(spoon, "ложка из файла не взята")
		s.clean()
	end)
end
