--!strict
-- Обмен между сервером и клиентами: копия дерева объектов, RemoteEvent, места тел, владение.
-- Надёжная очередь у каждого клиента одна и по порядку, как в игре; ненадёжная теряет и путает порядок.
local Data = require("./Data") :: any
local Instances = require("./Instances") :: any
local Kind = require("./Kind")
local Physics = require("./Physics") :: any
local Characters = require("./Characters") :: any
local Scheduler = require("./Scheduler")

local Network: any = {}
Network.__index = Network

local setmetatable: any, getmetatable: any = setmetatable, getmetatable
local typeof: any = Kind.typeof

local QUEUE_LIMIT = 256 -- столько вызовов RemoteEvent ждёт, пока никто не подписался
local UNRELIABLE_LIMIT = 1000
local BODY_RATE = 1 / 20
local INPUT_RATE = 1 / 30

function Network.new(engine: any): any
	return setmetatable({ engine = engine, out = {}, fresh = {}, touched = {}, byId = {}, bodyAt = 0 }, Network)
end

---------------------------------------------------------------- копирование аргументов

local SIMPLE = { Vector3 = 13, CFrame = 20, Vector2 = 9, Color3 = 13, UDim2 = 17, UDim = 9, EnumItem = 5, NumberRange = 9, BrickColor = 5, Rect = 17, NumberSequence = 20, ColorSequence = 20, Ray = 25 } :: any

-- Копия, как её увидит другая машина, и размер в байтах. Таблицы теряют метатаблицы и функции.
function Network.copy(self: any, value: any, where: string, seen: any?): (any, number)
	local kind = typeof(value)
	if kind == "number" then
		return value, 9
	elseif kind == "string" then
		return value, 2 + #value
	elseif kind == "boolean" then
		return value, 2
	elseif kind == "nil" then
		return nil, 1
	elseif kind == "buffer" then
		local copy = buffer.create(buffer.len(value))
		buffer.copy(copy, 0, value)
		return copy, 3 + buffer.len(value)
	elseif kind == "Instance" then
		return { ref = value._.netId or (value._.shared and value._.id) or 0, name = value._.name }, 5
	elseif SIMPLE[kind] then
		return value, SIMPLE[kind]
	elseif kind ~= "table" then
		self.engine:note("remote-args", `{where}: a {kind} cannot be sent and arrives as nil`)
		return nil, 1
	end
	local path = seen or {}
	if path[value] then
		error("tables cannot be cyclic", 0)
	end
	path[value] = true
	if getmetatable(value) ~= nil then
		self.engine:note("remote-args", `{where}: a table loses its metatable`)
	end
	local out: any = {}
	local size = 3
	local n = #value
	local count = 0
	for _ in value do
		count += 1
	end
	if n > 0 then
		if count ~= n then
			self.engine:note("remote-args", `{where}: a table with both list items and other keys arrives with the list only`)
		end
		for i = 1, n do
			local v, s = self:copy(value[i], where, path)
			out[i] = v
			size += s
		end
	else
		for k, v in value do
			local key = k
			if type(k) ~= "string" then
				self.engine:note("remote-args", `{where}: a table key {tostring(k)} ({typeof(k)}) arrives as a string`)
				key = if typeof(k) == "Instance" then `<Instance> ({k.Name})` else tostring(k)
			end
			local copied, s = self:copy(v, where, path)
			out[key] = copied
			size += s + 2 + #key
		end
	end
	path[value] = nil
	return { table = out }, size
end

-- На месте: ссылки на объекты превращаются в объекты этого мира, неизвестные — в nil.
local function unpackValue(value: any, find: (number) -> any): any
	if type(value) == "table" and getmetatable(value) == nil then
		if value.ref then
			local d = find(value.ref)
			return if d then d.proxy else nil
		end
		local out = {}
		for k, v in value.table do
			out[k] = unpackValue(v, find)
		end
		return out
	end
	return value
end

local function packArgs(self: any, where: string, ...: any): (any, number)
	local args: any = { n = select("#", ...) }
	local size = 9
	for i = 1, args.n do
		local v, s = self:copy((select(i, ...)), where)
		args[i] = v
		size += s
	end
	return args, size
end

----------------------------------------------------------------------- очереди

-- Положить посылку в канал с задержкой. Надёжные приходят по порядку.
local function post(self: any, client: any, lane: string, reliable: boolean, op: any)
	local engine = self.engine
	local oneWay = client.ping / 2000
	local at = engine.t + oneWay * (0.9 + 0.2 * engine.random:NextNumber())
	local queue = client[lane]
	if reliable then
		at = math.max(at, queue.last)
		queue.last = at
	end
	op.at = at
	local items = if reliable then queue.items else queue.loose
	table.insert(items, op)
