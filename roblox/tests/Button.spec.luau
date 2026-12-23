--!strict
-- Кнопка обещает только то, что сервер сделает; стрелка ведёт туда, куда можно дойти.
local Config = require("../src/shared/core/Config")
local Guide = require("../src/shared/core/Guide")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Offer = require("../src/shared/core/Offer")
local RunKit = require("./RunKit")
local Text = require("../src/shared/core/Text")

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
	assert(o == nil or Text.get("ru", o.key) ~= o.key, "no text for the button")
	return o
end

local function action(k: any, id: number): string
	local o = best(k, id)
	return if o then o.action else "none"
end

local function accept(k: any, id: number, want: string)
	local o = best(k, id)
	assert(o and o.action == want, `expected {want}, got {if o then o.action else "none"}`)
	assert(k:press(id, o.action, o.arg), `the server refused {want}`)
	k:tick()
end

local function guide(k: any, id: number): string
	local p = k.at[id]
	local g = Guide.step(k.run:snapshot(), id, k.now, p.x, p.y, p.z, near(k))
	assert(g == nil or Text.get("ru", g.key) ~= g.key, "no text for the arrow")
	return if g then g.key else "none"
end

return function(t: any)
	t.test("the gong is offered once to each and not before it works", function()
		local k = RunKit.new({ n = 3 })
		k:phase("quiet")
		k:put(1, -22, 0, 6)
		if k.now - k.w.start < Config.gong.minTime then
			t.eq(action(k, 1), "none", "too early")
			k:step(Config.gong.minTime)
		end
		k:put(2, -24, 0, 6)
		accept(k, 1, "gong")
		t.eq(action(k, 1), "none", "he has struck already")
		accept(k, 2, "gong")
		t.eq(k.w.phase, "loud")
	end)
	t.test("no dead dive button: two are inside, the third gets neither a button nor an arrow", function()
		local k = RunKit.new({ n = 3, newcomer = true })
		k:phase("quiet")
		for id = 1, 3 do
			k:put(id, 12, 0, -10)
		end
		k.w.tea.state = "drinking"
		k.w.host.act, k.w.host.start, k.w.host.finish = "yawn", k.now, k.now + 6
		accept(k, 1, "dive")
		t.eq({ action(k, 2), guide(k, 2) }, { "dive", "guide.dive" })
		accept(k, 2, "dive")
		t.eq(action(k, 3), "none")
		t.truthy(guide(k, 3) ~= "guide.dive")
	end)
	t.test("the cup is offered to him only when he takes it", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k:pin(-14, 5, 0)
		k.w.players[1].holds, k.w.players[1].tookAt = "tea", k.now
		k.w.tea = { state = "held", by = 1 }
		k:put(1, -19, 0, 5)
		t.eq(action(k, 1), "give")
		k.w.host.alarmAt = k.now
		t.eq({ action(k, 1), k:press(1, "give") }, { "none", false } :: any)
		k.w.host.alarmAt = nil
		k.w.host.carry = { "watch" }
		t.eq({ action(k, 1), k:press(1, "give") }, { "none", false } :: any)
		k.w.host.carry = {}
		accept(k, 1, "give")
	end)
	t.test("the belly glows: everyone is led to the pepper pot and then to him", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k:pin(14, 6, 0)
		k.w.players[1].state = "hold"
		k.w.players[1].holdFinish = k.now + 40
		k:put(1, Hold.chest.x, 0, Hold.chest.z)
		k:press(1, "heart")
		k:put(2, -5, 0, 14)
		t.eq(guide(k, 2), "guide.pot")
		k:put(2, -5, 0, 2)
		accept(k, 2, "pot")
		t.eq(guide(k, 2), "guide.pepper")
		k:put(2, 9, 0, 6)
		accept(k, 2, "pepper")
	end)
	t.test("the arrow climbs: the nearer staircase, the landing, then the wheel", function()
		local k = RunKit.new({})
		k:loud()
		k:calm()
		local function step(x: number, y: number, z: number): any
			local g = Guide.step(k.run:snapshot(), 1, k.now, x, y, z, near(k)) :: any
			return { g.key, math.round(g.x), math.round(g.z) }
		end
		t.eq(step(-10, 0, 5), { "guide.stairs", -29, 22 })
		t.eq(step(10, 0, 5), { "guide.stairs", 29, 22 })
		t.eq(step(29, 1.4, 22), { "guide.stairs", 29, -2 })
		t.eq(step(29, 12, 7), { "guide.stairs", 29, -2 })
		t.eq(step(29, 0, 7), { "guide.stairs", 29, 22 }, "under the stairs")
		t.eq(step(29, 17, -2), { "guide.wheel", 0, -20 })
		k:step(45)
		local at = step(20, 3, 10)
		t.eq({ at[1], at[2] }, { "guide.stairs", 29 } :: any)
		t.truthy(at[3] < 16, "the lower steps are under water")
	end)
	t.test("the compass is upstairs: the arrow takes a newcomer round by the stairs", function()
		local k = RunKit.new({ newcomer = true })
		k:phase("quiet")
		for _, it in k.w.order do
			it.state = if it.id == "compass" or it.id == "heart" then it.state else "tub"
		end
		k:put(1, -6, 0, -20)
		t.eq(guide(k, 1), "guide.stairs")
		k:put(1, -29, 17, -4)
		t.eq(guide(k, 1), "guide.grab")
		k:put(1, -6, 17, -19)
		accept(k, 1, "take")
	end)
	t.test("whatever the button offers, the server does", function()
		local places: { { number } } = { { 5, 0, 2 }, { -5, 0, 2 }, { 0, 17, -20 }, { -22, 0, 6 }, { 8, 0, 17 }, { 12, 0, -10 } }
		for _, it in Layout.loot do
			table.insert(places, { it.x, it.y, it.z })
		end
		for _, f in Layout.favours do
			table.insert(places, { f.x, 0, f.z })
		end
		local inside = { { Hold.chest.x, 0, Hold.chest.z }, { Hold.bell.x, 0, Hold.bell.z } }
		local done: { [string]: number } = {}
		for seed = 1, 10 do
			local k = RunKit.new({ n = 1 + seed % 4, seed = seed })
			local rng = seed
			local function rnd(n: number): number
				rng = (rng * 1103515245 + 12345) % 2147483648
				return rng // 65536 % n + 1
			end
			k:phase("quiet")
			local guard = 0
			while k.w.phase ~= "result" and guard < 900 do
				guard += 1
				for id in k.at do
					local p = k.w.players[id]
					local to: { number }? = nil
					if p.move ~= nil or p.turning then
						to = nil
					elseif k.w.phase == "loud" and p.state == "house" and rnd(3) == 1 then
						to = if k.w.wheel.openAt then { 8, 0, 17 } else { 0, 17, -20 }
					elseif p.state == "hold" then
						to = inside[if rnd(20) == 1 then 2 else 1]
					elseif p.state == "house" then
						to = places[rnd(#places + 8)] or { k.w.host.x + 5, 0, k.w.host.z }
						if k.w.players[id].holds == "pepper" then
							to = { k.w.host.x + 5, 0, k.w.host.z }
						elseif k.run:snapshot().host.belly then
							k:press(id, "drop")
							to = { Layout.spots.pepper.x, 0, 2 }
						end
					end
					if to and p.rope == nil then
						k:put(id, to[1], to[2], to[3])
					end
					local o = best(k, id)
					-- гонг жмут редко, иначе тихая часть кончится сразу
					if o and (o.action ~= "gong" or rnd(12) == 1) then
						t.truthy(k:press(id, o.action, o.arg), `seed {seed}: refused {o.action}`)
						done[o.action] = (done[o.action] or 0) + 1
					end
				end
				k:step(0.15)
			end
		end
		for _, name in { "take", "put", "tea", "give", "dive", "heart", "bell", "fetch", "serve", "pot", "pepper", "gong", "polite", "wheel", "sit", "row", "struggle" } do
			t.truthy(done[name], `never offered: {name}`)
		end
	end)
end
