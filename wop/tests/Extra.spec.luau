--!strict
-- Предложения, «Ещё попытка» и «Мой плакат»: маленькие, с ценой, закрываются одним нажатием и ничего не заслоняют.
local LookKit = require("./LookKit") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local function named(c: any, name: string): { any }
		return c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local function box(d: any): (number, number, number, number)
		local a, s = d.proxy.AbsolutePosition, d.proxy.AbsoluteSize
		return a.X, a.Y, a.X + s.X, a.Y + s.Y
	end
	local function apart(a: any, b: any, where: string)
		local x0, y0, x1, y1 = box(a)
		local p0, q0, p1, q1 = box(b)
		t.truthy(x0 >= p1 - 1 or p0 >= x1 - 1 or y0 >= q1 - 1 or q0 >= y1 - 1, `{where}: {a.name} лежит на {b.name}`)
	end

	for _, size in { { 844, 390 }, { 667, 375 }, { 1024, 768 } } do
		for _, lang in { "ru-ru", "en-us" } do
			t.test(`карточка на базе и плакат: {size[1]}×{size[2]} {lang}`, function()
				L.w, L.h = size[1], size[2]
				local e = L.game()
				local c = L.join(e, 1, nil, lang)
				local S, Hud, Toast = L.need(c, "State"), L.need(c, "Hud"), L.need(c, "Toast")
				e:run(9)
				for _, o in { { kind = "starter", key = "starter", price = 59 }, { kind = "good", key = "nightshift", price = 199, why = "idle" } } :: { any } do
					S.me.owns[o.key] = nil
					S.told("offer", o)
					t.truthy(e:run(8, function(): boolean
						return #named(c, "OfferCard") == 1
					end), o.key)
					e:run(0.5)
					L.readable(c, o.key)
					local f = named(c, "OfferCard")[1]
					t.truthy(f.proxy.AbsoluteSize.X < size[1] * 0.62 and f.proxy.AbsoluteSize.Y < size[2] * 0.25, "маленькая")
					for _, b in c:find(function(d: any): boolean
						return d.desc.isa.TextButton and not d.name:find("offer", 1, true)
					end) do
						apart(f, b, o.key)
					end
					t.truthy(k.texts(c):find(tostring(o.price), 1, true), "цена")
					Toast.say("Новость", nil)
					e:run(0.6)
					for _, x in named(c, "Toast") do
						apart(f, x, "тост")
					end
					L.press(e, c, "offer-no")
					t.eq(#named(c, "OfferCard"), 0)
					e:run(3)
					t.eq(#named(c, "OfferCard"), 0, "второй раз сама не приходит")
				end
				-- плакат: до покупки пример и цена, после — поле и живой пример
				S.me.goods.poster = { price = 49 }
				Hud.open("shop", "poster")
				e:run(0.6)
				t.eq(Hud.page, "poster")
				L.readable(c, "плакат")
				L.inside(c, "плакат")
				local buy = k.texts(c)
				t.truthy(Stage.button(c, "poster-buy"))
				t.truthy(buy:find((if lang == "ru-ru" then "Повесить" else "Put it up") .. "  \u{E002}49", 1, true), "видно, что купишь: " .. buy)
				t.eq(#named(c, "Term"), 1)
				S.me.credits.poster = 1
				S.me.poster = { text = "кот", till = S.now() + 86400 * 2.5 }
				Hud.draw(true)
				Hud.open("poster")
				e:run(0.6)
				L.readable(c, "поле плаката")
				L.inside(c, "поле плаката")
				t.truthy(k.texts(c):find(": 3", 1, true), "ещё три дня")
				local field = Stage.button(c, "prompt")
				for _, name in { "Rule", "Term", "Placard" } do
					apart(named(c, name)[1], named(c, "Sheet")[1], "поле")
				end
				local function say(): string
					return named(c, "Placard")[1].proxy:FindFirstChild("Say", true).Text
				end
				c:type(field, "ледяной дракон")
				t.eq(say(), "ледяной дракон")
				t.truthy(not k.texts(c):find(if lang == "ru-ru" then "в словаре нет" else "isn't in the dictionary", 1, true))
				c:type(field, "жъзкщ")
				t.truthy(k.texts(c):find(if lang == "ru-ru" then "в словаре нет" else "isn't in the dictionary", 1, true), "сразу сказано, что не подойдёт")
				c:type(field, "ледяной дракон")
				local sent = nil
				S.go = function(...: any)
					sent = { ... }
				end
				L.press(e, c, "send")
				t.eq(sent, { "use", "poster", "ледяной дракон" })
				t.eq(Hud.page, nil)
				Hud.open("poster")
				e:run(0.3)
				Hud.back()
				e:run(0.3)
				t.truthy(not Stage.button(c, "prompt"), "ушёл со страницы — поле убрано")
				t.eq(Stage.errors(e), "")
				L.w, L.h = 844, 390
			end)
		end
	end

	t.test("отложенная карточка: ждёт базы, после нового боя или через полторы минуты её нет", function()
		for _, how in { "base", "write", "old" } do
			local e = L.game()
			local c = L.join(e, 1)
			local S, Offer, Panels = L.need(c, "State"), L.need(c, "Offer"), c.world:require(c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client.Fight.Panels, nil)
			e:run(9)
			local screen = S.screen
			t.eq(screen, "base")
			S.me.owns.birthglitch = nil
			-- итог поражения с «Ещё попыткой»
			S.screen, Panels.kind, Offer.busy = "fight", "done", true
			S.told("offer", { kind = "good", key = "birthglitch", price = 49, why = "glitch" })
			for _ = 1, 10 do
				S.screen = "fight"
				Offer.step(0.1)
			end
			t.eq(#named(c, "OfferCard"), 0, "на итоге её нет")
			Offer.busy, Panels.kind = false, ""
			if how == "write" then
				S.screen = "write"
				Offer.step(0.1)
			elseif how == "old" then
				e:run(Offer.FRESH + 1, function()
					S.screen = "fight"
				end)
			end
			S.screen = "base"
			local seen = e:run(8, function(): boolean
				return #named(c, "OfferCard") == 1
			end)
			t.eq(seen, how == "base", how)
			t.eq(Stage.errors(e), "")
		end
	end)

	t.test("покупка за Robux: на каждой кнопке или карточке видно, что купишь", function()
		for _, lang in { "ru-ru", "en-us" } do
			local ru = lang == "ru-ru"
			local e = L.game()
			local c = L.join(e, 1, nil, lang)
			local S, Hud = L.need(c, "State"), L.need(c, "Hud")
			e:run(6)
			local function shows(page: string, arg: any, name: string, what: { string })
				Hud.open(page, arg)
				e:run(0.6)
				local b = Stage.button(c, name)
				t.truthy(b, name)
				local text = ""
				local function walk(d: any)
					text ..= if d.desc.isa.TextLabel or d.desc.isa.TextButton then d.proxy.Text .. " " else ""
					for _, x in d.children do
						walk(x)
					end
				end
				walk(b)
				for _, word in what do
					t.truthy(text:find(word, 1, true), `{name}: «{word}» в «{text}»`)
				end
				L.readable(c, name)
				Hud.back()
				e:run(0.3)
			end
			S.me.owns.gold = nil
			S.me.goods.gold, S.me.goods.train60, S.me.goods.night2 = { price = 399 }, { price = 39 }, { price = 47 }
			shows("shop", "gold", "shop-gold", { if ru then "Купить" else "Buy", "399" })
			S.me.gen, S.me.lessons, S.me.train = 3, nil, { from = S.now() - 60, till = S.now() + 3000 }
			shows("train", nil, "train60", { if ru then "Доучить сейчас" else "Finish now", "39" })
			S.me.credits.night2, S.me.nightPick = nil, { "кот", "рыцарь", "акула" }
			S.me.night = { word = "кот", till = S.now() + 9000 }
			shows("night", nil, "night-1", { if ru then "рыцарь" else "knight", "47" })
			t.eq(Stage.errors(e), "")
		end
	end)

	for _, w in { 844, 667 } do
		for _, locale in { "ru-ru", "en-us" } do
			t.test(`ещё попытка на итоге: {w} {locale}`, function()
				local r = Ring.new({ w = w, h = if w == 667 then 375 else 390, locale = locale })
				local S = r.client().State
				local Offer = L.need(r.c, "Offer")
				Offer.start()
				local function run(sec: number)
					r.run(sec, function()
						Offer.step(1 / 30)
					end)
				end
				S.me.fights, S.me.owns, S.me.goods, S.me.credits = 20, {}, {}, {}
				r.fight({ a = "кот", b = "огненный дракон с мечом", stay = true })
				t.truthy(r.run(120, function()
					return r.over
				end))
				run(1.5)
				t.truthy(not r.button("retry"), "сервер не предлагал")
				local Toast = L.need(r.c, "Toast")
				S.told("offer", { kind = "good", key = "birthglitch", price = 49, why = "glitch" })
				run(0.5)
				-- одна карточка сверху: уведомление встаёт под ней и не касается итога
				local function gap(where: string)
					local _, _, _, y1 = box(named(r.c, "Toast")[1])
					local _, y0 = box(named(r.c, "Panel")[1])
					t.truthy(y0 - y1 >= 12, `{where}: до итога {y0 - y1}`)
				end
				local card = named(r.c, "OfferCard")[1]
				t.truthy(card, "карточка после сбоя")
				apart(card, named(r.c, "Panel")[1], "итог")
				Toast.say(S.tr("За тебя дрался бот, поэтому награды нет. Нажимай сам!"))
				r.run(0.6, function()
					Toast.step(1 / 30)
				end)
				gap("с карточкой")
				local _, _, _, low = box(card)
				local _, high = box(named(r.c, "Toast")[1])
				t.truthy(high - low >= 10, `от карточки {high - low}`)
				S.me.retry = { left = 2 }
				S.told("offer", { kind = "good", key = "retry", price = 29, why = "lose" })
				run(1)
				t.truthy(not r.button("retry"), "итог другого боя: кнопке не место")
				for _, s in S.stages do
					s.kind, s.score = "story", { 2, 1 }
				end
				run(0.3)
				t.truthy(not r.button("retry"), "победил — переигрывать нечего")
				for _, s in S.stages do
					s.score = { 1, 2 }
				end
				run(0.3)
				local paid, free = r.button("retry"), r.button("again")
				t.truthy(paid and free, "обе кнопки")
				local a, b = paid.proxy.AbsoluteSize, free.proxy.AbsoluteSize
				t.truthy(a.Y < b.Y and a.Y >= 44, `платная ниже: {a.Y} и {b.Y}`)
				t.truthy(paid.proxy.AbsolutePosition.Y > free.proxy.AbsolutePosition.Y, "бесплатная первой")
				local text = k.texts(r.c)
				t.truthy(text:find("29", 1, true) and text:find("1:1", 1, true) and text:find(": 2", 1, true), text)
				-- карточка и кнопки друг друга не заслоняют
				t.truthy(not r.button("film"), "кнопка съёмки не лежит на итоге")
				t.eq(#named(r.c, "OfferCard"), 0, "одно предложение за раз")
				r.run(0.5, function()
					Toast.step(1 / 30)
				end)
				gap("с «Ещё попыткой»")
				Toast.reset()
				for _, name in { "again", "next", "share", "retry" } do
					local x0, y0, x1, y1 = box(r.button(name))
					t.truthy(x0 >= 0 and y0 >= 0 and x1 <= w and y1 <= 390, name)
				end
				r.press("retry")
				r.run(0.1)
				t.eq(r.got("shop"), "retry")
				-- купил: сразу решающий раунд, один раз
				S.told("reward", { kind = "shop", key = "retry" })
				S.me.credits.retry = 1
				r.run(0.3)
				r.press("retry")
				r.run(0.2)
				local n = 0
				for _, x in r.sent do
					n += if x[1] == "retry" then 1 else 0
				end
				t.eq(n, 1)
				t.truthy(not k.texts(r.c):find("29", 1, true), "куплено — цены нет")
				t.eq(Stage.errors(r.e), "")
			end)
		end
	end
end
