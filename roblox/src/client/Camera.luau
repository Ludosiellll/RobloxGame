--!strict
-- Камера: стандартная, а поверх неё предел, стены, мебель перед объективом, тряска и три поставленных кадра.

local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Body = require("./Body")
local Lens = require("./Lens")
local Place = require("./hud/Place")
local Store = require("./Store")

type Ctx = Store.Ctx
type Shake = { power: number, start: number, time: number }

local Camera = {}

local NEAR, FAR = 6, 14
local SLIP_NEAR, SLIP_FAR = 16, 20 -- на слипе видно и ванну, и моржа за ней
local RADIUS = 0.6
local FADE = 0.7
local FACE = 11 -- высота лица моржа
local SETTLE = 0.8 -- на итог всех переносят, снимаем после этого
local AFTER = math.rad(-18) -- наклон обычной камеры после поставленного кадра

local shakes: { Shake } = {}
local params = RaycastParams.new()
local walls: Instance? = nil
local blend = 0 -- доля поставленного кадра
local shot: CFrame? = nil
local yaw, pitch = 0, AFTER -- куда посмотрит человек, когда кадр кончится
local written: CFrame? = nil -- что записано в камеру в прошлом кадре
local doorSide: Vector3? = nil
local crewShot: CFrame? = nil

-- ---------- мебель перед объективом
local faded: { [string]: number } = {}
local parts: { [string]: { BasePart } } = {}
local view: Instance? = nil -- то, что нарисовал клиент

