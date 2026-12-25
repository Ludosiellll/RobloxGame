--!strict
-- Боец на экране: детали набора по чертежу Rig, позы из Anim, пружины, взгляд и мимика. Всех двигает один BulkMoveTo в flush.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Anim = require("./Anim")
local Face = require("./Face")
local Doll = require("@game/ReplicatedStorage/Shared/rig/Doll") :: any
local Rig = require("@game/ReplicatedStorage/Shared/Rig") :: any
local Ride = require("./Ride")

type Pose = { [string]: { number } }
type Act = { clip: string, t: number, speed: number, len: number, stay: boolean }
export type Puppet = {
	f: any, rig: any, family: string, model: Model, full: number, parts: { BasePart }, sizes: { Vector3 }, unit: number, unit0: number, still: string, k: number, F: { CFrame }, at0: CFrame,
	act: Act?, from: Pose?, fade: number, fadeT: number, pose: Pose, base: Pose, other: Pose, mix: Pose, phase: number, time: number, speed: number, want: number,
	target: Vector3?, yaw: number, pitch: number, face: any, moodName: string, mouth: string, closed: boolean?, blink: number, last: Vector3?, leanX: number, leanZ: number,
	sq: number, sqv: number, shown: number, shownK: number, shaking: number, glow: Highlight?, glowT: number, fly: boolean, free: boolean, gone: boolean, skip: number, seed: number,
	dist: number, go: Ride.Go, -- путь колёс и шаг верхового
}

local Puppet = {}
local sin, exp, min, max, clamp, deg = math.sin, math.exp, math.min, math.max, math.clamp, math.deg
local queueP: { BasePart }, queueC: { CFrame } = {}, {}
local count = 0

-- Модель, слепленная Roblox по словам игрока: сервер кладёт её в Dreams и старые убирает.
local hidden: { [string]: boolean } = {} -- на что пожаловались: эту модель больше не берём
local function dream(key: string?): Instance?
	if not key or hidden[key] then
		return nil
	end
	local folder = ReplicatedStorage:FindFirstChild("Dreams")
	return folder and folder:FindFirstChild(key)
end

-- Примерка: копии частей ставим высоко над миром и светим в них лучами. Одна модель — один раз.
-- Сетка едет к игроку отдельно от модели. Пока лучи попали не во все части, посадка черновая — по коробкам:
-- копии ждут сетку, chase повторяет лучи и пересаживает тех, кто уже стоит.
type Try = { f: any, kind: string, parts: { [string]: any }, casts: { [string]: any }, clones: { [string]: BasePart }, hit: number, used: number, all: number, tries: number, due: number, who: { [any]: boolean } }
local SKY = Vector3.new(0, 6000, 0)
local AGAIN, TRIES = 0.4, 20 -- раз в столько секунд и не больше стольких раз
local fitted: { string } = {}
local rough: { [string]: boolean } = {} -- посадка в Doll.seats черновая
local trying: { [string]: Try } = {}
local clock, chasing = 0, false
local chase: () -> ()

-- светим в те части, что ещё не отвечали; лучей по пять с трёх сторон, чтобы не промахнуться мимо согнутой руки
local function probe(x: Try)
	for name, p in x.clones do
		local q = x.parts[name]
		if q.cast then
			continue
		end
		local s: Vector3, cast = q.size, x.casts[name]
		for _, d in { { 0, 0 }, { 0.25, 0.25 }, { -0.25, 0.25 }, { 0.25, -0.25 }, { -0.25, -0.25 } } do
			local a, b = d[1], d[2]
			if cast(Vector3.new(a * s.X, b * s.Y, -s.Z), Vector3.new(0, 0, 2 * s.Z)) or cast(Vector3.new(a * s.X, s.Y, b * s.Z), Vector3.new(0, -2 * s.Y, 0)) or cast(Vector3.new(s.X, a * s.Y, b * s.Z), Vector3.new(-2 * s.X, 0, 0)) then
				q.cast = cast
				x.hit += 1
				break
			end
		end
	end
end
local function measure(key: string, x: Try): boolean
	local ok, seat = pcall(Doll.measure, x.parts, x.kind, x.f.way, x.f.face)
	if not ok or not seat then
		warn("кукла не собралась", key, seat)
		return false
	end
	if not Doll.seats[key] then
		table.insert(fitted, key)
	end
	Doll.seats[key], x.used = seat, x.hit
	rough[key] = if x.hit < x.all then true else nil
	if #fitted > 60 then
		local old = table.remove(fitted, 1) :: string
		Doll.seats[old], rough[old] = nil, nil
	end
	return true
end
local function drop(x: Try)
	for _, p in x.clones do
		p:Destroy()
	end
