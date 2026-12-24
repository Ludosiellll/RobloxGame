--!strict
-- Дерево объектов Roblox. Какие есть свойства, методы и события — из api.luau:
-- неизвестное имя, чужой тип и запись в read-only дают ту же ошибку, что в игре.
-- Скрипт видит пустую таблицу-обёртку, всё настоящее лежит в поле _ (дальше — d).
local Api = require("./api") :: any
local Data = require("./Data") :: any
local Kind = require("./Kind")
local Scheduler = require("./Scheduler")

local Instances: any = {}

local setmetatable: any, getmetatable: any = setmetatable, getmetatable
local typeof: any = Kind.typeof
local signal, fire = Scheduler.signal, Scheduler.fire

-- Поведение классов. Файлы движка дописывают сюда функции: impl.methods.Part.X, impl.get, impl.set.
local impl: any = { methods = {}, get = {}, set = {}, enter = {}, leave = {} }
Instances.impl = impl
function Instances.class(name: string): (any, any, any)
	assert(Api.classes[name], name)
	for _, group in { "methods", "get", "set" } do
		impl[group][name] = impl[group][name] or {}
	end
	return impl.methods[name], impl.get[name], impl.set[name]
end

local META: any = {}
Kind.register(META, "Instance")
Instances.META = META

local function isInstance(v: any): boolean
	return getmetatable(v) == META
end
Instances.isInstance = isInstance

------------------------------------------------------------------ описания классов

-- Помечены в описании API как NotReplicated, но на деле доходят до клиентов (через скрытые поля).
local REPLICATED = { Part0 = true, Part1 = true, Enabled = true, Shape = true, Color = true, Size = true, CollisionGroup = true, MaterialVariant = true, Health = true, Text = true, WorldPivotData = true }
-- Свойства, которые движок выводит из других.
local DERIVED = { Position = true, Orientation = true, Rotation = true, BrickColor = true, WorldPosition = true, WorldCFrame = true }