-- Детали одного предмета ищем по месту, а не по имени: в серой версии дома у досок имён нет.
local function visibleParts(id: string): { BasePart }
	local found = parts[id]
	if found and (#found == 0 or found[1].Parent) then
		return found
	end
	local list: { BasePart } = {}
	if id == "wheel" then
		local gate = view and view:FindFirstChild("Gate")
		for _, name in { "Wheel", "WheelStand", "WheelLock" } do
			local piece = gate and gate:FindFirstChild(name)
			for _, d in if piece then piece:GetDescendants() else {} do
				if d:IsA("BasePart") then
					table.insert(list, d)
				end
			end
		end
		parts[id] = list
		return list
	end
	local house = Workspace:FindFirstChild("WalrusHouse") or Workspace:FindFirstChild("Placeholder", true)
	if house then
		for _, d in house:GetDescendants() do
			if d:IsA("BasePart") and Lens.belongs(id, d.Position.X, d.Position.Y, d.Position.Z, math.max(d.Size.X, d.Size.Z)) then
				table.insert(list, d)
			end
		end
	end
	parts[id] = list
	return list
end

local function fadeFurniture(from: Vector3, to: Vector3, dt: number)
	local blocked = Lens.blocking(from.X, from.Y, from.Z, to.X, to.Y, to.Z)
	local around = Lens.under(to.X, to.Y, to.Z)
	for _, id in { blocked or "", around or "" } do
		if id ~= "" then
			faded[id] = faded[id] or 0
		end
	end
	for id, value in faded do
		local wanted = id == blocked or id == around
		local goal = if wanted then FADE else 0
		local nextValue = value + math.clamp(goal - value, -dt * 4, dt * 4)
		for _, part in visibleParts(id) do
			part.LocalTransparencyModifier = nextValue
		end
		faded[id] = if nextValue == 0 and not wanted then nil else nextValue
	end
end

-- ---------- поставленные кадры
local function head(root: BasePart): Vector3
	return root.Position + Vector3.yAxis * 1.5
end

-- Дверь: из-за спины гостя, снизу вверх на хозяина.
local function doorShot(ctx: Ctx, root: BasePart): CFrame
	local pose = ctx.store.pose()
	local face = Vector3.new(pose.x, pose.y + FACE, pose.z)
	local at = head(root)
	doorSide = doorSide or Vector3.new(if at.X >= 0 then 2.6 else -2.6, 0, 0)
	local back = Vector3.new(at.X - face.X, 0, at.Z - face.Z).Unit
	return CFrame.lookAt(at + back * 8 + (doorSide :: Vector3) - Vector3.yAxis * 0.8, face:Lerp(at, 0.12))
end

-- Вылет из пасти: камера уже стоит в комнате и смотрит на моржа, люди летят на неё.
local function throwShot(ctx: Ctx, root: BasePart): CFrame
	local pose = ctx.store.pose()
	local face = Vector3.new(pose.x, pose.y + 7, pose.z)
	local room = Layout.roomAt(pose.x, pose.z)
	local spots = if room then (Layout.landing :: { [string]: { { number } } })[room] else nil
	local x, z = root.Position.X, root.Position.Z
	if spots then
		x, z = 0, 0
		for _, s in spots do
			x += s[1] / #spots
			z += s[2] / #spots
		end
	end
	local away = Vector3.new(x - pose.x, 0, z - pose.z)
	local back = if away.Magnitude > 1 then away.Unit else Vector3.zAxis
	return CFrame.lookAt(face + back * 24 + Vector3.yAxis * 1.5, face)
end

-- Итог: команда на переднем плане, морж за ней. Кадр сдвинут так, чтобы попасть в окно карточки.
local function resultShot(ctx: Ctx): CFrame?
	if crewShot then
		return crewShot
	end
	local sum, n = Vector3.zero, 0
	local aboard = false
	for _, p in ctx.store.snapshot.players or {} do
		aboard = aboard or p.state == "tub"
	end
	for id, p in ctx.store.snapshot.players or {} do
		local root = ctx.store:root(id)
		-- кто-то уплыл — снимаем уплывших: оставшийся в доме увёл бы кадр на полпути между ними
		if root and root.Position.X < 200 and (not aboard or p.state == "tub") then
			sum += root.Position
			n += 1
		end
	end
	if n == 0 then
		return nil
	end
	local crew = sum / n
	local pose = ctx.store.pose()
	local toHost = Vector3.new(pose.x - crew.X, 0, pose.z - crew.Z)
	local dir = if toHost.Magnitude > 1 then toHost.Unit else -Vector3.zAxis
	local distance = 15
	local aim = CFrame.lookAt(crew - dir * distance + Vector3.yAxis * 6.5, crew + dir * 4 + Vector3.yAxis * 2.5) -- выше причальных тумб
	local camera = Workspace.CurrentCamera
	local window = Place.window
	if camera and window then
		local size = camera.ViewportSize
		local tall = math.tan(math.rad(camera.FieldOfView) / 2) * distance
		local dx = (window.X / size.X - 0.5) * 2 * tall * size.X / size.Y
		local dy = (window.Y / size.Y - 0.5) * 2 * tall
		aim = aim * CFrame.new(-dx, dy, 0)
	end
	crewShot = aim
	return aim
end

local function shakeOffset(now: number): Vector3
	local x, y = 0, 0
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		local left = 1 - (now - s.start) / s.time
		if left <= 0 then
			table.remove(shakes, i)
		else
			local t = (now - s.start) * 22
			x += math.noise(t, 0.3, i) * s.power * left * left
			y += math.noise(0.7, t, i) * s.power * left * left
		end
	end
	return Vector3.new(x, y, 0) * (if GuiService.ReducedMotionEnabled then 0.5 else 2.2)
end

local function angles(cf: CFrame): (number, number)
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
end

-- Поворот обычной камеры после кадра: в ту же сторону, но чуть вниз и без крена.
function Camera.after(posed: CFrame): CFrame
	return CFrame.Angles(0, (angles(posed)), 0) * CFrame.Angles(AFTER, 0, 0)
end

-- Свой угол стандартная камера не хранит: каждый кадр она читает его из camera.CFrame. Оставь там кадр снизу вверх —
-- человек так и будет смотреть в потолок. Поэтому кадр смешиваем не с ней, а со взглядом, который останется после.
local function ownView(camera: Camera): CFrame
	local cf = camera.CFrame
	if written then
		-- палец уже крутит камеру, пока кадр уходит
		local y0, p0 = angles(written)
		local y1, p1 = angles(cf)
		yaw += math.atan2(math.sin(y1 - y0), math.cos(y1 - y0))
		pitch = math.clamp(pitch + p1 - p0, -1.3, 1.3)
	end
	local focus = camera.Focus.Position
	return CFrame.new(focus) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, (cf.Position - focus).Magnitude)
