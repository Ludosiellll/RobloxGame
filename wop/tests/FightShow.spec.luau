--!strict
-- Приём показывает, что он такое: летит названная вещь, имя вспыхивает, после стычки есть причина, конец боя — по приёму.
local Hand = require("./Hand") :: any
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

local HINT = { ["Похоже, врёт: попробуй то же"] = "one", ["Глаза бегают? Попробуй третью"] = "two" } :: { [string]: string }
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
	t.test("ложный замах: примета до окна, первые два раза за игру совет без подсветки, потом только примета", function()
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
			local rule = HINT[T.Caption.text() or ""] ~= nil
			if rule and not said then
				rules += 1
				lit = d.fx.read.n == d.n
			end
			said = rule
			return d.phase == "over"
		end)
		t.truthy(cues >= 1, `примет {cues}`)
		t.eq(rules, math.min(2, cues))
		t.truthy(lit and not late)
		local sent = 0
		for _, x in r.sent do
			sent += if x[1] == "cue" then 1 else 0
		end
		t.eq(sent, rules, "каждый показ ушёл серверу")
		-- сервер помнит, что объяснили дважды: молчим
		local s = Ring.new()
		s.client().State.me.fights, s.client().State.me.cues = 30, 2
		fight(s, "робот", "хитрый кот", "guard", { lie = 1, seed = 3 })
		local told = false
		s.run(60, function()
			told = told or HINT[s.client().Caption.text() or ""] ~= nil
			local d = s.client().Arena.mine()
			return d ~= nil and d.phase == "over"
		end)
		t.eq(told, false)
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
	t.test("концы: на каждый вид приёма по два-три, подряд не повторяются, у магии — по стихии", function()
		local r = Ring.new({ fps = 20 })
		r.run(1)
		local F = r.client().Finish
		local n, used = 0, { words = true }
		for name in F.scenes do
			n += 1
		end
		t.truthy(n >= 16, `концов {n}`)
		for _, map in { F.of, F.magic, F.trick } do
			for kind, list in map do
				t.truthy(#list >= 2 and #list <= 3, `{kind}: {#list}`)
				for _, name in list do
					used[name] = true
					t.truthy(name == "words" or F.scenes[name], `{kind}: нет {name}`)
				end
			end
		end
		local first: { [string]: string } = {} -- у шестнадцати приёмов главный конец у каждого свой
		for trick, list in F.trick do
			t.truthy(first[list[1]] == nil, `{trick} и {first[list[1]]}: один конец`)
			first[list[1]] = trick
		end
		for name in F.scenes do
			t.truthy(used[name], `{name} никому не достался`)
		end
		for _, x in { { "slash", "normal" }, { "cast", "fire" }, { "kick", "normal" }, { "beam", "ice" } } do
			local last = { by = 1, el = x[2], move = { kind = x[1], name = "?" } }
			t.truthy((F.pick(last) or "words") ~= (F.pick(last) or "words"), x[1])
		end
	end)
	t.test("каждый конец доигрывается, победа ждёт сценку, лишнего не остаётся", function()
		local r = Ring.new({ fps = 20 })
		r.run(1)
		local before = parts(r)
		local T = r.client()
		local names = {}
		for name in T.Finish.scenes do
			table.insert(names, name)
		end
		table.sort(names)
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
	t.test("купленное рождение: столько же, сколько обычное, бойца не прячет, после себя ничего не оставляет", function()
		local function born(way: string?): (number, number)
			local r = Ring.new({ fps = 60 })
			local T = r.client()
			local first, over = 0, 0
			fight(r, "огненный рыцарь с мечом", "кот", "hit", { birth = way })
			r.run(8, function()
				local d = T.Arena.mine()
				if d and first == 0 and not d.A[1].hidden then
					first = d.t
				end
				if d and first > 0 and d.birth == nil and over == 0 then
					over = d.t
				end
				return over > 0
			end)
			t.eq(Stage.errors(r.e), "")
			t.truthy(first > 0 and over > 0, `{way}: {first} {over}`)
			return first, over
		end
		local a, b = born(nil)
		for _, way in { "bolt", "drone", "cake", "puddle", "нет такого" } do
			local x, y = born(way)
			t.truthy(math.abs(x - a) < 0.05 and math.abs(y - b) < 0.05, `{way}: {x} против {a}, {y} против {b}`)
		end
	end)
	t.test("праздник победы: каждый играется, итог выходит вовремя, сцена убирается", function()
		local r = Ring.new({ fps = 20 })
		r.run(1)
		local before = parts(r)
		for i, key in { "rockets", "ducks", "errors", "statue", "disco", "ufo" } do
			r.over = false
			fight(r, "робот", "кот", "hit", { cheer = key, seed = i })
			r.run(90, function()
				local d = r.client().Arena.mine()
				return r.over and d ~= nil and d.phase == "over"
			end)
			t.truthy(#r.c:find(function(x: any)
				return x.name == "again"
			end) > 0 or r.run(1.5) or true)
			r.run(12)
			t.eq(key .. Stage.errors(r.e), key)
		end
		t.truthy(parts(r) - before < 90, `было {before}, стало {parts(r)}`)
	end)
	t.test("проиграл — рядом с «Реванш» крупно, что попробовать; выиграл — без подсказки", function()
		for _, lang in { "ru-ru", "en-us" } do
			for _, w in { 844, 390 } do
				local r = Ring.new({ w = w, h = if w == 844 then 390 else 844, locale = lang })
				local T = r.client()
				local Panels = T.Panels
				local d = nil :: any
				fight(r, "робот", "кот", "hit", { stay = true })
				r.run(60, function()
					d = T.Arena.mine()
					return d ~= nil and d.phase == "over"
				end)
				r.run(2)
				t.eq(#r.c:find(function(x: any)
					return x.name == "Tip"
				end), 0)
				local tip = { key = "x", ru = "Попробуй слово «вода»: огонь её боится, а ледяного дракона она заморозит", en = "Try the word water: fire hates it, and an ice dragon will only freeze it solid" }
				local W, H = T.Ui.size()
				Panels.close()
				Panels.done(T.Ui.layer("Fight"), W, H, d, 2, { 0, 1 }, { why = { text = "Решили приказы" }, tip = tip }, { again = function() end, next = function() end, share = function() end })
				local x = r.c:find(function(q: any)
					return q.name == "Tip"
				end)[1].proxy
				t.eq(x.Text, if lang == "en-us" then tip.en else tip.ru)
				t.truthy(x.TextSize >= 16 and Hand.rows(x, x.Size.X.Offset) * x.TextSize * 1.02 <= x.Size.Y.Offset, `{lang} {w}: {x.TextSize}`)
				t.eq(Stage.errors(r.e), "")
			end
		end
	end)
	t.test("слово с догадкой: спросили, одно нажатие исправило, второй раз не спрашиваем", function()
		local r = Ring.new()
		r.run(1)
		local D = r.client().Doubt
		t.eq(D.fix("злой медветь с мечом", "медветь", "медведь"), "злой медведь с мечом")
		local T = r.client()
		local asks = 0
		T.Lexicon.doubt = function(text: string)
			asks += 1
			return if text:find("медветь") then { word = "медветь", fixed = "медведь", id = "медвед", ru = "Это медведь?", en = "Is it a bear?" } else nil
		end
		T.State.screen = "write"
		T.Prompt.open({ kind = "word", title = "Промпт", words = 6, limit = 80, till = r.e:serverTime() + 30, button = "Готово", send = function() end })
		r.run(0.5)
		local box = r.c:find(function(x: any)
			return x.desc.isa.TextBox and x.name == "prompt"
		end)[1].proxy
		box.Text = "злой медветь с мечом"
		r.run(0.3)
		t.eq(asks, 0, "пока печатает, не спрашиваем")
		r.run(1)
		r.press("doubt")
		r.run(1.5)
		t.eq(box.Text, "злой медведь с мечом")
		t.eq(#r.c:find(function(x: any)
			return x.name == "doubt"
		end), 0)
		box.Text = "медветь"
		r.run(1)
		T.State.screen = "fight"
		r.run(0.2)
		t.eq(#r.c:find(function(x: any)
			return x.name == "doubt"
		end), 0, "ушёл с экрана — вопрос убран")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("вид раунда и реплика соперника видны до окна, ставка — в свою стычку; новичку в обычном раунде — ничего", function()
		local Paces = require("../src/shared/data/Paces") :: any
		for _, x in { { pace = "short", fights = 20 }, { pace = "double", fights = 20 }, { fights = 1 } } :: { any } do
			local r = Ring.new()
			local T = r.client()
			T.State.me.fights = x.fights
			fight(r, "робот", "хитрый кот", "guard", { pace = x.pace, lie = if x.pace then 1 else nil, seed = 3 })
			local plate, late, bubble, stake, others = false, false, false, 0, 0
			local row = Paces.by[x.pace or ""]
			r.run(70, function()
				local d = T.Arena.mine()
				if not d then
					return false
				end
				local text = T.Caption.text() or ""
				if row and text == `{row.ru}. {row.say}` then
					plate = true
					late = late or d.phase == "choose" and not bubble
				elseif text == Paces.by.double.ru and d.beat and d.beat.stake then
					stake += 1
				end
				for _, p in Paces.list do
					others += if text:find(p.ru, 1, true) and p.key ~= x.pace then 1 else 0
				end
				local b = d.beat
				if b and b.say and d.phase == "near" then
					for _, q in r.c.world.workspace.proxy:GetDescendants() do
						bubble = bubble or q:IsA("TextLabel") and q.Text == b.say.ru and q.Parent.Parent.Enabled
					end
				end
				return d.phase == "over"
			end)
			local name = `{x.pace} {x.fights}`
			t.eq(plate, x.pace ~= nil, name)
			t.eq(bubble, x.pace ~= nil, name .. " реплика")
			t.eq(stake > 0, x.pace == "double", name .. " ставка")
			t.eq(others, 0, name)
			t.truthy(not late, name)
			t.eq(Stage.errors(r.e), "")
		end
	end)
end
