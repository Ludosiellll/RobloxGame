--!strict
-- Созвать раунд, записаться из своего боя, играть без базы — на настоящем сервере; новичку в бою ничего лишнего.
local Fight = require("../src/shared/core/Fight") :: any
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local Themes = require("../src/shared/data/Themes") :: any
local Engine = Stage.Engine
local EPOCH = 1766479680 -- начало круга

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local real = Engine.serverTime
	local function count(c: any, name: string): number
		return #c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local function screen(lang: string?, more: any?): (any, any, any, any, (any) -> (), any)
		Engine.serverTime = real
		local e = L.game()
		local c = L.join(e, 1, more, lang)
		local S, Round, Hud = L.need(c, "State"), L.need(c, "Round"), L.need(c, "Hud")
		local sent = {}
		S.go = function(...: any)
			table.insert(sent, { ... })
		end
		local function tell(y: any)
			local now = S.now()
			S.yard = { phase = y.phase or "calm", till = now + 180, party = y.party, call = if y.n then { at = now + (y.at or 0), till = now + 170, n = y.n } else nil }
			Round.see(S.yard.party)
			Round.check()
			Hud.draw(true)
			e:run(0.6)
		end
		return e, c, S, Hud, tell, sent
	end
	local function look(e: any, c: any, where: string)
		L.readable(c, where)
		L.inside(c, where)
		t.eq(Stage.errors(e), "")
	end

	t.test("настоящий сервер: девятый без базы видит, что можно, и не видит чужого и того, что негде сделать", function()
		Engine.serverTime = real
		local e = L.game()
		for i = 2, 9 do
			L.join(e, i, nil, "ru-ru")
		end
		local g = L.join(e, 1, { bank = 860, slots = { ["1-compute-1"] = "c_mine" } })
		local S, Hud = L.need(g, "State"), L.need(g, "Hud")
		t.eq({ S.me.guest, S.mine } :: any, { true, nil } :: any)
		t.truthy(Stage.button(g, "story"), "лестница")
		t.truthy(Stage.button(g, "collect") == nil and Stage.button(g, "warn") == nil, "копить и чинить негде")
		t.eq(count(g, "plan"), 0, "ценник на чужой базе")
		look(e, g, "гость")
		L.press(e, g, "goal")
		t.eq(Hud.page, "guest")
		look(e, g, "страница гостя")
		for _, name in { "round", "friends", "train", "buy" } do
			Hud.open("guest")
			e:run(0.4)
			L.press(e, g, "guest-" .. name)
			t.eq(Hud.page, name)
			look(e, g, name)
			Hud.back()
			e:run(0.3)
		end
		t.eq(Stage.errors(e), "")
	end)

	t.test("настоящий сервер: созвал один, и раунд пошёл; тему видно, созвавшего тоже", function()
		Engine.serverTime = function(self: any): number
			return EPOCH + 184 + self.t
		end
		local e = L.game()
		local a = L.join(e, 1, { credits = { theme = 1 } })
		local S, Hud = L.need(a, "State"), L.need(a, "Hud")
		t.truthy(e:run(20, function(): boolean
			return Stage.button(a, "rally") ~= nil
		end), "кнопка: " .. k.texts(a))
		L.press(e, a, "rally")
		L.press(e, a, "round-theme")
		L.press(e, a, "theme-useless")
		L.press(e, a, "round-call")
		t.truthy(e:run(6, function(): boolean
			return S.yard.party ~= nil and S.me.busy == "party"
		end))
		t.eq({ S.yard.party.key, S.yard.party.own, Hud.page }, { "useless", true, "round" } :: any)
		t.truthy(e:run(20, function(): boolean
			return Stage.button(a, "prompt") ~= nil
		end), "поле")
		t.eq(Stage.errors(e), "")
		Engine.serverTime = real
	end)
	for _, size in { { 844, 390 }, { 667, 375, "en-us" }, { 3440, 1440 } } :: { any } do
		t.test(`из своего боя: узкая полоса, приказы свободны, после боя — раунд: {size[1]}×{size[2]}`, function()
			Engine.serverTime = function(self: any): number
				return EPOCH + 160 + self.t -- бой идёт около 55 с и начинается раньше раунда
			end
			L.w, L.h = size[1], size[2]
			local e = L.game()
			local a, b = L.join(e, 1, { fights = 6, rung = 0, gen = 3 }, size[3]), L.join(e, 2)
			L.press(e, b, "story") -- второй тоже в бою, но занят своим
			L.press(e, a, "story")
			local S, Round = L.need(a, "State"), L.need(a, "Round")
			-- играет с первой секунды, как человек: пишет и жмёт верный приказ. Иначе бой уходит в третий раунд и не кончается к набору
			local touched, next_ = false, 0
			local function play()
				if e.t < next_ then
					return
				end
				next_ = e.t + 0.4
				if Stage.button(a, "prompt") and Stage.button(a, "send") and S.screen == "write" then
					a:type(Stage.button(a, "prompt"), "злой борщ")
					a:click(Stage.button(a, "send"))
				end
				local strip, d = Stage.button(a, "Strip"), L.need(a, "Arena").mine()
				for _, o in { "hit", "guard", "dodge" } do
					local x = Stage.button(a, "order-" .. o)
					if x and strip then
						touched = true
						t.truthy(strip.proxy.AbsolutePosition.Y + strip.proxy.AbsoluteSize.Y < x.proxy.AbsolutePosition.Y - 30, "полоса на приказах")
					end
					if x and d and o == (Fight.read(d.F, d.mine) or "hit") then
						a:click(x)
					end
				end
			end
			t.truthy(e:run(45, function(): boolean
				play()
				return Stage.button(a, "strip-yes") ~= nil
			end), "полоса")
			t.truthy(S.screen == "write" or S.screen == "fight")
			e:run(0.5)
			L.readable(a, "полоса")
			L.alone(a, "strip-yes")
			L.press(e, a, "strip-yes")
			e:run(0.5)
			t.truthy(Round.booked(), "записан")
			t.eq(Stage.button(a, "strip-yes"), nil)
			L.readable(a, "записан")
			t.truthy(e:run(110, function(): boolean
				play()
				return S.me.busy == "party"
			end), "пришёл в раунд: " .. k.texts(a))
			t.truthy(touched, "полосу видели вместе с приказами")
			t.truthy(e:run(4, function(): boolean
				return L.need(a, "Hud").page == "round"
			end), "страница раунда открылась сама")
			t.eq(Stage.button(a, "Strip"), nil)
			t.eq(Stage.errors(e), "")
			Engine.serverTime = real
			L.w, L.h = 844, 390
		end)
	end
	t.test("передумал — запись снята; первые бои полоса не трогает", function()
		local e, c, S, Hud, tell, sent = screen()
		local Strip = L.need(c, "Strip")
		S.stages = { [7] = { id = 7, place = 1, kind = "story", state = "write", till = S.now() + 20, round = 1, score = { 0, 0 }, sides = { { nick = "P1", ai = "claw", user = 1, ready = true }, { nick = "Капча", ai = "gpd", user = 0, bot = true } }, guess = { 0, 0 }, max = 5 } }
		S.screen = "write"
		local v = { n = 3, key = "fridge", text = Themes.list[3].text, state = "write", till = S.now() + 20, names = {}, users = {}, ready = {}, pairs = {}, fighters = {}, top = {}, voted = 0, max = 8, later = { { user = 1, nick = "P1" } }, more = true }
		local Round = L.need(c, "Round")
		Round.see(v)
		Strip.step()
		e:run(0.3)
		L.press(e, c, "strip-no")
		t.eq(sent[#sent], { "join", "party", false } :: any)
		v.later = {}
		S.me.gen = 1
		e:run(0.3)
		t.eq(Stage.button(c, "Strip"), nil)
	end)

	t.test("бой новичка на настоящем сервере: воли, шкалы, множителей и звезды нет до своих рубежей", function()
		Engine.serverTime = real
		for _, x in { { 0, 0, 0 }, { 3, 0, 0 }, { 8, 0, 0 }, { 9, 1, 0 }, { 11, 1, 1 } } do
			local e = L.game()
			local c = L.join(e, 1, { fights = math.max(1, x[1]), wins = 1, gen = 2, rung = 0 })
			local S = L.need(c, "State")
			if x[1] == 0 then
				S.me.fights = 0
			end
			L.press(e, c, "story")
			t.truthy(e:run(20, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end), "поле")
			e:run(0.6)
			c:type(Stage.button(c, "prompt"), "злой борщ")
			L.press(e, c, "send")
			t.truthy(e:run(30, function(): boolean
				return Stage.button(c, "order-hit") ~= nil
			end), "приказы")
			local text = k.texts(c)
			t.eq({ if count(c, "Will1") > 0 then 1 else 0, if count(c, "Meter") > 0 then 1 else 0 }, { x[2], x[3] }, `боёв {x[1]}`)
			t.eq(text:find("×", 1, true), nil, `боёв {x[1]}: {text}`)
			t.eq(count(c, "icon-star"), 0)
			if x[2] == 0 then
				t.eq(text:find("воля", 1, true), nil, `боёв {x[1]}: {text}`)
			end
		end
	end)
end
