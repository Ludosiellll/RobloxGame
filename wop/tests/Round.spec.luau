--!strict
-- Экраны общего раунда и вызова: набор, тема и ввод, один голос из трёх, итог, «Принять / Потом». Сначала вид по готовым письмам, потом настоящий сервер.
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local Themes = require("../src/shared/data/Themes") :: any
local Engine = Stage.Engine
local EPOCH = 1766479680 -- начало круга

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local real = Engine.serverTime
	local NAMES = { "P1", "Дядя Витя Лишняя Деталь", "Kira_plays", "SleepyFox", "maxxx2014", "Кассир Свободная Касса", "bober", "Ann" }
	local function fighters(open: boolean): { any }
		local out = {
			{ nick = "Kira_plays", ai = "gem", user = 7, p = "огромный злой крокодил в шляпе с мечом", win = true, score = 180, votes = 1 },
			{ nick = "P1", ai = "claw", user = 1, p = "борщ", win = true, score = 150, votes = 0 },
			{ nick = "Кассир Свободная Касса", ai = "gpd", kind = "bot", user = 0, p = "кот космонавт", win = false, score = 60, votes = 3 },
			{ nick = "Ann", ai = "deep", kind = "ghost", user = 0, p = "лев", win = false, score = 40, votes = 0 },
		} :: { any }
		for _, x in out do
			x.votes = if open then x.votes else nil
		end
		return out
	end
	local function screen(lang: string?, more: any?): (any, any, any, any, (any) -> (), any)
		Engine.serverTime = real
		local e = L.game()
		local c = L.join(e, 1, more, lang)
		local S, Round, Hud = L.need(c, "State"), L.need(c, "Round"), L.need(c, "Hud")
		local sent = {}
		local go = S.go
		S.go = function(...: any)
			table.insert(sent, { ... })
			go(...)
		end
		local function tell(m: any)
			local x = Themes.list[m.n or 3]
			local v = { n = m.n or 3, key = x.key, text = x.text, state = "sign", till = S.now() + 15, names = {}, users = {}, ready = {}, pairs = {}, fighters = {}, top = {}, voted = 0, max = 8 } :: any
			for key, y in m do
				v[key] = y
			end
			S.yard = { phase = "calm", till = S.now() + 180, party = if m.none then nil else v }
			S.me.busy = if m.none or not table.find(v.users, 1) then nil else "party"
			Round.see(S.yard.party)
			Round.check()
			Hud.draw(true)
			e:run(0.6)
		end
		return e, c, S, Hud, tell, sent
	end
	local function count(c: any, name: string): number
		return #c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local function look(e: any, c: any, where: string)
		L.readable(c, where)
		L.inside(c, where)
		local n, what = L.numbers(c)
		t.truthy(n <= 5, `{where}: чисел {n}: {what}`)
		t.eq(Stage.errors(e), "")
	end

	for _, size in { { 844, 390 }, { 667, 375 }, { 1024, 768 }, { 3440, 1440 } } do
		for _, lang in { "ru-ru", "en-us" } do
			t.test(`все экраны раунда: {size[1]}×{size[2]} {lang}`, function()
				L.w, L.h = size[1], size[2]
				local e, c, S, Hud, tell, sent = screen(lang)
				tell({})
				L.alone(c, "round")
				L.readable(c, "плашка")
				L.inside(c, "плашка")
				local b = Stage.button(c, "round").proxy.Size
				t.truthy(b.X.Offset >= 200 and b.Y.Offset >= 52)
				L.press(e, c, "round")
				t.eq({ Hud.page, sent[1] }, { "round", { "join", "party" } }, "одно нажатие — ты в раунде")
				tell({ names = NAMES, users = { 1, 2, 3, 4, 5, 6, 7, 8 } })
				look(e, c, "набор")
				t.eq({ count(c, "round-join"), count(c, "round-leave") }, { 0, 1 })
				for n = 1, #Themes.list, if L.w == 667 then 1 else 9 do
					tell({ n = n, state = "write", till = S.now() + 25, names = NAMES, users = { 1, 2, 3, 4, 5, 6, 7, 8 }, ready = { 2, 3 } })
					look(e, c, `тема {n}`)
					local field, sheet = Stage.button(c, "send"), c:find(function(d: any): boolean
						return d.name == "ThemeCard"
					end)[1]
					t.truthy(field and sheet, "поле и тема вместе")
					t.truthy(sheet.proxy.AbsolutePosition.Y + sheet.proxy.AbsoluteSize.Y <= Stage.button(c, "Sheet").proxy.AbsolutePosition.Y, "поле не закрывает тему")
				end
				tell({ state = "write", till = S.now() + 25, names = NAMES, users = { 1, 2, 3, 4, 5, 6, 7, 8 }, ready = { 1, 2 } })
				t.eq(Stage.button(c, "send"), nil)
				look(e, c, "сдал")
				tell({ state = "fight", users = { 1, 2 }, names = { "P1", "Kira_plays" }, pairs = { { a = "P1", b = "Kira_plays", aa = "claw", ab = "gem", win = 1, id = 4 }, { a = "SleepyFox", b = "Кассир Свободная Касса", ka = "ghost", kb = "bot", aa = "gpd", ab = "grok" }, { a = "Ann", b = "maxxx2014", ka = "ghost", aa = "gpd", ab = "grok" }, { a = "Ann", b = "maxxx2014", ka = "ghost", aa = "gpd", ab = "grok", win = 2 } } })
				look(e, c, "бои")
				tell({ state = "vote", till = S.now() + 12, users = { 1, 2 }, names = { "P1", "Kira_plays" }, fighters = fighters(false), top = { 1, 2, 3 } })
				look(e, c, "голос")
				t.eq({ count(c, "vote-1"), count(c, "vote-2"), count(c, "vote-3"), count(c, "vote-4") }, { 1, 0, 1, 0 }, "трое, за себя нельзя")
				L.press(e, c, "vote-3")
				t.eq(sent[#sent], { "vote", 3 })
				t.eq({ count(c, "vote-1"), count(c, "vote-3"), count(c, "Mine") }, { 0, 0, 1 }, "голос один")
				look(e, c, "отдал")
				tell({ state = "done", till = S.now() + 10, users = { 1, 2 }, names = { "P1", "Kira_plays" }, fighters = fighters(true), top = { 1, 2, 3 }, funny = 3, voted = 4 })
				look(e, c, "итог")
				t.eq({ count(c, "Funny"), count(c, "Best") }, { 1, 1 })
				tell({ none = true })
				t.eq(Hud.page, "round", "итог виден, пока не закроют")
				L.press(e, c, "round-close")
				t.eq({ Hud.page }, {})
				L.w, L.h = 844, 390
			end)
		end
	end

	t.test("самый смешной не из тройки — его карточка встаёт третьей; голосов нет — и метки нет", function()
		local e, c, S, Hud, tell = screen()
		tell({ state = "vote", till = S.now() + 12, users = { 1 }, names = { "P1" }, fighters = fighters(false), top = { 1, 2, 3 } })
		t.eq(Hud.page, "round")
		tell({ state = "done", users = { 1 }, names = { "P1" }, fighters = fighters(true), top = { 1, 2, 3 }, funny = 4 })
		k.has(c, "лев")
		t.eq(count(c, "Funny"), 1)
		tell({ state = "done", users = { 1 }, names = { "P1" }, fighters = fighters(true), top = { 1, 2, 3 } })
		t.eq({ count(c, "Funny"), count(c, "Best") }, { 0, 1 })
	end)
	t.test("промпт: сдал, сервер вернул — текст на месте; время вышло — набранное уходит само", function()
		local e, c, S, Hud, tell, sent = screen()
		local w = { state = "write", till = S.now() + 6, names = { "P1" }, users = { 1 } }
		tell(w)
		c:type(Stage.button(c, "prompt"), "злой борщ")
		L.press(e, c, "send")
		t.eq(sent[#sent], { "word", "злой борщ" })
		t.eq(Stage.button(c, "send"), nil)
		S.told("toast", "Не по теме. Прочти её ещё раз.")
		e:run(0.4)
		t.eq(Stage.button(c, "prompt").proxy.Text, "злой борщ")
		c:type(Stage.button(c, "prompt"), "злой борщ в шляпе")
		e:run(6)
		t.eq(sent[#sent], { "word", "злой борщ в шляпе" })
		t.eq(Hud.page, "round")
	end)
	t.test("закрыл страницу — поле уходит, плашка возвращает", function()
		local e, c, S, Hud, tell = screen()
		tell({ state = "write", till = S.now() + 25, names = { "P1" }, users = { 1 } })
		Hud.back()
		e:run(0.5)
		t.eq(Stage.button(c, "prompt"), nil)
		L.press(e, c, "round")
		t.eq(Hud.page, "round")
		t.truthy(Stage.button(c, "prompt"))
	end)
	t.test("зрителю — плашка голосования, сама страница не лезет; обучению и новичку раунд не показываем", function()
		local e, c, S, Hud, tell = screen()
		local vote = { state = "vote", till = S.now() + 12, users = { 7 }, names = { "Kira_plays" }, fighters = fighters(false), top = { 1, 2, 3 } }
		tell(vote)
		t.eq(Hud.page, nil)
		L.press(e, c, "round")
		t.eq(Hud.page, "round")
		t.eq(count(c, "vote-1"), 1)
		Hud.back()
		tell({ state = "fight", users = { 7 }, names = { "Kira_plays" } })
		t.eq(Stage.button(c, "round"), nil, "чужие бои не зовут")
		S.me.gen = 1
		for _, state in { "sign", "vote" } do
			tell({ state = state, users = { 7 }, names = { "Kira_plays" }, fighters = fighters(false), top = { 1, 2, 3 } })
			t.eq(Stage.button(c, "round"), nil)
		end
		L.need(c, "Toast").reset()
		L.need(c, "Letters").take("toast", "Общий раунд: тема одна на всех! Жми и заходи.")
		e:run(0.3)
		t.eq(count(c, "Toast"), 0)
	end)

	for _, lang in { "ru-ru", "en-us" } do
		t.test(`вызов: «Принять / Потом», виден и на странице: {lang}`, function()
			local e, c, S, Hud, _, sent = screen(lang)
			local o = { kind = "challenge", user = 9, nick = "Дядя Витя Лишняя Деталь", ai = "deep", till = S.now() + 10, link = true }
			S.told("offer", o)
			e:run(0.5)
			L.alone(c, "refuse")
			L.alone(c, "accept")
			for _, name in { "accept", "refuse" } do
				local s = Stage.button(c, name).proxy.Size
				t.truthy(s.X.Offset >= 100 and s.Y.Offset >= 60, name)
			end
			L.readable(c, "вызов")
			L.press(e, c, "refuse")
			t.eq(sent[#sent], { "decline", 9 })
			t.eq(Stage.button(c, "accept"), nil)
			Hud.open("menu")
			S.told("offer", o)
			e:run(0.5)
			L.press(e, c, "accept")
			t.eq(sent[#sent], { "accept", 9 })
			-- гостю: друг освободился
			S.told("offer", { kind = "live", user = 9, nick = "Kira_plays", ai = "gem", till = S.now() + 60 })
			e:run(0.5)
			L.readable(c, "вживую")
			L.press(e, c, "accept")
			t.eq(sent[#sent], { "challenge", 9 })
			-- молчание: плашка уходит сама, отказа не шлём
			o.till = S.now() + 2
			S.told("offer", o)
			e:run(0.5)
			t.truthy(Stage.button(c, "accept"))
			e:run(2)
			t.eq({ Stage.button(c, "accept"), sent[#sent][1] }, { nil, "challenge" } :: { any })
		end)
	end

	t.test("настоящий сервер: вошёл, написал, подрался, проголосовал; занятому боем раунд не мешает", function()
		Engine.serverTime = function(self: any): number
			return EPOCH + 192 + self.t
		end
		local e = L.game()
		local a = L.join(e, 1)
		local b = L.join(e, 3)
		L.press(e, b, "story") -- второй в бою, когда приходит раунд
		local function party(c: any): any
			local y = L.need(c, "State").yard
			return y and y.party
		end
		t.truthy(e:run(20, function(): boolean
			return Stage.button(a, "round") ~= nil
		end), "плашка")
		t.eq({ Stage.button(b, "round"), L.need(b, "Hud").page }, {})
		t.truthy(L.need(b, "State").screen == "write", "бой второго идёт")
		L.press(e, a, "round")
		t.truthy(e:run(20, function(): boolean
			return Stage.button(a, "prompt") ~= nil
		end), "поле")
		e:run(0.6)
		t.eq(L.need(a, "Hud").page, "round")
		a:type(Stage.button(a, "prompt"), Themes.list[party(a).n].prompts[1][1])
		L.press(e, a, "send")
		t.truthy(e:run(10, function(): boolean
			return L.need(a, "State").screen == "fight"
		end), "бой: " .. k.texts(a))
		t.truthy(e:run(80, function(): boolean
			return party(a) and party(a).state == "vote" and L.need(a, "Hud").page == "round"
		end), "голосование само открылось: " .. k.texts(a))
		e:run(0.6)
		L.readable(a, "голос")
		local key
		for i = 1, 3 do
			key = if Stage.button(a, `vote-{i}`) then `vote-{i}` else key
		end
		L.press(e, a, key)
		t.truthy(e:run(14, function(): boolean
			return party(a) and party(a).state == "done"
		end), "итог")
		e:run(0.6)
		t.eq(count(a, "Funny"), 1)
		L.readable(a, "итог")
		t.eq(Stage.errors(e), "")
		Engine.serverTime = real
	end)
end
