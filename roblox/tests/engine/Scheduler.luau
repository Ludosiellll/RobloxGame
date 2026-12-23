--!strict
-- Потоки и сигналы одного мира на виртуальных часах. Любая ошибка в любом потоке записывается с местом.
local Kind = require("./Kind")

local Scheduler = {}

local setmetatable: any = setmetatable
local running, resume, status, create, yield = coroutine.running, coroutine.resume, coroutine.status, coroutine.create, coroutine.yield

-- world: { engine, name, sleepers, deferred, connections, deferredSignals }

local function report(world: any, thread: thread, err: any)
	local trace = debug.traceback(thread)
	world.engine:fail(world, if type(err) == "table" then "error object is a table" else tostring(err), trace)
end

-- Продолжить поток; ошибка не ломает движок, а попадает в список.
local function step(world: any, thread: thread, ...: any)
	if status(thread) ~= "suspended" then
		return
	end
	local engine = world.engine
	local before = engine.current
	engine.current = world
	local ok, err = resume(thread, ...)
	engine.current = before
	if not ok then
		report(world, thread, err)
	end
end
Scheduler.step = step

function Scheduler.spawn(world: any, what: any, ...: any): thread
	local thread: thread = if type(what) == "thread" then what else create(what)
	step(world, thread, ...)
	return thread
end

-- Спящие потоки: двоичная куча по времени пробуждения, при равенстве — по порядку.
local function before(a: any, b: any): boolean
	return a.at < b.at or (a.at == b.at and a.order < b.order)
end
local function push(heap: { any }, item: any)
	table.insert(heap, item)
	local i = #heap
	while i > 1 do
		local p = i // 2
		if not before(heap[i], heap[p]) then
			break
		end
		heap[i], heap[p] = heap[p], heap[i]
		i = p
	end
end
local function pop(heap: { any }): any
	local top = heap[1]
	local last = table.remove(heap)
	local n = #heap
	if n > 0 then
		heap[1] = last
		local i = 1
		while true do
			local best, l, r = i, i * 2, i * 2 + 1
			if l <= n and before(heap[l], heap[best]) then
				best = l
			end
			if r <= n and before(heap[r], heap[best]) then
				best = r
			end
			if best == i then
				break
			end
			heap[i], heap[best] = heap[best], heap[i]
			i = best
		end
	end
	return top
end

local order = 0
function Scheduler.sleep(world: any, thread: thread, seconds: number, since: boolean, ...: any)
	order += 1
	local now = world.engine.t
	push(world.sleepers, { at = now + math.max(0, seconds), order = order, thread = thread, from = if since then now else nil, args = table.pack(...) })
end

-- Разбудить всех, чьё время пришло. Уснувшие заново проснутся не раньше следующего кадра.
function Scheduler.wake(world: any)
	local heap = world.sleepers
	local now, last = world.engine.t + 1e-9, order
	local again = {}
	while heap[1] and heap[1].at <= now do
		local s = pop(heap)
		if s.order > last then
			table.insert(again, s)
		elseif s.from then
			step(world, s.thread, world.engine.t - s.from)
		else
			step(world, s.thread, unpack(s.args, 1, s.args.n))
		end
		Scheduler.drain(world)
	end
	for _, s in again do
		push(heap, s)
	end
end

function Scheduler.defer(world: any, what: any, ...: any): thread
	local thread: thread = if type(what) == "thread" then what else create(what)
	table.insert(world.deferred, { thread = thread, args = table.pack(...) })
	return thread
end

-- Выполнить отложенное: task.defer и, в режиме Deferred, обработчики событий.
function Scheduler.drain(world: any)
	if world.draining then
		return
	end
	world.draining = true
	local rounds = 0
	while #world.deferred > 0 do
		rounds += 1
		if rounds > 80 then
			world.engine:fail(world, "Maximum event re-entrancy depth exceeded (80 rounds of deferred work in one resumption point)", "")
			world.deferred = {}
			break
		end
		local list = world.deferred
		world.deferred = {}
		for _, item in list do
			if item.conn == nil then
				step(world, item.thread, unpack(item.args, 1, item.args.n))
			elseif item.conn.alive or item.once then
				step(world, create(item.conn.fn), unpack(item.args, 1, item.args.n))
			end
		end
	end
	world.draining = false
end

------------------------------------------------------------------------ сигналы

