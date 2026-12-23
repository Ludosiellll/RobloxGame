--!strict
-- Долгие случайные заходы: морж не проходит сквозь стены и мебель, не прыгает по комнате и не вертится волчком.
local Config = require("../src/shared/core/Config")
local Geo = require("../src/shared/core/Geo")
local Layout = require("../src/shared/core/Layout")
local Nav = require("../src/shared/core/Nav")
local RunKit = require("./RunKit")

local DT = 1 / 20

local function randomCrew(k: any, n: number, seed: number)
	local state = seed
	local function rnd(m: number): number
		state = state * 48271 % 2147483647
		return state % m + 1
	end
	k.onStep = function()
		for id = 1, n do
			local p, at = k.w.players[id], k.at[id]
			if p.alarm and rnd(12) == 1 then
				k:press(id, "polite")
			end
			if p.rope and rnd(3) == 1 then
				k:press(id, "struggle")
			end
			if p.state == "hold" then
				if rnd(60) == 1 then
					at.x, at.y, at.z = 395, 0, 60
					k:tickPress(id, "bell")
				end
				continue
			end
			if rnd(50) == 1 and p.state == "house" and p.down == nil then
				local it = Layout.items[rnd(12)]
				if p.holds == nil then
					at.x, at.y, at.z = it.x, it.y, it.z
					k:tickPress(id, "take", it.id)
				else
					local room = ({ "hall", "galley", "study", "bedroom", "hall", "hall" })[rnd(6)]
					local s = (Layout.landing :: any)[room][rnd(4)]
					at.x, at.y, at.z = s[1], 0, s[2]
				end
				if rnd(5) == 1 then
					at.x, at.y, at.z = -20 + rnd(40), 17, -20
				end
				if rnd(12) == 1 then
					k:tickPress(id, "tea")
					k:tickPress(id, "give")
				end
			end
		end
	end
end

-- Нажатие по месту, куда человек только что встал.
local function tickPress(self: any, id: number, action: string, arg: any)
	local p, at = self.w.players[id], self.at[id]
	p.x, p.y, p.z = at.x, at.y, at.z
	self.run:press(self.now, id, action, arg)
end

local function follow(t: any, k: any, name: string): { [string]: boolean }
	local h = k.w.host
	local x, z, yaw = h.x, h.z, h.yaw
	local acts: { [string]: boolean } = {}
	local before = h.act
	while k.w.phase ~= "result" do
		k:tick()
		acts[h.act] = true
		local where = `{name}: {h.act} at {string.format("%.1f %.1f", h.x, h.z)}, {k.w.phase} {math.floor(k.now - k.w.start)} s`
		local moved = Geo.distance(x, z, h.x, h.z)
		local top = if h.act == "ram" or before == "ram" then Config.attack.ram.speed elseif k.w.phase == "quiet" then Config.host.angryWalk else 24
		t.truthy(moved <= top * DT + 0.02, `{where}: jumped {moved}`)
		local turned = math.abs(Geo.angleDiff(yaw, h.yaw))
		t.truthy(turned <= Config.host.turnRate * DT + 1e-3, `{where}: spun {math.deg(turned)}`)
		t.truthy(h.y >= -15 and h.y <= 8, `{where}: height {h.y}`)
		if not h.onRail then
			for _, b in Nav.solids do
				local seated = h.seat > 0 and (b.id == "chair" or b.id == "chair-back")
				if not seated and not (b.id == "tub" and k.w.tub.s > 0) then
					local d = Geo.boxDistance(h.x, h.z, b)
					t.truthy(d >= Nav.clearance - 0.1, `{where}: {d} from {b.id}`)
				end
			end
		end
		x, z, yaw, before = h.x, h.z, h.yaw, h.act
	end
	return acts
end

return function(t: any)
	t.test("thirty random visits: he never enters a wall, never jumps, never spins", function()
		local seen: { [string]: boolean } = {}
		for seed = 1, 30 do
			local n = 1 + seed % 4
			local k = RunKit.new({ n = n, seed = seed * 977, level = 1 + seed % 5 })
			k.tickPress = tickPress
			randomCrew(k, n, seed * 31)
			k:phase("quiet")
			k.w.buttons = 99
			for act in follow(t, k, `visit {seed}`) do
				seen[act] = true
			end
		end
		for _, act in { "walk", "look", "chore", "stare", "take", "putback", "rage", "swim", "slam", "ram", "rope", "reel", "idle", "stun" } do
			t.truthy(seen[act], `never saw {act}`)
		end
	end)
	t.test("he always does something: no act lasts longer than it may", function()
		for seed = 1, 8 do
			local k = RunKit.new({ n = 2, seed = seed })
			k:phase("quiet")
			local h = k.w.host
			while k.w.phase == "quiet" do
				k:tick()
				-- самая длинная дорога, 117 стадов, и четыре поворота
				local limit = if h.act == "walk" then 117 / Config.host.walk + 3 elseif h.act == "chore" then 12 else 8
				t.truthy(k.now - h.start <= limit, `{h.act} lasts {k.now - h.start} s`)
			end
		end
	end)
	t.test("in deep water he stays in the hall", function()
		for seed = 1, 6 do
			local k = RunKit.new({ n = 3, seed = seed })
			k:loud()
			k:put(1, 46, 0, 2)
			k:put(2, -50, 0, -2)
			k:put(3, 0, 0, -30)
			while k.w.phase == "loud" do
				k:tick()
				-- к сороковой секунде вода поднялась до восьми
				if k.now - k.w.start > 40 and Layout.roomAt(k.w.host.x, k.w.host.z) then
					t.eq(Layout.roomAt(k.w.host.x, k.w.host.z), "hall", `seed {seed} at {k.now - k.w.start}`)
				end
			end
		end
	end)
	t.test("a step is cheap for four", function()
		local k = RunKit.new({ n = 4, seed = 3 })
		k.tickPress = tickPress
		randomCrew(k, 4, 5)
		k:phase("quiet")
		k.w.buttons = 99
		local spent, steps, worst = 0, 0, 0
		local snap = 0
		while k.w.phase ~= "result" do
			k.now += DT
			k.onStep(DT)
			local c = os.clock()
			k.run:step(k.now, k.at)
			local d = os.clock() - c
			spent += d
			worst = math.max(worst, d)
			steps += 1
			c = os.clock()
			k.run:snapshot()
			snap += os.clock() - c
			k:collect()
		end
		local mean = spent / steps * 1000
		print(string.format("  step %.3f ms on average, %.2f ms at worst, snapshot %.3f ms, %d steps", mean, worst * 1000, snap / steps * 1000, steps))
		t.truthy(mean < 0.3, `{mean} ms`)
	end)
end
