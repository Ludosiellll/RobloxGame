--!strict
-- Морж на экране: берёт позу и действие из Store и двигает тело — модель из файла (HostModel) или заглушку из простых тел.
-- Общее для обоих: пуговицы, брызги, толчки, свет, пасть с Сердцем.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Burst = require("./Burst")
local HostBody = require("./HostBody")
local HostModel = require("./HostModel")
local HostPose = require("./HostPose")
local HostProps = require("./HostProps")
local Mouth = require("./Mouth")
local Store = require("./Store")

type Ctx = Store.Ctx

local HostView = {}

local CENTER = 6 -- вокруг этой высоты тело ложится на воду
local LIE = 2.8 -- от середины лежащего тела до низа живота
local STROKE = 8.5 -- стадов на полный цикл из двух шагов
local SEAT = 4 -- высота, на которую логика сажает его в кресло
local CHAIR = Layout.spots.hostChair
local FLOAT, STAND = 2.4, 2.1 -- глубже первого плывёт, мельче второго идёт. Поток на слипе ровно 2: там он бежит
local SETTLE = 0.8
local LOOKING: { [string]: boolean } = { look = true, search = true, stare = true, hiccup = true }

local drawn: HostBody.Body? = nil -- заглушка из простых тел
local rigged: HostModel.Body? = nil -- морж из файла
local mouth: Mouth.Mouth
local current = HostPose.rest()
local target = HostPose.rest()
local props: HostProps.Props? = nil

local bodyYaw = 0
local gait = 0
local lastStep = 0
local wet = 0
local afloat = false
local ground = CFrame.identity
local lastAct, lastStart = "", 0
local loudShown = false
local seen = false
local buttonsShown = -1
local visit = 0
local sewn = -math.huge

-- Правая ладонь. С ношей — место, где её держать.
function HostView.hand(): CFrame
	return if rigged then rigged.hand elseif drawn then drawn.hand else CFrame.identity
end

local function handLeft(): CFrame
	return if rigged then rigged.handLeft elseif drawn then drawn.handLeft else CFrame.identity
end

-- Между ладонями: так он держит гармонь. nil — она уже нарисована вместе с моржом.
function HostView.hands(): CFrame?
	if rigged then
		return rigged.hands
	end
	return CFrame.new((HostView.hand().Position + handLeft().Position) / 2) * ground.Rotation
end

function HostView.mouth(): CFrame
	return if rigged then rigged.mouth elseif drawn then drawn.mouth else CFrame.identity
end

function HostView.top(): Vector3
	return if rigged then rigged.top else ground * Vector3.new(0, 14, 0)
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

local IN_HAND: { [string]: string } = { tea = "teapot", soup = "ladle", clock = "key" }
local TILT: { [string]: CFrame } = {
	teapot = CFrame.new(0, -0.6, -0.3),
	ladle = CFrame.new(0, 0, -0.2) * CFrame.Angles(math.rad(-20), 0, 0),
	key = CFrame.new(0, 0, -0.6),
	cup = CFrame.new(0, -0.1, -0.5),
}

-- Вещи в лапах заглушки. У модели их раскладывает HostModel.
local function placeProps(hand: Vector3, act: string, chore: string?, t: number, attack: Store.Attack?, now: number)
	local held: HostProps.Held = {}
	local name: string? = if act == "chore" and chore then IN_HAND[chore] elseif act == "sip" then "cup" else nil
	if name then
		local cf = CFrame.new(hand) * ground.Rotation * TILT[name]
		if name == "teapot" then
			cf *= CFrame.Angles(math.rad(-26 - 12 * math.sin(t * 1.3)), 0, 0)
		elseif name == "cup" then
			-- чашка наклоняется вместе с глотком
			cf *= CFrame.Angles(math.rad(50 * math.clamp((t - 0.9) * 2, 0, 1) * math.clamp((2.4 - t) * 2.5, 0, 1)), 0, 0)
		end
		held[name] = cf
	end
	if act == "rope" and attack ~= nil and now < attack.hit then
		local w = t * 13
		local spin = CFrame.new(math.cos(w) * 1.6, 2.4, math.sin(w) * 1.6) * CFrame.Angles(0.25 * math.sin(w), -w, 0.25 * math.cos(w))
		held.loop = CFrame.new(hand) * spin
	end
	HostProps.show(props :: HostProps.Props, held)