end

local function take(self: any, queue: any): { any }
	local now = self.engine.t
	local out = {}
	local n = 0
	for _, op in queue.items do
		if op.at > now then
			break
		end
		n += 1
	end
	if n > 0 then
		table.move(queue.items, 1, n, 1, out)
		queue.items = table.move(queue.items, n + 1, #queue.items, 1, {})
	end
	if #queue.loose > 0 then
		local rest = {}
		for _, op in queue.loose do
			table.insert(if op.at <= now then out else rest, op)
		end
		queue.loose = rest
	end
	return out
end

function Network.lane(): any
	return { items = {}, loose = {}, last = 0 }
end

---------------------------------------------------------------- сервер: что изменилось

function Network.property(self: any, d: any, name: string)
	if not d.world.isServer or self.fresh[d] then
		return
	end
	local mine = self.touched[d]
	if not mine then
		mine = {}
		self.touched[d] = mine
	end
	local op = mine[name]
	if not op then
		op = { k = "prop", d = d, name = name }
		mine[name] = op
		table.insert(self.out, op)
	end
end

function Network.attribute(self: any, d: any, name: string)
	if d.world.isServer and not self.fresh[d] then
		table.insert(self.out, { k = "attr", id = d.id, name = name, value = d.attrs[name] })
	end
end
function Network.tag(self: any, d: any, tag: string)
	if d.world.isServer and not self.fresh[d] then
		table.insert(self.out, { k = "tag", id = d.id, tag = tag, on = d.tags[tag] == true })
	end
end

function Network.moved(self: any, d: any, was: boolean, shared: boolean)
	if not was then
		Instances.eachBelow(d, function(x: any)
			if x.shared then
				self.fresh[x] = true
				self.byId[x.id] = x
				table.insert(self.out, { k = "new", d = x })
			end
		end)
	elseif shared then
		table.insert(self.out, { k = "move", id = d.id, parent = d.parent.id })
	else
		Instances.eachBelow(d, function(x: any)
			self.byId[x.id] = nil
			self.fresh[x] = nil
		end)
		table.insert(self.out, { k = "gone", id = d.id })
	end
end

function Network.owned(self: any, root: any)
	root.epoch = (root.epoch or 0) + 1
	if root.shared then
		table.insert(self.out, { k = "own", id = root.id, owner = root.owner and root.owner.id, epoch = root.epoch })
	end
end
-- Сервер сам поставил тело, которым владеет клиент: старые места от клиента больше не слушаем.
function Network.teleported(_self: any, root: any)
	root.epoch = (root.epoch or 0) + 1
end
function Network.groups(self: any, world: any)
	if world.isServer then
		local copy = {}
		for name, g in world.phys.groups do
			copy[name] = table.clone(g)
		end
		table.insert(self.out, { k = "groups", groups = copy })
	end
end

local function pack(value: any): any
	return if type(value) == "table" and rawget(value, "desc") then { ref = value.id } else value
end

local function describeNew(x: any): any
	local props: any = {}
	for name, p in x.desc.props do
		if p.replicated then
			local v = x.props[name]
			if v ~= nil then
				props[name] = pack(v)
			end
		end
	end
	return {
		k = "new", id = x.id, class = x.desc.name, name = x.name, parent = x.parent.id, props = props,
		attrs = if x.attrs then table.clone(x.attrs) else nil,
		tags = if x.tags then table.clone(x.tags) else nil,
		source = x.source, static = x.static,
		cf = if x.desc.isa.BasePart then Physics.cfOf(x) else nil,
		pivot = x.props.WorldPivot,
		owner = x.owner and x.owner.id, epoch = x.epoch, rel = x.rel,
	}
end

-- Конец кадра сервера: собрать изменения и разослать всем.
function Network.flush(self: any)
	local out = self.out
	if #out == 0 then
		return
	end
	self.out, self.fresh, self.touched = {}, {}, {}
	local ready = {}
	for _, op in out do
		if op.k == "new" then
			if op.d.shared and op.d.parent then
				table.insert(ready, describeNew(op.d))
			end
		elseif op.k == "prop" then
			local d = op.d
			if d.shared then
				local value = if op.name == "CFrame" and d.desc.isa.BasePart then Physics.cfOf(d) else d.props[op.name]
				if op.name == "Name" then
					value = d.name
				end
				table.insert(ready, { k = "prop", id = d.id, name = op.name, value = pack(value), epoch = if op.name == "CFrame" then Physics.rootOf(d).epoch else nil })
			end
		else
			table.insert(ready, op)
		end
	end
	for _, client in self.engine.clients do
		if client.joined then
			for _, op in ready do
				if not op.only or op.only == client then
					post(self, client, "down", op.loose ~= true, table.clone(op))
				end
			end
			client.replicated += #ready
		end
	end
end

-- Вошедшему — всё дерево: сначала то, что лежит в файле места, потом созданное сервером.
function Network.snapshot(self: any, client: any)
	local fixed, made = {}, {}
	local server = self.engine.server
	for _, service in server.root.children do
		if service.shared then
			local values: any = { k = "service", id = service.id, name = service.desc.name, props = {} }
			for name, p in service.desc.props do
				if p.replicated and service.props[name] ~= nil then
					values.props[name] = pack(service.props[name])
				end
			end
			table.insert(fixed, values)
			for _, c in service.children do
				Instances.eachBelow(c, function(x: any)
					if x.shared then
						table.insert(if x.static then fixed else made, describeNew(x))
					end
				end)
			end
		end
	end
	for _, op in fixed do
		post(self, client, "down", true, op)
	end
	post(self, client, "down", true, { k = "start" })
	client.down.last += 0.1
	for _, op in made do
		post(self, client, "down", true, op)
	end
	local groups = {}
	for name, g in server.phys.groups do
		groups[name] = table.clone(g)
	end
	post(self, client, "down", true, { k = "groups", groups = groups })
	post(self, client, "down", true, { k = "loaded" })
	client.joined = true
end

----------------------------------------------------------------------- клиент: применить

local apply: any = {}

local function resolve(client: any, d: any, name: string, value: any): any
	if type(value) == "table" and rawget(value, "ref") then
		local target = client.map[value.ref]
		if not target then
			-- объект ещё в пути: допишем, когда придёт
			client.pending[value.ref] = client.pending[value.ref] or {}
			table.insert(client.pending[value.ref], { d = d, name = name })
		end
		return target
	end
	return value
end

apply.service = function(client: any, op: any)
	local d = client.world:service(op.name)
	client.map[op.id] = d
	d.netId = op.id
	for name, value in op.props do
		Instances.write(d, name, resolve(client, d, name, value))
	end
end
apply.new = function(client: any, op: any)
	local parent = client.map[op.parent]
	if not parent or parent.dead or client.map[op.id] then
		return
	end
	local d = Instances.make(client.world, op.class)
	d.name = op.name
	d.netId = op.id
	d.remote = true
	d.attrs, d.tags, d.source, d.cf, d.epoch, d.rel = op.attrs, op.tags, op.source, op.cf, op.epoch, op.rel
	d.mine = op.owner ~= nil and op.owner == client.playerId
	for name, value in op.props do
		d.props[name] = resolve(client, d, name, value)
	end
	d.props.WorldPivot = op.pivot
	client.map[op.id] = d
	local waiting = client.pending[op.id]
	if waiting then
		client.pending[op.id] = nil
		for _, w in waiting do
			if not w.d.dead then
				Instances.write(w.d, w.name, d)
			end
		end
	end
	Instances.setParent(d, parent)
end
apply.prop = function(client: any, op: any)
	local d = client.map[op.id]
	if not d or d.dead then
		return
	end
	if op.name == "CFrame" and d.desc.isa.BasePart then
		local root = Physics.rootOf(d)
		if root.mine and op.epoch then
			root.epoch = op.epoch
			if client.world.engine.random:NextNumber() < client.teleportLoss then
				-- так бывает: свежее место от клиента затирает перенос сервера
				client.world.engine:note("teleport-lost", client.world.name)
				return
			end
		end
	end
	Instances.write(d, op.name, resolve(client, d, op.name, op.value))
end
apply.attr = function(client: any, op: any)
	local d = client.map[op.id]
	if d and not d.dead then
		Instances.setAttribute(d, op.name, op.value)
	end
end
apply.tag = function(client: any, op: any)
	local d = client.map[op.id]
	if d and not d.dead then
		Instances.setTag(d, op.tag, op.on)
	end
end
apply.move = function(client: any, op: any)
	local d, parent = client.map[op.id], client.map[op.parent]
	if d and not d.dead and parent then
		Instances.setParent(d, parent)
	end
end
apply.gone = function(client: any, op: any)
	local d = client.map[op.id]
	if d then
		Instances.eachBelow(d, function(x: any)
			if x.netId then
				client.map[x.netId] = nil
			end
		end)
		client.map[op.id] = nil
		Instances.destroy(d)
	end
end
apply.own = function(client: any, op: any)
	local d = client.map[op.id]
	if d then
		d.mine = op.owner ~= nil and op.owner == client.playerId
		d.epoch = op.epoch
	end
end
apply.groups = function(client: any, op: any)
	client.world.phys.groups = op.groups
end
apply.start = function(client: any)
	client.world:startScripts()
end
apply.loaded = function(client: any)
	client.world.loaded = true
	Instances.emit(client.world.root, "Loaded")
end
apply.bodies = function(client: any, op: any)
	local now = client.world.engine.t
	for _, b in op.list do
		local d = client.map[b.id]
		if d and not d.dead and not d.mine and d.inWorkspace and (not d.asm or d.asm.root == d) then
			d.net = { from = Physics.cfOf(d), to = b.cf, at = now - client.world.engine.dt, time = BODY_RATE * 1.1 }
			d.vel = b.vel
			if d.actor and b.state then
				d.actor.move = b.move
				d.actor.grounded = b.grounded
				if d.actor.state ~= "Seated" then
					Characters.setState(d.actor, b.state)
				end
			end
		end
	end
end

-- Событие по каналу: если никто не подписан, надёжные ждут подписки.
local function deliver(world: any, d: any, event: string, args: any, reliable: boolean)
	local s = Instances.signalOf(d, event)
	if #s.list == 0 then
		if reliable then
			d.queue = d.queue or {}
			if #d.queue < QUEUE_LIMIT then
				table.insert(d.queue, args)
			else
				world.engine:note("remote-queue", `{d.name}: the event queue is full, nobody listens to {event}`)
			end
		end
		return
	end
	Scheduler.fire(s, unpack(args, 1, args.n))
end
for _, event in { "OnClientEvent", "OnServerEvent" } do
	Instances.onSignal[event] = function(d: any, s: any)
		local queue = d.queue
		if queue then
			d.queue = nil
			Scheduler.defer(d.world, function()
				for _, args in queue do
					Scheduler.fire(s, unpack(args, 1, args.n))
				end
			end)
		end
	end
end

apply.remote = function(client: any, op: any)
	local d = client.map[op.id]
	if not d or d.dead then
		return
	end
	local args: any = { n = op.args.n }
	for i = 1, op.args.n do
		args[i] = unpackValue(op.args[i], function(id: number)
			return client.map[id]
		end)
	end
	if client.onRemote then
		(client.onRemote :: any)(d.name, unpack(args, 1, args.n))
	end
	deliver(client.world, d, "OnClientEvent", args, op.reliable)
end

-- Начало кадра: разобрать всё, что дошло.
function Network.receive(self: any, client: any)
	for _, op in take(self, client.down) do
		apply[op.k](client, op)
	end
end

------------------------------------------------------------------------ клиент → сервер

function Network.unsit(self: any, world: any)
	local client = world.client
	post(self, client, "up", true, { k = "unsit" })
end

-- Место своего персонажа уходит на сервер 30 раз в секунду.
function Network.sendInput(self: any, client: any)
	local now = self.engine.t
	if now < client.inputAt then
		return
	end
	client.inputAt = now + INPUT_RATE
	for _, actor in client.world.phys.actors do
		local root = actor.root
		if root.mine and not (root.asm and root.asm.root ~= root) then
			post(self, client, "up", true, { k = "body", id = root.netId, cf = root.cf, vel = root.vel, state = actor.state, move = actor.move, grounded = actor.grounded, epoch = root.epoch })
		end
	end
end

local accept: any = {}
accept.body = function(self: any, client: any, op: any)
	local d = self.byId[op.id]
	if not d or not d.inWorkspace or d.owner ~= client.player or (d.epoch or 0) ~= (op.epoch or 0) or (d.asm and d.asm.root ~= d) then
		return
	end
	d.net = { from = Physics.cfOf(d), to = op.cf, at = self.engine.t - self.engine.dt, time = INPUT_RATE }
	d.vel = op.vel
	local actor = d.actor
	if actor then
		actor.move = op.move
		actor.grounded = op.grounded
		if op.state ~= "Seated" and actor.state ~= "Dead" then
			Characters.setState(actor, op.state)
		end
	end
end
accept.unsit = function(_self: any, client: any)
	local model = client.player.props.Character
	if model and model.isActor then
		Characters.unsit(model.isActor)
	end
end
accept.remote = function(self: any, client: any, op: any)
	local d = self.byId[op.id]
	if not d or d.dead then
		return
	end
	local args: any = { n = op.args.n + 1, client.player.proxy }
	for i = 1, op.args.n do
		args[i + 1] = unpackValue(op.args[i], function(id: number)
			return self.byId[id]
		end)
	end
	deliver(self.engine.server, d, "OnServerEvent", args, op.reliable)
end
function Network.receiveUp(self: any, client: any)
	for _, op in take(self, client.up) do
		if client.player and not client.player.dead then
			accept[op.k](self, client, op)
		end
	end
end

-- Места незакреплённых тел: 20 раз в секунду всем, кроме хозяина.
function Network.sendBodies(self: any)
	local engine = self.engine
	if engine.t < self.bodyAt then
		return
	end
	self.bodyAt = engine.t + BODY_RATE
	local list = {}
	for root in engine.server.phys.roots do
		if root.shared and root.cf ~= root.sentCF then
			root.sentCF = root.cf
			local actor = root.actor
			table.insert(list, { id = root.id, owner = root.owner, cf = root.cf, vel = root.vel, state = actor and actor.state, move = actor and actor.move, grounded = actor and actor.grounded })
		end
	end
	if #list == 0 then
		return
	end
	for _, client in engine.clients do
		if client.joined then
			post(self, client, "down", true, { k = "bodies", list = list })
		end
	end
end

------------------------------------------------------------------- RemoteEvent для скриптов

local function count(client: any, side: string, name: string, size: number)
	local stats = client.traffic
	stats[side] += size
	stats.byName[name] = (stats.byName[name] or 0) + size
	stats.calls[name] = (stats.calls[name] or 0) + 1
end

local function send(d: any, to: any, reliable: boolean, ...: any)
	local world = d.world
	local self = world.engine.network
	if not world.isServer then
		error(`FireClient can only be called from the server`, 0)
	elseif not d.shared then
		error(`{Instances.fullName(d)} is not in a container that is copied to clients`, 0)
	end
	local args, size = packArgs(self, d.name, ...)
	if not reliable and size > UNRELIABLE_LIMIT then
		self.engine:fail(world, `UnreliableRemoteEvent {d.name}: {size} bytes, the limit is {UNRELIABLE_LIMIT}; the event is dropped`, debug.traceback())
		return
	end
	for _, client in self.engine.clients do
		if client.joined and (to == nil or client.player == to) then
			count(client, "down", d.name, size)
			if reliable or self.engine.random:NextNumber() >= client.loss then
				table.insert(self.out, { k = "remote", id = d.id, args = args, reliable = reliable, loose = not reliable, only = client })
			end
		end
	end
end
local function sendUp(d: any, reliable: boolean, ...: any)
	local world = d.world
	local self = world.engine.network
	if world.isServer then
		error(`FireServer can only be called from the client`, 0)
	elseif not d.netId then
		error(`{Instances.fullName(d)} exists only on this client`, 0)
	end
	local args, size = packArgs(self, d.name, ...)
	local client = world.client
	count(client, "up", d.name, size)
	if not reliable and size > UNRELIABLE_LIMIT then
		self.engine:fail(world, `UnreliableRemoteEvent {d.name}: {size} bytes, the limit is {UNRELIABLE_LIMIT}; the event is dropped`, debug.traceback())
		return
	end
	if reliable or self.engine.random:NextNumber() >= client.loss then
		post(self, client, "up", reliable, { k = "remote", id = d.netId, args = args, reliable = reliable })
	end
end
for class, reliable in { RemoteEvent = true, UnreliableRemoteEvent = false } :: any do
	local M = Instances.class(class)
	M.FireAllClients = function(d: any, ...: any)
		send(d, nil, reliable, ...)
	end
	M.FireClient = function(d: any, player: any, ...: any)
		if typeof(player) ~= "Instance" or player._.desc.name ~= "Player" then
			error("FireClient: player argument must be a Player object", 0)
		end
		send(d, player._, reliable, ...)
	end
	M.FireServer = function(d: any, ...: any)
		sendUp(d, reliable, ...)
	end
end

local BM = Instances.class("BindableEvent")
BM.Fire = function(d: any, ...: any)
	Instances.emit(d, "Event", ...)
end
local FM = Instances.class("BindableFunction")
FM.Invoke = function(d: any, ...: any): ...any
	local fn = d.callbacks.OnInvoke
	if not fn then
		error("not implemented in mock: BindableFunction:Invoke without OnInvoke", 0)
	end
	return (fn :: any)(...)
end

Network.pack = pack
Network.Data = Data
return Network
