--!strict
-- Входы, выходы, падения и мусор в нажатиях.
local Config = require("../src/shared/core/Config")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Run = require("../src/shared/core/Run")
local RunKit = require("./RunKit")

local ACTIONS = { "take", "drop", "put", "tea", "give", "dive", "gong", "polite", "heart", "pearl", "bell", "swing", "pot", "pepper", "fetch", "serve", "wheel", "sit", "stand", "row", "struggle", "cut", "help", "ping", "again", "level" }

local function guest(id: number): any
	return { id = id, name = `p{id}`, newcomer = false }
end

local function join(k: any, id: number)
	k.at[id] = { x = 0, y = 0, z = 30, ping = 0.05 }
	k.run:join(k.now, guest(id))
	k:collect()
end

local function consistent(t: any, k: any, where: string)
	local s = k.run:snapshot()
	local heart = 0
	for id, it in s.items do
		if it.state == "held" then
			local p = s.players[tostring(it.by)]
			t.truthy(p and p.holds == id, `{where}: {id} is held by nobody`)
		end
		heart += if id == "heart" then 1 else 0
	end
	t.eq(heart, 1)
	for id, p in s.players do
		if p.holds == "tea" or p.holds == "pepper" or p.holds == "favour" then
			local it = (s :: any)[p.holds]
			t.truthy(it and it.state == "held" and it.by == tonumber(id), `{where}: {id} holds {p.holds}`)
		elseif p.holds then
			local it = s.items[p.holds]
			t.eq(it.state, "held", `{where}: {id} holds {p.holds}`)
			t.truthy(it.by == tonumber(id) or p.helper == it.by, `{where}: {id} holds a thing of another`)
		end
		if p.helper then
			local q = s.players[tostring(p.helper)]
			t.truthy(q and q.helper == tonumber(id), `{where}: pair is broken`)
		end
		t.eq(p.state == "tub", s.tub.seats[id] ~= nil, `{where}: seat of {id}`)
	end
	for _, name in { "tea", "pepper", "favour" } do
		local it = (s :: any)[name]
		local p = if it and it.state == "held" then s.players[tostring(it.by)] else nil
		t.truthy(it == nil or it.state ~= "held" or (p and p.holds == name), `{where}: {name} is held by nobody`)
	end
	t.truthy(s.run.buttons >= 0 and s.run.buttons <= s.run.buttonsMax, where)
	t.truthy(s.wheel.progress >= 0 and s.wheel.progress <= 1, where)
end

