--!strict
-- Движения моржа: распаковка, время удара, шаг, оси импорта. С настоящими клипами — сверка с тем, что посчитал Blender.
local ClipMath = require("../src/shared/core/ClipMath")
local WalrusKit = require("./WalrusKit")

local rad = math.rad

-- Поддельный импорт: те же кости, но у каждой свои повёрнутые оси, а вся модель повёрнута, увеличена и сдвинута.
-- Кости стоят как в Roblox: мир = мир родителя · CFrame · Transform. Возвращает функцию «поза → места костей в мире».
local function import(set: ClipMath.Set, axes: string, scale: number): any
	local mul, turn = ClipMath.mul, ClipMath.turn
	local ax, ay, az, aw = ClipMath.euler(0, math.pi, 0)
	if axes == "random" then
		ax, ay, az, aw = ClipMath.euler(0.7, -2.1, 0.4)
	end
	local seed = 7
	local function rnd(): number
		seed = seed * 48271 % 2147483647
		return seed / 2147483647 * 2 - 1
	end
	local own: { any }, cq: { any }, cp: { any }, restQ: { any }, restP: { any } = {}, {}, {}, {}, {}
	for b = 1, set.count do
		if axes == "kept" then
			own[b] = { 0, 0, 0, 1 }
		elseif axes == "turned" then
			own[b] = { ClipMath.euler(0, math.pi, 0) } -- перёд по −z у каждой кости
		else
			own[b] = { ClipMath.euler(rnd() * 3, rnd() * 3, rnd() * 3) }
		end
		local o, p = own[b], set.parents[b]
		local u = own[p] or { 0, 0, 0, 1 }
		cq[b] = { mul(-u[1], -u[2], -u[3], u[4], o[1], o[2], o[3], o[4]) }
		local i = b * 3 - 2
		cp[b] = { turn(-u[1], -u[2], -u[3], u[4], set.rest[i] * scale, set.rest[i + 1] * scale, set.rest[i + 2] * scale) }
		if p == 0 then
			restQ[b] = { mul(ax, ay, az, aw, o[1], o[2], o[3], o[4]) }
			local x, y, z = turn(ax, ay, az, aw, cp[b][1], cp[b][2], cp[b][3])
			restP[b] = { x + 5, y - 3, z + 11 }
		else
			local r, s = restQ[p], restP[p]
			restQ[b] = { mul(r[1], r[2], r[3], r[4], cq[b][1], cq[b][2], cq[b][3], cq[b][4]) }
			local x, y, z = turn(r[1], r[2], r[3], r[4], cp[b][1], cp[b][2], cp[b][3])
			restP[b] = { s[1] + x, s[2] + y, s[3] + z }
		end
	end
	local home: any = { restQ = restQ, restP = restP }
	function home.pose(transforms: { { number } }): { { number } }
		local wq: { any }, wp: { any } = {}, {}
		for b = 1, set.count do
			local p, x = set.parents[b], transforms[b]
			local r = if p == 0 then { ax, ay, az, aw } else wq[p]
			local s = if p == 0 then { 5, -3, 11 } else wp[p]
			local c, q = cp[b], cq[b]
			local dx, dy, dz = turn(q[1], q[2], q[3], q[4], x[1], x[2], x[3])
			dx, dy, dz = turn(r[1], r[2], r[3], r[4], c[1] + dx, c[2] + dy, c[3] + dz)
			wp[b] = { s[1] + dx, s[2] + dy, s[3] + dz }
			local mx, my, mz, mw = mul(q[1], q[2], q[3], q[4], x[4], x[5], x[6], x[7])
			wq[b] = { mul(r[1], r[2], r[3], r[4], mx, my, mz, mw) }
		end
		return wp
	end
	return home
end

local function restPlaces(set: ClipMath.Set): { number }
	local pose, out = ClipMath.pose(set.count), ClipMath.pose(set.count)
	ClipMath.fk(set, pose, out)
	return out.t
end

