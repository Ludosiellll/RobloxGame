--!strict
-- Персонажи: ходьба, прыжок, падение, состояния Humanoid, сиденья, рост.
-- Тело — два шара радиусом 1 над ступнями; снизу щуп ищет пол, поэтому низкие пороги перешагиваются.
local Data = require("./Data") :: any
local Instances = require("./Instances") :: any
local Physics = require("./Physics") :: any
local Scheduler = require("./Scheduler")

local Characters: any = {}

local v3 = Data.v3
local ZERO = Data.Vector3.zero
local prop, cfOf, rootOf = Physics.prop, Physics.cfOf, Physics.rootOf
local emit = Instances.emit
local State = Data.Enum.HumanoidStateType
local max, min, abs = math.max, math.min, math.abs

local RADIUS = 1
local STEP = 1.6 -- на такой порог персонаж поднимается сам
local GROUND_ACCEL = 160
local AIR_ACCEL = 130
local CONTROLLED = { Running = true, RunningNoPhysics = true, Freefall = true, Jumping = true, Landed = true, Swimming = true, GettingUp = true, Climbing = true, StrafingNoPhysics = true }

local function legHeight(actor: any): number
	return prop(actor.hum, "HipHeight") + prop(actor.root, "Size").Y / 2
end
Characters.legHeight = legHeight

local function enabled(actor: any, name: string): boolean
	return actor.disabled[name] ~= true
end

local function setState(actor: any, name: string)
	if actor.state == name then
		return
	end
	local old = actor.state
	actor.state = name
	actor.since = actor.hum.world.engine.t
	local hum = actor.hum
	emit(hum, "StateChanged", State[old], State[name])
	if name == "Jumping" then
		emit(hum, "Jumping", true)
	elseif name == "Freefall" then
		emit(hum, "FreeFalling", true)
	elseif name == "FallingDown" then
		emit(hum, "FallingDown", true)
	elseif name == "Dead" then
		emit(hum, "Died")
	end
	if old == "Freefall" then
		emit(hum, "FreeFalling", false)
	elseif old == "Seated" then
		emit(hum, "Seated", false, nil)
	end
end
Characters.setState = setState

-- Чьи шаги считает этот мир: клиент — своего персонажа, сервер — ничьих.
function Characters.owns(world: any, root: any): boolean
	if world.isServer then
		return root.owner == nil
	end
	return not root.remote or root.mine == true
end

---------------------------------------------------------------------------- сиденья

local function seatOf(actor: any): any
	return actor.seat
end

function Characters.unsit(actor: any)
	local seat = seatOf(actor)
	if not seat then
		return
	end
	local world = actor.hum.world
	local weld = actor.seatWeld
	if weld then
		Instances.destroy(weld)
	end
	if not world.isServer then
		world.engine.network:unsit(world)
	end
end

local function jumpSpeed(actor: any): number
	local hum = actor.hum
	if prop(hum, "UseJumpPower") then
		return prop(hum, "JumpPower")
	end
	return math.sqrt(2 * prop(hum.world.workspace, "Gravity") * prop(hum, "JumpHeight"))
end

-- Сварка SeatWeld появилась или пропала: так о посадке узнают и сервер, и клиенты.
local function seatWeldEnter(w: any)
	local seat = w.parent
	if w.name ~= "SeatWeld" or not seat or not (seat.desc.isa.Seat or seat.desc.isa.VehicleSeat) then
		return
	end
	local root = prop(w, "Part1")
	local actor = root and root.parent and root.parent.isActor
	if not actor then
		return
	end
	actor.seat = seat
	actor.seatWeld = w
	actor.lastSeat = seat
	seat.props.Occupant = actor.hum
	actor.hum.props.Sit = true
	actor.hum.props.Jump = false
	setState(actor, "Seated")
	emit(actor.hum, "Seated", true, seat.proxy)
	Instances.changed(seat, "Occupant")
	Instances.changed(actor.hum, "SeatPart")
	Instances.changed(actor.hum, "Sit")
