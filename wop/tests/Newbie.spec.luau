--!strict
-- Первые минуты: на экране только то, что нужно сейчас. Каждый лишний предмет ждёт своего часа.
local LookKit = require("./LookKit") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local function count(c: any, name: string): number
		return #c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local NEW = { gen = 1, wins = 1, fights = 1, tokens = 600, rung = 0, story = 0, floors = 1, slots = {}, perks = {}, goals = {}, step = 2, bank = 0, up = {} }
	local function with(more: any): any
		local d = table.clone(NEW) :: any
		for key, v in more do
			d[key] = v
		end
		return d
	end

	-- баннер раунда и урок по очереди: сколько кадров стоял каждый и сколько вместе
	local function watch(fights: number): (number, number, number)
		local r = Ring.new()
		local T = r.client()
		T.State.me.fights = fights
		r.fight({ a = "робот", b = "хитрый кот", orders = "guard", pace = "double", seed = 3 })
		local banner, lesson, both = 0, 0, 0
		r.run(40, function()
			local text = T.Caption.text()
			local a = text ~= nil and text:find("Двойная ставка", 1, true) ~= nil
			local b = #r.c:find(function(x: any): boolean
				return x.name == "News" or fights < 5 and x.name == "order-hit"
			end) > 0
			banner += if a then 1 else 0
			lesson += if b then 1 else 0
			both += if a and b then 1 else 0
			return T.Panels.kind == "done"
		end)
		t.eq(Stage.errors(r.e), "")
		return banner, lesson, both
	end
	t.test("баннер раунда ждёт, пока на экране урок", function()
		for _, fights in { 3, 9, 11, 13, 20 } do
			local banner, lesson, both = watch(fights)
			t.truthy(banner > 10, `бой {fights}: баннер показан, кадров {banner}`)
			t.eq(lesson > 10, fights < 13, `бой {fights}`) -- «сильнее» на кнопке понятно без подсказки: на тринадцатом бою её больше нет
			t.eq(both, 0, `бой {fights}: вместе`)
		end
	end)

	t.test("«В бой» появляется и без покупки: после второго боя или через две минуты; первое появление заметно один раз", function()
		for _, by in { "time", "fights" } do
			local e = L.game()
			local c = L.join(e, 1, with({}))
			local S, Ui = L.need(c, "State"), L.need(c, "Ui")
			local pops = 0
			local pop = Ui.pop
			Ui.pop = function(o: any, from: any)
				pops += if o.Name == "queue" then 1 else 0
				return pop(o, from)
			end
			e:run(100)
			t.truthy(not Stage.button(c, "queue"), by)
			if by == "fights" then
				S.me.fights = 2
			end
			t.eq(e:run(30, function(): boolean
				return Stage.button(c, "queue") ~= nil
			end), true, by)
			e:run(4)
			t.eq(pops, 3, by)
			L.need(c, "Home").draw(true)
			e:run(4)
			t.eq(pops, 3, "второй раз не дёргается")
			t.eq(Stage.errors(e), "")
		end
	end)

	for _, lang in { "ru-ru", "en-us" } do
		t.test(`база: лавка, друзья и поколение появляются по делу: {lang}`, function()
			local e = L.game()
			local c = L.join(e, 1, with({}), lang)
			local S, Hud = L.need(c, "State"), L.need(c, "Hud")
			for _, name in { "shop", "friends", "train", "queue" } do
				t.truthy(not Stage.button(c, name), name)
			end
			t.truthy(Stage.button(c, "menu") and Stage.button(c, "story") and Stage.button(c, "goal"))
			t.eq(count(c, "plan"), 1, "ценник первого компьютера")
			-- покупка: без закрытых товаров, у каждого одна строка пользы
			Hud.open("buy", "1-compute-1")
			e:run(0.4)
			t.eq(#c:find(function(d: any): boolean
				return d.name:sub(1, 5) == "item-"
			end), 2)
			t.eq(count(c, "Gain"), 2)
			t.eq(count(c, "icon-lock"), 0)
			L.readable(c, "первая покупка")
			L.press(e, c, "buy-c_laptop")
			e:run(6)
			-- компьютер стоит: записка сама ведёт к обучению, другого ценника нет
			t.eq(S.me.base.slots["1-compute-1"], "c_laptop")
			t.eq(count(c, "plan"), 0, "второй компьютер подождёт")
			t.truthy(not Stage.button(c, "train"), "записка уже зовёт учить")
			L.press(e, c, "goal")
			t.eq(Hud.page, "train")
			t.truthy(Stage.button(c, "start-train"))
			t.truthy(not Stage.button(c, "skills"), "ИИ ещё ничего не умеет")
			L.readable(c, "обучение")
			L.press(e, c, "start-train")
			e:run(1)
			t.truthy(Stage.button(c, "train"), "полоса обучения")
			t.truthy(Stage.button(c, "friends"), "пока ИИ учится, можно позвать друга")
			t.truthy(Stage.button(c, "queue"), "и подраться с людьми")
			L.press(e, c, "train")
			for _, name in { "skills", "train10", "train60", "train480" } do
				t.truthy(not Stage.button(c, name), name)
			end
			Hud.back()
			S.me.train, S.me.gen = nil, 2
			Hud.draw(true)
			t.truthy(Stage.button(c, "shop"), "лавка со второго поколения")
			t.eq(Stage.errors(e), "")
		end)
		t.test(`первый бой: поле без счёта и счётчиков, в бою без видео: {lang}`, function()
			local e = L.game()
			local c = L.join(e, 1, with({ fights = 0, wins = 0 }), lang)
			L.press(e, c, "story")
			t.truthy(e:run(20, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end))
			e:run(0.6)
			for _, name in { "leave", "clear" } do
				local b = Stage.button(c, name)
				t.truthy(not b or not b.proxy.Visible, name)
			end
			local text = k.texts(c)
			t.eq(text:find("0 : 0", 1, true), nil, text)
			t.eq(#c:find(function(d: any): boolean
				return d.name == "Pips" and d.proxy.Visible
			end), 0)
			L.readable(c, "первый промпт")
			c:type(Stage.button(c, "prompt"), "злой борщ")
			t.truthy(Stage.button(c, "clear").proxy.Visible, "есть что стирать")
			L.press(e, c, "send")
			t.truthy(e:run(40, function(): boolean
				return Stage.button(c, "order-hit") ~= nil
			end))
			t.truthy(not Stage.button(c, "film"))
			t.eq(count(c, "Score"), 0, "бой до одной победы: счёт ничего не говорит")
			t.eq(Stage.errors(e), "")
		end)
		t.test(`видео: значок камеры и слово, кнопка в стороне от остальных: {lang}`, function()
			local e = L.game()
			local c = L.join(e, 1, { fights = 20, wins = 9, rung = 3 }, lang)
			L.press(e, c, "story")
			t.truthy(e:run(20, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end))
			e:run(0.6)
			c:type(Stage.button(c, "prompt"), "злой борщ")
			L.press(e, c, "send")
			t.truthy(e:run(40, function(): boolean
				return Stage.button(c, "film") ~= nil
			end))
			t.eq(count(c, "icon-camera"), 1)
			t.truthy(k.texts(c):find(if lang == "ru-ru" then "Видео" else "Clip", 1, true))
			L.alone(c, "film")
		end)
	end
end