end

-- Начало действия: разовые брызги и толчки.
local function began(ctx: Ctx, act: string, before: string, t: number)
	if t > 0.6 then
		return -- вошли посреди действия, хлопать поздно
	end
	if act == "sneeze" then
		local from = HostView.mouth().Position
		local out = ground.LookVector
		Burst.spray("drop", 40, from, out * 46 + Vector3.new(0, 6, 0), 16, ground.Y)
		Burst.spray("steam", 12, from, out * 30, 8)
		shake(ctx, 1, 0.7, 110)
	elseif act == "hiccup" then
		shake(ctx, 0.2, 0.2, 40)
	elseif act == "stare" then
		shake(ctx, 0.16, 0.15, 45)
	elseif act == "stun" then
		Burst.spray("spark", 14, HostView.top(), Vector3.new(0, 8, 0), 16, ground.Y)
		if before == "ram" then
			Burst.spray("splinter", 14, HostView.mouth().Position, ground.LookVector * -18 + Vector3.new(0, 16, 0), 18, ground.Y)
			shake(ctx, 0.7, 0.5, 100)
		end
	end
end

local function footstep(ctx: Ctx, at: Vector3, speed: number)
	Burst.spray("dust", 3, at, Vector3.new(0, 3, 0), 7)
	ctx.store:emit({ k = "step", x = at.X, y = at.Y, z = at.Z, power = math.min(1, speed / 14) })
	shake(ctx, 0.09, 0.14, 34)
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
	footstep(ctx, ground * Vector3.new(if n % 2 == 0 then -2.1 else 2.1, 0.3, -2), speed)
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

-- Заглушка: тело гнёт HostPose.
-- Сердце ещё в сундуке у него в животе.
local function full(ctx: Ctx): boolean
	local heart = ctx.store.snapshot.items.heart
	return heart ~= nil and heart.state == "chest"
end

local function drive(ctx: Ctx, body: HostBody.Body, act: string, t: number, dt: number)
	local store = ctx.store
	local snapshot, pose, now = store.snapshot, store.pose(), store.now()
	local host = snapshot.host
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

	local y = height(snapshot, now, pose.x, pose.z, seat, current.prone)
	ground = CFrame.new(pose.x, y, pose.z) * CFrame.Angles(0, bodyYaw, 0)
	local base = ground
		* CFrame.new(0, CENTER + current.rootY, -current.rootZ)
		* CFrame.Angles(math.rad(-current.rootPitch - 82 * current.prone), math.rad(current.rootYaw), math.rad(current.rootRoll))
		* CFrame.new(0, -CENTER, 0)
	body:pose(base, current, dt, pose.speed, seat > 0.5)
	footsteps(ctx, act, pose.speed)
	placeProps(body.hand.Position, act, host.chore, t, attack, now)
	mouth:step(body.mouth, if act == "yawn" then current.jaw else 0, full(ctx), now)
end

local function buttons(count: number): CFrame?
	if rigged then
		return HostModel.buttons(rigged, count)
	elseif drawn then
		return drawn:buttons(count)
	end
	return nil
end

-- Взять моржа из файла, а нет его или не подошёл — заглушку. Зовётся и посреди игры: модель может прийти позже.
local function dress(ctx: Ctx)
	local models = ReplicatedStorage:FindFirstChild("Models")
	local source = models and models:FindFirstChild("Walrus")
	local made = if source then HostModel.new(source, models and models:FindFirstChild("Maw"), ReplicatedStorage, ctx.view, ctx.store) else nil
	if rigged then
		HostModel.destroy(rigged)
	end
	rigged = made
	if made then
		if drawn then
			drawn.model:Destroy()
			drawn = nil
		end
		if props then
			HostProps.destroy(props)
			props = nil
		end
	elseif not drawn then
		drawn = HostBody.new(ctx.view)
		props = HostProps.new(ctx.view, false)
	end
	loudShown = false
	if buttonsShown >= 0 then
		buttons(buttonsShown)
	end
end

