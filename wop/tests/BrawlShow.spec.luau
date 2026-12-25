--!strict
-- Показ Свалки: расстановка и отбор крупных ударов (чистые функции), потом весь бой на поддельном движке письмами настоящего core/Brawl.
local Brawl = require("../src/shared/core/Brawl") :: any
local Brawls = require("../src/shared/data/Brawls") :: any
local Lite = require("../src/client/Fight/Lite") :: any
local Plan = require("../src/client/Fight/BrawlPlan") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any
local V3 = (require("@lune/roblox") :: any).Vector3

local WORDS = { "огненный кот с мечом", "робот", "жаба в шляпе", "ледяной дракон", "борщ", "рыцарь", "акула", "пират с крюком" }

-- события всех ходов нескольких боёв
local function turns(seeds: number): { any }
	local out = {}
	for seed = 1, seeds do
		local list = {}
		for i, w in WORDS do
			list[i] = { team = if i <= 4 then 1 else 2, seat = (i - 1) % 4 + 1, nick = "Мира", f = Recipe.build(Recipe.new(w, { ai = "gpd", nick = "Мира", user = i, seed = seed * 10 + i })), living = i == 1, skill = 0.35 }
		end
		local F = Brawl.new(seed, list)
		while not F.win do
			Brawl.turn(F)
			table.insert(out, Brawl.go(F, { "hit" }).ev)
		end
	end
	return out
end

local function names(r: any): { [string]: number }
	local out: { [string]: number } = {}
	for _, x in r.c:find(function(q: any)
		return q.name:sub(1, 6) == "order-"
	end) do
		out[x.name] = (out[x.name] or 0) + 1
	end
	return out
end

local function text(r: any, what: string): boolean
	return #r.c:find(function(q: any)
		return q.desc.isa.TextLabel and q.proxy.Text == what
	end) > 0
end

-- где боец в кадре: низ, верх, левый и правый край, от -1 до 1
local function seen(r: any, a: any, p: any): (number, number, number, number)
	local cam = r.c.world.workspace.proxy.CurrentCamera
	local size = cam.ViewportSize
	local function at(x: number, y: number): any
		local q = cam.CFrame:PointToObjectSpace(p.cf:PointToWorldSpace(V3.new(a.x + x, a.y + y, a.z) * p.u))
		local ty = math.tan(math.rad(cam.FieldOfView) / 2)
		return { X = q.X / (-q.Z * ty * size.X / size.Y), Y = q.Y / (-q.Z * ty) }
	end
	return at(0, 0).Y, at(0, a.h).Y, at(-a.r, a.h / 2).X, at(a.r, a.h / 2).X
end
local function count(r: any): number
	local n = 0
	for _, q in r.c.world.workspace.proxy:GetDescendants() do
		n += if q:IsA("BasePart") and q.Position.Y > -100 then 1 else 0
	end
	return n
end
local ODD = { "крошечный муравей", "огромный великан", "дракон", "лягушка на велосипеде", "кит", "тостер", "змея", "маленький кот в шляпе" }

