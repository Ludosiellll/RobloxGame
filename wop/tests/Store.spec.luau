--!strict
-- Сохранение: запись и чтение, замок между серверами, сбои хранилища, мусор в записи, закрытие сервера.
local Kit = require("./PlayKit") :: any

return function(t: any)
	local k = Kit(t)

	t.test("вышел — записалось, вошёл — на месте; замок отпущен", function()
		local e = k.server()
		local c = k.enter(e, { id = 7 })
		k.act(c, "pick", "gem")
		t.truthy(k.row(e, 7).lock, "на время игры запись заперта")
		e:leave(c)
		e:run(2)
		t.eq(k.saved(e, 7).ai, "gem")
		t.eq(k.row(e, 7).lock, nil)
		t.eq(k.enter(e, { id = 7 }).me.ai, "gem")
		k.clean(e)
	end)

	t.test("вышел и сразу вернулся: старое не затирает новое", function()
		local e = k.server()
		k.put(e, 7, { v = 1, ai = "gpd", tokens = 500 })
		local c = k.enter(e, { id = 7 })
		k.act(c, "buy", "1-compute-1", "c_laptop")
		e:leave(c)
		local d = k.enter(e, { id = 7 })
		t.eq(d.me.tokens, 390)
		t.eq(d.me.base.slots["1-compute-1"], "c_laptop")
		k.clean(e)
	end)

	t.test("запись держит другой сервер: ждём; завис — забираем", function()
		local e = k.server()
		k.put(e, 7, { v = 1, ai = "gem", tokens = 9 }, "другой")
		local c = k.enter(e, { id = 7, wait = false })
		e:run(4)
		t.eq(c.me, nil)
		k.row(e, 7).lock = nil -- тот сервер сохранил и отпустил
		k.row(e, 7).data.tokens = 77
		e:run(5)
		t.eq(c.me.tokens, 77)
		k.put(e, 8, { v = 1, ai = "gem", tokens = 9 }, "умер")
		k.row(e, 8).at = e:serverTime() - 1000
		t.eq(k.enter(e, { id = 8, wait = 3 }).me.tokens, 9)
		k.clean(e)
	end)

	t.test("замок забрал другой сервер: больше туда не пишем", function()
		local e = k.server()
		k.put(e, 7, { v = 1, ai = "gem", tokens = 9 })
		local c = k.enter(e, { id = 7 })
		k.row(e, 7).lock = "другой"
		k.row(e, 7).data.tokens = 1000
		k.act(c, "gift")
		e:leave(c)
		e:run(3)
		t.eq(k.saved(e, 7).tokens, 1000)
		t.eq(k.row(e, 7).lock, "другой")
		k.clean(e)
	end)

	t.test("хранилище молчит: играть можно, старое не трогаем", function()
		local e = k.server({ storeFails = true })
		k.put(e, 7, { v = 1, ai = "gem", tokens = 900 })
		local c = k.enter(e, { id = 7, wait = 60 })
		t.eq(k.told(c, "toast"), "Сохранения Roblox не отвечают: сегодня прогресс не запишется.")
		k.act(c, "pick", "gpd")
		t.eq(c.me.ai, "gpd")
		e.options.storeFails = false
		e:leave(c)
		e:run(5)
		t.eq(k.saved(e, 7).tokens, 900)
		k.clean(e)
	end)

	t.test("отказ 403 одному игроку: остальные пишутся, их чеки не теряются", function()
		local e = k.server({ studio = false })
		k.put(e, 5, { v = 1, ai = "gpd", tokens = 100 })
		k.put(e, 6, { v = 1, ai = "gpd", tokens = 700 })
		local c = k.enter(e, { id = 5 })
		e.options.forbidden = "p6"
		local d = k.enter(e, { id = 6, wait = 60 })
		t.eq(k.told(d, "toast"), "Сохранения Roblox не отвечают: сегодня прогресс не запишется.")
		t.eq(k.on(e, function(need: any): any
			local Store = need("Store")
			need("Base").give(k.player(e, 5), 50, "test")
			return { Store.safe(k.player(e, 5)), Store.safe(k.player(e, 6)) }
		end), { true, false })
		e:leave(c)
		e:leave(d)
		e.options.forbidden = nil
		e:run(5)
		t.eq({ k.saved(e, 5).tokens, k.saved(e, 6).tokens }, { 150, 700 })
		-- хранилища нет вовсе: в настоящей игре это не «играем из памяти», покупки ждут
		local f = k.server({ studio = false, published = false })
		k.enter(f, { id = 7, wait = 60 })
		t.eq(k.on(f, function(need: any): any
			return need("Store").safe(k.player(f, 7))
		end), false)
		k.clean(e)
	end)

	t.test("место не опубликовано: игра идёт из памяти", function()
		local e = k.server({ published = false })
		local c = k.enter(e, { id = 7 })
		k.act(c, "pick", "grok")
		t.eq(c.me.ai, "grok")
		e:leave(c)
		e:run(2)
		k.clean(e)
	end)

	t.test("запись новее сервера не трогаем", function()
		local e = k.server()
		k.put(e, 7, { v = 99, tokens = 5, future = true })
		local c = k.enter(e, { id = 7 })
		e:leave(c)
		e:run(2)
		t.eq(k.saved(e, 7), { v = 99, tokens = 5, future = true })
		k.clean(e)
	end)

	t.test("мусор в записи: берём, что похоже на правду", function()
		local e = k.server()
		local now = e:serverTime()
		k.put(e, 7, {
			v = 1, ai = "лишний", tokens = -5, gen = 0, floors = 99, bank = "много", bankAt = now + 1e6, up = { context = 50, params = "x" }, perks = { "miner", "miner", "нет", 5 },
			slots = { ["1-compute-1"] = "c_laptop", ["1-compute-2"] = "k_fan", ["9-compute-1"] = "c_laptop", ["мусор"] = 5 }, train = { from = 1, till = now + 1e9 }, lessons = { { key = 5 }, 7 },
			night = { word = "кот", till = now + 1e9 }, album = { { p = "кот", n = 3 }, 5, { n = 1 } }, looks = { skin = "нет", coat = 5 }, daily = "сегодня", jails = { forget = 2, x = "y" }, receipts = { "r", 4 },
		})
		local me = k.enter(e, { id = 7 }).me
		t.eq({ me.ai, me.tokens, me.gen, me.base.floors, me.base.bank < 1 }, { nil :: any, 0, 1, 6, true })
		t.eq(me.base.slots, { ["1-compute-1"] = "c_laptop" })
		t.eq(me.up, { context = 4, params = 0, accuracy = 0, patches = 0 })
		t.eq(me.perks, { "miner" })
		t.truthy(me.train.till <= now + 8 * 3600 + 30)
		t.eq(me.lessons, nil)
		t.eq(#me.album, 1)
		t.eq(me.jails, { forget = 2 })
		k.clean(e)
	end)

	t.test("сервер закрывается: всё записано и отпущено", function()
		local e = k.server()
		for i = 1, 4 do
			local c = k.enter(e, { id = i })
			k.act(c, "pick", "gpd")
		end
		e:close()
		for i = 1, 4 do
			t.eq(k.saved(e, i).ai, "gpd")
			t.eq(k.row(e, i).lock, nil)
		end
		k.clean(e)
	end)

	t.test("автосохранение идёт и без выхода", function()
		local e = k.server()
		local c = k.enter(e, { id = 7 })
		k.act(c, "pick", "gem")
		e:run(95)
		t.eq(k.saved(e, 7).ai, "gem")
		k.clean(e)
	end)
end
