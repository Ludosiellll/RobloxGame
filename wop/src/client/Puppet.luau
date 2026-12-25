--!strict
-- Боец на экране: детали набора по чертежу Rig, позы из Anim, пружины, взгляд и мимика. Всех двигает один BulkMoveTo в flush.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Anim = require("./Anim")
local Face = require("./Face")
local Rig = require("@game/ReplicatedStorage/Shared/Rig") :: any
local Ride = require("./Ride")

type Pose = { [string]: { number } }
type Act = { clip: string, t: number, speed: number, len: number, stay: boolean }
export type Puppet = {
	f: any, rig: any, family: string, model: Model, parts: { BasePart }, sizes: { Vector3 }, unit: number, unit0: number, still: string, k: number, F: { CFrame }, at0: CFrame,
	act: Act?, from: Pose?, fade: number, fadeT: number, pose: Pose, base: Pose, other: Pose, mix: Pose, phase: number, time: number, speed: number, want: number,
	target: Vector3?, yaw: number, pitch: number, face: any, moodName: string, mouth: string, blink: number, last: Vector3?, leanX: number, leanZ: number,
	sq: number, sqv: number, shown: number, shownK: number, shaking: number, glow: Highlight?, glowT: number, fly: boolean, free: boolean, gone: boolean, skip: number, seed: number,
	dist: number, go: Ride.Go, -- путь колёс и шаг верхового
}

local Puppet = {}
local sin, exp, min, max, clamp, deg = math.sin, math.exp, math.min, math.max, math.clamp, math.deg
local queueP: { BasePart }, queueC: { CFrame } = {}, {}
local count = 0

local function part(kit: Instance?, q: any): BasePart
	local from = kit and kit:FindFirstChild(q.part)
	local p: BasePart
	if from and from:IsA("BasePart") then
		p = from:Clone()
	else
		-- набора ещё нет: простая форма того же размера и цвета
		local plain = Instance.new("Part")
		plain.TopSurface, plain.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if q.shape ~= "box" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = plain
		end
		p = plain
	end
	p.Name = q.part
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.Color, p.Reflectance, p.Transparency = q.color, q.refl, q.trans
	p.Material = (Enum.Material :: any)[q.mat] or Enum.Material.SmoothPlastic
	-- тень только у крупных деталей: мелочь её не меняет, а стоит столько же
	p.CastShadow = q.trans < 0.3 and max(q.size.X, q.size.Y, q.size.Z) > 0.34
	return p
end

-- Кто стоит в той же папке: новый боец не берёт лицо и стойку последнего соседа своего роста.
local crowd: { [Instance]: { any } } = setmetatable({}, { __mode = "k" }) :: any
local function neighbour(parent: Instance, unit: number): any
	local list = crowd[parent] or {}
	for i = #list, 1, -1 do
		local x = list[i]
		if x.gone or x.model.Parent ~= parent then
			table.remove(list, i)
		elseif x.unit0 > unit * 0.8 then
			return x.rig
		end
	end
	return nil
end

local function lamp(P: Puppet): Highlight
	local h = P.glow
	if not h then
		local new = Instance.new("Highlight")
		new.OutlineTransparency, new.DepthMode = 1, Enum.HighlightDepthMode.Occluded
		new.Adornee = P.model
		new.Parent = P.model
		P.glow, h = new, new
	end
	return h :: Highlight
end
-- у невидимки виден лёгкий контур
local function outline(P: Puppet)
	local h = lamp(P)
	h.FillTransparency, h.OutlineTransparency, h.OutlineColor = 1, 0.35, Color3.fromRGB(214, 238, 255)
end

