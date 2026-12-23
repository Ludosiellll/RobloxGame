--!strict
-- Морж в воде: вал перед грудью, след за спиной, брызги с плеч на таране, всплеск о стену и столб воды от удара животом.
-- По этому видно, где он и куда плывёт, даже когда самого закрывает мебель. Все тела заведены заранее:
-- на ходу меняются только места и прозрачность.

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Batch = require("./Batch")
local Burst = require("./Burst")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Track = { parts: { BasePart }, at: Vector3, right: Vector3, turn: number, born: number, live: boolean }

local Surge = {}

local egg, fade = Shapes.egg, Shapes.fade
local FOAM = Color3.fromRGB(232, 244, 238)
local SEA = Color3.fromRGB(58, 132, 138)
local PARKED = CFrame.new(0, -240, 0)
local FULL = 11 -- при такой скорости вал полный
local RAM = Config.attack.ram.speed
local TRACKS = 14
local TRACK_LIFE = 2.4
local SPRAY = 20 -- клочьев пены в секунду с каждого плеча
local CRASH, COLUMN = 1.2, 1.1 -- сколько живут всплеск о стену и столб

local low: Shapes.Group
local high: Shapes.Group
local crash: Shapes.Group
local column: Shapes.Group
local tracks: { Track } = {}
local nextTrack = 1
local last = Vector3.zero
local push = 0 -- 0 стоит, 1 плывёт во всю силу
local charge = 0 -- вал тарана
local reach = 6
local debt = 0
local crashAt, crashKey = -100, -1
local columnAt, columnCf = -100, CFrame.identity

-- Перёд на −z. Низкий вал: пенный гребень уголком и горб воды под ним.
local function drawLow(): { Shapes.Spec }
	local out: { Shapes.Spec } = { fade(egg(12, 2.6, 6, 0, -0.7, 3, SEA), 0.2) }
	for i = -4, 4 do
		local side = math.abs(i)
		table.insert(out, egg(2.7, 2.3 - side * 0.25, 2.5, i * 1.55, 0.3, side * 1.1, FOAM))
	end
	return out
end

-- Вал тарана: стена воды, которую он гонит перед собой. Начало — на поверхности, когда вал встал целиком.
local function drawHigh(): { Shapes.Spec }
	local out: { Shapes.Spec } = {}
	for i = -3, 3 do
		local side = math.abs(i)
		table.insert(out, fade(egg(3.6, 8 - side * 1.1, 3, i * 2.1, 0, side * 1.2 + 0.6, SEA, -14, 0, i * -5), 0.12))
		table.insert(out, egg(2.8, 1.7, 2.6, i * 2.1, 3.5 - side * 0.55, side * 1.2 - 0.5, FOAM))
	end
	return out
end

-- Всплеск у стены: пена от воды до макушки, чтобы за ней не было видно, как меняется поза.
local function drawCrash(): { Shapes.Spec }
	local out: { Shapes.Spec } = {
		egg(6.5, 6.5, 5, 0, 5.5, -3.4, FOAM),
		egg(6.5, 5, 5, 0, 1.5, -5, FOAM),
		egg(5, 5.4, 5, 0, 9.4, -1, FOAM),
	}
	for _, s in { -1, 1 } do
		table.insert(out, egg(5.6, 6, 5, s * 4, 4, -2.6, FOAM))
		table.insert(out, egg(5, 5, 5.4, s * 5.2, 1.8, 0.6, FOAM))
		table.insert(out, egg(4.4, 4.8, 4.4, s * 3.4, 8, 0.2, FOAM))
		table.insert(out, fade(egg(3, 7, 3, s * 7, 4, -4, SEA, 0, 0, s * -24), 0.2))
	end
	return out
end

-- Столб: корона наклонных струй вокруг моржа и три высокие над головой.
local function drawColumn(): { Shapes.Spec }
	local out: { Shapes.Spec } = {}
	for i = 1, 9 do
		local a = i / 9 * 2 * math.pi
		local x, z = math.sin(a), math.cos(a)
		table.insert(out, fade(egg(2.6, 10 + i % 3 * 1.6, 2.6, x * 6, 4, z * 6, SEA, z * 20, 0, -x * 20), 0.15))
		table.insert(out, egg(2.4, 2.4, 2.4, x * 8, 9 + i % 3 * 0.8, z * 8, FOAM))
	end
	for i = 0, 2 do
		local a = i / 3 * 2 * math.pi
		table.insert(out, egg(2.4, 13, 2.4, math.sin(a) * 2, 7.5 + i * 0.8, math.cos(a) * 2, FOAM))
	end
	return out
