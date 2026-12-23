--!strict
-- Ванна поверх невидимого тела Workspace.Tub.Body. В тихой части — на колёсах и под одеялом,
-- в громкой колёса поджаты, одеяло становится парусом, у занятых мест работают вёсла.
-- Детали tub, tub-wheels, tub-blanket, tub-sail из ReplicatedStorage.Models заменяют рисунок (docs/HOUSE_IMPORT.md).

local Workspace = game:GetService("Workspace")

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Burst = require("./Burst")
local Ease = require("./Ease")
local Hot = require("./Hot")
local Lens = require("./Lens")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Spec = Shapes.Spec

local TubView = {}

local C = Look.color
local box, egg, ball, rod = Shapes.box, Shapes.egg, Shapes.ball, Shapes.rod
local ENAMEL = Color3.fromRGB(240, 232, 212)
local BLANKET = Color3.fromRGB(176, 58, 46)
local PATCH = Color3.fromRGB(233, 183, 63)

local DECK = -0.7 -- верх дна внутри, от середины тела ванны
local HALF_X, HALF_Z = 3.55, 5.55
local CHEST = 8 -- высота груди моржа

local hull: Shapes.Group
local wheels: Shapes.Group
local blanket: Shapes.Group
local sail: Shapes.Group
local oars: { Shapes.Group } = {}
local swing: { number } = { 0, 0, 0, 0 }
local pulled: { number } = { -10, -10, -10, -10 }
local cf = CFrame.new(0, 2, Layout.rail[1][2]) * CFrame.Angles(0, math.pi, 0)
local boat = 0 -- 0 ванна на колёсах, 1 лодка
local lean = 0
local lastSpeed = 0
local bump = -10
local waveAt = 0

-- Место каждой вещи в ванне, чтобы ничего не пересекалось: крупное по носу и корме, мелочь между сиденьями.
local SLOTS: { [string]: CFrame } = {
	bell = CFrame.new(0, DECK, 4.2),
	safe = CFrame.new(0, DECK, -4) * CFrame.Angles(0, math.pi, 0),
	figurehead = CFrame.new(0, DECK, 0.4) * CFrame.Angles(0, math.pi, 0),
	helmet = CFrame.new(-2.3, DECK, -4.6) * CFrame.Angles(0, 2.6, 0),
	accordion = CFrame.new(2.3, DECK, -4.6) * CFrame.Angles(0, -2.6, 0),
	bottleship = CFrame.new(2.3, DECK, 4.7) * CFrame.Angles(0, 2.4, 0),
	harpoon = CFrame.new(-2.5, DECK, 4.6),
	spoon = CFrame.new(-0.7, DECK, 2.1),
	watch = CFrame.new(0.7, DECK, 2.1) * CFrame.Angles(0, math.pi, 0),
	sextant = CFrame.new(-0.7, DECK, -1.4) * CFrame.Angles(0, math.pi, 0),
	whistle = CFrame.new(-2.9, DECK + 0.1, 0) * CFrame.Angles(0, 1.4, 0),
	teatin = CFrame.new(2.8, DECK, 0) * CFrame.Angles(0, -1.6, 0),
	heart = CFrame.new(0.7, DECK + 0.6, -1.5),
	-- мелочь — вдоль бортов, на скамьях и на носу, чтобы её было видно поверх крупного
	compass = CFrame.new(-2.7, DECK, 1.5),
	duck = CFrame.new(0, 1.1, 5.5),
	mug = CFrame.new(2.7, DECK, 1.6),
	candle = CFrame.new(-2.7, DECK, -1.9),
	jam = CFrame.new(2.7, DECK, -1.9),
	herring = CFrame.new(0, DECK, -2.4) * CFrame.Angles(0, math.pi / 2, 0),
	boot = CFrame.new(1.7, DECK, 3.4),
	lantern = CFrame.new(-1.7, DECK, 3.6),
	portrait = CFrame.new(-1.6, DECK, -0.2) * CFrame.Angles(0, math.pi / 2, 0),
	globe = CFrame.new(1.6, DECK, -0.2),
}
local ANY = CFrame.new(0, DECK + 0.4, 1)

function TubView.slot(id: string): CFrame
	return cf * (SLOTS[id] or ANY)
end

