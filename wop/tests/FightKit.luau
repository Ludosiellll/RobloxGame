--!strict
-- Помощники боёв и Двора: сервер со всеми модулями, время круга, игрок-робот, который пишет промпты и жмёт кнопки.
local Kit = require("./PlayKit") :: any
local N = require("../src/shared/data/Numbers") :: any
local Stage = require("./Stage") :: any
local Engine = Stage.Engine
local Scheduler = Engine.Scheduler
local EPOCH = 1766479680 -- начало круга

-- options.links: LaunchData, options.bags: TeleportData, options.referred: кто позвал — по UserId
Engine.Instances.class("Player").GetJoinData = function(d: any): any
	local o = d.world.engine.options
	return { LaunchData = (o.links or {})[d.props.UserId], TeleportData = (o.bags or {})[d.props.UserId], ReferredByPlayerId = (o.referred or {})[d.props.UserId] }
end
-- options.friends: { ["1-2"] = true }, меньший номер первым
Engine.Instances.class("Player").IsFriendsWithAsync = function(d: any, id: number): boolean
	local me = d.props.UserId
	return (d.world.engine.options.friends or {})[`{math.min(me, id)}-{math.max(me, id)}`] == true
end
-- options.avatars: UserId → { свойства HumanoidDescription, цвета строками, has = { "Hair", … } }; нет в списке — Roblox отвечает ошибкой. options.avatarWait — секунд до ответа
local worn: { [any]: { string } } = setmetatable({}, { __mode = "k" }) :: any
Engine.Instances.class("Players").GetHumanoidDescriptionFromUserIdAsync = function(d: any, id: number): any
	local o = d.world.engine.options
	d.world.engine.avatarAsked = (d.world.engine.avatarAsked or 0) + 1
	Scheduler.sleep(d.world, coroutine.running(), o.avatarWait or 0.2, false)
	coroutine.yield()
	local a = (o.avatars or {})[id] or error("HTTP 429 (Too Many Requests)", 0)
	local made = Engine.Instances.make(d.world, "HumanoidDescription")
	for key, v in a do
		if key ~= "has" then
			made.proxy[key] = if type(v) == "string" and v:sub(1, 1) == "#" then d.world.globals.Color3.fromHex(v) else v
		end
	end
	worn[made] = a.has or {}
	return made.proxy
end
Engine.Instances.class("HumanoidDescription").GetAccessories = function(d: any, _rigid: boolean): any
	local list = {}
	for i, name in worn[d] or {} do
		list[i] = { AccessoryType = (d.world.globals.Enum.AccessoryType :: any)[name], AssetId = i }
	end
	return list
end

return function(t: any): any
	local k = Kit(t)
	k.WITH = { "Bout", "Match", "Moves", "Prize", "Capture", "Ghosts", "Queue", "Night", "Retry", "Story", "Endless", "Vip", "Yard", "Boss", "Tour", "Party", "Rivals", "Melee", "Friends", "Inbox", "Travel" }

	-- o.at — секунда круга, с которой живёт сервер
	function k.arena(o: any?): any
		local options = table.clone(o or {})
		local at = options.at or 185
		Engine.serverTime = function(self: any): number
			return EPOCH + at + self.t
		end
		options.with, options.fps = k.WITH, options.fps or 20
		return k.server(options)
	end
	-- сохранение игрока, который уже кое-что умеет
	function k.skilled(e: any, id: number, more: any?)
		local data: any = { ai = "gpd", gen = 6, fights = 20, wins = 10, rung = 3, tokens = 100, up = { context = 4 } }
		for key, v in more or {} do
			data[key] = v
		end
		k.put(e, id, data)
	end

	-- c.log — все письма боя; c.stages, c.play = false — молчит; c.say(stage, i) → промпт
	function k.fighter(e: any, o: any): any
		local c = k.enter(e, o)
		c.log, c.stages, c.closed, c.play = {}, {}, {}, o.play ~= false
		c.say, c.boss = o.say, o.boss
		local id = o.id
		local n = 0
		Scheduler.spawn(c.world, function()
			local net = c.world:service("ReplicatedStorage").proxy.Net
			local function later(seconds: number, ...: any)
				local args = table.pack(...)
				Scheduler.spawn(c.world, function()
					if seconds > 0 then
						Scheduler.sleep(c.world, coroutine.running(), seconds, false)
						coroutine.yield()
					end
					net.Do:FireServer(table.unpack(args, 1, args.n))
				end)
			end
			-- у босса робот пишет каждый раунд: c.boss(yard, n) → промпт
			net.World.OnClientEvent:Connect(function(kind: string, yard: any)
				local b = if kind == "yard" then yard.boss else nil
				if b and c.boss and b.state == "write" and c.bossRound ~= b.round then
					c.bossRound = b.round
					later(0.3 + id * 0.1, "word", c.boss(b, id))
				end
			end)
			net.Match.OnClientEvent:Connect(function(kind: string, a: any, b: any, at: any, x: any, y: any)
				table.insert(c.log, { kind, a, b, at, x, y, t = e.t })
				if kind == "stage" then
					c.stages[a.id] = a
				elseif kind == "close" then
					c.stages[a], c.closed[a] = nil, true
				end
				if not c.play then
					return
				end
				if kind == "stage" and a.state == "write" then
					for i, s in a.sides do
						local key = `{a.id} {a.round}`
						if s.user == id and not s.ghost and not s.ready and c.wrote ~= key then
							c.wrote = key
							n += 1
							later(0.5, "word", if c.say then c.say(a, i, n) else ({ "огненный кот", "ледяной дракон", "быстрый робот", "злой медведь", "сильный слон", "железный рыцарь" })[n % 6 + 1])
						end
					end
				elseif kind == "beat" then
					local s = c.stages[a]
					for i, side in if s then s.sides else {} do
						if side.user == id and not side.ghost then
							local wait = math.max(0, at - e:serverTime() + b.open + 0.3)
							if b.kind == "clash" then
								local told = b.tells[3 - i] and b.tells[3 - i].order -- отвечает на замах врага
								later(wait, "order", c.order or (told and N.counter[told]) or "hit")
							elseif b.kind == "patch" then
								later(wait, "patch", "щит")
							elseif b.kind == "glitch" then
								later(wait, "fix", false)
							end
						end
					end
				end
			end)
		end)
		return c
	end
	function k.yard(c: any): any
		for i = #c.worlds, 1, -1 do
			if c.worlds[i][1] == "yard" then
				return c.worlds[i][2]
			end
		end
		return {}
	end
	function k.mine(c: any): (any, number?)
		for _, s in c.stages do
			for i, side in s.sides do
				if side.user == c.player.props.UserId and not side.ghost then
					return s, i
				end
			end
		end
		return nil, nil
	end
	-- ждать, пока у игрока бой в состоянии state
	function k.till(e: any, c: any, state: string, seconds: number): any
		local found
		t.truthy(e:run(seconds, function()
			local s = k.mine(c)
			found = if s and s.state == state then s else nil
			return found ~= nil
		end), `не дождались {state}: {k.mine(c) and k.mine(c).state or "боя нет"} {k.why(e)}`)
		return found
	end
	-- последние предупреждения сервера: Match ловит ошибки боя и пишет их сюда
	function k.why(e: any): string
		local out = {}
		for _, x in e.log do
			if x.kind == "warn" or x.kind == "warning" then
				table.insert(out, x.text)
			end
		end
		return `{out[1] or ""} {Stage.errors(e)}`
	end
	function k.count(c: any, kind: string): number
		local n = 0
		for _, x in c.log do
			n += if x[1] == kind then 1 else 0
		end
		return n
	end
	return k
end
