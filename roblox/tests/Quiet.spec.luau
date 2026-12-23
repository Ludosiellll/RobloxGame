--!strict
local Config = require("../src/shared/core/Config")
local Geo = require("../src/shared/core/Geo")
local Layout = require("../src/shared/core/Layout")
local RunKit = require("./RunKit")

local PI = math.pi

-- Морж в (−10; 5) смотрит на +x вдоль зала, вор стоит перед ним с ложкой.
local function caughtInWedge(o: any): any
	local k = RunKit.new(o)
	k:phase("quiet")
	k:tick()
	assert(k:take(1, "spoon"), "no spoon")
	k:pin(-14, 5, -PI / 2)
	k.w.players[1].teachAt = nil
	k:put(1, 5, 0, 5)
	return k
end

return function(t: any)
	t.test("the door takes 8 seconds the first time and 4 after", function()
		local k = RunKit.new({})
		t.near(k:phase("quiet"), 8, 0.06)
		k = RunKit.new({ again = true })
		t.near(k:phase("quiet"), 4, 0.06)
	end)
	t.test("the quiet limit depends on the crew", function()
		for n, limit in Config.quiet.limit do
			local k = RunKit.new({ n = n })
			k:phase("quiet")
			t.near(k.w.finish - k.now, limit, 1e-3)
			local spent = k:phase("loud", limit + 10)
			t.near(spent, limit, 0.11)
			t.eq(k:last("loud").reason, "time")
			t.eq(k.w.bonus, false)
		end
	end)
	t.test("nothing works before the door scene ends", function()
		local k = RunKit.new({})
		k:step(1)
		t.eq(k:take(1, "spoon"), false)
		t.eq(k:press(1, "gong"), false)
	end)

	t.test("he starts with tea for 12 s, then chores never repeat in a row", function()
		local k = RunKit.new({ n = 4, seed = 5 })
		k:phase("quiet")
		k:step(100)
		local seen = {}
		for _, e in k.events do
			if e.k == "chore" then
				table.insert(seen, e)
			end
		end
		t.eq(seen[1].chore, "tea")
		t.truthy(#seen >= 5, `only {#seen} chores`)
		local first = {}
		for i = 2, #seen do
			t.truthy(seen[i].chore ~= seen[i - 1].chore)
			if i <= 6 then
				t.truthy(not first[seen[i].chore], "a chore came twice in the first round")
				first[seen[i].chore] = true
			end
		end
		t.near(k:count("look"), #seen, 1)
	end)
	t.test("bare shelves for ten seconds: the next cupboard opens by itself, even while he drinks", function()
		local k = RunKit.new({ n = 4 })
		k:phase("quiet")
		local function bare()
			for _, it in k.w.order do
				if it.id ~= "heart" and it.state == "shelf" then
					it.state = "tub"
				end
			end
		end
		k.w.host.act, k.w.host.start, k.w.host.finish = "sip", k.now, k.now + 60
		k:step(Config.quiet.restock + 1)
		t.eq(k.w.stage, 0, "there is still something to take")
		bare()
		k:step(Config.quiet.restock - 0.5)
		t.eq(k:count("open"), 0)
		k:step(0.7)
		t.eq({ k:count("open"), k.w.stage }, { 1, 1 })
		bare()
		k:step(Config.quiet.restock + 0.2)
		t.eq(k.w.stage, 2)
		k.w.items.watch.state = "floor"
		bare()
		k:step(Config.quiet.restock * 2)
		t.eq(k.w.stage, 2, "a thing on the floor is something to take")
	end)
	t.test("each finished chore opens the next stage, large things last; a bigger crew finds more", function()
		for n = 1, 4 do
			local k = RunKit.new({ n = n, seed = 3 })
			k:phase("quiet")
			local function want(stage: number): { string }
				local out = {}
				for _, it in Layout.loot :: { any } do
					if it.open <= stage and (it.from or 1) <= n then
						table.insert(out, it.id)
					end
				end
				table.sort(out)
				return out
			end
			local function open(): { string }
				local out = {}
				for id, it in k.w.items do
					if id ~= "heart" and it.state ~= "locked" then
						table.insert(out, id)
					end
				end
				table.sort(out)
				return out
			end
			t.eq(open(), want(0))
			for i = 1, 4 do
				k:till("opening", 60, function()
					return k:count("open") >= i
				end)
				t.eq(open(), want(i))
				t.eq(k.w.stage, i)
			end
			t.truthy(table.find(k:last("open").items, "safe") and table.find(k:last("open").items, "figurehead"))
			t.eq(k.w.phase, "quiet")
		end
	end)
	t.test("a locked thing cannot be taken", function()
		local k = RunKit.new({})
		k:phase("quiet")
		t.eq(k:take(1, "safe"), false)
	end)

	t.test("empty hands and a cup of tea are never noticed", function()
		local k = caughtInWedge({})
		k:press(1, "drop")
		k.w.items.spoon.state = "shelf"
		k:step(4)
		t.eq(k:count("alarm"), 0)
		for _, held in { "tea", "pepper", "favour" } do
			k.w.players[1].holds, k.w.players[1].tookAt = held, k.now
			k.w.players[1].holds = if held == "pepper" then "tea" else held
			k:step(4)
			t.eq(k:count("alarm"), 0, held)
		end
	end)
	t.test("half a second in the wedge with loot raises the alarm", function()
		local k = caughtInWedge({})
		k:step(0.35)
		t.eq(k:count("alarm"), 0)
		t.truthy(k:view(1).seen > 0.5)
		k:step(0.15)
		t.eq(k:count("alarm", { id = 1, item = "spoon" }), 1)
		t.eq(k.w.host.act, "stare")
		t.eq(k:view(1).alarm.trust, true)
	end)
	t.test("the button saves, then nobody bothers you for a while", function()
		local k = caughtInWedge({})
		k:step(0.6)
		t.eq(k:press(1, "polite"), true)
		t.eq(k:view(1).alarm, nil)
		t.truthy(k:view(1).smile)
		k:step(Config.gaze.smileTime + 0.05)
		t.eq(k:view(1).smile, nil)
		k:pin(-14, 5, -PI / 2)
		k:step(Config.gaze.immunity - 0.2)
		t.eq(k:count("alarm"), 1, "still protected")
		k:step(1)
		t.eq(k:count("alarm"), 2)
		t.eq(k.w.buttons, 3)
		t.eq(k.w.items.spoon.by, 1)
	end)
	t.test("leaving the wedge does not save", function()
		local k = caughtInWedge({})
		k:step(0.6)
		k:put(1, -20, 0, 16)
		k.w.host.act = "stare"
		k:step(1.4)
		t.eq(k:count("caught", { id = 1, item = "spoon", button = true }), 1)
		t.eq(k.w.buttons, 2)
	end)
	t.test("a wall between you saves", function()
		local k = caughtInWedge({})
		k:step(0.6)
		k:put(1, 40, 0, 0)
		k:step(3)
		t.eq(k:count("caught"), 0)
		t.eq(k:view(1).alarm, nil)
		t.eq(k.w.buttons, 3)
	end)
	t.test("the second time in a row he waits less, the third time he does not believe", function()
		local k = caughtInWedge({})
		local windows = {}
		for i = 1, 3 do
			k:pin(-14, 5, -PI / 2)
			k.w.players[1].safe = nil
			k:till("alarm", 3, function()
				return k:view(1).alarm
			end)
			local a = k:view(1).alarm
			table.insert(windows, a.finish - a.start)
			t.eq(a.trust, i < 3)
			t.eq(k:press(1, "polite"), i < 3)
			k:step(Config.gaze.smileTime + 0.1)
		end
		t.near(windows[1], 1.2, 1e-3)
		t.near(windows[2], 0.9, 1e-3)
		t.eq(k:count("caught"), 1)
	end)
	t.test("calm for long enough and he believes again", function()
		local k = caughtInWedge({})
		k.w.players[1].bluffs = 2
		k.w.players[1].alarmAt = k.now - Config.gaze.bluffReset + 1
		k:step(0.6)
		t.eq(k:view(1).alarm.trust, false)
		k = caughtInWedge({})
		k.w.players[1].bluffs = 2
		k.w.players[1].alarmAt = k.now - Config.gaze.bluffReset - 1
		k:step(0.6)
		t.eq(k:view(1).alarm.trust, true)
	end)
	t.test("a press late by the connection still counts, up to a quarter of a second", function()
		local k = caughtInWedge({})
		k.at[1].ping = 0.2
		k:step(0.5)
		local finish = k:view(1).alarm.finish
		k:till("deadline", 2, function()
			return k.now > finish + 0.1
		end)
		t.eq(k:press(1, "polite"), true)
		k = caughtInWedge({})
		k.at[1].ping = 0.9
		k:step(0.5)
		finish = k:view(1).alarm.finish
		k:till("deadline", 2, function()
			return k.now > finish + 0.3
		end)
		t.eq(k:press(1, "polite"), false)
	end)
	t.test("dropping or handing in the thing during the alarm is not a way out", function()
		local k = caughtInWedge({})
		k:put(1, 5, 0, 10)
		k:step(0.6)
		t.truthy(k:view(1).alarm)
		t.eq(k:press(1, "drop"), false)
		t.eq(k:press(1, "put"), false)
	end)
	t.test("he walks up, takes the thing and carries it back to its shelf", function()
		local k = caughtInWedge({})
		k:till("caught", 3, function()
			return k:count("caught") == 1
		end)
		t.eq(k.w.host.act, "take")
		t.eq(k:press(1, "put"), false, "frozen")
		local took = k:till("taken", 4, function()
			return k.w.items.spoon.state == "host"
		end)
		t.truthy(took <= Config.gaze.catchTravelMax + 0.1)
		t.eq(k:view(1).holds, nil)
		t.eq(k.w.host.act, "putback")
		k:till("shelf", 15, function()
			return k.w.items.spoon.state == "shelf"
		end)
		t.eq({ k.w.items.spoon.x, k.w.items.spoon.z }, { -28, -20 })
		t.eq(k:count("shelf", { item = "spoon" }), 1)
	end)
	t.test("one person costs at most one button in thirty seconds", function()
		local k = caughtInWedge({ n = 2 })
		local function again()
			local before = k:count("caught")
			k.w.items.spoon.state = "held"
			k.w.items.spoon.by = 1
			k.w.players[1].holds = "spoon"
			k.w.host.carry = {}
			k:put(1, 5, 0, 5)
			k:pin(-14, 5, -PI / 2)
			k:till("caught", 5, function()
				return k:count("caught") > before
			end)
		end
		again()
		t.eq(k.w.buttons, 2)
		again()
		t.eq(k.w.buttons, 2)
		k:step(28)
		again()
		t.eq(k.w.buttons, 1)
	end)
	t.test("the first miss of a newcomer costs nothing", function()
		local k = caughtInWedge({ newcomer = true })
		k:step(2.5)
		t.eq(k:count("caught", { button = false }), 1)
		t.eq(k.w.buttons, 3)
		t.eq(k:view(1).newcomer, false)
	end)
	t.test("one second after a newcomer takes his first thing the walrus turns to him", function()
		local k = RunKit.new({ newcomer = true })
		k:phase("quiet")
		k:step(1)
		k:take(1, "watch")
		k:put(1, 14, 0, 14)
		k:step(0.8)
		t.truthy(k.w.host.act ~= "look")
		k:step(0.4)
		t.eq(k.w.host.act, "look")
		t.eq(k.w.host.target, 1)
		k:till("alarm", 4, function()
			return k:count("alarm") > 0
		end)
	end)
	t.test("nobody is seen on the gallery or outside", function()
		local k = caughtInWedge({})
		k:put(1, 28, 17, -4)
		k:step(3)
		k:put(1, 0, 0, 32)
		k:pin(0, 5, PI)
		k:step(3)
		t.eq(k:count("alarm"), 0)
	end)
	t.test("a thing dropped in the light goes home and costs nothing", function()
		local k = caughtInWedge({})
		k:press(1, "drop")
		t.eq(k.w.items.spoon.state, "floor")
		k:step(0.7)
		t.eq(k.w.host.act, "take")
		k:till("home", 20, function()
			return k.w.items.spoon.state == "shelf"
		end)
		t.eq(k.w.buttons, 3)
		t.eq(k:count("caught"), 0)
	end)
	t.test("the third button starts the loud part", function()
		local k = caughtInWedge({ n = 2 })
		k.w.buttons = 1
		k:phase("loud", 5)
		t.eq(k:last("loud").reason, "buttons")
	end)

	t.test("a large thing: two carriers, either may smile, both are saved", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		t.truthy(k:take(1, "safe"))
		t.eq(k:view(1).leads, true)
		k:put(2, 44, 0, -8)
		t.truthy(k:press(2, "help", "safe"))
		t.eq({ k:view(1).helper, k:view(2).helper, k:view(2).holds }, { 2, 1, "safe" } :: any)
		k:pin(-14, 5, -PI / 2)
		k:put(1, 5, 0, 5)
		k:put(2, 9, 0, 5)
		k:step(0.6)
		t.truthy(k:view(1).alarm and k:view(2).alarm)
		t.truthy(k:press(2, "polite"))
		t.eq(k:view(1).alarm, nil)
		t.truthy(k:view(1).smile and k:view(2).smile)
		t.eq(k.w.items.safe.by, 1, "the pair keeps the thing")
	end)
	t.test("the helper falls behind after half a second and the leader keeps the thing", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		k:put(2, 44, 0, -8)
		k:press(2, "take", "safe")
		k:put(2, 34, 0, -8)
		k:step(0.3)
		t.eq(k:view(2).holds, "safe")
		k:step(0.4)
		t.eq(k:view(2).holds, nil)
		t.eq(k:view(1).helper, nil)
		t.eq(k:view(1).holds, "safe")
		k:put(2, 44, 0, -8)
		k:press(2, "help", "safe")
		t.truthy(k:press(1, "drop"))
		t.eq({ k:view(1).holds, k:view(2).holds }, {})
		t.eq(k.w.items.safe.state, "floor")
	end)
	t.test("a pair costs one button when caught", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		k:put(2, 44, 0, -8)
		k:press(2, "help", "safe")
		k:pin(-14, 5, -PI / 2)
		k:put(1, 5, 0, 5)
		k:put(2, 9, 0, 5)
		k:step(3)
		t.eq(k:count("caught"), 1)
		t.eq(k.w.buttons, 2)
		k:step(3)
		t.eq({ k:view(1).holds, k:view(2).holds }, {})
	end)

	t.test("things go into the tub from ten studs", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "spoon")
		k:put(1, 14, 0, 17)
		t.eq(k:press(1, "put"), false)
		k:put(1, 9.5, 0, 17)
		t.eq(k:press(1, "put"), true)
		t.eq(k.w.items.spoon.state, "tub")
		t.eq(k.run:snapshot().tub.sum, 10)
		t.eq(k:press(1, "put"), false)
	end)

	t.test("a stolen tea tin or accordion: he comes, searches and skips the chore", function()
		for chore, item in Layout.choreNeeds :: { [string]: string } do
			local k = RunKit.new({ n = 2, seed = 4 })
			k:phase("quiet")
			k.w.items[item].state = "tub"
			local h = k.w.host
			h.chore, h.choreLeft, h.act, h.path = chore, 5, "walk", {}
			local c: any = nil
			for _, v in Layout.chores do
				c = if v.id == chore then v else c
			end
			h.x, h.z = c.x, c.z
			k:till("search", 3, function()
				return h.act == "search"
			end)
			local stage = k.w.stage
			t.near(k:till("search over", 8, function()
				return h.act ~= "search"
			end), 5, 0.1)
			t.eq(k:count("chore"), 0)
			t.truthy(h.chore ~= chore)
			t.eq(k.w.stage, stage)
		end
	end)
	t.test("the accordion can be stolen from under his flippers", function()
		local k = RunKit.new({ seed = 4 })
		k:phase("quiet")
		local h = k.w.host
		k.w.items.accordion.state = "shelf"
		h.chore, h.choreLeft, h.act, h.path, h.x, h.z = "accordion", 9, "walk", {}, 13.3, -8
		k:till("playing", 3, function()
			return h.act == "chore"
		end)
		t.eq(k.w.items.accordion.state, "host")
		t.eq(k.run:snapshot().host.gaze, false)
		k:step(1)
		t.near(h.y, 4, 0.01)
		k:put(1, 14, 0, -12)
		t.eq(k:press(1, "take", "accordion"), true)
		k:tick()
		t.eq(h.act, "search")
	end)

	t.test("tea is ready in time, he drinks, yawns, and the kettle starts again", function()
		local k = RunKit.new({ n = 2 })
		local opened = k.now
		k:till("tea", Config.tea.first + 5, function()
			return k:count("teaReady") == 1
		end)
		t.near(k.now - opened, Config.tea.first, 0.06)
		k.w.finish = k.now + 600
		for i = 1, 3 do
			k:till("tea", 40, function()
				return k.w.tea.state == "ready"
			end)
			k:put(1, 5, 0, 2)
			t.eq(k:press(1, "tea"), true)
			t.eq(k:view(1).holds, "tea")
			local h = k.w.host
			k:till("he can take it", 20, function()
				k.at[1].x, k.at[1].z = h.x + 5, h.z
				return k:press(1, "give")
			end)
			t.eq(k:view(1).holds, nil)
			k:till("sip", 20, function()
				return h.act == "sip"
			end)
			t.near(k:till("yawn", 5, function()
				return h.act == "yawn"
			end), 3, 0.1)
			t.near(k:till("yawn over", 8, function()
				return h.act ~= "yawn"
			end), 6.3, 0.1)
			t.near(k.w.tea.at - k.now, Config.tea.again, 1e-3)
			t.eq(k:count("yawn"), i)
			t.eq(k.w.phase, "quiet")
		end
	end)
	t.test("tea is refused far away, right after an alarm and with full hands", function()
		local k = RunKit.new({ n = 2 })
		k:step(Config.tea.first + 1)
		k:put(1, 30, 0, 15)
		t.eq(k:press(1, "tea"), false)
		k:put(1, 5, 0, 2)
		k:press(1, "tea")
		k:put(2, 5, 0, 2)
		t.eq(k:press(2, "tea"), false, "one cup")
		k.w.host.alarmAt = k.now
		k:pin(0, 5, 0)
		k:put(1, 4, 0, 5)
		t.eq(k:press(1, "give"), false)
		k.w.host.alarmAt = k.now - 3.1
		t.eq(k:press(1, "give"), true)
	end)
	t.test("a dropped cup goes back to the table", function()
		local k = RunKit.new({})
		k:step(Config.tea.first + 1)
		k:put(1, 5, 0, 2)
		k:press(1, "tea")
		t.eq(k:press(1, "drop"), true)
		t.eq(k.w.tea.state, "ready")
	end)

	t.test("alone one stroke of the gong is enough and pays a quarter more", function()
		local k = RunKit.new({})
		k:loud()
		t.eq(k:last("loud").reason, "gong")
		t.eq(k.w.bonus, true)
	end)
	t.test("in a crew the first stroke only counts, the second within ten seconds decides", function()
		for n = 2, 4 do
			local k = RunKit.new({ n = n })
			k:phase("quiet")
			for id = 1, n do
				k:put(id, -22, 0, 6)
			end
			t.eq(k:press(1, "gong"), true)
			t.eq(k:press(1, "gong"), false, "the same hand twice")
			k:tick()
			t.eq(k.w.phase, "quiet")
			local g = k.run:snapshot().run.gong
			t.eq({ g.have, g.need }, { 1, 2 })
			k:step(10.1)
			t.eq(k.run:snapshot().run.gong, nil)
			k:press(1, "gong")
			k:step(9)
			k:press(2, "gong")
			k:tick()
			t.eq(k.w.phase, "loud")
			t.eq(k.w.bonus, true)
		end
	end)
	t.test("the last one left does not need a second hand", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.run:leave(k.now, 2)
		k:put(1, -22, 0, 6)
		k:press(1, "gong")
		k:tick()
		t.eq(k.w.phase, "loud")
	end)
	t.test("levels: shorter look, longer sight, fewer buttons", function()
		local k = RunKit.new({ level = 4 })
		k:phase("quiet")
		t.eq(k.w.buttons, 2)
		t.eq(k.run:snapshot().host.range, 44)
		k:till("look", 40, function()
			return k.w.host.act == "look"
		end)
		t.near(k.w.host.finish - k.w.host.start, 2, 1e-3)
	end)
	t.test("the look sweeps 110 degrees to each side", function()
		local k = RunKit.new({ n = 4 })
		k:phase("quiet")
		k:till("look", 40, function()
			return k.w.host.act == "look"
		end)
		local h = k.w.host
		local lo, hi, base = 0, 0, h.lookYaw
		while h.act == "look" do
			local d = Geo.angleDiff(base, h.yaw)
			lo, hi = math.min(lo, d), math.max(hi, d)
			k:tick()
		end
		t.near(lo, -math.rad(110), 0.1)
		t.near(hi, math.rad(110), 0.1)
	end)
end
