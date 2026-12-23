--!strict
-- Честность в команде: кто сколько стоит, кто считается, что бывает с чашкой, перечницей, уровнем и уроком новичка.
local Config = require("../src/shared/core/Config")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Move = require("../src/shared/core/Move")
local RunKit = require("./RunKit")

local PI = math.pi
local IDLE = Config.idle.time

local function yawning(o: any): any
	local k = RunKit.new(o)
	k:phase("quiet")
	k:tick()
	local h = k.w.host
	h.x, h.z, h.path, h.drink, h.act = 13.3, -8, {}, true, "walk"
	k.w.tea = { state = "drinking" }
	k:till("yawn", 6, function()
		return h.act == "yawn"
	end)
	return k
end

-- Первый внутри с Сердцем, морж занят делами.
local function glowing(o: any): any
	local k = yawning(o)
	k:put(1, 12, 0, -10)
	assert(k:press(1, "dive"), "dive refused")
	k:tick()
	k:put(1, Hold.chest.x, 0, Hold.chest.z)
	assert(k:press(1, "heart"), "heart refused")
	return k
end

-- Ловит человека id с ложкой: морж смотрит на него вдоль зала.
local function catch(k: any, id: number)
	local before = k:count("caught")
	local spoon = k.w.items.spoon
	spoon.state, spoon.by = "held", id
	k.w.players[id].holds, k.w.players[id].safe, k.w.players[id].teachAt = "spoon", nil, nil
	k.w.host.carry = {}
	k:put(id, 5, 0, 5)
	k:pin(-14, 5, -PI / 2)
	k:till("caught", 5, function()
		return k:count("caught") > before
	end)
	return k:last("caught").button
end

