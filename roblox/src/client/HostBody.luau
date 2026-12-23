--!strict
-- Морж из простых тел, пока нет настоящей модели. Рост 13, начало координат между ступнями, лицом к −z.
-- Суставы — дерево, каждая часть жёстко сидит на своём суставе. Все координаты — в позе покоя.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Batch = require("./Batch")
local HostPose = require("./HostPose")
local Shapes = require("./Shapes")

type Spec = Shapes.Spec
type Pose = HostPose.Pose

export type Body = {
	model: Model,
	hand: CFrame, -- правая ладонь
	handLeft: CFrame,
	mouth: CFrame,
	belly: CFrame,
	pose: (self: Body, base: CFrame, pose: Pose, dt: number, speed: number, seated: boolean) -> (),
	buttons: (self: Body, count: number) -> CFrame?,
	loud: (self: Body, on: boolean) -> (),
	gold: (self: Body, amount: number) -> (),
}

local HostBody = {}

local C = Look.color
local SKIN = C.slate
local SKIN_DARK = C.slateDark
local PATCH = Color3.fromRGB(170, 155, 146)
local PANTS = C.teal
local BOOT = Color3.fromRGB(88, 62, 48)
local OCHRE_LIGHT = Color3.fromRGB(226, 178, 86)
local IVORY = Color3.fromRGB(240, 230, 205)
local EYE = Color3.fromRGB(242, 168, 60)
local EYE_LOUD = Color3.fromRGB(150, 255, 240)

local box, egg, ball, rod = Shapes.box, Shapes.egg, Shapes.ball, Shapes.rod
local rad, abs, max, min = math.rad, math.abs, math.max, math.min

local JOINTS: { { any } } = {
	{ "hips", nil, 0, 5.4, 0.1 },
	{ "spine", "hips", 0, 5.9, 0.2 },
	{ "belly", "spine", 0, 7.4, -0.3 },
	{ "chest", "spine", 0, 9.2, -0.1 },
	{ "head", "spine", 0, 10.3, -0.4 },
	{ "lids", "head", 0, 11.75, -2.2 },
	{ "jaw", "head", 0, 10.9, -0.9 },
	{ "armL", "spine", -2.9, 9.8, 0.2 },
	{ "armR", "spine", 2.9, 9.8, 0.2 },
	{ "foreL", "armL", -4.05, 7.5, 0 },
	{ "foreR", "armR", 4.05, 7.5, 0 },
	{ "legL", "hips", -1.75, 4.6, 0.1 },
	{ "legR", "hips", 1.75, 4.6, 0.1 },
	{ "footL", nil, -2.1, 1.7, 0.1 },
	{ "footR", nil, 2.1, 1.7, 0.1 },
	{ "tailL", "hips", -1.6, 6.1, 1.9 },
	{ "tailR", "hips", 1.6, 6.1, 1.9 },
	{ "skirtL", "hips", -3, 6.1, -0.4 },
	{ "skirtR", "hips", 3, 6.1, -0.4 },
	{ "tassel", "hips", 1.05, 5.7, -2.5 },
}

-- Спина плаща — яйцо; волна лежит на его поверхности.
local BACK = { y = 8, z = 1, rx = 3.35, ry = 3.75, rz = 1.75 }
local function onBack(x: number, y: number): number
	return BACK.z + BACK.rz * math.sqrt(max(0.05, 1 - (x / BACK.rx) ^ 2 - ((y - BACK.y) / BACK.ry) ^ 2))
end

