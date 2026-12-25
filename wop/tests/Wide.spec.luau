--!strict
-- Все страницы и экраны на очень широком (3440×1440), почти квадратном (1024×768) и телефонном экране: ничего не падает, кнопки на экране, текст читается.
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local L = LookKit(t)
	for _, size in { { 3440, 1440 }, { 1024, 768 }, { 844, 390 } } do
		local name = `{size[1]}×{size[2]}`
		t.test(`все страницы: {name}`, function()
			L.w, L.h = size[1], size[2]
			local e = L.game()
			local now = math.floor(e:serverTime())
			local c = L.join(e, 1, { train = { from = now - 100, till = now + 3000 }, prisoner = { p = "ледяной рыцарь король", ai = "gem", nick = "Kira", till = now + 30000 }, grudge = { p = "огненный дракон с мечом", nick = "maxxx2014", foe = "x", ai = "grok", till = now + 20000 } })
			local S, Hud = L.need(c, "State"), L.need(c, "Hud")
			local function look(where: string)
				e:run(0.5)
				L.readable(c, where)
				L.inside(c, where)
				t.eq(Stage.errors(e), "")
			end
			local function open(page: string, arg: any?)
				Hud.open(page, arg)
				e:run(0.3)
				t.eq(Hud.page, page)
				look(`{page} {arg or ""}`)
				Hud.back()
				e:run(0.2)
			end
			look("база")
			for _, x in L.PAGES do
				L.suit(S, x[1])
				open(x[1], x[2])
			end
			-- края: сезон в начале и в конце, пустой альбом, уроки, бесконечная лестница, полные списки
			for _, step in { 0, 1, 15, 29, 30 } do
				S.me.season = { n = 743, no = 1, key = "frost", name = "Холодный запуск", till = S.now() + 900000, points = step * 100, step = step, free = step, plus = 0, has = false, today = 0 }
				open("season")
			end
			S.me.rung = 48
			S.me.endless = { open = true, run = 7, top = 12, best = 15 }
			open("ladder")
			open("endless")
			local top = {}
			for i = 1, 20 do
				top[i] = { user = i, nick = `P{i}`, points = 200 - i }
			end
			S.week = { week = 1, till = S.now() + 200000, war = { gpd = 1240 }, top = top }
			S.endless = { season = 1, till = S.now() + 90000, top = top }
			open("week")
			open("endless")
			S.me.album = {}
			open("album")
			S.me.train, S.me.lessons = nil, { { key = "context", kind = "line", rarity = 1 }, { key = "haggle", kind = "perk", rarity = 2 }, { key = "climber", kind = "perk", rarity = 3 } }
			Hud.open("train")
			e:run(2.2)
			look("уроки")
			Hud.back()
			S.told("offer", { kind = "challenge", user = 3, nick = "SleepyFox", ai = "deep", till = S.now() + 18 })
			look("вызов")
			S.told("offer", { kind = "starter", key = "starter", price = 59 })
			e:run(1.2)
			look("набор")
		end)
		t.test(`выбор ИИ и промпт: {name}`, function()
			L.w, L.h = size[1], size[2]
			local e = L.game()
			local c = e:join({ name = "New", id = 5, locale = "ru-ru", touch = L.h < 500, viewport = Stage.Engine.Data.v2(L.w, L.h) })
			t.truthy(e:run(20, function(): boolean
				return Stage.button(c, "pick-deep") ~= nil
			end))
			e:run(1)
			L.readable(c, "выбор")
			L.inside(c, "выбор")
			L.press(e, c, "pick-deep")
			t.truthy(e:run(20, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end), "поле промпта")
			e:run(0.6)
			L.readable(c, "промпт")
			L.inside(c, "промпт")
			e:run(25) -- и сам бой до конца раунда
			t.eq(Stage.errors(e), "")
		end)
	end
end
