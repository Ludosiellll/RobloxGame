--!strict
-- Свой персонаж: скорость, плавание по поверхности, толчки, канаты, полёты. И руки у всех, кто несёт вещь.
-- Персонажем владеет клиент, поэтому сервер только сообщает, что случилось, а двигаемся здесь.

local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Hold = require("@game/ReplicatedStorage/Shared/core/Hold")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Move = require("@game/ReplicatedStorage/Shared/core/Move")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Seats = require("@game/ReplicatedStorage/Shared/Seats")
local Motion = require("./Motion")
local Store = require("./Store")

type Ctx = Store.Ctx
type Rig = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	mover: LinearVelocity,
	swimming: boolean,
	drySince: number, -- прыгнул из воды: до этого времени снова не плывём
}
type Flight = {
	kind: "throw" | "swing",
	from: Vector3?, -- у вылета из пасти точка старта берётся в момент старта
	to: Vector3,
	start: number?,
	time: number,
	since: number, -- когда сервер объявил перенос
	arrived: number?, -- когда персонаж оказался на месте
}

local Body = {}

local State = Enum.HumanoidStateType
local SWIM_SHARE = 0.875 -- Humanoid в воде плывёт с такой долей WalkSpeed
local THROW_TIME = 0.9
local THROW_HEIGHT = 7
local SETTLE = 0.25 -- сервер дважды проверяет, что персонаж на месте; раньше взлетать нельзя
local GIVE_UP = 2.5
local DARK = 0.22
local MOUTH = Vector3.new(0, 8, -3) -- пасть относительно ступней моржа
local LARGE: { [string]: boolean } = {}
for _, item in Layout.items do
	LARGE[item.id] = item.size == "large"
end

local rig: Rig? = nil
local flight: Flight? = nil
local stunUntil = 0
local floatFrom = 0 -- после удара сначала летим, потом всплываем
local smileUntil = 0
local kickAt = 0

local function build(character: Model): Rig?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end
	local at = Instance.new("Attachment")
	at.Name = "BodyMover"
	at.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.Name = "BodyMover"
	mover.Attachment0 = at
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	mover.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	mover.Enabled = false
	mover.Parent = root
	-- сам по себе персонаж не спотыкается: с ног сбивает только морж
	humanoid:SetStateEnabled(State.FallingDown, false)
	humanoid:SetStateEnabled(State.Ragdoll, false)
	return { character = character, humanoid = humanoid, root = root, mover = mover, swimming = false, drySince = 0 }
end

local function current(ctx: Ctx): Rig?
	local character = ctx.player.Character
	if rig and rig.character == character and rig.root.Parent then
		return rig
	end
	rig = if character then build(character) else nil
	flight = nil
	stunUntil = 0
	return rig
end

local function feetOf(r: Rig): number
	return r.root.Position.Y - r.root.Size.Y / 2 - r.humanoid.HipHeight
end

-- Поверхность воды там, где персонаж. nil — воды нет: трюм стоит в стороне, прилив до него не достаёт.
local function surface(ctx: Ctx, r: Rig, now: number): number?
	local water = ctx.store.snapshot.water
	local p = r.root.Position
	if not water or Hold.inside(p.X) then
		return nil
	end
	return Water.at(water, now, p.X, p.Z)
end

local function drive(r: Rig, velocity: Vector3, sideways: boolean, upward: boolean)
	local mass = r.root.AssemblyMass
	r.mover.MaxAxesForce = Vector3.new(if sideways then mass * 120 else 0, if upward then mass * 600 else 0, if sideways then mass * 120 else 0)
	r.mover.VectorVelocity = velocity
	r.mover.Enabled = true
end

local function setSwimming(r: Rig, on: boolean)
	if r.swimming == on then
		return
	end
	r.swimming = on
	-- без воды Terrain движок сам переводит Swimming в GettingUp, поэтому на время плавания его запрещаем
	r.humanoid:SetStateEnabled(State.GettingUp, not on)
	if on then
		r.humanoid:ChangeState(State.Swimming)
	else
		r.mover.Enabled = false
		r.humanoid:ChangeState(State.Freefall)
	end
end

