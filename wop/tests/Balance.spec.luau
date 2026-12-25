--!strict
-- Баланс коротким прогоном: ловит поломку, а не доли процента. Точные числа — tools/balance.luau.
local Bot = require("../src/shared/core/Bot")
local Climb = require("../src/shared/core/Climb")
local Fight = require("../src/shared/core/Fight")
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
		for name, x in { ["умный против обычного"] = { 0.56, 0.72 }, ["умный против случайного"] = { 0.66, 0.8 }, ["обычный против новичка"] = { 0.55, 0.7 }, ["умный против умного"] = { 0.43, 0.57 } } do
			t.truthy(v[name] >= x[1] and v[name] <= x[2], `{name} {v[name]}`)
		end
	end)

	t.test("лестница без стен: обычный игрок от восьми побед из десяти к четырём, одно правило слабеет плавно", function()
		local was = 1
		for _, x in { { 6, 0.72, 0.97 }, { 16, 0.42, 0.72 }, { 30, 0.38, 0.66 }, { 46, 0.3, 0.56 } } do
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
		t.truthy(Bot.lies(Climb.at(0, 4).skill) == nil and (Bot.lies(Climb.at(0, 5).skill) or 0) > 0, "первый обманщик — шестой")
		t.truthy(Story.rungs[6].before:find("замах"), "и сам предупреждает")
		t.truthy(Story.rungs[8].before:find("замах"), "и сам объясняет обман")
	end)

	t.test("привычка врага: кто читает её и примету, берёт 95 → 80 % матчей, одно правило с 24-й не больше половины → трети, наугад не больше четверти", function()
		for _, x in { { 14, 0.88, 1, 0.8 }, { 24, 0.8, 1, 0.58 }, { 36, 0.7, 0.93, 0.48 }, { 48, 0.65, 0.88, 0.42 } } do
			local v = { read = 0, answer = 0, luck = 0 }
			for d = 0, 3 do -- у соседних соперников разные привычки
				for who in v do
					v[who] += Sim.rung(70, x[1] + (if x[1] == 14 then d else -d), who) / 4
				end
			end
			t.truthy(v.read >= x[2] and v.read <= x[3], `ступень {x[1]}, чтец: {v.read}`)
			t.truthy(v.answer <= x[4], `ступень {x[1]}, отвечать на замах: {v.answer}`)
			t.truthy(v.luck <= 0.33, `ступень {x[1]}, наугад: {v.luck}`)
		end
	end)

	t.test("правило без чтения не заменяет чтение: на 36-й и 48-й ни одна простая манера не берёт и половины", function()
		for name in Sim.manners do
			for _, rung in { 36, 48 } do
				local v = 0
				for d = 0, 3 do -- у соседних соперников разные привычки
					v += Sim.rung(60, rung - d, name) / 4
				end
				t.truthy(v <= 0.45, `ступень {rung}, {name}: {v}`)
			end
		end
	end)

	t.test("стены нет: от восьмой до двадцатой ступени победы убывают понемногу", function()
		local was: { [any]: number } = {}
		for rung = 8, 20 do
			for _, who in { 0.6, "answer" } :: { any } do
				local v = Sim.rung(1000, rung, who)
				-- по 4000 матчей падение не больше шести очков; здесь матчей меньше, поэтому запас на случай
				t.truthy(not was[who] or was[who] - v <= 0.1, `ступень {rung}, {who}: {v} после {was[who]}`)
				was[who] = v
			end
		end
	end)

	t.test("против обычного бота игра с волей и приметой заметно бьёт случайную", function()
		local function play(order: (any, number) -> string): number
			local w = 0
			for _ = 1, 400 do
				local foe: any = Sim.body()
				foe.lie = 0.5 -- до привычек, как на первых ступенях
				local F = Sim.fight(Sim.body(), foe, {
					skill = 0.6,
					foe = function(F, i)
						return Bot.input(F, i, 0.6)
					end,
					play = function(F, i)
						return if F.kind == "clash" then { order = order(F, i) } else nil
					end,
				})
				w += if F.win == 1 then 1 else 0
			end
			return w / 400
		end
		local luck = play(function()
			return ({ "hit", "guard", "dodge" })[math.random(3)]
		end)
		local mind = play(function(F, i) -- верит примете через раз, без воли бьёт по своему замаху
			local o = if math.random() < 0.5 then Fight.read(F, i) else Fight.answer(F, i)
			return if o == F.tell[i] or F.who[i].will > 0 then o else F.tell[i]
		end)
		t.truthy(mind >= luck + 0.15, `с умом {mind}, наугад {luck}`)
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
