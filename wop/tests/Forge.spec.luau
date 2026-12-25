--!strict
-- Лепка на ринге и приёмы: письма wait, out, swap, hide на поддельном движке, стук по экрану, шестнадцать приёмов.
local Passport = require("../src/shared/core/Passport") :: any
local Ring = require("./Ring") :: any

local function box(x: number, y: number, z: number, w: number, h: number, d: number): any
	return { at = { x, y, z }, size = { w, h, d } }
end
local DOLL = { kind = "person", parts = { body = box(0, 0, 0, 1, 1.1, 0.6), head = box(0, 0.95, 0, 0.8, 0.8, 0.8), armL = box(-0.75, 0.1, 0, 0.35, 1, 0.35), armR = box(0.75, 0.1, 0, 0.35, 1, 0.35), legL = box(-0.28, -0.95, 0, 0.4, 0.8, 0.4), legR = box(0.28, -0.95, 0, 0.4, 0.8, 0.4) } }
local LOOK = { way = "brute", trick = "smash", size = "big", face = "rage", dream = "dA" }

local function born(o: any): any
	local r = Ring.new({ teach = false })
	local x = { a = "каменный великан из пещеры", b = "ниндзя", seed = 7, lookA = LOOK, lookB = { way = "ninja", trick = "shadow", size = "normal", face = "sly" }, stop = 1 }
	for k, v in o do
		x[k] = v
	end
	r.fight(x)
	return r
end
local function clean(t: any, r: any)
	t.eq(r.e.errors, {})
end

