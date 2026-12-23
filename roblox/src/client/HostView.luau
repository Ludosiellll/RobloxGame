--!strict
-- Морж на экране: берёт позу и действие из Store, двигает тело (файл или заглушка), руки с вещами, пасть, пуговицы.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Burst = require("./Burst")
local HostBody = require("./HostBody")
local HostModel = require("./HostModel")
local HostPose = require("./HostPose")
local Mouth = require("./Mouth")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx

local HostView = {}

local C = Look.color
local CENTER = 6 -- вокруг этой высоты тело ложится на воду
local LIE = 2.8 -- от середины лежащего тела до низа живота
local STROKE = 8.5 -- стадов на полный цикл из двух шагов
local SEAT = 4 -- высота, на которую логика сажает его в кресло
local CHAIR = Layout.spots.hostChair
local FLOAT, STAND = 2.4, 2.1 -- глубже первого плывёт, мельче второго идёт. Поток на слипе ровно 2: там он бежит
local SETTLE = 0.8
local LOOKING: { [string]: boolean } = { look = true, search = true, stare = true, hiccup = true }

local body: HostBody.Body
local play: ((act: string, chore: string?, speed: number) -> boolean)? = nil
local mouth: Mouth.Mouth
local current = HostPose.rest()
local target = HostPose.rest()
local props: { [string]: Shapes.Group } = {}

local bodyYaw = 0
local gait = 0
local lastStep = 0
local wet = 0
local afloat = false
local ground = CFrame.identity
local lastAct, lastStart = "", 0
local loudShown = false
local seen = false

-- Куда ставить вещь, которую он несёт, и откуда летят брызги. Для WorldView и Sound.
function HostView.hand(): CFrame
	return body.hand
end

-- Между ладонями: так он держит гармонь.
function HostView.hands(): CFrame
	local a, b = body.hand, body.handLeft
	return CFrame.new((a.Position + b.Position) / 2) * ground.Rotation
end

function HostView.mouth(): CFrame
	return body.mouth
end

function HostView.top(): Vector3
	return ground * Vector3.new(0, 14, 0)
end

function HostView.known(): boolean
	return seen
end

-- Насколько близко игрок к моржу: 1 рядом, 0 дальше range.
local function closeness(ctx: Ctx, range: number): number
	local root = ctx.store:root(ctx.store.id)
	if not root then
		return 0
	end
	return math.clamp(1 - (root.Position - ground.Position).Magnitude / range, 0, 1)
end

local function shake(ctx: Ctx, power: number, time: number, range: number)
	local near = closeness(ctx, range)
	if near > 0 then
		ctx.store:emit({ k = "shake", power = power * near, time = time })
	end
end

local function makeProps(view: Instance)
	local holder = Instance.new("Model")
	holder.Name = "HostProps"
	holder.Parent = view
	Shapes.outline(holder, C.ink)
	props.cup = Shapes.group("Cup", {
		Shapes.rod(1.5, 1.5, 0, 0, 0, C.rope),
		Shapes.rod(1.25, 0.1, 0, 0.74, 0, C.ochreDark),
		Shapes.box(0.25, 0.8, 0.9, 0, 0, 0.95, C.rope),
		Shapes.rod(2.1, 0.18, 0, -0.8, 0, C.teal),
	}, holder)
	props.pot = Shapes.group("Pot", {
		Shapes.egg(2.1, 1.7, 2.1, 0, 0, 0, C.teal),
		Shapes.rod(1.1, 0.3, 0, 0.85, 0, C.gold),
		Shapes.rod(0.35, 1.5, 0, 0.35, -1.25, C.gold, -50, 0, 0),
		Shapes.box(0.25, 0.3, 1.4, 0, 1.25, 0.2, C.leather),
	}, holder)
	props.ladle = Shapes.group("Ladle", {
		Shapes.rod(0.26, 4, 0, -0.9, 0, C.plank),
		Shapes.egg(1.1, 0.8, 1.1, 0, -2.9, 0, C.gold),
	}, holder)
	props.key = Shapes.group("Key", {
		Shapes.rod(0.3, 1.8, 0, 0, -0.8, C.gold, 90, 0, 0),
		Shapes.box(1.5, 0.8, 0.25, 0, 0, 0.2, C.gold),
	}, holder)
	props.loop = Shapes.group("Loop", (function()
		local out: { Shapes.Spec } = {}
		Shapes.ring(out, 10, 1.7, 0.42, 0, C.rope)
		return out
	end)(), holder)
	for _, group in props do
		Shapes.show(group, false)
	end
end

local IN_HAND: { [string]: string } = { tea = "pot", soup = "ladle", clock = "key" }
local TILT: { [string]: CFrame } = {
	pot = CFrame.new(0, -0.6, -0.3),
	ladle = CFrame.new(0, 0, -0.2) * CFrame.Angles(math.rad(-20), 0, 0),
	key = CFrame.new(0, 0, -0.6),
	cup = CFrame.new(0, -0.1, -0.5),
}

