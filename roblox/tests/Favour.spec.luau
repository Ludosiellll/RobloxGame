--!strict
-- Просьбы хозяина: занятый морж просит подать, кто принёс — тому кланяется, открывает шкаф и пришивает пуговицу.
local Config = require("../src/shared/core/Config")
local Guide = require("../src/shared/core/Guide")
local Layout = require("../src/shared/core/Layout")
local Move = require("../src/shared/core/Move")
local Offer = require("../src/shared/core/Offer")
local RunKit = require("./RunKit")

local F = Config.favour

local function find(list: { any }, id: string): any
	for _, v in list do
		if v.id == id then
			return v
		end
	end
	error(`no {id}`)
end

-- Тихая часть, в ванне уже что-то лежит, морж начинает дело chore.
local function busy(chore: string, o: any?): any
	local k = RunKit.new(o or { n = 2 })
	k:phase("quiet")
	k.w.items.spoon.state = "tub"
	local h, c = k.w.host, find(Layout.chores, chore)
	h.chore, h.choreLeft, h.act, h.path = chore, c.time, "walk", {}
	h.x, h.z, h.yaw = c.x, c.z, c.yaw
	k:put(1, 0, 0, 14)
	k:till("chore", 3, function()
		return h.act == "chore"
	end)
	k:tick()
	return k
end

local function favour(k: any): any
	return k.run:snapshot().favour
end

-- Человек идёт к просимому и берёт его.
local function fetch(k: any, id: number): boolean
	local f = favour(k)
	k:put(id, f.x, 0, f.z)
	return k:press(id, "fetch")
end

local function beside(k: any, id: number)
	k:put(id, k.w.host.x + 5, 0, k.w.host.z)
end

local function near(k: any): any
	local pose = k.run:pose()
	local players = {}
	for id, p in k.at do
		players[tostring(id)] = { x = p.x, y = p.y, z = p.z }
	end
	return { host = { x = pose.x, z = pose.z }, players = players }
end

local function action(k: any, id: number): string
	local p = k.at[id]
	local o = Offer.best(k.run:snapshot(), id, p.x, p.y, p.z, k.now, near(k))
	return if o then o.action else "none"
end

local function guide(k: any, id: number, lesson: boolean?): string
	local p = k.at[id]
	local g = Guide.step(k.run:snapshot(), id, k.now, p.x, p.y, p.z, near(k), lesson)
	return if g then g.key else "none"
end

