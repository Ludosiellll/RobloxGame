--!strict
-- Целая игра в поддельном движке: настоящие скрипты сервера и клиентов, игроки-автоматы, разная связь.
-- Запуск: lune run roblox/tools/smoke.luau [часть имени]. Каждый прогон — отдельный процесс, все сразу.
-- Один прогон подробно: lune run roblox/tools/smoke.luau --one <имя>
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any
local task = require("@lune/task") :: any

local Engine = require("../tests/engine/Engine") :: any
local Pilot = require("../tests/engine/Pilot") :: any

local AT_ONCE = 4
local LIMIT = 900 -- предел для занятой машины; на свободных четырёх ядрах хватает минуты с небольшим
-- Прогон следит за сроком сам, чтобы не остаться без присмотра, если общий запуск прервали.
local deadline = tonumber(process.args[3]) or math.huge

type Check = (ok: any, text: string) -> ()
type Scene = { name: string, options: any?, players: { any }, run: (e: any, p: { any }, check: Check) -> () }

local scenes: { Scene } = {}
local function scene(name: string, players: { any }, run: (e: any, p: { any }, check: Check) -> (), options: any?)
	table.insert(scenes, { name = name, players = players, run = run, options = options })
end

------------------------------------------------------------------------- помощники

local function phase(p: any): string?
	return p.snap.run and p.snap.run.phase
end
local function me(p: any): any
	return p.snap.players and p.snap.players[p.id]
end
local function result(p: any): any
	return p.snap.result
end
local function untilTrue(e: any, seconds: number, fn: () -> any): boolean
	return e:run(seconds, function()
		if os.time() >= deadline then
			error("the machine is too slow: out of time", 0)
		end
		return if fn() then true else nil
	end)
end

local lastRun: any = nil -- номер захода, который кончается: новый может начаться, пока идёт проверка

-- Заход до итога. Клиент видит итог, у каждого есть место в счёте.
local function finish(e: any, p: { any }, check: Check, win: boolean, seconds: number)
	local done = untilTrue(e, seconds, function()
		return result(p[1])
	end)
	lastRun = p[1].snap.run.id
	check(done, `no result after {seconds} s: phase {phase(p[1])}`)
	if done then
		check(result(p[1]).win == win, `win = {result(p[1]).win}, expected {win}`)
	end
end

-- «Ещё раз» после итога: новый заход начинается, люди стоят у двери.
local function again(e: any, p: { any }, check: Check)
	local started = untilTrue(e, 40, function()
		return p[1].snap.run.id ~= lastRun and phase(p[1]) == "quiet"
	end)
	check(started, "the next run did not start")
	for _, x in p do
		check(me(x) and me(x).state == "house", `{x.client.name} is {me(x) and me(x).state} in the new run`)
		check(me(x) and me(x).holds == nil, `{x.client.name} still holds {me(x) and me(x).holds}`)
	end
end

--------------------------------------------------------------------------- прогоны