local function placeProps(act: string, chore: string?, t: number, attack: Store.Attack?, now: number)
	local held: string? = if act == "chore" and chore then IN_HAND[chore] elseif act == "sip" then "cup" else nil
	local lasso = act == "rope" and attack ~= nil and now < attack.hit
	for name, group in props do
		Shapes.show(group, name == held or (name == "loop" and lasso))
	end
	if held then
		local cf = CFrame.new(body.hand.Position) * ground.Rotation * TILT[held]
		if held == "pot" then
			cf *= CFrame.Angles(math.rad(-26 - 12 * math.sin(t * 1.3)), 0, 0)
		elseif held == "cup" then
			-- чашка наклоняется вместе с глотком
			cf *= CFrame.Angles(math.rad(50 * math.clamp((t - 0.9) * 2, 0, 1) * math.clamp((2.4 - t) * 2.5, 0, 1)), 0, 0)
		end
		Shapes.place(props[held], cf)
	end
	if lasso then
		local w = t * 13
		local spin = CFrame.new(math.cos(w) * 1.6, 2.4, math.sin(w) * 1.6) * CFrame.Angles(0.25 * math.sin(w), -w, 0.25 * math.cos(w))
		Shapes.place(props.loop, CFrame.new(body.hand.Position) * spin)
	end
end

-- Начало действия: разовые брызги и толчки.
local function began(ctx: Ctx, act: string, before: string, t: number)
	if t > 0.6 then
		return -- вошли посреди действия, хлопать поздно
	end
	if act == "sneeze" then
		local out = body.mouth.LookVector
		Burst.spray("drop", 40, body.mouth.Position, out * 46 + Vector3.new(0, 6, 0), 16, ground.Y)
		Burst.spray("steam", 12, body.mouth.Position, out * 30, 8)
		shake(ctx, 1, 0.7, 110)
	elseif act == "hiccup" then
		shake(ctx, 0.2, 0.2, 40)
	elseif act == "stare" then
		shake(ctx, 0.16, 0.15, 45)
	elseif act == "stun" then
		Burst.spray("spark", 14, HostView.top(), Vector3.new(0, 8, 0), 16, ground.Y)
		if before == "ram" then
			Burst.spray("splinter", 14, body.mouth.Position, ground.LookVector * -18 + Vector3.new(0, 16, 0), 18, ground.Y)
			shake(ctx, 0.7, 0.5, 100)
		end
	end
end

local function footsteps(ctx: Ctx, act: string, speed: number)
	local n = math.floor(gait / math.pi - 0.5)
	if n == lastStep then
		return
	end
	lastStep = n
	if speed < 2 or wet > 0.5 or act == "greet" then
		return
	end
	local side = if n % 2 == 0 then -2.1 else 2.1
	local at = ground * Vector3.new(side, 0.3, -2)
	Burst.spray("dust", 3, at, Vector3.new(0, 3, 0), 7)
	ctx.store:emit({ k = "step", x = at.X, y = at.Y, z = at.Z, power = math.min(1, speed / 14) })
	shake(ctx, 0.09, 0.14, 34)
end

-- Тело отстаёт от взгляда: сначала поворачивается голова, корпус догоняет.
local function turnBody(yaw: number, looking: boolean, dt: number): number
	local slack = if looking then math.rad(58) else math.rad(10)
	local d = Geo.angleDiff(bodyYaw, yaw)
	local excess = math.max(0, math.abs(d) - slack) * math.sign(d)
	bodyYaw += excess * (1 - math.exp(-dt * 9))
	if not looking then
		bodyYaw += Geo.angleDiff(bodyYaw, yaw) * (1 - math.exp(-dt * 5))
	end
	return math.deg(math.clamp(Geo.angleDiff(bodyYaw, yaw), -1.3, 1.3))
end

-- Высота ступней: на полу, в кресле или на плаву.
local function height(snapshot: Store.Snapshot, now: number, x: number, z: number, seat: number, prone: number): number
	local floor = Water.floorAt(x, z, 0)
	local level = Water.at(snapshot.water, now, x, z)
	local stand = floor
	if wet > 0 then
		stand = floor + (math.max(floor, level - 4.8) - floor) * wet
	end
	local lie = math.max(if wet > 0.5 then level + 0.3 else -100, floor + LIE) - CENTER
	return stand + (lie - stand) * prone + 0.3 * seat + 1.3 * math.sin(math.pi * seat)
end

local function makeBody(view: Instance): HostBody.Body
	local models = ReplicatedStorage:FindFirstChild("Models")
	local source = models and models:FindFirstChild("Walrus")
	if source then
		local ok, made: any = pcall(HostModel.new, source, view)
		if ok and made then
			local model = made :: HostModel.Body
			play = function(act: string, chore: string?, speed: number): boolean
				return model:play(act, chore, speed)
			end
			return model
		end
		warn(`[Морж] модель Walrus не подошла, показываю заглушку: {made}`)
	end
	return HostBody.new(view)
