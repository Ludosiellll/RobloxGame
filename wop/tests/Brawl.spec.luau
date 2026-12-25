--!strict
-- Свалка, правила: команды, длина боя, общий удар, лежащие полезны, один сильный боец бой не решает.
local B = require("../src/shared/data/Brawls") :: any
local Brawl = require("../src/shared/core/Brawl") :: any
local N = require("../src/shared/data/Numbers") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Shot = require("../src/shared/core/Shot") :: any
local Themes = require("../src/shared/data/Themes") :: any

return function(t: any)
	local WORDS = { "огненный кот", "ледяной дракон", "быстрый робот", "злой медведь", "сильный слон", "железный рыцарь", "сонный диван", "банан в плаще", "акула с пушкой", "тапок" }
	local ORDERS = { "hit", "guard", "dodge" }
	local function man(team: number, seat: number, prompt: string, more: any?): any
		local x: any = { team = team, seat = seat, nick = `{team}{seat}`, f = Recipe.build(Recipe.new(prompt)), living = false, skill = 0.35 }
		for k, v in more or {} do
			x[k] = v
		end
		return x
	end
	-- a и b — сколько бойцов в командах; more(i) → поля бойца; play(F, turn) → нажатия
	local function fight(seed: number, a: number, b: number, more: ((number) -> any)?, play: ((any, any) -> any)?, see: ((any, any, any) -> ())?): any
		local list = {}
		for i = 1, a + b do
			list[i] = man(if i <= a then 1 else 2, if i <= a then i else i - a, WORDS[(seed * 7 + i * 3) % #WORDS + 1], if more then more(i) else nil)
		end
		local F = Brawl.new(seed, list)
		while true do
			local turn = Brawl.turn(F)
			if not turn then
				return F
			end
			local r = Brawl.go(F, if play then play(F, turn) else {})
			if see then
				see(F, turn, r)
			end
		end
	end
	local function rate(count: number, more: any, play: any, a: number?, b: number?): number
		local n = 0
		for seed = 1, count do
			n += if fight(seed * 101, a or 4, b or 4, more, play).win == 1 then 1 else 0
		end
		return n / count
	end

	t.test("команды: по ИИ, если людей двух ИИ хватает, иначе поровну; записи добирают места", function()
		local function who(ai: string, living: boolean, power: number?): any
			return { ai = ai, living = living, power = power or 1 }
		end
		local list = { who("claw", true), who("gpd", true), who("claw", true), who("gpd", true), who("grok", true) }
		local ais = Brawl.ais(list, 8)
		t.eq(ais, { "claw", "gpd" })
		local team = Brawl.teams(list, 8, ais)
		t.eq({ team[1], team[2], team[3], team[4] }, { 1, 2, 1, 2 })
		-- добираем записями: люди остаются на местах, запись того же ИИ идёт к своим
		for i, k in team do
			list[i].team = k
		end
		for _, ai in { "gpd", "gem", "gem" } do
			table.insert(list, who(ai, false))
		end
		local full = Brawl.teams(list, 8, ais)
		for i = 1, 5 do
			t.eq(full[i], team[i])
		end
		t.eq(full[6], 2)
		-- одному ИИ не хватает людей — поровну, и опытные врозь
		list = { who("claw", true, 50), who("claw", true, 40), who("claw", true, 2), who("gpd", true, 1) }
		t.eq(Brawl.ais(list, 8), nil)
		team = Brawl.teams(list, 8)
		t.truthy(team[1] ~= team[2] and team[3] ~= team[4])
		-- пятеро одного ИИ в четыре места не влезут
		list = {}
		for i = 1, 8 do
			list[i] = who(if i <= 5 then "claw" else "gpd", true)
		end
		t.eq(Brawl.ais(list, 8), nil)
		for n = 2, 8 do
			for living = 1, n do
				list = {}
				for i = 1, n do
					list[i] = who(({ "claw", "gpd", "gem" })[(i * n + living) % 3 + 1], i <= living, i)
				end
				local by = Brawl.ais(list, n)
				local size, people = { 0, 0 }, { 0, 0 }
				for i, k in Brawl.teams(list, n, by) do
					size[k] += 1
					people[k] += if i <= living then 1 else 0
				end
				t.truthy(size[1] + size[2] == n and math.abs(size[1] - size[2]) <= 1, `{n} бойцов: {size[1]} на {size[2]}`)
				t.truthy(by or math.abs(people[1] - people[2]) <= 1, `{living} живых: {people[1]} на {people[2]}`)
			end
		end
	end)

	t.test("от двух до восьми бойцов: 30–38 секунд, номера и здоровье верны, упавшие кидают вещи", function()
		for a = 1, 4 do
			for b = math.max(1, a - 1), a do
				for seed = 1, 40 do
					local hp: any, down: any = {}, {}
					local F = fight(seed, a, b, nil, nil, function(F: any, turn: any, r: any)
						for i, m in F.men do
							hp[i] = hp[i] or m.max
							t.eq(down[i] ~= nil, turn.tell[i] == nil)
							t.truthy(F.men[turn.foe[i]].team ~= m.team and not down[turn.foe[i]], "цель — стоящий враг")
						end
						local last = 0
						for _, e in r.ev do
							t.truthy(e.t >= last and e.t < B.time.dur - B.time.close + 0.15, `{e.k} в {e.t}`)
							last = e.t
							if e.k == "hurt" then
								hp[e.who] = math.floor((hp[e.who] - e.v.d) * 10 + 0.5) / 10
							elseif e.k == "heal" then
								hp[e.who] = math.floor((hp[e.who] + e.v.d) * 10 + 0.5) / 10
							elseif e.k == "ko" then
								t.eq({ hp[e.who], down[e.who] }, { 0, nil } :: any)
								down[e.who] = turn.n
							elseif e.k == "toss" then
								t.truthy(down[e.who] and down[e.who] < turn.n and Shot.look(e.v.thing), e.v.thing)
							end
						end
						t.eq(r.hp, hp)
					end)
					local long = F.n * B.time.dur
					t.truthy(long >= 30 and long <= 40, `{a} на {b}: {long} с`)
					local left = Brawl.left(F)
					t.eq(F.by, if left[1] == 0 or left[2] == 0 then "ko" else "time")
					t.truthy(left[F.win] > 0)
					local best = Brawl.best(F)
					t.truthy(best and #best.ru > 0 and #best.en > 0 and not best.ru:find("{") and best.n <= F.n)
				end
			end
		end
	end)

	t.test("одно зерно — один бой", function()
		local function trace(): any
			local out = {}
			fight(77, 4, 4, nil, nil, function(_, _, r)
				table.insert(out, r)
			end)
			return out
		end
		t.eq(trace(), trace())
	end)

	t.test("рисунок боя: падают по очереди с 3–5-го хода, упавшие успевают кинуть, лидер меняется, конец до лимита", function()
		local RUNS = 500
		for _, living in { 1, 3, 8 } do -- один живой с ботами, трое, полный сервер
			local s = { early = 0, fell = 0, twice = 0, swap = 0, ko = 0, crowd = 0, first = 0, call = 0, press = 0 }
			for run = 1, RUNS do
				local seed = run * 7919
				local function rnd(): number
					seed = (seed * 1103515245 + 12345) % 2147483648
					return (seed // 65536) % 1000 / 1000
				end
				local prompts = Themes.list[run % #Themes.list + 1].prompts
				local list = {}
				for i = 1, 8 do
					list[i] = man((i - 1) % 2 + 1, (i + 1) // 2, prompts[(i + run) % #prompts + 1][(i + run) % 2 + 1], { living = i <= living, skill = 0.2 + rnd() * 0.3 })
				end
				local F = Brawl.new(run * 101, list)
				local toss: any, down: any, ahead, swapped, opened = {}, {}, 0, false, 0
				while true do
					local turn = Brawl.turn(F)
					if not turn then
						break
					end
					local want: any = {}
					for i = 1, living do
						local x = rnd()
						want[i] = if x < 0.5 and not F.men[i].down then N.counter[turn.tell[turn.foe[i]]] elseif x < 0.92 then ORDERS[math.floor(rnd() * 3) + 1] else nil
					end
					local r, falls = Brawl.go(F, want), {}
					for _, e in r.ev do
						if e.k == "toss" then
							toss[e.who] = (toss[e.who] or 0) + 1
						elseif e.k == "ko" then
							down[e.who] = true
							table.insert(falls, e.who)
						end
					end
					s.crowd += if #falls > 2 then 1 else 0
					if #falls > 0 and opened == 0 then
						opened = turn.n
						for _, i in falls do
							s.first += if i <= living then 1 / #falls else 0
						end
					end
					local d = math.sign(r.left[1] - r.left[2])
					swapped = swapped or d * ahead < 0
					ahead = if d ~= 0 then d else ahead
					if want[1] then
						s.press += 1
						s.call += if r.team[1].order == want[1] then 1 else 0
					end
				end
				s.early += if opened >= 3 and opened <= 5 then 1 else 0
				s.swap += if swapped then 1 else 0
				s.ko += if F.by == "ko" then 1 else 0
				for i in down do
					s.fell += 1
					s.twice += if (toss[i] or 0) >= 2 then 1 else 0
				end
			end
			local text = string.format(
				"живых %d: первый на 3–5-м %.0f %%, дважды кинули %.0f %%, лидер сменился %.0f %%, нокаутом %.0f %%, по трое падали %.0f %%, живой первым %.0f %%, приказ игрока общий %.0f %%",
				living, s.early / RUNS * 100, s.twice / s.fell * 100, s.swap / RUNS * 100, s.ko / RUNS * 100, s.crowd / RUNS * 100, s.first / RUNS * 100, s.call / s.press * 100
			)
			t.truthy(s.early / RUNS > 0.85 and s.twice / s.fell >= 0.5 and s.crowd / RUNS < 0.2, text)
			t.truthy(s.swap / RUNS > 0.28 and s.ko / RUNS > 0.8, text)
			t.truthy(living == 8 or s.first / RUNS <= living / 8 + 0.02, text)
			t.truthy(living > 1 or s.call / s.press > 0.75, text)
		end
	end)

	t.test("команды равны; неравные числом тоже", function()
		local even = rate(600, nil, nil)
		t.truthy(even > 0.43 and even < 0.57, `4 на 4: {even}`)
		for a = 2, 4 do
			local k = rate(400, nil, nil, a, a - 1)
			t.truthy(k > 0.33 and k < 0.67, `{a} на {a - 1}: {k}`)
		end
	end)

	t.test("сильный промпт не решает, меткий помогает, новичок не обуза, за молчуна играет слабый бот", function()
		-- восемь людей: половину ходов отвечают на замах, иногда молчат; первый — особенный
		local function table_(power: number, first: ((any, any, () -> number) -> string?)?): number
			local r = 7
			local function rnd(): number
				r = (r * 1103515245 + 12345) % 2147483648
				return (r // 65536) % 1000 / 1000
			end
			return rate(800, function(i: number): any
				return { living = true, power = if i == 1 then power else 1 }
			end, function(F: any, turn: any): any
				local out: any = {}
				for i = 1, 8 do
					local x = rnd()
					local usual = if x < 0.5 then N.counter[turn.tell[turn.foe[i]]] elseif x < 0.9 then ORDERS[math.floor(rnd() * 3) + 1] else nil
					if i == 1 and first then
						usual = first(F, turn, rnd)
					end
					out[i] = usual
				end
				return out
			end)
		end
		local usual, strong = table_(1), table_(1.3)
		local sharp = table_(1, function(_, turn)
			return N.counter[turn.tell[turn.foe[1]]]
		end)
		local novice = table_(0.86, function(_, _, rnd)
			return ORDERS[math.floor(rnd() * 3) + 1]
		end)
		local quiet = table_(0.86, function()
			return nil
		end)
		local text = string.format("побед: обычный %.0f, сильный промпт %.0f, меткий %.0f, слабый наугад %.0f, молчун %.0f", usual * 100, strong * 100, sharp * 100, novice * 100, quiet * 100)
		t.truthy(strong - usual < 0.12 and strong < 0.62, text)
		t.truthy(sharp > usual and sharp < 0.8, text)
		t.truthy(novice > 0.4 and quiet < usual, text)
	end)

	t.test("общий удар: больше половины команды, поровну — нет; договорившиеся побеждают", function()
		t.eq({ Brawl.major({ "hit", "hit", "guard", "dodge" }) }, { "hit", 2 } :: any)
		t.eq((Brawl.major({ "hit", "hit", "guard", "guard" })), nil)
		local all = function(): any
			return { living = true }
		end
		local seen = 0
		fight(5, 4, 4, all, function()
			return { "hit", "hit", "hit", "guard", "hit", "hit", "guard", "guard" }
		end, function(_, _, r: any)
			t.eq(r.team[1], { order = "hit", n = 3, of = 4 })
			t.eq({ r.team[2].order, r.team[2].n }, { nil, 2 } :: any)
			for _, e in r.ev do
				seen += if e.k == "team" then 1 else 0
				t.truthy(e.k ~= "team" or e.v.team == 1)
			end
		end)
		t.truthy(seen >= 8)
		local r = 0
		local win = rate(400, all, function(_, turn: any): any -- сговор против случайных нажатий
			local out: any = {}
			for i = 1, 8 do
				r = (r * 1103515245 + 12345) % 2147483648
				out[i] = ORDERS[(if i <= 4 then turn.n else r // 65536) % 3 + 1]
			end
			return out
		end)
		t.truthy(win > 0.6 and win < 0.97, `сговор {win}`)
	end)

	t.test("лежащий: бросок ранит, помощь лечит, подножка ослабляет; молчит — вполсилы", function()
		for _, o in { "hit", "guard", "dodge", "" } do
			local F = Brawl.new(9, { man(1, 1, "кот", { living = true }), man(1, 2, "пёс"), man(2, 1, "дракон"), man(2, 2, "робот") })
			F.men[1].hp, F.men[1].down = 0, true
			F.men[2].hp, F.men[3].hp, F.men[4].hp = 60, 30, 30 -- доли здоровья команд равны: прибавки проигрывающим нет
			Brawl.turn(F)
			local r = Brawl.go(F, if o == "" then {} else { o })
			local got: any = {}
			for _, e in r.ev do
				if e.k == "toss" then
					got.toss = e.v
				elseif e.v.by == 1 then
					got[e.k] = e.v
				end
			end
			t.eq(got.toss.order, if o == "" then "hit" else o)
			if o == "guard" then
				t.eq({ got.toss.ally, got.heal.d }, { 2, B.heal })
			elseif o == "dodge" then
				t.eq(F.men[got.toss.foe].slip, B.slip)
			else
				t.eq(got.hurt.d, if o == "" then B.toss * B.lazy else B.toss)
			end
		end
	end)

	t.test("любой промпт темы годится", function()
		for n, theme in Themes.list do
			local list = {}
			for k = 1, 8 do
				list[k] = man(if k <= 4 then 1 else 2, (k - 1) % 4 + 1, theme.prompts[(k - 1) % 4 + 1][if k <= 4 then 1 else 2])
			end
			local F = Brawl.new(n, list)
			while Brawl.turn(F) do
				Brawl.go(F, {})
			end
		end
	end)
end