end
local function seatWeldLeave(w: any)
	for _, actor in w.world.phys.actors do
		if actor.seatWeld == w then
			local seat = actor.seat
			actor.seat = nil
			actor.seatWeld = nil
			seat.props.Occupant = nil
			seat.unset = seat.unset or {}
			seat.unset.Occupant = true
			seat.restUntil = w.world.engine.t + 3
			actor.hum.props.Sit = false
			actor.root.vel = rootOf(seat).vel or ZERO
			setState(actor, "GettingUp")
			Instances.changed(seat, "Occupant")
			Instances.changed(actor.hum, "SeatPart")
			Instances.changed(actor.hum, "Sit")
		end
	end
end
local enterJoint, leaveJoint = Instances.impl.enter.JointInstance, Instances.impl.leave.JointInstance
Instances.impl.enter.JointInstance = function(w: any)
	enterJoint(w)
	seatWeldEnter(w)
end
Instances.impl.leave.JointInstance = function(w: any)
	leaveJoint(w)
	seatWeldLeave(w)
end

function Characters.sit(seat: any, actor: any)
	local world = seat.world
	if not world.isServer then
		error("not implemented in mock: Seat:Sit from a client", 0)
	elseif prop(seat, "Disabled") then
		world.engine:note("seat-disabled", `Sit was called on a disabled seat {Instances.fullName(seat)}`)
		return
	elseif seat.props.Occupant or actor.hum.props.Health == 0 or not enabled(actor, "Seated") then
		return
	end
	Characters.unsit(actor)
	local weld = Instances.make(world, "Weld")
	weld.name = "SeatWeld"
	weld.props.Part0 = seat
	weld.props.Part1 = actor.root
	weld.props.C0 = Data.CFrame.new(0, prop(seat, "Size").Y / 2, 0)
	weld.props.C1 = Data.CFrame.new(0, -prop(actor.root, "Size").Y / 2 - 0.5, 0)
	Instances.setParent(weld, seat)
end
local SM = Instances.class("Seat")
SM.Sit = function(seat: any, hum: any)
	local actor = hum and hum._.actor
	if not actor then
		error("Seat:Sit needs a Humanoid of a character in Workspace", 0)
	end
	Characters.sit(seat, actor)
end

--------------------------------------------------------------------------- появление

-- Модель с Humanoid и HumanoidRootPart становится персонажем.
local function tryActor(d: any)
	local model = d.parent
	if not model or model.isActor or not Instances.isBelow(model, d.world.workspace) and model.parent ~= d.world.workspace then
		return
	end
	local hum, root = Instances.findClass(model, "Humanoid"), Instances.find(model, "HumanoidRootPart", false)
	if not hum or not root or not root.inWorkspace then
		return
	end
	local actor: any = { hum = hum, root = root, model = model, parts = {}, state = "Running", disabled = {}, move = ZERO, grounded = false, airTime = 0, since = 0, touching = {} }
	model.isActor = actor
	hum.actor = actor
	d.world.phys.actors[hum] = actor
	for _, part in model.children do
		if part.desc.isa.BasePart then
			Characters.claim(part, actor)
		end
	end
end

function Characters.claim(part: any, actor: any)
	part.actor = actor
	table.insert(actor.parts, part)
	if part.col then
		Physics.dropCol(part)
	end
end

local enterPart, leavePart = Instances.impl.enter.BasePart, Instances.impl.leave.BasePart
Instances.impl.enter.BasePart = function(d: any)
	local model = d.parent
	if model and model.isActor and not d.actor then
		Characters.claim(d, model.isActor)
	end
	enterPart(d)
	if d.name == "HumanoidRootPart" then
		tryActor(d)
	end
end
Instances.impl.leave.BasePart = function(d: any)
	leavePart(d)
	local actor = d.actor
	if actor and d == actor.root then
		d.world.phys.actors[actor.hum] = nil
	end
end
Instances.impl.enter.Humanoid = function(d: any)
	d.props.Health = d.props.Health or 100
	tryActor(d)
end
Instances.impl.leave.Humanoid = function(d: any)
	d.world.phys.actors[d] = nil
end

