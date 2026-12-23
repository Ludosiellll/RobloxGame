--!strict
-- То, что игрок видит в мире: поза моржа на экране, позы тела, рисунок ударов, целый заход без ошибок и лишних частей.
local Engine = require("./engine/Engine") :: any
local Config = require("../src/shared/core/Config")
local Geo = require("../src/shared/core/Geo")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Water = require("../src/shared/core/Water")
local WalrusKit = require("./WalrusKit")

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
		for name, source in o.clips or {} do
			(files :: any)[`src/shared/{name}.luau`] = source
		end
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

-- Полный заход двух человек: чай, зевок, Сердце, чих, канат, ванна, итог.
local function visit(t: any, s: any)
	local function w(): any
		return s.run.w
	end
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
	s.till("канат порвался или дотащил", 10, function()
		for _, p in w().list do
			if p.rope or p.state == "moving" then
				return false
			end
		end
		return true
	end)
	for _, p in w().list do
		p.rope, p.state, p.safe = nil, "house", w().now + 1000
	end
	-- ворота открываем, когда вода уже глубокая: иначе он ни разу не поплывёт
	s.till("глубоко", 40, function()
		return w().now - w().start > 30
	end)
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
		s.till("всё на месте", 30, function()
			return s.run.w.phase == "quiet"
		end)
		local new = made(s.clients[1].world, function()
			visit(t, s)
			s.clean()
			local first = s.run
			for i = 1, 2 do
				s.press(i, "again")
			end
			s.till("второй заход", 60, function()
				return s.run ~= first
			end)
			visit(t, s)
		end)
		s.clean()
		t.eq(new, 0)
	end)

	t.test("the gaze is an inked outline exactly on the server's wedge, with a faint fill and strokes only at the open far edge", function()
		local s = stage({})
		s.till("тихо", 30, function()
			return s.run.w.phase == "quiet"
		end)
		local h = s.run.w.host
		local checked, seenOpen, seenWall = 0, false, false
		-- за делом он почти всегда лицом к стене: на половине проверок взгляд короче, и край открыт
		local short: number? = nil
		local snapshot = s.run.snapshot
		s.run.snapshot = function(self: any): any
			local snap = table.clone(snapshot(self))
			snap.host = table.clone(snap.host)
			snap.host.range = short or snap.host.range
			return snap
		end
		for i = 1, 5 do
			short = if i % 2 == 0 then 9 else nil
			s.till("стоит и смотрит", 60, function()
				return h.act == "chore" and h.seat == 0 and s.e:serverTime() > h.start + 1.5 and s.run:snapshot().host.gaze
			end)
			if short then
				h.yaw += math.pi -- спиной к делу, лицом в комнату
			end
			s.e:run(0.5)
			local range = s.run:snapshot().host.range
			local fan = Geo.fan(h, range, Config.gaze.angle, 27, Layout.occluders)
			local lines, fill, strokes = {}, 0, {}
			for _, part in s.folder("Gaze").children do
				local p = part.proxy
				if p.Position.Y < -50 or p.Transparency >= 1 then
					continue
				end
				t.truthy(p.Material ~= Data.Enum.Material.Neon, "светится")
				local dark = p.Color.R + p.Color.G + p.Color.B < 0.9
				if part.desc.name == "WedgePart" then
					fill += 1
					t.truthy(p.Transparency > 0.72, "заливка прячет пол")
				else
					t.truthy(dark and p.Transparency < 0.35, "контур не тушью")
					table.insert(if part.name == "Hatch" then strokes else lines, p)
				end
			end
			t.truthy(fill >= 2 and #lines >= 3, "клин не нарисован")
			-- расстояние от точки до ближайшей линии контура
			local function gap(x: number, z: number): number
				local best = math.huge
				for _, p in lines do
					local local_ = p.CFrame:PointToObjectSpace(Data.Vector3.new(x, p.Position.Y, z))
					best = math.min(best, math.max(math.abs(local_.X), math.abs(local_.Z) - p.Size.Z / 2, 0))
				end
				return best
			end
			t.truthy(gap(h.x, h.z) < 0.25, "вершина не у моржа")
			for i, ray in fan do
				t.truthy(gap(ray.x, ray.z) < 0.3, `луч {i}: край мимо на {gap(ray.x, ray.z)}`)
			end
			for _, p in strokes do
				-- штрих начинается на дальней дуге и идёт внутрь
				local far = 0
				for _, k in { -0.5, 0.5 } do
					local at = p.CFrame * Data.Vector3.new(0, 0, p.Size.Z * k)
					far = math.max(far, Geo.distance(at.X, at.Z, h.x, h.z))
				end
				t.near(far, range, 0.35, "штрих не у дальнего края")
				seenOpen = true
			end
			for _, ray in fan do
				seenWall = seenWall or ray.d < range - 1
			end
			checked += 1
			s.till("следующее дело", 60, function()
				return h.act ~= "chore"
			end)
		end
		t.eq(checked, 5)
		t.truthy(seenOpen, "штрихов нет")
		t.truthy(seenWall, "стен рядом не было")
		s.clean()
	end)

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

	------------------------------------------------------------------- морж из файла

	local kit = WalrusKit.full()
	local KIT = { WalrusClips = "return " .. WalrusKit.source(kit) }
	-- Что лежит в Models к началу игры; before — до того, как клиент зашёл.
	local function import(raw: any, body: string): string
		return `local clips = {WalrusKit.source({ bones = raw.bones, parents = raw.parents, rest = raw.rest })}\n{WalrusKit.IMPORT}\nlocal models = game:GetService("ReplicatedStorage").Models\n{body}`
	end
	local BOTH = 'walrus("Walrus").Parent = models\nmaw("Maw").Parent = models'

	local function module(world: any, name: string): any
		for d, m in world.modules do
			if d.name == name then
				return m.value
			end
		end
		error(`нет модуля {name}`)
	end

	-- Каждый кадр записывает, что играет скелет первого игрока.
	local function record(s: any): any
		local out: any = { list = {}, rig = nil }
		local world = s.clients[1].world
		local Rig, HostClips = module(world, "WalrusRig"), module(world, "HostClips")
		local step, choose = Rig.step, HostClips.choose
		local host: any = nil
		HostClips.choose = function(clips: any, scene: any): (any, any)
			host = scene
			return choose(clips, scene)
		end
		Rig.step = function(rig: any, now: number, dt: number)
			step(rig, now, dt)
			out.rig = rig
			local name, time = rig:playing(now)
			local upper, at = rig:handling(now)
			table.insert(out.list, { now = now, act = host.act, start = host.start, finish = host.finish, chore = host.chore, attack = host.attack, why = host.why, depth = host.depth, name = name, time = time, upper = upper, at = at, base = rig.frame.Position })
		end
		return out
	end

	-- Клип на каждое действие. Пустая строка — просто шаг, покой или вода без клипа.
	local WATER = { "", "swim", "wade", "slip_chase" }
	local WANT: { [string]: { string } } = {
		greet = { "greet" },
		walk = { "", "standup" },
		look = { "", "look", "lookR", "standup" },
		search = { "search" },
		stare = { "stare", "nod" },
		take = { "", "standup" },
		putback = { "", "standup" },
		sip = { "sitdown", "sip" },
		yawn = { "yawn" },
		hiccup = { "hiccup" },
		inhale = { "inhale", "sitdown", "standup" },
		sneeze = { "sneeze", "sitdown", "standup" },
		thanks = { "nod", "thanks" },
		rage = { "rage", "standup" },
		swim = { "", "swim", "wade", "slip_chase", "special", "ram", "standup" },
		slam = { "surge", "special" },
		rope = { "surge", "attack" },
		ram = { "ram_ready", "ram" },
		reel = { "reel" },
		gulp = { "gulp" },
		miss = { "miss", "special" },
		idle = { "", "swim", "wade", "slip_chase", "special" },
		stun = { "ram_stun", "rope_cut" },
		grabmiss = { "grab_miss", "wave" },
		farewell = { "farewell" },
	}
	local HITS = { slam = { "special", 1.3 }, rope = { "attack", 0.7 }, ram = { "ram_ready", 1.4 } }

	-- Проверяет запись: на каждое действие свой клип, удар клипа — в миг удара сервера.
	local function judge(list: { any }, hits: { [string]: number }): { [string]: number }
		local seen: { [string]: number } = {}
		local struck: { [number]: boolean } = {}
		for i, f in list do
			local name = f.name or ""
			local want = if f.act == "chore" then { f.chore, "sitdown", "standup" } else WANT[f.act]
			-- под конец действия клип уже уступает шагу
			local over = name == "" and f.finish ~= nil and f.now > f.finish - 0.35
			t.truthy(over or (want and table.find(want, name)), `{f.act} {f.chore or ""} на {f.now - f.start} с: играет «{name}»`)
			seen[name] = (seen[name] or 0) + 1
			if f.upper then
				seen[f.upper] = (seen[f.upper] or 0) + 1
			end
			local a = f.attack
			local before = list[i - 1]
			if a and before and before.now < a.hit and f.now >= a.hit and not struck[a.seq] and before.attack and before.attack.seq == a.seq then
				struck[a.seq] = true
				local clip = HITS[a.kind]
				t.eq(before.name, clip[1])
				-- за кадр до удара клип не дошёл до удара меньше чем на кадр с запасом
				t.near(before.time, clip[2], 0.09, `{a.kind}: секунда клипа перед ударом`)
				hits[a.kind] = (hits[a.kind] or 0) + 1
			end
		end
		return seen
	end

	-- По готовым кадрам: насколько глубоко лапы и морда заходили в ванну (корпус — овал чуть шире тела на сервере)
	-- с какой скоростью самое большее двигался таз, и в каком действии Сердце было и в пасти, и у гостей.
	local function boarded(s: any): () -> (number, number, string?)
		local world = s.clients[1].world
		-- пасть встаёт на место последней: к этому времени кадр готов
		local Maw = module(world, "WalrusMaw")
		local step, worst, fastest = Maw.step, 0, 0
		local before, beforeAt: any, number = nil, 0
		local taken, twice = 0, nil :: string?
		Maw.step = function(maw: any)
			step(maw)
			local rig, w = maw.rig, s.run.w
			local hips = rig:where("Hips").Position
			if before and rig.now > beforeAt then
				fastest = math.max(fastest, (hips - before).Magnitude / (rig.now - beforeAt))
			end
			before, beforeAt = hips, rig.now
			-- Сердце одно: раз его забрали из сундука, в пасти его нет
			taken = if w.items.heart.state == "chest" then 0 else taken + 1
			if taken > 10 and world.services.Workspace.proxy:FindFirstChild("View"):FindFirstChild("Glint") then
				twice = w.host.act
			end
			if not w.host.onRail then
				return
			end
			local tub = world.services.Workspace.proxy:FindFirstChild("Tub"):FindFirstChild("Body").CFrame
			for _, point in { "Hand.L", "Hand.R", "Mouth" } do
				local p = tub:PointToObjectSpace(rig:where(point).Position)
				local a, b = Config.tub.width / 2 + 0.4, Config.tub.length / 2 + 0.4
				local deep = (1 - math.sqrt((p.X / a) ^ 2 + (p.Z / b) ^ 2)) * a
				worst = math.max(worst, deep)
			end
		end
		return function()
			return worst, fastest, twice
		end
	end

	local function quiet(s: any)
		s.till("тихо", 30, function()
			return s.run.w.phase == "quiet" and s.run.w.host.act ~= "greet"
		end)
	end

	local function lines(s: any, text: string): number
		local n = 0
		for _, line in s.e.log do
			if line.world ~= "server" and line.kind == "warn" and line.text:find(text, 1, true) then
				n += 1
			end
		end
		return n
	end

	t.test("the owner's walrus: right height, right way round, on the floor, every act of a full visit has its clip on time", function()
		local s = stage({ players = 2, models = import(kit, BOTH), clips = KIT })
		local tape = record(s)
		local inTub = boarded(s)
		s.e:run(0.2)
		local body = Instances.find(s.folder("Host"), "Body", true)
		t.truthy(body, "морж из файла не взят")
		t.near(body.proxy.Size.Y, 13, 0.01)
		quiet(s)
		local h = s.run.w.host
		s.till("стоит за делом", 60, function()
			return h.act == "chore" and s.e:serverTime() > h.start + 2 and h.seat == 0
		end)
		local fx, fz = Geo.forward(h.yaw)
		local face = tape.rig.frame.LookVector * -1
		t.truthy(face.X * fx + face.Z * fz > 0.9, `лицом не туда: {face.X * fx + face.Z * fz}`)
		t.near(tape.rig.frame.Position.Y, 0, 0.3)
		t.near(tape.rig.frame.Position.X, h.x, 0.3)
		t.eq(
			made(s.clients[1].world, function()
				visit(t, s)
			end),
			0,
			"посреди захода появились новые тела"
		)
		s.clean()
		local hits: { [string]: number } = {}
		local seen = judge(tape.list, hits)
		for _, name in { "greet", "sitdown", "sip", "yawn", "inhale", "sneeze", "rage", "reel", "swim" } do
			t.truthy(seen[name], "ни разу не сыграл " .. name)
		end
		t.truthy(hits.rope, "канат не бросал")
		local tub, _, twice = inTub()
		t.truthy(tub < 0.15, `лапы в ванне на {tub}`)
		t.eq(twice, nil, "Сердце и в пасти, и у гостей")
	end)

	t.test("he reaches out only when he takes a thing back himself, not when the guests steal", function()
		local s = stage({ players = 2, models = import(kit, BOTH), clips = KIT })
		local tape = record(s)
		quiet(s)
		s.run.w.list[1].safe = s.run.w.now + 1000
		local spoon = s.run.w.items.spoon
		s.put(1, spoon.x, spoon.y, spoon.z)
		local from = #tape.list
		t.truthy(s.press(1, "take", "spoon"), "взял ложку")
		s.e:run(1.5)
		for i = from, #tape.list do
			t.truthy(tape.list[i].upper ~= "take", `гость взял ложку, а морж тянется за ней на {tape.list[i].now}`)
		end
		s.clean()
	end)

	t.test("the walrus may come late, be replaced or taken away, a stranger is refused in one line", function()
		-- всё по команде: проверка меняет число Step, сервер кладёт следующую модель
		local s = stage({
			clips = KIT,
			models = import(
				kit,
				[[
				local step = Instance.new("IntValue")
				step.Name, step.Parent = "Step", models
				step:GetPropertyChangedSignal("Value"):Connect(function()
					local n = step.Value
					if n == 1 then
						local w = walrus("Walrus")
						w.Parent = models
						task.wait(0.1)
						maw("Maw").Parent = models
					elseif n == 2 then
						models.Walrus:Destroy()
						walrus("Walrus").Parent = models
					elseif n == 3 then
						models.Walrus:Destroy()
					elseif n == 4 then
						walrus("Walrus", 0.4).Parent = models
					elseif n == 5 then
						models.Walrus:Destroy()
						models.Maw:Destroy()
						walrus("Walrus").Parent = models
					end
				end)
			]]
			),
		})
		local tape = record(s)
		local function step(n: number)
			Instances.find(Instances.find(s.e.server.services.ReplicatedStorage, "Models", false), "Step", false).proxy.Value = n
			s.e:run(1.2)
		end
		local function bodies(): (number, boolean)
			local hosts, mesh = 0, false
			for _, d in s.folder().children do
				if d.name == "Host" then
					hosts += 1
					mesh = mesh or Instances.find(d, "Body", true) ~= nil
				end
			end
			return hosts, mesh
		end
		local function expect(count: number, file: boolean, text: string)
			local hosts, mesh = bodies()
			t.eq({ hosts, mesh }, { count, file }, text)
		end
		quiet(s)
		expect(1, false, "пока модели нет — заглушка")
		step(1)
		expect(1, true, "пришла поздно")
		t.truthy(tape.rig, "скелет не ожил")
		s.clean()
		local before = tape.rig
		step(2)
		expect(1, true, "заменили")
		t.truthy(tape.rig ~= before, "остался старый скелет")
		s.clean()
		step(3)
		expect(1, false, "убрали — снова заглушка")
		s.clean()
		step(4)
		expect(1, false, "чужая модель")
		t.eq(lines(s, "[Морж]"), 1)
		t.eq(lines(s, "другая модель"), 1)
		step(5)
		expect(1, true, "без пасти играет")
		t.eq(lines(s, "[Морж]"), 2)
		t.eq(lines(s, "нет Maw"), 1)
		for _, x in s.e.errors do
			error(x.message)
		end
	end)

	t.test("a model without its clips gives one line and the drawn walrus", function()
		local s = stage({ models = import(kit, 'task.wait(3)\n' .. BOTH) })
		s.e:run(4)
		t.eq(lines(s, "[Морж]"), 1)
		t.eq(lines(s, "WalrusClips"), 1)
		t.truthy(not Instances.find(s.folder("Host"), "Body", true), "взял модель без движений")
		t.eq(#s.e.errors, 0)
	end)

	t.test("buttons follow the run, one is sewn back once, belly and back light up, the owner's spoon is taken", function()
		local s = stage({ models = import(kit, BOTH .. [[

			local spoon = Instance.new("Part")
			spoon.Name, spoon.Size, spoon.Anchored = "spoon", Vector3.new(1, 9, 1), true
			spoon.Parent = models
		]]), clips = KIT })
		local tape = record(s)
		quiet(s)
		t.truthy(Instances.find(s.folder("Items"), "spoon", true), "ложка из файла не взята")
		local w = s.run.w
		local folder = Instances.find(s.folder("Host"), "Maw", true)
		local function shown(): number
			local n = 0
			for i = 1, 3 do
				n += if Instances.find(folder, "Button" .. i, false).proxy.Transparency == 0 then 1 else 0
			end
			return n
		end
		local Burst = module(s.clients[1].world, "Burst")
		local spray, bits = Burst.spray, {}
		Burst.spray = function(kind: string, ...: any)
			bits[kind] = (bits[kind] or 0) + 1
			return spray(kind, ...)
		end
		t.eq(shown(), w.buttons)
		w.buttonsMax = 3
		for _, n in { 3, 2, 1 } do
			w.buttons = n
			s.e:run(0.4)
			t.eq(shown(), n)
		end
		t.eq(bits.button, 2, "две отлетели")
		local sparks = bits.spark
		w.buttons = 2
		table.insert(w.events, { k = "served", at = s.e:serverTime(), id = 1, favour = "anchor", button = true })
		s.e:run(1)
		t.eq(shown(), 2)
		t.eq(bits.button, 2)
		t.eq(bits.spark, sparks + 1, "пришита один раз")
		local function light(name: string): number
			return Instances.find(s.folder("Host"), name, true).proxy.Brightness
		end
		t.eq(light("Glow"), 0)
		w.heartFull = false
		w.items.heart.state = "hold"
		s.e:run(0.4)
		local host = s.run:snapshot().host
		t.truthy(not host.belly or light("Glow") > 0.5, "живот не светится")
		w.loudReason = "gong"
		s.till("громко", 10, function()
			return w.phase == "loud"
		end)
		s.e:run(3)
		t.truthy(light("Wave") > 1, "волна на спине не горит")
		t.truthy(tape.rig, "скелет")
		s.clean()
	end)

	t.test("in deep water his head and shoulders stay above it, in shallow water nothing sinks into the floor", function()
		local s = stage({ models = import(kit, BOTH), clips = KIT })
		local tape = record(s)
		quiet(s)
		local w = s.run.w
		w.loudReason = "gong"
		s.till("громко", 10, function()
			return w.phase == "loud"
		end)
		local modes: { [string]: number } = {}
		s.e:run(Config.loud.water[#Config.loud.water][1] + 10, function()
			local rig, last = tape.rig, tape.list[#tape.list]
			local base = rig.frame.Position
			local level = Water.at(w.water, last.now, base.X, base.Z)
			local head = rig:where("Head").Position.Y
			if last.name == "swim" then
				t.truthy(head > level + 2.5, `голова под водой: {head}, вода {level}`)
				t.truthy(math.abs(base.Y - (level - 4)) < 2, `основание {base.Y} при воде {level}`)
			elseif last.name == nil or last.name == "wade" then
				t.truthy(base.Y > -0.2, "ступни в полу")
			end
			modes[last.name or "шаг"] = (modes[last.name or "шаг"] or 0) + 1
			return nil
		end)
		t.truthy(modes.swim and modes.swim > 100, "не поплыл")
		s.clean()
	end)

	local raw = WalrusKit.real()
	if not raw then
		print("View: roblox/local не собран, заход с настоящими движениями пропущен")
		return
	end
	t.test("the real clips play through a full visit: boots clear the chair, things stay in his paws, nothing jumps", function()
		local clips: { [string]: string } = {}
		for i = 1, 9 do
			local name = if i == 1 then "WalrusClips" else "WalrusClips" .. i
			if fs.isFile(ROOT .. `local/{name}.luau`) then
				clips[name] = fs.readFile(ROOT .. `local/{name}.luau`)
			end
		end
		local s = stage({ players = 2, models = import(raw, BOTH), clips = clips })
		local tape = record(s)
		local inTub = boarded(s)
		local chair: any = nil
		for _, b in Layout.furniture do
			if math.abs(b.x - Layout.spots.hostChair.x) < 4 and math.abs(b.z - Layout.spots.hostChair.z) < 4 and b.y1 < 6 then
				chair = b
			end
		end
		t.truthy(chair, "кресла нет в плане")
		-- что в лапах: показанные вещи и где они
		local used: { [string]: number } = {}
		local HostProps = module(s.clients[1].world, "HostProps")
		local show = HostProps.show
		HostProps.show = function(props: any, now: any)
			local rig = tape.rig
			for name, at in now do
				used[name] = (used[name] or 0) + 1
				local palm = math.min((at.Position - rig:where("Hand.R").Position).Magnitude, (at.Position - rig:where("Hand.L").Position).Magnitude)
				t.truthy(palm < 2.6, `{name} не в лапе: {palm}`)
			end
			if now.key then
				t.truthy(now.key.LookVector:Dot(rig.frame.LookVector * -1) > 0.95, "ключ смотрит мимо часов")
			end
			show(props, now)
		end
		local deepest = 0
		local Rig = module(s.clients[1].world, "WalrusRig")
		local step = Rig.step
		Rig.step = function(rig: any, now: number, dt: number)
			step(rig, now, dt)
			local last = tape.list[#tape.list]
			local seated = last.name == "sitdown" or last.name == "standup" or last.name == "sip" or last.name == "accordion"
			for _, bone in { "Toe.L", "Toe.R", "Foot.L", "Foot.R" } do
				local p = rig:where(bone).Position
				if seated and p.Y < chair.y1 and math.abs(p.Z - chair.z) < chair.sz / 2 then
					deepest = math.max(deepest, p.X - (chair.x - chair.sx / 2))
				end
			end
		end
		local seenChores: { [string]: boolean } = {}
		s.till("все дела по разу", 200, function()
			local h = s.run.w.host
			if h.act == "chore" then
				seenChores[h.chore] = true
			end
			local n = 0
			for _ in seenChores do
				n += 1
			end
			return n >= 6
		end)
		s.e:run(5) -- последнее дело только началось
		visit(t, s)
		s.clean()
		local hits: { [string]: number } = {}
		judge(tape.list, hits)
		local tub, fastest, twice = inTub()
		print(string.format("View: настоящие клипы: %d кадров, ботинок в кресле на %.2f, таз не быстрее %.0f стадов/с, лапы в ванне на %.2f", #tape.list, deepest, fastest, tub))
		t.truthy(deepest < 0.6, `ботинки в кресле на {deepest}`)
		t.truthy(tub < 0.15, `лапы в ванне на {tub}`)
		t.eq(twice, nil, "Сердце и в пасти, и у гостей")
		t.truthy(fastest < 95, `тело скачет: {fastest}`)
		for _, name in { "cup", "teapot", "ladle", "key", "accordionL", "blanket", "loop" } do
			t.truthy(used[name], `{name} ни разу не был в лапах`)
		end
	end)
end
