--!strict
-- «Ещё попытка», «Мой плакат» и правило предложений: не чаще раза в пять минут, никогда в первые три боя, лучшего бесплатного пути не прячем.
local Kit = require("./FightKit") :: any
local IDS = { retry = 51, poster = 52, birthglitch = 53, nightshift = 54, starter = 55, bossback = 56, bossword = 57 }

return function(t: any)
	local made = Kit(t)
	local k = made.k or made
	local function patch(ids: any?): any
		return { ["src/shared/data/Ids.luau"] = function()
			local s = "return { "
			for key, id in ids or IDS do
				s ..= `{key} = {id}, `
			end
			return s .. "}"
		end }
	end
	local function credit(e: any, id: number, key: string, n: number)
		k.on(e, function(need: any)
			need("Store").get(k.player(e, id)).credits[key] = n
			need("Seat").me(k.player(e, id))
		end)
		e:run(0.2)
	end
	-- проиграть (или выиграть) идущий бой со счётом score: раунды до последнего считаем сыгранными
	local function finish(e: any, id: number, score: { number }, win: number)
		t.truthy(e:run(20, function()
			return k.on(e, function(need: any)
				local d = need("Bout").inside[k.player(e, id)]
				return d ~= nil and d.state == "write"
			end)
		end), "бой не начался")
		k.on(e, function(need: any)
			local d = need("Bout").inside[k.player(e, id)]
			local me, foe = d.sides[1], d.sides[2]
			me.kept = true
			me.last, me.text, foe.last, foe.text = "злой кот", "злой кот", "ледяной дракон", "ледяной дракон"
			d.score = table.clone(score)
			d.o.over(d, 1, win == 1)
		end)
	end
	local function live(e: any, id: number): any
		return k.on(e, function(need: any)
			return need("Bout").inside[k.player(e, id)]
		end)
	end

	t.test("ещё попытка: после 1:2 решающий раунд заново со счёта 1:1, соперник и условие те же; даром по-прежнему с начала", function()
		local e = k.arena({ patch = patch() })
		k.skilled(e, 5, { rung = 9 })
		local c = k.enter(e, { id = 5 })
		k.act(c, "retry")
		t.eq(live(e, 5), nil)
		t.eq({ c.me.goods.retry, c.me.retry }, {})
		k.act(c, "story")
		finish(e, 5, { 1, 2 }, 2)
		local was = live(e, 5)
		k.act(c, "leave")
		e:run(1)
		t.eq(c.me.retry, { left = 3 })
		t.eq(c.me.goods.retry.price, 29)
		k.act(c, "retry") -- не куплено
		t.eq(live(e, 5), nil)
		credit(e, 5, "retry", 1)
		t.eq(c.me.goods.retry, nil) -- уже в запасе
		k.act(c, "retry")
		local d = live(e, 5)
		t.truthy(d and d ~= was)
		t.eq({ d.score, d.o.rung, d.sides[2].nick, d.cond, c.me.credits.retry }, { { 1, 1 }, was.o.rung, was.sides[2].nick, was.cond })
		t.truthy(e:run(8, function()
			return d.state == "write"
		end))
		t.eq({ d.round, d.keep, d.sides[1].last, d.sides[1].text }, { 3, 1, "злой кот", "злой кот" })
		t.truthy(d.till - e:serverTime() > 12, "времени на новый промпт мало")
		e:run(1)
		k.clean(e)
	end)

	t.test("ещё попытка: не после 0:2, не в бесконечной, три раза на ступень в день", function()
		local e = k.arena({ patch = patch() })
		k.skilled(e, 5, { rung = 9 })
		local c = k.enter(e, { id = 5 })
		k.act(c, "story")
		finish(e, 5, { 0, 2 }, 2)
		k.act(c, "leave")
		e:run(1)
		t.eq(c.me.retry, nil)
		credit(e, 5, "retry", 9)
		k.act(c, "retry")
		t.eq({ live(e, 5), c.me.credits.retry }, { nil, 9 } :: any)
		k.act(c, "story")
		for n = 1, 3 do
			finish(e, 5, { 1, 2 }, 2)
			k.act(c, "leave")
			e:run(1)
			t.eq(c.me.retry, { left = 4 - n })
			k.act(c, "retry")
			t.eq(c.me.credits.retry, 9 - n)
		end
		finish(e, 5, { 1, 2 }, 2)
		k.act(c, "leave")
		e:run(1)
		k.act(c, "retry")
		t.eq({ c.me.credits.retry, c.me.retry, live(e, 5) }, { 6 })
		-- выиграл попытку — ступень засчитана
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).more.retry = nil
		end)
		k.act(c, "retry")
		finish(e, 5, { 2, 1 }, 1)
		k.act(c, "leave")
		e:run(1)
		t.eq({ c.me.rung, c.me.retry }, { 10 })
		k.clean(e)
	end)

	t.test("плакат: слово словаря, неделя, едет в рецепте, переживает выход, второе продлевает", function()
		local e = k.arena({ patch = patch(), filter = nil })
		k.skilled(e, 5)
		local c = k.enter(e, { id = 5 })
		local function shown(): any
			return k.on(e, function(need: any)
				return need("Base").recipe(k.player(e, 5), "злой кот").poster
			end)
		end
		k.act(c, "use", "poster", "огурец")
		t.eq({ c.me.poster, shown() }, {})
		credit(e, 5, "poster", 2)
		for _, junk in { "абракадабра", "", 7, "ааа 89991234567" } :: { any } do
			k.act(c, "use", "poster", junk)
			e:run(1)
		end
		t.eq({ c.me.poster, c.me.credits.poster }, { nil, 2 } :: any)
		k.act(c, "use", "poster", "огурец")
		e:run(1)
		t.eq({ c.me.poster.text, c.me.credits.poster, shown() }, { "огурец", 1, "огурец" })
		t.near(c.me.poster.till, e:serverTime() + 7 * 86400, 5)
		k.act(c, "use", "poster", "дракон")
		e:run(1)
		t.eq(shown(), "дракон")
		t.near(c.me.poster.till, e:serverTime() + 14 * 86400, 8)
		e:leave(c)
		e:run(5)
		c = k.enter(e, { id = 5 })
		e:run(3)
		t.eq({ c.me.poster.text, shown() }, { "дракон", "дракон" })
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).more.poster.till = e:serverTime() - 1
		end)
		t.eq(shown(), nil)
		k.clean(e)
	end)

	-- итог боя без самого боя: d такой, каким его видит Prize
	local function fought(e: any, id: number, kind: string, won: boolean, draws: { any }?)
		k.on(e, function(need: any)
			need("Offers").fought(k.player(e, id), { kind = kind, F = { draws = draws or {} } }, 1, won)
		end)
		e:run(0.2)
	end
	local function offers(c: any): number
		local n = 0
		for _, x in c.tells do
			n += if x[1] == "offer" and (x[2].kind == "good" or x[2].kind == "starter") then 1 else 0
		end
		return n
	end
	local BAD, GOOD = { { key = "toaster", who = 1 } }, { { key = "toaster", who = 2 } }

	t.test("предложения: ни одного в первые три боя, не чаще раза в пять минут, перезаход не обнуляет, раз в сутки один товар", function()
		local e = k.arena({ patch = patch() })
		k.skilled(e, 5, { fights = 3, wins = 0 })
		local c = k.enter(e, { id = 5 })
		fought(e, 5, "duel", false, BAD)
		t.eq(offers(c), 0)
		t.eq({ c.me.goods.bossback, c.me.goods.bossword }, {})
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).fights = 4
			need("Seat").me(k.player(e, 5))
		end)
		fought(e, 5, "duel", false, GOOD) -- сбой у соперника
		t.eq(offers(c), 0)
		fought(e, 5, "duel", true, BAD)
		t.eq(k.told(c, "offer"), { kind = "good", key = "birthglitch", price = 49, why = "glitch" })
		t.truthy(c.me.goods.bossback)
		-- ступень проиграна 1:2, но пять минут не прошли; сам товар при этом есть
		k.act(c, "story")
		finish(e, 5, { 1, 2 }, 2)
		fought(e, 5, "story", false)
		t.eq(offers(c), 1)
		k.act(c, "leave")
		t.truthy(c.me.retry)
		e:leave(c)
		e:run(5)
		c = k.enter(e, { id = 5 })
		fought(e, 5, "duel", false, BAD)
		t.eq(offers(c), 0)
		k.act(c, "story")
		finish(e, 5, { 1, 2 }, 2)
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).more.offers.at -= 301
		end)
		fought(e, 5, "story", false, BAD)
		t.eq(offers(c), 1)
		t.eq({ k.told(c, "offer").key, k.told(c, "offer").why }, { "retry", "lose" })
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).more.offers.at -= 301
		end)
		fought(e, 5, "duel", false, BAD) -- этот товар сегодня уже предлагали
		t.eq(offers(c), 1)
		k.clean(e)
	end)

	t.test("предложения: копилка полна — «Ночная смена», но не сразу после входа, не в бою и не тому, у кого она есть", function()
		local e = k.arena({ patch = patch(), at = 60 })
		k.skilled(e, 5, { slots = { ["1-compute-1"] = "c_tower" }, bankAt = e:serverTime() - 90000, seen = e:serverTime() - 90000, goals = { offer = 1 } })
		local c = k.enter(e, { id = 5 })
		e:run(30)
		t.eq(offers(c), 0)
		e:run(40)
		t.eq(k.told(c, "offer"), { kind = "good", key = "nightshift", price = 199, why = "idle" })
		e:run(20)
		t.eq(offers(c), 1)
		k.clean(e)
		local g = k.arena({ patch = patch(), at = 60, owns = { [IDS.nightshift] = true } })
		k.skilled(g, 5, { slots = { ["1-compute-1"] = "c_tower" }, bankAt = g:serverTime() - 90000, seen = g:serverTime() - 90000, goals = { offer = 1 } })
		local d = k.enter(g, { id = 5 })
		g:run(80)
		t.eq(offers(d), 0)
		k.clean(g)
	end)
end