local function wave(add: (joint: string, spec: Spec) -> ())
	-- {x, y, ширина, высота, поворот}: длинный склон слева, гребень, завиток вправо
	local strokes = {
		{ -2.15, 7.65, 1.1, 0.4, 8 },
		{ -1.35, 7.85, 1.2, 0.75, 14 },
		{ -0.6, 8.1, 1.1, 1.25, 20 },
		{ 0.1, 8.35, 1, 1.75, 18 },
		{ 0.75, 7.85, 1, 0.85, 0 },
		{ 1.5, 7.65, 1.1, 0.45, -6 },
		{ 2.2, 7.6, 0.8, 0.28, -8 },
		{ 0.55, 9.3, 0.9, 0.5, 24 },
		{ 1.15, 9.4, 0.65, 0.42, -14 },
		{ 1.5, 9.1, 0.4, 0.5, -10 },
		{ 1.32, 8.78, 0.42, 0.26, 24 },
	}
	for _, s in strokes do
		local yaw = math.deg(math.asin(math.clamp(s[1] / BACK.rx, -1, 1))) * 0.55
		local pitch = -math.deg(math.asin(math.clamp((s[2] - BACK.y) / BACK.ry, -1, 1))) * 0.6
		add("spine", Shapes.named(box(s[3], s[4], 0.22, s[1], s[2], onBack(s[1], s[2]), C.tealDark, pitch, yaw, s[5]), "wave"))
	end
end

local function sides(add: (joint: string, spec: Spec) -> (), s: number)
	local side = if s > 0 then "R" else "L"
	local function put(joint: string, spec: Spec)
		add(joint .. side, spec)
	end
	-- ботинок с пряжкой
	put("foot", box(2.35, 0.5, 3.9, s * 2.15, 0.25, -0.35, C.leather))
	put("foot", egg(2.5, 1.9, 2.6, s * 2.15, 1.05, -1.1, BOOT))
	put("foot", egg(2.3, 2.1, 2.7, s * 2.15, 1.2, 0.35, BOOT))
	put("foot", rod(2.2, 2.2, s * 2.12, 2.25, 0.15, BOOT))
	put("foot", box(1.4, 0.95, 0.24, s * 2.12, 2.4, -0.98, C.gold))
	put("foot", box(0.9, 0.5, 0.28, s * 2.12, 2.4, -1, C.leather))
	put("leg", egg(2.9, 4, 3.3, s * 1.75, 3.75, 0.1, PANTS))
	-- рука: рукав, отворот, кисть с пальцами
	put("arm", egg(2.6, 4.2, 2.9, s * 3.5, 8.65, 0.15, C.ochre, 0, 0, s * 25))
	put("arm", rod(2.55, 1.05, s * 4.1, 7.35, 0.05, C.leather, 0, 0, s * 16))
	put("arm", egg(2.75, 0.8, 2.75, s * 4, 7.75, 0.05, C.leather, 0, 0, s * 16))
	put("fore", egg(1.8, 2.8, 1.95, s * 4.25, 6.35, -0.05, SKIN, 0, 0, s * 6))
	put("fore", egg(1.9, 1.9, 1.6, s * 4.4, 5.1, -0.2, SKIN))
	put("fore", egg(0.65, 1.2, 0.7, s * 3.6, 5.05, -0.7, SKIN, 20, 0, s * -18))
	for i = -1, 1 do
		put("fore", egg(0.6, 1.25, 0.66, s * (4.4 + i * 0.52), 4.35, -0.42, SKIN, 24, 0, 0))
	end
	-- полы плаща
	add("spine", egg(2.3, 7.2, 4.6, s * 2.55, 7.75, 0, C.ochre))
	add("spine", box(1.5, 6.9, 0.45, s * 2.55, 7.4, -1.85, C.ochre, 0, s * -32, 0))
	add("spine", box(0.75, 3.1, 0.3, s * 1.95, 9.05, -2.12, OCHRE_LIGHT, -10, s * -32, s * -13))
	add("spine", egg(3.2, 2.5, 3.2, s * 2.5, 10, 0.35, C.ochre))
	put("skirt", box(1.75, 3.3, 0.45, s * 2.75, 4.4, -1.65, C.ochre, 0, s * -28, s * 3))
	put("skirt", box(0.5, 3.4, 3.4, s * 3.4, 4.4, 0.1, C.ochre, 0, 0, s * 6))
	put("skirt", box(1.1, 0.75, 0.2, s * 2.85, 4.9, -1.98, C.ochreDark, 0, s * -28, 0))
	put("tail", box(3.3, 3.6, 0.5, s * 1.62, 4.35, 2.2, C.ochre, -5, s * 8, 0))
	put("tail", box(3.2, 0.35, 0.56, s * 1.62, 2.7, 2.35, C.ochreDark, -5, s * 8, 0))
	-- воротник
	add("spine", box(0.85, 1.7, 2.9, s * 1.75, 10.85, -0.05, C.leather, 0, s * -10, s * 22))
	add("spine", box(1.2, 2, 0.4, s * 1.75, 10, -1.95, C.leather, -14, s * -30, s * -16))
	-- лицо
	add("head", egg(1.45, 0.5, 0.8, s * 0.66, 12.1, -2.12, SKIN_DARK, 0, 0, s * 15))
	add("head", Shapes.named(ball(0.56, s * 0.7, 11.72, -2.26, EYE), "eye"))
	add("head", ball(0.27, s * 0.68, 11.72, -2.46, C.ink))
	add("lids", egg(0.78, 0.66, 0.6, s * 0.7, 11.75, -2.28, SKIN_DARK))
	add("head", egg(1.9, 1.15, 1.3, s * 0.74, 10.95, -2.4, C.rope, 0, 0, s * -14))
	add("head", egg(1.2, 1, 1, s * 1.15, 10.55, -2.2, C.ropeDark, 0, 0, s * -30))
	add("head", rod(0.68, 0.55, s * 0.74, 10.2, -2.35, C.gold))
	add("head", egg(0.62, 1.7, 0.62, s * 0.75, 9.45, -2.32, IVORY, 0, 0, s * 2))
	add("head", egg(0.4, 1.1, 0.4, s * 0.71, 8.8, -2.22, IVORY, -8, 0, s * -4))
