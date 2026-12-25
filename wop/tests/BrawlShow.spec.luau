--!strict
-- Показ Свалки: расстановка и отбор крупных ударов (чистые функции), потом весь бой на поддельном движке письмами настоящего core/Brawl.
local Brawl = require("../src/shared/core/Brawl") :: any
local Plan = require("../src/client/Fight/BrawlPlan") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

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
		t.truthy(most < 450, `деталей {most}`)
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
end
