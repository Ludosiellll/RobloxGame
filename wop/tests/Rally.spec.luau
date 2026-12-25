--!strict
-- Созвать раунд, выбрать тему, играть без базы: вид по готовым письмам. На настоящем сервере — Booked.spec.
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

	for _, size in { { 844, 390 }, { 667, 375 }, { 1024, 768 }, { 3440, 1440 } } do
		for _, lang in { "ru-ru", "en-us" } do
			t.test(`созвать раунд: {size[1]}×{size[2]} {lang}`, function()
				L.w, L.h = size[1], size[2]
				local e, c, S, Hud, tell, sent = screen(lang)
				tell({ n = 3 })
				if L.w > 700 then
					L.alone(c, "rally")
					look(e, c, "плашка")
					L.press(e, c, "rally")
				else -- тесно: вход остаётся на странице «С другом»
					Hud.open("friends")
					L.press(e, c, "rally")
				end
				t.eq(Hud.page, "round")
				look(e, c, "созвать")
				t.truthy(count(c, "Chip") >= 3, "темы-примеры")
				L.press(e, c, "round-call")
				t.eq(sent[#sent], { "call", "party", false } :: any)
				-- один живой: прямо сказано, с кем игра
				tell({ n = 1 })
				look(e, c, "один")
				L.press(e, c, "round-call")
				t.eq(sent[#sent], { "call", "party", true } :: any)
				L.need(c, "Round").past = { text = Themes.list[3].text, fighters = { { p = "акула с вилкой", ai = "gem" }, { p = "злой борщ в шляпе", ai = "claw" }, { p = "сыр ниндзя", ai = "grok" } } }
				Hud.draw(true)
				look(e, c, "прошлый раунд")
				t.truthy(count(c, "Past") >= 2 or L.h < 380 and count(c, "Chip") > 2, "прошлые бойцы")
				L.need(c, "Round").past = nil
				-- нельзя: сказано когда, кнопка не шлёт
				local n = #sent
				for _, y in { { n = 2, at = 80 }, { phase = "boss" }, { phase = "calm" }, { phase = "tour" }, { phase = "night" } } :: { any } do
					tell(y)
					look(e, c, "нельзя " .. (y.phase or "перерыв"))
					t.eq(count(c, "Why"), 1)
					L.press(e, c, "round-call")
				end
				t.eq(#sent, n)
				Hud.back()
				tell({ n = 2, at = 80 })
				if L.w > 700 then
					look(e, c, "перерыв на базе")
				end
				L.w, L.h = 844, 390
			end)
		end
		t.test(`своя тема и гость: {size[1]}×{size[2]}`, function()
			for _, lang in { "ru-ru", "en-us" } do
				L.w, L.h = size[1], size[2]
				local e, c, S, Hud, tell, sent = screen(lang)
				S.me.goods.theme = { price = 79 }
				tell({ n = 2 })
				Hud.open("round")
				e:run(0.5)
				look(e, c, "без товара")
				L.press(e, c, "round-theme")
				t.eq(sent[#sent], { "shop", "theme" })
				S.me.credits = { theme = 1 }
				Hud.open("round", "themes")
				e:run(0.5)
				look(e, c, "темы")
				t.eq(#c:find(function(d: any): boolean
					return d.name:sub(1, 6) == "theme-"
				end), #Themes.list)
				L.press(e, c, "theme-useless")
				look(e, c, "тема выбрана")
				L.press(e, c, "round-call")
				t.eq(sent[#sent], { "call", "party", false, "useless" } :: any)
				Hud.back()
				S.me.guest, S.mine, S.me.gen = true, nil, 2
				S.me.step = 60
				S.me.wins = 9
				Hud.draw(true)
				e:run(0.4)
				look(e, c, "гость на базе")
				L.press(e, c, "goal")
				t.eq(Hud.page, "guest")
				look(e, c, "гость")
				L.press(e, c, "guest-friends")
				t.eq(Hud.page, "friends")
				look(e, c, "друзья гостя")
				Hud.open("guest")
				e:run(0.4)
				t.eq(Hud.page, "guest")
				S.me.guest = nil -- место освободилось
				e:run(0.4)
				t.eq(Hud.page ~= "guest", true)
				L.w, L.h = 844, 390
			end
		end)
	end

end
