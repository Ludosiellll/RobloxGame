--!strict
-- Ворота, штурвал на галерее и цепь между ними. В громкой части ворота падают, штурвал поднимает их обратно.
-- Детали с именами из docs/HOUSE_IMPORT.md берём из файла дома, остальное рисуем.

local Import = require("@game/ReplicatedStorage/Shared/Import")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Burst = require("./Burst")
local Ease = require("./Ease")
local Hot = require("./Hot")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Spec = Shapes.Spec

local Gate = {}

local C = Look.color
local box, rod, ball = Shapes.box, Shapes.rod, Shapes.ball
local DOOR = Layout.door
local WHEEL = Layout.spots.wheel
local ROWS = 5
local ROW = DOOR.height / ROWS
local HUB = CFrame.new(WHEEL.x, WHEEL.y + 3.9, WHEEL.z)
local CEIL = 32.5
local PULLEY = DOOR.z - 1.6
local STEP = 1.9 -- шаг звеньев
local LAMP_EVERY = 9 -- одна яркая бусина на столько звеньев
local SHAKE, FALL, LIFT = 0.3, 0.42, 1.2

local rows: { Shapes.Group } = {}
local wheel: Shapes.Group
local bars: Shapes.Group
local links: { BasePart } = {}
local beads = false -- цепь стоит в файле, от нас только огни поверх неё
local path: { Vector3 } = {
	Vector3.new(WHEEL.x, HUB.Y + 2.4, WHEEL.z),
	Vector3.new(WHEEL.x, CEIL, WHEEL.z),
	Vector3.new(DOOR.x, CEIL, PULLEY),
	Vector3.new(DOOR.x, DOOR.height + 0.8, PULLEY),
}

local shut = false
local since = -100
local landed = true
local first = true
local progress = 0
local kick = -100
local lit = false
local drawnPulse = -1
local drawnShift = -1
local spurtAt = 0

local function drawRow(i: number): { Spec }
	local w = DOOR.width + 0.5
	local out = {
		box(w, ROW - 0.12, 0.55, 0, 0, 0, if i % 2 == 0 then C.hull else C.plankDark),
		box(w, 0.2, 0.62, 0, ROW * 0.12, 0, C.hullDark),
	}
	for _, x in { -5.4, 5.4 } do
		table.insert(out, box(1.1, ROW - 0.1, 0.75, x, 0, 0, C.leather))
		table.insert(out, ball(0.45, x, ROW * 0.28, 0.4, C.gold))
		table.insert(out, ball(0.45, x, ROW * 0.28, -0.4, C.gold))
	end
	if i == 1 then
		table.insert(out, box(w, 0.45, 0.8, 0, -ROW / 2 + 0.25, 0, C.gold))
	end
	return out
end

local function drawWheel(): { Spec }
	local out: { Spec } = { rod(1.5, 0.9, 0, 0, 0, C.gold, 90, 0, 0), rod(0.7, 1.1, 0, 0, 0, C.ochreDark, 90, 0, 0) }
	for i = 0, 7 do
		local a = i / 8 * 360
		local r = math.rad(a)
		table.insert(out, rod(0.38, 3.7, -math.sin(r) * 1.9, math.cos(r) * 1.9, 0, C.plank, 0, 0, a))
		table.insert(out, box(2.2, 0.55, 0.5, -math.sin(r + 0.39) * 2.6, math.cos(r + 0.39) * 2.6, 0, C.ochreDark, 0, 0, a + 22.5))
	end
	-- красная рукоять: видно, что штурвал крутится
	table.insert(out, rod(0.6, 1, 0, 3.6, 0, Color3.fromRGB(176, 58, 46)))
	return out
end

