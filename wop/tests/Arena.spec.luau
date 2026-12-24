--!strict
-- Постановка боя: каждый вариант каждой пары приказов обязан ударить один раз, вовремя, и не вывести бойца с площадки.
local Moves = require("../src/client/Fight/Moves") :: any

local NEAR = { "melee", "slash", "slam", "kick", "bite", "charge" }
local FAR = { "shot", "throw", "beam", "cast", "swarm" }
local BEATS = { hit = "dodge", guard = "hit", dodge = "guard" }

local function body(x: number, kind: string, size: number?, still: boolean?): any
	local k = size or 1
	return { x = x, z = 0, r = 0.8 * k, h = 3 * k, kind = kind, far = Moves.FAR[kind] == true, still = still }
end

-- все сочетания: кто победил, чем бьют, кто крупнее
local function each(fn: (win: number, orders: { string }, b: { any }, pick: number, name: string) -> ())
	local kinds = table.clone(NEAR)
	table.move(FAR, 1, #FAR, #kinds + 1, kinds)
	for _, order in { "hit", "guard", "dodge" } do
		for win = 0, 2 do
			for _, p in kinds do
				for _, q in { "melee", "shot", "beam", "swarm" } do
					for _, size in { 0.65, 1.6 } do
						local orders = { order, order }
						if win > 0 then
							orders[3 - win] = BEATS[order]
						end
						local b = { body(-2.6, p, size), body(2.6, q, 1.3) }
						for pick = 1, Moves.count(win, orders, b) do
							fn(win, orders, b, pick, `{order} {win} {p}/{q} ×{size} №{pick}`)
						end
					end
				end
			end
		end
	end
end

return function(t: any)
	t.test("победа бьёт ровно один раз и вовремя", function()
		each(function(win, orders, b, pick, name)
			local plan = Moves.plan(win, orders, b, pick)
			local n = { 0, 0 }
			for _, s in plan.steps do
				if s.k == "hit" then
					n[s.who] += 1
				end
				t.truthy(s.t >= 0 and s.t < 1.3, name .. " время " .. s.k)
			end
			if win > 0 then
				t.eq(n[win], 1, name .. " удар победителя")
				t.eq(n[3 - win], 0, name .. " проигравший не ранит")
				t.truthy(plan.hit >= 0.25 and plan.hit <= 0.8, name .. " удар в " .. plan.hit)
			elseif orders[1] ~= "guard" then
				t.eq(n[1], 1, name)
				t.eq(n[2], 1, name)
			else
				t.eq(n[1] + n[2], 0, name)
			end
			t.truthy(plan.done <= 1.6, name .. " длина " .. plan.done)
		end)
	end)
	t.test("никто не выходит за поле", function()
		each(function(win, orders, b, pick, name)
			for _, s in Moves.plan(win, orders, b, pick).steps do
				if s.x then
					t.truthy(math.abs(s.x) <= Moves.X + 2 and math.abs(s.z or 0) <= Moves.Z, name .. ` {s.k} {s.x}`)
				end
				if s.k == "go" then
					t.truthy(math.abs(s.x) <= Moves.X, name)
				end
			end
		end)
	end)
	t.test("проигравший падает на свою сторону", function()
		each(function(win, orders, b, pick, name)
			if win == 0 then
				return
			end
			local foe, last = 3 - win, nil
			for _, s in Moves.plan(win, orders, b, pick).steps do
				if s.who == foe and s.k == "go" then
					last = s.x
				end
			end
			if last then
				t.truthy(last * b[foe].x > 0 or orders[win] == "guard", `{name}: {last}`)
			end
		end)
	end)
	t.test("на каждую пару не меньше двух вариантов", function()
		for _, order in { "hit", "guard", "dodge" } do
			for win = 0, 2 do
				local orders = { order, order }
				if win > 0 then
					orders[3 - win] = BEATS[order]
				end
				for _, k in { "melee", "shot" } do
					t.truthy(Moves.count(win, orders, { body(-2.6, k), body(2.6, k) }) >= 2, `{order} {win} {k}`)
				end
			end
		end
	end)
	t.test("сидящий в клетке не сходит с места", function()
		local b = { body(-2.6, "slash"), body(2.6, "melee", 1, true) }
		for _, s in Moves.plan(1, { "dodge", "guard" }, b, 1).steps do
			t.truthy(not (s.who == 2 and s.k == "go"), "двигается")
		end
	end)
end
