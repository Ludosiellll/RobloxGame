--!strict
-- Трюм внутри моржа: бочки, на которых стоят, якоря, канат через разрыв, крышка сундука, колокол.
-- Всё, обо что можно споткнуться, обведено светлым: в полумраке читается край, а не цвет.
-- Всё, что качается, считается по часам сервера, поэтому у всех одинаково.

local Workspace = game:GetService("Workspace")

local Hold = require("@game/ReplicatedStorage/Shared/core/Hold")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Batch = require("./Batch")
local Burst = require("./Burst")
local Ease = require("./Ease")
local Loose = require("./Loose")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Spec = Shapes.Spec

local HoldView = {}

local C = Look.color
local box, egg, ball, rod = Shapes.box, Shapes.egg, Shapes.ball, Shapes.rod
local H = Layout.hold
local O = H.origin
local LONG = 16.4 -- от крюка под потолком до якоря
local HOOK = O.y + H.height - 1
local BARREL = Vector3.new(3, 4, 4) -- у цилиндра ось x, ставим его торцом вверх
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local BELL = Vector3.new(Hold.bell.x, O.y + 8.6, Hold.bell.z)
local CHEST = Vector3.new(Hold.chest.x, O.y + 1.8, Hold.chest.z + 1.3)
local ROPE = Vector3.new(O.x + H.gapRope.x, O.y + H.height - 0.5, O.z + (H.gapRope.from + H.gapRope.to) / 2)

local RIM = Color3.fromRGB(190, 240, 230)

local solids: { Part } = {}
local barrels: { Shapes.Group } = {}
local anchors: { Shapes.Group } = {}
local shadows: { BasePart } = {}
local rope: Shapes.Group
local bell: Loose.Swing
local lid: Loose.Swing
local rung = -100
local rider: { id: string, untilAt: number }? = nil
local lidOpen = false
local lidSince = -100
local first = true

local function drawBarrel(): { Spec }
	local out: { Spec } = {
		rod(3.5, 3, 0, -1.5, 0, C.plankDark),
		rod(4, 1.6, 0, -1.5, 0, C.plank),
		rod(3.75, 0.3, 0, -0.35, 0, C.gold),
		rod(4.1, 0.3, 0, -1.5, 0, C.gold),
		rod(3.1, 0.12, 0, 0, 0, C.ochreDark),
		Shapes.glow(rod(3.6, 0.08, 0, -0.03, 0, C.glow)), -- светлый край площадки, на которую прыгают
	}
	Shapes.ring(out, 10, 2.5, 0.5, -2.1, Color3.fromRGB(224, 240, 234))
	return out
end

-- Начало у крюка, якорь висит на LONG ниже.
local function drawAnchor(): { Spec }
	local out: { Spec } = {
		rod(0.8, 5, 0, -LONG + 1.4, 0, C.slate),
		rod(0.7, 3.4, 0, -LONG + 2.8, 0, C.ochreDark, 0, 0, 90),
		ball(1, 0, -LONG + 4.2, 0, C.gold),
		box(0.9, 0.9, 1, 0, -LONG - 1.1, 0, C.slate),
	}
	for _, s in { -1, 1 } do
		table.insert(out, box(1.9, 0.8, 0.9, s * 0.95, -LONG - 0.75, 0, C.slate, 0, 0, s * 24))
		table.insert(out, box(1.1, 1.1, 0.7, s * 1.85, -LONG, 0, C.slate, 0, 0, 45))
	end
	for i = 0, 6 do
		table.insert(out, box(if i % 2 == 0 then 0.7 else 0.25, 1.7, if i % 2 == 0 then 0.25 else 0.7, 0, -0.9 - i * 1.6, 0, C.slateDark))
	end
	return out
end

local function drawRope(): { Spec }
	return {
		rod(0.5, 13.5, 0, -6.7, 0, C.rope),
		egg(1.1, 1, 1.1, 0, -13.4, 0, C.ropeDark),
		egg(0.8, 1.5, 0.8, 0, -14.4, 0, C.rope),
		egg(0.9, 0.6, 0.9, 0, -9.5, 0, C.ropeDark),
	}
end

-- Светлая кромка у каждого разрыва.
local function drawEdges(): { Spec }
	local out: { Spec } = {}
	for _, p in H.platforms do
		for k = 1, 2 do
			local edge = p[k]
			-- у первой и последней площадки с одной стороны стена
			if edge > 0.5 and edge < H.length - 0.5 then
				local inner = if k == 1 then 0.2 else -0.2
				table.insert(out, Shapes.named(Shapes.glow(box(H.width - 0.4, 0.14, 0.4, O.x, O.y + 0.05, O.z + edge + inner, C.glow)), "edge"))
			end
		end
	end
	return out
end