return function(t: any)
	t.test("крупных ударов в любые 0,35 с не больше трёх, упавшие среди них", function()
		local most, falls, big = 0, 0, 0
		for _, ev in turns(20) do
			local set = Plan.big(ev, 1)
			for e in set do
				local n = 0
				for q in set do
					n += if q.t >= e.t and q.t < e.t + Plan.WINDOW then 1 else 0
				end
				most = math.max(most, n)
			end
			for _, e in ev do
				if e.k == "hurt" and e.v.hp <= 0 then
					falls += 1
					big += if set[e] then 1 else 0
				end
			end
		end
		t.eq(most, Plan.BIG)
		t.truthy(big >= falls * 0.9, `{big} из {falls}`)
	end)
	t.test("расстановка: пара сходится, третий сбоку, все внутри канатов и друг на друге не стоят", function()
		local men, home, up, far = {}, {}, {}, {}
		for i = 1, 8 do
			local team, seat = if i <= 4 then 1 else 2, (i - 1) % 4 + 1
			men[i], up[i], far[i] = { team = team, seat = seat, front = 1 }, true, false
			home[i] = Plan.home(seat, 4, team == 1)
		end
		local spot = Plan.meet(men, home, { 5, 6, 5, 8, 1, 2, 3, 4 }, up, far)
		t.truthy(math.abs(spot[1].x - spot[5].x) < 2.6 and spot[1].x < spot[5].x, "пара рядом")
		for i, a in spot do
			t.truthy(math.abs(a.x) < Plan.X and math.abs(a.z) < Plan.Z, "за канатами " .. i)
			for j, b in spot do
				t.truthy(i == j or (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 > 0.7, `{i} и {j} в одной точке`)
			end
		end
	end)
	t.test("толпой на одного: первый спереди, второй за спиной, третий и четвёртый с боков", function()
		for victim = 5, 8 do
			local men, home, foe = {}, {}, {}
			for i = 1, 8 do
				local team, seat = if i <= 4 then 1 else 2, (i - 1) % 4 + 1
				men[i], home[i], foe[i] = { team = team, seat = seat, front = 1 }, Plan.home(seat, 4, team == 1), if i <= 4 then victim else 1
			end
			for some = 2, 4 do
				local up = {}
				for i in men do
					up[i] = i <= some or i == victim
				end
				local spot = Plan.meet(men, home, foe, up, table.create(8, false))
				local at, left, right = spot[victim], 0, 0
				for i = 1, some do
					left += if spot[i].x < at.x then 1 else 0
					right += if spot[i].x > at.x then 1 else 0
					t.truthy((spot[i].x - at.x) ^ 2 + (spot[i].z - at.z) ^ 2 < 9, `{i} далеко от {victim}`)
					for j = i + 1, some do
						t.truthy((spot[i].x - spot[j].x) ^ 2 + (spot[i].z - spot[j].z) ^ 2 > 0.7, `{i} и {j} в одной точке`)
					end
				end
				t.eq(left, math.ceil(some / 2))
				t.eq(right, some // 2)
			end
		end
	end)
	t.test("бой целиком: экран, кнопки, упавшие за канатами, итог, повтор, прежний экран", function()
		local r = Ring.new({ crowd = true })
		local T = r.client()
		r.run(2)
		r.brawl({ words = WORDS, mine = 2, seed = 3, want = function(n: number)
			return ({ "hit", "guard", "dodge" })[n % 3 + 1]
		end })
		local asked, laid, moment, views, most, tick = 0, 0, false, 0, 0, 0
		local ok = r.run(60, function(): boolean?
			local p = T.Brawl.now()
			if p then
				t.eq(T.State.screen, "fight")
				if T.Brawl.open() then
					asked += 1
				end
				for i, m in p.men do
					local a = p.A[i]
					if m.down and not a.path then
						laid += if math.abs(a.x) > Plan.X then 1 else 0
					end
				end
				views += if p.view then 1 else 0
				moment = moment or p.replaying
				tick += 1
				if tick % 8 == 0 then
					local n = 0
					for _, q in r.c.world.workspace.proxy:GetDescendants() do
						n += if q:IsA("BasePart") and q.Position.Y > -100 then 1 else 0
					end
					most = math.max(most, n)
				end
			end
			return r.closed and T.Brawl.now() == nil
		end)
		t.eq(Stage.errors(r.e), "")
		t.truthy(ok and asked > 100 and laid > 0 and views > 0, `{asked} {laid} {views}`)
		t.truthy(most <= 300, `деталей {most}`)
		t.truthy(moment, "повтора не было")
		t.eq(T.State.screen, "base")
		t.eq(next(names(r)), nil)
		r.run(1)
		t.eq(T.Camera.busy, false)
		t.eq(#r.c.world.workspace.proxy:GetChildren() > 0 and r.c.world.workspace.proxy:FindFirstChild("Brawl"), nil)
	end)
	t.test("выход игрока: экран и кнопки сразу прежние, бой идёт дальше, второе письмо экран не отбирает", function()
		local r = Ring.new()
		local T = r.client()
		r.brawl({ words = WORDS, screen = "page" })
		r.run(5.2)
		t.truthy(T.Brawl.open(), "кнопок нет")
		T.State.screen = "base" -- так делает Main на каждое письмо сервера: страницу за это время закрыли
		r.run(0.2)
		t.eq(T.State.screen, "fight")
		r.press("leave")
		r.run(0.1)
		t.eq(r.sent[#r.sent] and r.sent[#r.sent][1], "leave")
		t.eq(T.State.screen, "base")
		t.eq(next(names(r)), nil)
		r.run(4) -- busy ещё «party»: сервер ответил не сразу
		t.eq(T.State.screen, "base")
		t.truthy(T.Brawl.now() ~= nil, "бой пропал")
		t.eq(T.Camera.busy, false)
		r.run(50, function()
			return r.closed
		end)
		r.run(0.3)
		t.eq(T.State.screen, "base")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("сервер замолчал посреди боя: экран отпущен", function()
		local r = Ring.new()
		local T = r.client()
		r.brawl({ words = WORDS })
		r.run(6)
		table.clear(r.todo)
		r.run(18)
		t.eq(T.State.screen, "base")
		t.eq(T.Brawl.now(), nil)
	end)
	t.test("лежащему кнопки другие, приказ уходит, голоса видны", function()
		local r = Ring.new()
		local T = r.client()
		local m = r.brawl({ words = WORDS, late = 2 })
		r.run(4.4)
		t.eq(T.Brawl.now(), nil)
		r.B.men[1].down, r.B.men[1].hp = true, 0
		r.run(10, function()
			return T.Brawl.open()
		end)
		t.truthy(m.f[1].down and T.Brawl.now().men[1].down, "не лежит")
		t.truthy(text(r, "Кинь"), "кнопка не сменилась")
		r.press("order-guard")
		r.run(0.3)
		t.eq(r.got("order"), "guard")
		t.truthy(text(r, "1/3"), "голосов не видно")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("чужая Свалка: экран не трогаем", function()
		local r = Ring.new()
		local T = r.client()
		r.brawl({ words = WORDS, watch = true, stop = 2 })
		r.run(20, function()
			t.eq(T.State.screen, "base")
			return r.closed
		end)
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("телефон, выбор приказа 4 на 4: каждый не ниже четверти экрана и весь в кадре, свой с крупным именем", function()
		for k, words in { WORDS, ODD } do
			for _, mine in { 1, 4, 6 } do
				local r = Ring.new({ w = 844, h = 390, touch = true })
				local T = r.client()
				r.brawl({ words = words, mine = mine, seed = k })
				r.run(6)
				local p = T.Brawl.now()
				t.truthy(T.Brawl.open(), "кнопок нет")
				for i, a in p.A do
					local low, top, left, right = seen(r, a, p)
					local who = `{words[i]} (свой {mine})`
					t.truthy((top - low) / 2 >= 0.25, `{who}: {math.floor((top - low) * 50)}% высоты`)
					t.truthy(top < 1 and low > -0.62 and left > -1 and right < 1, `{who}: вне кадра {low} {top} {left} {right}`)
				end
				local names, own = 0, 0
				for _, x in r.c:find(function(q: any)
					return q.desc.isa.TextLabel and (q.name == "Nick" or q.parent and q.parent.name == "Mine")
				end) do
					if x.name == "Nick" then
						names = math.max(names, x.proxy.TextSize)
					else
						own = math.max(own, x.proxy.TextSize)
					end
				end
				t.truthy(names > 0 and own >= names * 1.5, `имена {names} и {own}`)
				t.truthy(p.men[mine].disc and p.men[mine].own, "круга под своим нет")
				t.eq(Stage.errors(r.e), "")
			end
		end
	end)
	t.test("телефон: за весь бой не больше 300 деталей со зрителями и брызгами", function()
		for k, words in { WORDS, ODD, WORDS } do
			local r = Ring.new({ w = 844, h = 390, touch = true, crowd = true })
			local T = r.client()
			r.run(2)
			r.brawl({ words = words, mine = k, seed = k * 4, want = function()
				return "hit"
			end })
			local most, tick = 0, 0
			r.run(60, function(): boolean
				tick += 1
				if tick % 3 == 0 and T.Brawl.now() then
					most = math.max(most, count(r))
				end
				return r.closed
			end)
			t.truthy(most > 150 and most <= 300, `бой {k}: деталей {most}`)
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("лучший момент: на ринге только герой и тот, кого он достал, оба в кадре, удар замедлен, потом все на местах", function()
		local kinds: { [string]: boolean } = {}
		for seed = 1, 7 do
			local r = Ring.new({ w = 844, h = 390, touch = true })
			local T = r.client()
			r.brawl({ words = WORDS, mine = seed, seed = seed * 3, want = function(n: number)
				return if seed % 2 == 0 then nil else ({ "hit", "guard", "dodge" })[n % 3 + 1]
			end })
			local frames, slow, both, extra = 0, 1, 0, 0
			r.run(60, function(): boolean
				local p = T.Brawl.now()
				if p and p.replaying then
					local m = r.over.moment
					kinds[m.key] = true
					frames += 1
					slow = math.min(slow, p.rate)
					for i, a in p.A do
						local on = a.P.parts[1].Position.Y > -100 -- где тело на самом деле, а не что решено
						extra += if on and i ~= m.i and i ~= m.foe then 1 else 0
					end
					local n = 0
					for _, i in { m.i, m.foe or m.i } do
						local low, top, left, right = seen(r, p.A[i], p)
						n += if low > -1 and top < 1 and left > -1 and right < 1 then 1 else 0
					end
					both += if n == 2 then 1 else 0
				elseif p and frames > 0 then
					for _, a in p.A do
						extra += if a.hidden then 1 else 0
					end
				end
				return r.closed
			end)
			t.truthy(frames > 45, `бой {seed}: повтора нет, кадров {frames}`)
			t.eq(extra, 0)
			t.truthy(slow < 0.3, `бой {seed}: не замедлен {slow}`)
			t.truthy(both > frames * 0.55, `бой {seed}: оба в кадре {both} из {frames}`)
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("подписи момента: имя не склоняется, стоит после двоеточия и последним", function()
		for key, m in Brawls.moments do
			local at = m.ru:find("{foe}", 1, true)
			t.truthy(not at or m.ru:sub(at - 2) == ": {foe}", key)
			t.truthy((at ~= nil) == (m.en:find("{foe}", 1, true) ~= nil), key)
		end
	end)
	t.test("боец попроще: рот один, глаза и крупное на месте, пары уходят вместе", function()
		local function piece(part: string, k: number, tag: string?): any
			return { part = part, size = V3.one * k, tag = tag }
		end
		local list = { piece("body", 2), piece("eye", 0.1, "eye"), piece("eye", 0.1, "eye"), piece("mouth_a", 0.3, "mouth:a"), piece("mouth_b", 0.3, "mouth:b"), piece("low", 0.9), piece("low", 0.9), piece("arm_l", 0.5), piece("arm", 0.5), piece("hat", 1.5, "gear"), piece("pin", 0.1, "gear") }
		local keep = Lite.keep(list, 7, "b")
		t.eq(keep, { true, true, true, false, true, false, false, true, true, true, false })
		keep = Lite.keep(list, 6, "b")
		t.eq({ keep[8], keep[9], keep[10] }, { false, false, true })
	end)
end