local function setNumber(h: Humanoid, speed: number)
	if math.abs(h.WalkSpeed - speed) > 0.01 then
		h.WalkSpeed = speed
	end
end

local function setJump(h: Humanoid, on: boolean)
	if h:GetStateEnabled(State.Jumping) ~= on then
		h:SetStateEnabled(State.Jumping, on)
	end
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function show(r: Rig, hidden: boolean)
	for _, d in r.character:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- Полёт: ведём персонажа по дуге сами. true — полёт ещё идёт.
local function fly(ctx: Ctx, r: Rig, f: Flight, now: number): boolean
	if f.start == nil then
		local near = (r.root.Position - f.to).Magnitude < 8
		if near and f.arrived == nil then
			f.arrived = now
			show(r, true)
		end
		if f.arrived == nil or now - f.arrived < SETTLE then
			if now - f.since > GIVE_UP then
				show(r, false)
				return false
			end
			return true
		end
		local pose = ctx.store.pose()
		f.from = (CFrame.new(pose.x, pose.y, pose.z) * CFrame.Angles(0, pose.yaw, 0) * CFrame.new(MOUTH)).Position
		f.start = now
		local level = surface(ctx, r, now)
		if level then
			f.to = Vector3.new(f.to.X, math.max(f.to.Y, Motion.surfaced(level)), f.to.Z)
		end
		show(r, false)
	end
	local from, start = f.from :: Vector3, f.start :: number
	local k = math.clamp((now - start) / f.time, 0, 1)
	local direction = flat(f.to - from)
	local facing = if direction.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, direction) else CFrame.identity
	local position: Vector3
	local lean = CFrame.identity
	if f.kind == "throw" then
		local x, y, z = Motion.arc(from.X, from.Y, from.Z, f.to.X, f.to.Y, f.to.Z, THROW_HEIGHT, k)
		position = Vector3.new(x, y, z)
		lean = CFrame.Angles(-math.pi * 2 * k, 0, 0) -- один кувырок
	else
		local along, up, tilt = Motion.swing(k)
		position = from:Lerp(f.to, along) + Vector3.yAxis * up
		lean = CFrame.Angles(tilt, 0, 0)
	end
	r.root.CFrame = CFrame.new(position) * facing * lean
	r.root.AssemblyAngularVelocity = Vector3.zero
	r.root.AssemblyLinearVelocity = if k < 1 then direction / f.time else direction.Unit * 6
	return k < 1
end

local function stop(r: Rig)
	setSwimming(r, false)
	r.mover.Enabled = false
end

-- В ванну сажает сервер. Менять состояние Humanoid здесь нельзя: он тут же встал бы.
local function seated(r: Rig)
	if r.swimming then
		r.swimming = false
		r.humanoid:SetStateEnabled(State.GettingUp, true)
	end
	r.mover.Enabled = false
	if r.humanoid.PlatformStand then
		r.humanoid.PlatformStand = false -- сбили и тут же усадили: лежать в ванне нельзя
	end
end