function HoldView.start(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "HoldView"
	holder.Parent = ctx.view
	Shapes.outline(holder, RIM)
	Shapes.group("Edges", drawEdges(), holder)
	for i in H.barrels do
		local solid = Instance.new("Part")
		solid.Name = `Barrel{i}`
		solid.Shape = Enum.PartType.Cylinder
		solid.Size = BARREL
		solid.Transparency = 1
		solid.Anchored = true
		solid.CanTouch = false
		solid.CastShadow = false
		solid.CFrame = CFrame.new(O.x + H.barrels[i][1], O.y - 1.5, O.z + H.barrels[i][2]) * UPRIGHT
		solid.Parent = ctx.view
		solids[i] = solid
		barrels[i] = Shapes.group(`Barrel{i}`, drawBarrel(), holder)
	end
	for i, a in H.anchors do
		anchors[i] = Shapes.group(`Anchor{i}`, drawAnchor(), holder)
		shadows[i] = Shapes.part({ kind = "egg", size = Vector3.new(4.4, 0.08, 4.4), at = CFrame.new(O.x, O.y + 0.05, O.z + a[1]), color = C.ink, alpha = 0.45 }, ctx.view)
		-- колея на полу: видно, где он ходит
		Shapes.part({ kind = "box", size = Vector3.new(a[3] * 2 + 3, 0.06, 0.5), at = CFrame.new(O.x, O.y + 0.04, O.z + a[1]), color = C.gold, alpha = 0.35 }, ctx.view)
	end
	rope = Shapes.group("GapRope", drawRope(), holder)

	ctx.store:onPress(function(action)
		local now = ctx.store.now()
		if action == "bell" then
			rung = now
		elseif action == "swing" then
			rider = { id = ctx.store.id, untilAt = now + H.gapRope.time }
		end
	end)
	ctx.store:onEvent("bell", function(e)
		if tostring(e.id) ~= ctx.store.id then
			rung = ctx.store.now()
		end
	end)
	ctx.store:onEvent("swing", function(e)
		if tostring(e.id) ~= ctx.store.id then
			rider = { id = tostring(e.id), untilAt = e.finish }
		end
	end)
	bell = Loose.find(BELL, function(at)
		return math.abs(at.X - BELL.X) < 1.5 and math.abs(at.Z - BELL.Z) < 1.5 and at.Y > BELL.Y - 5 and at.Y < BELL.Y - 0.2
	end, "hold-bell")
	lid = Loose.find(CHEST, function(at, size)
		return math.abs(at.X - CHEST.X) < 2.6 and math.abs(at.Z - Hold.chest.z) < 1.8 and at.Y > O.y + 1.4 and at.Y < O.y + 3 and size.Magnitude < 9
	end, "hold-chest-lid")
end

-- Бочки двигаем до физики: иначе человек на них отстаёт на кадр. Скорость нужна, чтобы его везло вместе с бочкой.
function HoldView.physics(ctx: Ctx, _dt: number)
	local root = ctx.store:root(ctx.store.id)
	if not root or not Hold.inside(root.Position.X) then
		return
	end
	local now = ctx.store.now()
	for i, solid in solids do
		local b = Hold.barrel(i, now)
		solid.CFrame = CFrame.new(b.x, O.y - 1.5, b.z) * UPRIGHT
		solid.AssemblyLinearVelocity = Vector3.new(b.v, 0, 0)
	end
end

local function stepRope(ctx: Ctx, now: number)
	local angle = 0.12 * math.sin(now * 1.3)
	local r = rider
	if r then
		local root = ctx.store:root(r.id)
		if root and now < r.untilAt and Hold.inside(root.Position.X) then
			-- канат тянется за руками того, кто на нём
			local hands = root.Position + Vector3.yAxis * 2
			angle = -math.atan2(hands.Z - ROPE.Z, ROPE.Y - hands.Y)
		else
			rider = nil
		end
	end
	Shapes.place(rope, CFrame.new(ROPE) * CFrame.Angles(angle, 0, 0))
	-- за провалом канат висит как раз между камерой и спиной игрока
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local riding = r ~= nil and r.id == ctx.store.id
	local away = Vector3.new(eye.X - ROPE.X, 0, eye.Z - ROPE.Z).Magnitude
	Shapes.clear(rope, if riding or not Hold.inside(eye.X) then 0 else math.clamp((12 - away) / 4, 0, 0.85))
end

local function stepLid(ctx: Ctx, now: number)
	local heart = ctx.store.snapshot.items.heart
	local open = heart ~= nil and heart.state ~= "chest"
	if open ~= lidOpen or first then
		lidOpen = open
		lidSince = if first then -100 else now
		first = false
		if open and lidSince > 0 then
			Burst.spray("spark", 12, CHEST - Vector3.zAxis, Vector3.new(0, 10, 0), 9, O.y)
		end
	end
	local t = now - lidSince
	local k = if open then Ease.backOut(t / 0.4) else 1 - Ease.smooth(t / 0.3)
	-- приоткрыт всегда: из щели светит Сердце
	Loose.turn(lid, 0.12 + 1.35 * k)
end

function HoldView.step(ctx: Ctx, _dt: number)
	local root = ctx.store:root(ctx.store.id)
	local now = ctx.store.now()
	stepLid(ctx, now)
	if not root or not Hold.inside(root.Position.X) then
		return
	end
	for i, group in barrels do
		local b = Hold.barrel(i, now)
		local roll = math.rad(b.v * 1.1)
		Shapes.place(group, CFrame.new(b.x, O.y + 0.05 * math.sin(now * 3 + i), b.z) * CFrame.Angles(0, 0, -roll * 0.4))
	end
	for i, group in anchors do
		local a = Hold.anchor(i, now)
		local dx = a.x - O.x
		Shapes.place(group, CFrame.new(O.x, HOOK, a.z) * CFrame.Angles(0, 0, math.asin(math.clamp(dx / LONG, -1, 1))))
		Batch.move(shadows[i], CFrame.new(a.x, O.y + 0.06, a.z))
	end
	stepRope(ctx, now)
	Loose.turn(bell, 0.55 * Ease.ring(now - rung, 6, 0.8))
end

return HoldView
