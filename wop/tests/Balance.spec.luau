--!strict
-- Баланс коротким прогоном: ловит поломку, а не доли процента. Точные числа — tools/balance.luau.
local Bot = require("../src/shared/core/Bot")
local Climb = require("../src/shared/core/Climb")
local Sim = require("../tools/Sim")
local Story = require("../src/shared/data/Story")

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

	t.test("лестница без стен: обычный игрок от восьми побед из десяти к половине, одно правило слабеет плавно", function()
		local was = 1
		for _, x in { { 6, 0.68, 0.92 }, { 16, 0.62, 0.86 }, { 30, 0.52, 0.76 }, { 46, 0.45, 0.68 } } do
			local v, rule = 0, 0
			for d = 0, 2 do -- соперники разные, поэтому по три соседних
				v += Sim.rung(110, x[1] - d, 0.6) / 3
				rule += Sim.rung(110, x[1] - d, "answer") / 3
			end
			t.truthy(v >= x[2] and v <= x[3], `ступень {x[1]}: {v}`)
			t.truthy(rule <= was + 0.05 and rule >= was - 0.45, `ступень {x[1]}, отвечать на замах: {rule} после {was}`)
			was = rule
		end
		t.truthy(was < 0.6, `к концу одно правило ещё сильнее обычного: {was}`)
		t.eq({ Bot.trick(0.11), Bot.trick(0.05), Bot.trick(1) }, { 0, 0, 0 })
		t.truthy(Bot.trick(Climb.at(0, 6).skill) == 0 and Bot.trick(Climb.at(0, 7).skill) > 0, "первый обманщик — восьмой")
		t.truthy(Story.rungs[8].before:find("замах"), "и сам объясняет обман")
	end)

	t.test("слово-стихия и вещь меняют бой, но не силу", function()
		within(Sim.words(700, Sim.kinds("els")), 0.42, 0.62)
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