-- Модель кладут и меняют по частям: ждём, пока всё придёт, и переодеваем один раз.
local function watch(ctx: Ctx)
	local asked = 0
	local function changed()
		asked += 1
		local mine = asked
		task.delay(0.3, function()
			if mine == asked then
				dress(ctx)
			end
		end)
	end
	local function ours(d: Instance, models: Instance): boolean
		return d:FindFirstAncestor("Walrus") ~= nil or d:FindFirstAncestor("Maw") ~= nil or (d.Parent == models and (d.Name == "Walrus" or d.Name == "Maw"))
	end
	local function follow(models: Instance)
		models.DescendantAdded:Connect(function(d)
			if ours(d, models) then
				changed()
			end
		end)
		models.ChildRemoved:Connect(function(d)
			if d.Name == "Walrus" or d.Name == "Maw" then
				changed()
			end
		end)
	end
	local models = ReplicatedStorage:FindFirstChild("Models")
	if models then
		follow(models)
	end
	ReplicatedStorage.ChildAdded:Connect(function(d)
		if d.Name == "Models" then
			follow(d)
			changed()
		end
	end)
end

local function setButtons(ctx: Ctx, count: number, same: boolean)
	local before = buttonsShown
	if count == before then
		return
	end
	buttonsShown = count
	local at = buttons(count)
	if not at or not same or before < 0 then
		return
	end
	if count > before then
		-- пришили обратно
		sewn = ctx.store.now()
		Burst.spray("spark", 14, at.Position, at.LookVector * 5 + Vector3.new(0, 5, 0), 9, ground.Y)
		return
	end
	local root = ctx.store:root(ctx.store.id)
	local toward = if root then root.Position - at.Position else ground.LookVector
	Burst.spray("button", 1, at.Position, toward.Unit * 22 + Vector3.new(0, 24, 0), 5, ground.Y + 0.3)
	Burst.spray("spark", 8, at.Position, Vector3.new(0, 6, 0), 14, ground.Y)
end

function HostView.start(ctx: Ctx)
	local store = ctx.store
	mouth = Mouth.new(ctx.view)
	dress(ctx)
	watch(ctx)
	store:changed("run", function(run: any)
		setButtons(ctx, run.buttons, run.id == visit)
		visit = run.id
	end)
	store:onEvent("served", function(e)
		-- событие и снимок приходят в любом порядке, а пуговица одна
		if e.button and buttonsShown >= 0 and store.now() - sewn > 1 then
			setButtons(ctx, math.min(buttonsShown + 1, store.snapshot.run.buttonsMax), true)
		end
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
		if rigged then
			rigged.yaw = pose.yaw
		end
	end

	if rigged then
		HostModel.drive(rigged, store, dt)
		ground = rigged.ground
		if rigged.step then
			footstep(ctx, rigged.step, pose.speed)
		end
		mouth:step(rigged.mouth, rigged.open, full(ctx), now, rigged.core)
	elseif drawn then
		drive(ctx, drawn, act, t, dt)
	end

	if act ~= lastAct or host.start ~= lastStart then
		began(ctx, act, lastAct, t)
		lastAct, lastStart = act, host.start
	end

	local gold = if host.belly then 0.65 + 0.35 * math.sin(now * 5) else 0
	local phase = snapshot.run.phase
	local loud = (phase == "loud" or phase == "finale") and not (act == "rage" and t < 0.95)
	if rigged then
		HostModel.gold(rigged, gold)
	elseif drawn then
		drawn:gold(gold)
	end
	if loud ~= loudShown then
		loudShown = loud
		if rigged then
			HostModel.loud(rigged, loud)
		elseif drawn then
			drawn:loud(loud)
		end
		if loud and act == "rage" then
			shake(ctx, 0.8, 1.2, 120)
		end
	end
	-- из рукавов льёт вода, пока он на ногах
	if loud and math.random() < dt * 22 and (if rigged then not rigged.wet else wet < 0.5) then
		local side = if math.random() < 0.5 then "R" else "L"
		local from = if rigged then rigged.rig:where("Cuff." .. side).Position else (if side == "R" then HostView.hand() else handLeft()).Position + Vector3.new(0, 1.6, 0)
		Burst.spray("drop", 1, from, Vector3.new(0, -8, 0), 5, ground.Y)
	end
end

return HostView
