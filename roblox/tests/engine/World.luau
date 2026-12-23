--!strict
-- Один мир: сервер или клиент. Своё дерево объектов, свои модули, свои потоки, общие часы.
local Characters = require("./Characters") :: any
local Data = require("./Data") :: any
local Gui = require("./Gui") :: any
local Instances = require("./Instances") :: any
local Kind = require("./Kind")
local Physics = require("./Physics") :: any
local Project = require("./Project") :: any
local Scheduler = require("./Scheduler")
local Services = require("./Services") :: any

local World: any = {}
World.__index = World

local setmetatable: any, getmetatable: any = setmetatable, getmetatable
local typeof: any = Kind.typeof
local prop, emit = Physics.prop, Instances.emit
local Enum = Data.Enum

-- Службы, содержимое которых видят клиенты.
local SHARED = { "Workspace", "Players", "Lighting", "MaterialService", "ReplicatedFirst", "ReplicatedStorage", "StarterGui", "StarterPack", "StarterPlayer", "Teams", "SoundService", "TextChatService", "Chat" }
local PRIVATE = { "ServerScriptService", "ServerStorage", "RunService" }

function World.new(engine: any, name: string, isServer: boolean, client: any): any
	local world: any = setmetatable({
		engine = engine,
		name = name,
		isServer = isServer,
		client = client,
		bornAt = engine.t,
		clockBase = if isServer then 1000 else 50000 + 1000 * (client.number :: number),
		sleepers = {},
		deferred = {},
		deferredSignals = engine.options.deferredSignals,
		connections = 0,
		count = 0,
		services = {},
		tagSignals = {},
		seats = {},
		tweens = {},
		playing = {},
		tracks = {},
		watchers = {},
		renderSteps = {},
		actions = {},
		actionOrder = 0,
		core = {},
		closers = {},
		modules = {},
		scriptTime = 0,
		viewport = if client then client.viewport else nil,
		device = if client then client.device else nil,
		controls = true,
		zoom = 12.5,
	}, World)
	world.phys = Physics.new(world)
	world.task = Scheduler.task(world)
	world.root = Instances.make(world, "DataModel")
	world.root.name = "Game"
	world.root.live = true
	for _, list in { SHARED, PRIVATE } do
		for _, class in list do
			local d = world:service(class)
			d.shared = isServer and list == SHARED
		end
	end
	world.workspace = world.services.Workspace
	return world
end

function World.service(self: any, class: string): any
	local d = self.services[class]
	if not d then
		d = Instances.make(self, class)
		self.services[class] = d
		if class == "Workspace" then
			self.workspace = d
		end
		d.live = true
		d.parent = self.root
		table.insert(self.root.children, d)
		d.locked = true
	end
	return d
end

------------------------------------------------------------------------- окружение скрипта

local function readonly(t: any): any
	return table.freeze(t)
end

local TYPES = { Vector3 = "vector" } :: any

