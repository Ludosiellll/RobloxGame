--!strict
-- Раунд по кнопке и второй раунд ночью: когда можно созвать, один живой и двое, перерыв 3 минуты, своя тема.
local Cycle = require("../src/shared/core/Cycle") :: any
local Kit = require("./FightKit") :: any
local Themes = require("../src/shared/data/Themes") :: any

return function(t: any)
	local k = Kit(t)
	local function wait(e: any, seconds: number, fn: () -> any, what: string)
		t.truthy(e:run(seconds, function()
			return fn() and true or false
		end), `не дождались: {what}. {k.why(e)}`)
	end
	local function party(c: any): any
		return k.yard(c).party
	end
	local function crowd(e: any, count: number, more: any?): { any }
		local out = {}
		for i = 1, count do
			k.skilled(e, i, more)
			out[i] = k.fighter(e, { id = i, name = `P{i}`, locale = "ru-ru" })
		end
		return out
	end
	local function toast(c: any): string
		return k.told(c, "toast") or ""
	end
	local function state(e: any, c: any, name: string, seconds: number)
		wait(e, seconds, function()
			return party(c) and party(c).state == name
		end, name)
	end
	local function over(e: any, name: string) -- босс или турнир кончился раньше срока
		k.on(e, function(need: any)
			need(name).view = nil
		end)
		e:run(2)
	end

	t.test("две темы за круг всегда разные", function()
		for n = 0, 200 do
			local c = Cycle.at(n * Cycle.LENGTH + 1, 8, 3, 8, #Themes.list)
			t.truthy(c.theme ~= c.theme2 and Themes.list[c.theme] and Themes.list[c.theme2])
		end
	end)

	t.test("за круг два раунда сами: в спокойное время и ночью, ночной кончается до босса", function()
		local e = k.arena({ at = 190, fps = 10 })
		local c = crowd(e, 1)[1]
		state(e, c, "sign", 20)
		local first = party(c).n
		t.eq({ k.yard(c).phase, party(c).by }, { "calm", nil })
		wait(e, 400, function()
			return k.yard(c).phase == "night" and party(c)
		end, "ночной раунд")
		t.truthy(party(c).n ~= first)
		k.act(c, "join", "party")
		state(e, c, "write", 20)
		for _, x in Themes.list do
			if x.key == party(c).key then
				k.act(c, "word", x.prompts[1][1])
			end
		end
		state(e, c, "done", 110)
		wait(e, 12, function()
			return party(c) == nil
		end, "конец")
		t.eq(k.yard(c).phase, "night")
		k.clean(e)
	end)

	t.test("кнопка: пока босс жив — нельзя; кончился — можно, созвавший уже в раунде", function()
		local e = k.arena({ at = 100, fps = 10 })
		local a = crowd(e, 2)[1]
		t.eq(k.yard(a).call, nil)
		k.act(a, "call", "party", true)
		t.truthy(toast(a):find("босс", 1, true), toast(a))
		t.eq(party(a), nil)
		over(e, "Boss")
		local call = k.yard(a).call
		t.eq({ call.n, call.at <= e:serverTime() }, { 2, true } :: any)
		t.truthy(call.till - e:serverTime() > 100)
		k.act(a, "call", "party")
		local v = party(a)
		t.eq({ v.state, v.by, v.users, a.me.busy }, { "sign", "P1", { 1 }, "party" } :: any)
		e:run(1.5)
		t.eq(k.yard(a).call, nil)
		k.clean(e)
	end)

	t.test("один живой: сначала согласие на записи; новичок не созывает; перерыв 3 минуты", function()
		local e = k.arena({ at = 372, fps = 10 })
		local a = crowd(e, 1)[1]
		local new = k.fighter(e, { id = 7, name = "New", locale = "ru-ru" })
		k.act(new, "pick", "gpd")
		over(e, "Tour")
		t.eq(k.yard(a).call.n, 1)
		k.act(new, "call", "party", true)
		t.truthy(toast(new):find("после первого боя", 1, true), toast(new))
		k.act(a, "call", "party")
		t.truthy(toast(a):find("один", 1, true), toast(a))
		t.eq(party(a), nil)
		k.act(a, "call", "party", true)
		t.eq(party(a).state, "sign")
		local from = e:serverTime()
		k.act(a, "leave")
		wait(e, 25, function()
			return party(a) == nil
		end, "никто не остался")
		e:run(1.5)
		local at = k.yard(a).call.at
		t.truthy(math.abs(at - from - 180) < 2, `{at - from}`)
		k.act(a, "call", "party", true)
		t.truthy(toast(a):find("через", 1, true), toast(a))
		t.eq(party(a), nil)
		k.clean(e)
	end)

	t.test("своя тема: только из списка и только с товаром; тратится, когда раунд начался", function()
		local e = k.arena({ at = 372, fps = 10 })
		local a = crowd(e, 2, { credits = { theme = 1 } })[1]
		k.act(a, "call", "party", true, "band") -- идёт турнир
		t.eq(a.me.credits.theme, 1)
		over(e, "Tour")
		for _, bad in { "нет такой", 5, "", {} } :: { any } do
			k.act(a, "call", "party", true, bad)
			t.eq({ party(a), a.me.credits.theme }, { nil, 1 } :: any)
		end
		k.act(a, "call", "party", true, "band")
		t.eq({ party(a).key, party(a).own, party(a).by, a.me.credits.theme }, { "band", true, "P1", nil } :: any)
		k.clean(e)
	end)

	t.test("нет товара — своей темы нет", function()
		local e = k.arena({ at = 372, fps = 10 })
		local a = crowd(e, 2)[1]
		over(e, "Tour")
		k.act(a, "call", "party", true, "band")
		t.eq(party(a), nil)
		t.truthy(toast(a):find("Своя тема", 1, true), toast(a))
		k.clean(e)
	end)

	t.test("восемь живых: созван перед расписанием — раунд один, кончается до турнира", function()
		local e = k.arena({ at = 186, fps = 10 })
		local cs = crowd(e, 8)
		wait(e, 5, function()
			return k.yard(cs[1]).call
		end, "кнопка")
		k.act(cs[3], "call", "party")
		local key = party(cs[1]).key
		for _, c in cs do
			k.act(c, "join", "party")
		end
		state(e, cs[1], "write", 16)
		t.eq(#party(cs[1]).users, 8)
		for _, x in Themes.list do
			for i, c in cs do
				if x.key == key then
					k.act(c, "word", x.prompts[i % 4 + 1][1])
				end
			end
		end
		state(e, cs[1], "vote", 100)
		t.eq({ party(cs[1]).key, #party(cs[1]).fighters }, { key, 8 } :: any)
		wait(e, 25, function()
			return party(cs[1]) == nil
		end, "конец")
		e:run(5)
		t.eq({ party(cs[1]), k.yard(cs[1]).phase }, { nil, "calm" } :: any)
		k.clean(e)
	end)

	t.test("подсказка «выдал себя»: счёт до двух, хранится между сеансами", function()
		local e = k.arena({ at = 186 })
		k.skilled(e, 1)
		local c = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		t.eq(c.me.cues, 0)
		for _, n in { 1, 2, 2 } do
			k.act(c, "cue", 99)
			t.eq(c.me.cues, n)
		end
		e:leave(c)
		e:run(2)
		c = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		t.eq(c.me.cues, 2)
		k.clean(e)
	end)
end
