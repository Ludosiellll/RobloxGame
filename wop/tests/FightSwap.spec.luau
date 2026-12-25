--!strict
-- Передумать за волю: нажал свой замах — две другие кнопки живы до развязки, одно нажатие меняет приказ, один раз. На поддельном сервере и на настоящем.
local LookKit = require("./LookKit") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any
local ALL = { "hit", "guard", "dodge" }

local function others(own: string): { string }
	local out = {}
	for _, o in ALL do
		if o ~= own then
			table.insert(out, o)
		end
	end
	return out
end
local function sent(r: any): string
	local out = {}
	for _, x in r.sent do
		if x[1] == "order" then
			table.insert(out, x[2])
		end
	end
	return table.concat(out, " ")
end

return function(t: any)
	-- бой до первого окна
	local function start(x: any?): (any, any, any)
		local r = Ring.new()
		local T = r.client()
		T.State.me.fights = 40
		local o: any = { a = "робот", b = "пират", seed = 9, live = true, wait = 0.5 }
		for key, v in x or {} do
			o[key] = v
		end
		r.fight(o)
		t.truthy(r.run(15, function()
			return T.Orders.open()
		end))
		r.run(0.3)
		return r, T, T.Arena.mine()
	end
	local function faded(r: any, o: string): number
		for _, x in r.button("order-" .. o).proxy:GetDescendants() do
			if x:IsA("TextLabel") then
				return x.TextTransparency
			end
		end
		return 1
	end
	t.test("сначала свой замах, потом воля: приказ сменился один раз, случайное двойное нажатие не меняет", function()
		local r, T, d = start()
		local own = d.F.tell[1]
		local o = others(own)
		local will = d.F.who[1].will
		T.Orders.press(d, own)
		T.Orders.press(d, o[1]) -- тот же миг: палец дрогнул
		r.run(0.1)
		T.Orders.press(d, o[1])
		t.eq(sent(r), own)
		t.eq(d.order, own)
		t.truthy(T.Orders.live() and faded(r, o[1]) < 0.3 and faded(r, o[2]) < 0.3, "другие кнопки погасли")
		r.run(0.15)
		r.press("order-" .. o[2])
		r.run(0.1)
		t.eq(sent(r), own .. " " .. o[2])
		t.eq(d.order, o[2])
		t.truthy(not T.Orders.live() and faded(r, own) > 0.5 and faded(r, o[1]) > 0.5 and faded(r, o[2]) == 0, "выбор закрыт")
		r.run(0.2)
		T.Orders.press(d, own) -- назад нельзя
		T.Orders.press(d, o[1])
		r.run(0.1)
		t.eq(sent(r), own .. " " .. o[2])
		t.truthy(r.run(3, function()
			return d.phase == "act"
		end), "развязки нет")
		t.eq(d.F.who[1].will, will - 1)
		t.eq(d.F.past[1][1].order, o[2])
		r.run(3)
		t.truthy(math.abs(d.hud[1].will - d.F.who[1].will) < 0.01, "точки воли")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("сначала воля: ни свой замах, ни третья кнопка приказ не меняют", function()
		local r, T, d = start()
		local own = d.F.tell[1]
		local o = others(own)
		T.Orders.press(d, o[1])
		t.eq(T.Orders.live(), false)
		r.run(0.25)
		T.Orders.press(d, own)
		T.Orders.press(d, o[2])
		T.Arena.order(own)
		r.run(0.1)
		t.eq(sent(r), o[1])
		t.truthy(r.run(3, function()
			return d.phase == "act"
		end))
		t.eq(d.F.past[1][1].order, o[1])
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("смены нет: воля кончилась или открыты не все кнопки", function()
		for _, teach in { false, { hit = true, guard = true, glitch = true } } :: { any } do
			local r, T, d = start({ teach = teach or nil })
			local own = d.F.tell[1]
			if teach then
				own = if own == "dodge" then "hit" else own
				d.F.tell[1] = own
			else
				d.F.who[1].will = 0
			end
			T.Orders.press(d, own)
			t.eq(T.Orders.live(), false)
			r.run(0.3)
			for _, o in others(own) do
				T.Orders.press(d, o)
			end
			r.run(0.1)
			t.eq(sent(r), own)
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("вдвоём: кнопки живы, пока второй думает; ему до развязки ничего не пришло", function()
		local r, T, d = start({ wait = 3 }) -- развязки долго нет, как с живым соперником
		local own = d.F.tell[1]
		T.Orders.press(d, own)
		r.run(1.2)
		t.truthy(T.Orders.live(), "кнопки погасли раньше развязки")
		r.press("order-" .. others(own)[1])
		r.run(0.1)
		t.eq(sent(r), own .. " " .. others(own)[1])
		-- у зрителя того же боя приказ виден только после развязки
		local w = Ring.new()
		w.fight({ a = "робот", b = "пират", seed = 9, watch = true })
		w.run(9)
		local q = w.client().Arena.focus()
		t.truthy(q and q.order == nil and w.client().Orders.live() == false)
	end)
	t.test("настоящий сервер: оба порядка нажатий, решает последнее принятое", function()
		local L = LookKit(t)
		L.w, L.h = 844, 390
		local e = L.game()
		local c = L.join(e, 1, { fights = 20, rung = 3, gen = 3 }, "ru-ru")
		L.press(e, c, "story")
		local S, Arena, Orders = L.need(c, "State"), L.need(c, "Arena"), c.world:require(c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client.Fight.Orders, nil)
		local plan: any, swaps, first = nil, 0, 0
		e:run(75, function(): boolean
			local field, send = Stage.button(c, "prompt"), Stage.button(c, "send")
			if S.screen == "write" and field and send and send.proxy.AbsolutePosition.Y + send.proxy.AbsoluteSize.Y <= L.h then -- поле уже приехало
				pcall(function() -- после отправки кнопка спрятана, а экран ещё тот же
					c:type(field, "злой борщ")
					c:click(send)
				end)
			end
			local d = Arena.mine()
			if not d then
				return false
			end
			if plan and d.F.past[plan.clash] then
				t.eq(d.F.past[plan.clash][d.mine].order, plan.want, `стычка {plan.clash}`)
				if plan.swap then
					swaps += 1
				else
					first += 1
				end
				plan = nil
			end
			if not plan and Orders.open() and d.F.who[d.mine].will > 0 and Stage.button(c, "order-dodge") then
				local own = d.F.tell[d.mine]
				local o = others(own)
				plan = { clash = d.F.clash, swap = d.F.clash % 2 == 1, t = e.t }
				plan.want, plan.next = o[1], if plan.swap then o[1] else own
				Orders.press(d, if plan.swap then own else o[1])
			elseif plan and plan.next and e.t - plan.t > 0.25 and d.phase == "choose" then
				Orders.press(d, plan.next)
				plan.next = nil
			end
			return swaps >= 2 and first >= 1
		end)
		t.truthy(swaps >= 2 and first >= 1, `сменил {swaps}, сразу за волю {first}`)
		t.eq(Stage.errors(e), "")
	end)
end