local LIMBS = {
	{ "LowerTorso", "HumanoidRootPart", "Root", 2, 0.4, 1, 0, -0.8, 0 },
	{ "UpperTorso", "LowerTorso", "Waist", 2, 1.6, 1, 0, 1, 0 },
	{ "Head", "UpperTorso", "Neck", 1.2, 1.2, 1.2, 0, 1.4, 0 },
	{ "LeftUpperArm", "UpperTorso", "LeftShoulder", 1, 1.17, 1, -1.5, 0.2, 0 },
	{ "LeftLowerArm", "LeftUpperArm", "LeftElbow", 1, 1.05, 1, 0, -0.8, 0 },
	{ "LeftHand", "LeftLowerArm", "LeftWrist", 1, 0.3, 1, 0, -0.65, 0 },
	{ "RightUpperArm", "UpperTorso", "RightShoulder", 1, 1.17, 1, 1.5, 0.2, 0 },
	{ "RightLowerArm", "RightUpperArm", "RightElbow", 1, 1.05, 1, 0, -0.8, 0 },
	{ "RightHand", "RightLowerArm", "RightWrist", 1, 0.3, 1, 0, -0.65, 0 },
	{ "LeftUpperLeg", "LowerTorso", "LeftHip", 1, 1.2, 1, -0.5, -0.7, 0 },
	{ "LeftLowerLeg", "LeftUpperLeg", "LeftKnee", 1, 1.2, 1, 0, -0.9, 0 },
	{ "LeftFoot", "LeftLowerLeg", "LeftAnkle", 1, 0.3, 1, 0, -0.65, 0 },
	{ "RightUpperLeg", "LowerTorso", "RightHip", 1, 1.2, 1, 0.5, -0.7, 0 },
	{ "RightLowerLeg", "RightUpperLeg", "RightKnee", 1, 1.2, 1, 0, -0.9, 0 },
	{ "RightFoot", "RightLowerLeg", "RightAnkle", 1, 0.3, 1, 0, -0.65, 0 },
}
local ATTACHMENTS = {
	HumanoidRootPart = { RootAttachment = v3(0, 0, 0), RootRigAttachment = v3(0, -1, 0) },
	Head = { HatAttachment = v3(0, 0.6, 0), HairAttachment = v3(0, 0.6, 0), FaceFrontAttachment = v3(0, 0, -0.6), NeckRigAttachment = v3(0, -0.6, 0) },
	UpperTorso = { NeckAttachment = v3(0, 0.8, 0), BodyFrontAttachment = v3(0, 0, -0.5), BodyBackAttachment = v3(0, 0, 0.5), WaistRigAttachment = v3(0, -0.8, 0) },
	LeftHand = { LeftGripAttachment = v3(0, -0.15, 0) },
	RightHand = { RightGripAttachment = v3(0, -0.15, 0) },
} :: any
local SCALES: any = { BodyHeightScale = "HeightScale", BodyWidthScale = "WidthScale", BodyDepthScale = "DepthScale", HeadScale = "HeadScale", BodyTypeScale = "BodyTypeScale", BodyProportionScale = "ProportionScale" }

local function child(world: any, class: string, name: string, parent: any, props: any?): any
	local d = Instances.make(world, class)
	d.name = name
	for key, value in props or {} do
		d.props[key] = value
	end
	Instances.setParent(d, parent)
	return d
end

-- Рост по значениям BodyHeightScale и BodyTypeScale: меняет ноги и коробку корня.
local function rescale(hum: any)
	local function value(name: string, default: number): number
		local v = Instances.find(hum, name, false)
		return if v then prop(v, "Value") else default
	end
	local tall = value("BodyHeightScale", 1) * (1 + 0.15 * value("BodyTypeScale", 0))
	local model = hum.parent
	local root = model and Instances.find(model, "HumanoidRootPart", false)
	if root then
		Instances.write(hum, "HipHeight", 2 * tall)
		Instances.write(root, "Size", v3(2 * value("BodyWidthScale", 1), 2 * tall, value("BodyDepthScale", 1)))
	end
end

