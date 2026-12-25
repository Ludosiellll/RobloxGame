--!strict
-- Общий раунд и друзья вместе: 1, 2 и 8 живых, голоса, выход посреди боя, вызов по ссылке; вдвоём — весь круг.
local Ask = require("../src/shared/core/Ask") :: any
local Kit = require("./FightKit") :: any
local Themes = require("../src/shared/data/Themes") :: any
local Tours = require("../src/shared/data/Tours") :: any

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
		end
		for i = 1, count do
			out[i] = k.fighter(e, { id = i, name = `P{i}`, locale = "ru-ru" })
		end
		return out
	end
	local function sample(c: any, i: number): string
		for _, x in Themes.list do
			if x.key == party(c).key then
				return x.prompts[i % 4 + 1][1]
			end
		end
		error("нет темы")
	end
	-- общий раунд от набора до итога; mid — посреди боёв
	local function play(e: any, cs: { any }, mid: (() -> ())?): any
		wait(e, 120, function()
			return party(cs[1]) and party(cs[1]).state == "sign"
		end, "общий раунд")
		for _, c in cs do
			k.act(c, "join", "party")
			t.eq(c.me.busy, "party")
		end
		wait(e, 20, function()
			return party(cs[1]).state == "write"
		end, "тема")
		t.truthy(party(cs[1]).till - e:serverTime() > 20)
		for i, c in cs do
			k.act(c, "word", sample(c, i))
		end
		wait(e, 6, function()
			return party(cs[1]).state == "fight" and #party(cs[1]).pairs > 0
		end, "бои")
		if mid then
			mid()
		end
		wait(e, 80, function()
			return party(cs[1]).state == "vote"
		end, "голосование")
		return party(cs[1])
	end

	t.test("очки и выбор самого смешного — чистые функции", function()
		local e = k.arena()
		k.on(e, function(need: any)
			local P = need("Party")
			t.eq({ P.score(true, 1, 0), P.score(true, 0, 0), P.score(false, 0, 0.5), P.score(false, 0, 1) }, { 200, 100, 49, 0 })
			t.eq(P.funny({ { votes = 0, score = 9 } }), nil)
			t.eq(P.funny({ { votes = 1, score = 9 }, { votes = 2, score = 1 } }), 2)
			t.eq(P.funny({ { votes = 1, score = 3 }, { votes = 1, score = 7 } }), 2)
		end)
		k.clean(e)
	end)

	t.test("один живой: четыре бойца, метки, голос за чужого, раунд кончается до турнира", function()
		local e = k.arena({ at = 190 })
		local c = crowd(e, 1, { gen = 1, fights = 1 })[1]
		local v = play(e, { c })
		t.eq({ #v.fighters, #v.top }, { 4, 3 })
		local live, mine, other = 0, 0, 0
		for i, x in v.fighters do
			t.truthy(#x.p > 0 and x.votes == nil and (x.kind or x.user == 1))
			t.truthy(i == 1 or v.fighters[i - 1].score >= x.score)
			live += if x.kind then 0 else 1
			mine = if x.kind then mine else i
			other = if x.kind then i else other
		end
		t.eq(live, 1)
		k.act(c, "vote", mine)
		t.eq(party(c).voted, 0)
		k.act(c, "vote", other)
		k.act(c, "vote", other)
		wait(e, 3, function()
			return party(c).state == "done"
		end, "итог")
		t.eq({ party(c).funny, party(c).fighters[other].votes }, { other, 1 })
		wait(e, 12, function()
			return party(c) == nil
		end, "конец")
		t.truthy(k.yard(c).phase == "calm")
		t.eq(c.me.busy, nil)
		k.clean(e)
	end)

	t.test("никто не зашёл — тихо кончился; занятого не трогает, новичка просит сыграть первый бой", function()
		local e = k.arena({ at = 190 })
		k.skilled(e, 1)
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		local b = k.fighter(e, { id = 2, name = "New", locale = "ru-ru" })
		k.act(b, "pick", "gpd")
		k.act(a, "story")
		k.till(e, a, "write", 5)
		wait(e, 20, function()
			return party(a)
		end, "общий раунд")
		t.eq(a.me.busy, "story")
		k.act(b, "join", "party")
		t.truthy(k.told(b, "toast"):find("после первого боя", 1, true))
		wait(e, 25, function()
			return party(a) == nil
		end, "конец")
		k.clean(e)
	end)

	t.test("не по теме — подсказка; молчун выходит из раунда свободным", function()
		local e = k.arena({ at = 190 })
		local cs = crowd(e, 2)
		wait(e, 20, function()
			return party(cs[1])
		end, "общий раунд")
		local theme
		for _, x in Themes.list do
			theme = if x.key == party(cs[1]).key then x else theme
		end
		for _, c in cs do
			k.act(c, "join", "party")
		end
		wait(e, 20, function()
			return party(cs[1]).state == "write"
		end, "тема")
		local wrong
		for _, s in { "робот", "злой рыцарь", "пицца", "кот", "акула" } do
			wrong = wrong or (not Ask.fits(theme.ask, s) and s)
		end
		if wrong then
			k.act(cs[1], "word", wrong)
			t.truthy(k.told(cs[1], "toast"):find("Не по теме", 1, true))
		end
		k.act(cs[1], "word", sample(cs[1], 1))
		t.eq(#party(cs[1]).ready, 1)
		wait(e, 30, function()
			return party(cs[1]).state == "fight"
		end, "бои")
		e:run(0.5)
		t.eq(cs[2].me.busy, nil)
		k.clean(e)
	end)

	t.test("восемь живых: четыре боя разом на разных кольцах, один вышел из игры, другой из боя", function()
		local e = k.arena({ at = 190, fps = 10 })
		local cs = crowd(e, 8)
		local v = play(e, cs, function()
			local places, n = {}, 0
			for _, x in party(cs[1]).pairs do
				t.truthy(x.id and not places[x.place])
				places[x.place] = true
				n += 1
			end
			t.eq(n, 4)
			wait(e, 15, function()
				return k.mine(cs[7]) and k.mine(cs[7]).state == "fight"
			end, "бой")
			k.act(cs[7], "leave")
			e:leave(cs[8])
		end)
		t.eq({ #v.fighters, #v.pairs }, { 8, 4 })
		local target = 0
		for i, x in v.fighters do
			target = if x.user == 3 then i else target
		end
		for i = 1, 7 do
			k.send(cs[i], "vote", if i == 3 then target % 8 + 1 else target)
		end
		wait(e, 5, function()
			return party(cs[1]).state == "done"
		end, "итог")
		e:run(0.5)
		t.eq({ party(cs[1]).funny, party(cs[1]).fighters[target].votes }, { target, 6 })
		local prize = k.told(cs[3], "reward", "party")
		t.truthy(prize and prize.tokens > 0)
		e:run(4)
		for i = 1, 7 do
			t.eq(cs[i].me.busy, nil, `{i} застрял`)
		end
		k.clean(e)
	end)

	-- гость 9 пришёл по ссылке игрока 1; у того уже есть запись
	local function invited(busy: boolean?): (any, any, any)
		local e = k.arena({ links = { [9] = "duel=1" } })
		k.skilled(e, 1)
		local host = k.fighter(e, { id = 1, name = "Ann" })
		k.on(e, function(need: any)
			need("Ghosts").save(need("Seat").user(1).player, { texts = { "огненный кот" }, ai = "gpd" })
		end)
		if busy then
			k.act(host, "story")
			k.till(e, host, "write", 5)
		end
		local guest = k.fighter(e, { id = 9, name = "New", locale = "ru-ru" })
		k.act(guest, "pick", "claw")
		return e, host, guest
	end
	t.test("ссылка: друг здесь и согласен — бой с ним самим, новичку не все кнопки сразу", function()
		local e, host, guest = invited()
		wait(e, 3, function()
			return k.told(host, "offer", "challenge")
		end, "вызов")
		local offer = k.told(host, "offer", "challenge")
		t.eq({ offer.user, offer.link }, { 9, true } :: any)
		t.truthy(offer.till - e:serverTime() <= 10)
		k.act(host, "accept", 9)
		local s = k.till(e, guest, "write", 4)
		t.eq({ s.kind, s.best, s.sides[1].user, s.sides[1].ghost }, { "friend", 1, 1, false } :: any)
		t.truthy(k.mine(host))
		k.till(e, guest, "done", 120)
		for _, x in guest.log do
			if x[1] == "open" then
				t.eq(x[2].teach.jail, nil)
			end
		end
		k.clean(e)
	end)
	t.test("ссылка: отказ или молчание — запись, ждать не дольше 10 секунд", function()
		for _, no in { true, false } do
			local e, host, guest = invited()
			local from = e.t
			wait(e, 3, function()
				return k.told(host, "offer", "challenge")
			end, "вызов")
			if no then
				k.act(host, "decline", 9)
			end
			t.eq(k.till(e, guest, "write", 16).sides[2].ghost, true)
			t.truthy(e.t - from < (if no then 7 else 16))
			t.eq(k.mine(host), nil)
			k.act(host, "accept", 9) -- опоздал
			t.eq(k.mine(host), nil)
			k.clean(e)
		end
	end)
	t.test("ссылка: друг занят — запись, потом «Теперь вживую»", function()
		local e, host, guest = invited(true)
		t.eq(k.till(e, guest, "write", 4).sides[2].ghost, true)
		t.eq(k.told(host, "offer", "challenge"), nil)
		k.till(e, guest, "done", 120)
		e:run(0.5)
		t.eq(k.told(guest, "offer", "live").user, 1)
		k.act(guest, "leave")
		k.act(host, "leave")
		k.act(guest, "challenge", 1)
		k.act(host, "accept", 9)
		t.eq(k.till(e, guest, "write", 4).sides[1].ghost, false)
		k.clean(e)
	end)

	t.test("вдвоём весь круг: дуэль с выходом посреди боя, общий раунд, турнир", function()
		local e = k.arena({ at = 100, fps = 10 })
		local cs = crowd(e, 2)
		local a, b = cs[1], cs[2]
		k.act(a, "challenge", 2)
		k.act(b, "accept", 1)
		k.till(e, a, "fight", 30)
		e:run(3)
		k.act(b, "leave")
		wait(e, 3, function()
			return k.mine(a) and k.mine(a).state == "done"
		end, "победа над вышедшим")
		t.truthy(k.told(a, "reward", "fight").win)
		k.act(a, "leave")
		t.eq({ a.me.busy, b.me.busy }, {})
		local v = play(e, cs, function()
			t.eq({ party(a).pairs[1].ka, party(a).pairs[1].kb }, {}) -- живые дерутся друг с другом
		end)
		t.eq(#v.fighters, 4)
		wait(e, 150, function()
			return k.yard(a).tour
		end, "турнир")
		local rule
		for _, r in Tours.rules do
			rule = if r.key == k.yard(a).tour.key then r else rule
		end
		for i, c in cs do
			c.say = function(_: any, _: number, n: number): string
				return rule.prompts[(i + n) % #rule.prompts + 1][1]
			end
			k.act(c, "join", "tour")
			t.eq(c.me.busy, "tour")
		end
		wait(e, 40, function()
			return k.mine(b) and k.mine(b).state == "fight"
		end, "бой турнира")
		e:leave(b)
		wait(e, 200, function()
			return k.told(a, "reward", "tour") or k.yard(a).tour == nil -- проиграл первый же бой: награды за место нет
		end, "конец турнира")
		e:run(12)
		t.eq(a.me.busy, nil)
		k.clean(e)
	end)
end