end

local function specs(): { [string]: { Spec } }
	local out: { [string]: { Spec } } = {}
	local function add(joint: string, spec: Spec)
		local list = out[joint] or {}
		out[joint] = list
		table.insert(list, spec)
	end
	add("hips", egg(5.4, 3.4, 4.4, 0, 5, 0.1, PANTS))
	add("belly", egg(5.3, 5.7, 5, 0, 7.4, -0.35, SKIN))
	add("belly", Shapes.named(egg(4.5, 4, 4.2, 0, 7.1, -1.02, PATCH), "patch"))
	add("chest", egg(5, 3.5, 4, 0, 9.3, -0.2, SKIN))
	add("chest", egg(3.7, 2.5, 3.5, 0, 10.35, -0.35, SKIN))
	-- канат вместо пояса: видна передняя дуга
	for i = -4, 4 do
		local a = i * 24
		local x, z = 2.85 * math.sin(rad(a)), -2.6 * math.cos(rad(a))
		add("hips", egg(1.35, 0.62, 0.62, x, 5.75 + 0.05 * (i % 2), z, if i % 2 == 0 then C.rope else C.ropeDark, 0, -a, 14))
	end
	add("tassel", egg(1, 0.95, 0.8, 1.05, 5.75, -2.7, C.rope))
	add("tassel", rod(0.34, 1.9, 0.8, 4.7, -2.72, C.rope, 0, 0, -4))
	add("tassel", rod(0.34, 2.2, 1.35, 4.55, -2.72, C.ropeDark, 0, 0, 5))
	add("tassel", egg(0.55, 0.8, 0.55, 0.72, 3.6, -2.72, C.rope))
	add("tassel", egg(0.55, 0.8, 0.55, 1.45, 3.3, -2.72, C.ropeDark))
	-- плащ сзади
	add("spine", egg(BACK.rx * 2, BACK.ry * 2, BACK.rz * 2, 0, BACK.y, BACK.z, C.ochre))
	add("spine", box(0.12, 4.6, 0.12, 0, 6.4, 2.62, C.ochreDark, 8, 0, 0))
	add("spine", egg(5, 1.9, 2.4, 0, 10.95, 0.85, C.leather))
	wave(add)
	for i, y in { 8.6, 7.3, 6 } do
		add("spine", Shapes.named(rod(0.62, 0.26, -2.75, y, -2.12, C.gold, 90, 32, 0), `Button{i}`))
	end
	-- голова
	add("head", egg(3.2, 3.4, 3.4, 0, 11.35, -0.85, SKIN))
	add("head", egg(2.6, 1.7, 2.4, 0, 12.1, -0.75, SKIN))
	add("head", egg(0.95, 0.65, 0.8, 0, 11.38, -2.62, SKIN_DARK))
	add("head", box(0.09, 0.8, 0.09, 1.05, 12.3, -1.95, Color3.fromRGB(150, 92, 92), 24, 0, -12))
	add("jaw", egg(2.4, 1.4, 2.1, 0, 10.05, -1.25, SKIN))
	for s = -1, 1, 2 do
		sides(add, s)
	end
	return out