-- Собрать персонажа R15 на сервере. scales — рост и ширина из аватара игрока.
function Characters.build(world: any, name: string, at: any, scales: any): any
	local model = Instances.make(world, "Model")
	model.name = name
	local root = child(world, "Part", "HumanoidRootPart", model, { Size = v3(2, 2, 1), Transparency = 1, CanCollide = true })
	root.cf = at
	local parts: any = { HumanoidRootPart = root }
	for _, l in LIMBS :: { any } do
		local part = child(world, "MeshPart", l[1], model, { Size = v3(l[4], l[5], l[6]), CanCollide = l[1] == "Head" or l[1] == "UpperTorso" })
		parts[l[1]] = part
		part.cf = parts[l[2]].cf * Data.CFrame.new(l[7], l[8], l[9])
		child(world, "Motor6D", l[3], part, { Part0 = parts[l[2]], Part1 = part, C0 = Data.CFrame.new(l[7], l[8], l[9]) })
	end
	for owner, list in ATTACHMENTS do
		for key, offset in list do
			child(world, "Attachment", key, parts[owner], { CFrame = Data.CFrame.new(offset) })
		end
	end
	local starter = world.services.StarterPlayer
	local hum = child(world, "Humanoid", "Humanoid", model, {
		RigType = Data.Enum.HumanoidRigType.R15,
		Health = 100,
		HipHeight = 2,
		WalkSpeed = prop(starter, "CharacterWalkSpeed"),
		JumpPower = prop(starter, "CharacterJumpPower"),
		JumpHeight = prop(starter, "CharacterJumpHeight"),
		UseJumpPower = prop(starter, "CharacterUseJumpPower"),
		DisplayName = name,
	})
	child(world, "Animator", "Animator", hum)
	local look = child(world, "HumanoidDescription", "HumanoidDescription", hum)
	for value, key in SCALES :: any do
		look.props[key] = scales[key]
		child(world, "NumberValue", value, hum, { Value = scales[key] })
	end
	model.props.PrimaryPart = root
	rescale(hum)
	return model
end

local _, _, numberSet = Instances.class("NumberValue")
numberSet.Value = function(d: any, v: any)
	d.props.Value = v
	if (SCALES :: any)[d.name] and d.parent and d.parent.desc.name == "Humanoid" and d.world.isServer then
		rescale(d.parent)
	end
end

------------------------------------------------------------------------------- шаг

-- Самый высокий пол под ступнями: пять щупов вниз. Возвращает высоту и деталь.
local function floorUnder(world: any, actor: any, x: number, y: number, z: number, down: number, near: { any }): (number?, any)
	local top: number?, who: any = nil, nil
	local group = prop(actor.root, "CollisionGroup")
	local legs = legHeight(actor)
	local from = y - legs + STEP
	for _, col in near do
		if col.solid and Physics.groupsCollide(world.phys, group, col.group) and not (col.x0 > x + 0.7 or col.x1 < x - 0.7 or col.z0 > z + 0.7 or col.z1 < z - 0.7) then
			for i = 1, 5 do
				local px = x + (if i == 2 then 0.6 elseif i == 3 then -0.6 else 0)
				local pz = z + (if i == 4 then 0.6 elseif i == 5 then -0.6 else 0)
				local t = Physics.rayCol(col, px, from, pz, 0, -(STEP + down), 0, 0)
				if t then
					local h = from - (STEP + down) * t
					if not top or h > top then
						top, who = h, col.d
					end
				end
			end
		end
	end
	return top, who
end

local function approach(from: number, to: number, step: number): number
	return if from < to then min(from + step, to) else max(from - step, to)
end

-- Вытолкнуть тело из стен и потолков, погасить скорость внутрь них.
local function collide(world: any, actor: any, x: number, y: number, z: number, vx: number, vy: number, vz: number, near: { any }): (number, number, number, number, number, number)
	local group = prop(actor.root, "CollisionGroup")
	local feet = y - legHeight(actor)
	local top = feet + 2 * legHeight(actor) - 1
	for _, h in { feet + STEP + RADIUS, top - RADIUS } do
		local cy = h
		for _, col in near do
			if col.solid and Physics.groupsCollide(world.phys, group, col.group) then
				local depth, nx, ny, nz = Physics.pushOut(col, x, cy, z, RADIUS)
				if depth then
					x += nx * depth
					y += ny * depth
					cy += ny * depth
					z += nz * depth
					local into = vx * nx + vy * ny + vz * nz
					if into < 0 then
						vx -= nx * into
						vy -= ny * into
						vz -= nz * into
					end
				end
			end
		end
	end
	return x, y, z, vx, vy, vz
end

