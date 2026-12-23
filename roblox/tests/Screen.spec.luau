--!strict
-- Кнопка, стрелка и скорость: то, что клиент считает по снимку.
local Config = require("../src/shared/core/Config")
local Guide = require("../src/shared/core/Guide")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Move = require("../src/shared/core/Move")
local Offer = require("../src/shared/core/Offer")
local Text = require("../src/shared/core/Text")
local RunKit = require("./RunKit")

local function near(k: any): any
	local pose = k.run:pose()
	local players = {}
	for id, p in k.at do
		players[tostring(id)] = { x = p.x, y = p.y, z = p.z }
	end
	return { host = { x = pose.x, z = pose.z }, players = players }
end

local function best(k: any, id: number): any
	local p = k.at[id]
	local o = Offer.best(k.run:snapshot(), id, p.x, p.y, p.z, k.now, near(k))
	if o then
		assert(Text.get("en", o.key) ~= o.key, `no text for {o.key}`)
	end
	return o
end

local function action(k: any, id: number): string
	local o = best(k, id)
	return if o then o.action else "none"
end

-- То, что предложила кнопка, сервер обязан принять.
local function accept(k: any, id: number, want: string)
	local o = best(k, id)
	assert(o and o.action == want, `expected {want}, got {if o then o.action else "none"}`)
	assert(k:press(id, o.action, o.arg), `the server refused {want}`)
	k:tick()
end

local function guide(k: any, id: number): string
	local p = k.at[id]
	local g = Guide.step(k.run:snapshot(), id, k.now, p.x, p.y, p.z, near(k))
	if g then
		assert(Text.get("en", g.key) ~= g.key, `no text for {g.key}`)
	end
	return if g then g.key else "none"
end

