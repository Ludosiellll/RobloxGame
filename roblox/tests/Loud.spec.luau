--!strict
local Config = require("../src/shared/core/Config")
local Geo = require("../src/shared/core/Geo")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Nav = require("../src/shared/core/Nav")
local Tub = require("../src/shared/core/Tub")
local Water = require("../src/shared/core/Water")
local RunKit = require("./RunKit")

local WHEEL = Layout.spots.wheel

local function loud(o: any): any
	local k = RunKit.new(o)
	k:loud()
	k:calm()
	return k
end

local function wheel(k: any, id: number)
	k:put(id, WHEEL.x, WHEEL.y, WHEEL.z)
	return k:press(id, "wheel", true)
end

-- Ворота открыты, вода стоит.
local function open(k: any)
	k:step(1)
	k.w.wheel.openAt = k.now
	k.w.water.drainFrom = k.now
	k.w.water.drainLevel = 6
end

-- Морж бьёт в нужное место, цель стоит где велено.
local function hit(k: any, kind: string, x: number, z: number, yaw: number)
	local h = k.w.host
	local a = { kind = kind, x = x, z = z, yaw = yaw, start = k.now, hit = k.now + (Config.attack :: any)[kind].warn, seq = h.seq + 1, len = if kind == "slam" then 0 else (Config.attack :: any)[kind].length }
	h.x, h.z, h.yaw, h.act = x, z, yaw, kind
	h.from = { x = x, z = z }
	h.attack, h.done, h.struck, h.seat, h.start, h.finish = a, {}, false, 0, k.now, a.hit
	return a
end

