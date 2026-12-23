--!strict
-- Запуск клиента: связь с сервером, один цикл кадра и один цикл перед физикой. Порядок частей важен, см. README.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

if not game:IsLoaded() then
	game.Loaded:Wait() -- до этого ReplicatedStorage приходит по частям, и require мог бы не найти модуль
end

local Codec = require("@game/ReplicatedStorage/Shared/core/Codec")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Batch = require("./Batch")
local Burst = require("./Burst")
local Hot = require("./Hot")
local Store = require("./Store")

type Unit = {
	name: string,
	start: ((ctx: Store.Ctx) -> ())?,
	step: ((ctx: Store.Ctx, dt: number) -> ())?,
	physics: ((ctx: Store.Ctx, dt: number) -> ())?,
}

local function unit(name: string, module: any): Unit
	return { name = name, start = module.start, step = module.step, physics = module.physics }
end

local units: { Unit } = {
	-- морж и ванна раньше вещей: вещи держатся за его лапы и за её дно
	unit("HostView", require("./HostView")),
	unit("TubView", require("./TubView")),
	unit("ItemView", require("./ItemView")),
	unit("Lockers", require("./Lockers")),
	unit("Gate", require("./Gate")),
	unit("Way", require("./Way")),
	unit("Loose", require("./Loose")),
	unit("Tea", require("./Tea")),
	unit("HoldView", require("./HoldView")),
	unit("GazeView", require("./GazeView")),
	unit("WaterView", require("./WaterView")),
	unit("AttackView", require("./AttackView")),
	unit("Surge", require("./Surge")),
	unit("Jelly", require("./Jelly")),
	unit("Mood", require("./Mood")),
	unit("Sound", require("./Sound")),
	unit("Body", require("./Body")),
	unit("Input", require("./Input")),
	unit("Camera", require("./Camera")),
	unit("Hud", require("./Hud")),
}

local WAITING = 64 -- событий, пришедших раньше первого снимка, храним не больше

local player = Players.LocalPlayer
local press = Net.get("Press")

local view = Instance.new("Folder")
view.Name = "View"

local store = Store.new({
	id = tostring(player.UserId),
	now = function()
		return workspace:GetServerTimeNow()
	end,
	root = function(id: string): BasePart?
		local n = tonumber(id)
		local who = if n then Players:GetPlayerByUserId(n) else nil
		local character = who and who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root else nil
	end,
})

local ctx: Store.Ctx = {
	store = store,
	net = Net,
	player = player,
	view = view,
	press = function(action: string, arg: any?)
		press:FireServer(action, arg)
		store:pressed(action, arg)
	end,
}

-- Сломанная часть пишет в журнал один раз и не мешает остальным.
local told: { [string]: boolean } = {}
local function guard(name: string, fn: (...any) -> (), ...: any)
	local ok, err: any = xpcall(fn :: any, debug.traceback, ...)
	if not ok and not told[name] then
		told[name] = true
		warn(`[{name}] {err}`)
	end
end

Burst.start(view)
Hot.start(view)
for _, u in units do
	if u.start then
		guard(`{u.name}.start`, u.start, ctx)
	end
end
view.Parent = workspace

local early: { any } = {}
Net.get("Events").OnClientEvent:Connect(function(events: { any })
	for _, event in events do
		if store:ready() then
			store:emit(event)
		elseif #early < WAITING then
			table.insert(early, event)
		end
	end
end)
Net.get("State").OnClientEvent:Connect(function(changes: any)
	store:apply(changes)
	if #early > 0 and store:ready() then
		local list = early
		early = {}
		for _, event in list do
			store:emit(event)
		end
	end
end)
Net.get("Pose").OnClientEvent:Connect(function(packet: any)
	local p = Codec.unpack(packet)
	if p then
		store:addPose(p.t, p.x, p.y, p.z, p.yaw, p.s)
	end
end)

-- Сразу после стандартной камеры: и вещи, и своя камера видят положение персонажа этого кадра.
RunService:BindToRenderStep("RobWorld", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	if not store:ready() then
		return
	end
	store:advance(dt)
	for _, u in units do
		if u.step then
			guard(`{u.name}.step`, u.step, ctx, dt)
		end
	end
	Burst.step(dt)
	Batch.flush()
end)

RunService.PreSimulation:Connect(function(dt: number)
	if not store:ready() then
		return
	end
	for _, u in units do
		if u.physics then
			guard(`{u.name}.physics`, u.physics, ctx, dt)
		end
	end
end)

press:FireServer("ready")