for _, ping in { 60, 200, 350 } do
	scene(`solo {ping}`, { { ping = ping, touch = ping == 200, quiet = "heart" } }, function(e: any, p: any, check: any)
		finish(e, p, check, true, 260)
		check((p[1].events["my take"] or 0) > 0, "nothing was taken")
		check(p[1].said.heart ~= nil, "the heart was never reached")
		again(e, p, check)
	end, { deferredSignals = ping == 200, published = ping == 60, fps = if ping == 60 then 60 else 30 })

	scene(`four {ping}`, {
		{ ping = ping, quiet = "loot", loot = 2 },
		{ ping = ping, quiet = "loot", loot = 1, gamepad = true },
		{ ping = ping, quiet = "loot", loot = 2, wheel = false, touch = true },
		{ ping = ping, quiet = "heart", wheel = false },
	}, function(e: any, p: any, check: any)
		finish(e, p, check, true, 240)
		if result(p[1]) then
			check(#result(p[1]).items > 0, "nothing in the tub")
		end
		again(e, p, check)
	end, { deferredSignals = ping == 350 })
end

scene("carry together", { { ping = 80, quiet = "lead", item = "bell" }, { ping = 200, quiet = "help", item = "bell", touch = true } }, function(e: any, p: any, check: any)
	check(untilTrue(e, 150, function()
		return me(p[1]) and me(p[2]) and me(p[1]).helper ~= nil and me(p[2]).holds == "bell"
	end), "nobody took the second side")
	check(untilTrue(e, 90, function()
		return p[1].snap.items.bell.state == "tub"
	end), `the bell is {p[1].snap.items.bell.state}, not in the tub`)
	finish(e, p, check, true, 200)
	again(e, p, check)
end)

scene("time-out", { { ping = 200, quiet = "gong", loud = "idle" }, { ping = 60, quiet = "gong", loud = "idle" } }, function(e: any, p: any, check: any)
	finish(e, p, check, false, 150)
	e:run(3)
	for _, x in p do
		check(x.z > 24, `{x.client.name} is not outside after the loss: z = {x.z}`)
	end
	again(e, p, check)
end)

scene("swallowed", { { ping = 200, quiet = "gong", loud = "feed" }, { ping = 200, quiet = "gong", loud = "feed" } }, function(e: any, p: any, check: any)
	local inside = untilTrue(e, 130, function()
		return me(p[1]) and me(p[2]) and me(p[1]).state == "hold" and me(p[2]).state == "hold"
	end)
	local one = p[1].events.swallow or p[1].events.gulp or 0
	check(inside or one > 0 or (me(p[1]) and me(p[1]).state == "hold"), "nobody was swallowed")
	if not inside then
		e:note("scene", `both inside at once did not happen (swallows seen: {one})`)
	end
	lastRun = p[1].snap.run.id
	check(untilTrue(e, 120, function()
		return result(p[1]) or p[1].snap.run.id ~= lastRun
	end), `no result, phase {phase(p[1])}`)
	again(e, p, check)
	for _, x in p do
		check(x.x < 200, `{x.client.name} is still inside the monster`)
	end
end)

scene("leaves with the heart", { { ping = 60, quiet = "heart" }, { ping = 200, quiet = "idle" } }, function(e: any, p: any, check: any)
	check(untilTrue(e, 150, function()
		return me(p[1]) and me(p[1]).holds == "heart"
	end), "the heart was not taken")
	e:leave(p[1].client)
	e:run(2)
	local heart = p[2].snap.items.heart
	check(heart.state == "chest", `the heart is {heart.state} after its owner left`)
	check(me(p[2]) ~= nil and p[2].snap.players[p[1].id] == nil, "the player who left is still in the snapshot")
	check(e.server.workspace.proxy:FindFirstChild(p[1].client.name) == nil, "the character stayed")
	p[2].plan = { quiet = "gong", loud = "win" }
	finish(e, { p[2] }, check, true, 220)
end)

scene("joins at 60", { { ping = 60, quiet = "loot", loot = 3 } }, function(e: any, p: any, check: any)
	e:run(60 - e.t)
	local client = e:join({ name = "Late", ping = 200, touch = true })
	local late = Pilot.new(e, client, { quiet = "gong", wheel = false })
	table.insert(p, late)
	check(untilTrue(e, 8, function()
		return me(late) and me(late).state ~= "moving"
	end), "the late player is not in the run")
	check(untilTrue(e, 5, function()
		return late.x ~= nil
	end), "the late player has no body")
	finish(e, p, check, true, 200)
	again(e, p, check)
end)

scene("reset inside", { { ping = 200, quiet = "heart" } }, function(e: any, p: any, check: any)
	check(untilTrue(e, 150, function()
		return me(p[1]) and me(p[1]).holds == "heart"
	end), "the heart was not taken")
	p[1].client:reset()
	check(untilTrue(e, 8, function()
		return me(p[1]) and me(p[1]).state == "house"
	end), `after the reset the state is {me(p[1]) and me(p[1]).state}`)
	e:run(1)
	local root = p[1].client:character()
	check(root and root.proxy.Position.X < 200, "the body stayed inside")
	check(me(p[1]).holds == nil and p[1].snap.items.heart.state == "chest", "the heart did not return to the chest")
	p[1].plan = { quiet = "gong", loud = "win" }
	-- и ещё раз на берегу: персонаж гибнет, если игра не взяла сброс на себя
	p[1].client:reset()
	finish(e, p, check, true, 260)
end)

scene("bad store", { { ping = 60, quiet = "gong" } }, function(e: any, p: any, check: any)
	finish(e, p, check, true, 150)
	e:close()
	check(#e.clients == 0, "players are still here")
end, { published = true, storeFails = true })

-- Движок иногда не очищает Humanoid.SeatPart, когда человек встал. Игра должна верить шву, а не ему.
scene("stale seat", { { ping = 60, quiet = "gong" }, { ping = 200, quiet = "loot", loot = 1, touch = true } }, function(e: any, p: any, check: any)
	finish(e, p, check, true, 200)
	again(e, p, check)
	e:run(3)
	for _, x in p do
		local root, hum = x.client:character()
		check(root and hum and hum.proxy.SeatPart ~= nil, `{x.client.name}: the scene did not keep SeatPart stale`)
		if not (root and hum) then
			continue
		end
		check(math.abs(hum.proxy.WalkSpeed - 16) < 2.5, `{x.client.name} walks at {hum.proxy.WalkSpeed} in the new run`)
		local twin = e.server.workspace.proxy:FindFirstChild(x.client.name)
		local owner = twin and twin.HumanoidRootPart:GetNetworkOwner()
		check(owner ~= nil and owner.Name == x.client.name, `{x.client.name}'s body belongs to {owner and owner.Name or "the server"}`)
	end
end, { staleSeatPart = true })

local RUNS = 20
scene("twenty runs", { { ping = 60, quiet = "gong" } }, function(e: any, p: any, check: any)
	local rows: { any } = {}
	local id = nil
	local memory = math.huge
	for n = 1, RUNS do
		local begun = untilTrue(e, 120, function()
			memory = math.min(memory, gcinfo())
			return phase(p[1]) == "quiet" and p[1].snap.run.id ~= id
		end)
		check(begun, `run {n} did not start`)
		if not begun then
			return
		end
		id = p[1].snap.run.id
		local c = p[1].client.world
		local sleepers, deferred = #e.server.sleepers + #c.sleepers, #e.server.deferred + #c.deferred
		local parts = 0
		Engine.Instances.eachBelow(e.server.root, function()
			parts += 1
		end)
		local seen = 0
		Engine.Instances.eachBelow(c.root, function()
			seen += 1
		end)
		table.insert(rows, { server = parts, client = seen, made = e.server.count + c.count, listeners = e.server.connections + c.connections, sleepers = sleepers + deferred, memory = memory })
		memory = math.huge
	end
	local function low(from: number, to: number, key: string): number
		local best = math.huge
		for i = from, to do
			best = math.min(best, rows[i][key])
		end
		return best
	end
	-- рисунки значков клиент создаёт при первом показе и держит: их число ограничено, поэтому разовый рост не утечка
	local cached: any = { client = true, made = true }
	for _, key in { "server", "client", "made", "listeners", "sleepers" } do
		local a, b = low(3, 7, key), low(RUNS - 4, RUNS, key)
		local grew = 0
		for i = RUNS / 2 + 1, RUNS do
			grew += if rows[i][key] > rows[i - 1][key] then 1 else 0
		end
		check(b <= a + math.max(2, a * (if cached[key] then 0.12 else 0.01)), `{key} grows: {a} -> {b}`)
		check(not cached[key] or grew < RUNS / 4, `{key} grew in {grew} of the last {RUNS / 2} runs: {a} -> {b}`)
	end
	local a, b = low(3, 8, "memory"), low(RUNS - 5, RUNS, "memory")
	check(b < a * 1.1, `memory grows: {math.round(a)} KB -> {math.round(b)} KB`)
	e.memory = { from = math.round(a), to = math.round(b) }
end, { fps = 15 })

---------------------------------------------------------------------- один прогон

local QUIET_NOTES: any = { deprecated = true, ["foreign-state"] = true, ["teleport-lost"] = true, ["server-velocity"] = true, ["reset-on-spawn"] = true, ["seat-disabled"] = true, scene = true, warning = true, ["players-collide"] = true }

local function one(s: Scene): any
	local born = os.clock()
	local problems: { string } = {}
	local function check(ok: any, text: string)
		if not ok then
			table.insert(problems, text)
		end
	end
	local options = table.clone(s.options or {})
	options.seed = options.seed or 7
	options.fps = options.fps or 30
	options.echo = process.args[3] == "echo"
	local e = Engine.new(options)
	e:start()
	local pilots: { any } = {}
	for i, o in s.players do
		local join = { name = `P{i}`, ping = o.ping, touch = o.touch, gamepad = o.gamepad, look = o.look }
		pilots[i] = Pilot.new(e, e:join(join), { quiet = o.quiet, loud = o.loud, loot = o.loot, wheel = o.wheel, item = o.item })
	end
	local ok, err = (xpcall :: any)(function()
		s.run(e, pilots, check)
	end, debug.traceback)
	if not ok then
		table.insert(problems, `engine or pilot stopped: {err}`)
	end
	local seen: any = {}
	local function add(text: string)
		if not seen[text] then
			seen[text] = true
			table.insert(problems, text)
		end
	end
	for _, x in e.errors do
		add(`error at {string.format("%.1f", x.t)} s, {x.world}: {x.message}`)
	end
	for _, line in e.log do
		if line.kind == "warn" then
			add(`warn at {string.format("%.1f", line.t)} s, {line.world}: {line.text}`)
		end
	end
	local notes: { string } = {}
	for kind, group in e.notes do
		for text, n in group do
			if QUIET_NOTES[kind] then
				table.insert(notes, `{kind}: {text} x{n}`)
			else
				add(`{kind}: {text} x{n}`)
			end
		end
	end
	local function cost(world: any): any
		local n = math.max(1, world.frames or 0)
		return { mean = (world.scriptTime or 0) / n * 1000, max = (world.scriptMax or 0) * 1000 }
	end
	local down, up, client = 0, 0, { mean = 0, max = 0 }
	local byName: any = {}
	for _, x in pilots do
		local c = x.client
		local lived = math.max(1, e.t - c.joinedAt)
		down = math.max(down, c.traffic.down / lived)
		up = math.max(up, c.traffic.up / lived)
		for name, bytes in c.traffic.byName do
			byName[name] = math.max(byName[name] or 0, math.round(bytes / lived))
		end
		local own = cost(c.world)
		if own.mean > client.mean then
			client = own
		end
	end
	return { name = s.name, problems = problems, notes = notes, t = e.t, server = cost(e.server), client = client, down = down, up = up, byName = byName, memory = e.memory, took = os.clock() - born }
end

---------------------------------------------------------------------------- запуск

local MARK = "@@smoke "
if process.args[1] == "--one" then
	for _, s in scenes do
		if s.name == process.args[2] then
			print(MARK .. serde.encode("json", one(s)))
			process.exit(0)
		end
	end
	print(`no scene {process.args[2]}`)
	process.exit(1)
end

local started = os.time()
local here = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""))
if not here:match("%.luau$") then
	here ..= ".luau"
