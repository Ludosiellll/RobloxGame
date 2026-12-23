--!strict
-- Заход целиком: люди ходят с настоящей скоростью и жмут то, что предлагает большая кнопка.
local Geo = require("../src/shared/core/Geo")
local Guide = require("../src/shared/core/Guide")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Move = require("../src/shared/core/Move")
local Offer = require("../src/shared/core/Offer")
local Water = require("../src/shared/core/Water")
local RunKit = require("./RunKit")

local function tubAt(k: any): any
	return Geo.railAt(Layout.rail, k.w.tub.s)
end

-- Куда идти в тихой части: первый носит чай и ныряет, остальные носят вещи.
local function quietGoal(k: any, s: any, id: number, p: any): any
	local at = k.at[id]
	if p.holds == "tea" then
		return k.w.host
	elseif p.holds then
		return tubAt(k)
	end
	if id == 1 then
		if s.host.act == "sip" or s.host.act == "yawn" then
			return Layout.spots.chairMouth
		elseif s.tea.state == "ready" then
			return Layout.spots.kettle
		end
	end
	local best, bestD = nil, math.huge
	for name, it in s.items do
		if it.state == "shelf" and name ~= "heart" then
			local d = Geo.distance(at.x, at.z, it.x, it.z)
			if d < bestD then
				best, bestD = it, d
			end
		end
	end
	return best or { x = -20 + id * 8, z = 9 }
end

local function drive(k: any, n: number)
	local wait: { [number]: number } = {}
	k.onStep = function(dt: number)
		local players = {}
		for id = 1, n do
			players[tostring(id)] = k.at[id]
		end
		local near = { host = k.run:pose(), players = players }
		for id = 1, n do
			local s = k.run:snapshot()
			local p, at = s.players[tostring(id)], k.at[id]
			local offer = Offer.best(s, id, at.x, at.y, at.z, k.now, near)
			if offer and offer.action ~= "gong" and offer.action ~= "stand" and k.now >= (wait[id] or 0) then
				assert(k:press(id, offer.action, offer.arg) or offer.action == "give" or offer.action == "swing", `refused {offer.action}`)
				wait[id] = k.now + (if offer.action == "struggle" then 0.15 else 0.35)
			end
			local goal: any
			if p.state == "hold" or s.run.phase == "loud" or s.run.phase == "finale" then
				goal = Guide.step(s, id, k.now, at.x, at.y, at.z, near)
			elseif s.run.phase == "quiet" then
				goal = quietGoal(k, s, id, p)
			else
				goal = { x = 0, z = 10 }
			end
			local inHold = Hold.inside(at.x)
			local depth = if inHold then 0 else math.max(0, Water.at(s.water, k.now, at.x, at.z))
			local speed = Move.speed(s, id, depth, k.now)
			if goal and p.state ~= "moving" then
				local dx, dz = goal.x - at.x, goal.z - at.z
				local d = math.sqrt(dx * dx + dz * dz)
				if d > 1 then
					local go = math.min(d, speed * dt)
					at.x += dx / d * go
					at.z += dz / d * go
				end
				if not inHold then
					at.y = if goal.key == "guide.wheel" and d < 25 then 17 else depth - math.min(depth, 3.2)
				end
			end
			if p.turning then
				at.y = 17
			end
		end
	end
end

return function(t: any)
	for _, n in { 1, 2, 4 } do
		t.test(`the whole visit for {n}: door, theft, tea, dive, Heart, bell, sneeze, wheel, tub, pier`, function()
			local wins, longest, best = 0, 0, 0
			for seed = 1, 8 do
				local k = RunKit.new({ n = n, seed = seed * 101 })
				local opened = k.now
				drive(k, n)
				k:phase("result", 330)
				local r = k.w.result
				longest = math.max(longest, k.now - opened)
				if r.win then
					wins += 1
					best = math.max(best, #r.items)
					local must = { "take", "put", "loud", "wheelFree", "gate", "attack", "result" }
					-- третья пуговица может кончить тихую часть раньше чая
					if k:last("loud").reason ~= "buttons" then
						table.move({ "teaReady", "give", "yawn" }, 1, 3, #must + 1, must)
					end
					for _, name in must do
						t.truthy(k:count(name) > 0, `seed {seed}: no {name}`)
					end
					local spent = k.now - opened
					t.truthy(spent > 60 and spent < 300, `{spent} s`)
				end
				if k:last("loud").reason == "heart" then
					local order = {}
					for _, e in k.events do
						if e.k == "bell" or e.k == "inhale" or e.k == "sneeze" or e.k == "loud" then
							table.insert(order, e.k)
						end
						if e.k == "loud" then
							break
						end
					end
					t.eq({ order[#order - 3], order[#order - 2], order[#order - 1], order[#order] }, { "bell", "inhale", "sneeze", "loud" })
				end
			end
			t.truthy(wins >= 2, `{wins} wins of 8`)
			print(`  {n} players: {wins} of 8 escaped, longest visit {math.round(longest)} s, best tub {best} things`)
		end)
	end
	t.test("a new visit starts clean", function()
		local k = RunKit.new({ n = 2, seed = 9 })
		k:loud()
		k:phase("result", 90)
		local again = RunKit.new({ n = 2, seed = 10, again = true, level = 2 })
		local s = again.run:snapshot()
		t.eq(s.run.phase, "door")
		t.eq(s.items.spoon.state, "shelf")
		t.eq(s.items.safe.state, "locked")
		t.eq(s.wheel.progress, 0)
		t.eq(s.result, nil)
		t.eq(again:count("move", { how = "join" }), 2)
	end)
end
