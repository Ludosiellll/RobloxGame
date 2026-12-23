--!strict
-- Проигрыватель моржа в поддельном движке: находит кости, понимает повёрнутые оси, ставит удар в срок, не скользит.
-- На выдуманном скелете — всегда, на настоящих клипах — если собран roblox/local.
local Engine = require("./engine/Engine") :: any
local WalrusKit = require("./WalrusKit")

local fs = (require)("@lune/fs") :: any
local ROOT = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tests/WalrusRig%.spec%.?l?u?a?u?$", "")

-- Собирает «импортированную» модель: корневая часть, две сетки, у каждой свои кости с повёрнутыми осями.
local STAGE = [[
	local Rig = require("./WalrusRig")
	local clips = require("@game/ReplicatedStorage/Shared/Clips")
	local ClipMath = require("@game/ReplicatedStorage/Shared/core/ClipMath")
	local rad = math.rad
	local seed = 11
	local function rnd(): number
		seed = seed * 48271 % 2147483647
		return seed / 2147483647 * 2 - 1
	end
	local function build(axes: string, skip: string?, where: CFrame?): (Model, { [string]: Bone })
		local model = Instance.new("Model")
		model.Name = "Walrus"
		-- импорт разворачивает модель лицом к −z
		local turn = (where or CFrame.new(3, 0, -7)) * CFrame.Angles(0, math.pi, 0)
		local out: { [string]: Bone } = {}
		for n, name in { "RootPart", "Outline" } do
			local part = Instance.new("MeshPart")
			part.Name, part.Size, part.Anchored = name, Vector3.new(4, 7, 3), false
			part.CFrame = turn * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, if n == 2 then 0.3 else 0, 0)
			part.Parent = model
			if n == 1 then model.PrimaryPart = part end
			local rest: { CFrame } = {}
			for i, bone in clips.bones do
				local p = clips.parents[i]
				local own = if axes == "kept" then CFrame.identity elseif axes == "turned" then CFrame.Angles(0, math.pi, 0) else CFrame.Angles(rnd() * 3, rnd() * 3, rnd() * 3)
				local at = Vector3.new(clips.rest[i * 3 - 2], clips.rest[i * 3 - 1], clips.rest[i * 3])
				local origin = if p > 0 then rest[p].Position else Vector3.zero
				rest[i] = CFrame.new(origin + at) * own
				if bone ~= skip then
					local b = Instance.new("Bone")
					b.Name = bone
					local up = if p > 0 and clips.bones[p] ~= skip then part:FindFirstChild(clips.bones[p], true) else nil
					b.CFrame = if up then rest[p]:Inverse() * rest[i] else part.CFrame:Inverse() * turn * rest[i]
					b.Parent = up or part
					if n == 2 or not out[bone] then out[bone] = b end
				end
			end
		end
		model.Parent = workspace
		return model, out
	end
	-- где кость на самом деле: мир родителя · CFrame · Transform
	local function world(b: Instance): CFrame
		if b:IsA("Bone") then
			return world(b.Parent :: Instance) * b.CFrame * b.Transform
		end
		return (b :: BasePart).CFrame
	end
	local function ok(v: any, text: string)
		if not v then error(text, 2) end
	end
	local function near(a: number, b: number, eps: number, text: string)
		if math.abs(a - b) > eps then error(`{text}: {a}, ждали {b} ± {eps}`, 2) end
	end
	local HOME = CFrame.lookAlong(Vector3.new(10, 2, -5), Vector3.new(1, 0, 0.4))
]]

local function run(clips: { [string]: string }, body: string): any
	local files: { [string]: string } = {
		["src/client/WalrusRig.luau"] = fs.readFile(ROOT .. "src/client/WalrusRig.luau"),
		["src/shared/core/ClipMath.luau"] = fs.readFile(ROOT .. "src/shared/core/ClipMath.luau"),
		["src/client/Main.client.luau"] = STAGE .. body .. '\nprint("ГОТОВО")',
		["src/server/Main.server.luau"] = "return",
	}
	for name, source in clips do
		files["src/shared/" .. name] = source
	end
	local e = Engine.new({ files = files })
	e:start()
	e:join({ name = "A" })
	e:run(0.5)
	return e
