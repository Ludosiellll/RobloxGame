--!strict
-- Клин взгляда на полу: ровно та область, которую проверяет сервер (Geo.fan по тем же преградам).

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Batch = require("./Batch")
local Ease = require("./Ease")
local Store = require("./Store")

type Ctx = Store.Ctx

local GazeView = {}

local C = Look.color
local RAYS = 27
local EVERY = 1 / 30
local FLOOR = 0.07
local EDGE = 0.4
local BEND = 0.2 -- точки ближе этого к прямой лишние
local CALM = Color3.fromRGB(255, 214, 120)
local ANGRY = Color3.fromRGB(255, 72, 48)
local FILL, LINE = 0.7, 0.08 -- прозрачность в полную силу
local PARKED = CFrame.new(0, -240, 0)

local wedges: { WedgePart } = {}
local edges: { Part } = {}
local usedWedges, usedEdges = 0, 0
local shown = 0
local anger = 0
local drawnShown, drawnAnger = -1, -1
local nextAt = 0
local lastX, lastZ, lastYaw, lastRange = 0, 0, 10, 0

local function prepare(part: BasePart, parent: Instance)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = CALM
	part.Transparency = 1
	part.CFrame = PARKED
	part.Parent = parent
end

function GazeView.start(ctx: Ctx)
	local folder = Instance.new("Folder")
	folder.Name = "Gaze"
	for i = 1, (RAYS - 1) * 2 do
		local w = Instance.new("WedgePart")
		prepare(w, folder)
		wedges[i] = w
	end
	for i = 1, RAYS + 1 do
		local e = Instance.new("Part")
		prepare(e, folder)
		edges[i] = e
	end
	folder.Parent = ctx.view
end

local function put(part: BasePart, size: Vector3, cf: CFrame)
	part.Size = size
	Batch.move(part, cf)
end

-- Плоский треугольник из двух прямоугольных клиньев.
local function triangle(a: Vector3, b: Vector3, c: Vector3)
	local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	-- самая длинная сторона должна быть bc
	if ab > ac and ab > bc then
		a, c = c, a
	elseif ac > bc and ac > ab then
		a, b = b, a
	end
	local side = c - b
	local right = (c - a):Cross(b - a)
	if right.Magnitude < 1e-3 or side.Magnitude < 1e-3 then
		return
	end
	right = right.Unit
	local up = side:Cross(right).Unit
	local back = side.Unit
	local height = math.abs((b - a):Dot(up))
	put(wedges[usedWedges + 1], Vector3.new(0.01, height, math.abs((b - a):Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back))
	put(wedges[usedWedges + 2], Vector3.new(0.01, height, math.abs((c - a):Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
	usedWedges += 2
end

local function edge(a: Vector3, b: Vector3)
	local length = (b - a).Magnitude
	if length < 0.05 or usedEdges >= #edges then
		return
	end
	usedEdges += 1
	put(edges[usedEdges], Vector3.new(EDGE, 0.06, length + EDGE * 0.6), CFrame.lookAt((a + b) / 2, b) + Vector3.yAxis * 0.03)
end

local function straight(points: { Vector3 }, i: number, j: number): boolean
	local a, b = points[i], points[j]
	local dir = b - a
	if dir.Magnitude < 1e-3 then
		return true
	end
	dir = dir.Unit
	for k = i + 1, j - 1 do
		local v = points[k] - a
		if (v - dir * v:Dot(dir)).Magnitude > BEND then
			return false
		end
	end
	return true
end

local function draw(x: number, z: number, yaw: number, range: number)
	local apex = Vector3.new(x, FLOOR, z)
	local points: { Vector3 } = {}
	for _, ray in Geo.fan({ x = x, z = z, yaw = yaw }, range, Config.gaze.angle, RAYS, Layout.occluders) do
		table.insert(points, Vector3.new(ray.x, FLOOR, ray.z))
	end
	local beforeWedges, beforeEdges = usedWedges, usedEdges
	usedWedges, usedEdges = 0, 0
	edge(apex, points[1])
	local i = 1
	while i < #points do
		local j = i + 1
		while j < #points and straight(points, i, j + 1) do
			j += 1
		end
		triangle(apex, points[i], points[j])
		edge(points[i], points[j])
		i = j
	end
	edge(points[#points], apex)
	for k = usedWedges + 1, beforeWedges do
		Batch.move(wedges[k], PARKED)
	end
	for k = usedEdges + 1, beforeEdges do
		Batch.move(edges[k], PARKED)
	end
end

local function paint()
	if shown == drawnShown and anger == drawnAnger then
		return
	end
	drawnShown, drawnAnger = shown, anger
	local color = CALM:Lerp(ANGRY, anger)
	for _, w in wedges do
		w.Transparency = 1 - (1 - FILL) * shown
		w.Color = color
	end
	for _, e in edges do
		e.Transparency = 1 - (1 - LINE) * shown
		e.Color = color:Lerp(C.rope, 0.35)
	end
end

function GazeView.step(ctx: Ctx, dt: number)
	local host = ctx.store.snapshot.host
	local pose = ctx.store.pose()
	local now = ctx.store.now()
	local on = host.gaze and pose.known
	-- плавность ступенями: перекрашивать восемьдесят частей каждый кадр незачем
	shown = math.clamp(math.round((shown + (if on then dt / 0.2 else -dt / 0.15)) * 64) / 64, 0, 1)
	local alarmed = false
	for _, p in ctx.store.snapshot.players do
		alarmed = alarmed or p.alarm ~= nil
	end
	local want = if alarmed then 0.75 + 0.25 * math.sin(now * 16) else 0
	anger = math.round((anger + (want - anger) * Ease.follow(dt, 14)) * 16) / 16
	paint()
	if shown == 0 or now < nextAt then
		return
	end
	if math.abs(pose.x - lastX) + math.abs(pose.z - lastZ) + math.abs(Geo.angleDiff(pose.yaw, lastYaw)) * 10 < 0.02 and host.range == lastRange then
		return
	end
	nextAt = now + EVERY
	lastX, lastZ, lastYaw, lastRange = pose.x, pose.z, pose.yaw, host.range
	draw(pose.x, pose.z, pose.yaw, host.range)
end

return GazeView
