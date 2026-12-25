--!strict
-- Что видят другие и как люди находят друг друга: показной текст, клетка по записи, вести, кубок, выход из боя, длинные строки, чужой сервер.
local Cycle = require("../src/shared/core/Cycle") :: any
local Kit = require("./FightKit") :: any

-- Чужой сервер: общая таблица вместо MemoryStore, переезд — запись в went. Ставим до первого сервера: движок запоминает методы.
local Engine = (require("./Stage") :: any).Engine
local Instances = Engine.Instances
local rows: { [string]: any } = {}
local ghosts: { [string]: number } = {} -- ключ записи → срок
local broken = false
Instances.class("MemoryStoreService").GetSortedMap = function(d: any, name: any): any
	local function live()
		if broken then
			error("MemoryStore: throttled", 0)
		end
	end
	if not d.world.engine.options.travel then
		error("нет службы", 0)
	end
	local on = name == "prompts_queue"
	return {
		SetAsync = function(_, key: any, value: any, life: any)
			live()
			if on then
				rows[key] = table.clone(value)
				else
					ghosts[key] = life
			end
		end,
		RemoveAsync = function(_, key: any)
			live()
			rows[key] = nil
		end,
		UpdateAsync = function(_, key: any, fn: any): any
			live()
			local new = fn(if rows[key] then table.clone(rows[key]) else nil, 0)
			if new ~= nil then
				rows[key] = new
			end
			return new
		end,
		GetRangeAsync = function(): any
			live()
			local out = {}
			for key, value in if on then rows else {} do
				table.insert(out, { key = key, value = table.clone(value) })
			end
			return out
		end,
	}
end
local went: { any } = {}
Instances.class("TeleportOptions").SetTeleportData = function(_, bag: any)
	assert(type(bag.duel) == "number")
