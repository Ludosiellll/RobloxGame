--!strict
-- Свалка на экранах раунда: выбор при созыве, две команды при наборе, итог с лучшим моментом и следующий раунд. Сервер — Melee.spec, сам бой проверяет показ боя.
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local Themes = require("../src/shared/data/Themes") :: any

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local NAMES = { "P1", "Дядя Витя Лишняя Деталь", "Kira_plays", "SleepyFox", "maxxx2014" }
	local USERS = { 1, 2, 3, 4, 5 }
	local SIDE = { 1, 2, 1, 2, 1 }
	local function count(c: any, name: string): number
		return #c:find(function(d: any): boolean
			return d.name == name
		end)
	end
	local function fighters(): { any }
		local out = {}
		for i, p in { "огромный злой крокодил в шляпе с мечом", "борщ", "кот космонавт", "лев", "сыр ниндзя", "робот повар", "акула с вилкой", "бабушка с половником" } do
			out[i] = { nick = NAMES[i] or `Бот {i}`, ai = "gem", kind = if i > 5 then "bot" elseif i == 4 then "ghost" else nil, user = USERS[i] or 0, p = p, team = (i - 1) % 2 + 1, win = i % 2 == 1, dealt = i * 20, down = i % 3 == 0 }
		end
		return out
	end
	local MOMENT = { i = 3, key = "last", n = 6, t = 1.2, ru = "Кот космонавт остался один против троих и устоял", en = "Space cat stood alone against three and held on" }
	local function screen(lang: string, more: any?): (any, any, any, (any, any?) -> (), any)
		local e = L.game()
		local c = L.join(e, 1, more, lang)
		local S, Round, Hud = L.need(c, "State"), L.need(c, "Round"), L.need(c, "Hud")
		local sent = {}
		S.go = function(...: any)
			table.insert(sent, { ... })
		end
		local function tell(m: any?, call: any?)
			local v: any = nil
			if m then
				local x = Themes.list[3]
				v = { kind = "brawl", n = 3, key = x.key, text = x.text, state = "sign", till = S.now() + 15, names = {}, users = {}, ready = {}, later = {}, pairs = {}, fighters = {}, top = {}, voted = 0, max = 8 }
				for key, y in m do
					v[key] = y
				end
			end
			S.yard = { phase = "calm", till = S.now() + 180, party = v, call = if call then { at = S.now() + (call.at or 0), till = S.now() + 170, n = 3 } else nil }
			Round.see(v)
			Round.check()
			Hud.draw(true)
			e:run(0.6)
		end
		return e, c, Hud, tell, sent
	end
	local function look(e: any, c: any, where: string)
		L.readable(c, where)
		L.inside(c, where)
		t.eq(Stage.errors(e), "")
	end

	for _, size in { { 844, 390 }, { 667, 375 }, { 1024, 768 }, { 3440, 1440 } } do
		for _, lang in { "ru-ru", "en-us" } do
			t.test(`свалка: {size[1]}×{size[2]} {lang}`, function()
				L.w, L.h = size[1], size[2]
				local yours = if lang == "ru-ru" then "Твоя команда" else "Your team"
				local e, c, Hud, tell, sent = screen(lang)
				-- созыв: одно из двух, по умолчанию пары
				tell(nil, {})
				Hud.open("round")
				e:run(0.4)
				look(e, c, "созыв")
				t.truthy(k.texts(c):find(if lang == "ru-ru" then "Свалка" else "Brawl", 1, true), "не путать с ареной Junkyard")
				L.press(e, c, "mode-brawl")
				look(e, c, "созыв свалки")
				L.alone(c, "round-call")
				L.press(e, c, "round-call")
				t.eq(sent[#sent][5], "brawl")
				L.press(e, c, "mode-pairs")
				L.press(e, c, "round-call")
				t.eq(sent[#sent], { "call", "party", false } :: any)
				Hud.back()
				-- набор: команд ещё нет, потом они есть
				tell({ names = NAMES, users = USERS, by = "Kira_plays" })
				Hud.open("round")
				e:run(0.4)
				look(e, c, "команд ещё нет")
				t.eq(count(c, "Seat"), 8, "восемь мест, пустые тоже видны")
				tell({ names = NAMES, users = USERS, side = SIDE, by = "Kira_plays" })
				look(e, c, "две команды")
				t.eq(count(c, "Team"), 2)
				t.eq(count(c, "Seat"), 8)
				t.truthy(k.texts(c):find(yours, 1, true))
				L.press(e, c, "round-leave")
				tell({ names = { "Ann" }, users = { 9 }, side = { 1 }, teams = { { ai = "gem" }, { ai = "deep" } } })
				Hud.open("round")
				e:run(0.4)
				look(e, c, "команды по ИИ")
				L.press(e, c, "round-join")
				-- сдал промпт: ждём и смотрим, с кем в команде
				tell({ state = "write", names = NAMES, users = USERS, ready = { 1, 3 }, side = SIDE })
				look(e, c, "ждём бой")
				t.eq(count(c, "Team"), 2)
				t.truthy(k.texts(c):find(yours, 1, true))
				-- бой рисует показ боя: страница не мешает
				tell({ state = "fight", names = NAMES, users = USERS, side = SIDE })
				t.eq(Hud.page, nil)
				-- итог открывается сам: момент крупно, команды, следующий раунд
				local done = { state = "done", names = NAMES, users = USERS, win = 1, moment = MOMENT, fighters = fighters() }
				tell(done, { at = 100 })
				t.eq(Hud.page, "round")
				look(e, c, "итог, перерыв")
				t.eq(count(c, "Moment"), 1)
				t.truthy(k.texts(c):find(if lang == "ru-ru" then MOMENT.ru else MOMENT.en, 1, true))
				t.eq(count(c, "Seat"), 8)
				t.eq(count(c, "Next"), 1, "сказано, когда следующий")
				tell(done, {})
				look(e, c, "итог")
				L.press(e, c, "round-next")
				t.eq(Hud.page, "round")
				t.truthy(Stage.button(c, "round-call"), "сразу к созыву")
				t.eq(L.need(c, "Round").mode, "brawl", "тот же вид раунда")
				L.w, L.h = 844, 390
			end)
		end
	end
	t.test("итог без момента и чужая победа: ничего не ломается", function()
		local e, c, Hud, tell = screen("ru-ru")
		tell({ state = "done", users = USERS, names = NAMES, win = 2, ai = "deep", fighters = fighters() }, {})
		look(e, c, "чужая победа")
		t.eq(count(c, "Moment"), 1, "вместо момента — самый полезный боец")
		L.press(e, c, "round-next")
		t.eq(Hud.page, "round")
	end)
end