function World.environment(self: any, scriptD: any): any
	local engine = self.engine
	if not self.globals then
		local world = self
		local mathLib = table.clone(math) :: any
		mathLib.random = function(a: any, b: any): number
			local k = engine.random:NextNumber()
			if a == nil then
				return k
			elseif b == nil then
				a, b = 1, a
			end
			if b < a then
				error("invalid argument #2 to 'random' (interval is empty)", 2)
			end
			return a + math.floor(k * (b - a + 1))
		end
		mathLib.randomseed = function() end
		local function say(kind: string)
			return function(...: any)
				local parts = {}
				for i = 1, select("#", ...) do
					parts[i] = tostring((select(i, ...)))
				end
				engine:say(world, kind, table.concat(parts, " "))
			end
		end
		local instance: any = {
			new = function(class: any, parent: any): any
				if type(class) ~= "string" then
					error("Instance.new: class name expected", 2)
				end
				local desc = Instances.describe(class)
				if not desc or not desc.create then
					error(`Unable to create an Instance of type "{class}"`, 2)
				end
				local d = Instances.make(world, class)
				if parent ~= nil then
					Instances.convert("@Instance", parent, "Instance.new parent")
					Instances.setParent(d, parent._)
				end
				return d.proxy
			end,
			fromExisting = function(other: any): any
				return Instances.clone(other._).proxy
			end,
		}
		local function legacy(name: string): any
			return function()
				error(`{name} is deprecated and not implemented in mock; use the task library`, 2)
			end
		end
		self.globals = {
			game = self.root.proxy,
			workspace = self.workspace.proxy,
			Instance = readonly(instance),
			task = self.task,
			math = readonly(mathLib),
			os = readonly({
				clock = function()
					return world.clockBase + engine.t
				end,
				time = function(t: any): number
					return if t then ((os :: any).time :: any)(t) else math.floor(engine:serverTime())
				end,
				date = function(format: any, at: any)
					return ((os :: any).date :: any)(format, at or math.floor(engine:serverTime()))
				end,
				difftime = function(a: number, b: number)
					return a - b
				end,
			}),
			time = function()
				return engine.t - world.bornAt
			end,
			tick = function()
				return engine:serverTime()
			end,
			elapsedTime = function()
				return engine.t - world.bornAt
			end,
			print = say("print"),
			warn = say("warn"),
			typeof = typeof,
			type = function(v: any): string
				local kind = type(v)
				if kind == "table" and getmetatable(v) ~= nil then
					local name = typeof(v)
					return if name == "table" then "table" else TYPES[name] or "userdata"
				end
				return kind
			end,
			wait = legacy("wait"),
			spawn = legacy("spawn"),
			delay = legacy("delay"),
			debug = readonly({
				traceback = debug.traceback,
				info = debug.info,
				profilebegin = function() end,
				profileend = function() end,
				setmemorycategory = function() end,
				resetmemorycategory = function() end,
			}),
			_G = {},
			shared = {},
			_VERSION = "Luau",
			error = error, assert = assert, pcall = pcall, xpcall = xpcall, select = select, next = next, pairs = pairs, ipairs = ipairs,
			rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen, setmetatable = setmetatable, getmetatable = getmetatable,
			tostring = tostring, tonumber = tonumber, unpack = unpack, newproxy = newproxy, gcinfo = gcinfo,
			string = string, table = table, coroutine = coroutine, buffer = buffer, bit32 = bit32, utf8 = utf8,
		}
		for _, name in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Rect", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "Enum", "Font", "BrickColor", "PhysicalProperties", "TweenInfo", "RaycastParams", "OverlapParams", "Ray", "Path2DControlPoint", "Random", "Faces", "Content" } do
			self.globals[name] = Data[name]
		end
	end
	local env = table.clone(self.globals)
	env.script = scriptD.proxy
	env.require = function(target: any): any
		return self:require(target, scriptD)
	end
	return setmetatable(env, {
		__index = function(_, name: any)
			error(`unknown global '{name}' (not in Roblox, or not implemented in mock)`, 2)
		end,
	})
end

-- "./X", "../X", "@self/X", "@game/..." — как в Roblox, от скрипта, который просит.
function World.resolve(self: any, path: string, from: any): any
	local parts = path:split("/")
	local first = table.remove(parts, 1)
	local at: any
	if first == "@game" then
		at = self.root
	elseif first == "@self" then
		at = from
	elseif first == "." then
		at = from.parent
	elseif first == ".." then
		at = from.parent and from.parent.parent
	else
		error(`require("{path}"): the path must start with "./", "../", "@self/" or "@game/"`, 0)
	end
	for _, part in parts do
		if at and part == ".." then
			at = at.parent
		elseif at and part ~= "." then
			local child = Instances.find(at, part, false)
			if not child then
				error(`require("{path}"): {part} is not a child of {Instances.fullName(at)} in {self.name}`, 0)
			end
			at = child
		end
	end
	return at
end

function World.require(self: any, target: any, from: any): any
	local d: any
	if type(target) == "string" then
		local ok, result = pcall(self.resolve, self, target, from)
		if not ok then
			error(result, 3)
		end
		d = result
	elseif typeof(target) == "Instance" then
		d = target._
	else
		error("Attempted to call require with invalid argument(s).", 3)
	end
	if not d or d.desc.name ~= "ModuleScript" then
		error(`Attempted to call require with invalid argument(s): {if d then Instances.fullName(d) else "nil"} is not a ModuleScript`, 3)
	end
	local m = self.modules[d]
	if not m then
		m = { state = "loading", waiters = {}, by = from }
		self.modules[d] = m
		if not d.source then
			error(`{Instances.fullName(d)} has no source`, 3)
		end
		local chunk = Project.load(d.source, self:environment(d))
		Scheduler.spawn(self, function()
			local result: any
			local ok = xpcall(function()
				result = table.pack(chunk())
			end, function(err: any)
				self.engine:fail(self, tostring(err), debug.traceback("", 2))
			end)
			if ok and result.n ~= 1 then
				self.engine:fail(self, `{Instances.fullName(d)}: Module code did not return exactly one value`, "")
				ok = false
			end
			m.state = if ok then "ready" else "failed"
			m.value = if ok then result[1] else nil
			for _, thread in m.waiters do
				Scheduler.step(self, thread)
			end
		end)
	elseif m.state == "loading" then
		-- круг: тот, кого просят, сам ждёт просящего
		local at: any = from
		while at do
			if at == d then
				error(`Requested module was required recursively: {Instances.fullName(d)}`, 3)
			end
			local up = self.modules[at]
			at = if up and up.state == "loading" then up.by else nil
		end
	end
	if m.state == "loading" then
		table.insert(m.waiters, coroutine.running())
		coroutine.yield()
	end
	if m.state == "failed" then
		error(`Requested module experienced an error while loading: {Instances.fullName(d)}`, 3)
	end
	return m.value
