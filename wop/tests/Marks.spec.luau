--!strict
-- Большие вехи, слова недели и приглашённые друзья: расписание, счёт, награды один раз, защита от накрутки, сохранение.
local Economy = require("../src/shared/core/Economy")
local Goods = require("../src/shared/data/Goods") :: any
local Kit = require("./FightKit") :: any
local List = require("../src/shared/data/Marks")
local Stage = require("./Stage") :: any
local Weeks = require("../src/shared/data/Weeks")
local en = require("../src/shared/data/en/Server") :: any
local _, get = Stage.Engine.Instances.class("Player")
get.AccountAge = function(d: any): number -- options.age: дней аккаунту по UserId
	return (d.world.engine.options.age or {})[d.props.UserId] or 100
end
local DAY = 86400

return function(t: any)
	local k = Kit(t).k or Kit(t)
	local function train(e: any, id: number, n: number) -- закончить n обучений подряд
		k.on(e, function(need: any)
			local p = need("Store").get(k.player(e, id))
			for _ = 1, n do
				p.gen += 1
				need("Seat").did(k.player(e, id), "train")
			end
			need("Seat").me(k.player(e, id))
		end)
		e:run(0.3)
	end
	local function fight(e: any, id: number, prompt: string, win: boolean)
		k.on(e, function(need: any)
			need("Goals").fought(k.player(e, id), { kind = "story", win = win, prompt = prompt, rung = 3 })
		end)
		e:run(0.3)
	end

	t.test("вехи: по порядку, с переводом; старое сохранение считается по поколению, «Новая модель» счёт не обнуляет", function()
		local last = 0
		for _, m in List.list do
			t.truthy(m.need > last and en[m.name] and en[m.about], m.key)
			last = m.need
		end
		local e = k.server()
		k.put(e, 5, { ai = "gpd", gen = List.by.body.need, fights = 9, floors = 5, tokens = 100 })
		local c = k.enter(e, { id = 5 })
		local d = k.enter(e, { id = 6 })
		t.eq(c.me.marks, { n = List.by.body.need - 1, have = {} })
		train(e, 5, 1)
		t.eq(c.me.marks, { n = List.by.body.need, have = { body = true } })
		t.eq(k.told(c, "reward", "mark").key, "body")
		t.eq(d.worlds[#d.worlds][3].marks, { body = true })
		t.eq(k.told(c, "reward", "mark").tokens, nil)
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).gen = 1
		end)
		train(e, 5, List.by.ring.need - List.by.body.need)
		t.eq(c.me.marks, { n = List.by.ring.need, have = { body = true, ring = true } })
		e:leave(c)
		e:run(5)
		t.eq(k.saved(e, 5).more.trained, List.by.ring.need)
		k.clean(e)
	end)

	t.test("ещё один охранник: место прибавилось, соседи видят обоих, сохраняется", function()
		local e = k.server()
		local album = {}
		for i, p in { "злой кот", "дракон", "робот" } do
			album[i] = { p = p, n = 1, w = 1, ai = "gpd" }
		end
		k.put(e, 5, { ai = "gpd", gen = List.by.guard.need, fights = 9, album = album })
		local c = k.enter(e, { id = 5 })
		local d = k.enter(e, { id = 6 })
		local function guards(): number
			for n = 1, 3 do
				if not table.find(c.me.guards or {}, n) then
					k.act(c, "guard", n)
				end
			end
			return #c.me.guards
		end
		t.eq(guards(), 1)
		train(e, 5, 1)
		t.eq(guards(), 2)
		t.eq(#d.worlds[#d.worlds][3].guards, 2)
		e:leave(c)
		e:run(5)
		t.eq(#k.saved(e, 5).guards, 2)
		k.clean(e)
	end)

	t.test("слова недели: 12 недель по 8, все в словаре, без повторов, смена в понедельник", function()
		local e = k.server()
		k.enter(e, { id = 5 })
		t.eq(#Weeks.list, 12)
		local seen = {}
		k.on(e, function(need: any)
			for _, w in Weeks.list do
				t.eq(#w.words, 8, w.name)
				t.truthy(en[w.name], w.name)
				for _, x in w.words do
					t.eq(seen[x.key], nil, x.ru)
					seen[x.key] = true
					t.truthy(table.find(need("Words").keys(x.ru), x.key), `{x.ru}: {table.concat(need("Words").keys(x.ru), " ")}, надо {x.key}`)
					t.truthy(table.find(need("Words").keys(x.en), x.key), `{x.en}: {table.concat(need("Words").keys(x.en), " ")}, надо {x.key}`)
				end
			end
		end)
		local monday = 1798416000 -- 28 декабря 2026, 00:00
		t.eq(os.date("!%A %d.%m.%Y %H:%M", monday), "Monday 28.12.2026 00:00")
		t.eq(Weeks.at(Economy.week(monday)).name, Weeks.list[1].name)
		t.eq(Weeks.at(Economy.week(monday + 7 * DAY - 1)).name, Weeks.list[1].name)
		t.eq(Weeks.at(Economy.week(monday + 7 * DAY)).name, Weeks.list[2].name)
		t.eq(Weeks.at(Economy.week(monday + 84 * DAY)).name, Weeks.list[1].name)
		k.clean(e)
	end)

	t.test("слова недели: победа сразу даёт звезду, раз в неделю; за восемь — награда один раз; в понедельник всё сначала", function()
		local e = k.server()
		k.put(e, 5, { ai = "gpd", gen = 9, fights = 9 })
		local c = k.enter(e, { id = 5 })
		local week = Weeks.at(c.me.weekly.n)
		t.eq(c.me.weekly.done, {})
		local a = week.words[1]
		fight(e, 5, a.ru, false)
		t.eq(c.me.weekly.done, {})
		fight(e, 5, a.ru, true)
		t.eq(c.me.weekly.done, { [a.key] = true })
		local stars = c.me.stars[a.key]
		t.truthy(stars >= 1)
		t.eq(k.told(c, "reward", "weekword").stars, stars)
		fight(e, 5, a.ru, true)
		t.eq(c.me.stars[a.key], stars)
		local shadow = c.me.shadow
		for i = 2, 8 do
			fight(e, 5, week.words[i].en, true)
		end
		t.truthy(c.me.weekly.paid)
		t.eq(k.told(c, "reward", "weekly").shadow, Economy.weekly.shadow)
		t.eq(c.me.shadow, shadow + Economy.weekly.shadow)
		fight(e, 5, week.words[8].en, true)
		t.eq(c.me.shadow, shadow + Economy.weekly.shadow)
		local real, shift = e.serverTime, c.me.weekly.till - e:serverTime() + 5
		getmetatable(e).__index.serverTime = function(self: any): number
			return real(self) + shift
		end
		e:run(3)
		getmetatable(e).__index.serverTime = real
		t.eq({ c.me.weekly.done, c.me.weekly.paid }, { {} } :: any)
		t.eq(k.told(c, "reward", "week").n, Economy.week(real(e) + shift))
		k.clean(e)
	end)

	------------------------------------------------------------------- друзья
	local function invited(e: any): any
		return (e.stores["prompts_invites/global"] or {})
	end
	t.test("друг: общий облик обоим после его первого боя; повторный вход ничего не даёт", function()
		local e = k.server({ referred = { [6] = 5 }, friends = { ["5-6"] = true } })
		k.put(e, 5, { ai = "gpd", fights = 9 })
		local c, d = k.enter(e, { id = 5 }), k.enter(e, { id = 6 })
		e:run(3)
		t.eq({ c.me.invites.n, d.me.invites.n }, { 0, 0 })
		k.act(c, "look", "skin", "duo")
		t.truthy(c.me.looks.skin ~= "duo")
		fight(e, 6, "злой кот", false)
		e:run(3)
		t.eq(c.me.invites, { n = 1, most = 5 })
		t.eq(k.told(c, "reward", "invite").key, "duo")
		t.truthy(k.told(d, "reward", "invited").nick)
		for _, x in { c, d } do
			k.act(x, "look", "skin", "duo")
			t.eq(x.me.looks.skin, "duo")
		end
		e:leave(d)
		e:run(5)
		d = k.enter(e, { id = 6 })
		fight(e, 6, "кот", true)
		e:run(150)
		t.eq(c.me.invites.n, 1)
		t.eq(invited(e).u5, { 6 })
		k.clean(e)
	end)

	t.test("друг: не считаем себя, чужих, новый аккаунт, старого игрока и подделанную ссылку", function()
		local e = k.server({ referred = { [5] = 5, [6] = 5, [7] = 5, [8] = 5 }, links = { [9] = "5" }, age = { [7] = 1 }, friends = { ["5-7"] = true, ["5-8"] = true, ["5-9"] = true } })
		k.put(e, 8, { ai = "gpd", fights = 3 })
		local c = k.enter(e, { id = 5 })
		for id = 5, 9 do
			local _ = id > 5 and k.enter(e, { id = id })
			fight(e, id, "кот", true)
		end
		e:run(40)
		t.eq(invited(e).u5, nil)
		t.eq(c.me.invites.n, 0)
		k.clean(e)
	end)

	t.test("друг: пятеро и не больше, награды по порядку; позвавший был не в игре — получит при входе", function()
		local referred, friends = {}, {}
		for id = 11, 17 do
			referred[id], friends[`5-{id}`] = 5, true
		end
		local e = k.server({ referred = referred, friends = friends })
		k.put(e, 5, { ai = "gpd", fights = 9, shadow = 0 })
		for id = 11, 17 do
			local d = k.enter(e, { id = id })
			fight(e, id, "кот", true)
			e:run(2)
			t.truthy(k.told(d, "reward", "invited"), tostring(id))
			e:leave(d)
			e:run(3)
		end
		t.eq(#invited(e).u5, 5)
		local c = k.enter(e, { id = 5 })
		e:run(4)
		t.eq({ c.me.invites.n, c.me.shadow }, { 5, 20 })
		k.act(c, "look", "title", "crowd")
		t.eq(c.me.looks.title, "crowd")
		e:leave(c)
		e:run(5)
		c = k.enter(e, { id = 5 })
		e:run(130)
		t.eq({ c.me.invites.n, c.me.shadow }, { 5, 20 })
		for _, x in { "duo", "host", "crowd" } do
			local found = false
			for _, l in Goods.looks do
				found = found or l.key == x and l.earn == x and en[l.name] ~= nil
			end
			t.truthy(found, x)
		end
		k.clean(e)
	end)
end
