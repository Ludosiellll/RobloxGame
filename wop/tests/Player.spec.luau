--!strict
-- Дорога игрока на сервере: выбор ИИ, бой, железо, обучение, ночь, мелкие дела, подарок, выходы посреди дела.
local Economy = require("../src/shared/core/Economy")
local Kit = require("./PlayKit") :: any
local fs = require("@lune/fs") :: any
local Lessons = require("../src/shared/data/Lessons")
local Lexicon = require("../src/shared/core/Lexicon") :: any

return function(t: any)
	local k = Kit(t)
	local function fought(e: any, id: number, o: any): number
		return k.on(e, function(need: any)
			return need("Goals").fought(k.player(e, id), o)
		end)
	end

	t.test("новичок: ИИ, победа, первое железо, второе поколение", function()
		local e = k.server()
		local c = k.enter(e, { id = 5, name = "Kira", locale = "ru-ru" })
		t.eq(c.me.gen, 1)
		t.eq(c.me.lang, "ru")
		t.eq(#c.me.goals, 8)
		t.eq(c.me.words, 5) -- с первого боя
		k.act(c, "pick", "gpt")
		t.eq(c.me.ai, nil)
		k.act(c, "pick", "claw")
		t.eq(c.me.ai, "claw")
		k.act(c, "buy", "1-compute-1", "c_laptop") -- денег нет
		t.eq(c.me.base.slots, {})
		t.truthy(k.told(c, "toast") == "Не хватает токенов: {n}")
		fought(e, 5, { kind = "tutorial", win = true, prompt = "огненный кот" })
		e:run(0.5)
		t.truthy(c.me.tokens >= 150, `после первого боя {c.me.tokens}, а карта стоит 150`)
		t.eq(c.me.album[1], { p = "огненный кот", n = 1, w = 1, ai = "claw" })
		t.eq(c.me.stars["кот"], 1)
		k.act(c, "buy", "1-compute-1", "c_laptop")
		t.eq(c.me.base.slots["1-compute-1"], "c_laptop")
		t.eq(c.me.base.compute, 10)
		t.eq(k.told(c, "reward", "box").slot, "1-compute-1")
		k.act(c, "train")
		local wait = c.me.train.till - c.me.train.from
		t.truthy(wait <= 60, `первое обучение {wait} с`)
		t.eq(#c.me.next, 3)
		e:run(wait + 2)
		t.eq(c.me.gen, 2)
		t.eq(#c.me.lessons, 3)
		k.act(c, "train") -- сначала выбери урок
		t.eq(c.me.train, nil)
		k.act(c, "lesson", 4)
		k.act(c, "lesson", "1")
		t.eq(#c.me.lessons, 3)
		k.act(c, "lesson", 1)
		t.eq(c.me.up.context, 1)
		t.eq(c.me.lessons, nil)
		t.eq(c.me.words, 6)
		k.act(c, "train")
		t.truthy(c.me.train.till - c.me.train.from <= 60, "второе обучение дольше минуты")
		-- война ИИ и аналитика услышали
		local steps = {}
		for _, x in e.analytics do
			if x[1] == "LogOnboardingFunnelStepEvent" then
				steps[x[2]] = true
			end
		end
		for _, n in { 1, 2, 4, 5, 6, 7 } do
			t.truthy(steps[n], `нет шага воронки {n}`)
		end
		k.clean(e)
	end)

	t.test("железо: чужие места, высокие ступени, свет, продажа, этаж", function()
		local e = k.server()
		k.put(e, 5, { v = 1, ai = "gpd", tokens = 5000, fights = 3 })
		local c = k.enter(e, { id = 5, locale = "ru-ru" })
		for _, bad in { { "2-compute-1", "c_laptop" }, { "1-compute-9", "c_laptop" }, { "1-compute-1", "k_fan" }, { "1-compute-1", "нет" }, { 5, {} }, { "1-compute-1" } } :: { { any } } do
			k.act(c, "buy", bad[1], bad[2])
		end
		t.eq(c.me.tokens, 5000)
		k.act(c, "buy", "1-compute-1", "c_gaming")
		t.eq(c.me.tokens, 5000)
		local text, args = k.told(c, "toast")
		t.eq(text, "Такое железо привезут, когда будет этаж {n}")
		t.eq(args.n, 2)
		for n = 1, 4 do
			k.act(c, "buy", `1-compute-{n}`, "c_tower")
		end
		t.eq(c.me.tokens, 5000 - 4 * 390 + 40) -- и цель «Поставь первое железо»
		t.truthy(next(c.me.base.off), "розетка потянула четыре блока")
		t.truthy((k.told(c, "toast") :: string):find("Не хватает света", 1, true))
		k.act(c, "buy", "1-power-1", "w_strip")
		t.eq(next(c.me.base.off), nil)
		t.truthy(c.me.base.hot > 0)
		k.act(c, "buy", "1-cool-1", "k_fan")
		t.eq(c.me.base.hot, 0)
		t.eq(c.me.base.compute, 5 + 4 * 11)
		local had = c.me.tokens
		k.act(c, "sell", "1-compute-1")
		t.eq(c.me.tokens, had + 195)
		k.act(c, "sell", "1-compute-1") -- второй раз продавать нечего
		t.eq(c.me.tokens, had + 195)
		k.act(c, "buy", "1-compute-2", "c_laptop") -- замена на дешёвое: сдача
		t.eq(c.me.tokens, had + 195 + 195 - 150)
		k.act(c, "floor")
		t.eq(c.me.base.floors, 2)
		k.act(c, "buy", "2-compute-6", "c_gaming")
		t.eq(c.me.base.slots["2-compute-6"], "c_gaming")
		k.clean(e)
	end)

	t.test("копилка растёт сама, без игрока — до предела, забрать можно один раз", function()
		local e = k.server()
		local rate = Economy.base({ ["1-compute-1"] = "c_laptop" }).rate
		k.put(e, 5, { v = 1, ai = "gpd", fights = 3, slots = { ["1-compute-1"] = "c_laptop" }, bank = 0, bankAt = e:serverTime() - 600, seen = e:serverTime() - 600 })
		k.put(e, 6, { v = 1, ai = "gpd", fights = 3, bank = 0, bankAt = e:serverTime() - 90 * 86400 })
		local c, d = k.enter(e, { id = 5 }), k.enter(e, { id = 6 })
		t.near(c.me.base.bank, rate * 10, rate / 2)
		t.eq(d.me.base.bank, d.me.base.cap)
		t.eq(k.told(c, "reward", "away").tokens, math.floor(rate * 10))
		k.act(c, "collect")
		k.act(c, "collect")
		t.near(c.me.tokens, rate * 10 + 40, 3) -- и цель «Забери токены»
		k.clean(e)
	end)

	t.test("новая карта ускоряет обучение, что уже идёт; обучение идёт без игрока", function()
		local e = k.server()
		local now = e:serverTime()
		k.put(e, 5, { v = 1, ai = "gpd", tokens = 1000, fights = 3, gen = 9, train = { from = now, till = now + 4000 } })
		k.put(e, 6, { v = 1, ai = "gpd", gen = 9, train = { from = now - 9000, till = now - 100 }, seen = now - 9000 })
		local c, d = k.enter(e, { id = 5 }), k.enter(e, { id = 6 })
		k.act(c, "buy", "1-compute-1", "c_laptop") -- вычислений вдвое больше
		t.near(c.me.train.till - e:serverTime(), 2000, 20)
		k.act(c, "sell", "1-compute-1")
		t.near(c.me.train.till - e:serverTime(), 4000, 40)
		e:run(1.5)
		t.eq(d.me.gen, 10)
		t.eq(#d.me.lessons, 3)
		k.clean(e)
	end)

	t.test("обучение помнит работу, а не срок: продать питание и купить обратно ничего не даёт", function()
		local slots = {}
		for f = 1, 3 do
			for n = 1, if f == 1 then 4 else 6 do
				slots[`{f}-compute-{n}`] = "c_half"
			end
			slots[`{f}-power-1`], slots[`{f}-cool-1`] = "w_gen", "k_radiator"
		end
		for _, first in { true, false } do -- продать до начала обучения или после
			local e = k.server()
			k.put(e, 5, { v = 1, ai = "gpd", gen = 19, fights = 70, floors = 3, tokens = 100000, slots = slots })
			local c = k.enter(e, { id = 5 })
			local function left(): number
				return c.me.train.till - e:serverTime()
			end
			local honest = Economy.trainTime(19, c.me.base.compute)
			local function power(on: boolean)
				for f = 1, 3 do
					if on then
						k.act(c, "buy", `{f}-power-1`, "w_gen")
					else
						k.act(c, "sell", `{f}-power-1`)
					end
				end
			end
			if first then
				power(false)
				k.act(c, "train")
			else
				k.act(c, "train")
				power(false)
			end
			t.near(left(), 8 * 3600, 5) -- дольше восьми часов не ждут никогда
			power(true)
			t.near(left(), honest, 10)
			k.clean(e)
		end
	end)

	t.test("уроки: у любого поколения три разные карточки, линии кончаются", function()
		local e = k.server()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 4 })
		k.enter(e, { id = 5 })
		k.on(e, function(need: any)
			local Train, Store = need("Train"), need("Store")
			for id = 1, 30 do
				local p = Store.fresh()
				for gen = 1, 60 do
					p.gen = gen
					local cards = Train.cards(p, id)
					t.eq(#cards, 3)
					t.truthy(cards[1].key ~= cards[2].key and cards[2].key ~= cards[3].key and cards[1].key ~= cards[3].key, `{id}/{gen}`)
					t.eq(Train.cards(p, id), cards)
					local c = cards[1 + gen % 3]
					if c.kind == "line" then
						p.up[c.key] += 1
						t.truthy(p.up[c.key] <= Lessons.by[c.key].max)
					elseif c.kind == "perk" then
						t.truthy(not table.find(p.perks, c.key))
						table.insert(p.perks, c.key)
					end
				end
			end
		end)
		k.clean(e)
	end)

	t.test("ночь: слово, силуэт, утром звезда и бесплатный бой", function()
		local e = k.server()
		local now = e:serverTime()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 4, fights = 9 })
		local c = k.enter(e, { id = 5 })
		k.act(c, "night", "бульдозер")
		t.eq(c.me.night, nil)
		local word = c.me.nightPick[2]
		k.act(c, "night", word)
		t.eq(c.me.night.word, word)
		k.act(c, "night", c.me.nightPick[1]) -- второго силуэта не куплено
		t.eq(c.me.night.more, nil)
		k.act(c, "wake")
		t.eq(c.me.night.word, word)
		e:leave(c)
		e:run(2)
		local data = k.saved(e, 5)
		data.night.till = now
		local d = k.enter(e, { id = 5 })
		k.act(d, "wake")
		t.eq(d.me.night, nil)
		t.eq(d.me.wake, word)
		t.eq(d.me.stars[Lexicon.parse(word).main.id], 1)
		k.on(e, function(need: any)
			t.eq(need("Train").waking(k.player(e, 5)), word)
			need("Train").woke(k.player(e, 5))
		end)
		e:run(0.5)
		t.eq(d.me.wake, nil)
		k.clean(e)
	end)

	t.test("мелкие дела: приходят сами, не быстрее рук, платят один раз", function()
		local e = k.server()
		k.put(e, 5, { v = 1, ai = "gpd", fights = 9, slots = { ["1-compute-1"] = "c_laptop" } })
		local c = k.enter(e, { id = 5 })
		t.truthy(e:run(70, function()
			return c.me.chore ~= nil
		end), "дело не пришло")
		local chore, had = c.me.chore, c.me.tokens
		k.act(c, "chores", chore.id) -- быстрее, чем могут руки
		t.eq(c.me.tokens, had)
		e:run(3)
		k.act(c, "chores", chore.id + 1)
		t.eq(c.me.tokens, had)
		k.act(c, "chores", chore.id)
		local pay = c.me.tokens - had - 60 -- цель «Почини что-нибудь»
		t.truthy(pay >= 8 and pay <= 24, `заплатили {pay}`)
		k.act(c, "chores", chore.id)
		t.eq(c.me.tokens, had + pay + 60)
		t.eq(c.me.chore, nil)
		k.clean(e)
	end)

	t.test("подарок, серия и коды", function()
		local e = k.server()
		local now = e:serverTime()
		k.put(e, 5, { v = 1, ai = "gpd", fights = 9, daily = { streak = 6, gift = now - 3600, day = 0 } })
		k.put(e, 6, { v = 1, ai = "gpd", fights = 9, daily = { streak = 6, gift = now - 40 * 3600, day = 0 } })
		local c, d = k.enter(e, { id = 5 }), k.enter(e, { id = 6 })
		k.act(c, "gift")
		k.act(c, "gift")
		t.eq(c.me.daily.streak, 7)
		t.eq(c.me.shadow, 3)
		k.act(d, "gift")
		t.eq(d.me.daily.streak, 1)
		local had = c.me.tokens
		k.act(c, "code", " war ")
		t.eq(c.me.tokens, had + 300)
		k.act(c, "code", "WAR")
		t.eq(c.me.tokens, had + 300)
		t.eq(k.told(c, "toast"), "Этот код ты уже вводил.")
		for _ = 1, 8 do
			k.act(c, "code", "нет")
		end
		t.eq(k.told(c, "toast"), "Слишком много попыток, подожди минуту.")
		k.clean(e)
	end)

	t.test("война ИИ и таблица недели; хранилище молчит — очки не пропадают", function()
		local e = k.server()
		local week = Economy.week(e:serverTime())
		e.sorted = { [`WoP_war_{week - 1}`] = { gpd = 90, claw = 40 } }
		k.put(e, 5, { v = 1, ai = "gpd", fights = 9, week = week - 1, warred = week - 1, points = 30 })
		local c, d = k.enter(e, { id = 5, name = "Ann" }), k.enter(e, { id = 6, name = "Bob" })
		k.act(d, "pick", "deep")
		t.eq(c.me.points, 0)
		e.options.sortedFails = true
		fought(e, 5, { kind = "duel", win = true, prompt = "кот", human = true, foe = 6 })
		fought(e, 6, { kind = "duel", win = false, prompt = "пес", human = true, foe = 5 })
		e:run(80)
		t.eq(next(e.sorted[`WoP_war_{week}`] or {}), nil)
		e.options.sortedFails = false
		e:run(80)
		t.eq(e.sorted[`WoP_war_{week}`], { gpd = 3, deep = 1 })
		t.eq(e.sorted[`WoP_week_{week}`], { ["5"] = 3, ["6"] = 1 })
		local last = c.worlds[#c.worlds]
		t.eq(last[1], "week")
		t.eq(last[2].top[1], { user = 5, nick = "Ann", points = 3 })
		t.eq(last[2].last, "gpd")
		t.truthy(c.me.owns.war, "корону за прошлую неделю не дали")
		-- шестой бой с тем же человеком очков не даёт
		for _ = 1, 9 do
			fought(e, 5, { kind = "duel", win = true, prompt = "кот", human = true, foe = 6 })
		end
		e:run(0.3)
		t.eq(c.me.points, 15)
		-- сменить ИИ — раз в неделю
		k.act(c, "pick", "grok")
		k.act(c, "pick", "gem")
		t.eq(c.me.ai, "grok")
		k.clean(e)
	end)

	t.test("альбом: двадцать мест, охрану не вытесняет", function()
		local e = k.server()
		local c = k.enter(e, { id = 5 })
		k.act(c, "pick", "gpd")
		for i = 1, 5 do
			fought(e, 5, { kind = "story", win = i % 2 == 0, prompt = `кот {i}` })
		end
		k.act(c, "guard", 5)
		t.eq(c.me.guard, 5)
		for i = 6, 40 do
			fought(e, 5, { kind = "story", win = true, prompt = `кот {i}` })
		end
		e:run(0.3)
		t.eq(#c.me.album, 20)
		t.eq(c.me.album[c.me.guard].p, "кот 1")
		k.act(c, "guard", 3)
		t.eq(#c.me.guards, 1)
		t.eq(c.me.guard, 3)
		k.act(c, "guard", 3)
		t.eq(c.me.guard, nil)
		k.act(c, "guard", 0 / 0)
		k.clean(e)
	end)

	t.test("рецепт: с людьми равны, на лестнице сила из уроков не больше 1,2", function()
		local e = k.server()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 40, up = { context = 5, params = 10, accuracy = 10, patches = 3 }, words = { ["кот"] = 20, ["дракон"] = 100 } })
		k.enter(e, { id = 5 })
		k.on(e, function(need: any)
			local Base, player = need("Base"), k.player(e, 5)
			local a, b = Base.recipe(player, "злой кот", nil, true), Base.recipe(player, "злой кот", nil, false)
			t.eq({ a.power, a.accuracy, a.patches }, { 1, 0.5, 3 })
			t.eq({ b.power, b.patches }, { 1.2, 6 })
			t.eq(b.stars["кот"], 3)
			t.eq({ b.scene, a.scene, Base.recipe(player, "злой дракон", nil, true).scene }, { nil, nil, "дракон" } :: any)
			t.eq(Base.words(player, true), 8)
			t.eq(Base.words(player, false), 9)
		end)
		k.clean(e)
	end)

	t.test("мусор от клиента и частые просьбы ничего не ломают", function()
		local e = k.server()
		local c = k.enter(e, { id = 5 })
		local junk = { nil, 0, -1, 1.5, 1e300, "", "кот", {}, { {} }, true, 0 / 0 } :: { any }
		for _, name in { "pick", "buy", "sell", "floor", "collect", "train", "lesson", "night", "wake", "chores", "gift", "code", "look", "shop", "step", "guard", "model", "нет", "__index" } do
			for i = 1, 11 do
				k.act(c, name, junk[i], junk[12 - i])
			end
		end
		k.act(c, junk[8], 1)
		e:run(3)
		local before = #c.tells
		k.act(c, "floor") -- один ответ на одну просьбу
		t.eq(#c.tells, before + 1)
		e:run(3)
		k.burst(c, 200, "floor") -- двести за раз: пройдёт только запас
		t.truthy(#c.tells - before <= 1 + 24 + 10, `ответов {#c.tells - before}`)
		t.truthy(#c.tells - before >= 24)
		k.act(c, "step", 7)
		t.eq(c.me.step, 7)
		k.clean(e)
	end)

	t.test("выход посреди любого дела: ни ошибки, ни потерянных денег", function()
		local e = k.server()
		for i = 0, 11 do
			local c = k.enter(e, { id = 50, wait = if i == 0 then false else nil })
			for _, a in { { "pick", "gem" }, { "floor" }, { "buy", "1-compute-1", "c_laptop" }, { "train" }, { "gift" }, { "code", "ROOFTOP" }, { "collect" } } :: { { any } } do
				k.send(c, table.unpack(a))
			end
			e:run(i * 0.07)
			e:leave(c)
			if i % 3 == 0 then
				e:run(1.5)
			end
		end
		e:run(5)
		local p = k.saved(e, 50)
		t.eq(p.ai, "gem")
		t.eq(#p.codes, 1)
		t.truthy(p.tokens > 0)
		t.eq(k.row(e, 50).lock, nil)
		k.clean(e)
	end)

	t.test("ночные слова и слова уроков есть в словаре на обоих языках, каждая строка переведена", function()
		local en, yard = require("../src/shared/data/en/Server") :: any, require("../src/shared/data/en/Yard") :: any
		for _, w in Lessons.words do
			local a, b = Lexicon.parse(w).main, Lexicon.parse(en[w] or "").main
			t.truthy(a and b and a.id == b.id, `{w} — {en[w]}`)
		end
		local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Player%.spec%.?l?u?a?u?$", ""))
		for _, name in { "server/Base", "server/Chores", "server/Daily", "server/Filter", "server/Goals", "server/Main.server", "server/Ads", "server/Rooms", "shared/data/Rooms", "server/Vip", "shared/data/Season", "server/Shop", "server/Train", "shared/data/Goods", "shared/data/Lessons" } do
			for line in (fs.readFile(`{root}src/{name}.luau`) :: string):gmatch("[^\n]+") do
				line = line:gsub("%s*%-%- .*$", "")
				if not line:find("warn%(") and not line:find("print%(") then
					for text in line:gmatch('"([^"]*)"') do
						if text:find("[\208\209]") then
							t.truthy(en[text] or yard[text], `{name}: нет перевода «{text}»`)
						end
					end
				end
			end
		end
	end)
end