end

type Joint = { name: string, parent: string?, offset: CFrame, parts: { BasePart }, frames: { CFrame } }

local function spring(state: { number }, target: number, stiff: number, damp: number, dt: number): number
	state[2] += ((target - state[1]) * stiff - state[2] * damp) * dt
	state[1] += state[2] * dt
	return state[1]
end

function HostBody.new(parent: Instance): Body
	local model = Instance.new("Model")
	model.Name = "Host"
	local rest: { [string]: Vector3 } = {}
	local joints: { Joint } = {}
	local bySpec = specs()
	local named: { [string]: { BasePart } } = {}
	for _, j in JOINTS do
		local name, pivot = j[1] :: string, Vector3.new(j[3], j[4], j[5])
		local from = if j[2] then rest[j[2]] else Vector3.zero
		rest[name] = pivot
		local joint: Joint = { name = name, parent = j[2], offset = CFrame.new(pivot - from), parts = {}, frames = {} }
		for _, spec in bySpec[name] or {} do
			local part = Shapes.part(spec, model)
			table.insert(joint.parts, part)
			table.insert(joint.frames, CFrame.new(-pivot) * spec.at)
			if spec.name then
				local list = named[spec.name] or {}
				named[spec.name] = list
				table.insert(list, part)
			end
		end
		table.insert(joints, joint)
	end
	model.Parent = parent
	Shapes.outline(model, C.ink)

	local waveLight = Shapes.light(named.wave[4], C.glow, 0, 22)
	local goldLight = Shapes.light(named.patch[1], C.gold, 0, 20)
	local shownButtons = 3
	local world: { [string]: CFrame } = {}
	local tail, skirt, jiggle, tassel = { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }
	local lastHip, lastSpeed = 0, 0

	local function turn(pitch: number, yaw: number, roll: number): CFrame
		return CFrame.Angles(rad(pitch), rad(yaw), rad(roll))
	end

	-- Ступня стоит на полу, пока нога почти прямая; сидя и лёжа она идёт за бедром.
	local function foot(p: Pose, s: number, leg: number, lift: number): CFrame
		local free = max(math.clamp((abs(leg) - 38) / 20, 0, 1), p.prone)
		local swing = rad(leg)
		local reach = 2.9
		local hipY = 4.6 + p.hipY
		local y = (1.7 + lift) * (1 - free) + (hipY - reach * math.cos(swing)) * free
		local pitch = leg * (0.25 + 0.55 * free) - lift * 18 - p.prone * 40
		return CFrame.new(s * 2.1, y, 0.1 - reach * math.sin(swing)) * turn(pitch, 0, 0)
	end

	local body: Body
	body = {
		model = model,
		hand = CFrame.identity,
		handLeft = CFrame.identity,
		mouth = CFrame.identity,
		belly = CFrame.identity,

		pose = function(self: Body, base: CFrame, p: Pose, dt: number, speed: number, seated: boolean)
			local step = min(dt, 1 / 30)
			local bounce = (p.hipY - lastHip) / max(step, 1e-3)
			local push = math.clamp((speed - lastSpeed) / max(step, 1e-3), -40, 40)
			lastHip, lastSpeed = p.hipY, speed
			local trail = spring(tail, speed * 1.5 + push * 0.35 + p.spinePitch * 0.25, 60, 7, step)
			local flare = spring(skirt, abs(p.legL) * 0.22 + max(0, -bounce) * 2.5, 70, 8, step)
			local belly = spring(jiggle, -bounce * 0.03, 160, 9, step)
			local swing = spring(tassel, p.spineRoll * 1.6 + p.rootRoll, 45, 4, step)

			local gape = p.jaw
			local spin: { [string]: CFrame } = {
				hips = CFrame.new(0, p.hipY, 0),
				spine = turn(-p.spinePitch, p.spineYaw, p.spineRoll),
				belly = CFrame.new(0, belly - 0.05 * p.puff, -0.42 * p.puff),
				chest = CFrame.new(0, 0.28 * p.puff, -0.32 * p.puff),
				head = turn(-p.headPitch + 24 * gape, p.headYaw, p.headRoll),
				lids = CFrame.new(0, 0.42 * (1 - p.lids), 0.6 * (1 - p.lids)),
				jaw = turn(-44 * gape, 0, 0) * CFrame.new(0, -1 * gape, 0),
				armL = turn(p.armL, 0, -p.outL),
				armR = turn(p.armR, 0, p.outR),
				foreL = turn(p.elbowL, 0, 0),
				foreR = turn(p.elbowR, 0, 0),
				legL = turn(p.legL * 0.8, 0, 0),
				legR = turn(p.legR * 0.8, 0, 0),
				tailL = turn(-trail - (if seated then 14 else 0), 0, 0),
				tailR = turn(-trail - (if seated then 14 else 0), 0, 0),
				skirtL = turn(-trail * 0.4 + (if seated then 30 else 0), 0, -flare - (if seated then 12 else 0)),
				skirtR = turn(-trail * 0.4 + (if seated then 30 else 0), 0, flare + (if seated then 12 else 0)),
				tassel = turn(p.legR * 0.3, 0, swing),
			}
			for _, joint in joints do
				local cf: CFrame
				if joint.name == "footL" then
					cf = base * foot(p, -1, p.legL, p.liftL)
				elseif joint.name == "footR" then
					cf = base * foot(p, 1, p.legR, p.liftR)
				else
					local from = if joint.parent then world[joint.parent] else base
					cf = from * joint.offset * spin[joint.name]
				end
				world[joint.name] = cf
				for i, part in joint.parts do
					Batch.move(part, cf * joint.frames[i])
				end
			end
			self.hand = world.foreR * CFrame.new(0.35, -2.9, -0.5)
			self.handLeft = world.foreL * CFrame.new(-0.35, -2.9, -0.5)
			self.belly = world.belly
			-- пасть не уходит назад вместе с верхом головы
			self.mouth = world.head * CFrame.Angles(rad(-24 * gape), 0, 0) * CFrame.new(0, 0.1 - 0.5 * gape, -1.85)
		end,

		-- Сколько пуговиц осталось. Возвращает место оторванной, если стало меньше.
		buttons = function(_self: Body, count: number): CFrame?
			local torn: CFrame? = nil
			for i = 1, 3 do
				local part = named[`Button{i}`][1]
				local on = i <= count
				if not on and part.Transparency < 1 and count < shownButtons then
					torn = part.CFrame
				end
				part.Transparency = if on then 0 else 1
			end
			shownButtons = count
			return torn
		end,

		-- Волна на спине оживает: светится сама и подсвечивает воду вокруг.
		loud = function(_self: Body, on: boolean)
			for _, part in named.wave do
				part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				part.Color = if on then C.glow else C.tealDark
			end
			for _, part in named.eye do
				part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				part.Color = if on then EYE_LOUD else EYE
			end
			waveLight.Brightness = if on then 2.2 else 0
		end,

		-- Живот светится золотом: внутри взяли Сердце.
		gold = function(_self: Body, amount: number)
			named.patch[1].Color = PATCH:Lerp(C.gold, amount)
			goldLight.Brightness = 2.6 * amount
		end,
	}
	return body
end

return HostBody