return function(t: any)
	t.test("пока лепят — коробка, слова летят внутрь, стук копит заряд и серверу не пишет; вышел за три секунды, заряд остался на первый удар", function()
		local r = born({})
		r.model("dA", DOLL)
		r = born({ wait2 = { { 9, true, nil } } })
		local add = function()
			r.model("dA", DOLL)
		end
		local T = r.client()
		local d, sent, out, back, seen, hid, taps, beat = nil, nil, 0, 0, false, true, 0, 0
		r.at(8.5, add)
		r.run(12.8, function(): boolean?
			d = T.Arena.mine()
			if not d then
				return nil
			end
			local w = T.Forge.of(d, 1)
			local a = d.A[1]
			if r.e.t > 4 and r.e.t < 8 then
				seen = seen or (w ~= nil and w.thrown >= 3 and w.sign ~= nil)
				hid = hid and a.hidden
				sent = sent or #r.sent
				if r.e.t - beat >= 0.2 then
					beat = r.e.t
					taps += if T.Forge.tap(d) then 1 else 0
				end
				t.eq(#r.sent, sent)
			elseif w and w.out and out == 0 then
				out = w.out - r.e:serverTime() + r.e.t
			elseif out > 0 and not w and back == 0 then
				back = r.e.t
				t.eq((d.fx.charge or {})[1], 1, `заряд пропал, ударов {taps}`)
			end
			return nil
		end)
		clean(t, r)
		t.truthy(seen, "коробки со словами нет")
		t.truthy(hid, "боец виден раньше времени")
		t.truthy(back > 0 and back - out <= 3, `выход занял {back - out}`)
		t.eq(d.A[1].f.dream, "dA")
		t.truthy(not d.A[1].hidden and not d.A[1].still)
		t.truthy(not T.Forge.tap(d), "стучать уже нечего")
	end)
	t.test("не слепилась — выходит в запасном теле, потом модель догоняет письмом swap; жалоба снимает её тут же", function()
		local r = born({ wait2 = { { 4, false, nil } } })
		local T = r.client()
		r.run(9)
		clean(t, r)
		local d = T.Arena.mine()
		t.eq(d.A[1].f.dream, nil)
		t.eq(d.A[1].f.way, "brute")
		t.truthy(not d.A[1].hidden and T.Forge.of(d, 1) == nil)
		r.model("dA", DOLL)
		r.tell("Match", "dream", r.id, 1, "swap", r.e:serverTime() + 0.3)
		r.run(1.2)
		clean(t, r)
		t.eq(d.A[1].f.dream, "dA")
		r.tell("Tell", "hide", "dA")
		r.run(0.5)
		clean(t, r)
		t.eq({ d.A[1].f.dream == nil, d.A[1].own.dream == nil }, { true, true })
		r.tell("Match", "dream", r.id, 1, "swap", r.e:serverTime() + 0.1)
		r.run(0.6)
		t.eq(d.A[1].f.dream, nil)
	end)
	t.test("двадцать замен и рождений подряд: старые куклы, заготовки, слова и копии деталей убраны", function()
		local r = born({})
		r.model("dA", DOLL)
		r.model("dB", DOLL)
		r.run(5)
		local T = r.client()
		local d = T.Arena.mine()
		local function count(): (number, number)
			local n = 0
			for _, p in d.folder:GetDescendants() do
				n += if p:IsA("BasePart") then 1 else 0
			end
			return n, T.Pool.used
		end
		local a = d.A[1]
		local function wear(key: string?)
			local own = table.clone(a.own)
			own.dream = key
			T.Actor.swap(a, own)
			r.run(0.3)
		end
		wear("dA")
		r.run(2)
		local parts = count()
		for i = 1, 20 do
			wear(if i % 3 == 0 then nil elseif i % 2 == 0 then "dA" else "dB")
		end
		wear("dA")
		r.run(2)
		t.eq(count(), parts, "замены копят детали")
		wear("dB")
		r.tell("Tell", "hide", "dB")
		r.run(0.5)
		wear("dB")
		r.run(1)
		local bare = count()
		wear(nil)
		r.run(1)
		t.eq(count(), bare, "после жалобы остались детали прежней куклы")
		clean(t, r)
	end)
	t.test("лепка убирает за собой заготовки, слова и летящие копии", function()
		local left: { [boolean]: number } = {}
		for _, forge in { false, true } do -- тот же бой с лепкой и без неё
			local r = born({ stay = true, stop = nil, lookA = LOOK, wait2 = if forge then { { 3, true, nil } } else nil })
			r.model("dA", DOLL)
			r.run(7.5)
			local d = r.client().Arena.mine()
			t.truthy(r.client().Forge.of(d, 1) == nil, "лепка не кончилась")
			local n = 0
			for _, p in d.folder:GetDescendants() do
				n += if p:IsA("BasePart") then 1 else 0
			end
			left[forge] = n
			t.eq(#r.client().Words.seen() > 14, false, "слова висят")
			clean(t, r)
		end
		t.eq(left[true], left[false])
	end)
	t.test("опоздал: письма о прошедшей лепке ставят бойца сразу", function()
		local r = born({})
		r.model("dA", DOLL)
		local now = r.e:serverTime()
		r.tell("Match", "dream", r.id, 1, "wait", now - 2)
		r.tell("Match", "dream", r.id, 1, "out", now - 6, true)
		r.run(1.5)
		clean(t, r)
		local d = r.client().Arena.mine()
		t.eq(d.A[1].f.dream, "dA")
		t.truthy(r.client().Forge.of(d, 1) == nil)
	end)
	t.test("бой закрыли посреди лепки: ничего не осталось", function()
		local r = born({ wait2 = { { 20, true, nil }, { 20, true, nil } } })
		r.run(6)
		r.tell("Match", "close", r.id)
		r.run(1)
		clean(t, r)
		t.truthy(r.client().Arena.mine() == nil)
	end)
	t.test("все приёмы: удар, дальний удар и защита отыгрываются и возвращают детали", function()
		local r = born({})
		r.run(5)
		local T = r.client()
		local d = T.Arena.mine()
		local P, D = T.Power, T.Duel
		local colors: { [string]: string } = {}
		for _, trick in Passport.POWERS do
			t.truthy(P.list[trick] or table.find(P.list, trick), trick)
			d.A[1].f.trick, d.A[1].own.trick = trick, trick
			t.truthy(P.shot(d, 1, function()
				return D.body(d, 2, 0.5)
			end, 0.3, 2), `{trick}: дальнего удара нет`)
			P.ward(d, 1, 0.6)
			P.hit(d, 1, 2, r.c.world.globals.Vector3.new(1, 0, 0), 1)
			colors[tostring(P.color(d, 1))] = trick
			r.run(0.5)
			t.eq(r.e.errors, {}, trick)
		end
		local n = 0
		for _ in colors do
			n += 1
		end
		t.truthy(n >= 12, `разных цветов {n}`)
	end)
	t.test("Свалка: модель догнала перед ходом — тело сменилось, место прежнее", function()
		local r = Ring.new({ teach = false })
		r.model("dA", DOLL)
		r.brawl({ words = { "огненный кот с мечом", "робот", "жаба в шляпе", "ледяной дракон", "борщ", "рыцарь", "акула", "пират с крюком" }, stop = 1 })
		r.run(6)
		clean(t, r)
		local T = r.client()
		local p = T.Arena.brawl
		local m, a = p.men[2], p.A[2]
		m.r.dream, m.r.way, m.r.trick, m.r.size, m.r.face = "dA", "brute", "smash", "big", "rage"
		r.tell("World", "brawl", "dream", p.id, 2, "swap", r.e:serverTime() + 0.3)
		r.run(1)
		clean(t, r)
		t.eq(a.f.dream, "dA")
		r.tell("Tell", "hide", "dA")
		r.run(0.4)
		clean(t, r)
		t.eq(a.f.dream, nil)
	end)
end
