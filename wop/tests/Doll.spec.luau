--!strict
-- Кукла (rig/Doll): боец из частей Roblox собирается при любом наборе частей, стоит на полу, лицо спереди головы, вес в пределах.
local Rigs = require("./Rigs") :: any
local Doll = Rigs.load("src/shared/rig/Doll")
local Rig = Rigs.load("src/shared/Rig")
local Kit = Rigs.load("src/shared/data/Kit")
local Anim = Rigs.load("src/client/Anim")
local Face = Rigs.load("src/client/Face")
local Passport = Rigs.load("src/shared/core/Passport")
local V = Rigs.roblox.Vector3.new

local function at(x: number, y: number, z: number, a: number, b: number, c: number): any
	return { at = V(x, y, z), size = V(a, b, c) }
end
-- мерки настоящих ответов: перёд в -Z, левая рука на -X
local SETS: { [string]: { [string]: any } } = {
	person = { head = at(0, 0.53, 0, 0.75, 0.86, 0.74), body = at(0, -0.28, 0, 0.52, 0.91, 0.53), armL = at(-0.27, -0.05, 0, 0.32, 0.47, 0.33), foreL = at(-0.35, -0.32, 0, 0.18, 0.27, 0.27), armR = at(0.27, -0.05, 0, 0.32, 0.47, 0.33), foreR = at(0.35, -0.32, 0, 0.18, 0.27, 0.27), legL = at(-0.12, -0.8, 0, 0.17, 0.33, 0.23), legR = at(0.12, -0.8, 0, 0.17, 0.33, 0.23) },
	beast = { head = at(0, 0.42, -0.47, 0.79, 0.81, 0.98), body = at(0, -0.08, 0.15, 0.68, 0.69, 1.3), legFL = at(-0.2, -0.5, -0.3, 0.22, 0.72, 0.31), legFR = at(0.2, -0.5, -0.3, 0.22, 0.72, 0.31), legBL = at(-0.2, -0.5, 0.6, 0.22, 0.72, 0.31), legBR = at(0.2, -0.5, 0.6, 0.22, 0.72, 0.31), tail = at(0, -0.18, 0.92, 0.2, 0.3, 0.5) },
	winged = { head = at(0, 0.45, -0.48, 0.51, 0.53, 0.52), body = at(0, -0.13, -0.34, 0.51, 0.85, 0.52), wingL = at(-0.51, 0.21, -0.34, 0.89, 0.64, 0.32), wingR = at(0.51, 0.21, -0.34, 0.89, 0.64, 0.32), legL = at(-0.27, -0.3, -0.34, 0.4, 0.75, 0.33), legR = at(0.27, -0.3, -0.34, 0.4, 0.75, 0.33), tail = at(0, -0.39, 0.23, 0.35, 0.41, 1.04) },
	car = { body = at(0, 0, 0, 1, 0.6, 1.9), wheelFL = at(-0.5, -0.3, -0.6, 0.2, 0.4, 0.4), wheelFR = at(0.5, -0.3, -0.6, 0.2, 0.4, 0.4), wheelBL = at(-0.5, -0.3, 0.6, 0.2, 0.4, 0.4), wheelBR = at(0.5, -0.3, 0.6, 0.2, 0.4, 0.4) },
	thing = { body = at(0, 0, 0, 1.05, 1.92, 1.07) },
}
local n = 0
local function make(parts: any, kind: string, way: string, face: string, more: { [string]: any }?): any
	n += 1
	local key = "d" .. n
	Doll.seats[key] = Doll.measure(parts, kind, way, face)
	local f: any = { id = "рыцар", plan = "biped", kit = { "sword", "crown" }, colors = { "#d9573f", "#fff1da", "#2b2b33" }, name = "проба", scale = 1, dream = key, way = way, face = face, trick = "smash" }
	for k, v in more or {} do
		f[k] = v
	end
	return Rig.build(f)
end
local function low(R: any, F: { any }, node: string): number -- нижний угол деталей узла
	local y = math.huge
	for _, q in R.pieces do
		if R.nodes[q.node].name == node and q.dream then
			local cf = F[q.node] * q.cf
			for _, x in { -0.5, 0.5 } do
				for _, z in { -0.5, 0.5 } do
					y = math.min(y, (cf * V(q.size.X * x, -q.size.Y / 2, q.size.Z * z)).Y)
				end
			end
		end
	end
	return y
end

