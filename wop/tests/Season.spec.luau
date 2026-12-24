--!strict
-- Сезон: числа и дорожки, выдача, «Плюс» посреди сезона, смена сезона; предложение набора новичка; карточки до оплаты; помост.
local Goods = require("../src/shared/data/Goods") :: any
local Jails = require("../src/shared/data/Jails") :: any
local Kit = require("./PlayKit") :: any
local Season = require("../src/shared/core/Season") :: any

local DAY = 86400

return function(t: any)
	local k = Kit(t)
	local function shop(o: any?): any
		local options = o or {}
		options.patch = { ["src/shared/data/Ids.luau"] = function()
			return `return \{ gold = 13, starter = 21, tokens1 = 22, train10 = 23, train60 = 24, plus = "EXP-1" }`
		end }
		return k.server(options)
	end
	local function looks(list: { any }): { [string]: boolean }
		local out = {}
		for _, x in list do
			out[x.key] = true
		end
		return out
	end

	t.test("сезон: 28 дней с понедельника, номера подряд, у каждой ступени награда, силы за деньги нет", function()
		local s = Season.at(1797984000) -- 23 декабря 2026
		t.eq(s.till - s.from, 28 * DAY)
		t.eq(os.date("!%A %H:%M", s.from), "Monday 00:00")
		t.eq(s.no, 1)
		t.eq({ Season.at(s.till).n, Season.at(s.till - 1).n, Season.at(s.from).n }, { s.n + 1, s.n, s.n })
		t.eq({ Season.step(0), Season.step(99), Season.step(100), Season.step(9e9) }, { 0, 0, 1, 30 })
		local all = looks(Goods.looks)
		for n = s.n, s.n + 5 do
			local seen = {}
			for step = 1, 30 do
				for _, plus in { false, true } do
					local r = Season.reward(n, step, plus)
					t.truthy(r.kind == "tokens" or r.kind == "shadow" and r.value > 0 or r.kind == "jail" and Jails.by[r.key] and not plus or r.kind == "look", `{step}`)
					if r.kind == "look" then
						t.truthy(all[r.key] and not seen[r.key], r.key)
						seen[r.key] = true
						local found = false
						for _, x in Goods.looks do
							found = found or x.kind == r.look and x.key == r.key and x.earn == r.key
						end
						t.truthy(found, `{r.look}:{r.key} не облик`)
					end
				end
			end
		end
	end)

	t.test("прогон: обычный игрок проходит сезон, новый день не обязателен, за выходные не пройти", function()
		-- 40 минут в день: 12 боёв пополам с людьми и ботами, половина побед, задание, один босс
		local day = 3 * (Season.human[1] + Season.human[2] + Season.bot[1] + Season.bot[2]) + Season.deeds.puzzle + Season.deeds.boss
		local need = Season.STEPS * Season.NEED
		t.truthy(day <= Season.DAY and need / day >= 16 and need / day <= 24, `{need / day} дней`)
		t.truthy(need / Season.DAY >= 12)
		print(`сезон: обычному {string.format("%.1f", need / day)} дней игры из 28, быстрее {need / Season.DAY} не пройти`)
	end)

	t.test("очки, ступени сами, предел за день, облик надевается, запись не растёт", function()
		local e = shop()
		local c = k.enter(e, { id = 5 })
		k.act(c, "pick", "gpd")
		local function fight(n: number, human: boolean)
			k.on(e, function(need: any)
				for i = 1, n do
					need("Goals").fought(k.player(e, 5), { kind = "duel", win = true, prompt = "кот", human = human, foe = if human then 100 + i else nil })
				end
			end)
			e:run(0.3)
		end
		fight(9, true)
		t.eq({ c.me.season.points, c.me.season.step, c.me.season.free, c.me.season.plus, c.me.season.has }, { 108, 1, 1, 0, false })
		t.truthy(k.told(c, "reward", "season").tokens > 0)
		fight(40, false)
		t.eq({ c.me.season.points, c.me.season.today }, { 250, 250 })
		k.on(e, function(need: any)
			local p = need("Store").get(k.player(e, 5))
			p.season.points, p.season.today = 480, 0
			need("Seat").did(k.player(e, 5), "boss")
		end)
		e:run(0.3)
		local first = k.told(c, "reward", "season")
		t.eq({ first.step, first.look, c.me.owns[first.key] }, { 5, "title", true })
		t.eq(next(c.me.jails) ~= nil, true)
		k.act(c, "look", "title", first.key)
		t.eq(c.me.looks.title, first.key)
		-- чужого не надеть
		k.act(c, "look", "skin", "polar")
		k.act(c, "look", "skin", "storm")
		t.eq(c.me.looks.skin, nil)
		k.clean(e)
	end)

	t.test("«Плюс» посреди сезона догоняет; сезон кончился — очки с нуля, полученное остаётся; облик второй раз — тени", function()
		local e = shop({ owns = { ["EXP-1"] = true } })
		local s = Season.at(e:serverTime())
		k.put(e, 5, { v = 1, ai = "gpd", fights = 5, season = { n = s.n, points = 3000, free = 30, plus = 0 } })
		local got = {}
		for i = 1, 500 do
			got["мусор" .. i] = true
		end
		got.war = true
		k.put(e, 6, { v = 1, ai = "gpd", fights = 5, got = got, season = { n = s.n - 1, points = 900, free = 9, plus = 0 } })
		local c, d = k.enter(e, { id = 5 }), k.enter(e, { id = 6 })
		e:run(1.5)
		t.eq({ c.me.season.plus, c.me.season.free, c.me.season.has }, { 30, 30, true })
		for _, step in { 1, 10, 20, 30 } do
			t.truthy(c.me.owns[Season.reward(s.n, step, true).key], `{step}`)
		end
		t.eq({ d.me.season.points, d.me.season.step, d.me.owns.war }, { 0, 0, true })
		e:leave(d)
		e:run(2)
		t.eq(k.saved(e, 6).got, { war = true })
		-- следующий сезон
		local real = e.serverTime
		local shift = s.till - e:serverTime() + 5
		getmetatable(e).__index.serverTime = function(self: any): number
			return real(self) + (if self == e then shift else 0)
		end
		e:run(2)
		getmetatable(e).__index.serverTime = real
		t.eq({ c.me.season.n, c.me.season.points, c.me.season.plus }, { s.n + 1, 0, 0 })
		t.truthy(c.me.owns[Season.reward(s.n, 30, true).key])
		k.clean(e)
	end)

	t.test("набор новичка: одно предложение после второй победы, на базе, один раз навсегда", function()
		local e = shop()
		k.put(e, 5, { v = 1, ai = "gpd", fights = 3, wins = 1 })
		local c = k.enter(e, { id = 5 })
		e:run(3)
		t.eq(k.told(c, "offer"), nil)
		k.on(e, function(need: any)
			need("Seat").busy(k.player(e, 5), "story")
			need("Goals").fought(k.player(e, 5), { kind = "story", win = true, prompt = "кот" })
		end)
		e:run(3)
		t.eq(k.told(c, "offer"), nil) -- бой ещё на экране
		k.on(e, function(need: any)
			need("Seat").busy(k.player(e, 5), nil)
		end)
		e:run(2)
		t.eq(k.told(c, "offer"), { kind = "starter", key = "starter", price = 59 })
		e:leave(c)
		e:run(2)
		local again = k.enter(e, { id = 5 })
		e:run(3)
		t.eq(k.told(again, "offer"), nil)
		-- уже куплен или не продаётся — молчим
		k.put(e, 6, { v = 1, ai = "gpd", fights = 9, wins = 5, got = { starter = true } })
		local d = k.enter(e, { id = 6 })
		e:run(3)
		t.eq(k.told(d, "offer"), nil)
		k.clean(e)
	end)

	t.test("«Доучить» продаётся, только пока учится, и три карточки видны до оплаты: придут именно они", function()
		local e = shop()
		local now = e:serverTime()
		k.put(e, 5, { v = 1, ai = "gpd", gen = 9, fights = 5 })
		local c = k.enter(e, { id = 5 })
		t.eq({ c.me.goods.train10, c.me.next }, {})
		k.act(c, "shop", "train10")
		t.eq(e.prompts, nil)
		k.act(c, "train")
		t.truthy(c.me.goods.train10 and #c.me.next == 3 and c.me.train.till > now)
		local promised = c.me.next
		k.on(e, function(need: any)
			need("Store").get(k.player(e, 5)).train.till = now
		end)
		e:run(2)
		t.eq(c.me.lessons, promised)
		t.eq(c.me.goods.train10, nil)
		k.clean(e)
	end)
end
