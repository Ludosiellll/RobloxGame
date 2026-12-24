--!strict
-- Баланс коротким прогоном: ловит поломку, а не доли процента. Точные числа — tools/balance.luau.
local Sim = require("../tools/Sim")

return function(t: any)
	local function within(rows: { any }, low: number, high: number)
		for _, r in rows do
			t.truthy(r.v >= low and r.v <= high, string.format("%s %.1f %%", r.name, r.v * 100))
		end
	end

	t.test("бой 5–7 стычек, матч 2:00–2:30", function()
		local a = Sim.time(300)
		t.truthy(a.clash >= 5 and a.clash <= 7, `{a.clash}`)
		t.truthy(a.match >= 120 and a.match <= 150, `{a.match}`)
	end)

	t.test("фракции равны", function()
		within(Sim.factions(1500), 0.45, 0.55)
	end)

	t.test("одна и та же кнопка не выигрывает, угадывание лучше бездействия", function()
		for _, r in Sim.styles(500) do
			if r.name:find("только") or r.name:find("всегда") or r.name:find("ничего") or r.name:find("отвечать") then
				t.truthy(r.v < 0.45, `{r.name} {r.v}`)
			end
		end
	end)

	t.test("при равных промптах побеждает тот, кто думает", function()
		local v = {}
		for _, r in Sim.minds(500) do
			v[r.name] = r.v
		end
		for name, x in { ["умный против обычного"] = { 0.56, 0.7 }, ["умный против случайного"] = { 0.66, 0.8 }, ["обычный против новичка"] = { 0.55, 0.7 }, ["умный против умного"] = { 0.43, 0.57 } } do
			t.truthy(v[name] >= x[1] and v[name] <= x[2], `{name} {v[name]}`)
		end
	end)

	t.test("верный ответ выигрывает чаще, но не всегда", function()
		local a = Sim.answers(500)
		t.truthy(a.reply >= 0.55 and a.reply <= 0.7, `{a.reply}`)
		t.truthy(a.cap >= 0.56 and a.cap <= 0.72, `{a.cap}`)
	end)

	t.test("выборка тел: никто не выпал", function()
		within(Sim.bodies(400, 1, 12), 0.4, 0.6)
	end)

	t.test("бой меньше 5 мс, сборка бойца меньше 1 мс", function()
		local a = Sim.speed(100)
		for _ = 1, 4 do -- машина занята другим: важна лучшая из попыток
			local b = Sim.speed(100)
			a = { fight = math.min(a.fight, b.fight), build = math.min(a.build, b.build) }
		end
		t.truthy(a.fight < 5 and a.build < 1, `{a.fight} {a.build}`)
	end)
end
