--!strict
-- Общее для проверок картинки: настоящий клиент без сервера, целая игра с заходом в руках у проверки, счёт созданных тел.
local Engine = require("./engine/Engine") :: any

local fs = (require)("@lune/fs") :: any
local ROOT = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tests/StageKit%.?l?u?a?u?$", "")
local Instances, Data = Engine.Instances, Engine.Data

local StageKit = {}

local function sources(path: string, into: { [string]: string }): { [string]: string }
	for _, name in fs.readDir(ROOT .. path) do
		local inner = `{path}/{name}`
		if fs.isDir(ROOT .. inner) then
			sources(inner, into)
		elseif name:sub(-5) == ".luau" then
			into[inner] = fs.readFile(ROOT .. inner)
		end
	end
	return into
end

-- Скрипт клиента рядом с настоящими модулями, без сервера.
function StageKit.alone(body: string)
	local files = sources("src", {})
	files["src/client/Main.client.luau"] = [[
		local function near(a: number, b: number, eps: number, text: string)
			if math.abs(a - b) > eps then error(`{text}: {a}, ждали {b} ± {eps}`, 2) end
		end
	]] .. body .. '\nprint("ГОТОВО")'
	files["src/server/Main.server.luau"] = "return"
	local e = Engine.new({ files = files })
	e:start()
	e:join({ name = "A" })
	e:run(1)
	for _, x in e.errors do
		error(x.message, 2)
	end
	assert(e.log[#e.log] and e.log[#e.log].text == "ГОТОВО", "сценарий не дошёл до конца")
end

-- Настоящая игра, но заход у проверки в руках: людей можно ставить куда угодно, а вещи и моржа — трогать прямо.
function StageKit.stage(o: any): any
	local files: { [string]: string }? = nil
	if o.models or o.before then
		files = sources("src", { ["src/server/Models.server.luau"] = o.models or "return" })
		-- before выполняется раньше самой игры: дом из файла уже должен лежать в Workspace
		for name, source in o.clips or {} do
			(files :: any)[`src/shared/{name}.luau`] = source
		end
		local main = "src/server/Main.server.luau"
		files[main] = `do {o.before or ""} end ` .. files[main]
	end
	local e = Engine.new({ seed = o.seed or 5, fps = o.fps or 30, files = files, staleSeatPart = o.staleSeatPart, published = o.saves ~= nil, soundsFail = o.soundsFail })
	if o.saves then
		e.stores["RobTheMonster_v1/global"] = o.saves
	end
	e:start()
	local function module(path: string): any
		local d = e.server:resolve("@game/" .. path)
		return e.server.modules[d].value
	end
	local Run, Characters = module("ReplicatedStorage/Shared/core/Run"), module("ServerScriptService/Server/Characters")
	local s: any = { e = e }
	local new = Run.new
	Run.new = function(options: any): any
		s.run = new(options)
		return s.run
	end
	Characters.watch = function() end -- перенос человека проверкой не жульничество
	s.clients, s.known = {}, {}
	for i = 1, if o.ids then #o.ids else o.players or 1 do
		local client = e:join({ name = `P{i}`, touch = o.touch, viewport = o.viewport, id = if o.ids then o.ids[i] else nil })
		-- что клиент знает о заходе: раздел целиком, false — раздела больше нет
		local known: any = {}
		s.clients[i], s.known[i] = client, known
		client.onRemote = function(name: string, changes: any)
			for section, value in if name == "State" then changes else {} do
				known[section] = if value == false then nil else value
			end
		end
	end
	function s.till(what: string, limit: number, fn: () -> any)
		if not e:run(limit, function()
			return if fn() then true else nil
		end) then
			s.clean()
			error(`за {limit} с не случилось: {what} (часть {s.run and s.run.w.phase}, морж {s.run and s.run.w.host.act})`, 2)
		end
	end
	function s.put(i: number, x: number, y: number, z: number)
		s.clients[i]:character().proxy.CFrame = Data.CFrame.new(x, y + 3, z)
		e:run(0.4)
	end
	function s.press(i: number, action: string, arg: any?): boolean
		return s.run:press(e:serverTime(), s.clients[i].player.props.UserId, action, arg)
	end
	-- Только ошибки и части того, кто на экране первый
	function s.folder(name: string?): any
		local view = Instances.find(s.clients[1].world.services.Workspace, "View", false)
		return if name then Instances.find(view, name, false) else view
	end
	function s.clean()
		for _, x in e.errors do
			error(`{x.world}: {x.message}`, 2)
		end
		for _, line in e.log do
			if line.kind == "warn" and line.world ~= "server" then
				error(`{line.world}: {line.text}`, 2)
			end
		end
	end
	s.till("начало", 20, function()
		return s.run
	end)
	s.clean()
	return s
end

-- Сколько тел создал клиент, пока шла fn. Спрятанное просто вынуто из дерева, поэтому считаем не дерево, а создание.
local SOLID: { [string]: boolean } = { Part = true, WedgePart = true, Model = true, SpecialMesh = true, Highlight = true, Sound = true, Beam = true, PointLight = true }
function StageKit.made(world: any, fn: () -> ()): number
	local make, n = Instances.make, 0
	Instances.make = function(where: any, class: string): any
		if where == world and SOLID[class] then
			n += 1
		end
		return make(where, class)
	end
	local ok, err = pcall(fn)
	Instances.make = make
	if not ok then
		error(err, 0)
	end
	return n
end

return StageKit