end
Instances.class("TeleportService").TeleportAsync = function(d: any, place: any, players: any, options: any)
	if d.world.engine.options.travel == "fails" then
		error("HTTP 500", 0)
	end
	table.insert(went, { place = place, n = #players })
end

return function(t: any)
	local k = Kit(t)
	local SECRET = { "зюмбрик", "пупкинс", "89161234567" }
	-- нет ли тайных слов в письмах
	local function leak(x: any, seen: any?): string?
		if type(x) == "string" then
			for _, w in SECRET do
				if x:find(w, 1, true) then
					return x
				end
			end
		elseif type(x) == "table" then
			for _, y in x do
				local s = leak(y)
				if s then
					return s
				end
			end
		end
		return nil
	end

	t.test("дуэль: чужие слова вне словаря не видны ни сопернику, ни зрителю, автор видит всё", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2)
		local a = k.fighter(e, { id = 1, name = "Ann", say = function(_, _, n)
			return ({ "огненный кот зюмбрик", "дракон пупкинс 89161234567" })[n] or "зюмбрик"
		end })
		local b, c = k.fighter(e, { id = 2, name = "Bob" }), k.fighter(e, { id = 3, name = "Cat" })
		k.act(a, "queue", true)
		k.act(b, "queue", true)
		k.till(e, b, "done", 200)
		e:run(1)
		for _, x in { b, c } do
			t.eq(leak(x.log) or leak(x.tells) or leak(x.worlds) or leak(x.me), nil)
		end
		local mine
		for _, x in a.log do
			mine = if x[1] == "open" and not mine then x[2] else mine
		end
		t.truthy(leak(mine), "автор не видит своего промпта")
		k.clean(e)
	end)

	t.test("дописка не становится чатом", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2)
		local a, b = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" })
		k.act(a, "queue", true)
		k.act(b, "queue", true)
		for _ = 1, 150 do
			k.send(a, "patch", "щит зюмбрик")
			e:run(0.5)
			if k.mine(a) and k.mine(a).state == "done" then
				break
			end
		end
		t.eq(leak(b.log), nil)
		k.clean(e)
	end)

	t.test("сохранённое чужое показываем заново проверенным: пленник, «Отбить», участок", function()
		local e = k.arena()
		local till = e:serverTime() + 9999
		k.skilled(e, 1, {
			grudge = { p = "кот", nick = "Bob", foe = "дракон зюмбрик badword", ai = "gpd", till = till }, more = { grudgeUser = 2 },
			prisoner = { p = "пупкинс слон", ai = "gpd", nick = "Bob", till = till }, guards = { "робот зюмбрик" },
		})
		local a, b = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" })
		e:run(3)
		k.on(e, function(need: any) -- письма до подписки клиента движок теста отдаёт не по порядку
			need("Seat").me(need("Seat").user(1).player)
		end)
		e:run(1)
		t.eq(leak(a.me) or leak(b.worlds), nil)
		t.eq(a.me.prisoner.p, "… слон")
		k.act(a, "revenge")
		k.till(e, a, "fight", 20)
		t.eq(leak(a.log), nil)
		k.clean(e)
	end)

	t.test("вызов и очередь: после первого боя, с любого места сервера", function()
		local e = k.arena()
		k.skilled(e, 1, { gen = 1, fights = 1 })
		k.skilled(e, 2, { gen = 2, fights = 1 })
		local a, b, c = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob", locale = "ru-ru" }), k.fighter(e, { id = 3, name = "Cat", locale = "ru-ru" })
		k.act(c, "pick", "gpd")
		k.act(c, "challenge", 1)
		t.truthy(k.told(c, "toast"):find("первый бой", 1, true))
		k.act(c, "queue", true)
		t.eq(c.me.busy, nil)
		k.act(a, "queue", true)
		t.eq(a.me.busy, "queue")
		k.act(a, "challenge", 2)
		k.act(b, "accept", 1)
		t.eq(k.till(e, b, "write", 6).kind, "friend")
		k.clean(e)
	end)

	t.test("очередь новичка: ровня — живой бой, опытный рядом — нет, тогда бот по силе, а не запись", function()
		local e = k.arena()
		k.skilled(e, 1, { gen = 1, fights = 1, rung = 1 })
		k.skilled(e, 2, { gen = 9, fights = 90, rung = 30 })
		k.skilled(e, 3, { gen = 2, fights = 4, rung = 2 })
		k.skilled(e, 4, { gen = 9, fights = 80, rung = 28 })
		local cs = {}
		for i = 1, 4 do
			cs[i] = k.fighter(e, { id = i, name = `P{i}`, locale = "ru-ru" })
		end
		local function foe(c: any): any
			local s, i = k.mine(c)
			return s and s.sides[3 - (i :: number)]
		end
		k.act(cs[1], "queue", true)
		k.act(cs[2], "queue", true)
		e:run(5)
		t.eq({ cs[1].me.busy, cs[2].me.busy }, { "queue", "queue" })
		k.act(cs[4], "queue", true) -- опытному есть пара, хотя новичок встал раньше
		e:run(1.5)
		t.eq({ foe(cs[2]).user, cs[1].me.busy }, { 4, "queue" } :: any)
		e:run(5)
		t.eq(foe(cs[1]).bot, true)
		k.act(cs[1], "leave")
		e:run(1)
		k.act(cs[1], "queue", true)
		k.act(cs[3], "queue", true)
		e:run(2)
		t.eq({ foe(cs[1]).user, foe(cs[3]).user }, { 3, 1 })
		k.clean(e)
	end)

	t.test("друг рядом: токенов на десятую больше", function()
		local e = k.arena({ friends = { ["1-2"] = true } })
		k.skilled(e, 1)
		k.skilled(e, 2)
		k.skilled(e, 3)
		local a = k.fighter(e, { id = 1, name = "Ann" })
		k.fighter(e, { id = 2, name = "Bob" })
		local c = k.fighter(e, { id = 3, name = "Cat" })
		e:run(3)
		t.eq({ a.me.friends, c.me.friends }, { 1, 0 })
		local ma, mc = k.on(e, function(need: any)
			local F, S = need("Friends"), need("Seat")
			return { F.mult(S.user(1).player), F.mult(S.user(3).player) }
		end), nil
		t.eq(ma, { 1.1, 1 })
		t.eq(mc, nil)
		k.clean(e)
	end)

	t.test("победа над записью: пленник есть, хозяин узнаёт при входе и может отбить", function()
		local e = k.arena()
		k.skilled(e, 1, { gen = 6 })
		k.skilled(e, 2, { cups = 40, tokens = 500 })
		local a = k.fighter(e, { id = 1, name = "Ann" })
		k.on(e, function(need: any)
			local foe = { last = "огненный слон", ai = "gpd", nick = "Bob", user = 2, ghost = true }
			t.eq(need("Capture").won(need("Seat").user(1).player, foe, "кот зюмбрик"), "taken")
		end)
		e:run(3)
		t.eq(a.me.prisoner.p, "огненный слон")
		local b = k.fighter(e, { id = 2, name = "Bob", locale = "ru-ru" })
		e:run(3)
		t.truthy(b.me.grudge, "обиды нет")
		t.eq({ b.me.grudge.p, b.me.grudge.nick, b.me.grudge.foe, b.me.cups }, { "огненный слон", "Ann", "кот …", 40 })
		t.truthy(k.told(b, "toast"):find("в клетке", 1, true))
		-- отбил — клетка пустеет
		k.on(e, function(need: any)
			need("Capture").back(need("Seat").user(2).player)
		end)
		e:run(1)
		t.eq({ a.me.prisoner, b.me.grudge }, {})
		k.clean(e)
	end)

	t.test("вестей не больше трёх, от одного человека — одна", function()
		local e = k.arena()
		k.on(e, function(need: any)
			local push = need("Inbox").push
			local list: any = nil
			for i = 1, 6 do
				list = push(list, { kind = "caged", by = i, nick = "N", p = "кот", foe = "слон", ai = "gpd", till = 1000 + i })
			end
			t.eq({ #list, list[1].by, list[3].by }, { 3, 4, 6 })
			list = push(list, { kind = "caged", by = 6, nick = "N", p = "муха", foe = "слон", ai = "gpd", till = 1010 })
			t.eq({ #list, list[3].p }, { 3, "муха" })
			t.eq(#push("мусор", list[1]), 1)
		end)
		k.clean(e)
	end)

	t.test("вышел из боя с записью — проиграл; оборвалась связь в первые секунды — нет", function()
		for _, how in { "leave", "drop", "late" } do
			local e = k.arena()
			k.skilled(e, 1)
			k.skilled(e, 2, { cups = 30 })
			local a = k.fighter(e, { id = 1, name = "Ann" })
			k.on(e, function(need: any)
				need("Ghosts").save(need("Seat").user(1).player, { texts = { "огненный кот" }, ai = "gpd" })
			end)
			local b = k.fighter(e, { id = 2, name = "Bob", play = how == "late" })
			a.play = false
			k.act(b, "queue", true)
			t.eq(k.till(e, b, "write", 14).sides[2].ghost, true)
			if how == "late" then
				e:run(14)
			end
			if how == "leave" then
				k.act(b, "leave")
				t.eq(b.me.cups, 27)
			else
				e:leave(b)
				e:run(3)
				t.eq(k.saved(e, 2).cups, if how == "late" then 27 else 30, how)
			end
			k.clean(e)
		end
	end)

	t.test("записи тысячи игроков занимают не больше 150 ключей, срок не дольше часа", function()
		ghosts = {}
		local e = k.arena({ travel = true })
		k.skilled(e, 1)
		k.fighter(e, { id = 1, name = "Ann" })
		k.on(e, function(need: any)
			local Ghosts, Seat = need("Ghosts"), need("Seat")
			local of = Seat.of
			Seat.of = function()
				return { lang = "ru" }
			end
			for id = 1, 1000 do
				Ghosts.save({ UserId = id, DisplayName = `P{id}` }, { texts = { "огненный кот" }, ai = "gpd" })
			end
			Seat.of = of
		end)
		e:run(3)
		local n = 0
		for _, life in ghosts do
			n += 1
			t.truthy(life <= 3600)
		end
		t.truthy(n > 0 and n <= 150, `ключей {n}`)
		k.clean(e)
	end)

	t.test("фильтр не пропустил сохранённое — карточка из разобранных слов", function()
		local e = k.arena()
		k.enter(e, { id = 5 })
		local out: any = {}
		Engine.Scheduler.spawn(e.server, function()
			local proxy = e.server:service("ServerScriptService").proxy.Server
			local Filter, player = e.server:require(proxy.Filter, nil), e.server:require(proxy.Seat, nil).user(5).player
			out[1] = Filter.stored(player, "ледяной дракон")
			e.options.filterFails = true
			out[2] = Filter.stored(player, "огненный рыцарь с мечом")
			out[3] = Filter.stored(player, "зюмбрик")
		end)
		e:run(4)
		t.eq({ out[1], out[2] }, { "ледяной дракон", "огненный рыцарь" })
		t.truthy(out[3] and not out[3]:find("зюм", 1, true))
		k.clean(e)
	end)


	t.test("длинные строки не разбираем", function()
		local e = k.arena()
		k.skilled(e, 1)
		local a = k.fighter(e, { id = 1, name = "Ann", play = false })
		k.act(a, "story")
		k.till(e, a, "write", 5)
		local big = ("слон "):rep(200000)
		local from = os.clock()
		for _, act in { "swap", "word", "order", "patch", "jail", "guess", "deal", "use", "join" } do
			k.act(a, act, big, big)
		end
		k.act(a, "swap", ("кот "):rep(30), "слон")
		t.truthy(os.clock() - from < 4, `{os.clock() - from}`)
		t.eq(k.mine(a).sides[1].ready, false)
		k.clean(e)
	end)

	t.test("босс: чужих слов не видно, первый бой обязателен; дождь — только из слов словаря", function()
		local e = k.arena({ at = 700 })
		k.skilled(e, 1, { credits = { rain = 1, bossword = 1 } })
		k.skilled(e, 2)
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru", boss = function()
			return "огненный кот зюмбрик"
		end })
		local b = k.fighter(e, { id = 2, name = "Bob" })
		local c = k.fighter(e, { id = 3, name = "Cat", locale = "ru-ru" })
		k.act(c, "pick", "gpd")
		e:run(24)
		k.act(c, "join", "boss")
		t.eq(c.me.busy, nil)
		k.act(a, "join", "boss")
		e:run(30)
		t.eq(leak(b.worlds), nil)
		t.truthy(leak(a.worlds), "автор не видит своего")
		for _, key in { "rain", "bossword" } do
			k.act(a, "use", key, "зюмбрик")
			t.truthy(k.told(a, "toast"):find("нет в словаре", 1, true))
		end
		t.eq(a.me.credits.rain, 1)
		k.act(a, "use", "rain", "пельмень")
		e:run(1)
		t.eq(k.yard(b).rain.text, "пельмень")
		k.clean(e)
	end)

	t.test("Субботний кубок: один турнир в неделю, в субботу после 17:00 UTC", function()
		local sat = 1766793600 -- 27 декабря 2025, суббота, 00:00 UTC
		local x = Cycle.cup(sat)
		t.eq({ x.at, x.on }, { sat + 17 * 3600 + 360, false })
		t.eq(Cycle.cup(x.at - 1).on, false)
		t.eq({ Cycle.cup(x.at).on, Cycle.cup(x.till - 1).on, Cycle.cup(x.till).on }, { true, true, false })
		t.eq(Cycle.cup(x.till).at - x.at, 7 * 86400)
		t.eq(Cycle.cup(x.till).n, x.n + 1)
		t.eq(Cycle.at(x.at).phase, "tour")
		local on, last = 0, false
		for s = sat, sat + 14 * 86400 - 1, 60 do
			local now = Cycle.cup(s).on
			on += if now and not last then 1 else 0
			last = now
		end
		t.eq(on, 2)
		local e = k.arena()
		k.on(e, function(need: any)
			local prize = need("Tour").prize
			t.eq(prize(1, true, 1), { cups = 10, shadow = 1 }) -- один живой: облика нет
			t.eq(prize(1, true, 2), { cups = 75, shadow = 5, look = "cup" })
			t.eq({ prize(2, true, 8).look, prize(1, false, 8).look, prize(1, false, 2).cups, prize(3, false, 2).shadow }, { nil, nil, 25, 0 } :: any)
		end)
		k.clean(e)
	end)

	local function travel(options: any): any
		rows, went, broken = {}, {}, false
		options.travel, options.studio = options.travel or true, false
		options.patch = {
			["src/shared/Config.luau"] = function(s: string): string
				return (s:gsub("travel = false", "travel = true"))
			end,
		}
		return k.arena(options)
	end
	t.test("чужой сервер: сбой любой службы тихо ведёт к боту, ожидание не дольше обычного", function()
		for _, way in { "broken", "empty", "fails" } do
			local e = travel({ travel = if way == "fails" then "fails" else true })
			k.skilled(e, 1)
			local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
			broken = way == "broken"
			k.act(a, "queue", true)
			if way == "fails" then
				rows["77"] = { job = "far", at = e:serverTime() + 5 }
			end
			local s = k.till(e, a, "write", 14)
			t.eq(s.sides[2].bot, true, way)
			if way == "fails" then
				t.eq(rows["77"].by, nil)
			end
			e:run(1)
			t.eq(rows["1"], nil)
			k.clean(e)
		end
	end)
	t.test("чужой сервер: занятого не забираем; к выбранному едут — ждём; не доехали — бот", function()
		local e = travel({})
		k.skilled(e, 1)
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		k.act(a, "queue", true)
		e:run(1)
		t.eq(rows["1"].job, "mock-job")
		rows["1"].by = 77
		rows["78"] = { job = "far", at = e:serverTime() + 5, by = 5 }
		e:run(20)
		t.eq({ k.mine(a), #went }, { nil, 0 } :: any)
		t.eq(a.me.busy, "queue")
		t.eq(k.till(e, a, "write", 30).sides[2].bot, true)
		k.clean(e)
	end)
	t.test("чужой сервер: есть ждущий — профиль записан, потом переезд; приезжий сразу в бой", function()
		local e = travel({ bags = { [2] = { duel = 1 } } })
		k.skilled(e, 1)
		k.skilled(e, 2)
		local a = k.fighter(e, { id = 1, name = "Ann" })
		k.act(a, "queue", true)
		rows["1"].by = 2
		e:run(9)
		k.fighter(e, { id = 2, name = "Bob" })
		local s = k.till(e, a, "write", 8)
		t.eq({ s.kind, s.sides[2].user, s.sides[2].bot }, { "duel", 2, false })
		k.clean(e)
		e = travel({})
		k.skilled(e, 1, { tokens = 321 })
		a = k.fighter(e, { id = 1, name = "Ann" })
		k.act(a, "queue", true)
		rows["77"] = { job = "far", at = e:serverTime() + 5 }
		e:run(12)
		t.eq({ #went, rows["77"].by }, { 1, 1 })
		t.eq(k.saved(e, 1).tokens, 321)
		k.clean(e)
	end)
end