function Characters.step(world: any, actor: any, dt: number)
	local hum, root = actor.hum, actor.root
	local health = prop(hum, "Health")
	if health <= 0 and actor.state ~= "Dead" then
		setState(actor, "Dead")
	end
	if root.asm and root.asm.root ~= root then
		-- сидит или приварен: двигает его чужой корень
		if actor.seat and hum.props.Jump then
			hum.props.Jump = false
			if jumpSpeed(actor) > 0 and enabled(actor, "Jumping") then
				Characters.unsit(actor)
				root.vel = (root.vel or ZERO) + v3(0, jumpSpeed(actor), 0)
				setState(actor, "Jumping")
			end
		end
		return
	end
	if root.anchored then
		root.vel = ZERO
		return
	end
	local state = actor.state
	if prop(hum, "PlatformStand") then
		setState(actor, "PlatformStanding")
	elseif state == "PlatformStanding" then
		setState(actor, "GettingUp")
	elseif (state == "FallingDown" or state == "Ragdoll") and world.engine.t - actor.since > 1.5 and enabled(actor, "GettingUp") then
		setState(actor, "GettingUp")
	elseif state == "Swimming" and enabled(actor, "GettingUp") then
		-- своей воды движок не видит и сам выходит из плавания
		setState(actor, "GettingUp")
	elseif state == "GettingUp" and world.engine.t - actor.since > 0.05 then
		setState(actor, if actor.grounded then "Running" else "Freefall")
	end
	state = actor.state

	local v = root.vel or ZERO
	local vx, vy, vz = v.X, v.Y, v.Z
	local gravity = prop(world.workspace, "Gravity")
	local target = actor.goal
	if target then
		local gap = target - cfOf(root).Position
		local flat = v3(gap.X, 0, gap.Z)
		if flat.Magnitude < 1 or world.engine.t > actor.goalUntil then
			actor.goal = nil
			actor.move = ZERO
			emit(hum, "MoveToFinished", flat.Magnitude < 1)
		else
			actor.move = flat.Unit
		end
	end
	if CONTROLLED[state] then
		local speed = prop(hum, "WalkSpeed") * (if state == "Swimming" then 0.875 else 1)
		local accel = (if actor.grounded then GROUND_ACCEL else AIR_ACCEL) * dt
		local wx, wz = actor.move.X * speed - vx, actor.move.Z * speed - vz
		local m = math.sqrt(wx * wx + wz * wz)
		local k = if m > accel then accel / m else 1
		vx += wx * k
		vz += wz * k
	elseif actor.grounded then
		vx, vz = approach(vx, 0, abs(vx) * 6 * dt), approach(vz, 0, abs(vz) * 6 * dt)
	end
	if hum.props.Jump then
		hum.props.Jump = false
		if actor.grounded and CONTROLLED[state] and state ~= "Swimming" and enabled(actor, "Jumping") and jumpSpeed(actor) > 0 then
			vy = jumpSpeed(actor)
			actor.grounded = false
			setState(actor, "Jumping")
		end
	end
	vy -= gravity * dt
	local pulled = Physics.applyForces(world, root, v3(vx, vy, vz), dt)
	vx, vy, vz = pulled.X, pulled.Y, pulled.Z

	local cf = root.cf
	local x, y, z = cf.X, cf.Y, cf.Z
	local dist = math.sqrt(vx * vx + vy * vy + vz * vz) * dt
	local reach = dist + 2
	local near = Physics.near(world.phys, x - reach, x + reach, z - reach, z + reach)
	local parts = max(1, math.ceil(dist / 0.6))
	local h = dt / parts
	local legs = legHeight(actor)
	local wasGrounded = actor.grounded
	actor.grounded = false
	for _ = 1, parts do
		x += vx * h
		y += vy * h
		z += vz * h
		x, y, z, vx, vy, vz = collide(world, actor, x, y, z, vx, vy, vz, near)
		if vy <= 0.5 then
			-- на спуске ноги тянутся к полу, в воздухе и в воде — нет
			local down = if wasGrounded and state ~= "Swimming" then 1 else 0.02
			local top, who = floorUnder(world, actor, x, y, z, down, near)
			if top and (y - legs <= top + down) then
				y = top + legs
				vy = 0
				actor.grounded = true
				actor.floor = who
			end
		end
	end
	Characters.others(world, actor, x, z, function(px: number, pz: number)
		x += px
		z += pz
	end)
	root.vel = v3(vx, vy, vz)
	local yaw = nil :: any
	if prop(hum, "AutoRotate") and CONTROLLED[state] and actor.move.Magnitude > 0.1 then
		yaw = Data.CFrame.Angles(0, math.atan2(-actor.move.X, -actor.move.Z), 0)
	end
	root.cf = (if yaw then yaw else cf.Rotation) + v3(x, y, z)
	root.net = nil

	if actor.grounded then
		actor.airTime = 0
		if state == "Freefall" or state == "Jumping" then
			setState(actor, "Landed")
			setState(actor, "Running")
		end
	else
		actor.airTime += dt
		if (state == "Running" and actor.airTime > 0.1) or (state == "Jumping" and vy < 0) then
			setState(actor, "Freefall")
		end
	end
	if y < prop(world.workspace, "FallenPartsDestroyHeight") then
		world.engine:note("fell-out", `{actor.model.name} fell below FallenPartsDestroyHeight`)
		Instances.write(hum, "Health", 0)
	end