end

local function check(t: any, e: any): { string }
	for _, x in e.errors do
		error(x.message, 2)
	end
	local out, done = {}, false
	for _, line in e.log do
		table.insert(out, line.text)
		done = done or line.text:find("ГОТОВО", 1, true) ~= nil
	end
	t.truthy(done, "сценарий не дошёл до конца")
	return out
end

local BASIC = [[
	for _, axes in { "kept", "turned", "random" } do
		local model, bones = build(axes)
		local rig = Rig.new(model, clips, { height = 13 }) :: Rig.Rig
		ok(rig, "модель не принята")
		near(rig.scale, 13 / clips.height, 1e-3, "размер")
		rig.air = 0
		rig:place(HOME)
		rig:step(0, 1 / 60)
		-- перёд моржа — LookVector: правая рука справа, голова наверху
		local right = HOME:PointToObjectSpace(world(bones["Hand.R"]).Position)
		local head = HOME:PointToObjectSpace(world(bones.Head).Position)
		ok(right.X > 2, axes .. ": правая рука не справа")
		ok(head.Y > 9 and head.Z < 0.5, axes .. ": голова не там")
		for _, name in { "Hips", "Head", "Hand.R", "Foot.L" } do
			local gap = (rig:where(name).Position - world(bones[name]).Position).Magnitude
			near(gap, 0, 2e-3, `{axes}: where({name})`)
		end
		local palm = rig:attachment("Belly")
		near((palm.WorldPosition - rig:where("Belly").Position).Magnitude, 0, 1e-3, "attachment")
		ok(rig:where("Belly").LookVector:Dot(HOME.LookVector) > 0.9, "точка смотрит не вперёд")
		-- изменили размер снаружи: всё сходится
		model:ScaleTo(model:GetScale() * 1.5)
		rig:place(HOME)
		rig:step(0.1, 1 / 60)
		near((rig:where("Head").Position - world(bones.Head).Position).Magnitude, 0, 3e-3, "после ScaleTo")
		near(HOME:PointToObjectSpace(world(bones.Head).Position).Y, head.Y * 1.5, 0.05, "рост после ScaleTo")
		rig:destroy()
		model:Destroy()
	end
]]

