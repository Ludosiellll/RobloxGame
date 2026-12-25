--!strict
-- Девятый игрок: базы нет, но он сразу дерётся и играет раунды; освободилась база — она его.
local Kit = require("./FightKit") :: any
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local Themes = require("../src/shared/data/Themes") :: any

return function(t: any)
	local k = Kit(t)
	local function wait(e: any, seconds: number, fn: () -> any, what: string)
		t.truthy(e:run(seconds, function()
			return fn() and true or false
		end), `не дождались: {what}. {k.why(e)}`)
	end
	local function crowd(e: any, count: number): { any }
		local out = {}
		for i = 1, count do
			k.skilled(e, i)
			out[i] = k.fighter(e, { id = i, name = `P{i}`, locale = "ru-ru" })
		end
		return out
	end
	local function owner(c: any, plot: number): number?
		local out: number? = nil
		for _, x in c.worlds do
			if x[1] == "plot" and x[2] == plot then
				out = if x[3] then x[3].user else nil
			end
		end
		return out
	end

	t.test("девятый играет без базы: лестница, общий раунд с голосом, вызов", function()
		local e = k.arena({ at = 186, fps = 10 })
		local cs = crowd(e, 9)
		local g = cs[9]
		t.eq({ g.me.ready, g.me.plot, g.me.guest }, { true, nil, true } :: any)
		t.eq({ cs[8].me.plot, cs[8].me.guest }, { 8, nil } :: any)
		k.act(g, "story")
		local s = k.till(e, g, "write", 6)
		t.truthy(s.kind == "story" and s.place >= 1) -- площадка остаётся людям
		k.act(g, "leave")
		e:run(5)
		wait(e, 20, function()
			return k.yard(g).party
		end, "общий раунд")
		k.act(g, "join", "party")
		k.act(cs[1], "join", "party")
		t.eq(g.me.busy, "party")
		wait(e, 20, function()
			return k.yard(g).party.state == "write"
		end, "тема")
		for _, x in Themes.list do
			if x.key == k.yard(g).party.key then
				k.act(g, "word", x.prompts[1][1])
				k.act(cs[1], "word", x.prompts[2][1])
			end
		end
		wait(e, 100, function()
			return k.yard(g).party.state == "vote"
		end, "голосование")
		for i, x in k.yard(g).party.fighters do
			if x.user ~= 9 then
				k.act(g, "vote", i)
				break
			end
		end
		t.eq(k.yard(g).party.voted, 1)
		wait(e, 30, function()
			return k.yard(g).party == nil and not g.me.busy
		end, "конец раунда")
		k.act(g, "challenge", 2)
		t.truthy(k.told(cs[2], "offer", "challenge"))
		k.clean(e)
	end)

	t.test("место освободилось: первый из ждущих получает базу, второй ждёт", function()
		local e = k.arena({ at = 186, fps = 10 })
		local cs = crowd(e, 10)
		e:run(1)
		e:leave(cs[4])
		e:run(2)
		t.eq({ cs[9].me.plot, cs[9].me.guest, cs[10].me.plot, cs[10].me.guest }, { 4, nil, nil, true } :: any)
		t.eq(owner(cs[1], 4), 9)
		t.truthy(cs[9].me.tokens >= 100)
		t.truthy(k.told(cs[9], "toast"):find("база", 1, true))
		e:leave(cs[10]) -- ждущий ушёл: очередь пуста
		e:run(1)
		e:leave(cs[2])
		e:run(2)
		t.eq(owner(cs[1], 2), nil)
		k.skilled(e, 11)
		t.eq(k.fighter(e, { id = 11, name = "P11", locale = "ru-ru" }).me.plot, 2)
		k.on(e, function(need: any)
			t.eq(#need("Seat").list(), 8)
		end)
		k.clean(e)
	end)

	t.test("база досталась посреди боя: бой идёт дальше", function()
		local e = k.arena({ at = 186, fps = 10 })
		local cs = crowd(e, 9)
		k.act(cs[9], "story")
		k.till(e, cs[9], "write", 6)
		e:leave(cs[1])
		e:run(1)
		t.eq({ cs[9].me.plot, cs[9].me.busy }, { 1, "story" } :: any)
		k.till(e, cs[9], "done", 200)
		k.clean(e)
	end)

	t.test("экран новичка без базы: выбрал ИИ, провёл первый бой, получил базу", function()
		local L = LookKit(t)
		local e = Stage.new({ published = true, owns = {}, patch = { ["src/shared/Places.luau"] = function(src: string): string
			return (src:gsub("Places%.PLOTS = 8", "Places.PLOTS = 1"))
		end } })
		local host = e:join({ id = 1, name = "Ann" })
		e:run(8)
		local c = e:join({ id = 2, name = "New" })
		e:run(8)
		local S = L.need(c, "State")
		t.eq({ S.screen, S.me.guest, S.mine }, { "pick", true, nil } :: any)
		S.go("pick", "claw")
		e:run(4)
		t.truthy(S.screen == "write" or S.screen == "fight", S.screen)
		e:run(60)
		e:leave(host)
		e:run(3)
		t.eq({ S.mine, S.me.guest }, { 1, nil } :: any)
		t.eq(Stage.errors(e), "")
	end)
end
