--!strict
-- Нажал раньше — бойцы не ждут: с ботом развязка через полсекунды после нажатия, вдвоём — через полсекунды после второго. Передумать успеваешь всегда.
local Kit = require("./FightKit") :: any
local N = require("../src/shared/data/Numbers") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	-- на каждый такт стычки: plan(игрок, такт, сторона) → { { через сколько после открытия, приказ }, … }
	local function robot(e: any, c: any, plan: (b: any, i: number) -> { { any } })
		c.goes, c.sent, c.beats = {}, {}, {}
		Stage.Engine.Scheduler.spawn(c.world, function()
			local net = c.world:service("ReplicatedStorage").proxy.Net
			net.Match.OnClientEvent:Connect(function(kind: string, id: any, b: any, at: any, at2: any)
				local _, i = k.mine(c)
				if not i then
					return
				end
				c.side = i
				if kind == "beat" and b.kind == "clash" then
					c.beats[b.n] = { b = b, at = at }
					for _, x in plan(b, i) do
						Stage.Engine.Scheduler.spawn(c.world, function()
							Stage.Engine.Scheduler.sleep(c.world, coroutine.running(), at - e:serverTime() + b.open + x[1], false)
							coroutine.yield()
							c.sent[b.n] = { at = e:serverTime(), t = e.t, order = x[2] }
							net.Do:FireServer("order", x[2])
						end)
					end
				elseif kind == "go" then
					c.goes[b] = { inputs = at, at = at2, t = e.t }
				end
			end)
		end)
	end
	-- номера стычек, которые уже решились
	local function clashes(c: any): { number }
		local out = {}
		for n in c.beats do
			if c.goes[n] and c.beats[n].b.close > c.beats[n].b.open then
				table.insert(out, n)
			end
		end
		table.sort(out)
		return out
	end
	local function solo(more: any, plan: any): (any, any)
		local e = k.arena({ fps = 30 })
		k.skilled(e, 1, more)
		local c = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		c.play = false
		robot(e, c, plan)
		k.act(c, "story")
		k.till(e, c, "write", 6)
		k.act(c, "word", "огненный кот")
		k.till(e, c, "fight", 40)
		e:run(20)
		return e, c
	end

	t.test("с ботом: развязка через полсекунды после нажатия", function()
		local e, c = solo(nil, function(b, i)
			return { { 0.4, N.counter[b.tells[i].order or "hit"] } }
		end)
		local list = clashes(c)
		t.truthy(#list >= 3, `стычек {#list}`)
		for _, n in list do
			local wait = c.goes[n].at - c.sent[n].at
			t.truthy(wait > 0.4 and wait < 0.65, `стычка {n}: развязка через {wait} с`)
		end
		k.clean(e)
	end)

	t.test("молчит — окно до конца; нажал свой замах — ещё полсекунды можно потратить волю", function()
		for _, more in { { fights = 20 }, { fights = 3, rung = 2 } } do -- обычный бой и обучающий
			local e, c = solo(more, function(b, i)
				local tell = b.tells[i].order or "hit"
				if b.tells[i].will == 0 then
					return {}
				end
				return { { 0.2, tell }, { 0.6, N.counter[tell] } }
			end)
			local changed, full = 0, 0
			for _, n in clashes(c) do
				local b = c.beats[n]
				local tell = b.b.tells[c.side]
				if c.sent[n] then
					changed += 1
					t.eq(c.goes[n].inputs[c.side].order, N.counter[tell.order or "hit"])
				else
					full += 1
					t.truthy(c.goes[n].at >= b.at + b.b.close, `стычка {n}: окно оборвано`)
				end
			end
			t.truthy(changed >= 2, `передумал {changed} раз`)
			k.clean(e)
		end
	end)

	t.test("вдвоём: нажал один — ждём, второй об этом не знает; нажали оба — полсекунды", function()
		local e = k.arena({ fps = 30 })
		k.skilled(e, 1)
		k.skilled(e, 2)
		local a, b = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" }), k.fighter(e, { id = 2, name = "Bob" })
		a.play, b.play = false, false
		robot(e, a, function(x)
			return { { 0.2, if x.n % 2 == 0 then "hit" else "guard" } }
		end)
		robot(e, b, function(x)
			return if x.n % 2 == 0 then { { 1, "dodge" } } else {}
		end)
		k.act(a, "queue", true)
		k.act(b, "queue", true)
		k.till(e, a, "write", 6)
		k.act(a, "word", "огненный кот")
		k.act(b, "word", "ледяной дракон")
		k.till(e, a, "fight", 40)
		local from = #b.log
		e:run(20)
		local both, one = 0, 0
		for _, n in clashes(a) do
			local x, go = a.beats[n], a.goes[n].at
			if b.sent[n] then
				both += 1
				t.truthy(math.abs(go - math.min(b.sent[n].at + 0.55, x.at + x.b.close)) < 0.12, `оба: через {go - b.sent[n].at}`)
			else
				one += 1
				t.truthy(go >= x.at + x.b.close, "нажал один: окно оборвано")
			end
		end
		t.truthy(both >= 1 and one >= 1, `{both} {one}`)
		for n, x in a.sent do -- пока окно открыто, второму ничего не приходит
			local till = if b.goes[n] then b.goes[n].t else 0
			for i = from + 1, #b.log do
				t.truthy(not (b.log[i].t > x.t and b.log[i].t < till), `второму пришло {b.log[i][1]}`)
			end
		end
		k.clean(e)
	end)
end