-- То, что делает WalrusRig: понять оси по местам покоя, записать Transform, посмотреть, где кости.
local function through(set: ClipMath.Set, home: any, pose: ClipMath.Pose, fit: ClipMath.Fit): { { number } }
	local q = fit.q
	local out = {}
	for b = 1, set.count do
		local r = home.restQ[b]
		local ox, oy, oz, ow = ClipMath.mul(-q[1], -q[2], -q[3], q[4], r[1], r[2], r[3], r[4])
		local o, i = b * 4 - 3, b * 3 - 2
		out[b] = { ClipMath.convert(ox, oy, oz, ow, fit.scale, pose.q[o], pose.q[o + 1], pose.q[o + 2], pose.q[o + 3], pose.t[i], pose.t[i + 1], pose.t[i + 2]) }
	end
	return home.pose(out)
end

local function flat(list: { { number } }): { number }
	local out = {}
	for _, p in list do
		for c = 1, 3 do
			table.insert(out, p[c])
		end
	end
	return out
end

return function(t: any)
	local set = ClipMath.load(WalrusKit.raw())

	t.test("clip: base64 and packed keys survive the trip", function()
		local b = buffer.create(5)
		for i = 0, 4 do
			buffer.writeu8(b, i, i * 60)
		end
		local back = ClipMath.base64(WalrusKit.base64(b))
		t.eq(buffer.len(back), 5)
		for i = 0, 4 do
			t.eq(buffer.readu8(back, i), i * 60)
		end
		local pose = ClipMath.pose(set.count)
		ClipMath.sample(set, set.clips.hit, 1, pose)
		local want = { ClipMath.euler(rad(-95), rad(10), 0) }
		local dot = 0
		for c = 1, 4 do
			dot += pose.q[36 + c] * want[c]
		end
		t.near(math.abs(dot), 1, 1e-8) -- знак у кватерниона может быть любым
		t.near(pose.t[4], 0.1, 1e-4)
		t.near(pose.t[5], -0.4, 1e-4)
		-- между ключами — середина дуги
		ClipMath.sample(set, set.clips.hit, 0.25, pose)
		want = { ClipMath.euler(rad(35), 0, rad(-10)) }
		t.near(math.abs(pose.q[37]), want[1], 0.01)
	end)

	t.test("clip: a loop wraps, a single clip stops at its ends", function()
		local a, b = ClipMath.pose(set.count), ClipMath.pose(set.count)
		ClipMath.sample(set, set.clips.walk, 0.3, a)
		ClipMath.sample(set, set.clips.walk, 0.3 + 4 / 3 * 5, b)
		for i, v in a.q do
			t.near(b.q[i], v, 1e-9)
		end
		ClipMath.sample(set, set.clips.hit, 99, a)
		ClipMath.sample(set, set.clips.hit, 2, b)
		t.eq(a, b)
	end)

	t.test("clip: mixing ends exactly in the second pose and keeps unit turns", function()
		local a, b = ClipMath.pose(set.count), ClipMath.pose(set.count)
		ClipMath.sample(set, set.clips.hit, 1, b)
		ClipMath.mix(a, b, 0.4)
		for o = 1, #a.q, 4 do
			t.near(a.q[o] ^ 2 + a.q[o + 1] ^ 2 + a.q[o + 2] ^ 2 + a.q[o + 3] ^ 2, 1, 1e-9)
		end
		t.near(a.t[5], -0.16, 1e-4)
		ClipMath.mix(a, b, 1)
		t.eq(a, b)
	end)

	t.test("time: the hit lands exactly, the wait goes into the hold, the strike keeps its speed", function()
		local clip = set.clips.hit
		for _, wait in { 0.05, 0.3, 0.7, 1, 1.2, 1.4, 1.7, 4 } do
			local plan = ClipMath.plan(clip, { start = 100, hit = 100 + wait, finish = 101 + wait })
			t.near(ClipMath.time(plan, 100 + wait), 1, 1e-9)
			local last = -1
			for i = 0, 200 do
				local x = ClipMath.time(plan, 100 + (wait + 1) * i / 200)
				t.truthy(x >= last - 1e-9, "время клипа идёт назад")
				last = x
			end
			t.near(last, 2, 1e-6)
			if wait > 1 then
				t.near(ClipMath.time(plan, 100 + wait - 0.3), 0.7, 1e-9) -- взмах после замирания не растянут
			end
		end
	end)

	t.test("time: a chore makes whole rounds and leaves on time", function()
		local clip = set.clips.chore
		for _, long in { 1, 2.6, 4, 7, 10 } do
			local plan = ClipMath.plan(clip, { start = 10, finish = 10 + long })
			t.near(ClipMath.time(plan, 10), 0, 1e-9)
			t.near(ClipMath.time(plan, 10 + long), 3, 1e-9)
			if long >= 4 then
				t.near(ClipMath.time(plan, 10 + long - 0.5 - 1e-6), 2.5, 1e-4) -- выход начат с конца круга
				t.near(ClipMath.time(plan, 10.5 + 1e-7), 0.5, 1e-4)
			end
		end
		local free = ClipMath.plan(clip, { start = 0 })
		t.near(ClipMath.time(free, 4.5), 0.5, 1e-9)
		t.near(ClipMath.time(free, 5), 1, 1e-9)
	end)

	t.test("gait: stride times pace is the ground speed, one phase for walk and run", function()
		local g = { still = 0, run = 0, rate = 0 }
		local k = 13 / 7.2
		local walk, run = set.clips.walk, set.clips.run
		for v = 2.2, 20, 0.3 do
			ClipMath.gait(v, walk, run, k, g)
			local stride = (walk.speed * walk.seconds * (1 - g.run) + run.speed * run.seconds * g.run) * k
			t.near(g.rate * stride, v, 1e-9)
		end
		ClipMath.gait(0, walk, run, k, g)
		t.near(g.still, 1, 1e-9)
		ClipMath.gait(6.5, walk, run, k, g)
		t.near(g.run, 0, 1e-9)
		t.near(g.still, 0, 1e-9)
		ClipMath.gait(14, walk, run, k, g)
		t.near(g.run, 1, 1e-9)
	end)

	t.test("look: turns to the point within limits and lets go behind the back", function()
		local yaw, pitch, w = ClipMath.aim(1, 0, 1, 0, 0, 1)
		t.near(yaw, rad(45), 1e-9)
		t.near(pitch, 0, 1e-9)
		t.near(w, 1, 1e-9)
		yaw = ClipMath.aim(1, 0, 0.01, 0, 0, 1)
		t.near(yaw, rad(68), 1e-9)
		yaw, pitch = ClipMath.aim(0, -1, 1, 0, 0, 1)
		t.near(pitch, rad(42), 1e-9)
		yaw, pitch, w = ClipMath.aim(0.1, 0, -1, 0, 0, 1)
		t.near(w, 0, 1e-9)
	end)

	t.test("spring: same path at 30 and 120 frames a second, no overshoot", function()
		local a, va, b, vb = 0, 0, 0, 0
		for _ = 1, 15 do
			a, va = ClipMath.spring(a, va, 1, 11, 1 / 30)
			t.truthy(a <= 1)
		end
		for _ = 1, 60 do
			b, vb = ClipMath.spring(b, vb, 1, 11, 1 / 120)
		end
		t.near(a, b, 1e-9)
		t.near(va, vb, 1e-9)
	end)

	t.test("import: turned axes, scale and place are found from rest positions", function()
		local file = restPlaces(set)
		local pose, world = ClipMath.pose(set.count), ClipMath.pose(set.count)
		for _, axes in { "kept", "turned", "random" } do
			local home = import(set, axes, 1.8)
			local fit = ClipMath.fit(file, flat(home.restP))
			t.near(fit.scale, 1.8, 1e-9)
			t.near(fit.error, 0, 1e-9)
			for _, time in { 0.2, 0.6, 1, 1.5 } do
				ClipMath.sample(set, set.clips.hit, time, pose)
				ClipMath.fk(set, pose, world)
				for b, p in through(set, home, pose, fit) do
					local x, y, z = ClipMath.turn(fit.q[1], fit.q[2], fit.q[3], fit.q[4], world.t[b * 3 - 2] * 1.8, world.t[b * 3 - 1] * 1.8, world.t[b * 3] * 1.8)
					t.near(p[1], x + fit.x, 1e-9)
					t.near(p[2], y + fit.y, 1e-9)
					t.near(p[3], z + fit.z, 1e-9)
				end
			end
		end
		-- зеркальный импорт виден по расхождению
		local bad = table.clone(file)
		for i = 1, #bad, 3 do
			bad[i] = -bad[i] + bad[i + 1] * 0.2
		end
		t.truthy(ClipMath.fit(file, bad).error > 0.5)
	end)

	t.test("import: a matrix becomes the same turn, half turns included", function()
		for _, e in { { 0, math.pi, 0 }, { math.pi, 0, 0 }, { 0, 0, math.pi }, { 0.3, -2, 1 }, { -1.2, 3.1, 0.2 }, { 0, 0, 0 } } do
			local x, y, z, w = ClipMath.euler(e[1], e[2], e[3])
			local a, d, g = ClipMath.turn(x, y, z, w, 1, 0, 0)
			local b, f, h = ClipMath.turn(x, y, z, w, 0, 1, 0)
			local c, k, i = ClipMath.turn(x, y, z, w, 0, 0, 1)
			local p, q, r, s = ClipMath.fromMatrix(a, b, c, d, f, k, g, h, i)
			t.near(math.abs(p * x + q * y + r * z + s * w), 1, 1e-12)
		end
	end)

	t.test("import: rotateWorld turns a bone in file axes whatever its parents do", function()
		local pose, world = ClipMath.pose(set.count), ClipMath.pose(set.count)
		ClipMath.sample(set, set.clips.hit, 1, pose)
		ClipMath.fk(set, pose, world)
		local o = 14 * 4 - 3
		local x, y, z = ClipMath.turn(world.q[o], world.q[o + 1], world.q[o + 2], world.q[o + 3], 0, 0, 1)
		local qx, qy, qz, qw = ClipMath.euler(0, rad(40), 0)
		ClipMath.rotateWorld(set, pose, world, 14, qx, qy, qz, qw)
		ClipMath.fk(set, pose, world)
		local a, b, c = ClipMath.turn(world.q[o], world.q[o + 1], world.q[o + 2], world.q[o + 3], 0, 0, 1)
		x, y, z = ClipMath.turn(qx, qy, qz, qw, x, y, z)
		t.near(a, x, 1e-9)
		t.near(b, y, 1e-9)
		t.near(c, z, 1e-9)
	end)

	local raw, reference = WalrusKit.real()
	if not raw or not reference then
		print("ClipMath: roblox/local не собран, сверка с Blender пропущена")
		return
	end
	t.test("walrus: bones stand where Blender puts them, with kept, turned and random axes", function()
		local real = ClipMath.load(raw)
		local file = restPlaces(real)
		local pose, world = ClipMath.pose(real.count), ClipMath.pose(real.count)
		local clips, moments, worst, name, where = 0, 0, 0, "", ""
		local homes = {}
		for _, axes in { "kept", "turned", "random" } do
			local home = import(real, axes, 13 / 7.2)
			homes[axes] = { home = home, fit = ClipMath.fit(file, flat(home.restP)), worst = 0 }
		end
		for clip, list in reference.clips do
			if not real.clips[clip] then
				continue
			end
			clips += 1
			t.truthy(#list >= 5)
			for _, m in list do
				moments += 1
				-- эталон снят без заворота: конец цикла — это последний кадр
				ClipMath.sample(real, real.clips[clip], m.t, pose)
				ClipMath.fk(real, pose, world)
				for b = 1, real.count do
					local i = b * 3 - 2
					local dx, dy, dz = world.t[i] - m.p[i], world.t[i + 1] - m.p[i + 1], world.t[i + 2] - m.p[i + 2]
					local d = math.sqrt(dx * dx + dy * dy + dz * dz)
					if d > worst then
						worst, name, where = d, clip .. " " .. string.format("%.2f", m.t), real.bones[b]
					end
				end
				for _, h in homes do
					local f = h.fit
					for b, p in through(real, h.home, pose, f) do
						local i = b * 3 - 2
						local x, y, z = ClipMath.turn(f.q[1], f.q[2], f.q[3], f.q[4], m.p[i] * f.scale, m.p[i + 1] * f.scale, m.p[i + 2] * f.scale)
						local d = math.sqrt((p[1] - x - f.x) ^ 2 + (p[2] - y - f.y) ^ 2 + (p[3] - z - f.z) ^ 2) / f.scale
						h.worst = math.max(h.worst, d)
					end
				end
			end
		end
		print(string.format("ClipMath: %d клипов, %d моментов против Blender: худшее %.4f стада файла (%s, %s); импорт с осями файла %.4f, повёрнутыми %.4f, случайными %.4f", clips, moments, worst, name, where, homes.kept.worst, homes.turned.worst, homes.random.worst))
		t.truthy(worst < 0.02)
		for _, h in homes do
			t.truthy(h.worst < 0.02)
		end
	end)
end