end
-- долгие вперёд, чтобы последними не остались
local order = { "twenty", "four", "solo" }
local function weight(s: Scene): number
	for i, word in order do
		if s.name:find(word, 1, true) then
			return i
		end
	end
	return #order + 1
end
local list: { Scene } = {}
for _, s in scenes do
	if not process.args[1] or s.name:find(process.args[1], 1, true) then
		table.insert(list, s)
	end
end
table.sort(list, function(a: Scene, b: Scene): boolean
	return weight(a) < weight(b) or (weight(a) == weight(b) and a.name < b.name)
end)

local failed, finished, at = 0, 0, 0
local function worker()
	while at < #list do
		at += 1
		local s = list[at]
		local out = process.exec(process.env.LUNE or (process.env.ROBLOX_TOOLS and process.env.ROBLOX_TOOLS .. "/bin/lune") or "lune", { "run", here, "--one", s.name, tostring(started + LIMIT) })
		local line = out.stdout:match(MARK .. "([^\n]+)")
		finished += 1
		if not line then
			failed += 1
			print(`FAIL {s.name}: the process stopped\n{out.stdout:sub(-1500)}\n{out.stderr:sub(-1500)}`)
			continue
		end
		local r = serde.decode("json", line)
		local bad = #r.problems > 0
		failed += if bad then 1 else 0
		print(string.format(
			"%s %-22s %4.0f s of play in %3.0f s | script ms per frame: server %.2f (max %.0f), client %.2f (max %.0f) | bytes/s: down %.0f, up %.0f",
			if bad then "FAIL" else "ok  ", r.name, r.t, r.took, r.server.mean, r.server.max, r.client.mean, r.client.max, r.down, r.up
		))
		for _, text in r.problems do
			print("     - " .. (text:gsub("\n", "\n       ")))
		end
		for _, text in r.notes do
			print("     note " .. text)
		end
		if s.name == "four 200" then
			local parts: { string } = {}
			for name, bytes in r.byName do
				table.insert(parts, `{name} {bytes}`)
			end
			table.sort(parts)
			print("     bytes/s by remote: " .. table.concat(parts, ", "))
		end
		if r.memory then
			print(`     memory over {RUNS} runs: {r.memory.from} KB -> {r.memory.to} KB`)
		end
	end
end
for _ = 1, AT_ONCE do
	task.spawn(worker)
end
while finished < #list do
	task.wait(0.05)
end
print(`{#list} scenes, {failed} failed, {os.time() - started} s`)
process.exit(if failed > 0 then 1 else 0)