end
local function fit(f: any)
	local key: string = f.dream
	if trying[key] or Doll.seats[key] and not rough[key] then
		return
	end
	local model = dream(key)
	if not model or not model:FindFirstChild("body") then
		return
	end
	local kind = model:GetAttribute("kind")
	local x: Try = { f = f, kind = if type(kind) == "string" then kind else "thing", parts = {}, casts = {}, clones = {}, hit = 0, used = 0, all = 0, tries = 1, due = clock + AGAIN, who = {} }
	for _, from in model:GetChildren() do
		if from:IsA("BasePart") then
			local p = from:Clone()
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = true, false, false, true, 1
			p.CFrame = CFrame.new(SKY + Vector3.new(x.all * 60, 0, 0))
			p.Parent = Workspace
			local home, only = p.Position, RaycastParams.new()
			only.FilterType, only.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { p }
			x.all += 1
			x.clones[from.Name] = p
			x.parts[from.Name] = { at = from.Position, size = from.Size, cast = nil }
			x.casts[from.Name] = function(at: Vector3, way: Vector3): (Vector3?, Vector3?)
				local hit = Workspace:Raycast(home + at, way, only)
				if hit then
					return hit.Position - home, hit.Normal
				end
				return nil, nil
			end
		end
	end
	probe(x)
	local ok = (x.hit < x.all and Doll.seats[key] ~= nil) or measure(key, x) -- черновая уже есть — второй такой же не считаем
	if not ok or x.hit == x.all then
		drop(x)
		return
	end
	trying[key] = x
	if not chasing then
		chasing = true
		task.spawn(chase)
	end
end
Doll.find = fit

local function part(kit: Instance?, q: any): BasePart
	local home = if q.dream then dream(q.dream) else kit
	local from = home and home:FindFirstChild(q.part)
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
local alive: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- все бойцы на экране: Puppet.hide ищет среди них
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

local function assemble(R: any, model: Model): ({ BasePart }, { Vector3 })
	local kit = ReplicatedStorage:FindFirstChild("Kit")
	local parts: { BasePart }, sizes: { Vector3 } = {}, {}
	for i, q in R.pieces do
		parts[i], sizes[i] = part(kit, q), q.size
		parts[i].Parent = model
	end
	return parts, sizes
end
-- модель примерили, а сервер её уже убрал: собираем запасное тело
local function draw(f: any, near: any): any
	if f.dream and Doll.seats[f.dream] and not dream(f.dream) then
		f = table.clone(f)
		f.dream = nil
	end
	return Rig.build(f, near)
end

-- тело стоит на черновой посадке: chase пересадит, когда приедут сетки
local function await(P: Puppet)
	local x = P.rig.doll and trying[P.f.dream]
	if x then
		x.who[P] = true
	end
end

function Puppet.new(f: any, unit: number, parent: Instance): Puppet
	local R = draw(f, neighbour(parent, unit))
	local family = Anim.of(R, f.way)
	local model = Instance.new("Model")
	model.Name = "Puppet"
	local parts, sizes = assemble(R, model)
	local seed = math.random() * 9
	local P: Puppet = {
		f = f, rig = R, full = #parts, family = family, model = model, parts = parts, sizes = sizes, unit = unit * R.scale, unit0 = unit, still = Anim.stance(family, R.stance), k = 1, F = {}, at0 = CFrame.identity,
		act = nil, from = nil, fade = 0, fadeT = 0, pose = {}, base = {}, other = {}, mix = {}, phase = 0, time = seed, speed = 0, want = 0,
		target = nil, yaw = 0, pitch = 0, face = table.clone(Anim.face(R.mood)), moodName = R.mood, mouth = "", closed = nil, blink = seed % 3 + 1, last = nil, leanX = 0, leanZ = 0,
		sq = 0, sqv = 0, shown = 9, shownK = 1, shaking = 0, glow = nil, glowT = 0, fly = f.fly == true and not R.under and Anim.info(family, "fly").name == "fly", free = not parent:IsDescendantOf(Workspace), gone = false, skip = 0, seed = seed, dist = 0, go = {},
	}
	alive[P] = true
	await(P)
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

-- Детали бойца могли остаться в очереди кадра. settle — поставить их на место, прежде чем отдать.
local function unqueue(P: Puppet, settle: boolean)
	for i = count, 1, -1 do
		if queueP[i].Parent == P.model then
			if settle then
				queueP[i].CFrame = queueC[i]
			end
			queueP[i], queueC[i] = queueP[count], queueC[count]
			count -= 1
		end
	end
end