function Puppet.new(f: any, unit: number, parent: Instance): Puppet
	local R = Rig.build(f, neighbour(parent, unit))
	local kit = ReplicatedStorage:FindFirstChild("Kit")
	local model = Instance.new("Model")
	model.Name = "Puppet"
	local parts: { BasePart }, sizes: { Vector3 } = {}, {}
	for i, q in R.pieces do
		parts[i], sizes[i] = part(kit, q), q.size
		parts[i].Parent = model
	end
	local seed = math.random() * 9
	local P: Puppet = {
		f = f, rig = R, family = R.family, model = model, parts = parts, sizes = sizes, unit = unit * R.scale, unit0 = unit, still = Anim.stance(R.family, R.stance), k = 1, F = {}, at0 = CFrame.identity,
		act = nil, from = nil, fade = 0, fadeT = 0, pose = {}, base = {}, other = {}, mix = {}, phase = 0, time = seed, speed = 0, want = 0,
		target = nil, yaw = 0, pitch = 0, face = table.clone(Anim.face(R.mood)), moodName = R.mood, mouth = "", blink = seed % 3 + 1, last = nil, leanX = 0, leanZ = 0,
		sq = 0, sqv = 0, shown = 9, shownK = 1, shaking = 0, glow = nil, glowT = 0, fly = f.fly == true and not R.under and Anim.info(R.family, "fly").name == "fly", free = not parent:IsDescendantOf(Workspace), gone = false, skip = 0, seed = seed, dist = 0, go = {},
	}
	Rig.pose(R, {}, P.F)
	model.Parent = parent
	if R.ghost then
		outline(P)
	end
	local list = crowd[parent] or {}
	crowd[parent] = list
	table.insert(list, P)
	if #list > 4 then
		table.remove(list, 1)
	end
	return P
end

local function copy(from: Pose, to: Pose)
	for name, v in from do
		local o = to[name]
		if o then
			for i = 1, 6 do
				o[i] = v[i]
			end
		else
			to[name] = table.clone(v)
		end
	end
	for name, o in to do
		if not from[name] then
			for i = 1, 6 do
				o[i] = 0
			end
		end
	end
end

local function start(P: Puppet, act: Act?, fade: number)
	P.from = P.from or {}
	copy(P.pose, P.from :: Pose)
	P.act, P.fade, P.fadeT = act, fade, 0
end

-- Возвращает секунды до удара и всю длину с учётом скорости.
function Puppet.play(P: Puppet, clip: string, o: { speed: number?, fade: number?, hold: boolean? }?): (number, number)
	local opt = o or {} :: any
	local info = Anim.info(P.family, clip)
	local speed = max(0.05, opt.speed or 1)
	local now = P.act
	-- замах ведут каждый кадр: тот же клип заново не начинаем
	if not (now and now.clip == clip and now.stay and now.t < now.len and info.hold) then
		start(P, { clip = clip, t = 0, speed = speed, len = info.len, stay = opt.hold == true or info.hold or info.loop }, opt.fade or if info.hit > 0 then 0.06 else 0.12)
	end
	return info.hit / speed, info.len / speed
end
function Puppet.stop(P: Puppet)
	if P.act then
		start(P, nil, 0.18)
	end
end
function Puppet.look(P: Puppet, target: Vector3?)
	P.target = target
end
function Puppet.mood(P: Puppet, mood: string)
	P.moodName = mood
end
function Puppet.move(P: Puppet, speed: number)
	P.want = max(0, speed)
end
function Puppet.shake(P: Puppet, power: number)
	P.shaking = max(P.shaking, power)
end
-- сила 1 — сплющило на треть, потом пружинит
function Puppet.squash(P: Puppet, power: number)
	P.sqv += power * 7
end
function Puppet.scale(P: Puppet, k: number)
	P.k = max(0.01, k)
end
function Puppet.flash(P: Puppet, color: Color3?)
	if P.gone then
		return
	end
	local h = lamp(P)
	h.FillColor = color or Color3.new(1, 1, 1)
	h.FillTransparency = 0.1
	h.Enabled = true
	P.glowT = 0.14
end

local function walkPose(P: Puppet, dt: number): Pose
	P.speed += (P.want - P.speed) * (1 - exp(-dt * 11))
	local s = P.speed
	local still = if P.fly then "fly" else P.still
	local pose = Anim.sample(P.family, still, P.time, P.base)
	if P.rig.under then -- наездник сидит, шагает верховой
		P.phase = (P.phase + dt * max(0.6, min(1.7, s * 1.3)) * 1.25) % 1
		return pose
	end
	if s < 0.03 or P.fly or P.rig.glide then
		P.phase = 0
		return pose
	end
	-- шаг и бег идут одной фазой, поэтому ноги не путаются
	local walk, run = Anim.info(P.family, "walk"), Anim.info(P.family, "run")
	local fast = clamp(s - 1, 0, 1)
	P.phase = (P.phase + dt / (walk.len + (run.len - walk.len) * fast) * max(0.5, min(1, s))) % 1
	local go = Anim.sample(P.family, if fast < 0.5 then "walk" else "run", P.phase * (if fast < 0.5 then walk.len else run.len), P.other)
	return Anim.mix(pose, go, min(1, s * 1.4), P.mix)
end

