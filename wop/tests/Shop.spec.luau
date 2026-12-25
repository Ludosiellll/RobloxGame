--!strict
-- Магазин: пропуска, подписка, товары ровно один раз, подарок Двору, облики, отказы служб Roblox.
local Economy = require("../src/shared/core/Economy")
local Goods = require("../src/shared/data/Goods") :: any
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any
local en = require("../src/shared/data/en/Server") :: any
local fs = require("@lune/fs") :: any
local serde = require("@lune/serde") :: any

local IDS = { double = 11, nightshift = 12, gold = 13, album = 14, skins = 15, starter = 21, tokens1 = 22, train10 = 23, night2 = 24, rain = 25, gift = 26 }

return function(t: any)
	local k = Kit(t)
	local function start(o: any?): any
		local options = o or {}
		options.patch = { ["src/shared/data/Ids.luau"] = function()
			local s = ""
			for key, id in IDS do
				s ..= `{key} = {id}, `
			end
			return `return \{ {s} plus = "EXP-1" }`
		end }
		return k.server(options)
	end
	local receipts = 0
	-- чек от Roblox; вернёт ответ сервера
	local function pay(e: any, id: number, key: string, purchase: string?): string
		receipts += 1
		local answer = ""
		Stage.Engine.Scheduler.spawn(e.server, function()
			answer = tostring(e.server:service("MarketplaceService").callbacks.ProcessReceipt({ PlayerId = id, PurchaseId = purchase or `r{receipts}`, ProductId = (IDS :: any)[key] or 999, CurrencySpent = 1 }))
		end)
		e:run(1)
		return answer:match("%w+$") or answer
	end
	local function bought(e: any, id: number, key: string)
		Stage.Engine.Instances.emit(e.server:service("MarketplaceService"), "PromptGamePassPurchaseFinished", k.player(e, id), (IDS :: any)[key], true)
		e:run(0.5)
	end

	t.test("ключи и цены совпадают со store/goods.json", function()
		local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Shop%.spec%.?l?u?a?u?$", ""))
		for _, x in serde.decode("json", fs.readFile(root .. "store/goods.json")) do
			local item = Goods.by[x.key]
			t.truthy(item, x.key)
			t.eq({ item.kind, item.price }, { x.kind, x.price }, x.key)
			t.eq({ en[item.name], en[item.about] }, { x.name, x.desc }, x.key)
		end
	end)

	t.test("у каждого товара свой номер Roblox", function()
		local ids, seen = require("../src/shared/data/Ids") :: any, {}
		local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Shop%.spec%.?l?u?a?u?$", ""))
		local later = { bank2 = true, retry = true, poster = true, theme = true, birthbolt = true, birthdrone = true, birthcake = true, birthglitch = true, winstatue = true, windisco = true, winufo = true }
		for _, x in serde.decode("json", fs.readFile(root .. "store/goods.json")) do
			if later[x.key] and not ids[x.key] then -- ещё не заведён владельцем; без номера он скрыт
				continue
			end
			t.truthy(ids[x.key], x.key)
			t.eq(seen[ids[x.key]], nil, x.key)
			seen[ids[x.key]] = true
		end
	end)

	t.test("рождение и победа: без номера не продаются, купленный облик уходит в рецепт; тема раунда ждёт в запасе", function()
		local e = k.server({ patch = { ["src/shared/data/Ids.luau"] = function()
			return "return { birthcake = 41, winufo = 42, theme = 43, birthbolt = 0 }"
		end }, prices = { [41] = { PriceInRobux = 69, IsForSale = true }, [42] = { PriceInRobux = 69, IsForSale = true }, [43] = { PriceInRobux = 79, IsForSale = true } } })
		local c = k.enter(e, { id = 5 })
		e:run(1)
		t.eq({ c.me.goods.birthcake.price, c.me.goods.birthbolt, c.me.goods.birthdrone, c.me.goods.theme.price }, { 69, nil, nil, 79 })
		local function recipe(): any
			return k.on(e, function(need: any)
				return need("Base").recipe(k.player(e, 5), "злой кот")
			end)
		end
		t.eq({ recipe().birth, recipe().cheer }, {})
		k.act(c, "look", "birth", "bolt") -- не куплен
		t.eq(recipe().birth, nil)
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).looks.birth = "cake"
			need("Store").get(k.player(e, 5)).looks.cheer = "ufo"
		end)
		t.eq({ recipe().birth, recipe().cheer }, { "cake", "ufo" })
		k.on(e, function(need: any)
			local p = need("Store").get(k.player(e, 5))
			t.eq(need("Shop").take(k.player(e, 5), "theme"), false)
			p.credits.theme = 1
			t.eq({ need("Shop").take(k.player(e, 5), "theme"), need("Shop").take(k.player(e, 5), "theme") }, { true, false })
		end)
		k.clean(e)
	end)

	t.test("нет номера — нет товара", function()
		local e = k.server({ patch = { ["src/shared/data/Ids.luau"] = function()
			return "return {}"
		end } })
		local c = k.enter(e, { id = 5 })
		t.eq(c.me.goods, {})
		k.act(c, "shop", "double")
		t.eq(e.prompts, nil)
		k.clean(e)
	end)

	t.test("живые цены, снятое с продажи не показываем", function()
		local e = start({ prices = { [11] = { PriceInRobux = 199, IsForSale = true }, [22] = { PriceInRobux = 49, IsForSale = false } } })
		local c = k.enter(e, { id = 5 })
		e:run(2)
		t.eq(c.me.goods.double.price, 199)
		t.eq(c.me.goods.tokens1, nil)
		t.eq(c.me.goods.gold.price, 399) -- служба не ответила: цена из файла
		k.act(c, "shop", "tokens1")
		t.eq(e.prompts, nil)
		k.act(c, "shop", "double")
		t.eq(e.prompts[1].id, 11)
		k.clean(e)
	end)

	t.test("«Двойные токены» и «Ночная смена» действуют сразу", function()
		local e = start()
		k.put(e, 5, { v = 1, ai = "gpd", fights = 5 })
		local c = k.enter(e, { id = 5 })
		local cap = c.me.base.cap
		bought(e, 5, "double")
		bought(e, 5, "nightshift")
		t.eq(c.me.owns.double, true)
		t.near(c.me.base.cap, cap * 5, 5)
		local got = k.on(e, function(need: any)
			return need("Base").pay(k.player(e, 5), 60, "test")
		end)
		t.eq(got, 120)
		k.act(c, "shop", "double") -- уже есть: окно не открываем
		t.eq(e.prompts, nil)
		k.clean(e)
	end)

	t.test("«Ночная смена»: без игрока обучение вдвое быстрее", function()
		local e = start({ owns = { [12] = true } })
		local now = e:serverTime()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 9, fights = 5, train = { from = now - 3600, till = now + 7200 }, seen = now - 3600 })
		local c = k.enter(e, { id = 5 })
		t.near(c.me.train.till - e:serverTime(), 3600, 15)
		k.clean(e)
	end)

	t.test("токены за чек — ровно один раз, даже если Roblox спросит снова", function()
		local e = start()
		local c = k.enter(e, { id = 5 })
		t.eq(pay(e, 5, "tokens1", "x"), "PurchaseGranted")
		t.eq(pay(e, 5, "tokens1", "x"), "PurchaseGranted")
		t.eq(c.me.tokens, 1200)
		t.eq(k.saved(e, 5).tokens, 1200)
		t.eq(pay(e, 5, "неизвестный"), "NotProcessedYet")
		t.eq(pay(e, 99, "tokens1"), "NotProcessedYet") -- человека на сервере нет
		k.clean(e)
	end)

	t.test("пакет токенов растёт с базой: приходит ровно столько, сколько написано в лавке", function()
		local e = start()
		local slots = {}
		for n = 1, 6 do
			slots[`2-compute-{n}`], slots[`3-compute-{n}`] = "c_half", "c_half"
		end
		for f = 1, 3 do
			slots[`{f}-power-1`], slots[`{f}-cool-1`] = "w_gen", "k_radiator"
		end
		local now = e:serverTime()
		-- пленник временный: в пакет не идёт
		k.put(e, 5, { v = 1, ai = "gpd", fights = 5, floors = 3, slots = slots, prisoner = { p = "кот", ai = "gem", nick = "Bob", till = now + 9000 } })
		k.put(e, 6, { v = 1, ai = "gpd", fights = 5 })
		local c, small = k.enter(e, { id = 5 }), k.enter(e, { id = 6 })
		local hour = math.floor(Economy.nominal(slots) * 60)
		t.truthy(hour > 1200 and c.me.base.rate * 60 > hour)
		t.eq(c.me.goods.tokens1.tokens, hour)
		t.eq(small.me.goods.tokens1.tokens, 1200)
		pay(e, 5, "tokens1")
		pay(e, 6, "tokens1")
		t.eq({ c.me.tokens, small.me.tokens }, { hour, 1200 })
		k.clean(e)
	end)

	t.test("чек пришёл раньше, чем загрузилась запись: ждём её и выдаём", function()
		local e = start()
		e:join({ id = 5 })
		t.eq(pay(e, 5, "tokens1", "old"), "PurchaseGranted")
		t.eq(k.saved(e, 5).tokens, 1200)
		t.eq(pay(e, 5, "tokens1", "old"), "PurchaseGranted")
		t.eq(k.saved(e, 5).tokens, 1200)
		-- запись так и не загрузилась: товар не выдан, Roblox спросит снова
		local f = start({ storeFails = true })
		f:join({ id = 5 })
		local answer = "жду"
		Stage.Engine.Scheduler.spawn(f.server, function()
			answer = tostring(f.server:service("MarketplaceService").callbacks.ProcessReceipt({ PlayerId = 5, PurchaseId = "q", ProductId = 22 }))
		end)
		f:run(10)
		t.truthy(answer:find("NotProcessedYet"), answer)
		k.clean(e)
	end)

	t.test("Roblox молчал о пропусках: альбом и охрана целы, ответ пришёл — всё включилось", function()
		local e = start({ owns = { [12] = true, [13] = true, [14] = true }, marketFails = true })
		local album = {}
		for i = 1, 60 do
			album[i] = { p = `кот {i}`, n = 5, w = 1, ai = "gpd" }
		end
		local now = e:serverTime()
		local away = 5 * 3600
		k.put(e, 5, { v = 1, ai = "gpd", gen = 12, fights = 70, album = album, guards = { "кот 1", "кот 2", "кот 60" }, bankAt = now - away, seen = now - away, train = { from = now - away, till = now + 7200 } })
		local c = k.enter(e, { id = 5 })
		k.on(e, function(need: any)
			need("Goals").fought(k.player(e, 5), { kind = "story", win = true, prompt = "волк" })
		end)
		k.act(c, "guard", 5)
		t.eq({ #c.me.album, #c.me.guards, c.me.owns.album == true }, { 60, 3, false })
		e.options.marketFails = false
		e:run(60)
		t.eq({ c.me.owns.album, c.me.owns.nightshift, c.me.looks.base }, { true, true, "gold" })
		t.eq(c.me.gen, 13) -- пять часов без игрока пошли вдвое быстрее
		t.near(c.me.base.bank, 5 * 60 * Economy.rate(Economy.desk), 10)
		k.clean(e)
	end)

	t.test("чек без записи не подтверждаем; запись ожила — подтвердили, товар один", function()
		local e = start()
		local c = k.enter(e, { id = 5 })
		e.options.storeFails = true
		local answer = ""
		Stage.Engine.Scheduler.spawn(e.server, function()
			answer = tostring(e.server:service("MarketplaceService").callbacks.ProcessReceipt({ PlayerId = 5, PurchaseId = "y", ProductId = 22 }))
		end)
		e:run(9)
		t.truthy(answer:find("NotProcessedYet"), answer)
		e.options.storeFails = false
		t.eq(pay(e, 5, "tokens1", "y"), "PurchaseGranted")
		t.eq(c.me.tokens, 1200)
		k.clean(e)
	end)

	t.test("чек в тот миг, когда человек выходит: товар либо записан, либо не подтверждён", function()
		for i = 0, 8 do
			local e = start()
			local c = k.enter(e, { id = 5 })
			local answer = ""
			Stage.Engine.Scheduler.spawn(e.server, function()
				answer = tostring(e.server:service("MarketplaceService").callbacks.ProcessReceipt({ PlayerId = 5, PurchaseId = "z", ProductId = 22 }))
			end)
			e:run(i * 0.05)
			e:leave(c)
			e:run(3)
			local p = k.saved(e, 5)
			if answer:find("PurchaseGranted") then
				t.eq(p.tokens, 1200, `{i}`)
			end
			t.eq(p.tokens == 1200, table.find(p.receipts, "z") ~= nil, `{i}`)
			k.clean(e)
		end
	end)

	t.test("набор новичка: один раз, вывеска на стене и без перепродажи", function()
		local e = start()
		local c = k.enter(e, { id = 5 })
		t.truthy(c.me.goods.starter)
		pay(e, 5, "starter")
		t.eq(c.me.tokens, 600)
		t.eq(c.me.base.slots["1-decor-1"], "d_neon")
		t.eq(c.me.looks.coat, "starter")
		t.eq(c.me.goods.starter, nil)
		k.act(c, "sell", "1-decor-1")
		t.eq(c.me.tokens, 600)
		k.act(c, "buy", "1-decor-2", "d_neon") -- своя: ставится даром
		t.eq(c.me.tokens, 640) -- 40 — цель «Поставь первое железо»
		k.act(c, "buy", "1-decor-3", "d_neon") -- вторая уже за токены
		t.eq(c.me.base.slots["1-decor-3"], nil)
		k.clean(e)
	end)

	t.test("доучить: идёт — ускорит, не идёт — пригодится следующему", function()
		local e = start()
		local now = e:serverTime()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 9, fights = 5, train = { from = now, till = now + 3600 } })
		local c = k.enter(e, { id = 5 })
		local before = c.me.train.till
		pay(e, 5, "train10")
		t.eq(c.me.train.till, before - 600)
		for _ = 1, 5 do
			pay(e, 5, "train10")
		end
		e:run(2)
		t.eq(c.me.gen, 10)
		pay(e, 5, "train10")
		t.eq(c.me.rush, 600)
		k.act(c, "lesson", 1)
		k.act(c, "train")
		t.truthy(c.me.train.till - c.me.train.from >= Economy.trainTime(10, 5) * 0.85 - 601)
		t.eq(c.me.rush, 0)
		k.clean(e)
	end)

	t.test("второй ночной боец и запас: тратится один раз", function()
		local e = start()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 6, fights = 5 })
		local c = k.enter(e, { id = 5 })
		pay(e, 5, "night2")
		k.act(c, "night", c.me.nightPick[1])
		k.act(c, "night", c.me.nightPick[1]) -- то же слово покупку не тратит
		t.eq(c.me.credits.night2, 1)
		local word = c.me.nightPick[3]
		k.act(c, "night", word)
		t.eq(c.me.night.more, word)
		t.eq(c.me.credits.night2, nil)
		pay(e, 5, "rain")
		k.on(e, function(need: any)
			t.eq(need("Shop").take(k.player(e, 5), "rain"), true)
			t.eq(need("Shop").take(k.player(e, 5), "rain"), false)
		end)
		k.clean(e)
	end)

	t.test("подарок Двору: вдвое всем на сервере и тем, кто зашёл позже; через полчаса кончился", function()
		local e = start({ fps = 10 })
		local a, b = k.enter(e, { id = 5, name = "Ann" }), k.enter(e, { id = 6 })
		pay(e, 5, "gift")
		t.eq(k.told(b, "reward", "gift").from, "Ann")
		local late = k.enter(e, { id = 7 })
		for _, c in { a, b, late } do
			t.truthy(c.me.boost > e:serverTime())
		end
		local function got(): number
			return k.on(e, function(need: any)
				return need("Base").pay(k.player(e, 6), 10, "test")
			end)
		end
		t.eq(got(), 20)
		k.on(e, function(need: any)
			need("Base").boost = e:serverTime() - 1
		end)
		t.eq(got(), 10)
		k.clean(e)
	end)

	t.test("облики: только купленные и заслуженные", function()
		local e = start({ owns = { [15] = true } })
		local c = k.enter(e, { id = 5 })
		k.act(c, "look", "skin", "gold")
		t.eq(c.me.looks.skin, "gold")
		k.act(c, "look", "skin", "war")
		t.eq(c.me.looks.skin, "gold")
		k.act(c, "look", "base", "gold")
		t.eq(c.me.looks.base, nil)
		bought(e, 5, "gold")
		t.eq(c.me.looks.base, "gold")
		t.eq(c.me.owns.gold, true)
		k.act(c, "look", "fav", "dodge")
		t.eq(c.me.looks.fav, "dodge")
		e:leave(c)
		e:run(2)
		t.eq(k.saved(e, 5).looks, { skin = "gold", base = "gold", name = "gold", fav = "dodge" })
		k.clean(e)
	end)

	t.test("подписка на частном сервере снимает предел слов, служба правил молчит — строго", function()
		local e = start({ owner = 5, owns = { ["EXP-1"] = true }, policy = false })
		local c = k.enter(e, { id = 5 })
		t.eq(c.me.words, 30)
		t.eq(c.me.strict, true)
		k.clean(e)
	end)

	t.test("фильтр: съеденное слово выпадает, молчит — промпт не проходит", function()
		local e = start()
		local c = k.enter(e, { id = 5 })
		local function filter(...: any): any
			local args, out = table.pack(...), "ждём" :: any
			Stage.Engine.Scheduler.spawn(e.server, function()
				local folder = e.server:service("ServerScriptService").proxy.Server
				out = e.server:require(folder.Filter, nil)(k.player(e, 5), table.unpack(args, 1, args.n))
			end)
			e:run(2)
			return out
		end
		t.eq(filter("злой  кот"), "злой кот")
		t.eq(filter("злой badword кот"), "злой кот")
		t.eq(filter("badword"), nil)
		t.eq(filter("раз два три четыре", nil, 3), nil)
		t.eq(filter({}), nil)
		t.eq(filter("!!!"), nil)
		e.options.filterFails = true
		t.eq(filter("кот"), nil)
		t.eq(k.told(c, "toast"), "Проверка слов не ответила. Отправь ещё раз.")
		-- сбой на долю секунды игрок не замечает
		e.options.filterFails = nil
		local asked = 0
		setmetatable(e.options, { __index = function(_, key: any): any
			asked += if key == "filterFails" then 1 else 0
			return key == "filterFails" and asked == 1
		end })
		t.eq(filter("кот"), "кот")
		t.eq(asked, 2)
		filter("badword")
		t.eq(k.told(c, "toast"), "Roblox не пропустил этот промпт. Напиши иначе.")
		k.clean(e)
	end)

	t.test("незнакомые слова попадают в журнал", function()
		local e = start({})
		k.enter(e, { id = 5 })
		Stage.Engine.Scheduler.spawn(e.server, function()
			local proxy = e.server:service("ServerScriptService").proxy.Server
			local seat = e.server:require(proxy.Seat, nil).user(5)
			e.server:require(proxy.Filter, nil)(seat.player, "blorbo cat")
		end)
		e:run(127)
		t.eq(e.sorted.WoP_unknown, { blorbo = 1 })
		k.clean(e)
	end)

end