function Body.physics(ctx: Ctx, dt: number)
	if not ctx.store:ready() then
		return
	end
	Body.arms(ctx)
	local r = current(ctx)
	local me = ctx.store:me()
	if not r or not me or r.humanoid.Health <= 0 then
		return
	end
	local h, root = r.humanoid, r.root
	local now = ctx.store.now()

	if flight then
		stop(r)
		setNumber(h, 0)
		if not fly(ctx, r, flight, now) then
			flight = nil
		end
		return
	end

	local tub = ctx.store.snapshot.tub
	if me.state == "tub" or Seats.sits(h) then
		seated(r)
		-- на слипе из ванны не выпрыгивают
		setJump(h, tub ~= nil and tub.state ~= "sailing")
		return
	end

	local level = surface(ctx, r, now)
	local feet = feetOf(r)
	local depth = if level then level - feet else 0
	local stunned = now < stunUntil or (me.down ~= nil and now < me.down)
	if h.PlatformStand ~= stunned then
		h.PlatformStand = stunned
		if not stunned then
			h:ChangeState(State.GettingUp)
		end
	end
	local rope = me.rope
	local heavy = me.holds ~= nil and LARGE[me.holds] == true
	local smiling = now < smileUntil or (me.smile ~= nil and now < me.smile)
	setJump(h, not (heavy or smiling or stunned or rope))
	if h.AutoRotate == smiling then
		h.AutoRotate = not smiling
	end

	local speed = if smiling or stunned or rope or me.state == "moving" then 0 else Move.speed(ctx.store.snapshot, tonumber(ctx.store.id) or 0, depth, now)
	local partner = if heavy and me.helper then ctx.store:root(me.helper) else nil
	local away = if partner then flat(partner.Position - root.Position) else Vector3.zero
	local tug = if away.Magnitude > 0.1 then Motion.tether(away.Magnitude) else 0
	if tug > 0 and h.MoveDirection:Dot(away) < 0 then
		speed *= 0.3 -- от напарника не убежать
	end

	local swim = me.state == "house" and not stunned and now >= r.drySince and Motion.swimming(r.swimming, depth)
	setSwimming(r, swim)
	setNumber(h, if swim then speed / SWIM_SHARE else speed)

	if rope then
		local pose = ctx.store.pose()
		local to = Vector3.new(pose.x - root.Position.X, 0, pose.z - root.Position.Z)
		local pull = if to.Magnitude > 0.1 then to.Unit * Motion.reel(to.Magnitude, rope.finish - now) else Vector3.zero
		drive(r, pull + Vector3.yAxis * (if level then Motion.rise(level, root.Position.Y) else 0), true, swim)
	elseif swim and level then
		if h:GetState() ~= State.Swimming then
			h:ChangeState(State.Swimming)
		end
		-- в воде MoveDirection смотрит туда же, куда камера, и вниз тоже; плаваем только по поверхности
		local move = h.MoveDirection
		local side = flat(move)
		local want = if side.Magnitude > 0.05 then side.Unit * math.min(1, move.Magnitude) * speed else Vector3.zero
		drive(r, want + Vector3.yAxis * Motion.rise(level, root.Position.Y), true, true)
	elseif stunned and level and depth > 2 and now > floatFrom then
		drive(r, Vector3.yAxis * Motion.rise(level, root.Position.Y), false, true)
	else
		r.mover.Enabled = false
	end

	local shift = if tug > 0 then away.Unit * tug * dt else Vector3.zero
	if me.state == "house" and not rope then
		local pose = ctx.store.pose()
		if pose.known then
			local dx, dz = Motion.push(root.Position.X, root.Position.Z, feet, pose.x, pose.z, pose.y, dt)
			shift += Vector3.new(dx, 0, dz)
		end
	end
	if shift.Magnitude > 0 and Motion.free(root.Position.X + shift.X, root.Position.Z + shift.Z, feet) then
		root.CFrame += shift
	end

	if smiling then
		-- улыбаемся моржу в лицо, вещь остаётся за спиной
		local pose = ctx.store.pose()
		local to = Vector3.new(pose.x - root.Position.X, 0, pose.z - root.Position.Z)
		if to.Magnitude > 1 then
			local look = CFrame.lookAt(root.Position, root.Position + to)
			root.CFrame = root.CFrame:Lerp(look, 1 - math.exp(-14 * dt))
		end
	end
end

-- ---------- руки
type Arms = { left: any, right: any }
local arms: { [Model]: Arms | false } = setmetatable({}, { __mode = "k" }) :: any

local function joints(character: Model): Arms?
	local found = arms[character]
	if found == nil then
		local left = character:FindFirstChild("LeftUpperArm")
		local right = character:FindFirstChild("RightUpperArm")
		local a = left and left:FindFirstChild("LeftShoulder")
		local b = right and right:FindFirstChild("RightShoulder")
		if not a or not b then
			return nil -- персонаж ещё собирается
		end
		-- у старых персонажей здесь Motor6D, у новых AnimationConstraint; Transform есть у обоих
		local fits = (a:IsA("Motor6D") or a:IsA("AnimationConstraint")) and (b:IsA("Motor6D") or b:IsA("AnimationConstraint"))
		found = if fits then { left = a, right = b } else false
		arms[character] = found
	end
	return if found then found else nil
end

