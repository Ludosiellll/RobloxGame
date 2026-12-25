--!strict
-- Тост ничего не закрывает: ни реплику ИИ, ни записку, ни плитки страниц. Новость ждёт места, ответ на нажатие виден сразу.
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
-- самые длинные из настоящих: ответы сервера (без значка) и новости (со значком)
local ANSWERS = { "Не хватает токенов: {n}", "Не хватает света: нужно {need} Вт, есть {have}. Поставь питание", "База греется: вычислений меньше на {n} %. Поставь охлаждение", "Бабушка ждёт: выиграй бой таким бойцом и приходи.", "Живых соперников пока нет: в турнире записи и боты, приз поменьше. Записывайся!", "Этого слова нет в словаре, другим его показать нельзя. Возьми другое." }
local NEWS = { { kind = "week", n = 1 }, { kind = "invite", n = 1, key = "duo", shadow = 5 }, { kind = "weekly", shadow = 30 }, { kind = "away", tokens = 12860 }, { kind = "invited" }, { kind = "model", models = 3 } }

return function(t: any)
	local L = LookKit(t)
	local function named(c: any, name: string): { any }
		return c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local function box(d: any): (number, number, number, number)
		local p, s = d.proxy.AbsolutePosition, d.proxy.AbsoluteSize
		return p.X, p.Y, p.X + s.X, p.Y + s.Y
	end
	local function clear(c: any, where: string): boolean
		local f = named(c, "Toast")[1]
		if not f then
			return false
		end
		local x, y, r, b = box(f)
		t.truthy(x >= -1 and r <= L.w + 1 and y >= -1, where .. ": тост за краем")
		for _, d in c:find(function(o: any): boolean
			local n = o.name
			if o.proxy:FindFirstAncestorOfClass("BillboardGui") then
				return false -- ценники и плашки живут в мире, тост над ними
			end
			if n == "Title" then
				return o.proxy.Visible
			end
			return n == "Bubble" or n == "Strip" or n == "Call" or n == "Grudge" or n == "tokens" and o.desc.isa.TextLabel or n == "Paper" and o.proxy.Rotation ~= 0 or o.desc.isa.TextButton
		end) do
			local x2, y2, r2, b2 = box(d)
			if d.name == "Title" then
				r2 = x2 + L.need(c, "Ui").measure(d.proxy.Text, d.proxy.TextSize, "black") * d.proxy.AbsoluteSize.Y / d.proxy.Size.Y.Offset -- настоящая ширина букв
			elseif d.name == "tokens" then
				x2 = r2 - L.need(c, "Ui").measure(d.proxy.Text, d.proxy.TextSize, "black") * d.proxy.AbsoluteSize.Y / d.proxy.Size.Y.Offset
			end
			t.truthy(x >= r2 - 1 or x2 >= r - 1 or y >= b2 - 1 or y2 >= b - 1, `{where}: тост {x},{y},{r},{b} лежит на {d.name} {x2},{y2},{r2},{b2}`)
		end
		return true
	end
	local function start(more: any?, lang: string?): (any, any, any, any)
		local e = L.game()
		local c = L.join(e, 1, more, lang)
		e:run(9) -- приветственные тосты ушли
		if Stage.button(c, "offer-no") then -- карточка набора проверяется отдельно (Extra.spec)
			L.press(e, c, "offer-no")
		end
		return e, c, L.need(c, "State"), L.need(c, "Hud")
	end

	for _, size in { { 844, 390 }, { 667, 375 }, { 1024, 768 }, { 3440, 1440 } } do
		for _, lang in { "ru-ru", "en-us" } do
			t.test(`тосты на базе и страницах: {size[1]}×{size[2]} {lang}`, function()
				L.w, L.h = size[1], size[2]
				local e, c, S, Hud = start({ grudge = nil }, lang)
				local Letters, Toast = L.need(c, "Letters"), L.need(c, "Toast")
				for _, page in { "", "menu", "buy", "shop", "friends", "looks" } do
					if page ~= "" then
						Hud.open(page, if page == "buy" then "2-compute-2" else nil)
						e:run(0.4)
					end
					for _, text in ANSWERS do
						Letters.take("toast", text, { n = 1240, need = 900, have = 450 })
						e:run(0.5)
						t.truthy(clear(c, `{page} {text}`), `ответ виден сразу: {page} {text}`)
						L.readable(c, "ответ")
						Toast.reset()
					end
					for _, a in NEWS do
						Letters.take("reward", a)
						e:run(0.5)
						clear(c, `{page} {a.kind}`)
						Toast.reset()
					end
					if page ~= "" then
						Hud.back()
						e:run(0.3)
					end
				end
				t.eq(Stage.errors(e), "")
				L.w, L.h = 844, 390
			end)
		end
	end

	t.test("реплика и тост по очереди: ни кадра вместе, и ни один не потерян", function()
		local e, c, S = start()
		local Talk, Toast = L.need(c, "Talk"), L.need(c, "Toast")
		local at = c.world:require(c.world:service("ReplicatedStorage").proxy.Shared.Places, nil).plot(S.mine)
		c.world.workspace.proxy.CurrentCamera.CFrame = Stage.Engine.Data.CFrame.new((at * Stage.Engine.Data.CFrame.new(5, 8.5, -27)).Position) -- игрок у своей базы
		S.me.goods.starter, S.me.owns.starter = nil, true
		if Stage.button(c, "offer-no") then
			L.press(e, c, "offer-no")
		end
		for _, news in { true, false } do
			Talk.rest(0)
			Talk.about("win")
			t.truthy(e:run(8, function(): boolean
				return #named(c, "Bubble") > 0
			end), `реплика: {S.screen} {S.me.fights} {S.mine} {Toast.on()} {S.me.busy} {(c.world.workspace.proxy.CurrentCamera.CFrame.Position)} {L.k.texts(c)}`)
			Toast.say("Новые слова недели: Неделя мелочи", if news then "star" else nil)
			local toast, again = false, false
			e:run(14, function(): boolean
				local a, b = #named(c, "Toast") > 0, #named(c, "Bubble") > 0
				t.truthy(not (a and b), "тост вместе с репликой")
				again = again or toast and b
				toast = toast or a
				return false
			end)
			t.truthy(toast, "тост показан")
			t.eq(again, not news, "прерванная реплика договорена")
		end
		t.eq(Stage.errors(e), "")
	end)

	t.test("страница открылась или закрылась, пока тост на экране: он переезжает и дальше ничего не закрывает", function()
		local e, c, S, Hud = start()
		local Toast = L.need(c, "Toast")
		Toast.say("Новые слова недели: Неделя мелочи", "star")
		e:run(0.6)
		t.truthy(clear(c, "база"))
		Hud.open("menu")
		e:run(0.5)
		t.truthy(clear(c, "меню"))
		Hud.back()
		e:run(0.5)
		t.truthy(clear(c, "снова база"))
		-- не помещается рядом с названием: новость ждёт базы
		Toast.reset()
		Hud.open("buy", "2-compute-2")
		e:run(0.3)
		Toast.say(("Очень длинная новость про всё сразу. "):rep(4), "star")
		e:run(1)
		t.eq(#named(c, "Toast"), 0)
		Hud.back()
		e:run(1)
		t.truthy(clear(c, "дождалась"))
		-- в бою новости молчат
		Toast.reset()
		L.press(e, c, "story")
		t.truthy(e:run(20, function(): boolean
			return Stage.button(c, "prompt") ~= nil
		end))
		Toast.say("Новые слова недели: Неделя мелочи", "star")
		e:run(1)
		t.eq(#named(c, "Toast"), 0)
		Toast.say("Промпт пустой: напиши, кого создать.")
		e:run(0.5)
		t.truthy(clear(c, "поле промпта"), "ответ в бою")
		t.eq(Stage.errors(e), "")
	end)
end