end

function Camera.start(ctx: Ctx)
	params.FilterType = Enum.RaycastFilterType.Include
	view = ctx.view
	ctx.store:onEvent("shake", function(e)
		table.insert(shakes, { power = e.power, start = ctx.store.now(), time = math.max(0.1, e.time) })
	end)
	ctx.store:changed("run", function(run, before)
		if before == nil or run.id ~= before.id then
			doorSide, crewShot = nil, nil
		end
	end)
end

local function setZoom(player: Player, near: number, far: number)
	if player.CameraMaxZoomDistance ~= far then
		-- сначала расширяем, потом сужаем: минимум не бывает больше максимума
		player.CameraMinZoomDistance = math.min(near, player.CameraMaxZoomDistance)
		player.CameraMaxZoomDistance = far
		player.CameraMinZoomDistance = near
	end
end

local function collider(): Instance?
	if not walls or not walls.Parent then
		local world = Workspace:FindFirstChild("World")
		walls = if world then world:FindFirstChild("CamWall") else nil
		if walls then
			params.FilterDescendantsInstances = { walls }
		end
	end
	return walls
end

function Camera.step(ctx: Ctx, dt: number)
	local camera = Workspace.CurrentCamera
	local run = ctx.store.snapshot.run
	local root = ctx.store:root(ctx.store.id)
	if not camera or not root or not run then
		return
	end
	local now = ctx.store.now()
	local tub, me = ctx.store.snapshot.tub, ctx.store:me()
	local sailing = me ~= nil and me.state == "tub" and tub ~= nil and tub.state ~= "parked"
	if sailing then
		setZoom(ctx.player, SLIP_NEAR, SLIP_FAR)
	else
		setZoom(ctx.player, NEAR, FAR)
	end

	-- поставленный кадр
	local wanted: CFrame? = nil
	local speed = 3
	local pose = ctx.store.pose()
	if run.phase == "door" and pose.known and root.Position.Z > Layout.door.z - 4 and root.Position.X < 200 then
		wanted = doorShot(ctx, root)
	elseif Body.thrown(now) then
		wanted = throwShot(ctx, root)
		speed = 100
	elseif run.phase == "result" and now - run.start > SETTLE then
		wanted = resultShot(ctx)
	end
	local cf = camera.CFrame
	if wanted then
		shot = wanted
		yaw, pitch = angles(Camera.after(wanted))
		blend = math.min(1, blend + dt * speed)
	else
		blend = math.max(0, blend - dt * 2)
		if shot then
			cf = ownView(camera)
		end
	end
	if shot then
		cf = cf:Lerp(shot, blend * blend * (3 - 2 * blend))
		if blend == 0 then
			shot, written = nil, nil
		end
	end

	-- стены: один шар от головы до объектива
	local from = head(root)
	if collider() and run.phase ~= "result" and not Body.thrown(now) then
		local ray = cf.Position - from
		if ray.Magnitude > 0.1 then
			local hit = Workspace:Spherecast(from, RADIUS, ray, params)
			if hit then
				cf = cf.Rotation + (from + ray.Unit * math.max(1, hit.Distance))
			end
		end
	end
	fadeFurniture(from, cf.Position, dt)

	-- трясём только положение: поворот стандартная камера прочла бы в следующем кадре и уплыла
	camera.CFrame = cf * CFrame.new(shakeOffset(now))
	if shot then
		written = camera.CFrame
	end
end

return Camera
