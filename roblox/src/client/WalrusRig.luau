--!strict
-- Проигрыватель движений моржа: каждый кадр сам пишет Bone.Transform. Без Animator и без опубликованных анимаций,
-- поэтому в выложенной игре работает так же, как в Studio. Клипы — модуль WalrusClips (собирает tools/walrus/export.py).
--
--   local rig = WalrusRig.new(model, require(clips), { height = 13 })   -- nil, если модель не подошла: причина в журнале
--   rig:place(base)                                  -- ступни в base, лицом по LookVector
--   rig:locomotion(speed, turn)                      -- каждый кадр: стадов/с и рад/с, шаг подгоняется под землю
--   rig:play("slam", { start = a.start, hit = a.hit, finish = f })   -- можно звать каждый кадр с теми же числами
--   rig:look(x, y, z, 1) / rig:look(nil)             -- точка в мире
--   rig:jaw(0..1), rig:glow(0..1), rig:shake(power, seconds)
--   rig:step(now, dt)                                -- один раз за кадр, после place
--   rig:where("Hand.R"), rig:attachment("Mouth")     -- LookVector — вперёд от моржа, UpVector — вверх

local ClipMath = require("@game/ReplicatedStorage/Shared/core/ClipMath")

export type PlayOptions = {
	start: number, -- время сервера
	hit: number?, -- когда удар клипа должен попасть в цель
	finish: number?, -- когда действие кончается
	fade: number?, -- 0,15–0,3 с
	loop: boolean?,
	rate: number?, -- скорость цикла: можно менять каждый кадр, ход не прыгает
	gait: boolean?, -- цикл в ногу с шагом
	stay: boolean?, -- доиграл — держит последнюю позу, а не уходит сам
	upper: boolean?, -- только выше пояса, ноги идут как шли
	path: { { number } }?, -- свой график: { время сервера, секунда клипа }
}
type Layer = {
	name: string,
	clip: ClipMath.Clip,
	plan: ClipMath.Plan,
	start: number,
	hit: number?,
	finish: number?,
	weight: number,
	rate: number,
	out: number,
	leaving: boolean,
	pace: number?,
	at: number, -- секунда клипа, если у цикла своя скорость
	gait: boolean,
}
type Joint = { bone: Bone, index: number, x: number, y: number, z: number, w: number }
type Hook = { bone: number, x: number, y: number, z: number, attachment: Attachment? }

local WalrusRig = {}
WalrusRig.__index = WalrusRig

local FADE = 0.22
-- Без этих костей морж не похож на себя: такую модель не берём. Остальные просто пропускаем.
local CORE = { "Hips", "Spine", "Chest", "Head", "UpperArm.L", "UpperArm.R", "Forearm.L", "Forearm.R", "Thigh.L", "Thigh.R", "Shin.L", "Shin.R", "Foot.L", "Foot.R" }
local BACK = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, Vector3.yAxis) -- в файле перёд по +z, в игре по −z

local rad, sin, min, max, abs = math.rad, math.sin, math.min, math.max, math.abs
local smooth = ClipMath.smooth

local function plain(name: string): string
	return (name:lower():gsub("[^%w]", ""))
end

local function approach(v: number, goal: number, rate: number, dt: number): number
	return goal + (v - goal) * math.exp(-rate * dt)
end

local function say(text: string)
	warn("[Морж] " .. text)
end
local STUB = ". Пока показываю заглушку"

-- Где кость стоит в покое. По CFrame всей цепочки, а не WorldCFrame: так ответ не зависит от уже записанных Transform.
local function restOf(bone: Bone): CFrame
	local cf = bone.CFrame
	local up = bone.Parent
	while up do
		if up:IsA("Attachment") then
			cf = (up :: Attachment).CFrame * cf
		elseif up:IsA("BasePart") then
			return (up :: BasePart).CFrame * cf
		end
		up = up.Parent
	end
	return cf
end