end

local function wetAt(ctx: Ctx, x: number, z: number): (number, boolean)
	local level = Water.at(ctx.store.snapshot.water, ctx.store.now(), x, z)
	return level, level > Water.floorAt(x, z, 0) + 0.6
end

function Surge.start(ctx: Ctx)
	local folder = Instance.new("Folder")
	folder.Name = "Surge"
	local bow = Instance.new("Folder")
	bow.Name = "Bow"
	bow.Parent = folder
	low = Shapes.group("Low", drawLow(), bow)
	high = Shapes.group("High", drawHigh(), bow)
	crash = Shapes.group("Crash", drawCrash(), folder)
	column = Shapes.group("Column", drawColumn(), folder)
	for _, g in { low, high, crash, column } do
		Shapes.show(g, false)
	end
	local wake = Instance.new("Folder")
	wake.Name = "Wake"
	wake.Parent = folder
	for i = 1, TRACKS do
		local parts: { BasePart } = {}
		for k = 1, 2 do
			parts[k] = Shapes.part({ kind = "egg", size = Vector3.new(3.4, 0.18, 1), at = PARKED, color = FOAM, alpha = 1 }, wake)
		end
		tracks[i] = { parts = parts, at = Vector3.zero, right = Vector3.xAxis, turn = 0, born = 0, live = false }
	end
	folder.Parent = ctx.view

	ctx.store:onEvent("boom", function(e)
		if e.kind ~= "slam" then
			return
		end
		local level, wet = wetAt(ctx, e.x, e.z)
		if wet then
			columnAt = ctx.store.now()
			columnCf = CFrame.new(e.x, level, e.z) * CFrame.Angles(0, e.x + e.z, 0)
			Burst.spray("foam", 22, columnCf.Position, Vector3.new(0, 30, 0), 22, level - 1)
			Burst.spray("drop", 34, columnCf.Position, Vector3.new(0, 44, 0), 26, level - 1)
		end
	end)
end

local function leaveTrack(now: number, at: Vector3, right: Vector3, turn: number)
	local track = tracks[nextTrack]
	nextTrack = nextTrack % TRACKS + 1
	track.at, track.right, track.turn, track.born, track.live = at, right, turn, now, true
end

local function stepWake(ctx: Ctx, now: number)
	for _, track in tracks do
		if not track.live then
			continue
		end
		local age = now - track.born
		local gone = age > TRACK_LIFE
		track.live = not gone
		for k, part in track.parts do
			if gone then
				part.Transparency = 1
				Batch.move(part, PARKED)
				continue
			end
			local side = if k == 1 then -1 else 1
			local p = track.at + track.right * side * (2.2 + age * 2.6)
			local y = Water.at(ctx.store.snapshot.water, now, p.X, p.Z)
			part.Transparency = 0.1 + 0.9 * age / TRACK_LIFE
			-- усы расходятся: каждый отрезок чуть повёрнут наружу
			Batch.move(part, CFrame.new(p.X, y + 0.1, p.Z) * CFrame.Angles(0, track.turn + math.pi / 2 + side * 0.32, 0))
		end
	end
end

