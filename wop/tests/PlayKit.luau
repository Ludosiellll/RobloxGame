--!strict
-- Помощники для проверок на поддельном движке. Две части:
--   сервер без экрана: k.server(o) → e, k.enter(e, {id}) → c, k.act(c, "buy", …), c.me, k.told(c, "reward"), k.saved(e, id);
--   с настоящим экраном: Stage.new(o), k.press, k.has, k.wait.
local fs = require("@lune/fs") :: any
local Stage = require("./Stage") :: any

local Instances, Scheduler = Stage.Engine.Instances, Stage.Engine.Scheduler
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/PlayKit%.?l?u?a?u?$", ""))

---------------------------------------------------------- службы, которых нет в поддельном движке

-- Упорядоченное хранилище. options.sortedFails — не отвечает.
Instances.class("DataStoreService").GetOrderedDataStore = function(d: any, name: any): any
	local e = d.world.engine
	if not e.options.published then
		error("You must publish this place to the web to access DataStore.", 0)
	end
	e.sorted = e.sorted or {}
	e.sorted[name] = e.sorted[name] or {}
	local store = Instances.make(d.world, "OrderedDataStore")
	store.data = e.sorted[name]
	return store.proxy
end
local Sorted = Instances.class("OrderedDataStore")
local function request(d: any)
	Scheduler.sleep(d.world, coroutine.running(), 0.2, false)
	coroutine.yield()
	if d.world.engine.options.sortedFails then
		error("502: API Services rejected request with error", 0)
	end
end
Sorted.IncrementAsync = function(d: any, key: any, by: any): any
	request(d)
	d.data[key] = (d.data[key] or 0) + (by or 1)
	return d.data[key]
end
Sorted.SetAsync = function(d: any, key: any, value: any)
	assert(type(value) == "number" and value == math.floor(value), "ordered data store: integers only")
	request(d)
	d.data[key] = value
