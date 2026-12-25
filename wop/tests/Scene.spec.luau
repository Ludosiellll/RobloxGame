--!strict
-- Наборы арены: стоят на все условия, на телефоне не больше 40 деталей, ничто не заслоняет бойцов, после боя пусто.
local Conds = require("../src/shared/data/Conds") :: any
local process = require("@lune/process") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

-- отрезок от камеры до бойца проходит сквозь деталь
local function blocks(p: any, eye: any, at: any): boolean
	local from = p.CFrame:PointToObjectSpace(eye)
	local ray = p.CFrame:PointToObjectSpace(at) - from
	local near, far = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local o, v, half = from[axis], ray[axis], p.Size[axis] / 2
		if math.abs(v) < 1e-6 then
			if math.abs(o) > half then
				return false
			end
		else
			local k, m = (-half - o) / v, (half - o) / v
			near, far = math.max(near, math.min(k, m)), math.min(far, math.max(k, m))
		end
	end
	return near < far
end

return function(t: any)
	t.test("24 условия: набор собрался, деталей в меру, смена и уход чистые", function()
		local r = Ring.new({ fps = 20 })
		local T = r.client()
		local most = ""
		local peak = 0
		for i, c in Conds.list do
			local s = { id = 900, place = i % 4 + 1, kind = "duel", cond = c.key, state = "write", till = 0, round = 1, score = { 0, 0 }, guess = { 0, 0 }, max = 1, best = 1, sides = { { user = 1, ai = "gpd", nick = "Саша" }, { user = 2, ai = "deep", nick = "Мира" } } }
			T.State.stages[900] = s
			r.run(1.2)
			t.truthy(T.Scene.key:find("^" .. c.key), c.key)
			local n = T.Scene.count()
			most ..= `{c.key} {n} `
			peak = math.max(peak, n)
			t.eq(T.Scene.missing(), "", c.key)
		end
		if process.env.SHOW then
			print(most)
		end
		t.truthy(peak <= 40, most)
		T.State.stages[900] = nil
		r.run(1.5)
		t.eq(T.Scene.count(), 0)
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("набор не встаёт между камерой и бойцами, на площадке тоже", function()
		for _, x in { { 844, 390 }, { 390, 844 } } do
			for i, key in { "swamp", "jungle", "kitchen", "ice", "space", "castle", "junkyard", "disco" } do
				local r = Ring.new({ w = x[1], h = x[2], fps = 20 })
				local T = r.client()
				r.fight({ a = "великан", b = "кот", place = if i > 5 then 0 else i % 4 + 1, seed = i, cond = key })
				local bad, n, seen = {}, 0, 0
				r.run(26, function()
					local d = T.Arena.mine()
					n += 1
					if not d or n % 5 ~= 0 then
						return false
					end
					local eye = r.c.world.workspace.proxy.CurrentCamera.CFrame.Position
					for _, p in T.Scene.parts() do
						seen += 1
						for k, a in d.A do
							if not a.gone and not a.hidden and a.vanish == 0 and blocks(p, eye, T.Duel.body(d, k, 0.6)) then
								bad[p.Name .. ` {p.Position}`] = true
							end
						end
					end
					return d.phase == "over"
				end)
				local list = {}
				for name in bad do
					table.insert(list, name)
				end
				t.truthy(seen > 100, key)
				t.eq(table.concat(list, "; "), "", `{x[1]} {key}`)
				t.eq(Stage.errors(r.e), "", key)
			end
		end
	end)
	t.test("болото: бойцы вязнут, змее легче, колёсам хуже; бой кончился — всё снято", function()
		local r = Ring.new({ fps = 20 })
		local T = r.client()
		r.fight({ a = "змея", b = "мотоцикл", cond = "swamp" })
		r.run(8)
		local d = T.Arena.mine()
		t.truthy(d.A[1].sink < 0 and d.A[2].sink < d.A[1].sink - 0.1, `{d.A[1].sink} {d.A[2].sink}`)
		r.run(60, function()
			return r.over
		end)
		r.run(8)
		T.State.stages[1] = nil
		T.State.screen = "base"
		r.run(2)
		t.eq(T.Scene.count(), 0)
		t.eq(Stage.errors(r.e), "")
	end)
end
