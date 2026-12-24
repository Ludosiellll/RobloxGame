--!strict
-- Поддельный движок Roblox: сервер и до четырёх клиентов в одном процессе на виртуальных часах.
--   local e = Engine.new({ ping = 60 }); e:start(); local c = e:join({ name = "A" }); e:run(10)
-- Ошибки скриптов копятся в e.errors, подозрительное — в e.notes, вывод — в e.log.
local Data = require("./Data") :: any
local Gui = require("./Gui") :: any
local Instances = require("./Instances") :: any
local Network = require("./Network") :: any
local Project = require("./Project") :: any
local Scheduler = require("./Scheduler")
local World = require("./World") :: any

local Engine: any = {}
Engine.__index = Engine
Engine.Data = Data
Engine.Instances = Instances
Engine.Project = Project
Engine.Scheduler = Scheduler :: any
Engine.Scheduler = Scheduler

local setmetatable: any = setmetatable
local Client: any = {}
local EPOCH = 1766480000

export type Options = {
	project: any?, -- вместо default.project.json
	files: { [string]: string }?, -- вместо папки roblox: файлы из строк
	seed: number?,
	studio: boolean?, -- по умолчанию да: владелец играет в Studio
	published: boolean?, -- есть ли DataStore
	storeFails: boolean?,
	noAvatarRules: boolean?,
	deferredSignals: boolean?,
	reducedMotion: boolean?,
	staleSeatPart: boolean?, -- Humanoid.SeatPart не очищается, когда человек встал
	fps: number?,
	echo: boolean?,
}

function Engine.new(options: Options?): any
	local o: any = table.clone((options or {}) :: any)
	if o.studio == nil then
		o.studio = true
	end
	local self: any = setmetatable({
		options = o,
		t = 0,
		frame = 0,
		clients = {},
		errors = {},
		notes = {},
		log = {},
		sounds = {},
		animations = {},
		stores = {},
		current = nil,
		dt = 1 / (o.fps or 60),
		nextUser = 0,
		random = Data.Random.new(o.seed or 1),
	}, Engine)
	self.network = Network.new(self)
	self.server = World.new(self, "server", true, nil)
	Project.build(self.server, o.project or Project.read(), if o.files then Project.virtual(o.files) else Project.root)
	self.network.out, self.network.fresh, self.network.touched = {}, {}, {}
	return self
end

function Engine.serverTime(self: any): number
	return EPOCH + self.t
end

function Engine.fail(self: any, world: any, message: string, trace: string)
	table.insert(self.errors, { world = world.name, t = self.t, message = message, trace = trace })
	if self.options.echo then
		print(`[{string.format("%.2f", self.t)} {world.name}] ERROR {message}\n{trace}`)
	end
end
function Engine.warn(self: any, world: any, message: string)
	self:note("warning", `{world.name}: {message}`)
end
function Engine.note(self: any, kind: string, text: string)
	local group = self.notes[kind] or {}
	self.notes[kind] = group
	group[text] = (group[text] or 0) + 1
end
function Engine.say(self: any, world: any, kind: string, text: string)
	table.insert(self.log, { world = world.name, t = self.t, kind = kind, text = text })
	if self.options.echo then
		print(`[{string.format("%.2f", self.t)} {world.name}] {kind}: {text}`)
	end
end

function Engine.start(self: any)
	self.server.loaded = true
	self.server:startScripts()
	self.network:flush()
end

-- Вошёл игрок. o: { name, id, ping (мс, туда и обратно), loss, touch, gamepad, viewport, look, locale, loadTime }
function Engine.join(self: any, o: any): any
	self.nextUser += 1
	local number = self.nextUser
	local touch, gamepad = o.touch == true, o.gamepad == true
	local client: any = {
		number = number,
		name = o.name or `Player{number}`,
		ping = o.ping or 60,
		loss = o.loss or 0.05,
		teleportLoss = o.teleportLoss or 0,
		locale = o.locale or "en-us",
		viewport = o.viewport or (if touch then Data.v2(844, 390) else Data.v2(1280, 720)),
		device = { touch = touch, gamepad = gamepad, keyboard = not touch and not gamepad, down = {}, walk = Data.Vector3.zero, jump = false, mouse = Data.v2(640, 360) },
		down = Network.lane(),
		up = Network.lane(),
		map = {},
		pending = {},
		inputAt = 0,
		traffic = { up = 0, down = 0, byName = {}, calls = {} },
		replicated = 0,
		joinedAt = self.t,
		-- у настоящих игроков рост разный; игра должна сама его выровнять
		look = o.look or { HeightScale = 1.05, WidthScale = 0.9, DepthScale = 0.95, HeadScale = 1, BodyTypeScale = 0.3, ProportionScale = 0.2 },
	}
	client.look = table.clone(client.look)
	setmetatable(client, { __index = Client })
	local server = self.server
	local player = Instances.make(server, "Player")
	player.name = client.name
	player.props.DisplayName = client.name
	player.props.UserId = o.id or number
	local starter = server.services.StarterPlayer
	for _, name in { "CameraMaxZoomDistance", "CameraMinZoomDistance" } do
		player.props[name] = starter.props[name] or starter.desc.props[name].default
	end
	player.link = client
	client.player = player
	client.playerId = player.id
	client.world = World.new(self, `client{number}`, false, client)
	client.engine = self
	Instances.setParent(player, server.services.Players)
	local gui = Instances.make(server, "PlayerGui")
	gui.name = "PlayerGui"
	Instances.setParent(gui, player)
	Instances.eachBelow(gui, function(x: any)
		x.shared = false
	end)
	player.static = true
	self.network:flush()
	client.down.last = self.t + (o.loadTime or 0.5)
	self.network:snapshot(client)
	self.network.out = {}
	table.insert(self.clients, client)
	Instances.emit(server.services.Players, "PlayerAdded", player.proxy)
	Scheduler.drain(server)
	return client