local CONN: any = {}
Kind.register(CONN, "RBXScriptConnection")
local connMethods: any = {}
function connMethods.Disconnect(self: any)
	if self.alive then
		self.alive = false
		local s = self.signal
		s.world.connections -= 1
		local i = table.find(s.list, self)
		if i then
			-- копия, чтобы не сбить рассылку, которая идёт прямо сейчас
			local list = table.clone(s.list)
			table.remove(list, i)
			s.list = list
		end
	end
end
CONN.__index = function(self: any, key: any): any
	if key == "Connected" then
		return self.alive
	elseif connMethods[key] then
		return connMethods[key]
	end
	return error(`{tostring(key)} is not a valid member of RBXScriptConnection`, 2)
end

local SIGNAL: any = {}
Kind.register(SIGNAL, "RBXScriptSignal")
local signalMethods: any = {}

local function connect(self: any, fn: any, once: boolean): any
	if type(fn) ~= "function" then
		error("Attempt to connect failed: Passed value is not a function", 3)
	end
	local conn: any = { signal = self, alive = true, fn = fn, once = once }
	setmetatable(conn, CONN)
	local list = table.clone(self.list)
	table.insert(list, conn)
	self.list = list
	self.world.connections += 1
	local hook: any = self.onConnect
	if hook ~= false then
		(hook :: (any) -> ())(self)
	end
	return conn
end
function signalMethods.Connect(self: any, fn: any): any
	return connect(self, fn, false)
end
signalMethods.ConnectParallel = signalMethods.Connect
function signalMethods.Once(self: any, fn: any): any
	return connect(self, fn, true)
end
function signalMethods.Wait(self: any): ...any
	local thread = running()
	connect(self, function(...: any)
		step(self.world, thread, ...)
	end, true)
	return yield()
end
SIGNAL.__index = function(self: any, key: any): any
	if signalMethods[key] then
		return signalMethods[key]
	end
	return error(`{tostring(key)} is not a valid member of RBXScriptSignal {self.name}`, 2)
end
SIGNAL.__tostring = function(self: any)
	return "Signal " .. self.name
end

function Scheduler.signal(world: any, name: string): any
	return setmetatable({ world = world, list = {}, name = name, onConnect = false }, SIGNAL)
end

function Scheduler.fire(signal: any, ...: any)
	local list = signal.list
	if #list == 0 then
		return
	end
	local world = signal.world
	for _, conn in list do
		if conn.alive then
			if conn.once then
				connMethods.Disconnect(conn)
			end
			if world.deferredSignals then
				table.insert(world.deferred, { conn = conn, once = conn.once, args = table.pack(...) })
			else
				step(world, create(conn.fn), ...)
			end
		end
	end
end

function Scheduler.disconnectAll(signal: any)
	for _, conn in signal.list do
		connMethods.Disconnect(conn)
	end
end

----------------------------------------------------------------- библиотека task

function Scheduler.task(world: any): any
	local task: any = {}
	local function callable(what: any, name: string)
		if type(what) ~= "function" and type(what) ~= "thread" then
			error(`invalid argument #1 to '{name}' (function or thread expected, got {Kind.typeof(what)})`, 3)
		end
	end
	function task.wait(seconds: any): number
		if seconds ~= nil and type(seconds) ~= "number" then
			error("invalid argument #1 to 'wait' (number expected)", 2)
		end
		Scheduler.sleep(world, running(), seconds or 0, true)
		return yield()
	end
	function task.spawn(what: any, ...: any): thread
		callable(what, "spawn")
		return Scheduler.spawn(world, what, ...)
	end
	function task.defer(what: any, ...: any): thread
		callable(what, "defer")
		return Scheduler.defer(world, what, ...)
	end
	function task.delay(seconds: any, what: any, ...: any): thread
		callable(what, "delay")
		local thread: thread = if type(what) == "thread" then what else create(what)
		Scheduler.sleep(world, thread, seconds or 0, false, ...)
		return thread
	end
	function task.cancel(thread: any)
		if type(thread) ~= "thread" then
			error("invalid argument #1 to 'cancel' (thread expected)", 2)
		end
		local s = status(thread)
		if s == "running" or s == "normal" then
			error("cannot cancel thread", 2)
		end
		if s == "suspended" then
			coroutine.close(thread)
		end
	end
	task.synchronize = function() end
	task.desynchronize = function() end
	return table.freeze(task)
end

return Scheduler
