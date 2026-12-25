--!strict
-- Чему учит экран боя: подсказка верна, новое приходит по одному, надписи не лезут друг на друга, приём назван по бойцу.
local Duel = require("../src/shared/core/Fight") :: any
local Hand = require("./Hand") :: any
local Names = require("../src/client/Fight/Names") :: any
local N = require("../src/shared/data/Numbers") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

local ORDERS = { "hit", "guard", "dodge" }
local TEACH = { hit = true, guard = true, dodge = true, glitch = true, patch = true, jail = true }
local function match(s: number, teach: any): any
	local P = { "кот", "робот", "огненный дракон", "рыцарь с мечом", "ледяной волк", "слон", "призрак", "акула", "чайник", "ниндзя" }
	return { id = s, place = 1, kind = "story", seed = s * 17, round = 1, best = 1, score = { 0, 0 }, a = Recipe.new(P[s % 10 + 1], { bot = false, user = 1 }), b = Recipe.new(P[s * 7 % 10 + 1]), jail = {}, used = { {}, {} }, teach = teach }
end
-- текст кнопки целиком
local function text(b: any): string
	local out = {}
	for _, d in b:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(out, d.Text)
		end
	end
	return table.concat(out, " ")
end
local function fighting(fights: number?, o: any?): (any, any)
	local r = Ring.new()
	r.client().State.me.fights = fights
	local x: any = { a = "огненный рыцарь с мечом", b = "ледяной дракон" }
	for k, v in o or {} do
		x[k] = v
	end
	r.fight(x)
	assert(r.run(12, function()
		local d = r.client().Arena.mine()
		return d ~= nil and d.phase == "choose"
	end), "до приказа не дошли")
	r.run(0.3)
	return r, r.client().Arena.mine()
end
local function button(r: any, o: string): any
	return r.button("order-" .. o).proxy
end
local function named(r: any, name: string): number
	return #r.c:find(function(x: any)
		return x.name == name
	end)
end

type Box = { x0: number, y0: number, x1: number, y1: number, name: string, flies: boolean }
-- всё, что сейчас написано в мире: где это на экране
local function boxes(r: any): { Box }
	local T = r.client()
	local cam = r.c.world.workspace.proxy.CurrentCamera
	local out: { Box } = {}
	for _, x in T.Words.seen() do
		local p = cam:WorldToViewportPoint(x.p)
		local w, h = x.w, x.h
		if x.studs then -- размер таблички слова задан в стадах
			local k = cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * p.Z)
			w, h = w * k, h * k
		end
		table.insert(out, { x0 = p.X - w / 2 + x.dx, x1 = p.X + w / 2 + x.dx, y0 = p.Y - h / 2 - x.dy, y1 = p.Y + h / 2 - x.dy, name = x.text, flies = x.flies == true })
	end
	return out
end
local function clash(list: { Box }): string?
	for i, a in list do
		for k = i + 1, #list do
			local b = list[k]
			local w, h = math.min(a.x1, b.x1) - math.max(a.x0, b.x0), math.min(a.y1, b.y1) - math.max(a.y0, b.y0)
			if a.flies == b.flies and w > 6 and h > 6 then -- слово летит к бойцу треть секунды, с цифрами его не сверяем; краешек на один кадр не мешает
				return `«{a.name}» на «{b.name}»: {math.floor(w)}×{math.floor(h)}`
			end
		end
	end
	return nil
end