function WalrusRig.new(model: Model, clips: any, options: { height: number? }?): Rig?
	local loaded, set = pcall(ClipMath.load, clips)
	if not loaded then
		say(`модуль WalrusClips не читается: {set}. Собери его заново: tools/walrus/export.py{STUB}`)
		return nil
	end
	local byName: { [string]: number } = {}
	for i, name in set.bones do
		byName[plain(name)] = i
	end
	-- у каждой из четырёх сеток могут быть свои копии костей: двигаем все
	local found: { { bone: Bone, index: number, rest: CFrame } } = {}
	local first: { [number]: CFrame } = {}
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			local i = byName[plain(d.Name)]
			if i then
				local rest = restOf(d)
				table.insert(found, { bone = d, index = i, rest = rest })
				first[i] = first[i] or rest
			end
		elseif d:IsA("BasePart") then
			table.insert(parts, d)
		elseif d:IsA("Animator") then
			d:Destroy() -- иначе он может стирать наши Transform
		end
	end
	if #parts == 0 then
		say(`в Models.Walrus нет ни одной MeshPart. Импортируй burun.glb заново, без Merge Meshes{STUB}`)
		return nil
	end
	local missing: { string } = {}
	for i, name in set.bones do
		if not first[i] then
			table.insert(missing, name)
		end
	end
	local bones = `костей {set.count - #missing} из {set.count}, нет: {table.concat(missing, ", ", 1, min(#missing, 12))}. При импорте: Rig Type — Custom, Keep Zero Influence Bones — включить`
	for _, name in CORE do
		if not first[set.index[name] or 0] then
			say(bones .. STUB)
			return nil
		end
	end

	local file: { number }, seen: { number } = {}, {}
	for i, rest in first do
		-- места покоя в файле: складываем сдвиги по цепочке
		local x, y, z, b = 0, 0, 0, i
		while b > 0 do
			x += set.rest[b * 3 - 2]
			y += set.rest[b * 3 - 1]
			z += set.rest[b * 3]
			b = set.parents[b]
		end
		table.insert(file, x)
		table.insert(file, y)
		table.insert(file, z)
		local p = rest.Position
		table.insert(seen, p.X)
		table.insert(seen, p.Y)
		table.insert(seen, p.Z)
	end
	local fit = ClipMath.fit(file, seen)
	if fit.error > 0.02 * set.height then
		local alien = fit.error > 0.12 * set.height
		say(string.format("кости стоят не так, как в файле: расхождение %.2f стада. Похоже, это другая модель или клипы собраны по старой: запусти tools/walrus/export.py на новом GLB", fit.error) .. (if alien then STUB else ""))
		if alien then
			return nil
		end
	end
	if #missing > 0 then
		say(bones)
	end

	local turn = CFrame.new(0, 0, 0, fit.q[1], fit.q[2], fit.q[3], fit.q[4])
	local joints: { Joint } = {}
	for _, f in found do
		-- насколько импорт повернул оси этой кости относительно файла
		local own = turn:Inverse() * f.rest.Rotation
		local x, y, z, w = ClipMath.fromMatrix(select(4, own:GetComponents()))
		table.insert(joints, { bone = f.bone, index = f.index, x = x, y = y, z = z, w = w })
	end

	local root: BasePart = model.PrimaryPart or parts[1]
	local frame = CFrame.new(fit.x, fit.y, fit.z) * turn -- оси файла в мире, начало под ногами
	local offsets: { CFrame } = {}
	for i, p in parts do
		offsets[i] = frame:ToObjectSpace(p.CFrame)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		if p:IsA("MeshPart") and p.DoubleSided then
			p.DoubleSided = false -- иначе вывернутая оболочка контура закрасит моржа чёрным
		end
	end

	local self = setmetatable({
		model = model,
		root = root,
		set = set,
		joints = joints,
		parts = parts,
		offsets = offsets,
		lifted = 1, -- во сколько раз модель больше, чем при знакомстве
		born = model:GetScale(),
		size = fit.scale, -- стадов игры в стаде файла
		scale = fit.scale,
		frame = frame,
		pose = ClipMath.pose(set.count), -- то, что показано
		other = ClipMath.pose(set.count),
		world = ClipMath.pose(set.count),
		layers = {} :: { Layer },
		over = {} :: { Layer }, -- только верх тела, поверх layers
		above = {} :: { boolean }, -- какие кости выше пояса
		now = -math.huge,
		gait = { still = 1, run = 0, rate = 0 } :: ClipMath.Gait,
		speed = 0,
		pace = 0,
		phase = 0,
		quiet = 1, -- вес клипа idle: на нём своё дыхание
		clock = 0,
		air = 1, -- сила дыхания поверх действий
		target = nil :: Vector3?,
		watch = 0,
		watching = 0,
		yaw = 0,
		yawSpeed = 0,
		pitch = 0,
		pitchSpeed = 0,
		jawGoal = 0,
		jawNow = 0,
		glowNow = 0,
		light = nil :: PointLight?,
		tremor = { power = 0, till = 0, span = 1 },
		hooks = {} :: { [string]: Hook },
		cached = {} :: { [string]: number },
		told = {} :: { [string]: boolean },
	}, WalrusRig)
	for _, name in { "Chest", "Neck", "Head", "Jaw", "Throat", "Belly", "Moustache.L", "Moustache.R" } do
		self.cached[name] = set.index[name] or 0
	end
	local waist = set.index.Spine
	for i = 1, set.count do
		self.above[i] = i == waist or self.above[set.parents[i]] == true
	end
	for _, name in { "idle", "walk", "run" } do
		if not set.clips[name] then
			say(`в WalrusClips нет клипа «{name}»`)
		end
	end
	local rig = (self :: any) :: Rig
	if options and options.height then
		rig:resize(options.height)
	end
	ClipMath.fk(set, self.pose, self.world)
	return rig