local TIMING = [[
	local model, bones = build("random")
	local rig = Rig.new(model, clips, { height = 13 }) :: Rig.Rig
	rig.air = 0
	rig:place(HOME)
	local set = rig.set
	local want, out = ClipMath.pose(set.count), ClipMath.pose(set.count)
	local top, now, before = 0, 100, nil :: any
	local name = HIT
	local clip = set.clips[name]
	for _, wait in { 0.9, 1.7, 2.4 } do
		local hit = now + wait
		local seen = false
		while now < hit + 2 do
			now += 1 / 60
			if now >= hit - wait then
				rig:play(name, { start = hit - wait, hit = hit, finish = hit + 1.6, fade = 0.2 }) -- каждый кадр одно и то же
			end
			rig:step(now, 1 / 60)
			if not seen and now >= hit then
				seen = true
				rig:step(hit, 0)
				ClipMath.sample(set, clip, clip.hit :: number, want)
				ClipMath.fk(set, want, out)
				for i, b in set.bones do
					near((world(bones[b]).Position - rig.frame:PointToWorldSpace(Vector3.new(out.t[i * 3 - 2], out.t[i * 3 - 1], out.t[i * 3]) * rig.scale)).Magnitude, 0, 0.01, `в момент удара {b}`)
				end
			end
			local place = world(bones["Hand.R"]).Position
			if before then top = math.max(top, (place - before).Magnitude) end
			before = place
		end
		ok(seen, "удара не было")
		ok(#rig.layers <= 1, "слои копятся")
	end
	print(`самый быстрый кадр руки: {top}`)
	ok(top < LIMIT, `рука прыгает: {top}`)
	-- в середине клипа другой клип, потом стоп: без скачка
	rig:play(name, { start = now })
	before = nil
	local jump = 0
	for i = 1, 200 do
		now += 1 / 60
		if i == 20 then rig:play("idle", { start = now }) end
		if i == 26 then rig:play(name, { start = now }) end
		if i == 60 then rig:stop() end
		rig:step(now, 1 / 60)
		local place = world(bones["Foot.R"]).Position
		if before then jump = math.max(jump, (place - before).Magnitude) end
		before = place
	end
	ok(jump < 0.35, `нога прыгает: {jump}`)
	ok(#rig.layers == 0, "после stop остались слои")
	ok(rig:play("нет такого", { start = 0 }) == false, "несуществующий клип")
]]

local LAYERS = [[
	local model, bones = build("random")
	local plain, plainBones = build("random", nil, CFrame.new(40, 0, 0))
	local rig, other = Rig.new(model, clips, { height = 13 }) :: Rig.Rig, Rig.new(plain, clips, { height = 13 }) :: Rig.Rig
	rig.air, other.air = 0, 0
	local now = 50
	local function frames(n: number, each: (() -> ())?)
		for _ = 1, n do
			now += 1 / 60
			if each then each() end
			rig:step(now, 1 / 60)
			other:step(now, 1 / 60)
		end
	end
	-- цикл с меняющейся скоростью идёт без скачков
	rig:play("walk", { start = now, loop = true, rate = 1 })
	local at = now
	frames(30)
	local _, a = rig:playing(now)
	near(a, now - at, 0.02, "обычная скорость")
	local span = clips.clips.walk.seconds
	for _ = 1, 40 do
		local _, before = rig:playing(now)
		rig:play("walk", { start = at, loop = true, rate = 1.8 })
		frames(1)
		local _, after = rig:playing(now)
		near((after - before) % span, 1.8 / 60, 1e-3, "шаг быстрого цикла")
	end
	rig:stop(0.1)
	frames(30)
	-- верх тела занят, ноги идут
	local moved = 0
	rig:locomotion(4.5); other:locomotion(4.5)
	frames(60, function() rig:play("chore", { start = at, upper = true }) end)
	for i = 1, 30 do
		frames(1, function() rig:play("chore", { start = at, upper = true }) end)
		for _, name in { "Hips", "Thigh.L", "Foot.R" } do
			local gap = rig.frame:PointToObjectSpace(world(bones[name]).Position) - other.frame:PointToObjectSpace(world(plainBones[name]).Position)
			near(gap.Magnitude, 0, 0.02, "нога " .. name)
		end
		moved = math.max(moved, (rig.frame:PointToObjectSpace(world(bones.Head).Position) - other.frame:PointToObjectSpace(world(plainBones.Head).Position)).Magnitude)
	end
	ok(moved > 0.5, "верх тела не занят")
	-- целиком и сверху разом: сверху побеждает верх, прочее — у целого
	rig:play("hit", { start = now, stay = true })
	frames(150, function() rig:play("chore", { start = at, upper = true }) end)
	ok(#rig.layers == 1 and #rig.over == 1, "слои потерялись")
	rig:stop(0.1)
	frames(20)
	ok(#rig.layers == 0 and #rig.over == 0, "после stop остались слои")
	rig:locomotion(0)
	-- доиграл: сам не начинается заново, а со stay держит последнюю позу
	local start, most = now, 0
	frames(300, function()
		rig:play("hit", { start = start })
		most = math.max(most, #rig.layers)
	end)
	ok(most == 1 and #rig.layers == 0, `клип после конца: {#rig.layers}, было {most}`)
	start = now
	frames(300, function() rig:play("hit", { start = start, stay = true }) end)
	local name, time = rig:playing(now)
	ok(name == "hit" and time == 2, "поза не держится")
	-- свой график
	start = now
	frames(60, function() rig:play("hit", { start = start, path = { { start, 0 }, { start + 0.5, 1.5 }, { start + 3, 1.75 } } }) end)
	local _, slow = rig:playing(now)
	near(slow, 1.5 + 0.25 * (now - start - 0.5) / 2.5, 0.01, "свой график")
]]

local LOOK = [[
	local model, bones = build("turned")
	local rig = Rig.new(model, clips, { height = 13 }) :: Rig.Rig
	rig:place(HOME)
	local now = 0
	for _, point in { Vector3.new(12, 5, 10), Vector3.new(-9, 1, 14), Vector3.new(2, 20, 20) } do
		local target = HOME:PointToWorldSpace(Vector3.new(point.X, point.Y, -point.Z))
		rig:look(target.X, target.Y, target.Z, 1)
		for _ = 1, 90 do
			now += 1 / 60
			rig:step(now, 1 / 60)
		end
		local head = rig:where("Head")
		local miss = math.deg(math.acos(math.clamp(head.LookVector:Dot((target - head.Position).Unit), -1, 1)))
		print(string.format("взгляд: промах %.1f°", miss))
		ok(miss < 9, `голова смотрит мимо на {miss}°`)
	end
	-- за спину не выворачивается, отпущенный взгляд возвращается
	local behind = HOME:PointToWorldSpace(Vector3.new(0.5, 6, 20))
	rig:look(behind.X, behind.Y, behind.Z, 1)
	for _ = 1, 120 do now += 1 / 60; rig:step(now, 1 / 60) end
	ok(rig:where("Head").LookVector:Dot(HOME.LookVector) > 0.85, "оглянулся через спину")
	rig:look(nil)
	rig:jaw(1)
	rig:glow(1)
	rig:shake(1, 0.5)
	local jaw = bones.Jaw.Transform
	for _ = 1, 60 do now += 1 / 60; rig:step(now, 1 / 60) end
	local _, angle = (jaw:Inverse() * bones.Jaw.Transform):ToAxisAngle()
	near(math.deg(angle), 30, 2, "челюсть")
	ok(rig:attachment("Belly"):FindFirstChildOfClass("PointLight") ~= nil, "живот не светится")
]]

local MISSING = [[
	local model = build("kept", "Neck")
	ok(Rig.new(model, clips) ~= nil, "без шеи можно жить")
	local crippled = build("kept", "Thigh.L")
	ok(Rig.new(crippled, clips) == nil, "без бедра нельзя")
	ok(Rig.new(Instance.new("Model"), clips) == nil, "пустая модель")
	ok(Rig.new(model, { bones = 5 }) == nil, "сломанные клипы")
	local other = build("kept")
	for _, b in other:GetDescendants() do
		if b:IsA("Bone") then b.CFrame = CFrame.new(b.CFrame.Position * Vector3.new(1, 0.4, -2)) * b.CFrame.Rotation end
	end
	ok(Rig.new(other, clips) == nil, "чужая модель")
]]

-- Стоящая ступня на настоящих шаге и беге: насколько она едет по полу.
local FEET = [[
	local model, bones = build("turned")
	local rig = Rig.new(model, clips, { height = 13 }) :: Rig.Rig
	local now = 0
	for _, speed in { 4.5, 6.5, 9, 11.5, 14, 16.2 } do
		local at, worst, sum, n = 0, 0, 0, 0
		local last: { [string]: Vector3 } = {}
		for i = 1, 260 do
			now += 1 / 60
			at += speed / 60
			rig:place(CFrame.new(0, 0, -at))
			rig:locomotion(speed)
			rig:step(now, 1 / 60)
			for _, side in { "L", "R" } do
				local p = world(bones["Toe." .. side]).Position
				local q = last[side]
				last[side] = p
				if i > 90 and q and p.Y < 0.50 and q.Y < 0.50 then
					local slip = math.abs(p.Z - q.Z) * 60
					worst = math.max(worst, slip); sum += slip; n += 1
				end
			end
		end
		print(string.format("скорость %.1f: ступня едет в среднем %.2f стада/с, худшее %.2f, опора %d%%", speed, sum / math.max(n, 1), worst, n / 340 * 100))
		ok(n > 0, "ступня не касается пола")
		ok(sum / n < speed * SHARE, `ступня скользит: {sum / n} при {speed}`)
	end
]]

local BLENDER = [[
	local reference = require("@game/ReplicatedStorage/Shared/Reference")
	local worst, moments = 0, 0
	for _, axes in { "turned", "random" } do
		local model, bones = build(axes)
		local rig = Rig.new(model, clips, { height = 13 }) :: Rig.Rig
		rig.air = 0
		rig:place(HOME)
		for name, list in reference do
			-- клип с повторяемой серединой без finish крутил бы её вечно
			local raw = clips.clips[name]
			rig:step(0, 0)
			rig:play(name, { start = 0, fade = 0.01, loop = true, finish = if raw.part then raw.seconds else nil })
			for _, m in list do
				rig:step(m.t, 0.1)
				moments += 1
				for i, b in rig.set.bones do
					local p = rig.frame:PointToObjectSpace(world(bones[b]).Position) / rig.scale
					worst = math.max(worst, (p - Vector3.new(m.p[i * 3 - 2], m.p[i * 3 - 1], m.p[i * 3])).Magnitude)
				end
			end
		end
	end
	print(string.format("против Blender через Bone.Transform: %d моментов, худшее %.4f стада файла", moments, worst))
	ok(worst < 0.02, `кости не там: {worst}`)
]]

return function(t: any)
	local fake = { ["Clips.luau"] = "return " .. WalrusKit.source(WalrusKit.raw()) }

	t.test("rig: finds bones and stands right with any import axes and scale", function()
		check(t, run(fake, BASIC))
	end)
	t.test("rig: hit lands on server time, fades have no jumps", function()
		check(t, run(fake, 'local HIT, LIMIT = "hit", 1.2\n' .. TIMING))
	end)
	t.test("rig: loops keep pace, hands work over the legs, a finished clip is not started again", function()
		check(t, run(fake, LAYERS))
	end)
	t.test("rig: head follows a point, jaw, glow", function()
		check(t, run(fake, LOOK))
	end)
	t.test("rig: tells what is missing instead of breaking", function()
		local lines = check(t, run(fake, MISSING))
		local text = table.concat(lines, "\n")
		local refused = 0
		for _, line in lines do
			refused += if line:find("заглушку", 1, true) then 1 else 0
		end
		t.eq(refused, 4, "одна строка на каждый отказ")
		for _, want in { "Neck", "Keep Zero Influence Bones", "Thigh.L", "нет ни одной MeshPart", "не читается", "другая модель" } do
			t.truthy(text:find(want, 1, true) ~= nil, "в журнале нет: " .. want)
		end
	end)

	local raw, reference = WalrusKit.real()
	if not raw or not reference then
		print("WalrusRig: roblox/local не собран, настоящие клипы пропущены")
		return
	end
	local real = { ["Clips.luau"] = fs.readFile(ROOT .. "local/WalrusClips.luau"), ["Reference.luau"] = "" }
	for i = 2, 9 do
		local part = ROOT .. `local/WalrusClips{i}.luau`
		if fs.isFile(part) then
			real[`WalrusClips{i}.luau`] = fs.readFile(part)
		end
	end
	local short: any = {}
	for name, list in reference.clips do
		short[name] = {}
		for _, m in list do
			-- последний миг цикла не берём: проигрыватель уже завернул бы его в начало
			if m.t < raw.clips[name].seconds * 0.99 then
				table.insert(short[name], { t = m.t, p = m.p })
			end
		end
	end
	real["Reference.luau"] = "return " .. WalrusKit.source(short)
	local function show(list: { string })
		for _, line in list do
			if line:find("Blender", 1, true) or line:find("скорость", 1, true) or line:find("кадр руки", 1, true) or line:find("взгляд", 1, true) then
				print("WalrusRig: " .. line)
			end
		end
	end
	t.test("walrus: the whole way through Bone.Transform matches Blender", function()
		show(check(t, run(real, BLENDER)))
	end)
	t.test("walrus: planted feet stay on the floor at every speed", function()
		show(check(t, run(real, "local SHARE = 0.4\n" .. FEET)))
	end)
	t.test("walrus: attack and special hit on time", function()
		show(check(t, run(real, 'local HIT, LIMIT = "attack", 3.6\n' .. TIMING)))
		show(check(t, run(real, 'local HIT, LIMIT = "special", 4.5\n' .. TIMING)))
	end)
	t.test("walrus: head follows a point", function()
		show(check(t, run(real, LOOK)))
	end)
end