-- Подмена тела на ходу (письмо swap): клип, секунда, взгляд, рост и место прежние. f — новый вид; ждёт модель не дольше секунды, нет её — запасное тело.
-- Старые детали уходят в тот же миг, когда готовы новые. false — бойца уже нет.
function Puppet.swap(P: Puppet, f: any): boolean
	if f.dream and not hidden[f.dream] and not dream(f.dream) then
		local folder = ReplicatedStorage:FindFirstChild("Dreams")
		if folder then
			folder:WaitForChild(f.dream, 1)
		end
	end
	if P.gone then
		return false
	end
	local R = draw(f, nil)
	unqueue(P, false)
	local old = P.parts
	P.parts, P.sizes = assemble(R, P.model)
	for _, p in old do
		p:Destroy()
	end
	local family = Anim.of(R, f.way)
	P.f, P.rig, P.family, P.still, P.unit, P.F = f, R, family, Anim.stance(family, R.stance), P.unit0 * R.scale, {}
	P.fly = f.fly == true and not R.under and Anim.info(family, "fly").name == "fly"
	P.moodName, P.mouth, P.closed, P.shown, P.full = R.mood, "", nil, 9, #P.parts
	await(P)
	P.from, P.base, P.other, P.mix = nil, {}, {}, {}
	local act = P.act
	if act then -- у нового тела тот же клип может быть длиннее или короче: держим долю
		local len = Anim.info(family, act.clip).len
		act.t, act.len = act.t * len / max(act.len, 0.01), len
	end
	if R.ghost then
		outline(P)
	end
	Puppet.step(P, P.at0, 0)
	return true
end

-- Письмо ("hide", ключ): модель спрятана до конца игры, кто в ней — тут же в запасном теле, поза прежняя.
function Puppet.hide(key: string)
	hidden[key] = true
	for P in table.clone(alive) do
		if not P.gone and P.f.dream == key then
			Puppet.swap(P, P.f)
		end
	end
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
	if P.rig.flat then -- у куклы век нет: открытый глаз меняем на закрытый
		local closed = shut or Face.shut(P.rig, now)
		if closed ~= P.closed then
			P.closed = closed
			for i, q in P.rig.pieces do
				if q.tag == "open" or q.tag == "shut" then
					P.parts[i].Transparency = if (q.tag == "shut") == closed then q.trans else 1
				end
			end
		end
	end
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

-- Пересадить на точную посадку: детали, поза, клип и настроение прежние, меняются места и размеры.
local function reseat(P: Puppet)
	local was = P.rig
	local R = Rig.build(P.f, nil)
	if not R.doll or R.family ~= was.family then
		return
	end
	local old: { [string]: { number } } = {}
	local function name(rig: any, q: any): string
		return rig.nodes[q.node].name .. "/" .. q.part
	end
	for i, q in was.pieces do
		local n = name(was, q)
		old[n] = old[n] or {}
		table.insert(old[n], i)
	end
	local kit, cut = ReplicatedStorage:FindFirstChild("Kit"), #P.parts < P.full -- cut: Lite убрал лишнее, назад не возвращаем
	local pieces, parts, sizes = {}, {}, {}
	for _, q in R.pieces do
		local list = old[name(R, q)]
		local i = list and table.remove(list, 1)
		if i then
			q.tag = was.pieces[i].tag
			table.insert(parts, P.parts[i])
		elseif cut then
			continue
		else
			local p = part(kit, q)
			p.Parent = P.model
			table.insert(parts, p)
			P.mouth, P.closed = "", nil
		end
		table.insert(pieces, q)
		table.insert(sizes, q.size)
	end
	unqueue(P, false)
	for _, list in old do
		for _, i in list do
			P.parts[i]:Destroy()
		end
	end
	R.pieces, R.mood, R.stance = pieces, was.mood, was.stance
	P.rig, P.parts, P.sizes, P.F, P.unit, P.shown = R, parts, sizes, {}, P.unit0 * R.scale, 9
	P.full = if cut then #parts + 1 else #parts
	Puppet.step(P, P.at0, 0)
	unqueue(P, true) -- размер уже новый, место — в этом же кадре
end

-- Один на всех: за кадр не больше одной модели. Ждём, пока на экране есть хоть один такой боец.
chase = function()
	while next(trying) do
		local key: string, x: Try = "", nil :: any
		for k, v in trying do
			if not x or v.due < x.due then
				key, x = k, v
			end
		end
		clock += task.wait(max(0, x.due - clock))
		local here = false
		for P in x.who do
			if P.gone or not P.model.Parent or not P.rig.doll or P.f.dream ~= key then
				x.who[P] = nil
			else
				here = true
			end
		end
		local done = not here
		if here then
			x.tries += 1
			x.due = clock + AGAIN
			probe(x)
			done = x.hit == x.all or x.tries >= TRIES
			if done and x.hit > x.used and measure(key, x) then -- не все ответили и за двадцать раз — берём, сколько есть
				for P in table.clone(alive) do
					if not P.gone and P.rig.doll and P.f.dream == key then
						local ok, err = pcall(reseat, P)
						if not ok then
							warn("кукла не пересела", key, err)
						end
					end
				end
			end
		end
		if done then
			trying[key] = nil
			drop(x)
		end
	end
	chasing = false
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
	alive[P] = nil
	unqueue(P, true)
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
		P.gone, alive[P] = true, nil
		unqueue(P, false)
		P.model:Destroy()
	end
end

return Puppet