end
Sorted.GetSortedAsync = function(d: any, up: any, size: any): any
	assert(size <= 100)
	request(d)
	local list: { any } = {}
	for k, v in d.data do
		table.insert(list, { key = k, value = v })
	end
	table.sort(list, function(a: any, b: any): boolean
		return if up then a.value < b.value else a.value > b.value
	end)
	return {
		GetCurrentPage = function()
			return table.move(list, 1, math.min(#list, size), 1, {})
		end,
	}
end

-- Цены: options.prices = { [номер] = { PriceInRobux, IsForSale } }; без них служба падает.
local Market = Instances.class("MarketplaceService")
for _, name in { "GetProductInfoAsync", "GetSubscriptionProductInfoAsync" } do
	Market[name] = function(d: any, id: any): any
		return (d.world.engine.options.prices or {})[id] or error("HTTP 400", 0)
	end
end
-- options.marketFails — Roblox не говорит, что куплено
for _, name in { "UserOwnsGamePassAsync", "GetUserSubscriptionStatusAsync" } do
	local real = Market[name]
	Market[name] = function(d: any, ...: any): any
		if d.world.engine.options.marketFails then
			error("HTTP 500", 0)
		end
		return real(d, ...)
	end
end
-- options.forbidden = ключ: одна запись отвечает 403
local Data = Instances.class("GlobalDataStore")
local update = Data.UpdateAsync
Data.UpdateAsync = function(d: any, key: any, fn: any): any
	if d.world.engine.options.forbidden == key then
		error("502: API Services rejected request with error. HTTP 403 (Forbidden)", 0)
	end
	return update(d, key, fn)
end
-- options.policy = false — не отвечает, иначе таблица
Instances.class("PolicyService").GetPolicyInfoForPlayerAsync = function(d: any): any
	local v = d.world.engine.options.policy
	if v == false then
		error("HTTP 500", 0)
	end
	return v or { ArePaidRandomItemsRestricted = false }
end
-- Аналитика складывается в engine.analytics
local Analytics = Instances.class("AnalyticsService")
for _, name in { "LogOnboardingFunnelStepEvent", "LogEconomyEvent", "LogCustomEvent" } do
	Analytics[name] = function(d: any, ...: any)
		local e = d.world.engine
		e.analytics = e.analytics or {}
		table.insert(e.analytics, { name, select(2, ...) })
	end
end

----------------------------------------------------------------------------------- набор

local MINE = { "Actions", "Ads", "Avatar", "Badges", "Base", "Board", "Chores", "Codes", "Daily", "Dream", "Filter", "Friends", "Goals", "Inbox", "Invites", "Log", "Main.server", "Marks", "Mold", "Offers", "Poster", "Push", "Rooms", "Seasons", "Seat", "Shop", "Store", "Train", "Weekly", "Words" }

return function(t: any): any
	local k: any = {}
	function k.clean(e: any)
		t.eq(Stage.errors(e), "")
		for text in e.notes.warning or {} do -- Main ловит ошибки модулей и пишет их предупреждением
			error(text, 2)
		end
		for _, x in e.log do
			if x.kind == "warn" or x.kind == "warning" then
				error(x.text, 2)
			end
		end
	end

	-- Только сервер: модули части «игрок» и те, что названы в o.with; без экрана. o.patch — как в Stage.
	function k.server(o: any?): any
		local options = table.clone(o or {})
		if options.published == nil then
			options.published = true
		end
		local patch: any = {}
		local function none(): any
			return nil
		end
		local function drop(dir: string, keep: (string) -> boolean)
			for _, name in fs.readDir(root .. dir) do
				local path = `{dir}/{name}`
				if fs.isDir(root .. path) then
					drop(path, keep)
				elseif not keep((name:gsub("%.luau$", ""))) then
					patch[path] = none
				end
			end
		end
		drop("src/client", function()
			return false
		end)
		drop("src/server", function(name)
			return table.find(MINE, name) ~= nil or table.find(options.with or {}, name) ~= nil
		end)
		patch["src/client/Main.client.luau"] = function()
			return "return nil"
		end
		for path, fn in options.patch or {} do
			patch[path] = fn
		end
		options.patch = patch
		return Stage.new(options)
	end

	-- Вошёл игрок; c.me — последнее состояние, c.tells и c.worlds — письма. o.wait = false — не ждать загрузки.
	function k.enter(e: any, o: any): any
		local c = e:join(o)
		c.tells, c.worlds = {}, {}
		local listening = false
		local function listen(): boolean
			if not listening and c.world.started then
				local net = c.world:service("ReplicatedStorage").proxy:FindFirstChild("Net")
				if net and net:FindFirstChild("Tell") then
					listening = true
					Scheduler.spawn(c.world, function()
						net.Me.OnClientEvent:Connect(function(me: any)
							c.me = me
						end)
						net.Tell.OnClientEvent:Connect(function(...: any)
							table.insert(c.tells, { ... })
						end)
						net.World.OnClientEvent:Connect(function(...: any)
							table.insert(c.worlds, { ... })
						end)
					end)
				end
			end
			return listening
		end
		e:run(5, listen)
		t.truthy(listening, "каналы не появились")
		if o.wait ~= false then
			t.truthy(e:run(o.wait or 30, function()
				return c.me ~= nil
			end), "Me не пришёл: " .. Stage.errors(e))
		end
		return c
	end

	-- Просьба клиента: send — без ожидания, act — и полсекунды на ответ, burst — n раз за один кадр
	function k.send(c: any, ...: any)
		local args = table.pack(...)
		Scheduler.spawn(c.world, function()
			c.world:service("ReplicatedStorage").proxy.Net.Do:FireServer(table.unpack(args, 1, args.n))
		end)
	end
	function k.act(c: any, ...: any)
		k.send(c, ...)
		c.engine:run(0.4)
	end
	function k.burst(c: any, n: number, ...: any)
		for _ = 1, n do
			k.send(c, ...)
		end
		c.engine:run(0.4)
	end
	-- последнее письмо Tell этого вида (для reward можно назвать kind)
	function k.told(c: any, kind: string, what: string?): any
		for i = #c.tells, 1, -1 do
			local x = c.tells[i]
			if x[1] == kind and (not what or x[2].kind == what or x[2] == what) then
				return x[2], x[3]
			end
		end
		return nil
	end

	local function store(e: any): any
		return e.stores["WarOfPrompts_v1/global"] or {}
	end
	function k.saved(e: any, id: number): any
		local row = store(e)[`p{id}`]
		return row and row.data
	end
	function k.row(e: any, id: number): any
		return store(e)[`p{id}`]
	end
	-- положить готовое сохранение до входа
	function k.put(e: any, id: number, data: any, lock: string?)
		e.stores["WarOfPrompts_v1/global"] = store(e)
		store(e)[`p{id}`] = { at = e:serverTime(), lock = lock, data = data }
	end

	-- Вызвать серверный модуль: k.on(e, function(need) need("Goals").fought(…) end)
	function k.on(e: any, fn: (need: (string) -> any) -> ()): any
		local out
		Scheduler.spawn(e.server, function()
			out = fn(function(name: string): any
				local folder = e.server:service("ServerScriptService").proxy.Server
				return e.server:require(folder[name], nil)
			end)
		end)
		Scheduler.drain(e.server)
		return out
	end
	function k.player(e: any, id: number): any
		return e.server:service("Players").proxy:GetPlayerByUserId(id)
	end

	---------------------------------------------------------------- с настоящим экраном
	function k.texts(c: any): string
		local out = {}
		for _, d in c:find(function(d: any)
			return d.desc.isa.TextLabel or d.desc.isa.TextButton
		end) do
			table.insert(out, d.props.Text or "")
		end
		return table.concat(out, "|")
	end
	function k.has(c: any, text: string)
		t.truthy(k.texts(c):find(text, 1, true), `нет «{text}» на экране: {k.texts(c)}`)
	end
	function k.press(c: any, name: string)
		local b = Stage.button(c, name)
		t.truthy(b, `нет кнопки {name}: {k.texts(c)}`)
		c:click(b)
	end
	function k.wait(e: any, c: any, name: string, seconds: number)
		t.truthy(e:run(seconds, function()
			return Stage.button(c, name) ~= nil
		end), `не дождались {name}: {k.texts(c)}`)
	end
	return k
end
