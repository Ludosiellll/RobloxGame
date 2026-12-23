--!strict
-- Вода — плоские рисованные полотна на высоте из core/Water: одно на комнату, полоса по слипу, море, трюм.
-- Живой её делает пена: штрихи, каймы у стен и мебели, круги от тел. Кайма меняется рывками, как в рисованном кадре.
-- Поверхность качается целиком, как вода в тазу, по ней идут длинные валы. Вода вокруг моржа — в Surge.

local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Hold = require("@game/ReplicatedStorage/Shared/core/Hold")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Batch = require("./Batch")
local Burst = require("./Burst")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
-- drop: насколько ниже поверхности; from и to: при какой воде видно
type Sheet = { part: BasePart, x: number, z: number, drop: number, from: number, to: number }
type Swell = { part: BasePart, x: number, z: number, along: number, speed: number }
type Streak = { part: BasePart, x: number, z: number, phase: number, room: number }
type Stretch = { part: BasePart, from: number, to: number, start: { x: number, z: number }, finish: { x: number, z: number } }
type Ripple = { part: BasePart, at: Vector3, age: number, size: number, live: boolean }

local WaterView = {}

local SEA = Color3.fromRGB(38, 104, 112)
local DEEP = Color3.fromRGB(28, 78, 92)
local DREAM = Color3.fromRGB(72, 66, 140)
local FOAM = Color3.fromRGB(224, 240, 234)
local THICK = 0.3
local PARKED = CFrame.new(0, -280, 0)
local STREAKS = 40
local RIPPLES = 14
local FRAME = 0.125 -- кадр рисованной пены
local FRONT = 30 -- скорость волны, которая бежит из ворот
local GATE_S = Layout.door.z - Layout.rail[1][2]
local LENGTH = Geo.railLength(Layout.rail)
local PIECE = 8
local HOLD_LEVEL = -2.2
local TILT = 0.0045 -- наклон всей поверхности: у стен зала это треть стада
local SWELLS = 9
local PALE = Color3.fromRGB(70, 148, 150)

local sheets: { Sheet } = {}
local collars: { Sheet } = {}
local swells: { Swell } = {}
local streaks: { Streak } = {}
local stream: { Stretch } = {}
local floats: { BasePart } = {}
local ripples: { Ripple } = {}
local nextRipple = 1
local wave: Shapes.Group
local dry = true
local streamShown = false
local nextFrame = 0
local tick = 0
local wakeAt = 0
local crossed: { [string]: boolean } = {}
local hostDown = false
local random = Random.new(7)

local function sheet(sx: number, sy: number, sz: number, color: Color3, alpha: number, parent: Instance, name: string?): BasePart
	return Shapes.part({ kind = "box", size = Vector3.new(sx, sy, sz), at = PARKED, color = color, alpha = alpha, name = name }, parent)
end

local function streak(parent: Instance, long: number): BasePart
	return Shapes.part({ kind = "egg", size = Vector3.new(long, 0.14, random:NextNumber(0.45, 0.9)), at = PARKED, color = FOAM }, parent)
end