local function add(pose: Pose, name: string, i: number, x: number)
	local v = pose[name]
	if not v then
		v = { 0, 0, 0, 0, 0, 0 }
		pose[name] = v
	end
	v[i] += x
end

local function mimic(P: Puppet, dt: number)
	local act = P.act
	local mood = act and Anim.mood(P.family, act.clip, act.t) or P.moodName
	P.blink -= dt
	local shut = mood ~= "dead" and mood ~= "scared" and P.blink < 0
	if P.blink < -0.11 then
		P.blink = 1.4 + (P.time * 7.13 + P.seed) % 3
	end
	local e, now = Anim.face(mood) :: any, P.face
	local k = 1 - exp(-dt * 20)
	for key, x in e do
		if type(x) == "number" then
			now[key] += (x - now[key]) * k
		end
	end
	now.mouth = e.mouth
	local lid = now.lid
	if shut then
		now.lid = 74
	end
	Face.apply(P.rig, P.pose, now, P.yaw * 0.35, P.pitch * 0.4)
	now.lid = lid
	local mouth = Face.mouth(P.rig, now)
	if mouth ~= P.mouth then -- видно один рот из четырёх
		P.mouth = mouth
		for i, q in P.rig.pieces do
			local tag = q.tag
			if tag and tag:sub(1, 6) == "mouth:" then
				P.parts[i].Transparency = if tag == "mouth:" .. mouth then 0 else 1
			end
		end
	end
end

local function gaze(P: Puppet, at: CFrame, dt: number)
	local yaw, pitch, act = 0, 0, P.act
	if P.target and not (act and (act.clip == "ko" or act.clip == "knockdown" or act.clip == "sleep")) then
		local to = at:PointToObjectSpace(P.target) - Vector3.new(0, P.rig.height * P.unit * 0.8, 0)
		yaw = clamp(deg(math.atan2(to.X, to.Z)), -72, 72)
		pitch = clamp(-deg(math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))), -30, 30)
	end
	local k = 1 - exp(-dt * 9)
	P.yaw += (yaw - P.yaw) * k
	P.pitch += (pitch - P.pitch) * k
	-- в ударе голову ведёт клип
	local w = if act and Anim.info(P.family, act.clip).hit > 0 then 0.25 else 0.7
	if P.rig.index.head then
		add(P.pose, "head", 2, P.yaw * w)
		add(P.pose, "head", 1, P.pitch * w)
	end
end

