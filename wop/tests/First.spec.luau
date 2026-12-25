--!strict
-- Первые бои новичка: сервер ведёт за руку, наугад тоже побеждают, двух поражений подряд почти не бывает.
local First = require("../src/shared/core/First") :: any
local Fight = require("../src/shared/core/Fight") :: any
local Kit = require("./FightKit") :: any
local N = require("../src/shared/data/Numbers") :: any
local Newbie = require("../tools/Newbie") :: any
local Recipe = require("../src/shared/Recipe") :: any

return function(t: any)
	local k = Kit(t)
	-- письма боя этого вида
	local function letters(c: any, kind: string): { any }
		local out = {}
		for _, x in c.log do
			if x[1] == kind then
				table.insert(out, x)
			end
		end
		return out
	end
	local function row(style: string, r: any): string
		return string.format("%s: бои %.0f %.0f %.0f %.0f %%, после поражения %.0f %%, два подряд %.0f %%", style, r.win[1] * 100, r.win[2] * 100, r.win[3] * 100, r.win[4] * 100, r.fell * 100, r.twice * 100)
	end

	t.test("сорок промптов: по подсказке, наугад и одной кнопкой новичок побеждает, молча — не реже половины", function()
		t.eq(#Newbie.prompts, 40)
		local floor = { random = { 0.9, 0.7, 0.7 }, hit = { 0.9, 0.7, 0.7 }, hint = { 0.95, 0.9, 0.9 }, idle = { 0.5, 0, 0 } }
		for style, least in floor do
			local r = Newbie.run(style, 8)
			for i, v in least do
				t.truthy(r.win[i] >= v, `бой {i} — {row(style, r)}`)
			end
			if style ~= "idle" then
				t.truthy(r.twice <= 0.1, row(style, r))
			end
			t.truthy(r.most <= 60, `{style}: первый бой шёл {r.most} с`)
		end
	end)

	t.test("первый бой: в трёх стычках верна одна кнопка, она всегда есть; потом «Великан» и любая", function()
		for _, prompt in Newbie.prompts do
			local m: any = { id = 1, place = 1, kind = "tutorial", seed = 1, round = 1, best = 1, score = { 0, 0 }, jail = {}, teach = { hit = true, guard = true, glitch = true, led = true } }
			m.a, m.b = Recipe.new(prompt, { ai = "gpd", bot = false, power = First.POWER[1] }), Recipe.new("ленивый телефон", { ai = "gpd", power = First.POWER[2], bot = true })
			m.a.fresh = true
			m.seed = First.giant(m)
			local F, giant = Fight.new(m), false
			while true do
				local b = Fight.beat(F)
				if b.kind == "over" then
					break
				end
				giant = giant or b.kind == "glitch" and b.glitch[1].key == "giant" and b.glitch[1].who == 1
				local must = Fight.must(F, 1)
				t.eq(Fight.must(F, 2), nil)
				if b.kind == "clash" and F.clash <= N.led then
					t.truthy(must == Fight.answer(F, 1) and must, `{prompt}: стычка {F.clash}`)
					t.eq(must, if F.clash == 1 then "hit" elseif F.clash == 2 then "guard" else must)
					t.eq(b.close - b.open, 6)
				else
					t.eq(must, nil)
				end
				Fight.go(F, { { order = Fight.answer(F, 1) }, Fight.bot(F, 2, 0) })
			end
			t.eq(F.win, 1, prompt)
			t.truthy(giant, `{prompt}: первый сбой не «Великан»`)
		end
	end)

	t.test("не та кнопка: приказ не засчитан, игроку ответ «no», окно открыто; верная — бой идёт дальше сразу", function()
		local e = k.arena()
		local c = k.fighter(e, { id = 5, name = "Kira" })
		c.order = "dodge" -- сам робот жмёт закрытую кнопку
		k.act(c, "pick", "gpd")
		k.act(c, "story")
		t.truthy(e:run(30, function()
			return #letters(c, "no") > 0
		end), `ответа нет {k.why(e)}`)
		local no, beat = letters(c, "no")[1], letters(c, "beat")[1]
		t.eq({ no[2], no[3], no[4], no.t > beat.t }, { beat[2], beat[3].n, "dodge", true })
		k.act(c, "order", "guard")
		t.eq({ #letters(c, "no"), #letters(c, "go") }, { 2, 0 })
		e:run(2)
		t.eq(#letters(c, "go"), 0)
		k.act(c, "order", "hit")
		local go = letters(c, "go")
		t.eq({ #go, go[1][4][1].order }, { 1, "hit" })
		k.clean(e)
	end)

	t.test("сила из core/First доходит до боя: игроку в первом, врагу в следующих, после поражения враг ещё слабее", function()
		local e = k.arena()
		local c = k.fighter(e, { id = 5, name = "Kira" })
		k.act(c, "pick", "gpd")
		k.act(c, "story")
		k.till(e, c, "fight", 60)
		local m = letters(c, "open")[1][2]
		t.eq(m.b.power, First.POWER[2])
		t.truthy(m.a.power <= First.POWER[1] and m.a.power > 1, `сила игрока {m.a.power}`)
		k.till(e, c, "done", 60)
		k.act(c, "leave")
		local function second(fell: boolean): number
			k.on(e, function(need: any)
				local p = need("Store").get(k.player(e, 5))
				p.fights, p.rung, p.more.fell = 1, 0, if fell then true else nil
			end)
			local n = #letters(c, "open")
			k.act(c, "story")
			k.till(e, c, "fight", 60)
			local x = letters(c, "open")
			t.eq(#x, n + 1)
			k.act(c, "leave")
			e:run(8)
			return x[n + 1][2].b.power
		end
		local usual, soft = second(false), second(true)
		t.truthy(math.abs(usual - 0.86 * First.EASY[1]) < 1e-6 and soft < usual * 0.75, `{usual} {soft}`)
		t.eq({ First.foe(0.9, 0.1, 4, true) }, { 0.9, 0.1 })
		k.clean(e)
	end)
end
