--!strict
-- Поля правил на экране: лента прошлых стычек, редкий приём, причина дописки, быстрая развязка против бота, свой плакат.
local Hand = require("./Hand") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any
local COUNTER: any = { hit = "guard", guard = "dodge", dodge = "hit" }

local function rect(x: any): (number, number, number, number)
	local a, s = x.proxy.AbsolutePosition, x.proxy.AbsoluteSize
	return a.X, a.Y, a.X + s.X, a.Y + s.Y
end
local function over(a: any, b: any): boolean
	local x0, y0, x1, y1 = rect(a)
	local u0, v0, u1, v1 = rect(b)
	return x0 < u1 and u0 < x1 and y0 < v1 and v0 < y1
end
local function named(r: any, name: string): { any }
	return r.c:find(function(x: any)
		return x.name == name and x.proxy.Visible ~= false
	end)
end

return function(t: any)
	t.test("лента соперника: растёт до трёх, не лежит на ценниках, кнопках и строке; без привычки её нет", function()
		for _, lie in { 1, false } :: { any } do
			local r = Ring.new()
			local T = r.client()
			T.State.me.fights = 40
			r.fight({ a = "робот", b = "пират", seed = 5, lie = lie or nil })
			local most, bad, lied = 0, nil :: string?, false
			r.run(110, function()
				local d = T.Arena.mine()
				local tape = named(r, "Tape")[1]
				if tape then
					local rows = named(r, "Row")
					most = math.max(most, #rows)
					t.eq(#rows, math.min(3, #d.F.past))
					for _, name in { "Cost", "Caption", "order-hit", "order-guard", "order-dodge", "Intent" } do
						for _, x in named(r, name) do
							if (name ~= "Caption" or x.proxy.Visible) and over(tape, x) then
								bad = name
							end
						end
					end
					for _, x in d.F.past do
						lied = lied or x[2].tell ~= nil and x[2].tell ~= x[2].order
					end
				end
				return r.over
			end)
			t.eq(bad, nil)
			t.eq(most, if lie then 3 else 0)
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("редкий приём: назван, бьёт после развязки, полосы сходятся с правилами", function()
		local r = Ring.new()
		local T = r.client()
		T.State.me.fights = 40
		r.fight({ a = "злой огненный рыцарь", b = "робот", seed = 4, plan = function(_: number, kind: string, who: number, F: any): any
			if kind ~= "clash" then
				return nil
			end
			return { order = if who == 2 then F.tell[2] else COUNTER[F.tell[2]] }
		end })
		local name, seen, came = nil :: string?, false, 0
		T.Arena.on(function(_: any, k: string, _: number, v: any)
			came += if k == "hurt" and v.special then 1 else 0
		end)
		r.run(110, function()
			local d = T.Arena.mine()
			if d then
				name = name or d.F.who[1].f.special.name
				local s = T.Shout.text()
				seen = seen or s ~= nil and s:lower():sub(3) == T.Shout.line(name):lower():sub(3)
				if T.Orders.open() then
					for i = 1, 2 do
						t.truthy(math.abs(d.hud[i].hp - d.F.who[i].hp) < 0.6, `полоса {i}: {d.hud[i].hp} и {d.F.who[i].hp}`)
					end
				end
			end
			return r.over
		end)
		t.truthy(came > 0, "приёма не было")
		t.truthy(seen, "имя не показано: " .. tostring(name))
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("дописка: причина короткой строкой после слова", function()
		local r = Ring.new()
		local T = r.client()
		T.State.me.fights = 40
		r.fight({ a = "огненный робот с тапком", b = "ледяной дракон", seed = 3, plan = function(_: number, kind: string, who: number): any
			return if kind == "patch" and who == 1 then { patch = "щит" } else nil
		end })
		local why, seen, raw = nil :: string?, false, nil :: string?
		T.Arena.on(function(_: any, k: string, who: number, v: any)
			if k == "patch" and who == 1 then
				why = v.why.ru
			end
		end)
		r.run(110, function()
			local d = T.Arena.mine()
			if d then
				seen = seen or why ~= nil and T.Caption.text() == why
				raw = raw or (T.Shout.text() or ""):match("^%a+!?$")
			end
			return r.over
		end)
		t.truthy(why, "дописки не было")
		t.eq(raw, nil, "ключ карточки бота вместо русского слова")
		t.truthy(seen, "причина не показана: " .. tostring(why))
	end)
	t.test("развязка через полсекунды после нажатия: каждый ход показан, ничего не застряло", function()
		local r = Ring.new()
		local T = r.client()
		T.State.me.fights = 40
		r.fight({ a = "робот", b = "пират", seed = 9, live = true, wait = 0.5 })
		local pressed, clash, acts, last = 0, 0, 0, ""
		local names = { "hit", "guard", "dodge" }
		local ok = r.run(110, function()
			local d = T.Arena.mine()
			if d then
				if d.phase ~= last then
					last = d.phase
					acts += if last == "act" then 1 else 0
				end
				if T.Orders.open() and d.beat and d.n ~= clash then
					clash = d.n
					pressed += 1
					for i = 1, 2 do
						t.truthy(math.abs(d.hud[i].hp - d.F.who[i].hp) < 0.6, `ход {d.n}, полоса {i}: {d.hud[i].hp} и {d.F.who[i].hp}`)
						t.truthy(not d.A[i].path or d.t > d.busy - 0.1, "сценка ещё идёт")
					end
					T.Orders.press(d, names[pressed % 3 + 1])
				end
			end
			return r.over
		end)
		t.truthy(ok and pressed >= 4 and acts >= pressed, `{pressed} нажатий, {acts} показов`)
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("свой плакат: слово целиком и крупно, у другой стороны промпт", function()
		for _, w in { "ЦСКА", "непобедимый суперпомидор", "электросамокатчик", "ледяной дракон", "кот" } do
			local r = Ring.new({ crowd = true })
			local T = r.client()
			r.fight({ a = "робот", b = "пират", seed = 5, poster = w, stay = true })
			r.run(4)
			local found, other = nil :: any, false
			for _, p in T.Pool.folder:GetChildren() do
				local gui = p:FindFirstChildOfClass("SurfaceGui")
				local label = if gui then gui:FindFirstChildOfClass("TextLabel") else nil
				if label then
					found = if label.Text == w then label else found
					other = other or label.Text == "пират"
				end
			end
			t.truthy(found and other, w)
			t.truthy(found.TextScaled == false and found.TextSize >= 20, `{w}: {found.TextSize}`)
			local wide = found.Parent.Parent.Size.X * 45 * 0.9
			for part in w:gmatch("%S+") do
				t.truthy(Hand.wide(found, part) <= wide, "слово рвётся: " .. part)
			end
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("две приметы: у обычного обмана и в час привычки значок и движение тела разные", function()
		local got: any = { one = {}, two = {} }
		for _, seed in { 5, 8, 11, 14 } do
			local r = Ring.new()
			local T = r.client()
			T.State.me.fights = 40
			r.fight({ a = "робот", b = "пират", seed = seed, lie = 1 })
			local turns, sign, kind, n = 0, 0, nil :: string?, 0
			r.run(110, function()
				local d = T.Arena.mine()
				local box = named(r, "Cue")[1]
				if d and box and d.n ~= n then
					n, turns, sign = d.n, 0, 0
					kind = box.proxy:GetAttribute("kind")
					t.eq(kind, T.Tell.kind(d.F, 2))
				end
				if kind and d and box then
					local s = math.sign(math.floor(d.A[2].over * 10 + 0.5))
					if s ~= 0 and s ~= sign then
						turns, sign = turns + 1, s
					end
				elseif kind then
					table.insert(got[kind], turns)
					kind = nil
				end
				return r.over
			end)
			t.eq(Stage.errors(r.e), "")
		end
		t.truthy(#got.one > 0 and #got.two > 0, `обычных {#got.one}, в час привычки {#got.two}`)
		t.truthy(math.max(table.unpack(got.one)) <= 1, "обычная — одно движение: " .. table.concat(got.one, " "))
		t.truthy(math.min(table.unpack(got.two)) >= 3, "вторая качается дважды: " .. table.concat(got.two, " "))
	end)
end