end

-- Другие персонажи: расталкиваются, если их группы сталкиваются.
function Characters.others(world: any, actor: any, x: number, z: number, push: (number, number) -> ())
	local y = actor.root.cf.Y
	for _, other in world.phys.actors do
		if other ~= actor and Physics.groupsCollide(world.phys, prop(actor.root, "CollisionGroup"), prop(other.root, "CollisionGroup")) then
			local at = cfOf(other.root)
			local dx, dz = x - at.X, z - at.Z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 2 * RADIUS and abs(at.Y - y) < 5 then
				local k = (2 * RADIUS - d) / max(d, 0.01)
				push(if d < 0.01 then 1 else dx * k, dz * k)
				world.engine:note("players-collide", `{actor.model.name} and {other.model.name} pushed each other`)
			end
		end
	end
end

-- Касания: события Touched и посадка на включённые сиденья.
function Characters.touches(world: any)
	local phys = world.phys
	for _, actor in phys.actors do
		local at = cfOf(actor.root)
		local now: any = {}
		local function check(d: any)
			if not d.inWorkspace or not prop(d, "CanTouch") then
				return
			end
			local cf, s = cfOf(d), prop(d, "Size") * 0.5
			local p = cf:PointToObjectSpace(at.Position - v3(0, 0.5, 0))
			if abs(p.X) < s.X + 1 and abs(p.Y) < s.Y + 2.5 and abs(p.Z) < s.Z + 1 then
				now[d] = true
				if not actor.touching[d] then
					emit(d, "Touched", actor.root.proxy)
					emit(actor.root, "Touched", d.proxy)
				end
			end
		end
		for d in phys.touch do
			if d.actor ~= actor then
				check(d)
			end
		end
		if world.isServer then
			for d in world.seats do
				if not prop(d, "Disabled") and prop(d, "CanTouch") and not d.props.Occupant and not actor.seat and world.engine.t >= (d.restUntil or 0) and prop(actor.hum, "Health") > 0 then
					local cf, s = cfOf(d), prop(d, "Size") * 0.5
					local p = cf:PointToObjectSpace(at.Position - v3(0, legHeight(actor), 0))
					if abs(p.X) < s.X + 0.5 and abs(p.Y - s.Y) < 1.5 and abs(p.Z) < s.Z + 0.5 then
						world.engine:note("auto-sit", `{actor.model.name} sat down by touching {Instances.fullName(d)}`)
						Characters.sit(d, actor)
					end
				end
			end
		end
		for d in actor.touching do
			if not now[d] then
				emit(d, "TouchEnded", actor.root.proxy)
			end
		end
		actor.touching = now
	end
end
Instances.impl.enter.Seat = function(d: any)
	d.world.seats[d] = true
end
Instances.impl.leave.Seat = function(d: any)
	d.world.seats[d] = nil
end

--------------------------------------------------------------------------- Humanoid

local HM, HG, HS = Instances.class("Humanoid")
local function actorOf(d: any): any
	if not d.actor then
		error(`not implemented in mock: Humanoid {Instances.fullName(d)} outside Workspace or without HumanoidRootPart`, 0)
	end
	return d.actor
end
HG.RootPart = function(d: any)
	return if d.actor then d.actor.root else d.parent and Instances.find(d.parent, "HumanoidRootPart", false)
end
-- staleSeatPart — ошибка движка (devforum.roblox.com/t/3657125): SeatPart остаётся и после того, как человек встал.
HG.SeatPart = function(d: any)
	local actor = d.actor
	if not actor then
		return nil
	end
	return actor.seat or (if d.world.engine.options.staleSeatPart then actor.lastSeat else nil)