local function buildHouse(folder: Instance)
	for i, r in Layout.rooms do
		local x, z, sx, sz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.x1 - r.x0, r.z1 - r.z0
		table.insert(sheets, { part = sheet(sx, THICK, sz, SEA, 0.22, folder), x = x, z = z, drop = THICK / 2, from = 0, to = 100 })
		local share = math.max(2, math.round(STREAKS * sx * sz / 6400))
		for _ = 1, share do
			table.insert(streaks, {
				part = streak(folder, random:NextNumber(2.5, 6)),
				x = random:NextNumber(r.x0 + 3, r.x1 - 3),
				z = random:NextNumber(r.z0 + 3, r.z1 - 3),
				phase = random:NextNumber(0, 6.28),
				room = i,
			})
		end
	end
	-- Кайма стоит на стене ребром: по ней издалека видно, докуда дошла вода. В проёмах стены нет — нет и каймы.
	for _, w in Layout.walls do
		local thin = w.sx < w.sz
		for _, side in { -1, 1 } do
			local x = w.x + (if thin then side * (w.sx / 2 + 0.2) else 0)
			local z = w.z + (if thin then 0 else side * (w.sz / 2 + 0.2))
			if Layout.roomAt(x + (if thin then side else 0), z + (if thin then 0 else side)) then
				local line = sheet(if thin then 0.7 else w.sx, 0.6, if thin then w.sz else 0.7, FOAM, 0.05, folder, "line")
				table.insert(collars, { part = line, x = x, z = z, drop = 0, from = w.y0, to = w.y1 })
			end
		end
	end
	for _, f in Layout.furniture do
		if f.y0 < 1 then
			local collar = sheet(f.sx + 1.6, 0.16, f.sz + 1.6, FOAM, 0.1, folder, "collar")
			table.insert(collars, { part = collar, x = f.x, z = f.z, drop = 0.05, from = f.y0, to = f.y1 + 0.2 })
		end
	end
	local hall = Layout.rooms[1]
	for i = 1, SWELLS do
		local long = random:NextNumber(14, 22)
		swells[i] = {
			part = Shapes.part(Shapes.fade(Shapes.egg(long, 0.7, 3.4, 0, -300, 0, PALE), 0.35), folder),
			x = random:NextNumber(hall.x0 + 12, hall.x1 - 12),
			z = hall.z0,
			along = i / SWELLS,
			speed = random:NextNumber(0.05, 0.075),
		}
	end
end

local function buildSlip(folder: Instance)
	local s = GATE_S
	while s < LENGTH - 1 do
		local to = math.min(LENGTH, s + PIECE)
		table.insert(stream, {
			part = sheet(Layout.slipWidth, THICK, PIECE + 0.6, SEA, 0.25, folder),
			from = s,
			to = to,
			start = Geo.railAt(Layout.rail, s),
			finish = Geo.railAt(Layout.rail, to),
		})
		s = to
	end
	for i = 1, 14 do
		floats[i] = streak(folder, 5)
	end
	local crest: { Shapes.Spec } = {}
	for i = -3, 3 do
		table.insert(crest, Shapes.egg(3.4, 3 - math.abs(i) * 0.3, 3.2, i * 2.3, 0.6, math.abs(i) * 0.35, FOAM))
	end
	table.insert(crest, Shapes.egg(16, 2.6, 5, 0, 0.1, 2, SEA))
	wave = Shapes.group("Wave", crest, folder)
	Shapes.show(wave, false)
end

function WaterView.start(ctx: Ctx)
	local folder = Instance.new("Folder")
	folder.Name = "Water"
	buildHouse(folder)
	buildSlip(folder)

	local sea = sheet(1200, 1, 900, DEEP, 0.12, folder)
	sea.CFrame = CFrame.new(0, Layout.seaLevel - 0.5, 60 + 450)
	for i = 0, 15 do
		local line = streak(folder, 14)
		line.CFrame = CFrame.new(-90 + (i * 47) % 180, Layout.seaLevel + 0.05, 105 + (i * 31) % 110)
	end
	local h = Layout.hold
	local pit = sheet(h.width, 0.4, h.length, DREAM, 0.15, folder)
	pit.CFrame = CFrame.new(h.origin.x, h.origin.y + HOLD_LEVEL, h.origin.z + h.length / 2)

	for i = 1, RIPPLES do
		ripples[i] = {
			part = Shapes.part({ kind = "rod", size = Vector3.new(0.1, 2, 2), at = PARKED, color = FOAM, alpha = 1 }, folder),
			at = Vector3.zero,
			age = 1,
			size = 1,
			live = false,
		}
	end
	folder.Parent = ctx.view
end

-- Круг на воде: растёт и тает.
local function ripple(at: Vector3, size: number)
	local r = ripples[nextRipple]
	nextRipple = nextRipple % RIPPLES + 1
	r.at, r.size, r.age, r.live = at, size, 0, true
end