end

function Engine.leave(self: any, client: any)
	local i = table.find(self.clients, client)
	if not i then
		return
	end
	table.remove(self.clients, i)
	local player = client.player
	Instances.emit(self.server.services.Players, "PlayerRemoving", player.proxy)
	Scheduler.drain(self.server)
	local model = player.props.Character
	if model then
		Instances.emit(player, "CharacterRemoving", model.proxy)
		Instances.destroy(model)
	end
	Instances.destroy(player)
	Scheduler.drain(self.server)
end
function Engine.kick(self: any, player: any)
	self.kicked = self.kicked or {}
	table.insert(self.kicked, player.link)
end

function Engine.step(self: any)
	local dt = self.dt
	self.t += dt
	self.frame += 1
	for _, client in self.clients do
		self.network:receiveUp(client)
	end
	Scheduler.drain(self.server)
	self.server:frame(dt)
	self.network:sendBodies()
	self.network:flush()
	for _, client in self.clients do
		self.network:receive(client)
		local world = client.world
		Scheduler.drain(world)
		if world.started then
			world:frame(dt)
			self.network:sendInput(client)
		end
	end
	if self.kicked then
		for _, client in self.kicked do
			self:leave(client)
		end
		self.kicked = nil
	end
end

function Engine.run(self: any, seconds: number, each: (() -> boolean?)?): boolean
	local finish = self.t + seconds
	while self.t < finish do
		self:step()
		if each and each() then
			return true
		end
	end
	return false
end

-- Сервер закрывается: все выходят, BindToClose успевает доработать.
function Engine.close(self: any)
	for _, client in table.clone(self.clients) do
		self:leave(client)
	end
	local left = 0
	for _, fn in self.server.closers do
		left += 1
		Scheduler.spawn(self.server, function()
			fn()
			left -= 1
		end)
	end
	self:run(30, function()
		return left == 0
	end)
	if left > 0 then
		self:fail(self.server, "BindToClose took longer than 30 seconds", "")
	end
end

----------------------------------------------------------------------- руки игрока

local Enum = Data.Enum

local function inputObject(world: any, kind: any, key: any, state: any, at: any): any
	local d = Instances.make(world, "InputObject")
	d.props.UserInputType = kind
	d.props.KeyCode = key or Enum.KeyCode.Unknown
	d.props.UserInputState = state
	d.props.Position = at or Data.Vector3.zero
	return d
end

local function matches(action: any, input: any): boolean
	for _, key in action.keys do
		if key == input.props.KeyCode or key == input.props.UserInputType then
			return true
		end
	end
	return false
end

-- Действия ContextActionService по старшинству; true — кто-то забрал ввод себе.
local function offer(world: any, input: any): boolean
	local list: { any } = {}
	for _, action in world.actions do
		if matches(action, input) then
			table.insert(list, action)
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		return a.priority > b.priority or (a.priority == b.priority and a.order > b.order)
	end)
	for _, action in list do
		local result: any = nil
		Scheduler.spawn(world, function()
			result = action.fn(action.name, input.props.UserInputState, input.proxy)
		end)
		if result ~= Enum.ContextActionResult.Pass then
			return true
		end
	end
	return false
end

-- Нажать или отпустить клавишу; идёт тем же путём, что в игре.
function Client.key(self: any, code: any, down: boolean)
	local world = self.world
	self.device.down[code] = if down then true else nil
	local pad = code.Name:sub(1, 6) == "Button" or code.Name:sub(1, 4) == "DPad"
	local input = inputObject(world, if pad then Enum.UserInputType.Gamepad1 else Enum.UserInputType.Keyboard, code, if down then Enum.UserInputState.Begin else Enum.UserInputState.End)
	local sunk = offer(world, input)
	local service = world:service("UserInputService")
	Instances.emit(service, if down then "InputBegan" else "InputEnded", input.proxy, sunk)
	if code == Enum.KeyCode.Space or code == Enum.KeyCode.ButtonA then
		self.device.jump = down and not sunk
		if down and not sunk then
			Instances.emit(service, "JumpRequest")
		end
	end
	Scheduler.drain(world)