-- Анимация уже записала позу этого кадра, до физики её можно поправить. Угол вперёд, угол внутрь.
local function pose(a: Arms, forward: number, inward: number)
	a.left.Transform = CFrame.Angles(math.rad(forward), 0, math.rad(inward))
	a.right.Transform = CFrame.Angles(math.rad(forward), 0, math.rad(-inward))
end

function Body.arms(ctx: Ctx)
	local now = ctx.store.now()
	for id, p in ctx.store.snapshot.players do
		local smiling = (p.smile ~= nil and now < p.smile) or (id == ctx.store.id and now < smileUntil)
		if not p.holds and not smiling and not p.rope then
			continue
		end
		local root = ctx.store:root(id)
		local a = if root and root.Parent then joints(root.Parent :: Model) else nil
		if not a then
			continue
		end
		if smiling then
			pose(a, -38, 28)
		elseif p.rope then
			pose(a, 168, -8)
		elseif p.holds == "tea" then
			pose(a, 62, 12)
		elseif LARGE[p.holds :: string] then
			pose(a, 74, -10)
		else
			pose(a, 84, 10)
		end
	end
end

-- ---------- события
local function mine(ctx: Ctx, event: Store.Event): boolean
	return tostring(event.id) == ctx.store.id
end

-- Прыжок из воды: движок в нашем плавании сам не прыгает.
local function leap(ctx: Ctx)
	local r = rig
	local me = if ctx.store:ready() then ctx.store:me() else nil
	local now = ctx.store.now()
	if not r or not me or not r.swimming or now - kickAt < 0.6 then
		return
	end
	local level = surface(ctx, r, now)
	if not level or me.rope or (me.holds and LARGE[me.holds]) then
		return
	end
	kickAt = now
	r.drySince = now + 0.35
	setSwimming(r, false)
	local v = r.root.AssemblyLinearVelocity
	r.root.AssemblyLinearVelocity = Vector3.new(v.X, Motion.kick(level, feetOf(r), Workspace.Gravity), v.Z)
end

function Body.start(ctx: Ctx)
	local store = ctx.store
	UserInputService.JumpRequest:Connect(function()
		leap(ctx)
	end)

	store:onEvent("knock", function(e)
		local r = rig
		if not mine(ctx, e) or not r then
			return
		end
		local now = store.now()
		stunUntil = now + e.time
		floatFrom = now + 0.4
		flight = nil
		stop(r)
		r.humanoid.PlatformStand = true
		r.root.AssemblyLinearVelocity = Vector3.new(e.dx * e.speed, e.up, e.dz * e.speed)
		r.root.AssemblyAngularVelocity = Vector3.new(e.dz, 0, -e.dx) * 5
	end)

	store:onEvent("move", function(e)
		if not mine(ctx, e) then
			return
		end
		stunUntil, smileUntil = 0, 0
		if e.how == "sneeze" or e.how == "hiccup" then
			local r = rig
			local lift = if r then r.root.Size.Y / 2 + r.humanoid.HipHeight else 3
			local now = store.now()
			flight = {
				kind = "throw",
				to = Vector3.new(e.x, e.y + lift, e.z),
				time = THROW_TIME,
				since = now,
			}
		else
			flight = nil
		end
	end)

	store:onPress(function(action)
		local r = rig
		local now = store.now()
		if action == "polite" then
			-- улыбка сразу, не дожидаясь ответа сервера; если он не поверил, снимок её не подтвердит
			smileUntil = now + 0.5
		elseif action == "swing" and r and not flight then
			local p = r.root.Position
			local feet = feetOf(r)
			local to = Hold.swing(p.X, feet, p.Z)
			if to then
				flight = {
					kind = "swing",
					from = p,
					to = Vector3.new(to.x, to.y + (p.Y - feet), to.z),
					start = now,
					time = Layout.hold.gapRope.time,
					since = now,
				}
			end
		end
	end)
end

-- Вылетает ли персонаж из пасти: камера уже ждёт снаружи. Не раньше, чем экран потемнел, иначе видна склейка.
function Body.thrown(now: number): boolean
	return flight ~= nil and flight.kind == "throw" and now - flight.since > DARK
end

return Body