local function stepRipples(dt: number)
	for _, r in ripples do
		if not r.live then
			continue
		end
		r.age += dt / 0.9
		if r.age >= 1 then
			r.live = false
			r.part.Transparency = 1
			Batch.move(r.part, PARKED)
			continue
		end
		local d = r.size * (0.4 + 1.2 * math.sqrt(r.age))
		r.part.Size = Vector3.new(0.1, d, d)
		r.part.Transparency = 0.45 + 0.55 * r.age
		Batch.move(r.part, CFrame.new(r.at) * CFrame.Angles(0, 0, math.pi / 2))
	end
end

local function parkHouse()
	for _, list in { sheets, collars } do
		for _, s in list do
			Batch.move(s.part, PARKED)
		end
	end
	for _, s in streaks do
		Batch.move(s.part, PARKED)
	end
	for _, s in swells do
		Batch.move(s.part, PARKED)
	end
end

local function stepHouse(level: number, now: number, drawn: boolean)
	local calm = math.min(1, level) -- мелкая вода не качается, иначе из-под неё вылез бы пол
	local swell = 0.18 * calm * math.sin(now * 1.5)
	local ax, az = TILT * calm * math.sin(now * 0.9), TILT * calm * math.sin(now * 0.7 + 2)
	local tilt = CFrame.Angles(math.atan(-az), 0, math.atan(ax))
	local function top(x: number, z: number): number
		return level + swell + ax * x + az * z
	end
	for _, s in sheets do
		Batch.move(s.part, CFrame.new(s.x, top(s.x, s.z) - s.drop, s.z) * tilt)
	end
	-- длинные валы идут через зал от ворот вглубь
	local hall = Layout.rooms[1]
	for i, s in swells do
		local k = (s.along + now * s.speed) % 1
		local z = hall.z1 - 3 - (hall.z1 - hall.z0 - 6) * k
		-- у стен вал ложится, поэтому не появляется и не пропадает рывком
		local y = top(s.x, z) - 0.2 - 0.6 * (1 - math.sin(math.pi * k)) - (1 - calm)
		Batch.move(s.part, CFrame.new(s.x, y, z) * CFrame.Angles(0, 0.12 * math.sin(i * 2), 0))
	end
	if not drawn then
		return
	end
	-- кайма и штрихи: восемь рисованных кадров в секунду
	for i, s in collars do
		if level < s.from + 0.1 or level > s.to then
			Batch.move(s.part, PARKED)
			continue
		end
		local jag = 0.1 * math.sin(tick * 2.1 + i * 1.7)
		Batch.move(s.part, CFrame.new(s.x, top(s.x, s.z) - s.drop + jag, s.z) * tilt)
	end
	for _, s in streaks do
		local r = Layout.rooms[s.room]
		local wide = r.x1 - r.x0 - 6
		local x = r.x0 + 3 + (s.x - r.x0 - 3 + now * 1.3) % wide
		local z = s.z + 0.7 * math.sin(now * 0.9 + s.phase)
		Batch.move(s.part, CFrame.new(x, top(x, z) + 0.04, z) * CFrame.Angles(0, 0.35 * math.sin(now * 0.5 + s.phase), 0))
	end
end

local function height(ctx: Ctx, p: { x: number, z: number }, now: number): number
	return Water.at(ctx.store.snapshot.water, now, p.x, p.z)
end