return function(t: any)
	t.test("quiet: take, put, tea, give, dive, heart, bell in turn", function()
		local k = RunKit.new({ newcomer = true })
		t.eq(action(k, 1), "none")
		k:phase("quiet")
		k:tick()
		t.eq(guide(k, 1), "guide.spoon")
		k:put(1, -26, 0, -20)
		accept(k, 1, "take")
		k.w.host.teach = nil
		t.eq(guide(k, 1), "guide.put")
		k:put(1, 8, 0, 17)
		accept(k, 1, "put")
		t.eq(guide(k, 1), "guide.grab")
		k:till("tea", Config.tea.first + 5, function()
			return k.w.tea.state == "ready"
		end)
		t.eq(guide(k, 1), "guide.tea")
		k:put(1, 5, 0, 2)
		accept(k, 1, "tea")
		t.eq(guide(k, 1), "guide.give")
		k:till("offer to give", 20, function()
			local h = k.w.host
			k.at[1].x, k.at[1].z = h.x + 5, h.z
			return action(k, 1) == "give" and k:press(1, "give")
		end)
		k:put(1, 12, 0, -10)
		k:till("yawn", 30, function()
			return action(k, 1) == "dive"
		end)
		t.eq(guide(k, 1), "guide.dive")
		accept(k, 1, "dive")
		t.eq(guide(k, 1), "guide.heart")
		t.eq(action(k, 1), "none")
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		t.eq(action(k, 1), "none", "no bell without the Heart")
		k:put(1, Layout.hold.origin.x, 0, 70)
		accept(k, 1, "swing")
		k:put(1, Hold.chest.x, 0, Hold.chest.z)
		accept(k, 1, "heart")
		t.eq(guide(k, 1), "guide.bell")
		k:put(1, Hold.pearls[2].x, 0, Hold.pearls[2].z)
		accept(k, 1, "pearl")
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		accept(k, 1, "bell")
		t.eq(action(k, 1), "none", "once is enough")
	end)
	t.test("polite comes first and vanishes when he no longer believes", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "spoon")
		k:pin(-14, 5, -math.pi / 2)
		k:put(1, 5, 0, 10)
		k:step(0.6)
		local o = best(k, 1)
		t.eq({ o.action, o.urgent }, { "polite", true } :: any)
		k.w.players[1].alarm.trust = false
		t.eq(action(k, 1), "none")
		k.w.players[1].alarm.trust = true
		accept(k, 1, "polite")
		t.eq(action(k, 1), "none", "he smiles with his hands behind his back")
	end)
	t.test("help with a large thing, cut the rope, pepper", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		k:put(2, 44, 0, -8)
		accept(k, 2, "help")
		t.eq(action(k, 2), "none")
		k:put(1, 8, 0, 17)
		k:put(2, 10, 0, 17)
		accept(k, 2, "put")
		t.eq(k.w.items.safe.state, "tub")

		k = RunKit.new({ n = 2 })
		k:loud()
		k:calm()
		k.w.players[1].rope = { finish = k.now + 2, need = 8, have = 0 }
		k.w.host.act, k.w.host.target = "reel", 1
		k:put(1, -14, 0, -4)
		k:put(2, -12, 0, -4)
		t.eq(action(k, 1), "struggle")
		accept(k, 2, "cut")
	end)
	t.test("the gong is the last choice", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:put(1, -22, 0, 6)
		accept(k, 1, "gong")
		t.eq(k.w.phase, "loud")
	end)
	t.test("loud: wheel, tub, row, one arrow at a time", function()
		local k = RunKit.new({})
		k:loud()
		k:calm()
		t.eq(guide(k, 1), "guide.wheel")
		k:put(1, 0, 17, -20)
		accept(k, 1, "wheel")
		t.eq(guide(k, 1), "none")
		t.eq(action(k, 1), "none")
		k:till("gate", 40, function()
			return k.w.wheel.openAt
		end)
		t.eq(guide(k, 1), "guide.tub")
		k:put(1, 9, 2, 17)
		accept(k, 1, "sit")
		k:step(0.3)
		t.eq(guide(k, 1), "guide.row")
		accept(k, 1, "row")
	end)
	t.test("with the gate shut loot comes before the seat", function()
		local k = RunKit.new({})
		k:loud()
		k:calm()
		k:take(1, "watch")
		k:put(1, 9, 0, 17)
		accept(k, 1, "put")
	end)
	t.test("walking speeds: loot, pairs, one person alone", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		local function speed(id: number, depth: number?): number
			return Move.speed(k.run:snapshot(), id, depth or 0, k.now)
		end
		t.eq(speed(1), Config.carry.empty)
		k:take(1, "spoon")
		t.eq(speed(1), Config.carry.small)
		k:press(1, "drop")
		k.w.items.helmet.state = "shelf"
		k:take(1, "helmet")
		t.eq(speed(1), Config.carry.medium)
		t.eq(speed(1, 9), 9)
		k:press(1, "drop")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		t.eq(speed(1), 4)
		t.eq(speed(1, 9), 4)
		k:put(2, 44, 0, -8)
		k:press(2, "help", "safe")
		t.eq({ speed(1), speed(2) }, { Config.carry.largeTogether, Config.carry.largeTogether })
		t.eq(speed(1, 9), 9)
		local one = RunKit.new({})
		one:phase("quiet")
		one.w.items.safe.state = "shelf"
		one:take(1, "safe")
		t.eq(Move.speed(one.run:snapshot(), 1, 0, one.now), 9)
	end)
	t.test("speed falls smoothly from the ankles to swimming", function()
		local k = RunKit.new({})
		k:phase("quiet")
		local s = k.run:snapshot()
		t.eq(Move.speed(s, 1, 1), Config.carry.empty)
		t.near(Move.speed(s, 1, 2.25), 13.5)
		t.eq(Move.speed(s, 1, 3.5), Config.carry.swimEmpty)
		t.eq(Move.speed(s, 99, 0), Config.carry.empty)
	end)
	t.test("smiling, lying, roped and caught people stand still", function()
		local k = RunKit.new({})
		k:phase("quiet")
		local p = k.w.players[1]
		local function speed(): number
			return Move.speed(k.run:snapshot(), 1, 0, k.now)
		end
		p.smile = k.now + 1
		t.eq(speed(), 0)
		p.smile = nil
		p.down = k.now + 1
		t.eq(speed(), 0)
		p.down = nil
		p.rope = { finish = k.now + 1, need = 8, have = 0 }
		t.eq(speed(), 0)
		p.rope = nil
		k.w.host.act, k.w.host.target = "take", 1
		t.eq(speed(), 0)
	end)
end