return function(t)
	t.test("любой вид собирается, даже когда части не дошли", function()
		for kind, set in SETS do
			local whole = make(set, kind, "goof", "cheeky")
			t.truthy(whole.doll.kind == kind and whole.height > 1 and whole.height < 3.6, `{kind}: {whole.height}`)
			for lost in set do
				if lost ~= "body" then
					local parts = table.clone(set)
					parts[lost] = nil
					local R = make(parts, kind, "goof", "cheeky")
					for i, cf in Rig.pose(R, Anim.sample(R.family, "jab", 0.2)) do
						t.truthy(cf.Position.Magnitude < 20 and cf.X == cf.X, `{kind} без {lost}: {R.nodes[i].name}`)
					end
				end
			end
			for _, m in { "top", "face", "earL", "earR", "back", "chest", "waist", "tail", "body", "neck" } do
				t.truthy(whole.mounts[m], `{kind}: нет точки {m}`)
			end
		end
		t.eq(Doll.measure({ head = SETS.person.head }, "person"), nil)
	end)

	t.test("части стоят так, как слеплены: голова над телом, руки по бокам, лицо спереди", function()
		local R = make(SETS.person, "person", "hero", "hero")
		local F = Rig.pose(R, {})
		local function p(name: string): Vector3
			return F[R.index[name]].Position
		end
		t.truthy(p("head").Y > p("armR").Y and p("armR").Y > p("handR").Y and p("handR").Y > 0.3, "голова, плечо, кулак")
		t.truthy(p("armR").X > 0.2 and p("armL").X < -0.2 and p("legR").X > 0 and p("legL").X < 0, "стороны")
		t.truthy(p("eyeR").Z > p("head").Z + 0.3 and p("eyeR").X > 0 and p("mouth").Y < p("eyeR").Y and p("mouth").Y > p("armR").Y, "лицо")
		-- левая рука модели (-X при лице в -Z) — наша правая
		for _, q in R.pieces do
			if q.part == "armL" then
				t.eq(R.nodes[q.node].name, "armR")
			end
		end
	end)

	t.test("стопа на полу в покое и под ударом, в шаге не уходит под пол", function()
		for _, kind in { "person", "beast", "winged" } do
			for _, clip in { "idle", "walk", "jab", "tell_guard" } do
				local R = make(SETS[kind], kind, "brute", "rage")
				for i = 0, 8 do
					local F = Rig.pose(R, Anim.sample(R.family, clip, i / 10))
					local floor = math.huge
					for _, leg in R.legs do
						local y = low(R, F, R.nodes[leg.hip].name)
						floor = math.min(floor, y)
						t.truthy(y > -0.09, `{kind} {clip} {i}: стопа под полом {y}`)
					end
					t.truthy(floor < 0.16, `{kind} {clip} {i}: висит над полом {floor}`)
				end
			end
		end
	end)

	t.test("двенадцать лиц: свои детали, моргание и четыре рта; own — без лица", function()
		for _, name in Passport.FACES do
			local R = make(SETS.person, "person", "guard", name)
			if name == "own" then
				t.eq(R.index.eyeR, nil)
				continue
			end
			local open, shut = 0, 0
			for _, q in R.pieces do
				open += if q.tag == "open" then 1 else 0
				shut += if q.tag == "shut" then 1 else 0
				t.truthy(q.dream or Kit[q.part], `{name}: нет {q.part}`)
			end
			t.truthy(open >= 2 and shut >= 2, `{name}: глаза {open}/{shut}`)
			if name ~= "mask" then
				for _, m in { "calm", "hit", "win", "fear" } do
					t.truthy(R.mouths[m], `{name}: рот {m}`)
				end
			end
			t.eq(Face.mouth(R, Anim.face(R.mood)), "calm")
			t.eq(Face.mouth(R, Anim.face("hurt")), "hit")
			t.eq(Face.mouth(R, Anim.face("happy")), "win")
			t.eq(Face.mouth(R, Anim.face("shout")), "hit")
			t.eq(Face.mouth(R, Anim.face("scared")), "fear")
			t.eq(Face.shut(R, Anim.face("dead")), true)
			t.eq(Face.shut(R, Anim.face("calm")), false)
		end
	end)

	t.test("предмету руки, ноги и украшение находятся для любой повадки", function()
		for _, way in Passport.WAYS do
			for _, key in { "d1", "d2", "d3", "d4", "d5", "d6" } do
				local x = Doll.parts(way, key)
				t.truthy(Kit[`s_{x[1]}_hand`] or Kit[`s_{x[1]}_hand_own`] or Kit[`s_{x[1]}_hand_2`], `{way}: рука {x[1]}`)
				t.truthy(Kit[`s_{x[2]}_foot`] or Kit[`s_{x[2]}_foot_own`] or Kit[`s_{x[2]}_foot_2`], `{way}: нога {x[2]}`)
				t.truthy(Kit[`s_{x[3]}`] or Kit[`s_{x[3]}_own`] or Kit[`s_{x[3]}_2`], `{way}: украшение {x[3]}`)
			end
			local R = make(SETS.thing, "thing", way, "hero")
			local tris = 0
			for _, q in R.pieces do
				tris += if q.dream then 0 else Kit[q.part].tris
			end
			t.truthy(tris < 5000, `{way}: {tris} треугольников без тела`)
			t.truthy(#R.pieces <= 60, `{way}: {#R.pieces} деталей`)
		end
	end)

	t.test("предмет: рукава тёмные, кисти светлые, обувь яркая; названный цвет — на руках и ногах", function()
		local function tone(R: any, part: string): any
			for _, q in R.pieces do
				if q.part == part then
					return q.color
				end
			end
			return nil
		end
		for _, colors in { { "#e3c27a", "#5aa838", "#2b2b33" }, { "#ffffff", "#dddddd", "#2b2b33" }, { "#2a2020", "#3a2a2a", "#111111" } } do
			local R = make(SETS.thing, "thing", "guard", "grim", { colors = colors })
			local arm, hand = tone(R, "s_brawn_arm") or tone(R, "s_robo_fore"), tone(R, "s_brawn_hand_2") or tone(R, "s_robo_hand_2")
			local _, s, v = tone(R, "s_boots_foot_2"):ToHSV()
			local _, _, dark = arm:ToHSV()
			local _, _, pale = hand:ToHSV()
			t.truthy(dark < 0.3 and pale > 0.9 and s > 0.5 and v > 0.6, `{colors[1]}: {dark} {pale} {s} {v}`)
		end
		local R = make(SETS.thing, "thing", "guard", "grim", { colors = { "#3f6fd0", "#ffffff", "#2b2b33" }, painted = true })
		t.eq(tone(R, "s_boots_leg"):ToHex():lower(), "3f6fd0")
	end)

	t.test("рост из паспорта; вещи словаря кукле не достаются", function()
		t.near(make(SETS.person, "person", "brute", "rage", { size = "huge" }).scale, 1.3, 0.001)
		t.near(make(SETS.person, "person", "brute", "rage", { size = "huge", scale = 1.4 }).scale, 1.4, 0.001)
		for _, q in make(SETS.person, "person", "brute", "rage").pieces do
			t.truthy(q.dream or q.part:sub(1, 2) == "f_", q.part)
		end
	end)

	-- поддельный движок для Puppet: лучи отвечают через shine, task — через tick
	local made, waiting, shine = {}, {}, function(_: any, _: any, _: any): any
		return nil
	end
	local function instance(class: string): any
		local data: any, kids, self = { ClassName = class, Name = "" }, {}, nil :: any
		local api: any = {
			IsA = function(_, c) return c == class or c == "BasePart" and (class == "Part" or class == "MeshPart") end,
			IsDescendantOf = function() return false end,
			FindFirstChild = function(_, name) return kids[name] end,
			WaitForChild = function(_, name) return kids[name] end,
			GetChildren = function()
				local out = {}
				for _, x in kids do
					table.insert(out, x)
				end
				return out
			end,
			GetAttribute = function(_, k) return if k == "kind" then "person" else nil end,
			Destroy = function() data.Dead, data.Parent = true, nil end,
			Clone = function()
				local x = instance(class)
				x.Name, x.Size, x.Position, x.TextureID = data.Name, data.Size, data.Position, data.TextureID
				x.Origin = data.Name
				table.insert(made, x)
				return x
			end,
		}
		self = setmetatable({}, { __index = function(_, k)
			return if api[k] then api[k] else data[k]
		end, __newindex = function(_, k, v)
			data[k] = v
		end })
		data.kids = kids
		return self
	end
	local world, storage, dreams, model = instance("Workspace"), instance("ReplicatedStorage"), instance("Folder"), instance("Model")
	world.Raycast = function(_, from, way, only) return shine(from, way, only.FilterDescendantsInstances[1]) end
	world.BulkMoveTo = function() end
	storage.kids.Dreams = dreams
	dreams.kids.live = model
	for name, p in SETS.person do
		local x = instance("MeshPart")
		x.Name, x.Size, x.Position, x.TextureID = name, p.size, p.at, "texture"
		model.kids[name] = x
	end
	Rigs.extra.Instance = { new = instance }
	Rigs.extra.task = {
		spawn = function(f) table.insert(waiting, coroutine.create(f)) end,
		wait = function(s) return coroutine.yield(s) end,
	}
	Rigs.extra.RaycastParams = { new = function() return {} end }
	Rigs.extra.game = { GetService = function(_, name)
		return if name == "Workspace" then world elseif name == "ReplicatedStorage" then storage else instance(name)
	end }
	local Puppet = Rigs.load("src/client/Puppet")
	local CF = Rigs.roblox.CFrame
	local function tick(): number -- один проход отложенного; назад — сколько просили ждать
		local list, asked = waiting, 0
		waiting = {}
		for _, co in list do
			local ok, s = coroutine.resume(co, 0.4)
			assert(ok, s)
			if coroutine.status(co) ~= "dead" then
				asked = s
				table.insert(waiting, co)
			end
		end
		return asked
	end

	t.test("на экране: тело из Dreams, моргание, подмена на ходу, запасное тело без модели", function()
		local f: any = { id = "рыцар", plan = "biped", kit = {}, colors = { "#d9573f", "#fff1da", "#2b2b33" }, name = "проба", scale = 1, way = "brute", face = "rage", dream = "late" }
		local P = Puppet.new(f, 1.8, instance("Folder"))
		t.eq(P.rig.doll, nil, "модели нет — тело запасное")
		Puppet.play(P, "slam")
		for _ = 1, 10 do
			Puppet.step(P, CF.new(0, 0, 3), 1 / 60)
		end
		local old, was = P.parts, P.act.t
		local new = table.clone(f)
		new.dream = "live"
		t.eq(Puppet.swap(P, new), true)
		t.eq(P.rig.doll.kind, "person")
		t.truthy(P.act and P.act.clip == "slam" and P.act.t > 0 and math.abs(P.act.t - was) < 0.4, "удар продолжается")
		for _, p in old do
			t.truthy(p.Dead, "старая деталь осталась")
		end
		local textured = 0
		for i, q in P.rig.pieces do
			textured += if P.parts[i].TextureID == "texture" then 1 else 0
			t.truthy(P.parts[i].CFrame and not P.parts[i].Dead, q.part)
		end
		t.eq(textured, 8)
		local seen = { [true] = 0, [false] = 0 } :: any
		for _ = 1, 600 do
			Puppet.step(P, CF.new(0, 0, 3), 1 / 60)
			local open, shut = 0, 0
			for i, q in P.rig.pieces do
				if P.parts[i].Transparency < 1 then
					open += if q.tag == "open" then 1 else 0
					shut += if q.tag == "shut" then 1 else 0
				end
			end
			t.truthy((open == 0) ~= (shut == 0), `глаза {open}/{shut}`)
			seen[shut > 0] += 1
		end
		t.truthy(seen[true] > 5 and seen[false] > 400, `моргание {seen[true]} из 600`)
		Puppet.hide("live")
		t.eq(P.rig.doll, nil, "пожаловались — тело запасное сразу")
		t.eq(Puppet.new(new, 1.8, instance("Folder")).rig.doll, nil, "и больше модель не берём")
		new.dream, dreams.kids.other = "other", model
		t.eq(Puppet.new(new, 1.8, instance("Folder")).rig.doll.kind, "person")
		dreams.kids.other = nil
		t.eq(Puppet.new(new, 1.8, instance("Folder")).rig.doll, nil, "модель убрали — тело запасное")
		Puppet.destroy(P)
		t.eq(Puppet.swap(P, f), false)
	end)

	t.test("сетка опоздала: посадка черновая, потом тело один раз пересаживается на поверхность, детали те же", function()
		local Lite = Rigs.load("src/client/Fight/Lite")
		dreams.kids.other = nil
		dreams.kids.slow = model
		local ready, rays = false, 0
		local K = 0.35 -- настоящая форма заметно меньше своей коробки
		shine = function(from, way, p)
			rays += 1
			if not ready then
				return nil
			end
			local r = p.Size * K
			local o, d = (from - p.Position) / r, way / r
			local a, b, c = d:Dot(d), o:Dot(d), o:Dot(o) - 1
			local q = b * b - a * c
			local s = if q < 0 then -1 else (-b - math.sqrt(q)) / a
			return if s >= 0 and s <= 1 then { Position = from + way * s, Normal = ((o + d * s) / r).Unit } else nil
		end
		local function off(): number -- 1 — глаз ровно на поверхности головы
			local S = Doll.seats.slow
			return ((S.face.eyes[1].at - S.parts.head.at) / (S.parts.head.size * K)).Magnitude
		end
		while #waiting > 0 do -- прошлая проверка тоже ждала сеток
			tick()
		end
		table.clear(made)
		local f: any = { id = "рыцар", plan = "biped", kit = {}, colors = { "#d9573f", "#fff1da", "#2b2b33" }, name = "проба", scale = 1, way = "brute", face = "rage", dream = "slow" }
		local folder = instance("Folder")
		local P, small, still = Puppet.new(f, 1.8, folder), Puppet.new(f, 1.8, folder), Puppet.new(f, 1, folder)
		Lite.cut(small, 14)
		Puppet.play(P, "slam")
		for _ = 1, 10 do
			Puppet.step(P, CF.new(0, 0, 3), 1 / 60)
		end
		Puppet.step(small, CF.new(0, 0, 3), 1 / 60)
		Puppet.step(still, CF.new(), 0)
		local before = off()
		t.truthy(before > 1.3, `черновая уже на месте: {before}`)
		local function eye(X: any): any
			for i, q in X.rig.pieces do
				if q.tag == "open" then
					return X.parts[i].CFrame.Position - X.at0.Position
				end
			end
			return nil
		end
		local parts, few, time, seat, was, wasStill = P.parts, #small.parts, P.act.t, Doll.seats.slow, eye(P), eye(still)
		for _ = 1, 4 do
			tick()
		end
		t.eq(Doll.seats.slow, seat, "без сеток посадка не меняется")
		t.eq(P.parts, parts)
		ready = true
		tick()
		t.truthy(math.abs(off() - 1) < 0.2, `глаз от поверхности: {off()}`)
		t.truthy((eye(P) - was).Magnitude > 0.05 and (eye(still) - wasStill).Magnitude > 0.03, "лицо на экране сдвинулось, и у стоячего тоже")
		t.eq(#P.parts, #parts)
		for i, p in parts do
			t.truthy(P.parts[i] == p and not p.Dead, "деталь сменилась")
			t.eq(p.Name, P.rig.pieces[i].part)
		end
		t.eq(#small.parts, few, "у облегчённого убранное не вернулось")
		t.truthy(P.act.clip == "slam" and P.act.t == time, "клип идёт дальше")
		local after = Doll.seats.slow
		tick()
		tick()
		t.eq(#waiting, 0, "больше не примеряем")
		t.eq(Doll.seats.slow, after)
		local clones = 0
		for _, p in made do
			clones += if p.Parent == world then 1 else 0
		end
		t.eq(clones, 0, "копии для лучей убраны")

		-- две модели ждут разом: за кадр светим только в одну
		ready, dreams.kids.one, dreams.kids.two = false, model, model
		local pair = {}
		for i, key in { "one", "two" } do
			local g = table.clone(f)
			g.dream = key
			pair[i] = Puppet.new(g, 1.8, folder)
		end
		rays = 0
		tick()
		tick()
		for _ = 1, 6 do
			rays = 0
			tick()
			t.eq(rays, 8 * 15)
		end
		for _, X in pair do
			Puppet.destroy(X)
		end
		while #waiting > 0 do
			tick()
		end
		rays = 0

		-- сеток нет совсем: двадцать раз и хватит; новый боец с той же моделью — новая попытка
		ready, dreams.kids.never = false, model
		f = table.clone(f)
		f.dream = "never"
		local N = Puppet.new(f, 1.8, folder)
		local times = 0
		while #waiting > 0 and times < 50 do
			rays = 0
			tick()
			times += if rays > 0 then 1 else 0
		end
		t.eq(times, 19, "вместе с первым — двадцать")
		Puppet.new(f, 1.8, folder)
		t.eq(#waiting, 1)
		Puppet.hide("never")
		tick()
		tick()
		t.truthy(#waiting == 0 and N.rig.doll == nil, "спрятали — примерка кончилась")
	end)
end