end
HG.MoveDirection = function(d: any)
	return if d.actor then d.actor.move else ZERO
end
HG.FloorMaterial = function(d: any)
	local a = d.actor
	return if a and a.grounded and a.floor then prop(a.floor, "Material") else Data.Enum.Material.Air
end
HS.Sit = function(d: any, v: any)
	if not v and d.actor and d.actor.seat then
		Characters.unsit(d.actor)
	end
	d.props.Sit = v
end
HG.Jump = function(d: any)
	return d.props.Jump == true
end
HS.Jump = function(d: any, v: any)
	d.props.Jump = v
end
HS.Health = function(d: any, v: any): any
	local new = math.clamp(v, 0, prop(d, "MaxHealth"))
	if new == d.props.Health then
		return false
	end
	d.props.Health = new
	emit(d, "HealthChanged", new)
	if new <= 0 and d.actor then
		setState(d.actor, "Dead")
	end
	return nil
end
HM.TakeDamage = function(d: any, v: any)
	Instances.write(d, "Health", prop(d, "Health") - v)
end
HM.Move = function(d: any, direction: any, relative: any)
	local actor = actorOf(d)
	local dir = direction
	if relative then
		local cam = d.world.workspace.props.CurrentCamera
		local look = prop(cam, "CFrame")
		local _, yaw = look:ToEulerAnglesYXZ()
		dir = Data.CFrame.Angles(0, yaw, 0):VectorToWorldSpace(direction)
	end
	actor.goal = nil
	actor.move = if dir.Magnitude > 1 then dir.Unit else dir
end
HM.MoveTo = function(d: any, point: any)
	local actor = actorOf(d)
	actor.goal = point
	actor.goalUntil = d.world.engine.t + 8
end
HM.GetState = function(d: any)
	return State[if d.actor then d.actor.state else "None"]
end
HM.ChangeState = function(d: any, state: any)
	local actor = actorOf(d)
	local name = if state then state.Name else "None"
	if not enabled(actor, name) then
		return
	end
	if not Characters.owns(d.world, actor.root) then
		d.world.engine:note("foreign-state", `{d.world.name} changed the state of {actor.model.name}, which another machine owns`)
	end
	if name == "Jumping" and actor.grounded then
		d.props.Jump = true
		return
	elseif name == "Dead" then
		Instances.write(d, "Health", 0)
		return
	end
	setState(actor, name)
end
HM.SetStateEnabled = function(d: any, state: any, on: any)
	actorOf(d).disabled[state.Name] = not on
end
HM.GetStateEnabled = function(d: any, state: any)
	return enabled(actorOf(d), state.Name)
end
HM.GetMoveVelocity = function(d: any)
	return actorOf(d).move * prop(d, "WalkSpeed")
end
HM.UnequipTools = function() end
HM.GetAccessories = function(d: any)
	local out = {}
	for _, c in d.parent.children do
		if c.desc.isa.Accoutrement then
			table.insert(out, c.proxy)
		end
	end
	return out
end
HM.GetAppliedDescription = function(d: any)
	local look = Instances.findClass(d, "HumanoidDescription")
	return if look then Instances.clone(look).proxy else Instances.make(d.world, "HumanoidDescription").proxy
end
HM.ApplyDescriptionAsync = function(d: any, look: any)
	if not d.world.isServer then
		error("Humanoid::ApplyDescription() can only be called by the backend server", 0)
	elseif not d.live then
		error("Humanoid::ApplyDescription() DataModel was not available", 0)
	end
	Scheduler.sleep(d.world, coroutine.running(), 0.15, false)
	coroutine.yield()
	if d.dead then
		return
	end
	for value, key in SCALES :: any do
		local v = Instances.find(d, value, false)
		if v then
			Instances.write(v, "Value", prop(look._, key))
		end
	end
	local old = Instances.findClass(d, "HumanoidDescription")
	if old then
		Instances.destroy(old)
	end
	local copy = Instances.clone(look._)
	copy.name = "HumanoidDescription"
	Instances.setParent(copy, d)
	emit(d, "ApplyDescriptionFinished", look)
end
HM.ApplyDescription = HM.ApplyDescriptionAsync

return Characters
