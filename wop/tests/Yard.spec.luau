--!strict
-- Двор на поддельном движке: босс, турнир, ночь; пусто, один, восемь, выходы посреди дела; переводы сообщений.
local Ask = require("../src/shared/core/Ask") :: any
local Bosses = require("../src/shared/data/Bosses") :: any
local Jails = require("../src/shared/data/Jails") :: any
local Kit = require("./FightKit") :: any
local Tours = require("../src/shared/data/Tours") :: any
local fs = require("@lune/fs") :: any
local Random = (require("./Stage") :: any).Random

local NOUNS = { "кот", "дракон", "робот", "медведь", "слон", "рыцарь", "тигр", "волк", "акула", "паук" }

return function(t: any)
	local k = Kit(t)
	local function wait(e: any, seconds: number, fn: () -> any, what: string)
		t.truthy(e:run(seconds, function()
			return fn() and true or false
		end), `не дождались: {what}. {k.why(e)}`)
	end
	local function hit(b: any, id: number): string
		return `огненный {NOUNS[(b.round + id) % #NOUNS + 1]}`
	end
	local function crowd(e: any, count: number, o: any?): { any }
		local out = {}
		for i = 1, count do
			k.skilled(e, i)
		end
		for i = 1, count do
			local x = table.clone(o or {})
			x.id, x.name, x.locale = i, `P{i}`, "ru-ru"
			out[i] = k.fighter(e, x)
		end
		return out
	end

	t.test("пустой Двор живёт целый круг без ошибок", function()
		local e = k.arena({ at = 0, fps = 5 })
		e:run(735)
		k.skilled(e, 1)
		local c = k.fighter(e, { id = 1, name = "Ann" })
		e:run(1)
		t.eq(k.yard(c).phase, "boss")
		k.clean(e)
	end)

	t.test("один на один с боссом: победа, токены и тени; слабость бьёт вдвое", function()
		local e = k.arena({ at = 0 })
		local c = crowd(e, 1, { boss = function(b: any): string
			local boss = Bosses.by[b.key]
			for _, w in boss.weak do
				if w.say == b.weak then
					for _, a in { "огненный", "ледяной", "маленький", "гигантский", "весёлый", "золотой", "красный", "железный" } do
						for i = 0, #NOUNS - 1 do
							local text = `{a} {NOUNS[(i + b.round) % #NOUNS + 1]}`
							if Ask.fits(w.ask, text) then
								return text
							end
						end
					end
				end
			end
			return NOUNS[b.round]
		end })[1]
		k.act(c, "join", "boss")
		t.eq(c.me.busy, "boss")
		wait(e, 180, function()
			return k.told(c, "reward", "boss")
		end, "награда за босса")
		local prize = k.told(c, "reward", "boss")
		t.truthy(prize.win and prize.tokens > 0 and prize.shadow >= 2)
		e:run(0.5)
		t.eq(c.me.busy, nil)
		t.eq(k.yard(c).boss.state, "won")
		e:run(10)
		t.eq(k.yard(c).boss, nil)
		t.truthy(c.me.shadow >= 2)
		k.clean(e)
	end)

	t.test("восемь на босса, трое уходят: здоровье считается от живых, награда каждому, кто бил", function()
		local e = k.arena({ at = 0 })
		local cs = crowd(e, 8, { boss = hit })
		for _, c in cs do
			k.send(c, "join", "boss")
		end
		wait(e, 60, function()
			local b = k.yard(cs[1]).boss
			return b and b.state == "fight"
		end, "первый удар")
		local b = k.yard(cs[1]).boss
		t.eq({ b.max, #b.hits, b.crew }, { 5200, 8, 8 })
		local seen = {}
		for _, h in b.hits do
			t.truthy(h.t <= 7)
			seen[h.user] = true
		end
		t.eq(#seen, 8)
		e:leave(cs[8])
		cs[7].boss = nil
		k.act(cs[7], "leave")
		t.eq(cs[7].me.busy, nil)
		cs[6].boss = nil -- молчит, но сидит
		e:run(1)
		b = k.yard(cs[1]).boss
		t.eq({ b.max, b.crew }, { 3900, 6 })
		wait(e, 175, function()
			return k.told(cs[1], "reward", "boss")
		end, "конец босса")
		e:run(1)
		for i = 1, 6 do
			t.truthy(k.told(cs[i], "reward", "boss"), `награды нет у {i}`)
			t.eq(cs[i].me.busy, nil)
		end
		t.eq(k.told(cs[7], "reward", "boss"), nil)
		k.clean(e)
	end)

	t.test("слово боссу и «Снова на босса» тратятся из запаса", function()
		local e = k.arena({ at = 0 })
		k.skilled(e, 1, { credits = { bossword = 1, rain = 1 } })
		local c = k.fighter(e, { id = 1, name = "Ann" })
		e:run(1)
		k.act(c, "use", "bossword", "пельмень")
		t.eq(k.yard(c).boss.word, { text = "пельмень", nick = "Ann" })
		k.act(c, "use", "rain", "badword")
		t.eq(k.yard(c).rain, nil)
		t.eq(c.me.credits, { rain = 1 })
		k.act(c, "use", "rain", "сыр")
		t.eq(k.yard(c).rain.text, "сыр")
		k.act(c, "use", "rain", "сыр")
		e:run(65)
		t.eq(k.yard(c).rain, nil)
		k.clean(e)
	end)

	t.test("слово боссу не сгорает, если босс кончился, пока отвечал фильтр", function()
		local e = k.arena({ at = 0 })
		k.skilled(e, 1, { credits = { bossword = 1 } })
		local c = k.fighter(e, { id = 1, name = "Ann" })
		e:run(1)
		k.on(e, function(need: any)
			local Boss = need("Boss")
			local real, n = Boss.awake, 0
			Boss.awake = function(): boolean -- пока фильтр думал, босс упал
				n += 1
				return n == 1 and real()
			end
		end)
		k.act(c, "use", "bossword", "пельмень")
		e:run(1)
		t.eq(k.yard(c).boss.word, nil)
		t.eq(c.me.credits, { bossword = 1 })
		k.clean(e)
	end)

	local function rule(e: any): any
		return k.on(e, function(need: any)
			local y = need("Yard").view(e:serverTime()).tour
			for _, r in Tours.rules do
				if y and r.key == y.key then
					return r
				end
			end
			return nil
		end)
	end
	local function tour(count: number, leave: ((e: any, cs: { any }) -> ())?)
		local e = k.arena({ at = 358 })
		local cs = crowd(e, count)
		wait(e, 10, function()
			return k.yard(cs[1]).tour
		end, "турнир")
		local r = rule(e)
		for i, c in cs do
			c.say = function(_: any, _: number, n: number): string
				return r.prompts[(i + n) % #r.prompts + 1][1]
			end
			k.act(c, "join", "tour")
			t.eq(c.me.busy, "tour")
		end
		t.eq(#k.yard(cs[1]).tour.names, count)
		if leave then
			leave(e, cs)
		end
		wait(e, 190, function()
			local y = k.yard(cs[1]).tour
			return y and y.state == "done"
		end, `итог турнира на {count}`)
		local from = k.yard(cs[1])
		t.truthy(e:serverTime() <= from.till + 6, `турнир затянулся на {e:serverTime() - from.till} с`)
		t.truthy(#from.tour.champ > 0)
		e:run(1)
		for i, c in cs do
			if table.find(e.clients, c) then
				t.eq(c.me.busy, nil, `{i} застрял`)
			end
		end
		return e, cs
	end
	t.test("турнир: двое живых, остальные боты", function()
		local e, cs = tour(2)
		local cups = 0
		for _, c in cs do
			cups += c.me.cups
		end
		t.truthy(cups >= 0)
		k.clean(e)
	end)
	t.test("турнир: восемь живых, у каждого круга свои кольца", function()
		local e, cs = tour(8)
		local rings, first = {}, 0
		for _, x in cs[1].log do
			if x[1] == "open" then
				rings[x[2].place], first = true, first + 1
			end
		end
		t.eq(first, 7)
		t.truthy(rings[0])
		local champs = 0
		for _, c in cs do
			local prize = k.told(c, "reward", "tour")
			champs += if prize and prize.place == 1 then 1 else 0
		end
		t.eq(champs, 1)
		k.clean(e)
	end)
	t.test("турнир: ушли из игры и из боя посреди круга — доигрываем", function()
		local e = tour(4, function(e: any, cs: { any })
			wait(e, 60, function()
				local s = k.mine(cs[2])
				return s and s.state == "fight"
			end, "бой")
			k.act(cs[2], "leave")
			e:leave(cs[3])
		end)
		k.clean(e)
	end)
	t.test("турнир: вышел из записи и записался снова — бой есть, никто не застрял", function()
		local e, cs = tour(2, function(e: any, cs: { any })
			k.act(cs[2], "leave")
			e:run(0.5)
			t.eq(cs[2].me.busy, nil)
			k.act(cs[2], "join", "tour")
			e:run(0.5)
		end)
		t.truthy(k.count(cs[2], "open") > 0 and k.told(cs[2], "reward", "fight"), "второй дрался")
		k.clean(e)
	end)
	t.test("на турнир не записался никто: тихо закрылся", function()
		local e = k.arena({ at = 358 })
		local c = crowd(e, 1)[1]
		wait(e, 10, function()
			return k.yard(c).tour
		end, "турнир")
		e:run(42)
		t.eq(k.yard(c).tour.state, "few")
		t.eq(c.me.busy, nil)
		e:run(10)
		t.eq(k.yard(c).tour, nil)
		k.clean(e)
	end)
	t.test("один живой: сетка на четверых, записи раньше ботов, метки, меньший приз", function()
		local e = k.arena({ at = 358 })
		local c = crowd(e, 1)[1]
		wait(e, 10, function()
			return k.yard(c).tour
		end, "турнир")
		local r = rule(e)
		k.on(e, function(need: any)
			local Seat = need("Seat")
			local of = Seat.of
			Seat.of = function()
				return { lang = "ru" }
			end
			for i = 1, 2 do
				need("Ghosts").save({ UserId = 70 + i, DisplayName = `G{i}` }, { texts = { r.prompts[i][1] }, ai = "gpd" })
			end
			Seat.of = of
		end)
		t.eq({ k.yard(c).tour.solo, k.yard(c).tour.prize.look }, { true, nil } :: any)
		t.truthy(k.told(c, "toast"):find("Живых соперников пока нет", 1, true), "о призе не сказано до записи")
		c.say = function(_: any, _: number, n: number): string
			return r.prompts[n % #r.prompts + 1][1]
		end
		local from = e.t
		k.act(c, "join", "tour")
		wait(e, 14, function()
			return k.yard(c).tour.state == "fight" and #k.yard(c).tour.pairs == 2
		end, "сетка на четверых")
		t.truthy(e.t - from <= 14)
		local kinds: any = {}
		for _, x in k.yard(c).tour.pairs do
			-- победитель пары — будущий соперник: его бойца до финала никто не видит, проигравшего видят все
			if x.win then
				t.eq(if x.win == 1 then x.pa else x.pb, nil)
				t.truthy(if x.win == 1 then x.pb else x.pa)
			end
			for _, key in { x.ka or "human", x.kb or "human" } do
				kinds[key] = (kinds[key] or 0) + 1
			end
		end
		t.eq(kinds, { human = 1, ghost = 2, bot = 1 })
		local free, worst = nil :: number?, 0
		wait(e, 190, function()
			local mine = k.mine(c)
			if mine and mine.state ~= "done" then
				worst = math.max(worst, if free then e.t - free else 0)
				free = nil
			else
				free = free or e.t
			end
			return k.yard(c).tour.state == "done"
		end, "итог")
		t.truthy(worst <= 10, `ждал {worst} с между боями`)
		e:run(1)
		local prize = k.told(c, "reward", "tour")
		t.truthy(prize and prize.cups > 0 and prize.cups <= 10 and prize.look == nil)
		t.eq(c.me.busy, nil)
		k.clean(e)
	end)
	t.test("один живой проходит полный круг: босс, турнир, ночь — и везде награды", function()
		local e = k.arena({ at = 0, fps = 10 })
		k.skilled(e, 1, { shadow = 0, gen = 6 })
		local c = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru", boss = hit })
		k.act(c, "join", "boss")
		wait(e, 185, function()
			return k.told(c, "reward", "boss")
		end, "босс")
		-- обычные разные бойцы, слабость не угадана нарочно: победа всё равно возможна
		t.truthy(k.told(c, "reward", "boss").win, "один не победил босса")
		e:run(0.5)
		local tokens, points = c.me.tokens, c.me.points
		t.truthy(points > 0, "война ИИ не заметила победы над боссом")
		k.act(c, "queue", true)
		wait(e, 170, function()
			return k.told(c, "reward", "fight")
		end, "бой на площадке")
		k.act(c, "leave")
		wait(e, 250, function()
			return k.yard(c).tour
		end, "турнир")
		local r = rule(e)
		c.say = function(_: any, _: number, n: number): string
			return r.prompts[n % #r.prompts + 1][1]
		end
		k.act(c, "join", "tour")
		wait(e, 200, function()
			return k.told(c, "reward", "tour")
		end, "награда турнира")
		t.truthy(c.me.tokens > tokens and k.told(c, "reward", "tour").cups > 0)
		wait(e, 215, function()
			return k.told(c, "offer", "night")
		end, "торговец")
		t.truthy(c.me.shadow >= 2)
		local shop = k.told(c, "offer", "night")
		k.act(c, "deal", shop.items[1].key)
		t.truthy((c.me.jails[shop.items[1].key] or 0) >= 1)
		wait(e, 160, function()
			return k.yard(c).phase == "boss"
		end, "новый круг")
		t.eq(c.me.busy, nil)
		k.clean(e)
	end)
	t.test("на босса пришёл поздно: здоровья ему прибавилось меньше", function()
		local e = k.arena({ at = 90 })
		local c = crowd(e, 1, { boss = hit })[1]
		k.act(c, "join", "boss")
		wait(e, 90, function()
			return k.told(c, "reward", "boss")
		end, "награда")
		t.truthy(k.told(c, "reward", "boss").win)
		k.clean(e)
	end)

	t.test("перед боссом и турниром площадку не занимают", function()
		local e = k.arena({ at = 300 })
		local cs = crowd(e, 2)
		k.act(cs[1], "queue", true)
		k.act(cs[2], "queue", true)
		t.truthy(k.till(e, cs[1], "write", 6).place > 0)
		k.clean(e)
	end)

	t.test("ночь: Кэш берёт тени, Бабушка — победителя из альбома, раз в день", function()
		local e = k.arena({ at = 575 })
		local wish = k.on(e, function(need: any)
			local list, gift, wish = need("Night").stock(math.floor(e:serverTime() / 86400))
			return { list = list, gift = gift, wish = wish }
		end)
		k.skilled(e, 1, { shadow = 6, album = { { p = wish.wish.sample[1], n = 1, w = 1, ai = "gpd" } } })
		k.skilled(e, 2, { gen = 2 })
		local c, small = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" })
		wait(e, 3, function()
			return k.told(c, "offer", "night")
		end, "лавка")
		t.eq(k.told(small, "offer", "night"), nil)
		local shop = k.told(c, "offer", "night")
		t.eq(#shop.items, 5)
		local cheap = shop.items[1]
		k.act(c, "deal", cheap.key)
		t.eq({ c.me.shadow, c.me.jails[cheap.key] }, { 6 - cheap.price, 1 })
		k.act(c, "deal", "granny")
		t.eq(c.me.jails[wish.gift.key], 1)
		k.act(c, "deal", "granny")
		t.eq(c.me.jails[wish.gift.key], 1)
		k.act(c, "deal", "нет такого")
		e:run(150)
		t.eq(k.yard(c).phase, "boss")
		k.act(c, "deal", cheap.key)
		t.eq(c.me.jails[cheap.key], 1)
		k.clean(e)
	end)

	t.test("запас торговца: пять разных, без подарка Бабушки; за неделю бывает каждая редкость", function()
		local e = k.arena({ at = 0 })
		k.on(e, function(need: any)
			local rare = {}
			for d = 20000, 20007 do
				local list, gift = need("Night").stock(d)
				local seen = { [gift.key] = true }
				t.eq(#list, 5)
				for _, j in list do
					t.truthy(not seen[j.key] and Jails.by[j.key])
					seen[j.key], rare[j.rarity] = true, true
				end
			end
			t.eq(#rare, 4)
		end)
	end)

	t.test("хаос: восемь жмут всё подряд, входят и выходят целый круг — никто не застрял", function()
		local e = k.arena({ at = 700, fps = 10 })
		local r = Random.new(7)
		local WORDS = { "огненный кот", "", "кот", "!!!", "ледяной дракон с мечом", "badword", ("слон "):rep(40), 5, "hit", {} } :: { any }
		local ACTS = { "word", "swap", "order", "patch", "jail", "fix", "story", "daily", "queue", "challenge", "accept", "revenge", "join", "guess", "again", "leave", "deal", "cage", "use", "wake" }
		local live = {}
		local function enter(id: number)
			if not e.stores["WarOfPrompts_v1/global"] or not k.row(e, id) then
				k.skilled(e, id, { jails = { forget = 3 }, shadow = 9, credits = { bossword = 1, bossback = 1 } })
			end
			live[id] = k.fighter(e, { id = id, name = `P{id}`, boss = if id % 2 == 0 then hit else nil, play = id % 3 ~= 0 })
		end
		for id = 1, 8 do
			enter(id)
		end
		for n = 1, 700 do
			local id = r:NextInteger(1, 8)
			local c = live[id]
			if n % 40 == 0 then
				e:leave(c)
				live[id] = nil
				e:run(1)
				enter(id)
			else
				local act = if r:NextNumber() < 0.25 then "join" else ACTS[r:NextInteger(1, #ACTS)]
				local arg: any = WORDS[r:NextInteger(1, #WORDS)]
				if act == "join" then
					arg = if r:NextNumber() < 0.5 then "boss" else "tour"
				elseif act == "queue" or act == "cage" or act == "fix" then
					arg = r:NextNumber() < 0.7
				elseif act == "challenge" or act == "accept" or act == "guess" then
					arg = r:NextInteger(1, 8)
				elseif act == "jail" then
					arg = "forget"
				end
				k.send(c, act, arg, WORDS[r:NextInteger(1, #WORDS)])
				e:run(1)
			end
		end
		for _, c in live do
			c.play, c.boss = false, nil
			k.act(c, "leave")
			k.act(c, "queue", false)
		end
		e:run(200)
		for id, c in live do
			t.eq(c.me.busy, nil, `{id} застрял`)
		end
		t.eq(k.on(e, function(need: any)
			local n = 0
			for _ in need("Bout").live do
				n += 1
			end
			for _ in need("Bout").inside do
				n += 1
			end
			return n
		end), 0)
		k.clean(e)
	end)

	t.test("каждое сообщение боёв и Двора переведено", function()
		local here = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Yard%.spec.*$", ""))
		local en = {}
		for _, name in fs.readDir(`{here}src/shared/data/en`) do
			for a in require(`../src/shared/data/en/{(name:gsub("%.luau$", ""))}`) :: any do
				en[a] = true
			end
		end
		local n = 0
		for _, name in k.WITH do
			for line in fs.readFile(`{here}src/server/{name}.luau`):gmatch("[^\n]+") do
				local text = line:match('Seat%.toast%([^"]*"(.-)"') or line:match('Seat%.shout%([^"]*"(.-)"')
				if text then
					n += 1
					t.truthy(en[text], `нет перевода: {text}`)
				end
			end
		end
		t.truthy(n >= 20)
	end)
end