-- Кто врезался, тот и поднял стену воды: пока поза меняется, видно только пену.
local function stepCrash(ctx: Ctx, now: number, base: CFrame, level: number, wet: boolean)
	local host = ctx.store.snapshot.host
	if host.act == "stun" and host.why == "wall" and host.start ~= crashKey then
		crashKey = host.start
		crashAt = now
		local at = base * CFrame.new(0, 2, -5)
		Burst.spray("splinter", 14, at.Position, base.LookVector * -16 + Vector3.new(0, 18, 0), 18, level - 1)
		if wet then
			Burst.spray("foam", 26, at.Position, base.LookVector * -8 + Vector3.new(0, 26, 0), 22, level - 1)
			Burst.spray("drop", 44, at.Position, base.LookVector * -10 + Vector3.new(0, 34, 0), 28, level - 1)
		else
			Burst.spray("dust", 18, at.Position, Vector3.new(0, 8, 0), 16, level)
		end
		ctx.store:emit({ k = "thud", what = "crash", x = at.X, y = at.Y, z = at.Z })
	end
	local t = now - crashAt
	local on = t < CRASH and wet
	Shapes.show(crash, on)
	if on then
		-- первые мгновения держится на морже целиком, потом опадает
		local y = if t < 0.2 then 2.5 * Ease.smooth(t / 0.2) else 2.5 - 16 * ((t - 0.2) / (CRASH - 0.2)) ^ 2
		Shapes.place(crash, CFrame.new(base.X, level + y, base.Z) * base.Rotation)
	end
end

local function stepColumn(now: number)
	local t = now - columnAt
	local on = t < COLUMN
	Shapes.show(column, on)
	if on then
		local y = if t < 0.14 then -15 * (1 - Ease.smooth(t / 0.14)) else -20 * ((t - 0.14) / (COLUMN - 0.14)) ^ 2
		Shapes.place(column, columnCf * CFrame.new(0, y, 0))
	end
end

function Surge.step(ctx: Ctx, dt: number)
	local now = ctx.store.now()
	stepWake(ctx, now)
	stepColumn(now)
	local pose = ctx.store.pose()
	if not pose.known then
		return
	end
	local fx, fz = Geo.forward(pose.yaw)
	local ahead = Vector3.new(fx, 0, fz)
	local at = Vector3.new(pose.x, 0, pose.z)
	local level, wet = wetAt(ctx, pose.x, pose.z)
	local base = CFrame.lookAt(at, at + ahead)
	stepCrash(ctx, now, base, level, wet)

	local attack = ctx.store.snapshot.host.attack
	local ram = attack ~= nil and attack.kind == "ram"
	local dash = wet and (pose.speed > RAM * 0.55 or (ram and now >= (attack :: Store.Attack).hit and pose.speed > 4))
	push += ((if wet then math.clamp(pose.speed / FULL, 0, 1) else 0) - push) * Ease.follow(dt, 5)
	-- пока он целится, вода уже горбится; пошёл — вал растёт до самой стены
	local want = if dash then 1 elseif ram and wet then 0.12 else 0
	charge += math.clamp(want - charge, -dt * 2.6, dt * (if dash then 1.15 else 0.3))

	-- где у него грудь: стоя он короче, чем лёжа на воде
	if HostView.known() then
		local nose = HostView.mouth().Position - at
		reach += (math.clamp(nose.X * fx + nose.Z * fz + 2, 5, 10) - reach) * Ease.follow(dt, 6)
	end
	local front = base * CFrame.new(0, 0, -reach)
	local surface = Water.at(ctx.store.snapshot.water, now, front.X, front.Z)
	local jag = 0.18 * math.sin(now * 13)
	Shapes.show(low, push > 0.05)
	Shapes.place(low, front + Vector3.new(0, surface - 2.6 * (1 - push) + jag, 0))
	Shapes.show(high, charge > 0.02)
	Shapes.place(high, front * CFrame.new(0, 0, -1) + Vector3.new(0, surface - 5 * (1 - charge) + jag, 0))

	if wet and pose.speed > 2 and (at - last).Magnitude > math.max(2.2, pose.speed * 0.18) then
		last = at
		leaveTrack(now, at - ahead * 3, base.RightVector, pose.yaw)
	end
	debt += dt * (if dash then SPRAY elseif wet and pose.speed > 5 then 4 else 0)
	while debt >= 1 do
		debt -= 1
		for side = -1, 1, 2 do
			local from = (base * CFrame.new(side * 4, 0, -reach * 0.5)).Position + Vector3.new(0, level + 0.6, 0)
			local away = base.RightVector * side * (if dash then 13 else 6) + Vector3.new(0, if dash then 17 else 7, 0) + ahead * 5
			Burst.spray("foam", 1, from, away, if dash then 6 else 3, level - 0.6)
			if dash then
				Burst.spray("drop", 2, from, away * 1.4, 9, level - 0.6)
			end
		end
	end
end

return Surge