-- Деталь из файла: at — где её низ относительно середины тела ванны, pivot — вокруг чего потом двигаем.
local function make(name: string, size: number, long: boolean, at: Vector3, pivot: Vector3, holder: Instance, view: Instance, own: () -> Shapes.Group): Shapes.Group
	local source = Shapes.source(name)
	local group = if source then Shapes.fromModel(source, name, size, view, long) else nil
	if not group then
		return own()
	end
	local shift = CFrame.new(at - pivot)
	for i, o in group.offsets do
		group.offsets[i] = shift * o
	end
	group.last = nil
	return group
end

function TubView.cframe(): CFrame
	return cf
end

-- Борт из count дощечек по овалу; tilt разваливает его наружу.
local function rim(out: { Spec }, count: number, a: number, b: number, y: number, height: number, thick: number, color: Color3, tilt: number)
	for i = 1, count do
		local t = i / count * 2 * math.pi
		local x, z = math.sin(t) * a, math.cos(t) * b
		local dx, dz = math.cos(t) * a, -math.sin(t) * b -- вдоль борта
		local length = math.sqrt(dx * dx + dz * dz) * 2 * math.pi / count * 1.12
		local yaw = math.atan2(-dz, dx)
		table.insert(out, {
			kind = "box" :: Shapes.Kind,
			size = Vector3.new(length, height, thick),
			at = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(tilt), 0, 0),
			color = color,
		})
	end
end

local function drawHull(): { Spec }
	local out: { Spec } = {
		egg(6.6, 1.8, 10.6, 0, -1.2, 0, ENAMEL),
		egg(6.5, 0.7, 10.4, 0, DECK - 0.32, 0, C.plank),
	}
	rim(out, 18, HALF_X, HALF_Z, 0.35, 2.7, 0.5, ENAMEL, 10)
	rim(out, 18, HALF_X + 0.22, HALF_Z + 0.22, -0.1, 0.5, 0.35, C.teal, 10)
	rim(out, 18, HALF_X + 0.35, HALF_Z + 0.35, 1.75, 0.5, 0.75, C.gold, 0)
	for _, z in { -3, 3 } do
		table.insert(out, box(6.6, 0.35, 1.6, 0, 0.15, z + 0.2, C.plankDark))
	end
	-- кран на корме, чтобы ванна оставалась ванной
	table.insert(out, rod(0.5, 1.6, 0, 2.5, 5.75, C.gold))
	table.insert(out, rod(0.5, 1.4, 0, 3.2, 5.2, C.gold, 78, 0, 0))
	table.insert(out, ball(0.7, -0.55, 2.7, 5.75, C.ochreDark))
	table.insert(out, ball(0.7, 0.55, 2.7, 5.75, C.ochreDark))
	return out
end

local function drawWheels(): { Spec }
	local out: { Spec } = {}
	for _, x in { -2.7, 2.7 } do
		for _, z in { -3.7, 3.7 } do
			table.insert(out, rod(1.7, 0.5, x, -1.15, z, C.leather, 0, 0, 90))
			table.insert(out, rod(0.8, 0.6, x, -1.15, z, C.gold, 0, 0, 90))
			table.insert(out, box(0.5, 1, 0.9, x * 0.95, -0.5, z, C.gold))
		end
	end
	return out
end

-- Одеяло накинуто на носовую часть: горб сверху и свисающие края с заплатами.
local function drawBlanket(): { Spec }
	local out: { Spec } = {
		egg(7.9, 1.9, 5.4, 0, 1.8, -3.4, BLANKET),
		box(0.35, 2.4, 4.6, -4.15, 0.75, -2.9, BLANKET, 0, 0, -8),
		box(0.35, 2.4, 4.6, 4.15, 0.75, -2.9, BLANKET, 0, 0, 8),
		box(5.4, 2.4, 0.35, 0, 0.75, -6.2, BLANKET, 8, 0, 0),
		box(1.5, 0.2, 1.5, 1.4, 2.68, -3.2, PATCH, 0, 20, -6),
		box(1.2, 0.2, 1.2, -1.6, 2.62, -4, C.teal, -8, -14, 8),
	}
	for i = -2, 2 do
		table.insert(out, egg(1, 0.7, 0.5, i * 1.15, -0.45, -6.4, C.rope))
	end
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			table.insert(out, egg(0.5, 0.7, 1, s * 4.3, -0.4, -4.6 + i * 1.15, C.rope))
		end
	end
	return out