return function(t: any)
	local Lesson = Ring.new().client().Lesson
	local function clean(r: any)
		t.eq(Stage.errors(r.e), "")
	end
	t.test("подсвеченный ответ бьёт любой замах: врагу втрое больнее", function()
		for s = 1, 30 do
			for _, theirs in ORDERS do
				local F = Duel.new(match(s, TEACH))
				Duel.beat(F)
				F.tell[2], F.ask[2].order = theirs, theirs
				local before = { F.who[1].hp, F.who[2].hp }
				Duel.go(F, { { order = Duel.answer(F, 1) }, { order = theirs } })
				local me, foe = before[1] - F.who[1].hp, before[2] - F.who[2].hp
				t.truthy(foe > 8 and foe > me * 3, `против «{theirs}» отдал {me}, снял {foe}`)
			end
		end
	end)
	-- соперник первых боёв лестницы: Story.skill даёт ему 0,05–0,15
	t.test("кто первые бои жмёт подсвеченное, выигрывает; кто жмёт свой замах — нет", function()
		local won = { 0, 0 }
		for mode = 1, 2 do
			for s = 1, 60 do
				local F = Duel.new(match(s, TEACH))
				while not F.win do
					local b = Duel.beat(F)
					local mine = Duel.bot(F, 1, 0.1)
					if b.kind == "clash" then
						mine.order = if mode == 1 then Duel.answer(F, 1) or "hit" else F.tell[1]
					end
					Duel.go(F, { mine, Duel.bot(F, 2, 0.1) })
				end
				won[mode] += if F.win == 1 then 1 else 0
			end
		end
		t.truthy(won[1] >= 50, `по подсказке {won[1]} из 60`)
		t.truthy(won[1] > won[2] + 10, `по замаху {won[2]} из 60`)
	end)
	t.test("новое по одному: до десятого боя ничего лишнего, потом одна новость за раз", function()
		local was = 0
		for fights = 0, 40 do
			local x = Lesson.at(fights)
			t.eq(x.light, fights < 5)
			local n = (if x.will then 1 else 0) + (if x.meter then 1 else 0) + (if x.mult then 1 else 0)
			t.truthy(n - was <= 1 and n >= was, `бой {fights}`)
			t.eq(x.news ~= nil, n > was, `бой {fights}: новость ровно тогда, когда что-то появилось`)
			t.truthy(fights >= 9 or n == 0, `бой {fights}`)
			was = n
		end
		t.eq(was, 3)
		t.eq(Lesson.at(nil).mult, true)
	end)
	t.test("экран: светится ответ, правило на каждой кнопке, лишнего нет", function()
		local rule = { hit = "бьёт Обойди", guard = "гасит Бей", dodge = "проходит Закройся" }
		for _, fights in { 0, 4, 5, 9, 11, 13, 50 } do
			local r, d = fighting(fights)
			local pink = r.client().Ui.paintOf("main")
			local theirs = d.F.tell[2]
			for _, o in ORDERS do
				local b = button(r, o)
				if fights < 5 then -- пока светится ответ, на кнопке есть правило; потом только чем ударит
					t.truthy(text(b):find(rule[o], 1, true), text(b))
				else
					t.truthy(text(b):find(d.F.who[1].f.moves[o].name, 1, true) and not text(b):find(rule[o], 1, true), text(b))
				end
				t.eq(b.Cap.ImageColor3 == pink, fights < 5 and o == N.counter[theirs], `бой {fights}, {o}`)
				t.eq(text(b):find("сильнее", 1, true) ~= nil, fights >= 13 and o == d.F.tell[1], `бой {fights}, {o}: {text(b)}`)
			end
			t.eq(named(r, "Will1"), if fights >= 9 then 2 else 0, `воля, бой {fights}`)
			t.eq(named(r, "Meter"), if fights >= 11 then 2 else 0, `шкала, бой {fights}`)
			t.eq(named(r, "News"), if fights == 9 or fights == 11 then 1 else 0, `новость, бой {fights}`)
			clean(r)
		end
	end)
	t.test("светится ровно то, что велит ядро: и при «Маршрут перестроен», и когда замах скрыт", function()
		for _, key in { "reroute", "", "hide" } do
			local r = Ring.new()
			r.client().State.me.fights = 0
			r.fight({ a = "огненный рыцарь с мечом", b = "ледяной дракон", stay = true, force = if key == "reroute" then { { key = key, who = 1 } } else nil })
			local seen = 0
			r.run(40, function()
				local d = r.client().Arena.mine()
				if d and d.phase == "choose" and named(r, "order-hit") == 1 and d.n ~= seen then
					seen = d.n
					if key == "hide" then
						d.F.ask[2].order = nil
					end
					local want = Duel.answer(d.F, 1)
					r.client().Orders.show(r.client().Ui.layer("Fight", 6), d, d.beat, 844, 390)
					for _, o in ORDERS do
						local lit = button(r, o):FindFirstChild("Cap").ImageColor3 == r.client().Ui.paintOf("main")
						t.eq(lit, o == want, `{key} {o}, ядро: {want}`)
					end
				end
				return seen > 0 and d.F.clash > 4
			end)
			t.truthy(seen > 0)
			clean(r)
		end
	end)
	t.test("след стихии и вещи: каждый виден, назван один раз и уходит сам", function()
		local Effects = require("../src/shared/data/Effects") :: any
		for _, key in { "fire", "ice", "water", "electric", "nature", "metal", "dark", "light", "poison", "wind", "volley", "edge" } do
			local r, d = fighting()
			local T = r.client()
			local text = (if Effects.el[key] then Effects.el[key].say else Effects.gift[key]).ru
			T.Caption.clear()
			T.Play.one(d, { t = 0, k = "effect", who = 2, v = { key = key, by = 1, el = if Effects.el[key] then key else "fire", text = text } })
			local act = d.fx[`mark{key}2`]
			t.truthy(act, key)
			local said = false
			local gone = r.run(16, function()
				said = said or T.Caption.text() == text
				return said and (act.t >= act.dur or d.fx[`mark{key}2`] ~= act)
			end)
			t.truthy(said, `{key}: подпись`)
			t.truthy(gone, `{key}: след не ушёл`)
			clean(r)
		end
	end)
	t.test("бой с эффектами: урон следа на экране не раньше удара, здоровье не прыгает вверх", function()
		local seen = {}
		for _, a in { "огненный рыцарь с мечом", "ледяной дракон", "ядовитая змея", "робот с пистолетом" } do
			local r = Ring.new()
			r.fight({ a = a, b = "тёмный маг", seed = 4, stay = true })
			local low, bad = {}, nil :: string?
			r.run(70, function()
				local d = r.client().Arena.mine()
				for i, h in if d then d.hud else {} do
					for key in d.fx do
						if tostring(key):sub(1, 4) == "mark" then
							seen[key] = true
						end
					end
					if h.hp > (low[i] or math.huge) + 0.01 and not bad and h.hp - low[i] < 1 then
						bad = `{a}: {low[i]} → {h.hp}`
					end
					low[i] = h.hp
				end
				return d ~= nil and d.phase == "over"
			end)
			t.eq(bad, nil)
			clean(r)
		end
		t.truthy(next(seen), "эффекты в настоящем бою")
	end)
	t.test("добивание: ни одна надпись не ложится на другую и на полосы жизни", function()
		for _, pair in { { "огненный рыцарь с мечом", "ледяной дракон" }, { "кот", "очень злой деревянный пират с большим молотом" }, { "огромный робот с лазером", "мышь" }, { "рыцарь на акуле", "ниндзя верхом на драконе" } } do
			for _, size in { { 844, 390 }, { 390, 844 } } do
				local r = Ring.new({ w = size[1], h = size[2] })
				r.fight({ a = pair[1], b = pair[2], seed = 3, stay = true })
				local seen, bad, most = 0, nil :: string?, 0
				r.run(120, function()
					local d = r.client().Arena.mine()
					if d and d.n > 0 then
						local list = boxes(r)
						most = math.max(most, #list)
						if not bad then
							bad = clash(list)
							if bad then
								bad ..= ` на {math.floor(d.t * 10) / 10} с, {d.phase}`
							end
							for _, b in list do
								if not b.flies and b.y0 < r.client().Words.top * r.client().Ui.unit() and b.x1 > 0 and not bad then
									bad = `«{b.name}» на полосах`
								end
							end
						end
						seen += 1
					end
					return r.over
				end)
				t.truthy(seen > 100 and most > 0)
				t.eq(bad, nil, `{pair[1]} против {pair[2]}, {size[1]}×{size[2]}`)
				clean(r)
			end
		end
	end)
	t.test("подписи ждут очереди: одна за раз, под кнопками молчат, старьё не показывают", function()
		local r = fighting(50)
		local C = r.client().Caption
		C.clear()
		C.push("первая")
		C.push("вторая")
		r.run(0.3)
		t.eq(C.text(), nil) -- на экране кнопки
		r.press("order-hit")
		r.run(1, function()
			return C.text() ~= nil
		end)
		t.eq(C.text(), "первая")
		t.eq(named(r, "Caption") >= 1, true)
		r.run(1.4, function()
			return C.text() ~= "первая"
		end)
		t.eq(C.text(), "вторая")
		clean(r)
	end)
	t.test("легендарный приём назван по бойцу", function()
		local G = {
			["дракон"] = "дракона", ["кот"] = "кота", ["кошка"] = "кошки", ["птица"] = "птицы", ["пёс"] = "пса", ["лев"] = "льва", ["орёл"] = "орла", ["огурец"] = "огурца", ["щенок"] = "щенка",
			["волк"] = "волка", ["рыцарь"] = "рыцаря", ["конь"] = "коня", ["мышь"] = "мыши", ["лошадь"] = "лошади", ["медведь"] = "медведя", ["герой"] = "героя", ["чайник"] = "чайника",
			["змея"] = "змеи", ["фея"] = "феи", ["армия"] = "армии", ["солнце"] = "солнца", ["облако"] = "облака", ["чудовище"] = "чудовища", ["пришелец"] = "пришельца", ["кузнец"] = "кузнеца",
			["боец"] = "бойца", ["заяц"] = "зайца", ["муравей"] = "муравья", ["полицейский"] = "полицейского", ["пожарный"] = "пожарного", ["зомби"] = "зомби", ["торнадо"] = "торнадо", ["кенгуру"] = "кенгуру",
			["игрок"] = "игрока", ["хорёк"] = "хорька", ["огонь"] = "огня", ["гений"] = "гения", ["бабушка"] = "бабушки", ["черепаха"] = "черепахи", ["судья"] = "судьи", ["ёж"] = "ежа", ["пирожок"] = "пирожка",
			["молоток"] = "молотка", ["сок"] = "сока", ["домовой"] = "домового", ["время"] = "времени",
		}
		for word, want in G do
			t.eq(Names.of(word), want, word)
		end
		t.eq(Names.of("утки"), nil)
		t.eq(Names.of("dragon"), nil)
		local f = Recipe.build(Recipe.new("ледяной дракон"))
		t.eq(Names.legend(f, "дракон", "hit", "ice", "ru"), "Ледяной " .. Names.move[f.moves.hit.kind][1] .. " дракона")
		t.truthy(Names.legend(f, "dragon", "hit", "ice", "en"):find("^Dragon's Ice "))
		t.truthy(Names.legend(f, "утки", "hit", "fire", "ru"):find("^Огненный %S+.*: утки$"))
		for el in N.elements do
			t.truthy(Names.element[el], el)
		end
	end)
	t.test("у семейств тел разные сцены приёма, и каждая играется", function()
		local want = { flyer = "дракон", paws = "тигр", human = "рыцарь", thing = "чайник", giant = "огромный робот", swarm = "армия пчёл", sea = "акула", machine = "танк" }
		local seen: { [string]: boolean } = {}
		for kind, prompt in want do
			local r = Ring.new()
			r.fight({ a = prompt, b = "черепаха", state = "fight" })
			r.run(5)
			local T = r.client()
			local d = T.Arena.mine()
			t.eq(T.Bodies.kind(d.A[1]), kind, prompt)
			T.Play.legend(d, 1, { el = "ice", order = "hit", long = true, name = prompt }, 2.4)
			r.run(1.2)
			t.truthy(not seen[kind])
			seen[kind] = true
			r.run(3)
			clean(r)
		end
	end)
	t.test("две стойки: задира пританцовывает, спокойный стоит ровно", function()
		local r = Ring.new()
		r.fight({ a = "злой волк", b = "спокойный робот", state = "fight" })
		r.run(4)
		local d = r.client().Arena.mine()
		t.eq(d.A[1].stance, "hot")
		t.eq(d.A[2].stance, "calm")
		clean(r)
	end)
	t.test("рождение с изученным словом: 3★ цвет и звёзды, 4★ след стихии, 5★ своя сцена до двух секунд", function()
		-- промпт, ключ слова у сервера, род
		local list = {
			{ "ледяной дракон", "дракон", "beast" }, { "чайник с мечом", "чайник", "thing" }, { "врач", "врач", "human" }, { "злая пицца", "пицц", "food" }, { "танк", "танк", "tech" }, { "огонь", "огон", "element" },
		}
		for k, x in list do
			for _, n in if k == 1 then { 1, 2, 3, 4, 5 } else { 5 } do
				local r = Ring.new()
				r.fight({ a = x[1], b = "черепаха", stars = { [x[2]] = n }, scene = if n == 5 then x[2] else nil })
				local T = r.client()
				local L = T.Learned
				local scene, bigger, said, began, ended = nil :: any, 0, nil :: string?, nil :: number?, nil :: number?
				for kind, fn in L.scenes do
					L.scenes[kind] = function(...)
						scene, began = kind, r.e.t
						local move = fn(...)
						return function(...)
							ended = r.e.t
							move(...)
						end
					end
				end
				r.run(12, function()
					local d = T.Arena.mine()
					said = said or if (T.Caption.text() or ""):find("★") then T.Caption.text() else nil
					bigger = math.max(bigger, if d and d.birth then 1 else 0)
					return d ~= nil and d.phase == "choose"
				end)
				t.eq(bigger, 1)
				t.eq(scene, if n == 5 then x[3] else nil, `{x[1]} {n}★`)
				if n >= 3 then
					t.truthy(said and said:find(string.rep("★", n), 1, true), `{x[1]} {n}★: {said}`)
				else
					t.eq(said, nil)
				end
				if began and ended then
					t.truthy(ended - began <= 2.05, `{x[3]}: {ended - began} с`)
				end
				clean(r)
			end
		end
	end)
	t.test("телефон 844×390: в бою нет букв мельче 16, оба промпта на полосах видны целиком", function()
		for _, lang in { "ru-ru", "en-us" } do
			for _, a in { "кот", "очень злой деревянный пират с большим молотом" } do
				local r = Ring.new({ w = 844, h = 390, locale = lang })
				r.fight({ a = a, b = "ледяной дракон", stay = true })
				local Ui = r.client().Ui
				local small, wait, shown = {} :: { [string]: number }, 0, 0
				r.run(60, function()
					wait += 1
					if wait % 20 == 0 then
						for _, x in r.c:find(function(x: any)
							return x.desc.isa.TextLabel
						end) do
							local l = x.proxy
							local layer = l:FindFirstAncestorOfClass("ScreenGui")
							if layer and layer.Name == "Fight" and l.Text ~= "" and l.Visible then
								if l.TextSize < 16 then
									small[l.Text] = l.TextSize
								end
								if l.Parent.Name:sub(1, 3) == "Bar" and l.TextWrapped then
									shown += 1
									t.truthy(Hand.rows(l, l.Size.X.Offset) * l.TextSize * 1.02 <= l.Size.Y.Offset, `{l.Text}: {l.TextSize}`)
								end
							end
						end
					end
					local d = r.client().Arena.mine()
					return d ~= nil and d.phase == "over"
				end)
				t.truthy(shown > 4, "промпты на полосах")
				local list = {}
				for word, size in small do
					table.insert(list, `{word} — {size}`)
				end
				t.eq(table.concat(list, "; "), "", lang)
			end
		end
	end)
end