end

function World.run(self: any, d: any)
	Scheduler.spawn(self, Project.load(d.source, self:environment(d)))
end

-- Запустить скрипты этого мира: серверные на сервере, клиентские из PlayerScripts у клиента.
function World.startScripts(self: any)
	self.started = true
	local class = if self.isServer then "Script" else "LocalScript"
	local places: { any } = { self.services.ServerScriptService, self.workspace }
	if not self.isServer then
		self:setUpPlayer(self.client.map[self.client.playerId])
		local starter = Instances.findClass(self.services.StarterPlayer, "StarterPlayerScripts")
		for _, c in if starter then starter.children else {} do
			local copy = Instances.clone(c)
			if copy then
				Instances.setParent(copy, self.playerScripts)
			end
		end
		places = { self.playerScripts :: any }
	end
	local list = {}
	for _, place in places do
		Instances.eachBelow(place, function(d: any)
			if d.desc.name == class and d.source and not prop(d, "Disabled") then
				table.insert(list, d)
			end
		end)
	end
	for _, d in list do
		self:run(d)
	end
	Scheduler.drain(self)
end

----------------------------------------------------------------------------- клиент

-- Свой игрок, камера, папки игрока и стандартные скрипты управления.
function World.setUpPlayer(self: any, player: any)
	self.player = player
	local camera = Instances.make(self, "Camera")
	camera.name = "Camera"
	Instances.setParent(camera, self.workspace)
	camera.props.CFrame = Data.CFrame.Angles(-0.35, 0, 0)
	self.workspace.props.CurrentCamera = camera
	self.camera = camera
	for _, class in { "PlayerGui", "PlayerScripts" } do
		local d = Instances.make(self, class)
		d.name = class
		Instances.setParent(d, player)
		if class == "PlayerScripts" then
			self.playerScripts = d
		else
			self.playerGui = d
		end
	end
	local module = Instances.make(self, "ModuleScript")
	module.name = "PlayerModule"
	Instances.setParent(module, self.playerScripts)
	local controls: any = {
		Enable = function(_: any, on: any)
			self.controls = on ~= false
		end,
		Disable = function()
			self.controls = false
		end,
		GetMoveVector = function()
			return Data.CFrame.Angles(0, (self:look()), 0):VectorToObjectSpace(self.device.walk)
		end,
	}
	self.modules[module] = {
		state = "ready",
		value = {
			GetControls = function()
				return controls
			end,
			GetCameras = function()
				error("not implemented in mock: PlayerModule:GetCameras", 2)
			end,
		},
	}
end

function World.characterArrived(self: any, player: any, model: any)
	if player == self.player then
		-- экраны с ResetOnSpawn пропадают при каждом появлении, как в игре
		for _, gui in table.clone(self.playerGui.children) do
			if gui.desc.isa.LayerCollector and prop(gui, "ResetOnSpawn") then
				self.engine:note("reset-on-spawn", `{gui.name} was removed on respawn (ResetOnSpawn is on)`)
				Instances.destroy(gui)
			end
		end
	end
	emit(player, "CharacterAdded", model.proxy)
end

function World.humanoid(self: any): any
	local model = self.player and self.player.props.Character
	return model and not model.dead and Instances.findClass(model, "Humanoid") or nil
end

-- Как BaseCamera: своего угла у камеры нет, поворот каждый кадр читается из camera.CFrame.
-- Поэтому всё, что скрипт туда записал, становится взглядом человека.
function World.look(self: any): (number, number)
	local look = prop(self.workspace.props.CurrentCamera, "CFrame").LookVector
	return math.atan2(-look.X, -look.Z), math.clamp(math.asin(math.clamp(look.Y, -1, 1)), -1.396, 1.396)