end

-- Рост в стадах: по костям файла, а не по габаритам, поэтому руки и усы на размер не влияют.
function WalrusRig.resize(self: Rig, height: number)
	self.model:ScaleTo(self.born * height / (self.set.height * self.size))
	self:rescale()
end

function WalrusRig.rescale(self: Rig)
	local k = self.model:GetScale() / self.born
	if abs(k - self.lifted) < 1e-6 then
		return
	end
	-- ScaleTo тянет от своей точки: оси файла находим заново по главной части
	local grow = k / self.lifted
	for i, cf in self.offsets do
		self.offsets[i] = CFrame.new(cf.Position * grow) * cf.Rotation
	end
	self.lifted = k
	self.scale = self.size * k
	self:follow()
end

-- Модель мог подвинуть кто-то другой: оси файла всегда считаем от главной части.
function WalrusRig.follow(self: Rig)
	for i, p in self.parts do
		if p == self.root then
			self.frame = p.CFrame * self.offsets[i]:Inverse()
		end
	end
end

-- Поставить моржа: base — точка под ногами, LookVector — куда он смотрит.
function WalrusRig.place(self: Rig, base: CFrame)
	self:rescale()
	self.frame = base * BACK
	local at = table.create(#self.parts) :: { CFrame }
	for i, offset in self.offsets do
		at[i] = self.frame * offset
	end
	workspace:BulkMoveTo(self.parts, at, Enum.BulkMoveMode.FireCFrameChanged)
end

function WalrusRig.has(self: Rig, name: string): boolean
	return self.set.clips[name] ~= nil
end

local function planOf(clip: ClipMath.Clip, o: PlayOptions): ClipMath.Plan
	local plan: ClipMath.Plan
	if o.path then
		local real, at = {}, {}
		for i, knot in o.path do
			real[i], at[i] = knot[1], knot[2]
		end
		plan = { real = real, clip = at, ends = o.finish or real[#real] } :: ClipMath.Plan
	else
		plan = ClipMath.plan(clip, o)
	end
	if o.stay then
		plan.ends = math.huge
	end
	return plan
end

-- Начать клип. Повтор с теми же числами ничего не меняет, уточнённый hit или finish переносит удар без рывка.
-- Доигравший клип от повтора заново не начинается.
function WalrusRig.play(self: Rig, name: string, o: PlayOptions): boolean
	local clip = self.set.clips[name]
	if not clip then
		if not self.told[name] then
			self.told[name] = true
			say(`нет клипа «{name}»`)
		end
		return false
	end
	local fade = max(o.fade or FADE, 0.01)
	local list = if o.upper then self.over else self.layers
	local last = list[#list]
	if last and last.name == name and last.start == o.start then
		last.pace = o.rate
		if last.hit ~= o.hit or last.finish ~= o.finish then
			last.hit, last.finish = o.hit, o.finish
			last.plan = planOf(clip, o)
		end
		if last.leaving and self.now < last.plan.ends - 1 / last.out then
			last.leaving = false -- отпустили и тут же взяли снова
		end
		return true
	end
	local plan = planOf(clip, o)
	if self.now >= plan.ends then
		return true
	end
	table.insert(list, {
		name = name,
		clip = clip,
		plan = plan,
		start = o.start,
		hit = o.hit,
		finish = o.finish,
		weight = 0,
		rate = 1 / fade,
		out = 1 / fade,
		leaving = false,
		pace = o.rate,
		at = 0,
		gait = o.gait == true,
	})
	return true
end

local function release(list: { Layer }, fade: number?)
	for _, layer in list do
		if not layer.leaving then
			layer.leaving = true
			layer.out = 1 / max(fade or FADE, 0.01)
		end
	end
end

-- Вернуться к ходьбе и покою.
function WalrusRig.stop(self: Rig, fade: number?)
	release(self.layers, fade)
	release(self.over, fade)
end

-- Отпустить что-то одно: всё тело или только руки поверх шага.
function WalrusRig.rest(self: Rig, upper: boolean, fade: number?)
	release(if upper then self.over else self.layers, fade)
end

local function timeOf(self: Rig, l: Layer, now: number): number
	if l.gait then
		return self.phase * l.clip.seconds
	elseif l.pace then
		return l.at
	end
	return ClipMath.time(l.plan, now)
end

-- Что играет сверху и на какой секунде клипа: для звука и брызг.
function WalrusRig.playing(self: Rig, now: number): (string?, number)
	local last = self.layers[#self.layers]
	if last and not last.leaving then
		return last.name, timeOf(self, last, now)
	end
	return nil, 0
end

-- То же про руки поверх шага.
function WalrusRig.handling(self: Rig, now: number): (string?, number)
	local last = self.over[#self.over]
	if last and not last.leaving then
		return last.name, timeOf(self, last, now)
	end
	return nil, 0
end

-- Скорость по земле и поворот на месте. Поворот без шага тоже переступает.
function WalrusRig.locomotion(self: Rig, speed: number, turn: number?)
	self.speed = max(speed, min(abs(turn or 0), 2.5) * 0.9 * self.scale)
end

function WalrusRig.look(self: Rig, x: (number | Vector3)?, y: number?, z: number?, weight: number?)
	if type(x) == "number" then
		self.target = Vector3.new(x, y :: number, z :: number)
		self.watch = weight or 1
	elseif x then
		self.target = x
		self.watch = weight or 1
	else
		self.watch = 0
	end
end

function WalrusRig.jaw(self: Rig, amount: number)
	self.jawGoal = math.clamp(amount, 0, 1)
end

-- Живот светится изнутри: Сердце у него.
function WalrusRig.glow(self: Rig, amount: number)
	self.glowNow = amount
	local light = self.light
	if not light then
		local fresh = Instance.new("PointLight")
		fresh.Name = "Glow"
		fresh.Color = Color3.fromRGB(255, 196, 64)
		fresh.Range = 22
		fresh.Shadows = false
		fresh.Parent = self:attachment("Belly")
		self.light = fresh
		light = fresh
	end
	local on = light :: PointLight
	on.Brightness = 3 * amount
	on.Enabled = amount > 0.01
end

function WalrusRig.shake(self: Rig, power: number, seconds: number)
	self.tremor = { power = power, till = self.clock + seconds, span = max(seconds, 0.05) }
end

function WalrusRig.hook(self: Rig, name: string): Hook
	local hook = self.hooks[name]
	if not hook then
		local point = self.set.points[name]
		local bone = self.set.index[if point then point.bone else name]
		if not bone and not self.told[name] then
			self.told[name] = true
			say(`нет точки и кости «{name}»`)
		end
		local at = if point then point.at else { 0, 0, 0 }
		local fresh: Hook = { bone = bone or 1, x = at[1], y = at[2], z = at[3] }
		self.hooks[name] = fresh
		return fresh
	end
	return hook
end

-- Точка в осях файла.
function WalrusRig.inside(self: Rig, hook: Hook): CFrame
	local q, p, o, i = self.world.q, self.world.t, hook.bone * 4 - 3, hook.bone * 3 - 2
	local x, y, z = ClipMath.turn(q[o], q[o + 1], q[o + 2], q[o + 3], hook.x, hook.y, hook.z)
	local s = self.scale
	return CFrame.new((p[i] + x) * s, (p[i + 1] + y) * s, (p[i + 2] + z) * s, q[o], q[o + 1], q[o + 2], q[o + 3]) * BACK
end

-- Где сейчас кость или точка крепления: Mouth, Belly, Back, Crown, Eyes, Hand.L/R (ладонь), Cuff.L/R, Sole.L/R или имя кости.
function WalrusRig.where(self: Rig, name: string): CFrame
	return self.frame * self:inside(self:hook(name))
end

-- То же готовым Attachment: к нему крепят частицы, лучи, свет. Едет за костью после каждого step.
function WalrusRig.attachment(self: Rig, name: string): Attachment
	local hook = self:hook(name)
	local a = hook.attachment
	if not a then
		local fresh = Instance.new("Attachment")
		fresh.Name = "At" .. name
		fresh.Parent = self.root
		fresh.CFrame = self.root.CFrame:ToObjectSpace(self:where(name))
		hook.attachment = fresh
		a = fresh
	end
	return a :: Attachment
end

----------------------------------------------------------------------- кадр

-- Покой, шаг и бег одной фазой.
local function ground(self: Rig, dt: number)
	local set, clips, pose = self.set, self.set.clips, self.pose
	self.pace = approach(self.pace, self.speed, 14, dt)
	local idle, walk = clips.idle :: ClipMath.Clip?, clips.walk :: ClipMath.Clip?
	if idle then
		ClipMath.sample(set, idle, self.clock, pose)
	end
	self.quiet = 1
	if not walk then
		return
	end
	local gait = self.gait
	ClipMath.gait(self.pace, walk, clips.run, self.scale, gait)
	if gait.still >= 0.999 then
		self.phase = 0
		return
	end
	self.phase = (self.phase + gait.rate * dt) % 1
	self.quiet = gait.still
	if gait.run < 1 then
		ClipMath.sample(set, walk, self.phase * walk.seconds, self.other)
		ClipMath.mix(pose, self.other, 1 - gait.still)
	end
	if gait.run > 0 then
		ClipMath.sample(set, clips.run, self.phase * clips.run.seconds, self.other)
		ClipMath.mix(pose, self.other, gait.run)
	end
end

-- Действия поверх шага. Каждый следующий слой закрывает прежние, закрытые целиком снимаются.
local function actions(self: Rig, layers: { Layer }, upper: boolean, now: number, dt: number)
	local i, covered = 1, 0
	while i <= #layers do
		local l = layers[i]
		if not l.leaving and now >= l.plan.ends - 1 / l.out then
			l.leaving = true
		end
		l.weight = math.clamp(l.weight + (if l.leaving then -l.out else l.rate) * dt, 0, 1)
		l.at = (l.at + (l.pace or 0) * dt) % l.clip.seconds
		if l.leaving and l.weight <= 0 then
			table.remove(layers, i)
		else
			if l.weight >= 1 then
				covered = i
			end
			i += 1
		end
	end
	for _ = 1, covered - 1 do
		table.remove(layers, 1)
	end
	local pose, other = self.pose, self.other
	for _, l in layers do
		ClipMath.sample(self.set, l.clip, timeOf(self, l, now), other)
		if upper then
			-- ноги остаются свои
			for bone, mine in self.above do
				if not mine then
					local o, p = bone * 4 - 3, bone * 3 - 2
					table.move(pose.q, o, o + 3, o, other.q)
					table.move(pose.t, p, p + 2, p, other.t)
				end
			end
		end
		local w = smooth(0, 1, l.weight)
		ClipMath.mix(pose, other, w)
		self.quiet *= 1 - w
	end
end

local function living(self: Rig, dt: number)
	local set, pose, at = self.set, self.pose, self.cached
	-- дыхание поверх действий: у покоя оно своё
	local air = (1 - self.quiet) * self.air
	if air > 0.01 then
		local b = sin(self.clock * 1.7) * air
		if at.Chest > 0 then
			ClipMath.rotate(pose, at.Chest, -rad(0.9) * b, 0, 0)
		end
		if at.Belly > 0 then
			ClipMath.shift(pose, at.Belly, 0, 0.012 * b, 0.035 * b)
		end
	end

	self.jawNow = approach(self.jawNow, self.jawGoal, 16, dt)
	if self.jawNow > 0.002 then
		local j = self.jawNow
		if at.Jaw > 0 then
			ClipMath.rotate(pose, at.Jaw, rad(30) * j, 0, 0)
			ClipMath.shift(pose, at.Jaw, 0, -0.05 * j, 0)
		end
		if at.Throat > 0 then
			ClipMath.shift(pose, at.Throat, 0, -0.05 * j, 0.03 * j)
		end
		-- усы приподнимаются и расходятся: рот виден
		if at["Moustache.L"] > 0 then
			ClipMath.rotate(pose, at["Moustache.L"], -rad(9) * j, 0, rad(9) * j)
		end
		if at["Moustache.R"] > 0 then
			ClipMath.rotate(pose, at["Moustache.R"], -rad(9) * j, 0, -rad(9) * j)
		end
	end

	local left = self.tremor.till - self.clock
	if left > 0 and at.Chest > 0 and at.Head > 0 then
		local p = self.tremor.power * min(1, left / self.tremor.span * 2)
		local t = self.clock
		ClipMath.rotate(pose, at.Chest, rad(1.6) * p * sin(t * 61), 0, rad(1.8) * p * sin(t * 47 + 1))
		ClipMath.rotate(pose, at.Head, rad(2.2) * p * sin(t * 53 + 2), rad(1.8) * p * sin(t * 67), 0)
	end
	ClipMath.fk(set, pose, self.world)
end

local SHARES = { { "Chest", 0.2 }, { "Neck", 0.35 }, { "Head", 0.45 } }

local function gaze(self: Rig, dt: number)
	local head = self.cached.Head
	local target = self.target
	if head == 0 or not target then
		return
	end
	local set, world = self.set, self.world
	local i, o = head * 3 - 2, head * 4 - 3
	local p = self.frame:PointToObjectSpace(target) / self.scale
	local fx, fy, fz = ClipMath.turn(world.q[o], world.q[o + 1], world.q[o + 2], world.q[o + 3], 0, 0, 1)
	local yaw, pitch, w = ClipMath.aim(p.X - world.t[i], p.Y - world.t[i + 1], p.Z - world.t[i + 2], fx, fy, fz)
	self.watching = approach(self.watching, self.watch * w, 6, dt)
	-- вес внутри пружины: взгляд отпускается так же плавно, как берётся
	self.yaw, self.yawSpeed = ClipMath.spring(self.yaw, self.yawSpeed, yaw * self.watching, 11, dt)
	self.pitch, self.pitchSpeed = ClipMath.spring(self.pitch, self.pitchSpeed, pitch * self.watching, 11, dt)
	if abs(self.yaw) + abs(self.pitch) < 1e-4 then
		return
	end
	for _, share in SHARES do
		local bone = self.cached[share[1] :: string]
		local k = share[2] :: number
		if bone > 0 then
			-- наклон вокруг оси, поперечной взгляду: голова не заваливается набок
			local side = math.atan2(fx, fz) + self.yaw * k
			local ax, ay, az, aw = ClipMath.euler(0, side, 0)
			local bx, by, bz, bw = ClipMath.mul(ax, ay, az, aw, ClipMath.euler(self.pitch * k, 0, 0))
			local dx, dy, dz, dw = ClipMath.mul(bx, by, bz, bw, ClipMath.euler(0, self.yaw * k - side, 0))
			ClipMath.rotateWorld(set, self.pose, world, bone, dx, dy, dz, dw)
			ClipMath.fk(set, self.pose, world)
		end
	end
end

local function write(self: Rig)
	local q, t, s = self.pose.q, self.pose.t, self.scale
	local convert = ClipMath.convert
	for _, j in self.joints do
		local o, i = j.index * 4 - 3, j.index * 3 - 2
		j.bone.Transform = CFrame.new(convert(j.x, j.y, j.z, j.w, s, q[o], q[o + 1], q[o + 2], q[o + 3], t[i], t[i + 1], t[i + 2]))
	end
	local inverse = nil :: CFrame?
	for _, hook in self.hooks do
		local a = hook.attachment
		if a then
			inverse = inverse or self.root.CFrame:Inverse() * self.frame
			a.CFrame = (inverse :: CFrame) * self:inside(hook)
		end
	end
end

-- Раз в кадр. now — часы сервера, на них же start, hit и finish.
function WalrusRig.step(self: Rig, now: number, dt: number)
	self.clock += dt
	self.now = now
	self:rescale()
	self:follow()
	ground(self, dt)
	actions(self, self.layers, false, now, dt)
	actions(self, self.over, true, now, dt)
	living(self, dt)
	gaze(self, dt)
	write(self)
end

function WalrusRig.destroy(self: Rig)
	for _, j in self.joints do
		j.bone.Transform = CFrame.identity
	end
	for _, hook in self.hooks do
		if hook.attachment then
			(hook.attachment :: Attachment):Destroy()
		end
	end
	self.hooks = {}
	self.light = nil
end

type State = {
	model: Model,
	root: BasePart,
	set: ClipMath.Set,
	joints: { Joint },
	parts: { BasePart },
	offsets: { CFrame },
	lifted: number,
	born: number,
	size: number,
	scale: number,
	frame: CFrame,
	pose: ClipMath.Pose,
	other: ClipMath.Pose,
	world: ClipMath.Pose,
	layers: { Layer },
	over: { Layer },
	above: { boolean },
	now: number,
	gait: ClipMath.Gait,
	speed: number,
	pace: number,
	phase: number,
	quiet: number,
	clock: number,
	air: number,
	target: Vector3?,
	watch: number,
	watching: number,
	yaw: number,
	yawSpeed: number,
	pitch: number,
	pitchSpeed: number,
	jawGoal: number,
	jawNow: number,
	glowNow: number,
	light: PointLight?,
	tremor: { power: number, till: number, span: number },
	hooks: { [string]: Hook },
	cached: { [string]: number },
	told: { [string]: boolean },
}
export type Rig = setmetatable<State, typeof(WalrusRig)>

return WalrusRig
