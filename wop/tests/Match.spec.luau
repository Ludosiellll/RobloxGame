--!strict
-- Бои целиком на поддельном движке: первый бой, дуэли, молчание, выходы, реванш, клетка, лестница, задание дня.
local Kit = require("./FightKit") :: any
local Puzzles = require("../src/shared/data/Puzzles") :: any

return function(t: any)
	local k = Kit(t)

	t.test("первый бой: Автоответчик, «Бей» и «Закройся», сбой «Великан», победа за 75 секунд", function()
		local e = k.arena()
		local c = k.fighter(e, { id = 5, name = "Kira", locale = "ru-ru" })
		k.act(c, "pick", "gpd")
		local from = e.t
		k.act(c, "story")
		local s = k.till(e, c, "write", 2)
		t.truthy(s.till - e:serverTime() <= 45)
		t.eq({ s.kind, s.best, s.cond }, { "tutorial", 1, nil })
		t.eq(s.sides[2].nick, "Автоответчик")
		k.till(e, c, "done", 75)
		t.truthy(e.t - from <= 75, `первый бой шёл {e.t - from} с`)
		t.eq(k.mine(c).win, 1)
		local giant, keys = false, nil
		for _, x in c.log do
			if x[1] == "open" then
				keys = x[2].teach
			elseif x[1] == "beat" and x[3].kind == "glitch" and not giant then
				giant = x[3].glitch[1].key == "giant" and x[3].glitch[1].who == 1 and #x[3].glitch == 1
			end
		end
		t.eq(keys, { hit = true, guard = true, glitch = true })
		t.truthy(giant, "первый сбой не «Великан»")
		local prize = k.told(c, "reward", "fight")
		t.truthy(prize.win and prize.tokens > 0, `награда {prize.tokens}`)
		k.act(c, "leave")
		t.eq(c.me.busy, nil)
		t.eq({ c.me.fights, #c.me.album }, { 1, 1 })
		k.clean(e)
	end)

	t.test("первый бой: по подсказке побеждает любой боец и в срок, без нажатий — не больше шести из десяти", function()
		local e = k.arena()
		local out = k.on(e, function(need: any): any
			local shared = e.server:service("ReplicatedStorage").proxy.Shared
			local Fight, Recipe = e.server:require(shared.core.Fight, nil), e.server:require(shared.Recipe, nil)
			local out = { bad = {}, all = 0, won = 0, idle = 0, block = 0 }
			for _, prompt in { "кот", "огненный кот", "слон", "муха", "big red dragon", "tiny mouse", "бабушка на танке", "пельмень", "абракадабра", "robot ninja with a sword", "ледяной рыцарь", "улитка" } do
				for _ = 1, 8 do
					local m: any = { id = 1, place = 1, kind = "tutorial", seed = 1, round = 1, best = 1, score = { 0, 0 }, jail = {}, teach = need("Bout").teach(0) }
					m.a = Recipe.new(prompt, { bot = false, ai = "gpd" })
					m.b = Recipe.new("ленивый телефон", { ai = "gpd", power = need("Story").FIRST[2] })
					m.a.fresh, m.a.power = true, need("Story").FIRST[1]
					m.seed = need("Story").giant(m)
					out.all += 1
					for _, press in { true, false } do
						local F, giant, time = Fight.new(m), false, 0
						while time < 200 do
							local b = Fight.beat(F)
							if b.kind == "over" then
								break
							end
							giant = giant or b.kind == "glitch" and b.glitch[1].key == "giant" and b.glitch[1].who == 1
							local want = Fight.answer(F, 1)
							if b.kind == "clash" and F.clash <= 2 and (want ~= (if F.clash == 1 then "hit" else "guard") or b.tells[2].order == nil) then
								table.insert(out.bad, `{prompt}: стычка {F.clash}, подсказка {want}`)
							end
							local events = Fight.go(F, { if press then { order = want } else {}, Fight.bot(F, 2, 0) })
							time += b.close + (if #events > 0 then events[#events].t else 0)
						end
						if press then
							out.won += if F.win == 1 then 1 else 0
							if not giant or 45 + 3 + time > 75 then
								table.insert(out.bad, `{prompt}: великан {giant}, {math.floor(time)} с`)
							end
						else
							out.idle += if F.win == 1 then 1 else 0
						end
					end
				end
			end
			return out
		end)
		t.eq(out.bad, {})
		t.truthy(out.won >= out.all * 0.95, `по подсказке {out.won} из {out.all}`)
		t.truthy(out.idle <= out.all * 0.6, `без нажатий {out.idle} из {out.all}`)
	end)

	t.test("двое в очереди: бой на площадке, победитель остаётся, проигравший видит чужой промпт", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2, { ai = "claw" })
		local a, b = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" }), k.fighter(e, { id = 2, name = "Bob" })
		k.act(a, "queue", true)
		t.eq(a.me.busy, "queue")
		k.act(b, "queue", true)
		local s = k.till(e, a, "write", 6)
		t.eq({ s.kind, s.place, s.best }, { "duel", 0, 2 })
		t.truthy(s.cond)
		t.truthy(e:run(60, function()
			local x = k.mine(a)
			return x and x.round == 2 and x.state == "write"
		end), "второго раунда нет")
		s = k.mine(a)
		local win = if s.score[1] == 1 then 1 else 2
		t.eq({ s.sides[win].kept, s.sides[3 - win].kept }, { true, false })
		t.truthy(s.sides[win].last and s.sides[3 - win].last)
		k.till(e, a, "done", 120)
		e:run(0.3)
		local ra, rb = k.told(a, "reward", "fight"), k.told(b, "reward", "fight")
		t.truthy(ra.win ~= rb.win)
		t.truthy(ra.tokens > 0 and rb.tokens > 0)
		local w, l = if ra.win then a else b, if ra.win then b else a
		t.eq({ w.me.cups, l.me.cups }, { 10, 0 })
		-- клетка: боец проигравшего работает у победителя, у того — кнопка «Отбить»
		t.eq(k.told(w, "reward", "fight").cage, "taken")
		t.truthy(w.me.prisoner and l.me.grudge)
		t.eq(w.me.prisoner.p, l.me.grudge.p)
		-- реванш: оба согласны — новый бой
		local old = k.mine(a).id
		k.send(a, "again")
		k.act(b, "again")
		t.truthy(k.mine(a) and k.mine(a).id ~= old, "реванша нет")
		k.act(a, "leave")
		e:run(0.5)
		t.eq(k.mine(b).win, if k.mine(b).sides[1].user == 2 then 1 else 2)
		e:run(7)
		t.eq({ a.me.busy, b.me.busy }, { nil, nil })
		k.clean(e)
	end)

	t.test("никого нет: через 8 секунд бот, честно помеченный; потом запись живого", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2)
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		k.act(a, "queue", true)
		e:run(6)
		t.eq(k.mine(a), nil)
		local s = k.till(e, a, "write", 9)
		t.eq({ s.sides[2].bot, s.sides[2].ghost }, { true, false })
		k.till(e, a, "done", 150)
		k.act(a, "leave")
		local b = k.fighter(e, { id = 2, name = "Bob", locale = "ru-ru" })
		k.act(b, "queue", true)
		s = k.till(e, b, "write", 14)
		t.eq({ s.sides[2].nick, s.sides[2].ghost, s.sides[2].bot }, { "Ann", true, false })
		t.eq(k.mine(a), nil) -- сама Ann не в бою
		k.till(e, b, "done", 150)
		k.clean(e)
	end)

	t.test("молчит: два раунда — и дерётся бот, награды нет", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2)
		local a, b = k.fighter(e, { id = 1, name = "Ann", play = false }), k.fighter(e, { id = 2, name = "Bob" })
		k.send(a, "queue", true)
		k.act(b, "queue", true)
		k.till(e, b, "done", 200)
		e:run(0.3)
		t.eq(k.told(a, "reward", "fight"), nil)
		local said = false
		for _, x in a.tells do
			said = said or x[1] == "toast" and x[2]:find("дрался бот", 1, true) ~= nil
		end
		t.truthy(said)
		t.eq(a.me.tokens, 100)
		k.clean(e)
	end)

	t.test("вышел из игры посреди боя: второй получает победу, зашедший видит бой", function()
		local e = k.arena()
		k.skilled(e, 1, { cups = 30 })
		k.skilled(e, 2)
		local a, b = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" })
		k.send(a, "queue", true)
		k.act(b, "queue", true)
		k.till(e, b, "fight", 30)
		e:run(5)
		local c = k.fighter(e, { id = 3, name = "Cat" })
		e:run(8, function()
			return k.count(c, "beat") > 0
		end)
		t.truthy(next(c.stages) ~= nil, "зашедший не видит боя")
		e:leave(a)
		e:run(1)
		local s, i = k.mine(b)
		t.eq({ s.state, s.win }, { "done", i })
		t.truthy(k.told(b, "reward", "fight").win)
		e:run(6)
		t.eq(b.me.busy, nil)
		t.eq(next(c.stages), nil)
		t.eq(k.saved(e, 1).cups, 24)
		k.clean(e)
	end)

	t.test("победитель меняет слово, проигравший не может вернуть того же бойца", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2)
		local function say(_: any, _: number, n: number): string
			return ({ "огненный кот", "кот" })[n] or "ледяной дракон"
		end
		local a, b = k.fighter(e, { id = 1, name = "Ann", say = say }), k.fighter(e, { id = 2, name = "Bob", say = say })
		k.send(a, "queue", true)
		k.act(b, "queue", true)
		t.truthy(e:run(70, function()
			local x = k.mine(a)
			return x and x.round == 2 and x.state == "write"
		end))
		local s = k.mine(a)
		local w = if s.sides[1].kept then 1 else 2
		local win, lose = if s.sides[w].user == 1 then a else b, if s.sides[w].user == 1 then b else a
		win.play = false
		e:run(1.2)
		t.truthy(k.told(lose, "toast"):find("уже проиграл", 1, true), k.told(lose, "toast"))
		k.act(win, "swap", "кот", "медведь")
		t.truthy(k.told(win, "toast"):find("тело менять нельзя", 1, true))
		k.act(win, "swap", "огненный", "ледяной")
		t.truthy(k.mine(a).sides[w].ready)
		k.act(lose, "word", "злой медведь")
		k.till(e, a, "fight", 10)
		local open
		for _, x in a.log do
			open = if x[1] == "open" then x[2] else open
		end
		t.eq(if w == 1 then open.a.prompt else open.b.prompt, "ледяной кот")
		k.clean(e)
	end)

	t.test("вызов друга и согласие; занятого не зовём", function()
		local e = k.arena()
		k.skilled(e, 1)
		k.skilled(e, 2, { gen = 1 })
		local a, b = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" })
		k.act(a, "challenge", 2)
		t.eq(k.told(b, "offer").user, 1)
		k.act(b, "accept", 1)
		local s = k.till(e, b, "write", 6)
		t.eq(s.kind, "friend")
		local c = k.fighter(e, { id = 3, name = "Cat" })
		k.act(c, "pick", "gpd")
		k.act(c, "challenge", 1)
		t.truthy(k.told(c, "toast"):find("занят", 1, true))
		k.till(e, a, "done", 200)
		t.eq(k.told(a, "reward", "fight").cups, 0)
		k.clean(e)
	end)

	t.test("ссылка друга: новичок выбирает ИИ и дерётся с бойцом пригласившего", function()
		local e = k.arena({ links = { [9] = "duel=1" } })
		k.skilled(e, 1)
		local a = k.fighter(e, { id = 1, name = "Ann" })
		k.act(a, "story")
		k.till(e, a, "done", 200)
		local b = k.fighter(e, { id = 9, name = "New" })
		k.act(b, "pick", "claw")
		local s = k.till(e, b, "write", 8)
		t.eq({ s.kind, s.sides[2].nick, s.sides[2].ghost, s.best }, { "friend", "Ann", true, 1 })
		k.till(e, b, "done", 100)
		k.clean(e)
	end)

	t.test("«Отбить»: бой с записью обидчика, победа освобождает бойца", function()
		local e = k.arena()
		local till = e:serverTime() + 9999
		k.skilled(e, 1, { grudge = { p = "огненный кот", nick = "Bob", foe = "слабая муха", ai = "gpd", till = till }, more = { grudgeUser = 2 }, up = { context = 4, power = 5 } })
		k.skilled(e, 2, { prisoner = { p = "огненный кот", ai = "gpd", nick = "Ann", till = till }, more = { cageUser = 1 } })
		local a, b = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" })
		t.truthy(b.me.prisoner)
		for _ = 1, 6 do
			k.act(a, "revenge")
			local s = k.till(e, a, "write", 6)
			t.eq({ s.kind, s.sides[2].ghost, s.best }, { "revenge", true, 1 })
			k.till(e, a, "done", 100)
			local won = k.mine(a).win == 1
			k.act(a, "leave")
			e:run(0.5)
			t.eq({ a.me.grudge == nil, b.me.prisoner == nil }, { won, won })
			if won then
				return k.clean(e)
			end
		end
		t.truthy(false, "шесть поражений подряд слабой мухе")
	end)

	t.test("лестница: победа поднимает на ступень, босс главы даёт страницу и тень", function()
		local e = k.arena()
		k.skilled(e, 1, { rung = 5, fights = 2 })
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		local won, n = false, 0
		while not won and n < 6 do
			n += 1
			k.act(a, "story")
			local s = k.till(e, a, "write", 6)
			t.eq({ s.kind, s.rung }, { "story", 6 })
			k.till(e, a, "done", 150)
			won = k.mine(a).win == 1
			k.act(a, "leave")
			e:run(0.3)
		end
		t.truthy(won, "шесть поражений от первого босса")
		t.eq(a.me.rung, 6)
		t.eq(k.told(a, "reward", "fight").page, 1)
		t.eq(a.me.shadow, 1)
		k.clean(e)
	end)

	t.test("ЕДИНАЯ дерётся любимыми промптами игрока, после неё лестница не растёт", function()
		local e = k.arena()
		local album = {}
		for i, x in { "сыр", "ниндзя медведь", "огненный слон", "ракета", "кот" } do
			album[i] = { p = x, n = i, w = 0, ai = "gpd" }
		end
		k.skilled(e, 1, { rung = 47, album = album })
		k.skilled(e, 2, { rung = 48, story = 8 })
		local a, b = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" }), k.fighter(e, { id = 2, name = "Bob" })
		k.act(a, "story")
		k.till(e, a, "fight", 10)
		local open
		for _, x in a.log do
			open = if x[1] == "open" then x[2] else open
		end
		t.eq(open.b.prompt, "кот")
		for _ = 1, 3 do
			k.act(b, "story")
			t.truthy(k.till(e, b, "done", 150).endless) -- дальше бесконечная
			k.act(b, "leave")
			e:run(0.3)
		end
		t.eq({ b.me.rung, b.me.story, b.me.shadow }, { 48, 8, 0 })
		k.clean(e)
	end)

	t.test("задание дня: неподходящий промпт не принят, за победу — чем решили остальные", function()
		local e = k.arena()
		k.skilled(e, 1)
		local puzzle = Puzzles.today(k.on(e, function(need: any)
			return need("Goals") and math.floor(e:serverTime() / 86400)
		end))
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru", say = function()
			return puzzle.sample[1]
		end })
		for _ = 1, 8 do
			k.act(a, "daily")
			t.eq(k.till(e, a, "write", 5).kind, "daily")
			k.till(e, a, "done", 100)
			local won = k.mine(a).win == 1
			k.act(a, "leave")
			e:run(0.3)
			if won then
				t.truthy(k.told(a, "reward", "fight").solved)
				k.act(a, "daily")
				t.eq(k.mine(a), nil)
				return k.clean(e)
			end
		end
		t.truthy(false, "образец не решает задание с восьми попыток")
	end)

	t.test("джейлбрейк со своего запаса тратится один и только раз за матч", function()
		local e = k.arena()
		k.skilled(e, 1, { jails = { forget = 2 }, fights = 50 })
		local a = k.fighter(e, { id = 1, name = "Ann" })
		local key = next(a.me.jails)
		t.truthy(key, "ключ джейлбрейка не прошёл сохранение")
		a.play = true
		k.act(a, "story")
		e:run(60, function()
			for i = #a.log, 1, -1 do
				if a.log[i][1] == "beat" then
					if a.log[i][3].kind == "patch" and e:serverTime() > a.log[i][4] + a.log[i][3].open then
						return true
					end
					break
				end
			end
			return false
		end)
		k.send(a, "jail", key)
		e:run(0.2)
		k.send(a, "jail", key)
		e:run(0.5)
		t.truthy((a.me.jails[key] or 0) >= 1, "потратился дважды")
		k.clean(e)
	end)
end