end

local function render(self: any, dt: number)
	local hum: any = self:humanoid()
	local camera: any = self.workspace.props.CurrentCamera
	if hum and hum.actor and self.controls then
		-- это делает стандартный PlayerModule: направление и прыжок каждый кадр
		hum.actor.goal = nil
		hum.actor.move = self.device.walk
		if self.device.jump then
			hum.props.Jump = true
		end
	end
	local moved = false
	local function follow()
		moved = true
		if not hum or not hum.actor then
			return
		end
		if prop(camera, "CameraSubject") == nil or prop(camera, "CameraSubject").dead then
			Instances.write(camera, "CameraSubject", hum)
			Instances.write(camera, "CameraType", Enum.CameraType.Custom)
		end
		if prop(camera, "CameraType").Name ~= "Custom" then
			return
		end
		local far = math.clamp(self.zoom, prop(self.player, "CameraMinZoomDistance"), math.max(prop(self.player, "CameraMinZoomDistance"), prop(self.player, "CameraMaxZoomDistance")))
		local focus = Data.CFrame.new(Physics.cfOf(hum.actor.root).Position + Data.v3(0, 1.5, 0))
		local yaw, pitch = self:look()
		local turn = focus * Data.CFrame.Angles(0, yaw, 0) * Data.CFrame.Angles(pitch, 0, 0)
		Instances.write(camera, "Focus", focus)
		Instances.write(camera, "CFrame", turn * Data.CFrame.new(prop(hum, "CameraOffset")) * Data.CFrame.new(0, 0, far))
	end
	for _, s in table.clone(self.renderSteps) do
		if not moved and s.priority > 200 then
			follow()
		end
		Scheduler.spawn(self, s.fn, dt)
	end
	if not moved then
		follow()
	end
	local run = self.services.RunService
	emit(run, "PreRender", dt)
	emit(run, "RenderStepped", dt)
	Scheduler.drain(self)
end

------------------------------------------------------------------------------- кадр

local function physics(self: any, dt: number)
	local phys = self.phys
	local now = self.engine.t
	for root in table.clone(phys.roots) do
		if not phys.roots[root] then
			continue
		end
		local actor = root.actor
		local owned = Characters.owns(self, root)
		if actor and actor.root == root then
			if owned then
				Characters.step(self, actor, dt)
			else
				Physics.stepRemote(root, now)
			end
		elseif not actor then
			if owned then
				Physics.stepBody(self, root, dt)
				if self.isServer and root.shared and not root.explicitOwner and not root.warnedOwner then
					root.warnedOwner = true
					self.engine:note("auto-owner", `{Instances.fullName(root)} moves by physics without SetNetworkOwner: a nearby client would own it`)
				end
			else
				Physics.stepRemote(root, now)
			end
		end
	end
	-- сидящим — выход прыжком: их тело принадлежит сиденью
	for _, actor in phys.actors do
		if actor.seat and (self.isServer or actor.root.mine) then
			Characters.step(self, actor, dt)
		end
	end
	Characters.touches(self)
end

function World.frame(self: any, dt: number)
	local engine = self.engine
	local run = self.services.RunService
	local clock = os.clock
	local t0 = clock()
	if not self.isServer then
		local hook: any = engine.onRender
		if hook then
			(hook :: any)(self.client, dt)
		end
		render(self, dt)
	end
	emit(run, "PreAnimation", dt)
	emit(run, "Stepped", engine.t - self.bornAt, dt)
	emit(run, "PreSimulation", dt)
	Scheduler.drain(self)
	local t1 = clock()
	physics(self, dt)
	Services.stepTweens(self, dt)
	Services.stepSounds(self)
	if not self.isServer then
		Gui.step(self)
	end
	local t2 = clock()
	Scheduler.drain(self)
	emit(run, "PostSimulation", dt)
	emit(run, "Heartbeat", dt)
	Scheduler.drain(self)
	Scheduler.wake(self)
	Scheduler.drain(self)
	local spent = (t1 - t0) + (clock() - t2)
	self.scriptTime += spent
	self.scriptMax = math.max(self.scriptMax or 0, spent)
	self.physicsTime = (self.physicsTime or 0) + t2 - t1
	self.frames = (self.frames or 0) + 1
end

return World