-- Волна из ворот: полосы слипа всплывают за ней по очереди.
local function stepSlip(ctx: Ctx, now: number)
	local from = ctx.store.snapshot.water.drainFrom
	if from == nil or now < from then
		if streamShown then
			streamShown = false
			for _, p in stream do
				Batch.move(p.part, PARKED)
			end
			for _, f in floats do
				Batch.move(f, PARKED)
			end
			Shapes.show(wave, false)
		end
		return
	end
	streamShown = true
	local front = GATE_S + (now - from) * FRONT
	for _, p in stream do
		if front < p.from then
			continue
		end
		local rise = math.clamp((front - p.from) / PIECE, 0, 1)
		local y0, y1 = height(ctx, p.start, now), height(ctx, p.finish, now)
		local sink = (1 - rise) * -2.4 - THICK / 2 + 0.08 * math.sin(now * 5 - p.from)
		Batch.move(p.part, CFrame.lookAt(
			Vector3.new((p.start.x + p.finish.x) / 2, (y0 + y1) / 2 + sink, (p.start.z + p.finish.z) / 2),
			Vector3.new(p.finish.x, y1 + sink, p.finish.z)
		))
	end
	for i, f in floats do
		local s = GATE_S + (now * 15 + i * LENGTH / #floats) % (LENGTH - GATE_S)
		if s > front then
			Batch.move(f, PARKED)
			continue
		end
		local p = Geo.railAt(Layout.rail, s)
		local side = ((i * 5) % 11 - 5) * 1.2
		Batch.move(f, CFrame.new(p.x, height(ctx, p, now) + 0.12, p.z) * CFrame.Angles(0, p.yaw + math.pi / 2, 0) * CFrame.new(0, 0, side))
	end
	local running = front < LENGTH
	Shapes.show(wave, running)
	if running then
		local p = Geo.railAt(Layout.rail, front)
		local y = math.max(Layout.seaLevel, p.y) + 0.6
		Shapes.place(wave, CFrame.new(p.x, y, p.z) * CFrame.Angles(0, p.yaw, 0) * CFrame.new(0, 0.3 * math.sin(now * 22), 0))
		if math.random() < 0.5 then
			Burst.spray("foam", 1, Vector3.new(p.x + math.random(-6, 6), y + 2, p.z), Vector3.new(0, 10, 18), 7, y - 2)
		end
	end
end

-- Брызги, когда кто-то вошёл в воду, и круги от плывущих.
local function stepBodies(ctx: Ctx, now: number)
	local store = ctx.store
	local wake = now >= wakeAt
	if wake then
		wakeAt = now + 0.32
	end
	for id in store.snapshot.players do
		local root = store:root(id)
		if not root then
			continue
		end
		local p = root.Position
		local inside = Hold.inside(p.X)
		local level = if inside then HOLD_LEVEL + 0.2 else Water.at(store.snapshot.water, now, p.X, p.Z)
		local floor = if inside then -8 else Water.floorAt(p.X, p.Z, p.Y - 3)
		local under = level > floor + 0.6 and p.Y - 3 < level - 0.4
		if under and not crossed[id] and root.AssemblyLinearVelocity.Y < -6 then
			Burst.spray("drop", 12, Vector3.new(p.X, level, p.Z), Vector3.new(0, 18, 0), 9, level - 0.5)
			ripple(Vector3.new(p.X, level + 0.06, p.Z), 6)
			store:emit({ k = "splash", x = p.X, y = level, z = p.Z, power = 0.4 })
		end
		crossed[id] = under
		if under and wake and root.AssemblyLinearVelocity.Magnitude > 3 then
			ripple(Vector3.new(p.X, level + 0.05, p.Z), 3)
		end
	end
	local pose = store.pose()
	if pose.known then
		local level = Water.at(store.snapshot.water, now, pose.x, pose.z)
		local deep = level > Water.floorAt(pose.x, pose.z, 0) + 0.4
		if deep and wake and pose.speed > 2 then
			ripple(Vector3.new(pose.x, level + 0.05, pose.z), 11)
		end
		if deep and not hostDown then
			store:emit({ k = "splash", x = pose.x, y = level, z = pose.z, power = 1 })
		end
		hostDown = deep
	end
end

function WaterView.step(ctx: Ctx, dt: number)
	local now = ctx.store.now()
	local level = Water.level(ctx.store.snapshot.water, now)
	local drawn = now >= nextFrame
	if drawn then
		nextFrame = now + FRAME
		tick += 1
	end
	if level > 0.05 then
		dry = false
		stepHouse(level, now, drawn)
	elseif not dry then
		dry = true
		parkHouse()
	end
	stepSlip(ctx, now)
	stepBodies(ctx, now)
	stepRipples(dt)
end

return WaterView