return function(t: any)
	t.test("joining: through the door in quiet, to the gallery in loud, later he waits", function()
		local k = RunKit.new({})
		join(k, 2)
		k:tick()
		t.eq(k:view(2).state, "house")
		k:phase("quiet")
		t.eq(k.w.count, 2, "counted at the start of the part")
		join(k, 3)
		t.eq({ k:last("move").how, k:last("move").z > Layout.door.z }, { "join", true } :: any)
		k:tick()
		t.eq(k.w.count, 2, "and not inside it")
		k.w.loudReason = "gong"
		k:tick()
		k:calm()
		t.eq(k.w.count, 3)
		join(k, 4)
		t.eq(k:last("move").y, 17)
		k:tick()
		t.eq(k:view(4).state, "house")
		k.run:leave(k.now, 4)
		k:step(56)
		join(k, 5)
		k:tick()
		t.eq(k:view(5).state, "wait")
		for _, a in ACTIONS do
			if a ~= "level" and a ~= "again" then
				t.eq(k:press(5, a, 1), false, a)
			end
		end
		k:phase("result", 40)
		t.eq(k.w.result.coins["5"], nil)
		join(k, 6)
		t.eq(k:view(6).state, "wait")
		k:step(1)
	end)
	t.test("joining twice changes nothing", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "spoon")
		k.run:join(k.now, guest(1))
		t.eq(k:view(1).holds, "spoon")
		t.eq(#k.w.list, 1)
	end)
	t.test("leaving drops everything and frees the seat, the pair and the vote", function()
		local k = RunKit.new({ n = 3 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		k:put(2, 44, 0, -8)
		k:press(2, "help", "safe")
		k:put(3, -22, 0, 6)
		k:press(3, "gong")
		k.run:leave(k.now, 1)
		t.eq(k.w.items.safe.state, "floor")
		t.eq(k:view(2).holds, nil)
		k.run:leave(k.now, 3)
		t.eq(k.run:snapshot().run.gong.have, 0)
		consistent(t, k, "leave")
		k.run:leave(k.now, 2)
		k.run:leave(k.now, 77)
		k:step(Config.quiet.limit[4] + 10)
		t.eq(k.w.phase, "loud", "an empty house still lives by the clock")
		k:step(Config.loud.time + 10)
		t.eq(k.w.phase, "result")
	end)
	t.test("leaving in every phase never breaks the visit", function()
		for _, phase in { "door", "quiet", "loud", "finale", "result" } do
			local k = RunKit.new({ n = 2 })
			if phase == "quiet" then
				k:phase("quiet")
			elseif phase ~= "door" then
				k:loud()
				if phase == "finale" then
					k:put(1, 8, 0, 17)
					k:press(1, "sit")
					k.w.wheel.openAt = k.now
					k.w.water.drainFrom = k.now
					k:phase("finale", 20)
				elseif phase == "result" then
					k:phase("result", 90)
				end
			end
			k.run:leave(k.now, 1)
			join(k, 3)
			k:step(3)
			k.run:leave(k.now, 2)
			k.run:leave(k.now, 3)
			k:step(30)
			t.eq(#k.w.list, 0, phase)
			t.truthy(k.run:snapshot(), phase)
		end
	end)
	t.test("reset in the house: the thing falls, three seconds later he is at the door", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "watch")
		k:put(1, 20, 0, 8)
		local n = k:count("move")
		k.run:fell(k.now, 1)
		k.run:fell(k.now, 1)
		t.eq(k:view(1).state, "moving")
		t.eq(k:press(1, "take", "watch"), false)
		t.eq({ k.w.items.watch.state, k.w.items.watch.x }, { "floor", 20 } :: any)
		k:step(2.9)
		t.eq(k:count("move"), n)
		k:step(0.2)
		t.eq(k:count("move"), n + 1)
		t.eq(k:last("move").how, "respawn")
		k:tick()
		t.eq(k:view(1).state, "house")
	end)
	t.test("falling under the map: the thing stays where he last stood", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "watch")
		k:put(1, 20, 0, 8)
		k:put(1, 20, -60, 8)
		k.run:fell(k.now, 1)
		t.eq(k.w.items.watch.y, 0)
	end)
	t.test("reset in the loud part returns into the hall, from the tub too", function()
		local k = RunKit.new({ n = 2 })
		k:loud()
		k:calm()
		k:put(1, 8, 0, 17)
		k:press(1, "sit")
		k.run:fell(k.now, 1)
		t.eq(k.run:snapshot().tub.seats, {})
		k:step(3.2)
		t.eq(Layout.roomAt(k.at[1].x, k.at[1].z), "hall")
		t.eq(k:view(1).state, "house")
	end)
	t.test("bad positions are ignored", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:put(1, 5, 0, 5)
		local nan = 0 / 0
		for _, bad in { nan, math.huge, -math.huge, 1e300 } do
			k.at[1] = { x = bad, y = bad, z = bad, ping = bad }
			k:step(0.2)
			local p = k.w.players[1]
			t.eq({ p.x, p.z }, { 5, 5 })
		end
		k.at[1] = { x = "a", y = {}, z = true, ping = "b" } :: any
		k:step(0.2)
		k.at[1] = nil :: any
		k:step(1)
		t.eq(k.w.players[1].x, 5)
	end)
	t.test("time that stands still, jumps or goes back is harmless", function()
		local k = RunKit.new({})
		k:phase("quiet")
		local h = k.w.host
		local x, z = h.x, h.z
		k.run:step(k.now, k.at)
		k.run:step(k.now - 5, k.at)
		k.run:step(0 / 0, k.at)
		t.eq({ h.x, h.z }, { x, z })
		k.now += 3
		k:tick()
		t.truthy(k.run:snapshot())
	end)

	t.test("any press with any argument neither throws nor cheats", function()
		local nan = 0 / 0
		local garbage: { any } = { nan, math.huge, -math.huge, 1e308, -1, 0, 0.5, 1, 2, 3, 99, "", "spoon", "heart", "bell", "1", "\0", string.rep("x", 5000), {}, { 1 }, { id = 1 }, true, false, function() end, buffer.create(3) }
		local actions: { any } = table.clone(ACTIONS)
		for _, bad in { "", "nope", "__index", "step", nan, 5, {}, true } :: { any } do
			table.insert(actions, bad)
		end
		local seed = 12345
		local function rnd(n: number): number
			seed = seed * 48271 % 2147483647
			return seed % n + 1
		end
		for round = 1, 6 do
			local k = RunKit.new({ n = 1 + round % 4, seed = round })
			for step = 1, 330 * 20 do
				if step % 7 == 0 then
					local id = rnd(5)
					local p = k.at[id]
					if p and rnd(3) == 1 then
						local spot = rnd(10)
						if k.w.players[id].state == "hold" then
							p.x, p.y, p.z = 400 + rnd(14) - 7, if rnd(8) == 1 then -5 else 0, rnd(97)
						elseif spot <= 4 then
							local it = Layout.loot[rnd(#Layout.loot)]
							p.x, p.y, p.z = it.x, it.y, it.z
						elseif spot == 5 then
							local f = Layout.favours[rnd(4)]
							p.x, p.y, p.z = f.x, 0, f.z
						elseif spot == 6 then
							p.x, p.y, p.z = 0, 17, -20
						elseif spot == 7 then
							p.x, p.y, p.z = 7, 2, 17
						elseif spot == 8 then
							p.x, p.y, p.z = 12, 0, -10
						else
							p.x, p.y, p.z = k.w.host.x + 5, 0, k.w.host.z
						end
					end
					for _ = 1, 3 do
						local before = k.w.players[id]
						local was = before and before.state
						local a = actions[rnd(#actions)]
						if a ~= "gong" or rnd(20) == 1 then
							k:press(id, a, garbage[rnd(#garbage)])
							k:press(id, a, nil)
						end
						if was == "wait" and k.w.players[id] then
							t.eq(k.w.players[id].state, "wait")
						end
					end
					if rnd(400) == 1 then
						k.run:fell(k.now, id)
					end
				end
				k:tick()
				if step % 40 == 0 then
					consistent(t, k, `round {round} step {step} {k.w.phase}`)
				end
			end
			t.eq(k.w.phase, "result", `round {round} got stuck in {k.w.phase}`)
		end
	end)
	t.test("nothing works from across the house", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.tea = { state = "ready" }
		k:put(1, -50, 0, 0)
		for _, case in { { "take", "watch" }, { "tea" }, { "gong" }, { "dive" }, { "put" }, { "heart" }, { "pearl", 1 }, { "bell" }, { "swing" }, { "pepper" }, { "wheel", true }, { "sit" }, { "row" }, { "cut", 2 }, { "help", "safe" } } :: { any } do
			t.eq(k:press(1, case[1], case[2]), false, case[1])
		end
		k:put(1, Hold.chest.x, 0, Hold.chest.z)
		t.eq(k:press(1, "heart"), false, "the hold is only for those inside")
		t.eq(k:press(1, "level", 5), false)
	end)
	t.test("more guests than seats do not break the slots", function()
		local k = RunKit.new({ n = 4 })
		join(k, 5)
		k:step(0.2)
		k.run:leave(k.now, 2)
		join(k, 6)
		t.eq(k.w.players[6].slot, 2)
	end)
	t.test("an empty server and odd options", function()
		local run = Run.new({ now = 10, seed = -3.7, level = 99, players = {}, again = false })
		run:step(10.05, {})
		t.eq(run:snapshot().run.level, 5)
		t.eq(run:stats(1), nil)
		t.eq(run:press(10.1, 1, "take", "spoon"), false)
	end)
end
