--!strict
-- Экран турнира: запись, сетка на четверых и восьмерых, финал, плашка на базе. Сначала вид по готовым данным, потом настоящий сервер.
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local Tours = require("../src/shared/data/Tours") :: any
local Engine = Stage.Engine
local EPOCH = 1766479680 -- начало круга

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local real = Engine.serverTime
	local NICKS = { "P1", "Дядя Витя Лишняя Деталь", "Kira_plays", "SleepyFox", "maxxx", "Кассир Свободная Касса", "bober", "Ann" }
	local AI = { "claw", "gpd", "gem", "deep", "grok", "gpd", "claw", "gem" }
	local KIND: { [number]: string } = { [2] = "bot", [3] = "ghost", [6] = "bot", [7] = "ghost" }
	-- письмо Двора; wins[круг] = победители пар, list — кто сидит в этом круге
	local function pairs_(list: { number }, wins: { number }): ({ any }, { number })
		local out, up = {}, {}
		for i = 1, #list, 2 do
			local a, b, w = list[i], list[i + 1], wins[(i + 1) // 2]
			local last = #list == 2
			table.insert(out, {
				a = NICKS[a], b = NICKS[b], ka = KIND[a], kb = KIND[b], aa = AI[a], ab = AI[b], win = if w == 0 then nil else w,
				pa = if w ~= 0 and (last or w == 2) then "злой борщ" else nil, pb = if w ~= 0 and (last or w == 1) then "огненная пицца" else nil,
			})
			table.insert(up, if w == 2 then b else a)
		end
		return out, up
	end
	local function screen(lang: string?): (any, any, any, (any) -> ())
		Engine.serverTime = real
		local e = L.game()
		local c = L.join(e, 1, nil, lang)
		local S, Cup, Hud = L.need(c, "State"), L.need(c, "Cup"), L.need(c, "Hud")
		local function tell(more: any)
			local tour = { rule = Tours.rules[1].name, key = "food", text = Tours.rules[1].text, state = "sign", till = S.now() + 31, round = 0, pairs = {}, need = 1, names = {}, cup = false, solo = false, prize = { cups = 25, shadow = 2 } } :: any
			for key, v in more do
				tour[key] = v
			end
			S.yard = { phase = "tour", till = S.now() + 180, cup = S.now() + 90000, tour = if more.none then nil else tour }
			Cup.see(S.yard.tour)
			Hud.draw(true)
			e:run(0.7)
		end
		return e, c, Hud, tell
	end
	local function count(c: any, name: string): number
		return #c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local function texts(c: any, text: string): number
		return #c:find(function(d: any): boolean
			return d.desc.isa.TextLabel and d.proxy.Text == text
		end)
	end
	local function look(e: any, c: any, where: string)
		for _, d in c:find(function(d: any): boolean
			return d.name == "Seat" or d.name == "Mine"
		end) do
			local y, h = d.proxy.AbsolutePosition.Y, d.proxy.AbsoluteSize.Y
			t.truthy(y >= 0 and y + h <= c.world.viewport.Y + 1, `{where}: место за краем: {y} + {h}`)
		end
		L.readable(c, where)
		L.inside(c, where)
		local n, what = L.numbers(c)
		t.truthy(n <= 4, `{where}: чисел {n}: {what}`) -- цифры в именах тоже попадают
		t.eq(Stage.errors(e), "")
	end

	for _, lang in { "ru-ru", "en-us" } do
		t.test(`запись: условие крупно, приз, время, одна кнопка: {lang}`, function()
			local e, c, Hud, tell = screen(lang)
			for i = 1, #Tours.rules do
				local r = Tours.rules[i]
				tell({ rule = r.name, key = r.key, text = r.text, solo = i % 2 == 0, prize = if i % 2 == 0 then { cups = 10, shadow = 1 } else { cups = 75, shadow = 5, look = "cup" }, cup = i % 2 == 1 })
				Hud.open("tour")
				e:run(0.8)
				look(e, c, "запись " .. r.key)
				local rule = c:find(function(d: any): boolean
					return d.name == "Rule"
				end)[1]
				t.truthy(rule and rule.proxy.TextSize >= 28, "условие крупно")
				t.eq(count(c, "tour-join"), 1)
				local time = c:find(function(d: any): boolean
					return d.name == "Time"
				end)[1].proxy
				for _, d in c:find(function(d: any): boolean
					return d.name == "Alone" or d.name == "About"
				end) do
					t.truthy(d.proxy.AbsolutePosition.Y + d.proxy.AbsoluteSize.Y <= time.AbsolutePosition.Y + 2, "слова не лежат на часах")
				end
				t.eq(count(c, "Alone"), if i % 2 == 0 then 1 else 0, "про меньший приз")
				t.truthy(Stage.button(c, "tour-join").proxy.Size.Y.Offset >= 60)
				Hud.back()
			end
		end)
		t.test(`сетка на восемь: все места, метки, свой путь: {lang}`, function()
			local e, c, Hud, tell = screen(lang)
			tell({ state = "sign" })
			local one, up = pairs_({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 0, 0, 0, 0 })
			tell({ state = "fight", round = 1, pairs = one })
			Hud.open("tour")
			e:run(1)
			look(e, c, "первый круг")
			t.eq({ count(c, "Seat"), count(c, "Mine") }, { 7, 1 })
			t.eq({ texts(c, if lang == "ru-ru" then "бот" else "bot"), texts(c, if lang == "ru-ru" then "запись" else "recording") }, { 2, 2 })
			t.eq(count(c, "Portrait"), 0, "до боя бойцов не видно")
			-- первый бой решён: победитель сдвинулся, у проигравшего виден боец
			one, up = pairs_({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 0, 0, 0 })
			tell({ state = "fight", round = 1, pairs = one })
			t.eq({ count(c, "Seat"), count(c, "Mine"), count(c, "Portrait") }, { 7, 2, 1 })
			one, up = pairs_({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 2, 1, 2 })
			tell({ state = "fight", round = 1, pairs = one })
			local two, last = pairs_(up, { 1, 2 })
			tell({ state = "fight", round = 2, pairs = two })
			look(e, c, "второй круг")
			t.eq({ count(c, "Seat"), count(c, "Mine") }, { 11, 3 })
			local three = pairs_(last, { 1 })
			tell({ state = "fight", round = 3, pairs = three })
			look(e, c, "финал сыгран")
			t.eq(count(c, "Portrait"), 8)
			-- победитель крупно; сервер уже убрал турнир — экран остаётся, пока не закроют
			tell({ state = "done", round = 3, pairs = three, champ = "P1", prize = { cups = 25, shadow = 2 } })
			L.need(c, "Cup").won({ kind = "tour", place = 1, cups = 25, shadow = 2 })
			e:run(0.6)
			look(e, c, "победитель")
			k.has(c, if lang == "ru-ru" then "Ты выиграл турнир!" else "You won the tournament!")
			t.eq(count(c, "Portrait"), 1)
			tell({ none = true })
			t.eq(Hud.page, "tour")
			L.press(e, c, "tour-close")
			t.eq(Hud.page, nil)
		end)
		t.test(`сетка на четыре и чужая победа: {lang}`, function()
			local e, c, Hud, tell = screen(lang)
			tell({ solo = true, prize = { cups = 10, shadow = 1 } })
			local one, up = pairs_({ 1, 2, 3, 6 }, { 2, 1 })
			tell({ state = "fight", round = 1, solo = true, pairs = one })
			Hud.open("tour")
			e:run(1)
			look(e, c, "четверо")
			t.eq({ count(c, "Seat"), count(c, "Mine"), count(c, "Portrait") }, { 5, 1, 2 })
			local two = pairs_(up, { 1 })
			tell({ state = "fight", round = 2, solo = true, pairs = two })
			tell({ state = "done", round = 2, solo = true, pairs = two, champ = NICKS[2], kind = "bot", prize = { cups = 10, shadow = 1 } })
			L.need(c, "Cup").won({ kind = "tour", place = 3, cups = 2, shadow = 0 })
			e:run(0.6)
			look(e, c, "выиграл бот")
			k.has(c, "Дядя Витя")
			t.eq(texts(c, "+10"), 0, "бот приза не берёт")
			k.has(c, "+2")
		end)
	end
	t.test("победитель пары едет на следующее место, а не прыгает", function()
		local e, c, Hud, tell = screen()
		tell({})
		tell({ state = "fight", round = 1, pairs = (pairs_({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 0, 0, 0, 0 })) })
		Hud.open("tour")
		e:run(1)
		local S, Cup = L.need(c, "State"), L.need(c, "Cup")
		local one = pairs_({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 0, 0, 0 })
		S.yard.tour = table.clone(S.yard.tour)
		S.yard.tour.pairs = one
		Cup.see(S.yard.tour)
		local seen, was = 0, nil :: number?
		for _ = 1, 40 do
			e:run(1 / 30)
			local m = c:find(function(d: any): boolean
				return d.name == "Mine"
			end)
			table.sort(m, function(a: any, b: any): boolean
				return a.proxy.AbsolutePosition.X < b.proxy.AbsolutePosition.X
			end)
			local x = if m[2] then m[2].proxy.AbsolutePosition.X else nil
			if x and was and x > was + 0.5 then
				seen += 1
			end
			was = x or was
		end
		t.truthy(seen >= 4, `кадров движения: {seen}`)
	end)
	t.test("присоединился в середине: сетка без первого круга не падает", function()
		local e, c, Hud, tell = screen()
		tell({ state = "fight", round = 2, pairs = (pairs_({ 2, 3, 4, 5 }, { 0, 0 })) })
		Hud.open("tour")
		e:run(1)
		look(e, c, "опоздал")
		t.eq(count(c, "Seat"), 4)
		tell({ none = true })
		e:run(0.5)
		t.eq(Hud.page, nil, "турнир пропал — страница закрылась")
	end)
	for _, size in { { 844, 390 }, { 1024, 768 }, { 3440, 1440 } } do
		t.test(`на базе одна плашка со временем, кнопок не закрывает: {size[1]}×{size[2]}`, function()
			L.w, L.h = size[1], size[2]
			local e, c, Hud, tell = screen()
			tell({})
			L.alone(c, "yard")
			L.inside(c, "плашка")
			L.readable(c, "плашка")
			t.truthy(Stage.button(c, "yard").proxy.Size.X.Offset >= 240 and Stage.button(c, "yard").proxy.Size.Y.Offset >= 52)
			k.has(c, "0:3")
			for _, state in { "sign", "fight", "done" } do -- все состояния и на этом экране
				tell({ state = state, round = if state == "sign" then 0 else 1, pairs = if state == "sign" then {} else (pairs_({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 1, 1, 1 })), champ = "P1" })
				Hud.open("tour")
				e:run(0.8)
				look(e, c, state)
				Hud.back()
			end
			tell({ state = "sign" })
			L.press(e, c, "yard")
			t.eq(Hud.page, "tour")
			L.w, L.h = 844, 390
		end)
	end
	t.test("настоящий сервер: записался один, сетка сама открывается между боями, в конце — победитель", function()
		Engine.serverTime = function(self: any): number
			return EPOCH + 340 + self.t
		end
		local e = L.game()
		local c = L.join(e, 1)
		t.truthy(e:run(40, function(): boolean
			local y = L.need(c, "State").yard
			return y and y.tour ~= nil and Stage.button(c, "yard") ~= nil
		end), "плашка")
		e:run(0.5)
		L.press(e, c, "yard")
		t.eq(count(c, "Alone"), 1, "честно: живой один")
		L.press(e, c, "tour-join")
		e:run(0.5)
		t.eq(L.need(c, "State").me.busy, "tour")
		t.eq({ count(c, "tour-join"), count(c, "tour-leave") }, { 0, 1 })
		t.truthy(e:run(20, function(): boolean
			return Stage.button(c, "prompt") ~= nil
		end), "бой начался")
		local Hud = L.need(c, "Hud")
		t.eq(Hud.page, nil)
		t.truthy(e:run(120, function(): boolean
			return Hud.page == "tour"
		end), "сетка между боями")
		e:run(1)
		t.truthy(count(c, "Seat") + count(c, "Mine") >= 4, "сетка")
		L.readable(c, "сетка")
		t.truthy(e:run(160, function(): boolean
			local y = L.need(c, "State").yard.tour
			return y and y.state == "done"
		end), "итог")
		t.truthy(e:run(4, function(): boolean
			return count(c, "Champ") == 1
		end), "победитель крупно: " .. k.texts(c))
		L.readable(c, "итог")
		t.eq(Stage.errors(e), "")
		Engine.serverTime = real
	end)
end