-- at — ступни бойца в мире и куда он смотрит (+Z).
function Puppet.step(P: Puppet, at: CFrame, dt: number)
	if P.gone then
		return
	end
	P.time += dt
	local act = P.act
	if act then
		act.t += dt * act.speed
		if act.t >= act.len and not act.stay then
			start(P, nil, 0.18)
			act = nil
		end
	end
	local pose: Pose = if act then Anim.sample(P.family, act.clip, act.t, P.other) else walkPose(P, dt)
	if P.rig.under then
		local go = P.go
		P.dist += dt * P.speed * 3.2
		go.speed, go.phase, go.dist, go.time = if act then 0 else P.speed, P.phase, P.dist, P.time
		pose = Ride.pose(P.rig, if act then act.clip else P.still, if act then act.t else P.time, pose, go)
	end
	P.fadeT += dt
	local from = P.from
	if from and P.fadeT < P.fade then
		local k = P.fadeT / P.fade
		Anim.mix(from, pose, k * k * (3 - 2 * k), P.pose)
	else
		copy(pose, P.pose)
	end
	if P.f.limp then -- сбой «забыл про кости»
		for name, v in P.pose do
			if name:match("^arm") or name:match("^fore") or name == "head" or name == "neck" or name == "torso" then
				for i = 1, 3 do
					v[i] = v[i] * 0.25 + sin(P.time * 5 + i * 2 + #name) * 14
				end
			end
		end
	end
	gaze(P, at, dt)
	mimic(P, dt)

	-- наклон от скорости, дрожь, пружина сплющивания
	local here = at.Position
	local last = P.last or here
	P.last = here
	if dt > 0 then
		local v = at:VectorToObjectSpace(here - last) / dt / max(P.unit, 0.1)
		if v.Magnitude > 60 then
			v = Vector3.zero
		end
		local k = 1 - exp(-dt * 10)
		P.leanX += (clamp(v.Z * 1.3, -14, 16) - P.leanX) * k
		P.leanZ += (clamp(v.X * -1.6, -14, 14) - P.leanZ) * k
		for _ = 1, 2 do -- два полушага: пружина не взрывается на слабом телефоне
			local h = min(dt, 0.05) / 2
			P.sqv += (-P.sq * 420 - P.sqv * 17) * h
			P.sq += P.sqv * h
		end
		P.shaking *= exp(-dt * 9)
	end
	local base = if P.rig.under then "m:root" else "root"
	add(P.pose, base, 1, P.leanX)
	add(P.pose, base, 3, P.leanZ)
	if P.shaking > 0.01 then
		add(P.pose, "hip", 4, sin(P.time * 91) * P.shaking * 0.09)
		add(P.pose, "hip", 6, sin(P.time * 73 + 1) * P.shaking * 0.07)
		add(P.pose, "head", 3, sin(P.time * 83 + 2) * P.shaking * 6)
	end
	if P.glowT > 0 and P.glow then
		P.glowT -= dt
		P.glow.FillTransparency = 1 - 0.9 * max(0, P.glowT / 0.14)
		P.glow.Enabled = P.glowT > 0 or P.rig.ghost == true
	end
	P.at0 = at

	-- далёких двигаем через раз
	if not P.free and dt > 0 then
		local cam = Workspace.CurrentCamera
		if cam and (cam.CFrame.Position - here).Magnitude > 170 then
			P.skip = (P.skip + 1) % 3
			if P.skip ~= 0 then
				return
			end
		end
	end
	local F = Rig.pose(P.rig, P.pose, P.F)
	local u = P.unit * P.k
	local sq = clamp(P.sq, -0.32, 0.4)
	local sy, sx = 1 - sq, 1 + sq * 0.5
	local resize = math.abs(sq - P.shown) > 0.012 or P.k ~= P.shownK
	if resize then
		P.shown, P.shownK = sq, P.k
	end
	local parts, sizes, free = P.parts, P.sizes, P.free
	for i, q in P.rig.pieces do
		local cf = F[q.node] * q.cf
		local p = cf.Position
		local world = at * (CFrame.new(p.X * sx * u, p.Y * sy * u, p.Z * sx * u) * cf.Rotation)
		if resize then
			local s = sizes[i]
			local function along(v: Vector3): number
				local y = v.Y * v.Y
				return (sx + (sy - sx) * y) * u
			end
			parts[i].Size = Vector3.new(s.X * along(cf.RightVector), s.Y * along(cf.UpVector), s.Z * along(cf.LookVector))
		end
		if free then
			parts[i].CFrame = world
		else
			count += 1
			queueP[count], queueC[count] = parts[i], world
		end
	end
end

-- Один раз за кадр после всех step.
function Puppet.flush()
	if count > 0 then
		for i = #queueP, count + 1, -1 do
			queueP[i], queueC[i] = nil :: any, nil :: any
		end
		Workspace:BulkMoveTo(queueP, queueC, Enum.BulkMoveMode.FireCFrameChanged)
		count = 0
	end
end

-- Точка крепления (hand, top, back…) или узел (torso, head…) в мире.
local PAIR: { [string]: string } = { hands = "hand", shoulder = "shoulderR", feet = "footR", ear = "earR" }
function Puppet.at(P: Puppet, name: string): CFrame
	local m, node = P.rig.mounts[PAIR[name] or name], P.rig.index[name]
	local cf = if m then P.F[m.node] * m.cf elseif node then P.F[node] else P.F[P.rig.index.torso or P.rig.index.hip or 1]
	local u = P.unit * P.k
	return P.at0 * (CFrame.new(cf.Position * u) * cf.Rotation)
end

-- Рассыпать: детали уходят из модели к тому, кто позвал.
function Puppet.shatter(P: Puppet): { BasePart }
	local out = {}
	if P.gone then
		return out
	end
	P.gone = true
	local parent = P.model.Parent
	for i = count, 1, -1 do -- в очереди кадра могли остаться его детали
		if queueP[i].Parent == P.model then
			queueP[i].CFrame = queueC[i]
			queueP[i], queueC[i] = queueP[count], queueC[count]
			count -= 1
		end
	end
	for _, p in P.parts do
		if p.Transparency < 0.95 then
			p.Parent = parent
			table.insert(out, p)
		end
	end
	P.model:Destroy()
	return out
end

function Puppet.destroy(P: Puppet)
	if not P.gone then
		P.gone = true
		for i = count, 1, -1 do
			if queueP[i].Parent == P.model then
				queueP[i], queueC[i] = queueP[count], queueC[count]
				count -= 1
			end
		end
		P.model:Destroy()
	end
end

return Puppet