return function(t: any)
	-- ── Чашка и перечница ──
	t.test("a cup goes back to the kettle after twenty seconds in the hands", function()
		local k = RunKit.new({ n = 2 })
		k:step(Config.tea.first + 1)
		k:put(1, 5, 0, 2)
		t.eq(k:press(1, "tea"), true)
		k:put(1, 0, 0, 40)
		k:step(Config.carry.returnTime - 0.5)
		t.eq(k:view(1).holds, "tea")
		k:step(0.6)
		t.eq(k:view(1).holds, nil)
		t.eq(k.w.tea.state, "ready")
		k:put(2, 5, 0, 2)
		t.eq(k:press(2, "tea"), true)
	end)
	t.test("the pepper pot: only while the belly glows, from the table, with empty hands", function()
		local k = yawning({ n = 3 })
		local at = Layout.spots.pepper
		k:put(2, at.x, 0, at.z + 2)
		t.eq(k:press(2, "pot"), false, "too early")
		k:put(1, 12, 0, -10)
		k:press(1, "dive")
		k:tick()
		k:put(1, Hold.chest.x, 0, Hold.chest.z)
		k:press(1, "heart")
		t.eq(k.run:snapshot().pepper, { state = "table" })
		k:put(3, 30, 0, 15)
		t.eq(k:press(3, "pot"), false, "too far")
		t.eq(k:press(2, "pot"), true)
		t.eq(k:view(2).holds, "pepper")
		t.eq(k.run:snapshot().pepper, { state = "held", by = 2 })
		k:put(3, at.x, 0, at.z + 2)
		t.eq(k:press(3, "pot"), false, "there is one pot")
		t.eq(Move.speed(k.run:snapshot(), 2, 0, k.now), Config.carry.small)
		k:press(2, "drop")
		t.eq(k.run:snapshot().pepper.state, "table")
		k:press(2, "pot")
		k:step(Config.carry.returnTime + 0.1)
		t.eq(k:view(2).holds, nil)
		t.eq(k.run:snapshot().pepper.state, "table")
	end)
	t.test("pepper on the walrus needs the pot in the hands and leaves them empty", function()
		local k = glowing({ n = 2 })
		local h, at = k.w.host, Layout.spots.pepper
		k:put(2, h.x - 5, 0, h.z)
		t.eq(k:press(2, "pepper"), false, "no pot")
		k:put(2, at.x, 0, at.z + 2)
		k:press(2, "pot")
		k:put(2, h.x - 5, 0, h.z)
		t.eq(k:press(2, "pepper"), true)
		t.eq(k:view(2).holds, nil)
		t.eq(k.run:snapshot().pepper.state, "table")
		k:phase("loud", 6)
	end)
	t.test("the Heart is gone from inside: the pot goes back at once", function()
		local k = glowing({ n = 2 })
		k:put(2, Layout.spots.pepper.x, 0, Layout.spots.pepper.z + 2)
		k:press(2, "pot")
		k.run:leave(k.now, 1)
		k:tick()
		t.eq(k:view(2).holds, nil)
		t.eq(k.w.pepper.state, "table")
	end)
	t.test("the snapshot counts those who dived", function()
		local k = yawning({ n = 3 })
		t.eq(k.run:snapshot().tea.divers, 0)
		for id = 1, 2 do
			k:put(id, 12, 0, -10)
			k:press(id, "dive")
			t.eq(k.run:snapshot().tea.divers, id)
		end
		k:till("the yawn is over", 8, function()
			return k.w.host.act ~= "yawn"
		end)
		t.eq(k.run:snapshot().tea.divers, 0)
	end)

	-- ── Пуговицы ──
	t.test("one person cannot burn all the buttons of a crew", function()
		for n = 2, 4 do
			local k = RunKit.new({ n = n })
			k:phase("quiet")
			local limit, paid = Config.gaze.buttonsPerPlayer[n], 0
			for _ = 1, 4 do
				paid += if catch(k, 1) then 1 else 0
				k:step(Config.gaze.oneButtonPerPlayer)
				k.w.finish = k.now + 100
			end
			t.eq(paid, limit, `{n} players`)
			t.eq(k.w.buttons, 3 - limit)
			t.eq(k.w.phase, "quiet")
			t.eq(catch(k, 2), true, "another one still pays")
		end
	end)
	t.test("alone all three are yours to lose", function()
		local k = RunKit.new({})
		k:phase("quiet")
		for _ = 1, 3 do
			t.eq(catch(k, 1), true)
			k:step(1)
			if k.w.phase == "quiet" then
				k:step(Config.gaze.oneButtonPerPlayer)
			end
		end
		t.eq(k:last("loud").reason, "buttons")
	end)
	t.test("a reset during the alarm is the same as being caught", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k:take(1, "spoon")
		k:pin(-14, 5, -PI / 2)
		k:put(1, 5, 0, 5)
		k:till("alarm", 2, function()
			return k:view(1).alarm
		end)
		k.run:fell(k.now, 1)
		k:collect()
		t.eq(k:count("caught", { id = 1, button = true }), 1)
		t.eq(k.w.buttons, 2)
		t.eq(k:view(1).state, "moving")
		k:till("he takes the spoon home", 20, function()
			return k.w.items.spoon.state == "shelf"
		end)
		t.eq(k:view(1).state, "house")
		k:take(1, "watch")
		k.run:fell(k.now, 1)
		t.eq(k.w.buttons, 2, "without the alarm it is free")
	end)
	t.test("a reset of one of two carriers: he still comes for the thing", function()
		for _, who in { 1, 2 } do
			local k = RunKit.new({ n = 2 })
			k:phase("quiet")
			k.w.items.safe.state = "shelf"
			k:take(1, "safe")
			k:put(2, 44, 0, -8)
			k:press(2, "help", "safe")
			k:pin(-14, 5, -PI / 2)
			k:put(1, 5, 0, 5)
			k:put(2, 9, 0, 5)
			k:till("alarm", 2, function()
				return k:view(1).alarm
			end)
			k.run:fell(k.now, who)
			t.eq(k.w.buttons, 2)
			k:till("the safe is his again", 6, function()
				return k.w.items.safe.state == "host"
			end)
			t.eq({ k:view(1).holds, k:view(2).holds }, {})
		end
	end)
	t.test("the helper may put the large thing into the tub, both hands are free then", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		k:put(2, 44, 0, -8)
		k:press(2, "help", "safe")
		k:put(1, 8, 0, 17)
		k:put(2, 9, 0, 17)
		t.eq(k:press(2, "put"), true)
		t.eq({ k:view(1).holds, k:view(2).holds }, {})
		t.eq(k.w.items.safe.state, "tub")
	end)

	-- ── Отошедшие ──
	t.test("who stands still and presses nothing for fifteen seconds is not counted for a while", function()
		local k = RunKit.new({ n = 3 })
		k:phase("quiet")
		k.still = { [2] = true, [3] = true }
		local function active(): number
			return k.run:snapshot().run.active
		end
		k:step(IDLE - 1)
		t.eq(active(), 3)
		k:step(1.2)
		t.eq(active(), 1)
		k:put(1, -22, 0, 6)
		k:press(1, "gong")
		t.eq(k.run:snapshot().run.gong.need, 1)
		k:put(2, 3, 0, 32)
		t.eq(active(), 2, "a step and he is back")
		k:press(3, "ping")
		t.eq(active(), 3, "a press too")
		t.eq(k.w.count, 3)
	end)
	t.test("the wheel, the tub and the heavy load do not wait for the absent", function()
		local k = RunKit.new({ n = 2 })
		k:loud()
		k:calm()
		k.still = { [2] = true }
		k:step(IDLE + 1)
		k:put(1, 0, 17, -20)
		k:press(1, "wheel", true)
		k:till("gate", Config.loud.wheelTime[1] + 1, function()
			return k.w.wheel.openAt
		end)
		k:put(1, 8, 2, 17)
		k:press(1, "sit")
		k:step(0.2)
		t.eq(k.w.tub.state, "sailing", "no three seconds for one who sleeps")
		k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		t.eq(Move.speed(k.run:snapshot(), 1, 0, k.now), Config.carry.largeAloneInTeam)
		k.run:leave(k.now, 2)
		t.eq(Move.speed(k.run:snapshot(), 1, 0, k.now), Config.carry.largeSolo)
	end)
	t.test("sitting in the tub and turning the wheel is not idling", function()
		local k = RunKit.new({ n = 3 })
		k:loud()
		k:calm()
		k.w.finish = k.now + 600
		k.w.wheel.freeAt = k.now + 500
		k:put(1, 8, 0, 17)
		k:press(1, "sit")
		k:put(2, 0, 17, -20)
		k:press(2, "wheel", true)
		k.still = { true, true, true } :: any
		k:step(IDLE + 2)
		t.eq(k.run:snapshot().run.active, 2)
	end)

	-- ── Уровень ──
	t.test("the level is chosen on the result screen only, as high as half of those present have open", function()
		for _, case in { { { 1, 5 }, 5 }, { { 1, 1, 5 }, 1 }, { { 1, 3, 5 }, 3 }, { { 1, 2, 3, 4 }, 3 }, { { 4 }, 4 } } :: { any } do
			local k = RunKit.new({ n = #case[1], each = case[1] })
			t.eq(k.run:snapshot().run.cap, case[2])
			t.eq(k:press(1, "level", 1), false, "not at the door")
			k:loud()
			k:phase("result", 90)
			t.eq(k:press(1, "level", case[2] + 1), false)
			t.eq(k:press(1, "level", case[2]), true, "anyone may choose")
			t.eq(k.run:snapshot().run.next, case[2])
		end
	end)
	t.test("whoever had it open leaves: the next level comes down with the cap", function()
		local k = RunKit.new({ n = 2, each = { 1, 4 } })
		k:loud()
		k:phase("result", 90)
		k:press(1, "level", 4)
		k.run:leave(k.now, 2)
		t.eq({ k.run:snapshot().run.cap, k.run:snapshot().run.next }, { 1, 1 })
		k.run:join(k.now, { id = 5, name = "p5", newcomer = false, unlocked = 3 })
		t.eq(k.run:snapshot().run.cap, 3)
		k:press(1, "level", 3)
		k.run:join(k.now, { id = 6, name = "p6", newcomer = true })
		t.eq({ k.run:snapshot().run.cap, k.run:snapshot().run.next }, { 1, 1 }, "two of three have only the first one")
	end)

	-- ── Первый урок ──
	t.test("the first lesson waits until he can see the newcomer", function()
		local k = RunKit.new({ newcomer = true })
		k:phase("quiet")
		k:take(1, "spoon")
		k:pin(-48, -8, PI / 2)
		k:put(1, 14, 0, 14)
		k:step(5)
		t.eq(k:count("alarm"), 0)
		t.eq(k.w.host.act, "chore", "behind a wall there is nobody to teach")
		k:pin(-10, 6, PI / 2)
		k:step(0.2)
		t.eq({ k.w.host.act, k.w.host.target }, { "look", 1 } :: any)
		k:till("alarm", 3, function()
			return k:count("alarm") > 0
		end)
	end)
	t.test("the lesson is kept for the next thing if he got the first one past", function()
		local k = RunKit.new({ newcomer = true })
		k:phase("quiet")
		k:take(1, "spoon")
		k:pin(-48, -8, PI / 2)
		k:put(1, 8, 0, 17)
		k:press(1, "put")
		k:step(3)
		k:pin(-10, 6, PI / 2)
		k:step(1)
		t.eq(k.w.host.act, "chore")
		k:take(1, "watch")
		k:put(1, 14, 0, 14)
		k:step(0.2)
		t.eq(k.w.host.act, "look")
	end)
	t.test("each newcomer gets his own lesson, but not one who has already been noticed", function()
		local k = RunKit.new({ n = 2, newcomer = true })
		k:phase("quiet")
		k:pin(-48, -8, PI / 2)
		k:take(1, "spoon")
		k:take(2, "watch")
		k:put(1, 14, 0, 14)
		k:put(2, 14, 0, 10)
		k:step(1.5)
		k.w.players[2].stats.alarms = 1
		k:pin(-10, 6, PI / 2)
		k:step(0.2)
		t.eq(k.w.host.target, 1)
		t.eq({ k.w.players[1].teachAt, k.w.players[2].teachAt ~= nil }, { nil, true } :: any)
	end)
end
