--!strict
-- Приём показывает, что он такое: летит названная вещь, имя вспыхивает, после стычки есть причина, конец боя — по приёму.
local Moves = require("../src/client/Fight/Moves") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

local function parts(r: any): number
	local n = 0
	for _, d in r.c.world.workspace.proxy:GetDescendants() do
		n += if d:IsA("BasePart") then 1 else 0
	end
	return n
end
-- вещь лепки, которая сейчас на сцене: самый большой размер, 0 — её нет
local function shown(r: any, name: string): number
	local big = 0
	for _, p in r.c.world.workspace.proxy.Fx:GetChildren() do
		if p.Name:sub(1, #name) == name and p.CFrame.Position.Y > -100 then
			big = math.max(big, p.Size.Magnitude)
		end
	end
	return big
end
-- бой, где игрок всегда жмёт order, а враг подставляется
local LOSE = { hit = "dodge", guard = "hit", dodge = "guard" }
local function fight(r: any, a: string, b: string, order: string, more: any?)
	local x: any = { a = a, b = b, seed = 5, plan = function(_: number, kind: string, who: number): any
		return if kind == "clash" then { order = if who == 1 then order else LOSE[order] } else nil
	end }
	for k, v in more or {} do
		x[k] = v
	end
	r.fight(x)
end

return function(t: any)
	t.test("вещь приёма берётся из названия, а поле thing главнее", function()
		local r = Ring.new()
		local T = r.client()
		local I = T.Items
		t.eq(I.of({ name = "тапок", kind = "throw", thing = "slipper" }).key, "=slipper")
		t.eq(I.of({ name = "тапок", kind = "throw", thing = "fish" }).key, "=fish")
		t.eq(I.of({ name = "жало", kind = "swarm" }), nil, "живая стая")
		t.eq(I.of({ name = "лазер", kind = "beam" }), nil)
		local bad, total = {}, 0
		for _, e in T.Nouns.list or T.Nouns do -- у каждого броска словаря вещь есть и собирается из лепки
			for _, m in T.Rules.fighter(T.Lexicon.fromWords(e.stems[1])).moves do
				if m.thing then
					total += 1
					local x = I.of(m)
					if not x or x.key ~= "=" .. m.thing then
						table.insert(bad, `{m.name}:{m.thing}`)
					end
				elseif m.kind == "throw" and m.el == "normal" then
					table.insert(bad, m.name)
				end
			end
		end
		t.truthy(total > 80, `вещей {total}`)
		t.eq(table.concat(bad, ", "), "")
		for _, x in I.list do -- каждая вещь из списка собирается
			local item = I.named(x[1])
			if item then
				local thing = T.Things.make(item.key, 1)
				t.truthy(#thing.bits > 0, x[1])
				T.Things.free(thing)
			end
			t.truthy(item or x[2] == "", "нет вещи: " .. x[1])
		end
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("у частых видов приёма три манеры, один приём всегда выглядит одинаково", function()
		for _, kind in { "melee", "slam", "slash", "kick", "bite", "charge" } do
			local seen = {}
			for way = 1, Moves.WAYS do
				local b = { { x = -2.6, z = 0, r = 0.8, h = 3, kind = kind, far = false, way = way }, { x = 2.6, z = 0, r = 0.8, h = 3, kind = "melee", far = false, way = 1 } }
				local s = ""
				for _, x in Moves.plan(1, { "hit", "dodge" }, b, 1).steps do
					s ..= if x.who == 1 then `{x.k}{x.clip or ""} ` else ""
				end
				seen[s] = true
			end
			local n = 0
			for _ in seen do
				n += 1
			end
			t.eq(n, 3, kind)
		end
		local count = { 0, 0, 0 }
		for _, name in { "тапок", "укус", "лазер", "когти", "хвост", "рёв", "пинок", "меч", "орех", "подушка", "бочка", "рыба", "топот", "прыжок", "волна", "звонок", "песня", "шип" } do
			t.eq(Moves.way(name), Moves.way(name))
			count[Moves.way(name)] += 1
		end
		t.truthy(math.min(count[1], count[2], count[3]) >= 2, table.concat(count, " "))
	end)
	t.test("тапок летит тапком, имя вспыхивает, причина одна", function()
		local r = Ring.new()
		fight(r, "робот с тапком в руке", "кот", "hit")
		local T = r.client()
		local flew, shout, why = false, nil, nil
		r.run(20, function()
			local d = T.Arena.mine()
			if d then
				flew = flew or shown(r, "toss_slipper") > 0
				shout = shout or T.Shout.text()
				why = why or T.Caption.text()
			end
			return flew and shout ~= nil and why ~= nil
		end)
		t.eq(T.Arena.mine().F.who[1].f.moves.hit.name, "тапок")
		t.truthy(flew, "в воздухе именно тапок")
		t.eq(shout, "Тапок!")
		t.truthy(why ~= nil and #why > 0)
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("дописка: вещь вырастает и бьёт, цифра урона ждёт удара", function()
		local r = Ring.new()
		fight(r, "робот", "кот", "guard", { plan = function(_: number, kind: string, who: number): any
			return if kind == "patch" and who == 1 then { patch = "огромный молот" } else nil
		end })
		local T = r.client()
		local big, shout = 0, nil
		t.truthy(r.run(45, function()
			local d = T.Arena.mine()
			return d ~= nil and d.phase == "patch"
		end))
		r.run(9, function()
			big = math.max(big, shown(r, "hammer"))
			shout = shout or T.Shout.text()
			return big > 0 and T.Arena.mine().phase == "choose"
		end)
		t.truthy(big > 2, `молот {big}`)
		t.eq(shout, "Огромный молот!")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("ложный замах: примета до окна, первый раз правило и верная кнопка, потом только примета", function()
		local r = Ring.new()
		r.client().State.me.fights = 30
		fight(r, "робот", "хитрый кот", "guard", { lie = 1, seed = 3 })
		local T = r.client()
		local cues, rules, lit, late = 0, 0, nil, false
		local was, said = false, false
		r.run(60, function()
			local d = T.Arena.mine()
			if not d then
				return false
			end
			local on = #r.c:find(function(x: any)
				return x.name == "Cue"
			end) > 0
			if on and not was then
				cues += 1
				late = late or d.phase == "choose"
				t.truthy(d.beat.tells[2].cue ~= nil, "значок без приметы")
				t.eq(d.A[2].P.moodName, T.Tell.ways[d.beat.tells[2].cue].mood)
			end
			was = on
			local rule = T.Caption.text() == "Выдал себя — жми то же"
			if rule and not said then
				rules += 1
				lit = d.fx.read == d.n
			end
			said = rule
			return d.phase == "over"
		end)
		t.truthy(cues >= 2, `примет {cues}`)
		t.eq(rules, 1)
		t.truthy(lit and not late)
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("облик из словаря живёт в бою: верхом, прозрачный, две вещи, телепорт", function()
		local r = Ring.new()
		fight(r, "ковбой с двумя пистолетами", "невидимый рыцарь на акуле", "dodge")
		local T = r.client()
		r.run(4)
		local d = T.Arena.mine()
		local a, b = d.A[1], d.A[2]
		t.truthy(a.f.pair, "пара")
		local two = 0 -- чертёж даёт вторую сам или её ведёт бой
		for _, q in a.P.rig.pieces do
			two += if q.part == a.f.pair or q.part:sub(1, #a.f.pair + 1) == a.f.pair .. "_" then 1 else 0
		end
		t.truthy(two > 0 and (#a.twin > 0 or two >= 2), `в руках {two}, вторая рука {#a.twin}`)
		t.truthy(b.f.mount and b.P.rig.under, "верховой")
		t.truthy(b.f.clear and b.P.rig.ghost, "прозрачный")
		T.Actor.dress(b, d, "patch", { kit = { "hat" } })
		t.truthy(b.P.rig.under and b.P.rig.ghost, "дописка облик не стирает")
		local s = Ring.new()
		fight(s, "ниндзя с телепортом", "кот", "dodge")
		local gone = 0
		s.run(9, function()
			local x = s.client().Arena.mine()
			gone += if x and x.A[1].vanish > 0 then 1 else 0
			return false
		end)
		local x = s.client().Arena.mine()
		t.truthy(x.F.who[1].f.moves.dodge.blink, "у приёма есть blink")
		t.truthy(gone > 3 and x.A[1].vanish == 0, `пропадал {gone}`)
		t.eq(Stage.errors(r.e) .. Stage.errors(s.e), "")
	end)
	t.test("восемь концов: доигрываются, победа ждёт сценку, лишнего не остаётся", function()
		local r = Ring.new({ fps = 20 })
		r.run(1)
		local before = parts(r)
		local T = r.client()
		local names = {}
		for name in T.Finish.scenes do
			table.insert(names, name)
		end
		t.eq(#names, 8)
		local kinds = { carry = "throw", sticker = "slam", pillow = "heal", ash = "beam", swarm = "swarm", deflate = "bite", ropes = "kick" }
		for name, kind in kinds do
			t.eq(T.Finish.pick({ by = 1, el = "normal", move = { kind = kind, name = "?" } }), name)
		end
		t.eq(T.Finish.pick({ by = 1, el = "ice", move = { kind = "beam", name = "?" } }), "cube")
		t.eq(T.Finish.pick({ by = 1, el = "normal", move = { kind = "slash", name = "меч" } }), nil)
		local pick = T.Finish.pick
		for i, name in names do
			T.Finish.pick = function()
				return name
			end
			r.over = false
			fight(r, "огненный робот", "кот", "hit", { seed = i, id = i })
			local early, played = false, false
			r.run(90, function()
				local d = T.Arena.mine()
				if d and d.fx.finale and d.t < d.fx.finale then
					played = true
					early = early or d.phase == "over"
				end
				return r.over and d ~= nil and d.phase == "over" or #r.e.errors > 0
			end)
			t.eq(name .. Stage.errors(r.e), name)
			t.truthy(played and not early, name)
			r.run(9)
		end
		T.Finish.pick = pick
		t.truthy(parts(r) - before < 90, `было {before}, стало {parts(r)}`)
	end)
end