-- Точка цепи на расстоянии d от штурвала и направление.
local function along(d: number): CFrame
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		local len = (b - a).Magnitude
		if d <= len or i == #path then
			local dir = (b - a).Unit
			local up = if math.abs(dir.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
			return CFrame.lookAt(a + dir * math.min(d, len), b + dir, up)
		end
		d -= len
	end
	return CFrame.identity
end

-- Имя есть в файле — берём деталь из него, base — место, вокруг которого она потом движется.
local function part(ctx: Ctx, name: string, base: CFrame, holder: Instance, group: string, specs: { Spec }): Shapes.Group
	local found = Import.given(name)
	return if found then Shapes.adopt(name, found, base, ctx.view) else Shapes.group(group, specs, holder)
end

local function makeRows(ctx: Ctx, holder: Instance)
	local whole = true
	for i = 1, ROWS do
		whole = whole and Import.given(`gate-{i}`) ~= nil
	end
	for i = 1, ROWS do
		local found = if whole then Import.given(`gate-{i}`) else nil
		rows[i] = if found
			then Shapes.adopt(`gate-{i}`, found, CFrame.new(DOOR.x, (i - 0.5) * ROW, DOOR.z - 0.1), ctx.view)
			else Shapes.group(`Row{i}`, drawRow(i), holder)
	end
end

local function makeChain(ctx: Ctx)
	beads = Import.given("chain") ~= nil
	local chain = Instance.new("Folder")
	chain.Name = "Chain"
	local length = 0
	for i = 2, #path do
		length += (path[i] - path[i - 1]).Magnitude
	end
	for i = 1, math.floor(length / STEP) do
		local wide = i % 2 == 0
		local spec = if beads
			then Shapes.fade(Shapes.glow(ball(0.95, 0, 0, 0, C.gold)), 1)
			else box(if wide then 0.75 else 0.25, if wide then 0.25 else 0.75, 1.7, 0, 0, 0, C.slateDark)
		table.insert(links, Shapes.part(spec, chain))
	end
	chain.Parent = ctx.view
end

function Gate.start(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "Gate"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	makeRows(ctx, holder)
	if not Import.given("wheel-stand") then
		local stand: { Spec } = { box(4.4, 0.4, 2.2, 0, 0.2, 0, C.leather) }
		for _, s in { -1, 1 } do
			table.insert(stand, box(0.7, 4.2, 0.7, 0, 2.1, s * 0.95, C.ochreDark))
		end
		Shapes.place(Shapes.group("WheelStand", stand, holder), CFrame.new(WHEEL.x, WHEEL.y, WHEEL.z))
	end
	wheel = part(ctx, "wheel", HUB, holder, "Wheel", drawWheel())
	bars = part(ctx, "wheel-lock", HUB, holder, "WheelLock", {
		box(7, 0.5, 0.4, 0, 0, 1, C.slateDark, 0, 0, 34),
		box(7, 0.5, 0.4, 0, 0, 1.1, C.slateDark, 0, 0, -34),
		box(1.4, 1.4, 0.6, 0, 0, 1.3, C.gold),
	})
	Shapes.place(bars, HUB)
	makeChain(ctx)

	ctx.store:onPress(function(action, arg)
		if action == "wheel" and arg ~= false then
			kick = ctx.store.now()
		end
	end)
	ctx.store:onEvent("wheelFree", function()
		Burst.spray("spark", 14, HUB.Position, Vector3.new(0, 4, 6), 12, WHEEL.y)
	end)
end

local function near(ctx: Ctx, at: Vector3, range: number): number
	local root = ctx.store:root(ctx.store.id)
	return if root then math.clamp(1 - (root.Position - at).Magnitude / range, 0, 1) else 0
end

local function thud(ctx: Ctx, what: string, power: number)
	local at = Vector3.new(DOOR.x, 3, DOOR.z)
	ctx.store:emit({ k = "thud", what = what, x = at.X, y = at.Y, z = at.Z })
	ctx.store:emit({ k = "shake", power = power * near(ctx, at, 110), time = 0.6 })
end

-- Насколько ворота закрыты: 0 подняты, 1 лежат на пороге.
local function closed(t: number): number
	if shut then
		if t < SHAKE then
			return 0.02 * math.sin(t * 90)
		end
		local k = (t - SHAKE) / FALL
		return if k < 1 then k * k else 1 - 0.045 * math.abs(Ease.ring(t - SHAKE - FALL, 16, 5))
	end
	local k = (t - SHAKE) / LIFT
	return if k < 0 then 1 - 0.02 * math.abs(math.sin(t * 80)) else 1 - Ease.backOut(k)
end

local function stepRows(ctx: Ctx, now: number, dt: number)
	local snapshot = ctx.store.snapshot
	local openAt = snapshot.wheel.openAt
	local want = snapshot.run.phase == "loud" and not (openAt ~= nil and now >= openAt)
	if want ~= shut or first then
		shut = want
		since = if first then -100 else now
		landed = first
		first = false
		if not shut and now - since < 1 then
			thud(ctx, "gateOpen", 0.6)
			Burst.spray("foam", 14, Vector3.new(DOOR.x, 1, DOOR.z), Vector3.new(0, 6, 16), 12, -2)
		end
	end
	local t = now - since
	if shut and not landed and t >= SHAKE + FALL then
		landed = true
		thud(ctx, "gateShut", 0.7)
		for _, x in { -6, -2, 2, 6 } do
			Burst.spray("dust", 3, Vector3.new(x, 0.4, DOOR.z - 0.8), Vector3.new(0, 4, -5), 7, 0)
		end
		Burst.spray("splinter", 8, Vector3.new(DOOR.x, 1, DOOR.z - 0.8), Vector3.new(0, 14, -6), 12, 0)
	end
	-- пока крутят штурвал, ворота приподнимаются, и из щели бьёт вода
	local lift = if shut then progress * 1.3 else 0
	local c = closed(t)
	for i, row in rows do
		local low = (i - 0.5) * ROW + lift * (1 - i / (ROWS + 1))
		local high = DOOR.height + 1.9 + i * 0.35
		local y = high + (low - high) * c
		-- вверху ряды складываются стопкой за стеной
		local back = 0.95 + (ROWS - i) * 0.6
		local free = Ease.smooth((y - DOOR.height + 1) / 3)
		Shapes.place(row, CFrame.new(DOOR.x, y, DOOR.z - 0.1 - back * free))
	end
	if shut and progress > 0.02 and #snapshot.wheel.turning > 0 and now >= spurtAt then
		spurtAt = now + 0.07
		Burst.spray("drop", 2, Vector3.new(math.random(-7, 7), 0.6, DOOR.z + 0.4), Vector3.new(0, 5, 14), 6, -3)
	end
	if dt > 0 then
		progress += (snapshot.wheel.progress - progress) * Ease.follow(dt, 9)
	end
end

local function stepWheel(ctx: Ctx, now: number)
	local snapshot = ctx.store.snapshot
	local freeAt = snapshot.wheel.freeAt
	local loud = snapshot.run.phase == "loud"
	local locked = freeAt == nil or now < freeAt
	Shapes.show(bars, locked)
	if locked then
		-- за три секунды до освобождения засов дрожит
		local left = if freeAt then freeAt - now else 100
		Shapes.place(bars, if left < 3 then HUB * CFrame.Angles(0, 0, 0.05 * math.sin(now * 50)) else HUB)
	end
	local angle = progress * math.pi * 6 + 0.25 * Ease.ring(now - kick, 18, 5)
	Shapes.place(wheel, HUB * CFrame.Angles(0, 0, -angle))

	-- огни бегут по цепи от ворот к штурвалу: откуда и куда смотреть. Загораются сразу, чтобы успеть добежать до колеса
	local glow = loud and snapshot.wheel.openAt == nil
	if glow ~= lit then
		lit = glow
		drawnPulse = -1
		for _, link in links do
			if beads then
				link.Transparency = 1
			else
				link.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
				link.Color = C.slateDark
			end
		end
	end
	if lit then
		local pulse = math.floor(now * 14) % LAMP_EVERY
		if pulse ~= drawnPulse then
			drawnPulse = pulse
			for i, link in links do
				local d = (i + pulse) % LAMP_EVERY
				if beads then
					link.Transparency = if d == 0 then 0 elseif d == 1 then 0.5 else 1
				else
					link.Color = if d == 0 then C.gold elseif d == 1 then C.ember else C.ochreDark
				end
			end
		end
	end
	local shift = math.floor(progress * 160) / 160 * 24 % (2 * STEP)
	if shift ~= drawnShift then
		drawnShift = shift
		for i, link in links do
			link.CFrame = along((i - 1) * STEP + shift)
		end
	end
	local offer = ctx.store.offer
	Hot.set(wheel, offer ~= nil and offer.action == "wheel")
end

function Gate.step(ctx: Ctx, dt: number)
	local now = ctx.store.now()
	stepRows(ctx, now, dt)
	stepWheel(ctx, now)
end

return Gate
