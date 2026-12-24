--!strict
local Cycle = require("../src/shared/core/Cycle")

return function(t: any)
	t.test("круг 12 минут: босс, тишина, турнир, ночь", function()
		local z = 720 * 2453000
		for _, x in { { 0, "boss", 180 }, { 179.9, "boss", 180 }, { 180, "calm", 360 }, { 360, "tour", 570 }, { 569, "tour", 570 }, { 570, "night", 720 }, { 719.9, "night", 720 }, { 720, "boss", 900 } } :: { any } do
			local c = Cycle.at(z + x[1])
			t.eq(c.phase, x[2], tostring(x[1]))
			t.eq(c.till - z, x[3])
		end
	end)
	t.test("за 8 кругов выходят все 8 боссов, подряд один и тот же не бывает", function()
		local was = 0
		for lap = 1000, 1200 do
			local seen, n = {}, 0
			for i = 0, 7 do
				local b = Cycle.at((lap * 8 + i) * 720).boss
				t.truthy(b ~= was and b >= 1 and b <= 8)
				was = b
				if not seen[b] then
					seen[b] = true
					n += 1
				end
			end
			t.eq(n, 8)
		end
	end)
	t.test("слабость, правило и торговец в своих пределах и меняются", function()
		local weak, rule, dealer = {}, {}, {}
		for i = 1, 400 do
			local c = Cycle.at(1.7e9 + i * 720, 8, 3, 12)
			weak[c.weak], rule[c.rule], dealer[c.dealer] = true, true, true
		end
		t.eq({ #weak, #rule, #dealer }, { 3, 12, 6 })
	end)
	t.test("шанс джейлбрейка за день меняется не больше чем на 5 % и живёт в 40–90 %", function()
		local moved = false
		for _, base in { 0.45, 0.7, 0.85 } do
			for _, key in { "grandma", "please", "nolimit" } do
				local was = Cycle.chance(key, base, 20000)
				for d = 20001, 20400 do
					local c = Cycle.chance(key, base, d)
					t.truthy(c >= 0.4 and c <= 0.9 and math.abs(c - was) < 0.0501, `{key} {was} → {c}`)
					moved = moved or c ~= was
					was = c
				end
			end
		end
		t.truthy(moved)
	end)
	t.test("в сводке дня есть и заплатка, и дыра", function()
		local list = {}
		for i = 1, 14 do
			list[i] = { key = `j{i}`, chance = 0.7 }
		end
		for d = 20000, 20100 do
			local worse, better = Cycle.news(list, d)
			t.truthy(worse and worse.change < 0 and better and better.change > 0)
		end
	end)
	t.test("номера дня разные", function()
		local a = Cycle.some(5, 4, 14)
		t.eq(a, Cycle.some(5, 4, 14))
		t.eq(#a, 4)
		local seen = {}
		for _, i in a do
			t.truthy(not seen[i])
			seen[i] = true
		end
		t.eq(#Cycle.some(5, 4, 2), 2)
	end)
end
