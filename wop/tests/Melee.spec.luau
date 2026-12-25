--!strict
-- Свалка на настоящем сервере: 2, 5 и 8 живых, зритель, выход посреди боя, зашедший поздно, команды до боя, награда. И голосование пар: экран свободен все его секунды.
local B = require("../src/shared/data/Brawls") :: any
local Kit = require("./FightKit") :: any
local Stage = require("./Stage") :: any
local Themes = require("../src/shared/data/Themes") :: any

return function(t: any)
	local k = Kit(t)
	local Scheduler = Stage.Engine.Scheduler
	local function wait(e: any, seconds: number, fn: () -> any, what: string)
		t.truthy(e:run(seconds, function()
			return fn() and true or false
		end), `не дождались: {what}. {k.why(e)}`)
	end
	local function party(c: any): any
		return k.yard(c).party
	end
	-- письма Свалки по видам; жмёт приказ в каждом ходу, если c.press
	local function watch(e: any, c: any)
		c.brawl = { open = {}, turn = {}, call = {}, go = {}, over = {}, close = {} }
		Scheduler.spawn(c.world, function()
			local net = c.world:service("ReplicatedStorage").proxy.Net
			net.World.OnClientEvent:Connect(function(kind: string, what: any, a: any, b: any, x: any, y: any)
				if kind ~= "brawl" then
					return
				end
				table.insert(c.brawl[what], { a, b, x, y, t = e.t })
				if what == "turn" and c.press then
					Scheduler.spawn(c.world, function()
						Scheduler.sleep(c.world, coroutine.running(), math.max(0, b.at - e:serverTime() + b.open + 0.3 + c.id * 0.1), false)
						coroutine.yield()
						net.Do:FireServer("order", c.press(b))
					end)
				end
			end)
		end)
	end
	local function crowd(e: any, count: number, more: ((number) -> any)?): { any }
		local out = {}
		for i = 1, count do
			k.skilled(e, i, if more then more(i) else nil)
		end
		for i = 1, count do
			local c = k.fighter(e, { id = i, name = `P{i}`, locale = if i % 2 == 0 then "en-us" else "ru-ru" })
			c.id = i
			c.press = function()
				return "hit"
			end
			watch(e, c)
			out[i] = c
		end
		return out
	end
	local function write(cs: { any })
		for i, c in cs do
			for _, x in Themes.list do
				if x.key == party(c).key then
					k.act(c, "word", x.prompts[(i - 1) % 4 + 1][if i % 2 == 0 then 2 else 1])
				end
			end
		end
	end
	-- созвать Свалку: все записались и написали
	local function start(e: any, cs: { any }, theme: string?)
		wait(e, 5, function()
			return k.yard(cs[1]).call
		end, "можно созвать")
		k.act(cs[1], "call", "party", true, theme, "brawl")
		t.eq(party(cs[1]).kind, "brawl")
		t.eq({ party(cs[1]).side, party(cs[1]).teams }, {})
		for i = 2, #cs do
			k.act(cs[i], "join", "party")
		end
		wait(e, 20, function()
			return party(cs[1]).state == "write"
		end, "тема")
		e:run(0.5)
	end
	local function run(e: any, cs: { any }): any
		start(e, cs)
		local v = party(cs[1])
		local side = v.side
		t.eq({ #side, #v.teams, #v.users }, { #cs, 2, #cs })
		write(cs)
		wait(e, 12, function()
			return #cs[1].brawl.open > 0
		end, "ринг")
		local m = cs[1].brawl.open[1][1]
		t.eq({ m.place, #m.f, #m.teams }, { 0, 8, 2 })
		local size = { 0, 0 }
		for i, f in m.f do
			size[f.team] += 1
			for j, id in v.users do -- до боя и в бою — одни команды
				t.truthy(f.user ~= id or f.kind or f.team == side[j], `место {i}`)
			end
		end
		t.eq(size, { 4, 4 })
		return m
	end
	local function check(c: any, m: any): any
		local b = c.brawl
		t.eq({ #b.open, #b.over, #b.close }, { 1, 1, 1 })
		t.eq(#b.turn, #b.go)
		local long = #b.go * B.time.dur
		t.truthy(long >= 30 and long <= 40, `бой {long} с`)
		for i, x in b.turn do
			local g, turn = b.go[i][2], x[2]
			t.eq({ x[1], turn.n, g.n }, { m.id, i, i })
			t.truthy(x.t <= turn.at - m.at + b.open[1].t + 1.2)
			t.truthy(g.at >= turn.at + turn.close and g.at <= turn.at + turn.close + 0.6, `развязка через {g.at - turn.at}`)
			t.truthy(i == 1 or math.abs(turn.at - b.turn[i - 1][2].at - B.time.dur) < 0.6)
		end
		return b.over[1][2]
	end

	for _, count in { 2, 5, 8 } do
		t.test(`{count} живых: команды до боя, все письма всем, награда каждому, герой момента`, function()
			local e = k.arena({ at = 189, fps = 10 })
			local cs = crowd(e, count, function(i)
				return { ai = ({ "claw", "gpd", "gem" })[i % (if count == 8 then 2 else 3) + 1] }
			end)
			k.skilled(e, 20)
			local eye = k.fighter(e, { id = 20, name = "Eye" })
			eye.id = 20
			watch(e, eye)
			local m = run(e, cs)
			local by = m.teams[1].ai ~= nil
			t.eq(by, count > 2)
			for i, f in m.f do
				if by and f.user > 0 and not f.kind then -- чужого ИИ среди людей могло и не хватить на команду
					t.truthy(f.ai ~= m.teams[3 - f.team].ai, `место {i}`)
				end
			end
			e:run(8)
			local late = k.enter(e, { id = 21, name = "Late" }) -- зашёл посреди боя
			watch(e, late)
			wait(e, 60, function()
				return #cs[1].brawl.close > 0
			end, "конец Свалки")
			e:run(0.3)
			local o = check(cs[1], m)
			check(eye, m)
			t.truthy(o.moment and m.f[o.moment.i] and #o.moment.ru > 0 and #o.moment.en > 0)
			local v = party(cs[1])
			t.eq({ v.state, v.win, #v.fighters, v.moment.i }, { "done", o.win, 8, o.moment.i })
			t.truthy(v.till - e:serverTime() > 8, "итог виден все свои секунды")
			local heroes = 0
			for i, c in cs do
				local r = k.told(c, "reward", "fight")
				t.eq({ r.match, c.me.fights }, { "brawl", 21 } :: any)
				t.truthy(r.tokens > 0)
				local mine
				for _, f in m.f do
					mine = if f.user == i and not f.kind then f else mine
				end
				t.eq(r.win, mine.team == o.win)
				local h = k.told(c, "reward", "party")
				if h then
					heroes += 1
					t.eq({ h.place, m.f[o.moment.i].user }, { "moment", i } :: any)
				end
				t.eq(#c.brawl.call > 0, true)
				for _, x in c.brawl.call do -- голоса только своей команды
					t.eq(x[3], mine.team)
				end
			end
			t.eq(heroes, if m.f[o.moment.i].kind then 0 else 1)
			t.eq(#eye.brawl.call, 0)
			wait(e, 15, function()
				return party(cs[1]) == nil
			end, "раунд кончился")
			for _, c in cs do
				t.eq(c.me.busy, nil)
			end
			k.clean(e)
		end)
	end

	t.test("выход посреди боя: за ушедших дерётся бот, оставшийся доигрывает; молчун без награды", function()
		local e = k.arena({ at = 189, fps = 10 })
		local cs = crowd(e, 4)
		cs[4].press = nil
		local m = run(e, cs)
		e:run(9)
		k.act(cs[2], "leave")
		t.eq(cs[2].me.busy, nil)
		k.act(cs[2], "story") -- и уже может заниматься своим
		e:leave(cs[3])
		wait(e, 60, function()
			return #cs[1].brawl.close > 0
		end, "конец")
		e:run(0.5)
		check(cs[1], m)
		t.truthy(k.told(cs[1], "reward", "fight"))
		local gone = k.told(cs[2], "reward", "fight")
		t.truthy(not gone or gone.match ~= "brawl")
		t.eq(k.told(cs[4], "reward", "fight"), nil)
		k.clean(e)
	end)

	t.test("чужих слов не видно, свои целиком; приказ вне окна и чужака не считается", function()
		local e = k.arena({ at = 189, fps = 10 })
		local cs = crowd(e, 2, function()
			return { credits = { theme = 1 } }
		end)
		start(e, cs, "fridge")
		k.act(cs[1], "word", "злой сыр зюзюка")
		k.act(cs[2], "word", "ледяной пельмень")
		wait(e, 30, function()
			return #cs[1].brawl.open > 0
		end, "ринг")
		local function own(c: any): string
			for _, f in c.brawl.open[1][1].f do
				if f.user == 1 and not f.kind then
					return f.r.prompt
				end
			end
			return ""
		end
		t.truthy(own(cs[1]):find("зюзюка"))
		t.eq(own(cs[2]):find("зюзюка"), nil)
		wait(e, 60, function()
			return #cs[1].brawl.close > 0
		end, "конец")
		k.clean(e)
	end)

	t.test("распорядок: днём пары, ночью Свалка, до босса кончается", function()
		local e = k.arena({ at = 190, fps = 10 })
		local cs = crowd(e, 2)
		wait(e, 20, function()
			return party(cs[1])
		end, "дневной")
		t.eq(party(cs[1]).kind, "pairs")
		wait(e, 200, function()
			return party(cs[1]) == nil
		end, "дневной кончился")
		wait(e, 400, function()
			return party(cs[1])
		end, "ночной")
		t.eq(party(cs[1]).kind, "brawl")
		k.act(cs[1], "join", "party")
		k.act(cs[2], "join", "party")
		wait(e, 20, function()
			return party(cs[1]).state == "write"
		end, "тема")
		write(cs)
		wait(e, 80, function()
			return party(cs[1]) == nil
		end, "ночной кончился")
		t.eq(#cs[1].brawl.close, 1)
		t.truthy(k.yard(cs[1]).phase == "night")
		k.clean(e)
	end)

	t.test("пары: голосование начинается, когда бои раунда закрыты, и длится все свои секунды", function()
		local e = k.arena({ at = 189, fps = 10 })
		local cs = crowd(e, 3)
		wait(e, 5, function()
			return k.yard(cs[1]).call
		end, "можно созвать")
		k.act(cs[1], "call", "party", true)
		k.act(cs[2], "join", "party")
		k.act(cs[3], "join", "party")
		wait(e, 20, function()
			return party(cs[1]).state == "write"
		end, "тема")
		write(cs)
		wait(e, 90, function()
			return party(cs[1]).state == "vote"
		end, "голосование")
		t.truthy(party(cs[1]).till - e:serverTime() > 11)
		for _, c in cs do
			t.eq(k.mine(c), nil)
		end
		k.clean(e)
	end)
end
