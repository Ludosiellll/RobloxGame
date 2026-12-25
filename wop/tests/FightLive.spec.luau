--!strict
-- Живой экран боя: крупная надпись одна, в окне выбора бойцы не стоят, ничья — своя шутка.
local Moves = require("../src/client/Fight/Moves") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

local function phase(r: any, want: string, sec: number): boolean
	return r.run(sec, function()
		local d = r.client().Arena.mine()
		return d ~= nil and d.phase == want
	end)
end
-- крупные надписи на экране: имя приёма, строка внизу, легенда, слово дописки
local function loud(r: any): { string }
	local out = {}
	for _, x in r.c:find(function(x: any)
		return x.name == "Shout" or x.name == "Caption" or x.name == "Legend"
	end) do
		local p = x.proxy
		if p:IsA("TextLabel") and p.Visible then
			table.insert(out, `{x.name}: {p.Text}`)
		elseif p:IsA("Frame") and x.name == "Legend" then
			table.insert(out, "Legend")
		end
	end
	return out
end

return function(t: any)
	t.test("крупная надпись одна: имя приёма, дописки обоих, строка внизу и легенда не стоят вместе", function()
		for _, seed in { 3, 11 } do
			local r = Ring.new()
			r.client().State.me.fights = 30
			r.fight({ a = "огненный робот с тапком", b = "ледяной дракон", seed = seed, plan = function(_: number, kind: string, who: number): any
				return if kind == "patch" then { patch = if who == 1 then "огромный молот" else "faster" } else nil
			end })
			local T = r.client()
			local bad, seen, tops = nil :: string?, {}, 0
			r.run(150, function()
				local d = T.Arena.mine()
				if not d then
					return r.over
				end
				local list = loud(r)
				for _, x in list do
					seen[(x:match("^%a+"))] = true
				end
				if #list > 1 and not bad then
					bad = `{table.concat(list, " | ")} на {math.floor(d.t * 10) / 10} с, {d.phase}`
				end
				-- имя приёма стоит под плашкой, значок замаха при нём не открыт
				if T.Shout.text() then
					tops += 1
					local badge = #r.c:find(function(x: any)
						return x.name == "Intent" or x.name == "Cue" or x.name == "News"
					end)
					if badge > 0 and not bad then
						bad = `имя «{T.Shout.text()}» поверх таблички`
					end
				end
				return r.over
			end)
			t.eq(bad, nil, `бой {seed}`)
			t.truthy(seen.Shout and seen.Caption and tops > 0)
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("окно выбора: оба двигаются всё время, враг замахивается телом, кнопки не сдвинулись", function()
		local r = Ring.new()
		r.client().State.me.fights = 30
		r.fight({ a = "робот", b = "деревянный пират", seed = 3 })
		t.truthy(phase(r, "choose", 14))
		r.run(0.35)
		local d = r.client().Arena.mine()
		local was, moved, still, longest = { d.A[1].x, d.A[2].x }, { 0, 0 }, { 0, 0 }, 0
		local bend, spot, shift, gap = 0, r.button("order-hit").proxy.AbsolutePosition, 0, math.huge
		r.run(5, function()
			local b = r.button("order-hit")
			if d.phase ~= "choose" or not b then
				return true
			end
			for i, a in d.A do
				local step = math.abs(a.x - was[i]) + math.abs(a.bend) * 0.2 + math.abs(a.roll) * 0.2 + a.hop
				moved[i] += math.abs(a.x - was[i]) + math.abs(a.roll) * 0.02 + a.hop * 0.05
				still[i] = if step < 0.004 then still[i] + 1 / 30 else 0
				longest = math.max(longest, still[i])
				was[i] = a.x
			end
			bend = math.max(bend, math.abs(d.A[2].bend), math.abs(d.A[2].roll))
			gap = math.min(gap, math.abs(d.A[1].x - d.A[2].x) - d.A[1].r - d.A[2].r)
			shift = math.max(shift, (b.proxy.AbsolutePosition - spot).Magnitude)
			return nil
		end)
		t.truthy(moved[1] > 0.6 and moved[2] > 0.4, `прошли {moved[1]} и {moved[2]}`)
		t.truthy(longest < 0.6, `стоял {longest} с`)
		t.truthy(bend > 0.1, `наклон врага {bend}`)
		t.truthy(gap > 0.1, `между телами {gap}`)
		t.eq(shift, 0)
		local bent = 9
		r.run(3, function() -- до следующего окна
			bent = math.min(bent, math.abs(d.A[1].bend) + math.abs(d.A[2].bend))
		end)
		t.truthy(bent < 0.05, "после выбора корпус прямой")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("ничья: пять разных сценок, каждая играется, названа и бойцы расходятся", function()
		local names = {}
		local function body(x: number): any
			return { x = x, z = 0, r = 0.8, h = 3, kind = "melee", far = false }
		end
		for _, o in { "hit", "dodge", "guard" } do
			for pick = 1, Moves.count(0, { o, o }, { body(-2.6), body(2.6) }) do
				names[Moves.plan(0, { o, o }, { body(-2.6), body(2.6) }, pick).name] = true
			end
		end
		for _, k in { "heads", "lock", "whiff", "tangle", "corridor" } do
			t.truthy(names[k], k)
		end
		local r = Ring.new()
		local T = r.client()
		T.State.me.fights = 30
		r.fight({ a = "робот", b = "пират", seed = 5, plan = function(n: number, kind: string): any
			return if kind == "clash" then { order = if n % 2 == 0 then "hit" else "dodge" } else nil
		end })
		local played, said, line = {}, {}, nil
		r.run(120, function()
			local d = T.Arena.mine()
			if d then
				if d.fx.name then
					played[d.fx.name] = true
				end
				line = T.Caption.text()
				if line and line:sub(1, 3) == "Об" then
					said[line] = true
				end
				if line and line:find("Оба ", 1, true) then
					said[line] = true
				end
				for _, a in d.A do
					t.truthy(math.abs(a.x) <= Moves.X + 0.01 and a.x == a.x)
				end
			end
			return r.over
		end)
		local n, m = 0, 0
		for _ in played do
			n += 1
		end
		for _ in said do
			m += 1
		end
		t.truthy(n >= 4, `сценок {n}`)
		t.truthy(m >= 3, `подписей {m}`)
		t.eq(Stage.errors(r.e), "")
	end)
end