return function(t: any)
	t.test("the wheel is held by water at first, progress is kept", function()
		local k = loud({ n = 2 })
		t.eq(wheel(k, 1), true)
		k:step(Config.loud.wheelFreeAt - 5)
		t.eq(k.w.wheel.progress, 0)
		k:till("free", 10, function()
			return k:count("wheelFree") == 1
		end)
		t.near(k.now - k.w.start, Config.loud.wheelFreeAt, 0.1)
		local half = Config.loud.wheelTime[2] * Config.loud.wheelLone / 2
		k:step(half)
		t.near(k.w.wheel.progress, 0.5, 0.02, "one press is enough")
		t.eq(k:press(1, "wheel", false), true)
		k:step(3)
		t.near(k.w.wheel.progress, 0.5, 0.02)
		k:press(1, "wheel", true)
		k:step(half + 0.1)
		t.truthy(k.w.wheel.openAt)
		t.eq(k:count("gate", { id = 1 }), 1)
		t.eq(k:view(1).turning, nil)
	end)
	t.test("wheel speeds: one in a crew, two and more, alone", function()
		local time, lone = Config.loud.wheelTime, Config.loud.wheelLone
		for _, case in { { 2, 1, time[2] * lone }, { 2, 2, time[2] }, { 4, 1, time[4] * lone }, { 4, 3, time[4] }, { 1, 1, time[1] } } do
			local k = loud({ n = case[1] })
			for id = 1, case[2] do
				wheel(k, id)
			end
			k:till("gate", 60, function()
				return k.w.wheel.openAt
			end)
			t.near(k.now - k.w.start, Config.loud.wheelFreeAt + case[3], 0.2, `{case[2]} of {case[1]}`)
		end
	end)
	t.test("the wheel needs the gallery and stops when you step away", function()
		local k = loud({ n = 2 })
		k:put(1, 0, 0, -20)
		t.eq(k:press(1, "wheel", true), false)
		wheel(k, 1)
		k:put(1, 12, 17, -20)
		t.eq(k:view(1).turning, nil)
	end)
	t.test("he keeps turning by himself until he steps away, is knocked, roped or seated", function()
		local step, settle = Config.loud.wheelStep, Config.loud.wheelSettle
		local k = loud({ n = 2 })
		k:put(1, WHEEL.x + 4, WHEEL.y, WHEEL.z)
		k:press(1, "wheel", true)
		k:put(1, WHEEL.x, WHEEL.y, WHEEL.z)
		k:step(settle + 0.1)
		t.eq(k:view(1).turning, true, "pressed on the run")
		k:put(1, WHEEL.x + step - 0.1, WHEEL.y, WHEEL.z)
		t.eq(k:view(1).turning, true)
		k:put(1, WHEEL.x + step + 0.1, WHEEL.y, WHEEL.z)
		t.eq(k:view(1).turning, nil)
		for _, how in { "knock", "rope", "sit", "reset" } do
			k = loud({ n = 2 })
			k.w.water.start = nil
			wheel(k, 1)
			k:step(1)
			t.eq(k:view(1).turning, true)
			if how == "knock" then
				k.w.players[1].safe = nil
				hit(k, "ram", 0, -6, 0)
				k.at[1].y = 0
				k:step(2)
				t.eq(k:count("knock"), 1)
			elseif how == "rope" then
				hit(k, "rope", 0, 5, 0)
				k:step(1.6)
				t.truthy(k:view(1).rope)
			elseif how == "sit" then
				k:put(1, 8, 0, 17)
				k:press(1, "sit")
			else
				k.run:fell(k.now, 1)
			end
			t.eq(k:view(1).turning, nil, how)
		end
	end)
	t.test("alone the water is slower; the open gate lets it down to six", function()
		local k = loud({})
		t.eq(k.w.water.scale, 1.25)
		k = loud({ n = 2 })
		t.eq(k.w.water.scale, 1)
		k.w.finish = k.now + 600
		k:step(49)
		wheel(k, 1)
		wheel(k, 2)
		k:step(Config.loud.wheelTime[2] + 1)
		t.truthy(k.w.wheel.openAt)
		k:step(5)
		t.near(Water.level(k.w.water, k.now), 6, 1e-6)
	end)
	t.test("what is left floats, may still be taken and thrown in", function()
		local k = loud({})
		t.eq(k.w.items.safe.state, "shelf")
		k:step(12)
		for id, it in k.w.items do
			t.eq(it.state, if id == "heart" then "chest" elseif it.y > 3 then "shelf" else "float", id)
		end
		t.eq(k:take(1, "helmet"), true)
		k:put(1, 9, 1, 17)
		t.eq(k:press(1, "put"), true)
		k:step(20)
		t.eq(k.w.items.spoon.state, "float", "things on their own places do not sink")
	end)
	t.test("a dropped thing floats 15 seconds and is lost, the Heart goes back to the chest", function()
		local k = loud({})
		k:step(12)
		k:take(1, "spoon")
		k:put(1, -10, 0, 10)
		k:press(1, "drop")
		k:step(14.8)
		t.eq(k.w.items.spoon.state, "float")
		k:step(0.4)
		t.eq(k.w.items.spoon.state, "lost")
		t.eq(k:count("lost", { item = "spoon" }), 1)
		t.eq(k:take(1, "spoon"), false)
		local heart = k.w.items.heart
		heart.state, heart.by, k.w.players[1].holds = "held", 1, "heart"
		k:put(1, -10, 0, 10)
		k:press(1, "drop")
		k:step(15.2)
		t.eq(heart.state, "chest")
		t.near(heart.x, Hold.chest.x)
	end)

	t.test("the tub waits three seconds for the others, then sails with whoever is in", function()
		local k = loud({ n = 2 })
		k:put(1, 8, 0, 17)
		t.eq(k:press(1, "sit"), true)
		k:step(3)
		t.eq(k.w.tub.state, "parked", "the gate is shut")
		open(k)
		k:step(0.2)
		t.eq(k.w.tub.state, "waiting")
		k:step(2.6)
		t.eq(k.w.tub.state, "waiting")
		k:step(0.4)
		t.eq(k.w.tub.state, "sailing")
	end)
	t.test("with everyone in it does not wait", function()
		local k = loud({ n = 2 })
		k:put(1, 8, 0, 17)
		k:put(2, -8, 0, 17)
		k:press(1, "sit")
		t.eq(k:press(2, "sit", 1), true, "the seat is taken: another one is given")
		t.eq(k:view(2).seat, 2)
		open(k)
		k:step(0.2)
		t.eq(k.w.tub.state, "sailing")
		t.eq(k:press(1, "stand"), false, "no jumping out on the way")
	end)
	t.test("an empty tub stays, and stops when it empties", function()
		local k = loud({ n = 2 })
		open(k)
		k:step(5)
		t.eq(k.w.tub.state, "parked")
		k:put(1, 8, 0, 17)
		k:press(1, "sit")
		k:step(6)
		t.truthy(k.w.tub.s > 5)
		k.run:leave(k.now, 1)
		k:step(3)
		local s = k.w.tub.s
		k:step(2)
		t.near(k.w.tub.s, s)
		t.eq(k.w.tub.v, 0)
	end)
	t.test("rowers add speed up to sixteen", function()
		for n, want in { 11.5, 13, 14.5, 16 } do
			local k = loud({ n = n })
			for id = 1, n do
				k:put(id, 8, 0, 17)
				k:press(id, "sit")
			end
			open(k)
			for _ = 1, 10 do
				for id = 1, n do
					k:press(id, "row")
				end
				k:step(0.4)
			end
			t.near(k.w.tub.v, want, 0.01, `{n} rowers`)
			k:step(1.2)
			t.truthy(k.w.tub.v < want, "nobody rows any more")
		end
	end)
	t.test("the slip takes nine to thirteen seconds", function()
		for n, rows in { 0, 4 } do
			local k = loud({ n = 4 })
			for id = 1, 4 do
				k:put(id, 8, 0, 17)
				k:press(id, "sit")
			end
			open(k)
			local from = k.now
			while k.w.phase ~= "result" do
				for id = 1, rows do
					k:press(id, "row")
				end
				k:step(0.4)
			end
			local spent = k.now - from
			t.truthy(spent > 8.5 and spent < 15, tostring(spent))
			t.eq(k.w.result.win, true)
		end
	end)
	t.test("sitting down puts the thing in the hands into the tub", function()
		local k = loud({})
		k:step(12)
		k:take(1, "helmet")
		k:put(1, 8, 1, 17)
		t.eq(k:press(1, "sit"), true)
		t.eq(k.w.items.helmet.state, "tub")
	end)

	t.test("slam: a warning, then the circle knocks down and the thing is dropped", function()
		local k = loud({ n = 2 })
		k:step(12)
		k:take(1, "helmet")
		k:put(1, -12, 0, 5)
		local a = hit(k, "slam", -14, 5, 0)
		k:step(1.6)
		t.eq(k:count("knock", { id = 1 }), 0)
		k:step(0.3)
		t.truthy(k.now > a.hit)
		t.eq(k:count("boom", { kind = "slam" }), 1)
		t.eq(k:count("knock", { id = 1 }), 1)
		t.eq(k:view(1).holds, nil)
		t.eq(k.w.items.helmet.state, "float")
		t.truthy(k:view(1).down)
		k:step(1.5)
		t.eq(k:view(1).down, nil)
	end)
	t.test("slam: the ring reaches thirty studs, a jump clears it, the gallery is safe", function()
		local function ring(x: number, z: number, y: number): number
			local k = loud({ n = 2 })
			k.w.water.start = nil
			k:put(1, x, y, z)
			hit(k, "slam", -14, 5, 0)
			k:step(3)
			return k:count("knock", { id = 1 })
		end
		t.eq(ring(5, 5, 0), 1)
		t.eq(ring(18, 5, 0), 0, "past the ring")
		t.eq(ring(5, 5, 2.2), 0, "in a jump")
		t.eq(ring(-14, -20, 17), 0, "gallery")
	end)
	t.test("slow connection: a step out during the player's own delay saves, never harms", function()
		for _, ping in { 0, 0.2, 0.4 } do
			local k = loud({ n = 2 })
			k.w.water.start = nil
			k:put(1, -8, 0, 5)
			k.at[1].ping = ping
			local a = hit(k, "slam", -14, 5, 0)
			k:till("hit", 3, function()
				return k.now >= a.hit
			end)
			t.eq(k:count("knock", { id = 1 }), 0, "not judged before his own time")
			k.at[1].y = 3
			k.at[1].x = -4
			k:step(2)
			t.eq(k:count("knock", { id = 1 }), 0, `ping {ping}`)
		end
	end)
	t.test("figures are a stud smaller than drawn", function()
		for x, hits in { [-12.6] = 1, [-12.3] = 0 } do
			local k = loud({ n = 2 })
			k.w.water.start = nil
			k:put(1, x, 0, -4)
			hit(k, "rope", -14, 14, 0)
			k:step(1.6)
			t.eq(k:count("pull", { id = 1 }), hits, `{x}`)
		end
	end)
	t.test("slam throws the cheapest thing out of the tub, never the Heart", function()
		local k = loud({ n = 2 })
		for _, id in { "safe", "helmet", "watch", "heart" } do
			k.w.items[id].state = "tub"
		end
		local function slam()
			hit(k, "slam", 10, 12, 0)
			k:step(3.2)
			k:calm()
		end
		slam()
		t.eq(k.w.items.watch.state, "float")
		slam()
		t.eq(k.w.items.helmet.state, "float")
		slam()
		slam()
		t.eq(k.w.items.safe.state, "float")
		t.eq(k.w.items.heart.state, "tub")
	end)
	t.test("ram: hits along its way, stops at a wall and stuns himself", function()
		local k = loud({ n = 3 })
		k.w.water.start = nil
		k:put(1, -14, 0, 0)
		k:put(2, -9, 0, 0)
		k:put(3, -14, 6, 2)
		local a = hit(k, "ram", -14, 12, 0)
		a.len = 20
		k.w.host.crash = true
		k:step(2.6)
		t.eq({ k:count("knock", { id = 1 }), k:count("knock", { id = 2 }), k:count("knock", { id = 3 }) }, { 1, 0, 0 })
		t.eq(k.w.host.act, "stun")
		k:step(1.7)
		t.truthy(k.w.host.act ~= "stun")
	end)
	t.test("after a blow: a miss is said aloud, a hit is not, a wall and a torn rope stun for their own reasons", function()
		for kind, d in { slam = 40, rope = 8, ram = 12 } do
			local k = loud({ n = 2 })
			k.w.water.start = nil
			k:put(1, -14 + d, 0, 5)
			k:put(2, 20, 0, 14)
			local a = hit(k, kind, -14, 14, 0)
			a.len = if kind == "ram" then Config.attack.ram.length else a.len
			k.w.host.crash = nil
			k:till("miss", 5, function()
				return k.w.host.act == "miss"
			end)
			t.near(k.w.host.finish - k.now, Config.attack.recover, 0.06, kind)
		end
		local k = loud({ n = 2 })
		k.w.water.start = nil
		k:put(1, -14, 0, 5)
		hit(k, "slam", -14, 5, 0)
		k:till("over", 5, function()
			return k.w.host.attack == nil
		end)
		t.eq(k.w.host.act, "idle", "he hit someone")
		k = loud({ n = 2 })
		k.w.water.start = nil
		local a = hit(k, "ram", -14, 12, 0)
		a.len = 20
		k.w.host.crash = true
		k:till("stun", 5, function()
			return k.w.host.act == "stun"
		end)
		t.eq(k.run:snapshot().host.why, "wall")
		k:till("over", 5, function()
			return k.w.host.act ~= "stun"
		end)
		t.eq(k.run:snapshot().host.why, nil)
	end)

	local function roped(o: any): any
		local k = loud(o)
		k.w.water.start = nil
		k:put(1, -14, 0, -4)
		hit(k, "rope", -14, 14, 0)
		k:step(1.6)
		assert(k:view(1).rope, "the rope missed")
		return k
	end
	t.test("rope: eight presses in two seconds tear it", function()
		local k = roped({ n = 2 })
		t.eq(k.w.host.act, "reel")
		t.eq(k:count("pull", { id = 1 }), 1)
		for i = 1, 8 do
			t.eq(k:press(1, "struggle"), true)
			k:step(0.1)
		end
		t.eq(k:view(1).rope, nil)
		t.eq(k:count("free", { id = 1 }), 1)
		t.eq({ k.run:snapshot().host.act, k.run:snapshot().host.why }, { "stun", "rope" })
		t.eq(k:press(1, "struggle"), false)
		k:step(3)
		t.eq(k:view(1).state, "house")
	end)
	t.test("rope: stepping aside in time is enough", function()
		local k = loud({ n = 2 })
		k.w.water.start = nil
		k:put(1, -14, 0, -4)
		hit(k, "rope", -14, 14, 0)
		k:step(0.8)
		k:put(1, -11.5, 0, -4)
		k:step(1)
		t.eq(k:count("pull"), 0)
	end)
	t.test("rope: it reaches the gallery and takes the nearest one only", function()
		local k = loud({ n = 3 })
		k:put(1, -14, 17, -20)
		k:put(2, -14, 0, -4)
		hit(k, "rope", -14, 14, 0)
		k:step(1.6)
		t.eq(k:count("pull"), 1)
		t.truthy(k:view(2).rope)
		k = loud({ n = 3 })
		k:put(1, -14, 17, -20)
		hit(k, "rope", -14, 14, 0)
		k:step(1.6)
		t.truthy(k:view(1).rope)
	end)
	t.test("rope: a friend within six studs cuts it, even at the last moment", function()
		local k = roped({ n = 3 })
		k:put(2, 10, 0, 10)
		t.eq(k:press(2, "cut", 1), false, "too far")
		k:step(1.5)
		k:put(2, -10, 0, 4)
		t.eq(k:press(2, "cut", 1), true)
		k:step(0.6)
		t.eq(k:view(1).state, "house")
		t.eq(k:last("free").by, 2)
	end)
	t.test("rope: too late and he swallows; the bell opens after twelve seconds", function()
		local k = loud({ n = 2 })
		k:step(12)
		k:take(1, "helmet")
		k:put(1, -14, 0, -4)
		hit(k, "rope", -14, 14, 0)
		k:till("swallowed", 4, function()
			return k:view(1).state ~= "house"
		end)
		t.eq(k.w.host.act, "gulp")
		t.near(k.w.host.finish - k.now, Config.attack.gulp, 0.06)
		k:step(0.8)
		local p = k:view(1)
		t.eq(p.state, "hold")
		t.eq(p.voluntary, false)
		t.eq(k:last("move").how, "swallow")
		t.eq(k.w.items.helmet.state, "float")
		local from = k:last("move").at
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		t.eq(k:press(1, "bell"), false)
		k:till("bell", 13, function()
			return k:press(1, "bell")
		end)
		t.near(k.now - from, 12, 0.1)
		k:step(4.2)
		t.eq(k:view(1).state, "house")
		t.eq(k.run:stats(1).swallowed, 1)
	end)
	t.test("the Heart taken by a swallowed one is cheaper and gives no star", function()
		local k = roped({ n = 2 })
		k:step(2.2)
		t.eq(k:view(1).state, "hold")
		k:put(1, Hold.chest.x, 0, Hold.chest.z)
		t.eq(k:press(1, "heart"), true)
		k.w.players[1].bellAt = nil
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		k:press(1, "bell")
		k:step(4.3)
		k:put(1, 8, 0, 17)
		k:press(1, "put")
		t.eq(k.run:snapshot().tub.sum, Config.prices.heartLoud)
		t.eq(k.w.heartFull, false)
	end)
	t.test("two seconds after coming back nothing hits", function()
		local k = roped({ n = 2 })
		k:step(2.2)
		k.w.players[1].bellAt = nil
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		k:press(1, "bell")
		k:till("out", 5, function()
			return k:view(1).state == "house"
		end)
		t.near(k:view(1).safe - k.now, 2, 0.15)
	end)

	t.test("time out: the door, a third of the price, at least ten coins", function()
		local k = loud({ n = 2 })
		k.w.items.safe.state = "tub"
		k.w.items.bell.state = "tub"
		k.w.bonus = false
		k:phase("result", 85)
		t.eq(k.w.host.act, "farewell")
		t.near(k.now - k.w.start, 0, 0.1)
		local r = k.run:snapshot().result
		t.eq({ r.win, r.sum, r.coins["1"], r.coins["2"] }, { false, 120, 40, 40 } :: any)
		t.eq(r.stars, { false, false, false })
		k:step(0.2)
		t.truthy(k.at[1].z > Layout.door.z)
		local empty = loud({})
		empty:phase("result", 85)
		t.eq(empty.w.result.coins["1"], 10)
	end)
	t.test("past the gate the finale is played out even if the time is up", function()
		local k = loud({})
		k:put(1, 8, 0, 17)
		k:press(1, "sit")
		open(k)
		k.w.finish = k.now + 6
		k:phase("finale", 5)
		k:step(3)
		t.eq(k.w.phase, "finale")
		k:phase("result", 20)
		t.eq(k.w.result.win, true)
		t.eq(k.w.host.act, "grabmiss")
	end)
	t.test("a win: the crew ashore is paid too, ten per cent for each aboard", function()
		local k = loud({ n = 3 })
		k.w.bonus = false
		for _, id in { "safe", "bell" } do
			k.w.items[id].state = "tub"
		end
		k:put(1, 8, 0, 17)
		k:put(2, 8, 0, 17)
		k:press(1, "sit")
		k:press(2, "sit")
		open(k)
		k:phase("result", 30)
		local r = k.w.result
		local kept = r.sum
		t.eq(r.coins["3"], math.max(10, math.floor(kept * 1.2 + 1e-6)))
		t.eq(r.coins["3"], r.coins["1"])
		t.eq(k:press(1, "again"), true)
		t.eq(k:press(1, "again"), false)
		t.eq(k.run:snapshot().result.again, { "1" })
	end)
	local function threeStars(k: any)
		for _, it in k.w.order do
			it.state = "tub"
		end
		k.w.heartFull = true
		k:put(1, 8, 0, 17)
		k:press(1, "sit")
		open(k)
		k:phase("result", 30)
		t.eq(k.w.result.stars, { true, true, true })
	end
	t.test("three stars open the next level and choose it at once", function()
		local k = loud({ n = 2, each = { 1, 1 } })
		threeStars(k)
		t.eq({ k.run:snapshot().result.opened, k.run:snapshot().run.next }, { 2, 2 })
		t.eq(k:press(1, "level", 3), false)
		t.eq(k:press(1, "level", 1), true, "the old one may still be chosen")
		t.eq(k.run:snapshot().run.next, 1)
	end)
	t.test("a level is opened for those who took part and had not got it yet", function()
		local k = loud({ n = 2, each = { 3, 4 }, level = 3 })
		threeStars(k)
		t.eq({ k.run:snapshot().result.opened, k.run:snapshot().run.next }, { 4, 4 })
		k = loud({ n = 2, each = { 4, 4 }, level = 3 })
		threeStars(k)
		t.eq({ k.run:snapshot().result.opened, k.run:snapshot().run.next }, { nil, 3 } :: any)
		k = loud({ n = 1, each = { 5 }, level = 5 })
		threeStars(k)
		t.eq({ k.run:snapshot().result.opened, k.run:snapshot().run.next }, { nil, 5 } :: any)
	end)

	t.test("he attacks with pauses, longer for one, and mixes attacks", function()
		local gap = Config.attack.gap[1]
		for _, case in { { 1, 1, gap * Config.attack.gapScale[1] }, { 2, 1, gap }, { 2, 5, (Config.levels[5] :: any).gap[1] } } do
			local kinds: any = { slam = 0, rope = 0, ram = 0 }
			for seed = 1, 5 do
				local k = RunKit.new({ n = case[1], level = case[2], seed = seed })
				k:loud()
				local last: any = nil
				k.onStep = function()
					for id = 1, case[1] do
						k.w.players[id].safe = nil
						if k.w.players[id].rope then
							k:press(id, "struggle")
						end
					end
				end
				local n = 0
				for _ = 1, 70 * 20 do
					k:tick()
					local a = k.w.host.attack
					if a and (last == nil or a.seq ~= last.seq) then
						if last then
							t.truthy(a.start - last.hit >= case[3], `{a.start - last.hit} after {last.kind}`)
							t.truthy(a.start - last.hit <= 16, `{a.start - last.hit} s of nothing after {last.kind}`)
						end
						last = a
						n += 1
						kinds[a.kind] += 1
					end
				end
				t.truthy(n >= 5, `only {n} attacks for {case[1]}`)
			end
			for kind, n in kinds do
				t.truthy(n >= 3, `{kind} came {n} times`)
			end
		end
	end)
	-- Живой прогон: четверо по разным местам, все держатся и вырываются.
	local function storm(seed: number, level: number, places: { { number } }, each: (k: any) -> ())
		local k = RunKit.new({ n = #places, level = level, seed = seed })
		k:loud()
		k.onStep = function()
			for id, p in places do
				if k.w.players[id].rope then
					k:press(id, "struggle")
				end
				k.at[id] = { x = p[1], y = p[2], z = p[3], ping = 0 }
			end
		end
		for _ = 1, 52 * 20 do
			k:tick()
			each(k)
		end
	end
	local PLACES = {
		{ { 0, 17, -20 }, { 2, 17, -20 } },
		{ { 0, 17, -20 }, { 29, 6, 15 }, { -29, 0, 23 }, { 10, 0, 17 } },
		{ { 30, 0, -8 }, { -30, 0, -8 }, { 0, 0, -22 } },
		{ { 42, 0, -10 }, { 0, 0, -36 } },
	}
	t.test("he never bars a doorway or a staircase and never stands longer than eight seconds", function()
		for i, places in PLACES do
			for seed = 1, 4 do
				local x, z, from, longest = 0, 0, 0, 0
				local since, barred = 0, 0
				storm(seed, if seed == 4 then 5 else 1, places, function(k)
					local h = k.w.host
					if Geo.distance(h.x, h.z, x, z) > 1 then
						x, z, from, since = h.x, h.z, k.now, k.now
					end
					if h.act ~= "rage" then
						longest = math.max(longest, k.now - from)
						-- мимо проёма он проплывает и может в нём повернуть, но не стоит
						since = if Nav.bars(h.x, h.z) then since else k.now
						barred = math.max(barred, k.now - since)
					end
				end)
				t.truthy(longest <= 8, `places {i}, seed {seed}: stood {longest} s`)
				t.truthy(barred <= 1, `places {i}, seed {seed}: barred the way for {barred} s`)
			end
		end
	end)
	t.test("two blows from one place at most, then he swims at least ten studs away", function()
		local seen = 0
		for _, places in PLACES do
			for seed = 1, 4 do
				local x, z, hits, seq = 0, 0, 0, -1
				storm(seed, if seed == 4 then 5 else 1, places, function(k)
					local h = k.w.host
					local a = h.attack
					if a == nil or a.seq == seq then
						return
					end
					seq = a.seq
					if Geo.distance(h.from.x, h.from.z, x, z) < Config.attack.moveAway - 0.5 then
						hits += 1
					else
						x, z, hits = h.from.x, h.from.z, 1
					end
					seen = math.max(seen, hits)
				end)
			end
		end
		t.eq(seen, Config.attack.sameSpot)
	end)
	t.test("a rope at least every fourth time: whoever does not tear it is swallowed", function()
		for seed = 1, 12 do
			local k = RunKit.new({ n = 2, seed = seed })
			k:loud()
			for id = 1, 2 do
				k:put(id, 12 - id * 8, 0, 12)
			end
			local seq, dry = -1, 0
			while k.w.phase == "loud" and k:count("move", { how = "swallow" }) == 0 do
				k:tick()
				local a = k.w.host.attack
				if a and a.seq ~= seq then
					seq = a.seq
					dry = if a.kind == "rope" then 0 else dry + 1
					t.truthy(dry <= Config.attack.dry, `seed {seed}: {dry} without a rope`)
				end
			end
			t.eq(k:count("move", { how = "swallow" }), 1, `seed {seed}: nobody was swallowed`)
		end
	end)
	t.test("who sits on the gallery idle for twelve seconds gets the rope", function()
		local k = RunKit.new({ n = 2, seed = 2 })
		k:loud()
		k:put(1, 20, 17, -20)
		k:put(2, 12, 0, 12)
		k:till("rope for the idle one", 45, function()
			return k:count("pull", { id = 1 }) > 0
		end)
	end)
	t.test("he hunts the crew in the hall first, a side room only when the hall is empty", function()
		for seed = 1, 6 do
			local k = RunKit.new({ n = 2, seed = seed })
			k:loud()
			k:put(1, 14, 0, 12)
			k:put(2, 46, 0, 2)
			k:till("prey", 6, function()
				return k.w.host.prey
			end)
			t.eq(k.w.host.prey, 1, `seed {seed}`)
			k.run:leave(k.now, 1)
			k:till("the other prey", 6, function()
				return k.w.host.prey == 2
			end)
		end
	end)
	t.test("whoever comes back into deep water appears at the surface", function()
		local k = loud({ n = 2 })
		k:step(50)
		k.run:fell(k.now, 1)
		k:step(3.2)
		t.near(k:last("move").y, 9.5 - Config.player.swimDepth, 0.01)
	end)
	t.test("everyone inside: he swims about and attacks nobody", function()
		local k = roped({})
		k:step(2.5)
		t.eq(k:view(1).state, "hold")
		k.w.host.nextAttack = 0
		local n = k:count("attack")
		local level = k.w.water
		k:step(10)
		t.eq(k:count("attack"), n)
		t.truthy(level)
	end)
	t.test("wherever the open gate finds him, he swims to the slip and never jumps there", function()
		for seed = 1, 25 do
			local k = RunKit.new({ n = 2, seed = seed })
			k:loud()
			k:put(1, 12, 5, 10)
			k:put(2, -12, 5, 10)
			k:step(20 + seed % 5)
			local w, h = k.w, k.w.host
			for _, p in w.list do
				p.rope, p.state, p.safe, p.down = nil, "house", k.now + 1000, nil
			end
			w.wheel.openAt = k.now
			for id = 1, 2 do
				k:put(id, id * 2, 5, 14)
				t.truthy(k:press(id, "sit"), "сел")
			end
			local x, z = h.x, h.z
			k:till("за ванной", 30, function()
				local d = Geo.distance(h.x, h.z, x, z)
				t.truthy(d < 3, `seed {seed}: прыгнул на {d} от {x} {z}, занят {h.act}`)
				x, z = h.x, h.z
				return h.onRail and h.s > 5
			end)
		end
	end)
	t.test("on the slip he keeps 12 to 20 studs behind and strikes every three seconds", function()
		for seed = 1, 6 do
			local k = RunKit.new({ n = 3, seed = seed })
			k:loud()
			for id = 1, 3 do
				k:put(id, 8, 0, 17)
				k:press(id, "sit")
			end
			k:step(22)
			local h = k.w.host
			open(k)
			for _, it in k.w.order do
				it.state = "tub"
			end
			local starts, near = {}, false
			while k.w.phase ~= "result" do
				k:tick()
				if h.onRail and k.w.phase == "finale" then
					local d = k.w.tub.s - h.s
					near = near or d <= 20
					if near then
						t.truthy(d >= 12 - 1e-6 and d <= 20.5, `seed {seed}: {d} studs behind`)
					end
					local a = h.attack
					if a and starts[#starts] ~= a.start then
						t.truthy(a.kind ~= "rope")
						table.insert(starts, a.start)
					end
				end
			end
			t.truthy(near, "never caught up")
			t.truthy(#starts >= 2, `seed {seed}: {#starts} attacks`)
			for i = 2, #starts do
				t.near(starts[i] - starts[i - 1], 3, 0.3)
			end
			t.eq(k.w.items.heart.state, "tub")
		end
	end)
	t.test("the gate is shut at the start of the loud part: whoever is outside comes in", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k:put(1, 0, -1, 40)
		k.w.loudReason = "gong"
		k:step(0.2)
		t.eq(Layout.roomAt(k.at[1].x, k.at[1].z), "hall")
	end)
	t.test("the pier is reached from the start of the rail", function()
		t.near(Tub.gateAt, 7)
		t.truthy(Geo.railLength(Layout.rail) == Tub.length)
	end)
end