local descs: { [string]: any } = {}
local function describe(name: string): any
	if descs[name] then
		return descs[name]
	end
	local raw = Api.classes[name]
	if not raw then
		if Api.others:find(" " .. name .. " ", 1, true) then
			error(`not implemented in mock: class {name} (add it to tools/gen_api.luau)`, 0)
		end
		return nil
	end
	local base: any = if Api.classes[raw.base] then describe(raw.base) else nil
	local desc: any = {
		name = name,
		base = base,
		create = raw.create,
		service = raw.service,
		isa = if base then table.clone(base.isa) else {},
		props = if base then table.clone(base.props) else {},
		methods = if base then table.clone(base.methods) else {},
		events = if base then table.clone(base.events) else {},
		callbacks = if base then table.clone(base.callbacks) else {},
		enter = if base then table.clone(base.enter) else {},
		leave = if base then table.clone(base.leave) else {},
	}
	desc.isa[name] = true
	local get, set, methods = impl.get[name] or {}, impl.set[name] or {}, impl.methods[name] or {}
	for prop, text in raw.props or {} do
		local want, flags = text:match("^(.-)|(.*)$")
		desc.props[prop] = {
			name = prop,
			type = want,
			readonly = flags:find("[rw]") ~= nil,
			secret = flags:find("s") ~= nil,
			hidden = flags:find("x") ~= nil,
			deprecated = flags:find("d") ~= nil,
			replicated = (not flags:find("n") or REPLICATED[prop] == true) and (not DERIVED[prop] or desc.isa.GuiObject == true), -- у экрана Position своё, а не из CFrame
			class = name,
			where = `{name}.{prop}`,
		}
	end
	-- у наследника может быть своё значение по умолчанию и своё поведение
	for prop, p in desc.props do
		local text = (raw.defaults or {})[prop]
		local own = p.class == name
		if own or text ~= nil or get[prop] or set[prop] then
			p = table.clone(p)
			desc.props[prop] = p
			if text ~= nil or own then
				p.known = text ~= nil
				p.default = Data.parse(p.type, text)
			end
			p.get = get[prop] or p.get
			p.set = set[prop] or p.set
		end
	end
	for method, text in raw.methods or {} do
		local want, flags = text:match("^(.-)|(.*)$")
		local params: { any } = {}
		for part in want:gmatch("[^,]+") do
			table.insert(params, { type = (part:gsub("%?$", "")), optional = part:sub(-1) == "?" or method == "WaitForChild" and #params == 1 })
		end
		desc.methods[method] = { name = method, params = params, class = name, secret = flags:find("s") ~= nil, deprecated = flags:find("d") ~= nil }
	end
	for method, m in desc.methods do
		if m.class == name or methods[method] then
			m = table.clone(m)
			desc.methods[method] = m
			m.fn = methods[method] or m.fn
			m.call = nil
		end
	end
	for event, flags in raw.events or {} do
		desc.events[event] = { secret = flags:find("s") ~= nil }
	end
	for callback in raw.callbacks or {} do
		desc.callbacks[callback] = true
	end
	if impl.enter[name] then
		table.insert(desc.enter, impl.enter[name])
	end
	if impl.leave[name] then
		table.insert(desc.leave, impl.leave[name])
	end
	descs[name] = desc
	return desc
end
Instances.describe = describe

-- Подходит ли значение под тип из описания. Возвращает само значение (число в строку, имя в Enum) или ошибку.
local function convert(want: string, value: any, where: string): any
	local got = typeof(value)
	if got == want then
		if want == "number" and value ~= value then
			error(`NaN written to {where}`, 0)
		elseif want == "Vector3" and (value.X ~= value.X or value.Y ~= value.Y or value.Z ~= value.Z) then
			error(`Vector3 with NaN written to {where}`, 0)
		elseif want == "CFrame" and (value.X ~= value.X or value.Y ~= value.Y or value.Z ~= value.Z or value.a ~= value.a) then
			error(`CFrame with NaN written to {where}`, 0)
		end
		return value
	end
	local first = want:sub(1, 1)
	if first == "#" then
		local enum = Data.Enum[want:sub(2)]
		if got == "EnumItem" and value.EnumType == enum then
			return value
		elseif got == "string" and enum.items[value] then
			return enum.items[value]
		end
		error(`Invalid value for enum {want:sub(2)} in {where} (got {got} {tostring(value)})`, 0)
	elseif first == "@" then
		if value == nil or (got == "Instance" and value._.desc.isa[want:sub(2)]) then
			return value
		end
		error(`{where}: {want:sub(2)} expected, got {if got == "Instance" then value._.desc.name else got}`, 0)
	elseif (want == "string" or want == "ContentId") and got == "number" then
		return tostring(value)
	elseif want == "ContentId" and got == "string" then
		return value
	elseif value == nil and (want == "PhysicalProperties" or want == "Content") then
		return nil
	end
	return error(`{where}: {want} expected, got {got}`, 0)
end
Instances.convert = convert

local PASS = { Variant = true, Tuple = true, Dictionary = true, Array = true, Map = true, Objects = true, Instances = true, Function = true, CoordinateFrame = true, any = true, SharedTable = true, Content = true, buffer = true }
local function checkArgs(desc: any, m: any, ...: any)
	local n = select("#", ...)
	for i, p in m.params do
		local value: any = nil
		if i <= n then
			value = select(i, ...)
		end
		if value == nil then
			if not p.optional and not PASS[p.type] and p.type:sub(1, 1) ~= "@" then
				error(`Argument {i} missing or nil in {desc.name}:{m.name}`, 0)
			end
		elseif p.type == "Function" then
			if type(value) ~= "function" then
				error(`Argument {i} of {desc.name}:{m.name}: function expected, got {typeof(value)}`, 0)
			end
		elseif p.type == "Array" or p.type == "Instances" or p.type == "Objects" or p.type == "Dictionary" then
			if typeof(value) ~= "table" then
				error(`Argument {i} of {desc.name}:{m.name}: table expected, got {typeof(value)}`, 0)
			end
		elseif not PASS[p.type] then
			convert(p.type, value, `argument {i} of {desc.name}:{m.name}`)
		end
	end
end

local function methodOf(desc: any, key: string): any
	local m = desc.methods[key]
	if not m then
		return nil
	end
	if not m.call then
		m.call = function(self: any, ...: any): ...any
			if not isInstance(self) then
				error(`Expected ':' not '.' calling member function {key}`, 2)
			end
			if m.secret then
				error(`{key} is not available to scripts: {desc.name}:{key} needs a higher permission`, 2)
			end
			if not m.fn then
				error(`not implemented in mock: {desc.name}.{key}`, 2)
			end
			local ok, err = pcall(checkArgs, desc, m, ...)
			if not ok then
				error(err, 2)
			end
			local d = self._
			if m.deprecated then
				d.world.engine:note("deprecated", `{desc.name}:{key}`)
			end
			return (m.fn :: any)(d, ...)
		end
	end
	return m.call
end

----------------------------------------------------------------------------- доступ

local function fullName(d: any): string
	local parts = {}
	local at = d
	while at and at.desc.name ~= "DataModel" do
		table.insert(parts, 1, at.name)
		at = at.parent
	end
	return table.concat(parts, ".")
end
Instances.fullName = fullName

local function childNamed(d: any, name: string): any
	for _, c in d.children do
		if c.name == name then
			return c
		end
	end
	return nil
end

local function signalOf(d: any, name: string): any
	local s = d.signals[name]
	if not s then
		s = signal(d.world, `{d.desc.name}.{name}`)
		d.signals[name] = s
		local hook = Instances.onSignal[name]
		if hook then
			s.onConnect = function()
				(hook :: any)(d, s)
			end
		end
	end
	return s
end
Instances.onSignal = {} :: any
Instances.signalOf = signalOf

-- Послать событие, если его кто-нибудь слушает.
local function emit(d: any, name: string, ...: any)
	local s = d.signals[name]
	if s then
		fire(s, ...)
	end
end
Instances.emit = emit

local function read(d: any, p: any): any
	if p.get then
		return (p.get :: any)(d)
	end
	local v = d.props[p.name]
	if v ~= nil then
		return v
	elseif d.unset and d.unset[p.name] then
		return nil
	end
	if p.readonly and not p.known and p.type:sub(1, 1) ~= "@" then
		error(`not implemented in mock: {p.class}.{p.name}`, 3)
	end
	return p.default
end

META.__index = function(self: any, key: any): any
	local d = self._
	local desc = d.desc
	local p = desc.props[key]
	if p then
		if p.hidden then
			error(`{key} is not a valid member of {desc.name} "{fullName(d)}" (not scriptable)`, 2)
		elseif p.secret then
			error(`The current thread cannot read '{key}' of {desc.name} (lacking capability)`, 2)
		end
		if p.deprecated then
			d.world.engine:note("deprecated", `{desc.name}.{key}`)
		end
		local v = read(d, p)
		if v ~= nil and type(v) == "table" and rawget(v, "desc") then
			return v.proxy
		end
		return v
	end
	local call = methodOf(desc, key)
	if call then
		return call
	end
	local e = desc.events[key]
	if e then
		if e.secret then
			error(`{desc.name}.{key} is not available to scripts`, 2)
		end
		return signalOf(d, key)
	end
	if desc.callbacks[key] then
		error(`{key} is a callback member of {desc.name}; you can only set the callback value, get is not available`, 2)
	end
	local c = childNamed(d, key)
	if c then
		return c.proxy
	end
	return error(`{tostring(key)} is not a valid member of {desc.name} "{fullName(d)}"`, 2)
end

local VALUES: { [string]: boolean } = {}
for _, name in { "BoolValue", "BrickColorValue", "CFrameValue", "Color3Value", "IntValue", "NumberValue", "ObjectValue", "RayValue", "StringValue", "Vector3Value" } do
	VALUES[name] = true
end

-- Свойство изменилось: сообщить слушателям и сети.
local function changed(d: any, name: string)
	if next(d.signals) == nil then
		return
	end
	local s = d.signals["prop:" .. name]
	if s then
		fire(s)
	end
	local all = d.signals.Changed
	if all then
		-- у IntValue и прочих ValueBase приходит новое значение, а не имя свойства
		if VALUES[d.desc.name] then
			if name == "Value" then
				fire(all, d.props.Value)
			end
		else
			fire(all, name)
		end
	end
end
Instances.changed = changed

-- Записать свойство изнутри движка: без проверки прав, но с событиями и отправкой клиентам.
local function write(d: any, name: string, value: any)
	local p = d.desc.props[name]
	if isInstance(value) then
		value = value._
	end
	if p.set then
		if (p.set :: any)(d, value) == false then
			return
		end
	else
		if d.props[name] == value and value ~= nil then
			return
		end
		d.props[name] = value
		if value == nil then
			d.unset = d.unset or {}
			d.unset[name] = true
		elseif d.unset then
			d.unset[name] = nil
		end
	end
	if p.replicated and d.shared then
		d.world.engine.network:property(d, name)
	end
	changed(d, name)
end
Instances.write = write

META.__newindex = function(self: any, key: any, value: any)
	local d = self._
	local desc = d.desc
	local p = desc.props[key]
	if not p then
		if desc.callbacks[key] then
			if value ~= nil and type(value) ~= "function" then
				error(`{desc.name}.{key}: function expected`, 2)
			end
			d.callbacks[key] = value
			return
		elseif desc.methods[key] or desc.events[key] then
			error(`{key} is not a property of {desc.name} and cannot be assigned to`, 2)
		end
		error(`{tostring(key)} is not a valid member of {desc.name} "{fullName(d)}"`, 2)
	end
	if p.hidden then
		error(`{key} is not a valid member of {desc.name} "{fullName(d)}" (not scriptable)`, 2)
	elseif p.readonly then
		error(`Unable to assign property {key} of {desc.name}. Property is read only or protected`, 2)
	end
	if p.deprecated then
		d.world.engine:note("deprecated", `{desc.name}.{key}`)
	end
	local ok, result = pcall(convert, p.type, value, p.where)
	if not ok then
		error(`Unable to assign property {key}. {result}`, 2)
	end
	local fine, err = pcall(write, d, key, result)
	if not fine then
		error(err, 2)
	end
end
META.__tostring = function(self: any)
	return self._.name
end
META.__eq = function(a: any, b: any)
	return rawequal(a, b)
end
META.__iter = function()
	error("attempt to iterate over an Instance value", 2)
end
META.__len = function()
	error("attempt to get length of an Instance value", 2)
end
META.__call = function()
	error("attempt to call an Instance value", 2)
end
META.__lt = function()
	error("attempt to compare Instance", 2)
end
META.__concat = function()
	error("attempt to concatenate Instance with string", 2)
end

--------------------------------------------------------------------- создание, дерево

local nextId = 0
function Instances.make(world: any, class: string): any
	local desc = describe(class)
	if not desc then
		error(`Unable to create an Instance of type "{class}"`, 0)
	end
	nextId += 1
	local d: any = {
		id = nextId,
		world = world,
		desc = desc,
		name = (Api.classes[class].defaults or {}).Name or class,
		parent = nil,
		children = {},
		props = {},
		signals = {},
		callbacks = {},
		attrs = nil,
		tags = nil,
		live = false, -- стоит ли в дереве игры
		shared = false, -- копируется ли клиентам
		dead = false,
	}
	d.proxy = setmetatable({ _ = d }, META)
	return d
end

local function eachBelow(d: any, fn: (any) -> ())
	fn(d)
	for _, c in d.children do
		eachBelow(c, fn)
	end
end
Instances.eachBelow = eachBelow

local function ancestorsListen(d: any, name: string): boolean
	local at = d
	while at do
		if at.signals[name] then
			return true
		end
		at = at.parent
	end
	return false
end

local function enter(d: any)
	d.live = true
	d.world.count += 1
	for _, fn in d.desc.enter do
		fn(d)
	end
end
local function leave(d: any)
	d.live = false
	d.world.count -= 1
	for _, fn in d.desc.leave do
		fn(d)
	end
end

function Instances.setParent(d: any, parent: any)
	if d.parent == parent then
		return
	end
	if d.locked then
		error(`The Parent property of {d.name} is locked, current parent: {if d.parent then d.parent.name else "NULL"}, new parent {if parent then parent.name else "NULL"}`, 0)
	end
	local at = parent
	while at do
		if at == d then
			error(`Attempt to set parent of {fullName(d)} to {fullName(parent)} would result in circular reference`, 0)
		end
		at = at.parent
	end
	local old = d.parent
	local wasShared = d.shared
	if old then
		if ancestorsListen(old, "DescendantRemoving") then
			eachBelow(d, function(x: any)
				local up = old
				while up do
					emit(up, "DescendantRemoving", x.proxy)
					up = up.parent
				end
			end)
		end
		local i = table.find(old.children, d)
		if i then
			table.remove(old.children, i)
		end
	end
	d.parent = parent
	if parent then
		table.insert(parent.children, d)
	end
	local live = parent ~= nil and parent.live
	if d.live and not live then
		eachBelow(d, leave)
	elseif live and not d.live then
		eachBelow(d, enter)
	elseif live then
		-- переезд внутри игры: для физики важно, в Workspace ли деталь
		for _, key in { "leave", "enter" } do
			eachBelow(d, function(x: any)
				for _, hook in x.desc[key] :: { any } do
					(hook :: any)(x)
				end
			end)
		end
	end
	local shared = parent ~= nil and parent.shared and d.world.isServer
	if shared ~= wasShared then
		eachBelow(d, function(x: any)
			x.shared = shared
		end)
	end
	if d.world.isServer and (wasShared or shared) then
		d.world.engine.network:moved(d, wasShared, shared)
	end
	if old then
		emit(old, "ChildRemoved", d.proxy)
	end
	if parent then
		emit(parent, "ChildAdded", d.proxy)
		if ancestorsListen(parent, "DescendantAdded") then
			eachBelow(d, function(x: any)
				local up = parent
				while up do
					emit(up, "DescendantAdded", x.proxy)
					up = up.parent
				end
			end)
		end
	end
	eachBelow(d, function(x: any)
		emit(x, "AncestryChanged", d.proxy, if parent then parent.proxy else nil)
	end)
	changed(d, "Parent")
end

function Instances.destroy(d: any)
	if d.dead then
		return
	end
	emit(d, "Destroying")
	d.dead = true
	Instances.setParent(d, nil)
	d.locked = true
	for _, c in table.clone(d.children) do
		Instances.destroy(c)
	end
	for _, s in d.signals do
		Scheduler.disconnectAll(s)
	end
end

function Instances.isBelow(d: any, top: any): boolean
	local at = d.parent
	while at do
		if at == top then
			return true
		end
		at = at.parent
	end
	return false
end

-------------------------------------------------------------- общие для всех классов

local M, G, S = Instances.class("Instance")
local OM, OG = Instances.class("Object")

OG.ClassName = function(d: any)
	return d.desc.name
end
G.Name = function(d: any)
	return d.name
end
S.Name = function(d: any, v: any): any
	if d.name == v then
		return false
	end
	d.name = v
	return nil
end
G.Parent = function(d: any)
	return d.parent
end
S.Parent = function(d: any, v: any)
	Instances.setParent(d, v)
	return false
end
OM.IsA = function(d: any, name: any): boolean
	return d.desc.isa[name] == true
end
OM.GetPropertyChangedSignal = function(d: any, name: any): any
	local p = d.desc.props[name]
	if not p then
		error(`{name} is not a valid property name of {d.desc.name}`, 3)
	end
	return signalOf(d, "prop:" .. name)
end

function Instances.find(d: any, name: any, recursive: any): any
	for _, c in d.children do
		if c.name == name then
			return c
		end
	end
	if recursive then
		for _, c in d.children do
			local hit = Instances.find(c, name, true)
			if hit then
				return hit
			end
		end
	end
	return nil
end
function Instances.findClass(d: any, class: string): any
	for _, c in d.children do
		if c.desc.isa[class] then
			return c
		end
	end
	return nil
end
local function proxyOf(d: any): any
	return if d then d.proxy else nil
end
M.FindFirstChild = function(d: any, name: any, recursive: any): any
	return proxyOf(Instances.find(d, name, recursive))
end
M.FindFirstChildOfClass = function(d: any, class: any): any
	for _, c in d.children do
		if c.desc.name == class then
			return c.proxy
		end
	end
	return nil
end
local function findIsA(d: any, class: string, recursive: any): any
	for _, c in d.children do
		if c.desc.isa[class] then
			return c
		end
		local hit = if recursive then findIsA(c, class, true) else nil
		if hit then
			return hit
		end
	end
	return nil
end
M.FindFirstChildWhichIsA = function(d: any, class: any, recursive: any): any
	return proxyOf(findIsA(d, class, recursive))
end
M.FindFirstDescendant = function(d: any, name: any): any
	return proxyOf(Instances.find(d, name, true))
end
local function ancestor(test: any): any
	return function(d: any, what: any): any
		local at = d.parent
		while at do
			if test(at, what) then
				return at.proxy
			end
			at = at.parent
		end
		return nil
	end
end
M.FindFirstAncestor = ancestor(function(at: any, name: any)
	return at.name == name
end)
M.FindFirstAncestorOfClass = ancestor(function(at: any, class: any)
	return at.desc.name == class
end)
M.FindFirstAncestorWhichIsA = ancestor(function(at: any, class: any)
	return at.desc.isa[class] == true
end)
M.GetChildren = function(d: any): any
	local out = table.create(#d.children)
	for i, c in d.children do
		out[i] = c.proxy
	end
	return out
end
M.GetDescendants = function(d: any): any
	local out = {}
	for _, c in d.children do
		eachBelow(c, function(x: any)
			table.insert(out, x.proxy)
		end)
	end
	return out
end
M.IsDescendantOf = function(d: any, top: any): boolean
	return top ~= nil and Instances.isBelow(d, top._)
end
M.IsAncestorOf = function(d: any, other: any): boolean
	return other ~= nil and Instances.isBelow(other._, d)
end
M.GetFullName = fullName
M.Destroy = function(d: any)
	if d.desc.service or d.desc.name == "Player" and not d.world.isServer then
		error(`Cannot destroy {d.name}`, 3)
	end
	Instances.destroy(d)
end
M.ClearAllChildren = function(d: any)
	for _, c in table.clone(d.children) do
		Instances.destroy(c)
	end
end
M.WaitForChild = function(d: any, name: any, timeout: any): any
	local found = childNamed(d, name)
	if found then
		return found.proxy
	end
	local world = d.world
	local thread = coroutine.running()
	local done = false
	local conns: { any } = {}
	local function finish(result: any)
		if done then
			return
		end
		done = true
		for _, c in conns do
			c:Disconnect()
		end
		Scheduler.step(world, thread, result)
	end
	local function look()
		local hit = childNamed(d, name)
		if hit then
			finish(hit.proxy)
		end
	end
	conns[1] = signalOf(d, "ChildAdded"):Connect(function(c: any)
		conns[#conns + 1] = c:GetPropertyChangedSignal("Name"):Connect(look)
		look()
	end)
	Scheduler.sleep(world, coroutine.create(function()
		if done then
			return
		end
		if timeout then
			finish(nil)
		else
			world.engine:warn(world, `Infinite yield possible on '{fullName(d)}:WaitForChild("{name}")'`)
		end
	end), timeout or 5, false)
	return coroutine.yield()
end

local function cloneTree(d: any, map: any): any
	if d.props.Archivable == false then
		return nil
	end
	local c = Instances.make(d.world, d.desc.name)
	map[d] = c
	c.name = d.name
	c.props = table.clone(d.props)
	c.unset = if d.unset then table.clone(d.unset) else nil
	c.attrs = if d.attrs then table.clone(d.attrs) else nil
	c.tags = if d.tags then table.clone(d.tags) else nil
	c.source = d.source
	if d.desc.isa.BasePart then
		c.cf = d.proxy.CFrame
	end
	for _, child in d.children do
		local copy = cloneTree(child, map)
		if copy then
			copy.parent = c
			table.insert(c.children, copy)
		end
	end
	return c
end
function Instances.clone(d: any): any
	local map: any = {}
	local c = cloneTree(d, map)
	for old, new in map do
		for name, value in old.props do
			if type(value) == "table" and map[value] then
				new.props[name] = map[value]
			end
		end
	end
	return c
end
M.Clone = function(d: any): any
	return proxyOf(Instances.clone(d))
end

local ATTRIBUTES = { string = true, boolean = true, number = true, UDim = true, UDim2 = true, BrickColor = true, Color3 = true, Vector2 = true, Vector3 = true, CFrame = true, NumberSequence = true, ColorSequence = true, NumberRange = true, Rect = true, Font = true, EnumItem = true }
function Instances.setAttribute(d: any, name: string, value: any)
	d.attrs = d.attrs or {}
	if d.attrs[name] == value then
		return
	end
	d.attrs[name] = value
	if d.shared then
		d.world.engine.network:attribute(d, name)
	end
	local s = d.signals["attr:" .. name]
	if s then
		fire(s)
	end
	emit(d, "AttributeChanged", name)
end
M.SetAttribute = function(d: any, name: any, value: any)
	if value ~= nil and not ATTRIBUTES[typeof(value)] then
		error(`{typeof(value)} is not a supported attribute type`, 3)
	elseif not name:match("^[%w_%.%-/]+$") or #name > 100 then
		error(`SetAttribute: bad attribute name "{name}"`, 3)
	end
	Instances.setAttribute(d, name, value)
end
M.GetAttribute = function(d: any, name: any): any
	return if d.attrs then d.attrs[name] else nil
end
M.GetAttributes = function(d: any): any
	return if d.attrs then table.clone(d.attrs) else {}
end
M.GetAttributeChangedSignal = function(d: any, name: any): any
	return signalOf(d, "attr:" .. name)
end

function Instances.setTag(d: any, tag: string, on: boolean)
	d.tags = d.tags or {}
	if (d.tags[tag] == true) == on then
		return
	end
	d.tags[tag] = if on then true else nil
	if d.shared then
		d.world.engine.network:tag(d, tag)
	end
	local s = d.world.tagSignals[(if on then "+" else "-") .. tag]
	if s and d.live then
		fire(s, d.proxy)
	end
end
M.AddTag = function(d: any, tag: any)
	Instances.setTag(d, tag, true)
end
M.RemoveTag = function(d: any, tag: any)
	Instances.setTag(d, tag, false)
end
M.HasTag = function(d: any, tag: any): boolean
	return d.tags ~= nil and d.tags[tag] == true
end
M.GetTags = function(d: any): any
	local out = {}
	for tag in d.tags or {} do
		table.insert(out, tag)
	end
	return out
end
G.Archivable = function(d: any)
	return d.props.Archivable ~= false
end
S.Archivable = function(d: any, v: any): any
	d.props.Archivable = v
	return nil
end
impl.enter.Instance = function(d: any)
	for tag in d.tags or {} do
		local s = d.world.tagSignals["+" .. tag]
		if s then
			fire(s, d.proxy)
		end
	end
end
impl.leave.Instance = function(d: any)
	for tag in d.tags or {} do
		local s = d.world.tagSignals["-" .. tag]
		if s then
			fire(s, d.proxy)
		end
	end
end

return Instances