return function(t: any)
	t.test("four chores have a favour, tea and the accordion have none", function()
		local want: { [string]: string } = { soup = "salt", clock = "key", telescope = "cloth", bed = "pillow" }
		for _, c in Layout.chores do
			local k = busy(c.id)
			local f = favour(k)
			t.eq(if f then f.id else nil, want[c.id], c.id)
			if f then
				local home = find(Layout.favours, f.id)
				t.eq({ f.state, f.x, f.y, f.z, f.chore }, { "wait", home.x, home.y, home.z, c.id } :: any)
				t.near(f.finish - f.start, F.time, 1e-3)
				local e = k:last("favour")
				t.eq({ e.favour, e.chore, e.finish }, { f.id, c.id, f.finish } :: any)
			end
		end
	end)
	t.test("he asks for nothing until something lies in the tub", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k:step(60)
		t.eq(k:count("favour"), 0)
		k.w.items.spoon.state = "tub"
		k:till("the first favour", 60, function()
			return favour(k)
		end)
	end)
	t.test("it outlives the chore and is over after 25 seconds; the next one comes 12 seconds later or more", function()
		local k = busy("clock")
		local f = favour(k)
		k:till("another chore", F.time - 1, function()
			return k.w.host.act == "chore" and k.w.host.chore ~= "clock"
		end)
		t.eq(favour(k).id, "key", "one at a time")
		k:till("over", 26, function()
			return favour(k) == nil
		end)
		t.near(k.now - f.start, F.time, 0.1)
		t.eq(k:count("favourOver", { favour = "key" }), 1)
		local over = k.now
		k:till("the next one", 60, function()
			return favour(k)
		end)
		t.truthy(k.now - over >= F.again, `{k.now - over} s`)
		t.eq(k:count("favour"), 2)
	end)
	t.test("fetch: near, with empty hands; it is no loot and nobody minds", function()
		local k = busy("clock")
		k:put(1, 0, 0, 14)
		t.eq(k:press(1, "fetch"), false, "too far")
		k:take(2, "sextant")
		k:put(2, -47, 0, 0)
		t.eq(k:press(2, "fetch"), false, "full hands")
		t.eq(fetch(k, 1), true)
		t.eq(k:view(1).holds, "favour")
		t.eq({ favour(k).state, favour(k).by }, { "held", 1 } :: any)
		t.eq(k:count("fetch", { id = 1, favour = "key" }), 1)
		t.eq(Move.speed(k.run:snapshot(), 1, 0, k.now), Config.carry.small)
		k:press(2, "drop")
		k:put(1, 5, 0, 5)
		k:pin(-14, 5, -math.pi / 2)
		k:step(2)
		t.eq(k:count("alarm"), 0)
		k:put(1, 5, 0, 14)
		t.eq(k:press(1, "put"), false, "it does not go into the tub")
	end)
	t.test("two press in the same moment: one gets it", function()
		local k = busy("clock")
		local f = favour(k)
		k:put(1, f.x, 0, f.z)
		k:put(2, f.x, 0, f.z)
		t.eq({ k:press(1, "fetch"), k:press(2, "fetch") }, { true, false })
		t.eq(k:view(2).holds, nil)
	end)
	t.test("serve: he bows with his eyes shut, opens the next cupboard and sews a button back", function()
		local k = busy("clock")
		k.w.buttons = 2
		fetch(k, 1)
		t.eq(k:press(1, "serve"), false, "too far")
		beside(k, 1)
		local stage, left = k.w.stage, k.w.host.finish - k.now
		t.eq(k:press(1, "serve"), true)
		k:tick()
		local s = k.run:snapshot()
		t.eq({ s.host.act, s.host.target, s.host.gaze }, { "thanks", 1, false } :: any)
		t.eq(s.favour, nil)
		t.eq(k:view(1).holds, nil)
		t.eq(s.run.buttons, 3)
		t.eq(k.w.stage, stage + 1)
		t.eq(k:last("open").items ~= nil, true)
		t.eq(k:count("served", { id = 1, favour = "key", button = true }), 1)
		t.eq(k.run:stats(1).served, 1)
		k:take(2, "watch")
		k:put(2, k.w.host.x, 0, k.w.host.z + 4)
		t.near(k:till("back to work", 3, function()
			return k.w.host.act ~= "thanks"
		end), F.thanks, 0.2)
		t.eq(k:count("alarm"), 0, "his eyes were shut")
		k:put(2, -14, 0, -44)
		k:till("the chore goes on", 2, function()
			return k.w.host.act == "chore"
		end)
		t.eq(k.w.host.chore, "clock")
		t.near(k.w.host.finish - k.now, math.max(2, left), 0.3)
		t.near(k.w.favourAt, k:last("served").at + F.again, 1e-6)
	end)
	t.test("with all buttons on there is nothing to sew", function()
		local k = busy("soup")
		fetch(k, 1)
		beside(k, 1)
		t.eq(k:press(1, "serve"), true)
		t.eq(k:last("served").button, false)
		t.eq(k.w.buttons, 3)
	end)
	t.test("dropped, knocked, reset or gone: the thing is back in its place", function()
		for _, how in { "drop", "reset", "leave", "loud" } do
			local k = busy("telescope")
			fetch(k, 1)
			k:put(1, 40, 0, -10)
			if how == "drop" then
				t.eq(k:press(1, "drop"), true)
			elseif how == "reset" then
				k.run:fell(k.now, 1)
			elseif how == "leave" then
				k.run:leave(k.now, 1)
			else
				k.w.loudReason = "gong"
				k:tick()
			end
			local f = favour(k)
			if how == "loud" then
				t.eq(f, nil, how)
				t.eq(k:view(1).holds, nil)
				t.eq(k:press(1, "serve"), false)
			else
				t.eq({ f.state, f.by, f.x }, { "wait", nil, find(Layout.favours, "cloth").x } :: any, how)
				t.eq(fetch(k, 2), true, how)
			end
		end
	end)
	t.test("time runs out in the hands: the hands are empty again", function()
		local k = busy("clock")
		k:step(20)
		fetch(k, 1)
		t.near(favour(k).finish - k.now, F.keep, 0.1)
		k:step(F.keep + 0.2)
		t.eq(favour(k), nil)
		t.eq(k:view(1).holds, nil)
		t.eq(k:press(1, "serve"), false)
	end)
	t.test("he takes it on the way, over a stolen thing in his arms, but not when he stares or drinks", function()
		local k = busy("clock")
		fetch(k, 1)
		beside(k, 1)
		local h = k.w.host
		for _, act in { "stare", "take", "sip", "yawn", "inhale", "sneeze", "thanks", "greet" } do
			h.act = act
			t.eq(k:press(1, "serve"), false, act)
			t.eq(k.run:snapshot().host.free, false, act)
			t.eq(action(k, 1), "none", act)
		end
		-- несёт украденное на полку
		h.carry = { "watch" }
		k.w.items.watch.state = "host"
		h.act, h.path, h.finish = "putback", { { x = 7, z = -18 } }, nil
		t.eq(action(k, 1), "serve")
		t.eq(k:press(1, "serve"), true)
		t.eq(h.act, "thanks")
		k:till("the watch is home", 12, function()
			return k.w.items.watch.state == "shelf"
		end)
	end)
	t.test("the tea is given first: he still bows on the way to the chair, then drinks", function()
		local k = busy("bed")
		fetch(k, 1)
		k.w.tea = { state = "held", by = 2 }
		k.w.players[2].holds, k.w.players[2].tookAt = "tea", k.now
		beside(k, 1)
		beside(k, 2)
		t.eq(k:press(2, "give"), true)
		t.eq(k:press(1, "serve"), true)
		k:till("sip", 25, function()
			return k.w.host.act == "sip"
		end)
		t.eq(k:count("served"), 1)
	end)
	t.test("nobody at home, nobody to ask", function()
		local k = busy("tea")
		for id = 1, 2 do
			k.w.players[id].state = "hold"
			k.at[id] = { x = 400, y = 0, z = 5, ping = 0 }
			k.w.players[id].holdFinish = k.now + 1000
		end
		k:step(40)
		t.eq(k:count("favour"), 0)
	end)

	t.test("the button: serve beside him, fetch only when nothing better, loot goes into the tub first", function()
		local k = busy("clock")
		local f = favour(k)
		k:put(1, f.x, 0, f.z)
		t.eq(action(k, 1), "fetch")
		k.w.items.bell.state = "floor"
		k.w.items.bell.x, k.w.items.bell.z = f.x + 2, f.z
		t.eq(action(k, 1), "take", "loot is better")
		k.w.items.bell.state = "locked"
		fetch(k, 1)
		t.eq(action(k, 2), "none")
		beside(k, 1)
		t.eq(action(k, 1), "serve")
		k:put(1, 8, 0, 17)
		t.eq(action(k, 1), "none", "the tub is not for the key")
	end)
	t.test("the arrow: a newcomer with empty shelves goes for it, and whoever carries it is led to the host", function()
		local k = busy("clock")
		t.eq(guide(k, 1, true), "guide.grab")
		for _, it in k.w.order do
			it.state = if it.id == "heart" then "chest" else "tub"
		end
		t.eq(guide(k, 1, true), "guide.favour.key")
		t.eq(guide(k, 1, false), "guide.favour.key", "everyone, when there is nothing to take")
		fetch(k, 1)
		t.eq(guide(k, 1, false), "guide.serve")
		t.eq(guide(k, 2, false), "none")
	end)
end