end

function HostView.start(ctx: Ctx)
	local store = ctx.store
	body = makeBody(ctx.view)
	mouth = Mouth.new(ctx.view)
	makeProps(ctx.view)
	local runId = 0
	store:changed("run", function(run: any)
		local torn = body:buttons(run.buttons)
		if torn and run.id == runId then
			local root = store:root(store.id)
			local toward = if root then root.Position - torn.Position else ground.LookVector
			Burst.spray("button", 1, torn.Position, toward.Unit * 22 + Vector3.new(0, 24, 0), 5, ground.Y + 0.3)
			Burst.spray("spark", 8, torn.Position, Vector3.new(0, 6, 0), 14, ground.Y)
		end
		runId = run.id
	end)
	store:onEvent("pepper", function()
		Burst.spray("pepper", 24, HostView.top(), Vector3.new(0, 1, 0), 5, ground.Y)
	end)
end

function HostView.step(ctx: Ctx, dt: number)
	local store = ctx.store
	local snapshot = store.snapshot
	local pose = store.pose()
	if not pose.known then
		return
	end
	local host = snapshot.host
	local now = store.now()
	local t = math.max(0, now - host.start)
	local act = host.act
	if not seen then
		seen = true
		bodyYaw = pose.yaw
	end

	local depth = Water.at(snapshot.water, now, pose.x, pose.z) - Water.floorAt(pose.x, pose.z, 0)
	afloat = depth > (if afloat then STAND else FLOAT)
	wet += ((if afloat then 1 else 0) - wet) * (1 - math.exp(-dt * 4))
	gait += pose.speed * dt * 2 * math.pi / STROKE * (if wet > 0.5 then 0.42 else 1) + (if wet > 0.5 then dt * 1.6 else 0)

	-- pose.y в воде — глубина посадки тела, и только у кресла это посадка в кресло
	local seat = if not afloat and Geo.distance(pose.x, pose.z, CHAIR.x, CHAIR.z) < 7 and depth < 1.5 then math.clamp(pose.y / SEAT, 0, 1) else 0
	local attack = host.attack
	if attack and now >= attack.hit and now < attack.hit + SETTLE then
		act = attack.kind -- на слипе логика сразу пишет swim, а удар ещё должен отыграть
	end
	HostPose.at(target, {
		act = act,
		t = t,
		left = if host.finish then math.max(0, host.finish - now) else 1000,
		chore = host.chore,
		speed = pose.speed,
		gait = gait,
		seated = seat > 0.5,
		wet = wet,
		attack = if attack then { kind = attack.kind, warn = attack.hit - attack.start, toHit = attack.hit - now } else nil,
	})
	-- голова чуть опережает нарисованный поворот: сервер уже знает, куда он смотрит
	local headYaw = turnBody(pose.yaw + math.clamp(pose.ahead * 0.5, -0.35, 0.35), LOOKING[act] == true, dt)
	target.headYaw += headYaw * 0.8
	target.spineYaw += headYaw * 0.2
	HostPose.follow(current, target, 1 - math.exp(-dt * HostPose.rate(act)))

	local animated = play ~= nil and (play :: any)(act, host.chore, pose.speed)
	local prone = if animated then 0 else current.prone
	local y = height(snapshot, now, pose.x, pose.z, seat, prone)
	ground = CFrame.new(pose.x, y, pose.z) * CFrame.Angles(0, bodyYaw, 0)
	local base = ground
	if not animated then
		base = ground
			* CFrame.new(0, CENTER + current.rootY, -current.rootZ)
			* CFrame.Angles(math.rad(-current.rootPitch - 82 * current.prone), math.rad(current.rootYaw), math.rad(current.rootRoll))
			* CFrame.new(0, -CENTER, 0)
	end
	body:pose(base, current, dt, pose.speed, seat > 0.5)

	if act ~= lastAct or host.start ~= lastStart then
		began(ctx, act, lastAct, t)
		lastAct, lastStart = act, host.start
	end
	footsteps(ctx, act, pose.speed)
	placeProps(act, host.chore, t, attack, now)
	mouth:step(body.mouth, if act == "yawn" then current.jaw else 0, act == "yawn", now)

	body:gold(if host.belly then 0.65 + 0.35 * math.sin(now * 5) else 0)
	local phase = snapshot.run.phase
	local loud = (phase == "loud" or phase == "finale") and not (act == "rage" and t < 0.95)
	if loud ~= loudShown then
		loudShown = loud
		body:loud(loud)
		if loud and act == "rage" then
			shake(ctx, 0.8, 1.2, 120)
		end
	end
	-- из рукавов льёт вода, пока он на ногах
	if loud and wet < 0.5 and math.random() < dt * 22 then
		local from = if math.random() < 0.5 then body.hand else body.handLeft
		Burst.spray("drop", 1, from.Position + Vector3.new(0, 1.6, 0), Vector3.new(0, -8, 0), 5, ground.Y)
	end
end

return HostView