end

-- Мачта и надутое одеяло на рее. Начало — основание мачты.
local function drawSail(): { Spec }
	local out: { Spec } = {
		rod(0.45, 11, 0, 5.5, 0, C.plankDark),
		rod(0.35, 7.6, 0, 10.4, -0.3, C.plank, 0, 0, 90),
		rod(0.3, 6.4, 0, 5.4, -0.3, C.plank, 0, 0, 90),
		ball(0.7, 0, 11.1, 0, C.gold),
	}
	-- пять полос выпуклой дугой вперёд
	for i = 0, 4 do
		local a = math.rad(-46 + i * 23)
		local color = if i == 2 then C.rope else BLANKET
		table.insert(out, box(7 - math.abs(i - 2) * 0.2, 1.15, 0.2, 0, 7.9 - math.sin(a) * 3, -0.2 - math.cos(a) * 1.5, color, math.deg(a) * 0.62, 0, 0))
	end
	table.insert(out, box(1.4, 1.4, 0.2, 1.8, 6.8, -1.85, PATCH, 12, 0, 14))
	table.insert(out, box(1.1, 1.1, 0.2, -1.9, 8.9, -1.85, C.teal, -12, 0, -10))
	return out
end

function TubView.start(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "TubView"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	local fold, mast = Vector3.new(0, 1.7, -3), Vector3.new(0, DECK, -2.5)
	hull = make("tub", 12.6, true, Vector3.new(0, -2.1, 0), Vector3.zero, holder, ctx.view, function()
		return Shapes.group("Hull", drawHull(), holder)
	end)
	wheels = make("tub-wheels", 2.2, false, Vector3.new(0, -2, 0), Vector3.zero, holder, ctx.view, function()
		return Shapes.group("Wheels", drawWheels(), holder)
	end)
	blanket = make("tub-blanket", 3.7, false, Vector3.new(0, -0.9, -3.3), fold, holder, ctx.view, function()
		return Shapes.group("Blanket", drawBlanket(), holder, fold)
	end)
	sail = make("tub-sail", 11.5, false, mast, mast, holder, ctx.view, function()
		return Shapes.group("Sail", drawSail(), holder)
	end)
	for i = 1, 4 do
		-- уключина на борту: лопасть уходит в сторону от ванны
		local side = if i % 2 == 1 then -1 else 1
		oars[i] = Shapes.group(`Oar{i}`, {
			rod(0.3, 6, side * 1.4, 0, 0, C.plank, 0, 0, 90),
			box(1.6, 0.2, 0.9, side * 4.6, 0, 0, C.gold),
		}, holder)
		Shapes.show(oars[i], false)
	end
	Shapes.show(sail, false)

	ctx.store:onPress(function(action)
		local me = ctx.store:me()
		if action == "row" and me and me.seat then
			pulled[me.seat] = ctx.store.now()
		end
	end)
	ctx.store:onEvent("put", function()
		bump = ctx.store.now()
		Burst.spray("spark", 5, cf.Position + Vector3.yAxis * 2, Vector3.new(0, 8, 0), 7)
	end)
end

local function stepOars(ctx: Ctx, now: number, dt: number)
	local taken: { [number]: boolean } = {}
	for _, seat in ctx.store.snapshot.tub.seats do
		taken[seat] = true
	end
	local v = ctx.store.snapshot.tub.v
	for i, oar in oars do
		local on = taken[i] == true and boat > 0.5
		Shapes.show(oar, on)
		if not on then
			continue
		end
		swing[i] += dt * (1.2 + v * 0.35)
		local since = now - pulled[i]
		local k = if since < 0.5 then since / 0.5 * 2 * math.pi else swing[i]
		local side = if i % 2 == 1 then -1 else 1
		local z = if i <= 2 then -1.6 else 4.4
		local stroke = CFrame.Angles(0, side * 0.5 * math.sin(k), 0) * CFrame.Angles(0, 0, -side * (0.42 + 0.22 * math.cos(k)))
		Shapes.place(oar, cf * CFrame.new(side * 3.7, 1.9, z) * stroke)
		if since < 0.5 and since > 0.1 and math.random() < dt * 30 then
			Burst.spray("drop", 1, (cf * CFrame.new(side * 7.6, -0.6, z)).Position, Vector3.new(0, 9, 0), 5, cf.Position.Y - 2)
		end
	end
end

-- Ванна и парус просвечивают, когда за ними не видно дома или погони.
local function stepClear(ctx: Ctx)
	local camera = Workspace.CurrentCamera
	local root = ctx.store:root(ctx.store.id)
	local me = ctx.store:me()
	if not camera or not root then
		return
	end
	local eye = cf:PointToObjectSpace(camera.CFrame.Position)
	local head = cf:PointToObjectSpace(root.Position + Vector3.yAxis * 1.5)
	local aboard = me ~= nil and me.state == "tub"
	local x, z = HALF_X + 0.7, HALF_Z + 0.7
	local inside = not aboard and Lens.hits(head.X, head.Y, head.Z, eye.X, eye.Y, eye.Z, -x, -3, -z, x, 2.6, z)
	Shapes.clear(hull, if inside then 0.75 else 0)
	Shapes.clear(blanket, if inside then 0.75 else 0)
	local pose = ctx.store.pose()
	local host = cf:PointToObjectSpace(Vector3.new(pose.x, pose.y + CHEST, pose.z))
	local covers = pose.known and ctx.store.snapshot.tub.state == "sailing" and Lens.hits(eye.X, eye.Y, eye.Z, host.X, host.Y, host.Z, -5.2, DECK + 2, -4.4, 5.2, DECK + 11.5, -2)
	Shapes.clear(sail, if inside then 0.75 elseif covers then 0.65 else 0)
end

function TubView.step(ctx: Ctx, dt: number)
	local model = workspace:FindFirstChild("Tub")
	local body = model and model:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		return
	end
	local store = ctx.store
	local now = store.now()
	local tub = store.snapshot.tub
	local phase = store.snapshot.run.phase
	local loud = phase == "loud" or phase == "finale" or tub.state == "sailing" or tub.state == "arrived"
	boat = math.clamp(boat + (if loud then dt / 1.1 else -dt), 0, 1)

	-- нос задирается от рывка, вещь падает — ванна проседает
	local push = if dt > 0 then (tub.v - lastSpeed) else 0
	lastSpeed = tub.v
	lean += (math.clamp(push * 5, -6, 6) - lean) * Ease.follow(dt, 3)
	cf = body.CFrame
		* CFrame.new(0, -0.3 * Ease.ring(now - bump, 18, 6), 0)
		* CFrame.Angles(math.rad(lean), 0, math.rad(1.6 * boat * math.sin(now * 1.3)))
	Shapes.place(hull, cf)

	Shapes.show(wheels, boat < 0.6)
	if boat < 0.6 then
		Shapes.place(wheels, cf * CFrame.new(0, boat * 1.8, 0))
	end
	-- одеяло взлетает вверх и раскрывается парусом
	Shapes.show(blanket, boat < 0.5)
	Shapes.show(sail, boat >= 0.5)
	if boat < 0.5 then
		local k = Ease.smooth(boat * 2)
		Shapes.scale(blanket, math.floor((1 - 0.5 * k) * 10 + 0.5) / 10)
		Shapes.place(blanket, cf * CFrame.new(0, 1.7 + 6 * k, -3) * CFrame.Angles(1.2 * k, 0, 0))
	else
		local k = Ease.backOut((boat - 0.5) * 2)
		Shapes.scale(sail, math.max(0.3, math.floor(k * 12 + 0.5) / 12))
		Shapes.place(sail, cf * CFrame.new(0, DECK, -2.5) * CFrame.Angles(math.rad(-2 * math.sin(now * 1.7)), 0, 0))
	end
	stepOars(ctx, now, dt)
	stepClear(ctx)

	-- бурун у носа на ходу
	if tub.v > 3 and now >= waveAt then
		waveAt = now + 0.09
		for _, s in { -1, 1 } do
			Burst.spray("foam", 1, (cf * CFrame.new(s * 2.6, -0.7, -5.6)).Position, cf:VectorToWorldSpace(Vector3.new(s * 7, 5, 2)), 2)
		end
	end
	local offer = store.offer
	Hot.set(hull, offer ~= nil and (offer.action == "put" or offer.action == "sit"))
end

return TubView
