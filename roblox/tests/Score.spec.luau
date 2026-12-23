--!strict
local Config = require("../src/shared/core/Config")
local Layout = require("../src/shared/core/Layout")
local Score = require("../src/shared/core/Score")

local function finish(o: any): any
	local f = { win = true, items = {}, heartFull = false, pearls = 0, aboard = 1, count = 1, bonus = false, level = 1 }
	for k, v in o do
		(f :: any)[k] = v
	end
	return Score.finish(f)
end

local EIGHT = { "spoon", "watch", "sextant", "whistle", "teatin", "bottleship", "accordion", "helmet" }

return function(t: any)
	t.test("the whole house is worth 330, the Heart is dearer than anything", function()
		local all = table.clone(EIGHT)
		for _, id in { "harpoon", "bell", "figurehead", "safe" } do
			table.insert(all, id)
		end
		t.eq(Score.sum(all, false, 0), 330)
		table.insert(all, "heart")
		t.eq(Score.sum(all, true, 0), 330 + Config.prices.heart)
		t.eq(Score.sum(all, false, 0), 330 + Config.prices.heartLoud, "a Heart taken after being swallowed is cheaper")
		t.eq(Score.sum({}, false, 3), 60)
	end)
	t.test("a win pays everyone in full and ten per cent for each aboard", function()
		t.eq(finish({ items = { "safe", "bottleship", "helmet" }, aboard = 1 }).coins, 121)
		t.eq(finish({ items = { "safe", "bottleship", "helmet" }, aboard = 4 }).coins, 154)
	end)
	t.test("a loss pays a third and nobody gets less than ten", function()
		t.eq(finish({ win = false, items = { "safe" } }).coins, 20)
		t.eq(finish({ win = false }).coins, 10)
		t.eq(finish({ win = true, aboard = 0 }).coins, 10)
	end)
	t.test("the gong gives a quarter more, levels multiply", function()
		t.eq(finish({ items = { "safe" }, aboard = 0, bonus = true }).coins, 75)
		t.eq(finish({ items = { "safe" }, aboard = 0, level = 2 }).coins, 90)
		t.eq(finish({ items = { "safe" }, aboard = 0, level = 5 }).coins, 240)
	end)
	t.test("stars: escape, own Heart, enough things for the crew", function()
		-- сами числа подбирают по прогону ботов, проверка держится за правило
		for n = 1, Config.maxPlayers do
			local house = {}
			for _, it in Layout.loot :: { any } do
				if (it.from or 1) <= n then
					table.insert(house, it.id)
				end
			end
			local need = Config.score.starItems[n]
			t.truthy(need <= #house, `{n} players: {need} of {#house}`)
			t.truthy(n == 1 or need > Config.score.starItems[n - 1], "a bigger crew carries more")
			t.eq(finish({ items = table.move(house, 1, need, 1, {}), count = n }).stars, { true, false, true })
			t.eq(finish({ items = table.move(house, 1, need - 1, 1, {}), count = n }).stars, { true, false, false })
		end
		t.eq(finish({ items = { "heart" }, heartFull = true }).stars, { true, true, false })
		t.eq(finish({ items = { "heart" }, heartFull = false }).stars, { true, false, false })
		t.eq(finish({ win = false, items = EIGHT, heartFull = true }).stars, { false, false, false })
	end)
	t.test("shelf metals after 3, 10 and 25", function()
		local want = { [0] = 0, [1] = 1, [2] = 1, [3] = 2, [9] = 2, [10] = 3, [24] = 3, [25] = 4, [99] = 4 }
		for n, m in want do
			t.eq(Score.metal(n), m, tostring(n))
		end
		local before = { spoon = 2 }
		t.eq(Score.addShelf(before, { "spoon", "heart" }), { spoon = 3, heart = 1 })
		t.eq(before, { spoon = 2 }, "the old shelf is not touched")
	end)
	t.test("three stars open the next level, never past the last", function()
		t.eq(Score.unlocked(1, 1, { true, true, true }), 2)
		t.eq(Score.unlocked(1, 1, { true, true, false }), 1)
		t.eq(Score.unlocked(4, 2, { true, true, true }), 4)
		t.eq(Score.unlocked(5, 5, { true, true, true }), 5)
	end)
	t.test("each level keeps the changes of the ones before", function()
		t.eq(Score.rule(1, "lookTime", 3), 3)
		t.eq(Score.rule(2, "lookTime", 3), 2)
		t.eq(Score.rule(5, "lookTime", 3), 2)
		t.eq(Score.rule(2, "range", 36), 36)
		t.eq(Score.rule(3, "range", 36), 44)
		t.eq(Score.rule(3, "buttons", 3), 3)
		t.eq(Score.rule(4, "buttons", 3), 2)
		t.eq(Score.rule(1, "gap", Config.attack.gap), Config.attack.gap)
		t.eq(Score.rule(5, "gap", Config.attack.gap), (Config.levels[5] :: any).gap)
	end)
end
