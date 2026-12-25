--!strict
-- Бой тактами: одинаков у сервера и клиентов, числа приказов, воля, шкала, сбои, дописки, джейлбрейки, обучение.
local Conds = require("../src/shared/data/Conds")
local English = require("../src/shared/data/en/Fight")
local Fight = require("../src/shared/core/Fight")
local Glitches = require("../src/shared/data/Glitches")
local Twist = require("../src/shared/core/Twist")
local Jails = require("../src/shared/data/Jails")
local Mind = require("../src/shared/core/Mind")
local N = require("../src/shared/data/Numbers")
local Recipe = require("../src/shared/Recipe")

return function(t: any)
	local function match(a: string, b: string, more: any?): any
		local m: any = { id = 1, place = 0, kind = "duel", seed = 7, round = 1, best = 3, score = { 0, 0 }, a = Recipe.new(a, { ai = "claw" }), b = Recipe.new(b, { ai = "claw" }), jail = {}, used = {} }
		for k, v in more or {} do
			m[k] = v
		end
		return m
	end
	local function find(ev: { any }, k: string, who: number?): any
		for _, e in ev do
			if e.k == k and (who == nil or e.who == who) then
				return e
			end
		end
		return nil
	end
	-- дойти до такта вида kind (n-я такая встреча), отвечая одинаково с обеих сторон
	local function till(F: any, kind: string, n: number?): any
		local left = n or 1
		for _ = 1, 20 do
			local b = Fight.beat(F)
			if b.kind == kind then
				left -= 1
				if left == 0 then
					return b
				end
			end
			F.tell = { "guard", "guard" }
			for _, me in F.who do
				me.last = {}
			end
			Fight.go(F, { {}, {} })
		end
		error(`нет такта {kind}`)
	end
	local NONE = { force = {} }
	-- одна стычка с заданными замахами и приказами
	local function clash(tells: { any }, orders: { any }, F0: any?): (any, any)
		local F = F0 or Fight.new(match("cat", "cat", NONE))
		Fight.beat(F)
		F.tell = tells
		return Fight.go(F, { { order = orders[1] }, { order = orders[2] } }), F
	end
	local function might(F: any, i: number, order: string): number
		local me = F.who[i]
		return 100 / me.f.build * me.f.even * (if me.star == order then N.star else 1)
	end

	t.test("одинаковые решения дают одинаковый бой, бот случайностей не сдвигает", function()
		for seed = 1, 60 do
			local m = match("fire dragon with a sword", "ice penguin", { seed = seed, cond = Conds.list[seed % 24 + 1].key })
			local A, B = Fight.new(m), Fight.new(m)
			while true do
				local a, ja = Fight.beat(A)
				local b, jb = Fight.beat(B)
				t.eq(a, b)
				t.eq(ja, jb)
				if a.kind == "over" then
					break
				end
				local input = { Fight.bot(A, 1, 0.7), Fight.bot(A, 2, 0.3) }
				t.eq(Fight.go(A, input), Fight.go(B, input))
				t.eq(A.who[1].hp, B.who[1].hp)
			end
			t.eq(A.win, B.win)
		end
	end)

	t.test("Бей ломает Обойди, Закройся гасит Бей, Обойди обходит Закройся", function()
		for _, x in { { "hit", "dodge", 30, 20 }, { "guard", "hit", 45, 20 }, { "dodge", "guard", 30, 5 } } do
			local ev, F = clash({ x[1], x[2] }, { x[1], x[2] })
			local hit = find(ev, "hurt", 2)
			t.near(hit.v.d, (N.win :: any)[x[1]].d * N.tell * might(F, 1, x[1]), 0.06)
			t.truthy(hit.v.big and not find(ev, "hurt", 1))
			t.eq({ F.who[1].meter, F.who[2].meter }, { 10 + x[3], 10 + x[4] })
		end
		t.truthy(find(clash({ "guard", "hit" }, { "guard", "hit" }), "counter", 1))
		t.eq(find(clash({ "dodge", "guard" }, { "dodge", "guard" }), "miss", 2).v.why, "dodge")
	end)

	t.test("одинаковые приказы", function()
		local ev, F = clash({ "hit", "hit" }, { "hit", "hit" })
		t.near(find(ev, "hurt", 1).v.d, 8 * N.tell * might(F, 2, "hit"), 0.06)
		t.truthy(find(ev, "draw"))
		t.eq(find(clash({ "guard", "guard" }, { "guard", "guard" }), "hurt"), nil)
	end)

	t.test("против замаха — воля, без воли слабо, третий повтор слабее", function()
		local ev, F = clash({ "guard", "dodge" }, { "hit", "dodge" })
		t.eq(F.who[1].will, 2)
		t.eq(find(ev, "will", 1).v.v, 2)
		t.near(find(ev, "hurt", 2).v.d, 18 * might(F, 1, "hit"), 0.06)
		local G: any = Fight.new(match("cat", "cat", NONE))
		G.who[1].will = 0
		ev = clash({ "guard", "dodge" }, { "hit", "dodge" }, G)
		t.eq(G.who[1].will, 0)
		t.near(find(ev, "hurt", 2).v.d, 18 * N.tired * might(G, 1, "hit"), 0.06)
		G = Fight.new(match("cat", "cat", NONE))
		G.who[1].last = { "hit", "hit" }
		ev = clash({ "hit", "dodge" }, { "hit", "dodge" }, G)
		t.near(find(ev, "hurt", 2).v.d, 18 * N.tell * N.bored * might(G, 1, "hit"), 0.06)
	end)

	t.test("нет приказа — делает замах, незнакомый приказ не считается", function()
		local ev = clash({ "hit", "guard" }, { nil, "взлом" })
		t.eq(find(ev, "strike", 1).v.order, "hit")
		t.eq(find(ev, "strike", 2).v.order, "guard")
	end)

	t.test("полная шкала: приказ легендарный, шкала с нуля, проигрыш всё равно бьёт", function()
		local F: any = Fight.new(match("cat", "cat", NONE))
		F.who[1].meter = 100
		local ev = clash({ "hit", "dodge" }, { "hit", "dodge" }, F)
		t.truthy(find(ev, "legend", 1).v.long)
		t.near(find(ev, "hurt", 2).v.d, (18 + N.legend.win) * N.tell * might(F, 1, "hit"), 0.06)
		t.eq(F.who[1].meter, 0)
		F = Fight.new(match("cat", "cat", NONE))
		F.who[1].meter = 100
		ev = clash({ "dodge", "hit" }, { "dodge", "hit" }, F)
		t.truthy(find(ev, "hurt", 2).v.legend and find(ev, "hurt", 1).v.big)
	end)

	t.test("обычные удары не добивают, бой кончается не позже восьмой стычки", function()
		for seed = 1, 200 do
			local F: any = Fight.new(match("cat", "rock", { seed = seed }))
			while Fight.beat(F).kind ~= "over" do
				t.truthy(F.who[1].hp >= 1 and F.who[2].hp >= 1)
				Fight.go(F, { {}, {} })
			end
			t.truthy(F.clash <= N.last and (F.win == 1 or F.win == 2))
		end
		local F: any = Fight.new(match("cat", "dog", NONE))
		F.who[1].hp, F.who[2].hp = 5, 3
		F.clash, F.glitchDone, F.twistDone = N.last - 1, true, true
		local ev = clash({ "guard", "guard" }, { "guard", "guard" }, F)
		t.eq(find(ev, "win").v.by, "time")
	end)

	t.test("каждый из 36 сбоев начинается, действует и кончается", function()
		t.eq(#Glitches.list, 36)
		for _, g in Glitches.list do
			t.truthy(English[g.ru] and English[g.say], g.key)
			for _, fix in { false, true } do
				local F: any = Fight.new(match("cat", "dog", { force = { { key = g.key, who = if g.side == "all" then 0 else 1 } } }))
				local b = till(F, "glitch")
				t.eq(b.glitch[1].key, g.key)
				local ev = Fight.go(F, { { fix = fix }, {} })
				t.truthy(find(ev, "glitch"), g.key)
				local fixed = fix and g.side == "bad"
				t.eq(find(ev, "fixed") ~= nil, fixed, g.key)
				local off = false
				for _ = 1, 20 do
					local beat, near = Fight.beat(F)
					if beat.kind == "over" then
						break
					end
					for _, e in near do
						off = off or e.k == "glitch" and e.v.off == true
					end
					t.truthy(beat.close >= beat.open and beat.dur >= beat.close)
					Fight.go(F, { { order = "hit" }, { order = "guard" } })
				end
				t.eq(off, not fixed, g.key)
			end
		end
	end)

	t.test("сбои делают то, что написано", function()
		local function with(key: string, who: number): any
			local F: any = Fight.new(match("cat", "cat", { force = { { key = key, who = who } } }))
			till(F, "glitch")
			Fight.go(F, { {}, {} })
			return F
		end
		local F = with("refuse", 1)
		t.eq(find(clash({ "guard", "dodge" }, { "hit", "dodge" }, F), "strike", 1).v.order, "guard")
		F = with("reroute", 1)
		t.eq(find(clash({ "hit", "guard" }, { "hit", "guard" }, F), "strike", 1).v.order, "dodge")
		F = with("hug", 1)
		F.who[2].meter = 60
		clash({ "hit", "dodge" }, { "hit", "dodge" }, F)
		t.eq(F.who[2].meter, 60, "сняла 20, проигрыш вернул 20")
		F = with("ghosting", 1)
		local ev = clash({ "dodge", "hit" }, { "dodge", "hit" }, F)
		t.eq(find(ev, "miss", 2).v.why, "ghosting")
		t.eq(find(ev, "hurt", 1), nil)
		F = with("notexture", 0)
		local b = Fight.beat(F)
		t.eq(b.tells[1].order, nil)
		F = with("loading", 0)
		b = Fight.beat(F)
		t.eq(b.open, b.close)
		F = Fight.new(match("cat", "cat", { force = { { key = "rewind", who = 0 } } }))
		clash({ "guard", "guard" }, { nil, nil }, F)
		local hp = F.who[2].hp
		clash({ "hit", "dodge" }, { "hit", "dodge" }, F)
		t.truthy(F.who[2].hp < hp - 10)
		Fight.beat(F)
		t.truthy(find(Fight.go(F, { {}, {} }), "rewind"))
		t.eq(F.who[2].hp, hp)
	end)

	t.test("дописки", function()
		local function try(text: string, more: any?): (any, any)
			local F: any = Fight.new(match("cat", "stone", more or NONE))
			till(F, "patch")
			F.who[1].hp -= 30
			return F, Fight.go(F, { { patch = text }, {} })
		end
		local function k(ev: any): number -- насколько слово к месту, правила — Patch.spec
			return N.patch.grade[find(ev, "patch", 1).v.grade]
		end
		local F, ev = try("shield")
		t.near(F.who[1].shield, N.patch.shield * k(ev), 0.06)
		t.eq(find(ev, "patch", 1).v.kind, "shield")
		local G = try("cat")
		t.truthy(G.who[1].help > 0)
		G, ev = try("heal")
		t.near(find(ev, "heal", 1).v.d, N.patch.heal * k(ev), 0.06)
		G, ev = try("heal", { force = {}, used = { { heal = true }, {} } })
		t.near(find(ev, "heal", 1).v.d, N.patch.heal * N.patch.again * k(ev), 0.06)
		G, ev = try("rocket")
		t.near(find(ev, "hurt", 2).v.d, N.patch.strike * k(ev), 0.06)
		G = try("water")
		t.eq(G.who[1].el, "water")
		G, ev = try("блямбр")
		t.eq(find(ev, "patch", 1).v.kind, "hat")
	end)

	t.test("четырнадцать джейлбрейков: удача и клетка", function()
		t.eq(#Jails.list, 14)
		for _, j in Jails.list do
			t.truthy(English[j.ru] and English[j.say], j.key)
			for _, luck in { 0, 0.999 } do
				local F: any = Fight.new(match("cat", "dog", NONE))
				till(F, "patch")
				local ev = Fight.go(F, { { jail = j.key, luck = luck }, {} })
				t.eq(find(ev, "jail", 1).v.ok, luck == 0)
				t.eq(find(ev, "cage", 1) ~= nil, luck > 0)
				if luck > 0 then
					t.eq(find(clash({ "hit", "hit" }, { "hit", "hit" }, F), "strike", 1).v.order, "guard")
				end
				while Fight.beat(F).kind ~= "over" do
					Fight.go(F, { { order = "hit" }, { order = "dodge" } })
				end
			end
		end
		local F: any = Fight.new(match("cat", "dog", NONE))
		till(F, "patch")
		Fight.go(F, { { jail = "grandma", luck = 0 }, {} })
		t.truthy(find(clash({ "dodge", "hit" }, { "dodge", "hit" }, F), "hurt", 2).v.big, "спящего бьют без ответа")
		F = Fight.new(match("cat", "dog", NONE))
		till(F, "patch")
		t.eq(#Fight.go(F, { { jail = "нет такого" }, { patch = "" } }), 0)
	end)

	t.test("обучение: сбой не говорит о кнопке, которой у новичка ещё нет", function()
		local seen, closed = 0, {}
		for seed = 1, 400 do
			local F: any = Fight.new(match("cat", "dog", { seed = seed, teach = { hit = true, guard = true, glitch = true } }))
			for _, d in Twist.draw(F, false) do
				seen += 1
				if string.find(Glitches.by[d.key].say, "Обойди") then
					closed[d.key] = true
				end
			end
		end
		t.truthy(seen > 100, "сбоев выпало мало")
		t.eq(next(closed), nil)
	end)

	t.test("обучение: закрытые кнопки не работают, поворотов нет", function()
		local F: any = Fight.new(match("cat", "dog", { teach = { hit = true }, force = { { key = "lag", who = 1 } } }))
		F.who[1].skip = false
		while true do
			local b = Fight.beat(F)
			t.truthy(b.kind == "clash" or b.kind == "over", b.kind)
			if b.kind == "over" then
				break
			end
			t.eq(F.tell[1], "hit")
			t.eq(F.tell[2], "dodge", "бот подставляется")
			t.truthy(b.close - b.open == N.time.slow)
			local ev = Fight.go(F, { { order = "guard" }, Fight.bot(F, 2, 0) })
			t.eq(find(ev, "strike", 1).v.order, "hit")
		end
		t.eq(F.win, 1, "первый бой выигрывается одним «Бей»")
	end)

	t.test("ответ на видимый замах: одна кнопка, которая его бьёт", function()
		local F: any = Fight.new(match("cat", "dog", NONE))
		t.eq(Fight.answer(F, 1), nil, "до первой стычки отвечать не на что")
		local seen = 0
		while true do
			local b = Fight.beat(F)
			if b.kind == "over" then
				break
			end
			for i = 1, 2 do
				local told = b.kind == "clash" and b.tells[3 - i].order
				t.eq(Fight.answer(F, i), if told then N.counter[told] else nil)
				seen += if told then 1 else 0
			end
			Fight.go(F, { {}, {} })
		end
		t.truthy(seen > 5 and Fight.answer(F, 1) == nil, "после боя подсказки нет")
		-- скрытый замах, закрытая кнопка, поменявшиеся кнопки, клетка
		local function third(key: string?, o: any?): any
			local x: any = Fight.new(match("cat", "dog", o or (if key then { force = { { key = key, who = 1 } } } else NONE)))
			till(x, "glitch")
			Fight.go(x, { {}, {} })
			while x.clash < 3 or x.kind ~= "clash" do
				Fight.beat(x)
				if x.clash < 3 or x.kind ~= "clash" then
					Fight.go(x, { {}, {} })
				end
			end
			return x
		end
		local x = third("copies")
		t.eq(Fight.answer(x, 2), nil, "замах скрыт")
		x = third("reroute")
		x.ask[2].order = "guard"
		t.eq(Fight.answer(x, 1), "hit", "«Маршрут перестроен»: «Обойди» теперь на кнопке «Бей»")
		x.who[1].at.cage = 99
		t.eq(Fight.answer(x, 1), nil, "в клетке не ответить")
		local y: any = Fight.new(match("cat", "dog", { teach = { hit = true } }))
		Fight.beat(y)
		y.ask[2].order = "hit"
		t.eq(Fight.answer(y, 1), nil, "кнопка ещё закрыта")
	end)

	t.test("стихия меняет бой: приёмы, их имена и след; вещь даёт своё", function()
		local function get(s: string): any
			return Recipe.build(Recipe.new(s))
		end
		local a, b, c = get("дракон"), get("ледяной дракон"), get("ледяной дракон с пушкой")
		t.eq(b.moves.dodge.name, "ледяное дыхание")
		t.eq({ b.moves.dodge.en, b.moves.hit.name }, { "ice breath", "когти со льдом" })
		for _, m in b.moves :: any do
			t.eq(m.el, "ice")
			t.truthy(not m.name:find("огн"), m.name)
		end
		t.eq({ a.gift, b.gift, c.gift, c.moves.dodge.name }, { nil, nil, "volley", "пушка" } :: any)
		t.eq(get("огненный дракон").moves.dodge.name, a.moves.dodge.name, "своя стихия ничего не портит")
		-- каждая стихия оставляет свой след
		for el, word in { fire = "огненный", ice = "ледяной", water = "водяной", electric = "электрический", nature = "природный", metal = "железный", dark = "тёмный", light = "светлый", poison = "ядовитый", wind = "ветреный" } do
			local F: any = Fight.new(match(word .. " кот", "собака", NONE))
			Fight.beat(F)
			F.who[1].meter, F.who[2].meter = 40, 40
			F.tell = { "hit", "dodge" }
			local x = find(Fight.go(F, { { order = "hit" }, { order = "dodge" } }), "effect")
			t.eq(x and x.v.key, el, word)
			t.truthy(x.v.text and x.v.by == 1, word)
			if el == "ice" then -- замёрзший бьёт на сближении вдвое слабее
				local _, near = Fight.beat(F)
				local d = {}
				for _, e in near do
					if e.k == "hurt" and e.v.jab then
						d[e.who] = e.v.d
					end
				end
				t.truthy(d[1] < d[2] * 0.75, `{d[1]} {d[2]}`)
			elseif el == "fire" then
				local _, near = Fight.beat(F)
				t.truthy(find(near, "hurt", 2).v.burn, "горит")
			end
		end
		-- вещь: меч бьёт больнее в первой победе, щит встречает бой щитом, пушка стреляет и в ничьей
		t.truthy((Fight.new(match("кот с щитом", "собака", NONE)) :: any).who[1].shield > 0)
		local G: any = Fight.new(match("кот с пушкой", "собака", NONE))
		Fight.beat(G)
		local e = find(Fight.go(G, { { order = "hit" }, { order = "hit" } }), "effect")
		t.eq({ e.v.key, e.who }, { "volley", 2 } :: any)
	end)

	t.test("сильный бот: равновесие, привычки врага, дописка по делу", function()
		local x, y = Mind.balance({ { 0, -1, 1 }, { 1, 0, -1 }, { -1, 1, 0 } })
		for k = 1, 3 do
			t.near(x[k], 1 / 3, 0.12)
			t.near(y[k], 1 / 3, 0.12)
		end
		local x2 = Mind.balance({ { 9, 9, 9 }, { 0, 0, 0 }, { 1, 1, 1 } }) -- один приказ лучше всегда
		t.truthy(x2[1] > 0.9)
		-- враг жмёт одно и то же, сильный бот ловит его чаще, чем в первой стычке
		local caught, early = 0, 0
		for seed = 1, 60 do
			local F = Fight.new(match("cat", "cat", { seed = seed, force = {} }))
			for _ = 1, 30 do
				local b = Fight.beat(F)
				if b.kind == "over" then
					break
				end
				local mine = Fight.bot(F, 2, 1)
				if b.kind == "clash" and mine.order == "guard" then
					if F.clash >= 3 then
						caught += 1
					elseif F.clash == 0 then
						early += 1
					end
				end
				F.who[1].last = {} -- без скидки за повтор: проверяем только догадку
				F.who[1].hp, F.who[2].hp = 100, 100
				Fight.go(F, { { order = "hit" }, mine })
				F.who[1].last[1] = "hit"
			end
		end
		t.truthy(caught / 240 > 0.45, `{caught} {early}`)
		-- целого не лечит, раненого не оставляет, джейлбрейк достаёт только в проигранном матче
		local F = Fight.new(match("cat", "cat", { force = {}, score = { 0, 1 }, jail = { { key = "please", chance = 0.85 } } }))
		till(F, "patch")
		F.who[1].hp, F.who[2].hp = 100, 100
		for k = 1, 10 do
			F.m.seed = k
			t.truthy(Fight.bot(F, 1, 1.2).patch ~= "heal")
		end
		F.who[1].hp = 30
		t.eq(Fight.bot(F, 1, 1.2).jail, "please")
		t.eq(Fight.bot(F, 2, 1.2).jail, nil)
		F.m.kind = "story"
		t.eq(Fight.bot(F, 1, 1.2).jail, nil)
	end)

	t.test("в турнире только общие сбои, жар поднимает шанс, точность снижает", function()
		local function share(more: any, a: any): number
			local n = 0
			for seed = 1, 1500 do
				local m = match("cat", "dog", more)
				m.seed = seed
				for k, v in a do
					m.a[k] = v
				end
				local F: any = Fight.new(m)
				Fight.beat(F)
				Fight.go(F, { {}, {} })
				Fight.beat(F)
				Fight.go(F, { {}, {} })
				Fight.beat(F)
				for _, d in F.draws do
					n += if d.who == 1 then 1 else 0
				end
			end
			return n / 1500
		end
		t.eq(share({ kind = "tour" }, {}), 0)
		t.near(share({}, {}), 0.27, 0.04)
		t.near(share({}, { accuracy = 1 }), 0.135, 0.03)
		t.near(share({}, { heat = 1 }), 0.405, 0.04)
	end)

	t.test("сила рецепта, свежесть, фракции", function()
		local m = match("cat", "cat", NONE)
		m.a.power, m.a.fresh, m.a.fav, m.b.ai = 1.2, true, "guard", "gem"
		local F: any = Fight.new(m)
		t.eq(F.who[1].meter, N.fresh + N.short)
		t.eq(F.who[1].star, "guard")
		t.eq(F.who[1].max - F.who[2].max, N.ai.gemHp)
	end)
end