end
function Client.tap(self: any, code: any)
	self:key(code, true)
	self:key(code, false)
end

-- Нажать кнопку на экране пальцем или мышью. Ошибка, если её не видно.
function Client.click(self: any, button: any)
	local world = self.world
		if not Gui.shown(button) then
		error(`{Instances.fullName(button)} is not visible`, 2)
	end
	local r = Gui.rectOf(button)
	if r.w < 1 or r.h < 1 or r.x + r.w < 0 or r.y + r.h < 0 or r.x > self.viewport.X or r.y > self.viewport.Y then
		error(`{Instances.fullName(button)} is off the screen`, 2)
	end
	local at = Data.v3(r.x + r.w / 2, r.y + r.h / 2, 0)
	local kind = if self.device.touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1
	local down = inputObject(world, kind, nil, Enum.UserInputState.Begin, at)
	local service = world:service("UserInputService")
	Instances.emit(button, "InputBegan", down.proxy)
	Instances.emit(service, "InputBegan", down.proxy, true)
	if button.desc.isa.GuiButton then
		Instances.emit(button, "MouseButton1Down", at.X, at.Y)
	end
	down.props.UserInputState = Enum.UserInputState.End
	Instances.emit(button, "InputEnded", down.proxy)
	Instances.emit(service, "InputEnded", down.proxy, true)
	if button.desc.isa.GuiButton then
		Instances.emit(button, "MouseButton1Up", at.X, at.Y)
		Instances.emit(button, "MouseButton1Click")
		Instances.emit(button, "Activated", down.proxy, 1)
	end
	Scheduler.drain(world)
end

-- Палец на кнопке и палец с кнопки: одно и то же касание, как в Roblox.
function Client.touch(self: any, button: any): any
	local r = Gui.rectOf(button)
	local input = inputObject(self.world, Enum.UserInputType.Touch, nil, Enum.UserInputState.Begin, Data.v3(r.x + r.w / 2, r.y + r.h / 2, 0))
	if not Gui.shown(button) then
		error(`{Instances.fullName(button)} is not visible`, 2)
	end
	Instances.emit(button, "InputBegan", input.proxy)
	Instances.emit(self.world:service("UserInputService"), "InputBegan", input.proxy, true)
	Scheduler.drain(self.world)
	return { input = input, button = button }
end
function Client.lift(self: any, finger: any)
	finger.input.props.UserInputState = Enum.UserInputState.End
	Instances.emit(finger.button, "InputEnded", finger.input.proxy)
	Instances.emit(self.world:service("UserInputService"), "InputEnded", finger.input.proxy, true)
	Scheduler.drain(self.world)
end

-- Напечатать в поле и, если просят, нажать Enter.
function Client.type(self: any, box: any, text: string, enter: boolean?)
	box.proxy:CaptureFocus()
	Instances.write(box, "Text", text)
	Scheduler.drain(self.world)
	if enter then
		box.proxy:ReleaseFocus(true)
		Scheduler.drain(self.world)
	end
end
-- Клавиша E у подсказки.
function Client.trigger(self: any, prompt: any)
	Instances.emit(prompt, "Triggered", self.world:service("Players").proxy.LocalPlayer)
	Scheduler.drain(self.world)
end

function Client.walk(self: any, direction: any)
	self.device.walk = direction
end

function Client.character(self: any): (any, any)
	local hum = self.world:humanoid()
	if hum and hum.actor then
		return hum.actor.root, hum
	end
	return nil, nil
end

-- Кнопка сброса в меню Roblox: своя функция игры или гибель персонажа.
function Client.reset(self: any)
	local callback = self.world.core.ResetButtonCallback
	if callback == false then
		return false
	elseif callback ~= nil and callback ~= true then
		callback:Fire()
	else
		local hum = self.world:humanoid()
		if hum then
			-- гибель считает сервер
			local model = self.player.props.Character
			local own = model and Instances.findClass(model, "Humanoid")
			if own then
				Instances.write(own, "Health", 0)
			end
		end
	end
	return true
end

-- Элементы экрана по классу или имени; только видимые.
function Client.find(self: any, test: (any) -> boolean): { any }
	local out = {}
	if not self.world.playerGui then -- клиент ещё грузится
		return out
	end
	Instances.eachBelow(self.world.playerGui, function(d: any)
		if d.desc.isa.GuiObject and test(d) and Gui.shown(d) then
			table.insert(out, d)
		end
	end)
	return out
end

return Engine
