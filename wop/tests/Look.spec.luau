--!strict
-- Крупно и просто: на телефоне 844×390 основной текст не мельче 20, пояснения (Note) не мельче 16, ничего не обрезано.
-- И новые экраны: выбор ИИ в два шага, лавка на базе, бой с другом, набор новичка один раз, сезон, карточки до покупки.
local Instances = require("../../roblox/tests/engine/Instances") :: any
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any
local Widths = require("../src/client/Widths") :: any

local FRIENDS = { [22] = true }
Instances.class("Player").IsFriendsWithAsync = function(_d: any, id: number): boolean
	return FRIENDS[id] == true
end

return function(t: any)
	local k = Kit(t)
	local OLD = {
		ai = "claw", gen = 6, tokens = 4310, shadow = 9, fights = 20, wins = 12, floors = 2, step = 60, rung = 7, cups = 5, bank = 800,
		slots = { ["1-compute-1"] = "c_tower", ["1-power-1"] = "w_panel" }, credits = { bossword = 1, bossback = 1, rain = 1 }, daily = { day = 0, streak = 3, gift = 0 },
		album = { { p = "огненный дракон с мечом", n = 5, w = 4, ai = "claw" }, { p = "сонный кот в шапке", n = 3, w = 2, ai = "claw" }, { p = "бабушка с половником", n = 6, w = 5, ai = "claw" } }, guards = { "огненный дракон с мечом" },
	}
	local function patch(): any
		return { ["src/shared/data/Ids.luau"] = function()
			return "return { double = 11, nightshift = 12, gold = 13, album = 14, skins = 15, finishers = 16, starter = 17, tokens1 = 18, tokens2 = 19, tokens3 = 20, train10 = 21, train60 = 22, train480 = 23, night2 = 24, bossback = 25, bossword = 26, rain = 27, gift = 28 } :: any"
		end }
	end
	local function game_(): any
		return Stage.new({ published = true, owns = {}, patch = patch() })
	end
	local function join(e: any, id: number, more: any?, lang: string?): any
		local d = table.clone(OLD) :: any
		for key, v in more or {} do
			d[key] = v
		end
		k.put(e, id, d)
		local c = e:join({ name = `P{id}`, id = id, locale = lang or "ru-ru", touch = true, viewport = Stage.Engine.Data.v2(844, 390) })
		t.truthy(e:run(20, function(): boolean
			return Stage.button(c, "story") ~= nil
		end), "база")
		e:run(0.6)
		return c
	end
	local function press(e: any, c: any, name: string)
		local b = Stage.button(c, name)
		t.truthy(b, `кнопка {name}: {k.texts(c)}`)
		c:click(b)
		e:run(0.4)
	end
	local function need(c: any, name: string): any
		return c.world:require(c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client[name], nil)
	end
	local function lines(s: string, size: number, style: string, w: number): number
		local n, line = 0, ""
		for _, part in s:split("\n") do
			n += 1
			line = ""
			for _, word in part:split(" ") do
				local try = if line == "" then word else line .. " " .. word
				if line ~= "" and Widths(try, size, style) > w then
					n += 1
					line = word
				else
					line = try
				end
				if Widths(line, size, style) > w + 2 then
					n += 99 -- слово шире места
				end
			end
		end
		return n
	end
	-- все видимые надписи: кегль и влезает ли
	local function readable(c: any, where: string)
		for _, d in c:find(function(d: any): boolean
			return d.desc.isa.TextLabel and #(d.proxy.Text :: string) > 0 and d.proxy.TextTransparency < 0.9
		end) do
			local p = d.proxy
			local s: string, size: number = p.Text, p.TextSize
			t.truthy(size >= (if d.name == "Note" then 16 else 20), `{where}: «{s}» — {size}`)
			local font = p.FontFace
			local style = if tostring(font.Family):find("Mono") then "mono" elseif font.Weight.Value >= 800 then "black" elseif font.Weight.Value >= 700 then "bold" else "body"
			local w, h = p.Size.X.Offset + p.Size.X.Scale * 9999, p.Size.Y.Offset + p.Size.Y.Scale * 9999
			if p.TextWrapped then
				local n = lines(s, size, style, w)
				t.truthy(n * size * 1.17 <= h + 6, `{where}: «{s}» не влезает: строк {n}, место {w}×{h}, кегль {size}`)
			else
				t.truthy(Widths(s, size, style) <= w + 3, `{where}: «{s}» обрезано: {math.floor(Widths(s, size, style))} > {w}`)
			end
		end
	end
	local function numbers(c: any): (number, string)
		local seen = {}
		for _, d in c:find(function(d: any): boolean
			return d.desc.isa.TextLabel
		end) do
			for x in (d.proxy.Text :: string):gsub("\u{A0}", ""):gmatch("%d[%d:,%.]*") do
				table.insert(seen, x)
			end
		end
		return #seen, table.concat(seen, " ")
	end

	local PAGES: { { any } } = {
		{ "menu" }, { "buy", "1-compute-1" }, { "buy", "2-compute-2" }, { "buy", "1-cool-1" }, { "buy", "1-decor-1" }, { "floor" }, { "train" }, { "train", "skills" }, { "night" }, { "album" }, { "ladder" }, { "daily" }, { "week" },
		{ "shop" }, { "shop", "double" }, { "cage" }, { "gift" }, { "codes" }, { "settings" }, { "looks" }, { "friends" }, { "season" }, { "dealer" },
	}
	for _, lang in { "ru-ru", "en-us" } do
		t.test(`страницы читаются на телефоне: {lang}`, function()
			local e = game_()
			local now = math.floor(e:serverTime())
			local c = join(e, 1, { train = { from = now - 100, till = now + 3000 }, prisoner = { p = "ледяной рыцарь король", ai = "gem", nick = "Kira", till = now + 30000 }, grudge = { p = "огненный дракон с мечом", nick = "maxxx2014", foe = "x", ai = "grok", till = now + 20000 } }, lang)
			local S, Hud = need(c, "State"), need(c, "Hud")
			S.week = { week = 1, till = S.now() + 200000, war = { gpd = 1240, claw = 1610, deep = 980, gem = 455, grok = 1377 }, top = { { user = 7, nick = "Kira_plays", points = 96 }, { user = 1, nick = "P1", points = 14 } } }
			S.me.season = { n = 743, no = 1, key = "frost", name = "Холодный запуск", till = S.now() + 900000, points = 740, step = 7, free = 7, plus = 0, has = false, today = 40 }
			e:run(0.5)
			readable(c, "база")
			for _, x in PAGES do
				Hud.open(x[1], x[2])
				e:run(0.8)
				t.eq(Hud.page, x[1])
				readable(c, `{x[1]} {x[2] or ""}`)
				if x[1] ~= "buy" and not (x[1] == "shop" and not x[2]) and x[1] ~= "dealer" then -- там цены
					local n, what = numbers(c)
					t.truthy(n <= 3, `{x[1]} {x[2] or ""}: чисел {n}: {what}`)
				end
				Hud.back()
				e:run(0.3)
			end
			S.me.lessons = { { key = "context", kind = "line", rarity = 1 }, { key = "haggle", kind = "perk", rarity = 2 }, { key = "climber", kind = "perk", rarity = 3 } }
			Hud.open("train")
			e:run(2.5)
			readable(c, "уроки")
			t.eq(Stage.errors(e), "")
		end)
		t.test(`поле промпта читается: {lang}`, function()
			local e = game_()
			local c = join(e, 1, nil, lang)
			press(e, c, "story")
			t.truthy(e:run(14, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end))
			e:run(0.6)
			readable(c, "промпт")
			local n, what = numbers(c)
			t.truthy(n <= 3, `чисел {n}: {what}`)
		end)
	end

	t.test("каждый урок, товар, глава и вещь влезают в свою карточку", function()
		local e = game_()
		for _, lang in { "ru-ru", "en-us" } do
			local c = join(e, if lang == "ru-ru" then 1 else 2, nil, lang)
			local S, Hud = need(c, "State"), need(c, "Hud")
			local Lessons = require("../src/shared/data/Lessons") :: any
			local all = {}
			for _, x in Lessons.list do
				table.insert(all, { key = if x.kind == "word" then "холодильник" else x.key, kind = x.kind, rarity = x.rarity, value = x.value or 5 })
			end
			for i = 1, #all, 3 do
				S.me.lessons = { all[i], all[i + 1] or all[1], all[i + 2] or all[2] }
				Hud.open("train")
				e:run(2.2)
				readable(c, "урок")
				S.me.next, S.me.lessons, S.me.train = S.me.lessons, nil, { from = S.now(), till = S.now() + 900 }
				Hud.open("train")
				e:run(0.5)
				readable(c, "урок впереди")
				Hud.back()
			end
			for key in S.me.goods do
				Hud.open("shop", key)
				e:run(0.3)
				readable(c, "товар " .. key)
			end
			for rung = 0, 47 do
				S.me.rung = rung
				Hud.open("ladder")
				e:run(0.15)
				readable(c, `ступень {rung}`)
			end
			Hud.back()
		end
	end)

	t.test("на базе не больше трёх чисел, лавка видна сразу и открывается", function()
		local e = game_()
		local c = join(e, 1)
		local n, what = numbers(c)
		t.truthy(n <= 3, `чисел {n}: {what}`)
		press(e, c, "shop")
		t.eq(need(c, "Hud").page, "shop")
		t.truthy(Stage.button(c, "goods-double"), "товары")
	end)

	t.test("выбор ИИ: пять карточек без терминов, подробности вторым шагом", function()
		for _, lang in { "ru-ru", "en-us" } do
			local e = game_()
			local c = e:join({ name = "New", id = 5, locale = lang, touch = true, viewport = Stage.Engine.Data.v2(844, 390) })
			t.truthy(e:run(20, function(): boolean
				return Stage.button(c, "pick-deep") ~= nil
			end))
			e:run(1)
			readable(c, "выбор")
			for _, key in { "gpd", "claw", "deep", "gem", "grok" } do
				local b = Stage.button(c, "pick-" .. key)
				t.truthy(b and b.props.Size.Y.Offset >= 52, key)
			end
			t.eq(numbers(c), 0)
			local function plain()
				for _, bad in { "шкал", "стычк", "джейл", "сбо", "jail", "meter", "clash", "glitch" } do
					t.eq(k.texts(c):lower():find(bad, 1, true), nil, bad)
				end
			end
			plain()
			press(e, c, "core-gem")
			readable(c, "подробности")
			plain()
			t.eq(Stage.button(c, "pick-deep"), nil)
			press(e, c, "all")
			t.truthy(Stage.button(c, "pick-deep"))
			press(e, c, "pick-deep")
			t.truthy(e:run(5, function(): boolean
				local me = need(c, "State").me
				return me ~= nil and me.ai == "deep"
			end))
		end
	end)

	t.test("бой с другом: друзья сверху, вызов одним нажатием; никого — зовём друга", function()
		local e = game_()
		local a = join(e, 1, { gen = 1, fights = 1, wins = 1, step = 2, rung = 0 })
		press(e, a, "friends")
		t.truthy(Stage.button(a, "invite"), "позвать друга")
		readable(a, "никого")
		local b, c = join(e, 21), join(e, 22)
		e:run(1.5)
		local rows = a:find(function(d: any): boolean
			return d.name:sub(1, 5) == "call-"
		end)
		t.eq(#rows, 2)
		table.sort(rows, function(x: any, y: any): boolean
			return x.proxy.AbsolutePosition.Y < y.proxy.AbsolutePosition.Y or x.proxy.AbsolutePosition.Y == y.proxy.AbsolutePosition.Y and x.proxy.AbsolutePosition.X < y.proxy.AbsolutePosition.X
		end)
		t.eq(rows[1].name, "call-22")
		readable(a, "список")
		press(e, a, "call-22")
		e:run(0.5)
		t.truthy(Stage.button(c, "accept"), "вызов дошёл")
		t.eq(Stage.button(b, "accept"), nil)
		readable(c, "вызов")
		c:click(Stage.button(c, "accept"))
		t.truthy(e:run(8, function(): boolean
			return Stage.button(a, "prompt") ~= nil and Stage.button(c, "prompt") ~= nil
		end), "бой начался")
	end)

	t.test("набор новичка: одно окно, «Не сейчас» закрывает навсегда", function()
		local e = game_()
		local c = join(e, 1)
		local S = need(c, "State")
		S.told("offer", { kind = "starter", key = "starter", price = 59 })
		e:run(1.2)
		t.truthy(Stage.button(c, "offer-buy"))
		local no = Stage.button(c, "offer-no")
		t.truthy(no and no.props.Size.Y.Offset >= 60 and no.props.Size.X.Offset >= 200, "крупный отказ")
		readable(c, "набор")
		press(e, c, "offer-no")
		t.eq(Stage.button(c, "offer-no"), nil)
		S.told("offer", { kind = "starter", key = "starter", price = 59 })
		e:run(1.5)
		t.eq(Stage.button(c, "offer-no"), nil)
	end)

	t.test("сезон с настоящего сервера открывается и считает дни", function()
		local e = game_()
		local c = join(e, 1)
		t.truthy(need(c, "State").me.season, "сервер прислал сезон")
		press(e, c, "menu")
		press(e, c, "menu-season")
		t.truthy(k.texts(c):find("дн.", 1, true), k.texts(c))
		t.eq(Stage.errors(e), "")
	end)

	t.test("сезон: тридцать ступеней, следующая награда и срок", function()
		local e = game_()
		local c = join(e, 1)
		local S = need(c, "State")
		S.me.season = { n = 743, no = 1, key = "frost", name = "Холодный запуск", till = S.now() + 9 * 86400 - 60, points = 1140, step = 11, free = 11, plus = 0, has = false, today = 40 }
		need(c, "Hud").open("season")
		e:run(0.8)
		readable(c, "сезон")
		local steps = {}
		local function walk(d: any)
			for _, x in d.children do
				if x.name:match("^step%-%d+$") then
					steps[x.name] = x
				end
				walk(x)
			end
		end
		walk(c.world.playerGui)
		k.has(c, "9 дн.")
		local at = steps["step-12"].proxy.AbsolutePosition.X - steps["step-12"].proxy.Parent.CanvasPosition.X -- движок тестов прокрутку не вычитает
		t.truthy(at > 0 and at < 800, `следующая ступень на экране: {at}`)
		for step = 0, 30 do -- любая ступень любого набора подписана и влезает
			for n = 742, 744 do
				S.me.season.n, S.me.season.step, S.me.season.points = n, step, step * 100
				need(c, "Hud").open("season")
				e:run(0.05)
				readable(c, `сезон {n}, ступень {step}`)
			end
		end
		for i = 1, 30 do
			t.truthy(steps["step-" .. i], `ступень {i}`)
		end
	end)

	t.test("вторая дорожка сезона и «Плюс» видны, только когда у «Плюса» есть номер", function()
		for _, sold in { false, true } do
			local o = patch()
			if sold then
				o["src/shared/data/Ids.luau"] = function()
					return `return \{ gold = 13, plus = "EXP-1" } :: any`
				end
			end
			local e = Stage.new({ published = true, owns = {}, patch = o })
			local c = join(e, 1)
			local Hud = need(c, "Hud")
			Hud.open("season")
			e:run(0.6)
			t.eq(Stage.button(c, "plus") ~= nil, sold, "кнопка второй дорожки")
			local locks = #c:find(function(d: any): boolean
				return d.name == "Second"
			end)
			t.eq(locks > 0, sold, "значки второй дорожки")
			Hud.open("shop")
			e:run(0.6)
			t.eq(Stage.button(c, "goods-plus") ~= nil, sold, "плюс в лавке")
			t.eq(Stage.errors(e), "")
		end
	end)

	t.test("бесконечная лестница: вход, доска, условие раунда видно до промпта", function()
		for _, lang in { "ru-ru", "en-us" } do
			local e = game_()
			local c = join(e, 1, { rung = 48, endless = { n = 0, run = 0, top = 0, best = 0 } }, lang)
			need(c, "Hud").open("ladder")
			e:run(0.4)
			readable(c, "вся лестница")
			press(e, c, "endless")
			t.eq(need(c, "Hud").page, "endless")
			local S = need(c, "State")
			S.me.endless = { open = true, run = 7, top = 12, best = 15 }
			S.endless = { season = 1, till = S.now() + 90000, top = { { user = 9, nick = "Kira_plays", points = 31 }, { user = 1, nick = "P1", points = 12 }, { user = 4, nick = "bober", points = 6 } } }
			need(c, "Hud").open("endless")
			e:run(0.5)
			readable(c, "без конца")
			local n, what = numbers(c)
			t.truthy(n <= 3, `чисел {n}: {what}`)
			k.has(c, "Kira_plays")
			press(e, c, "endless-go")
			t.truthy(e:run(14, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end), "бой начался")
			e:run(0.5)
			local s = S.own()
			t.truthy(s.endless and s.cond)
			t.truthy(c:find(function(d: any): boolean
				return d.name == "Cond"
			end)[1], "условие раунда")
			readable(c, "промпт с условием")
			t.eq(Stage.errors(e), "")
		end
	end)

	t.test("пороги как у сервера: друг после первого боя, очередь со второго поколения", function()
		local e = game_()
		for id, x in { { gen = 1, fights = 1 }, { gen = 2, fights = 9 } } do
			local c = join(e, id, x)
			t.truthy(Stage.button(c, "friends"))
			t.eq(Stage.button(c, "queue") ~= nil, id == 2)
		end
	end)

	t.test("кубок: время по часам игрока, во время кубка плашка так и называется", function()
		local e = game_()
		local c = join(e, 1)
		local S, Hud = need(c, "State"), need(c, "Hud")
		t.truthy(S.yard and S.yard.cup, "сервер прислал время кубка")
		Hud.open("week")
		e:run(0.5)
		t.truthy(k.texts(c):find("Субботний кубок", 1, true), k.texts(c))
		readable(c, "неделя с кубком")
		Hud.back()
		S.yard = { phase = "tour", till = S.now() + 60, cup = S.now(), tour = { cup = true, state = "sign", till = S.now() + 30, names = {}, pairs = {}, need = 2, round = 0, rule = "" } }
		Hud.draw(true)
		k.has(c, "Кубок")
	end)

	t.test("музыка: четыре темы от минуты, ночью своя, у финала своя", function()
		local e = game_()
		local c = join(e, 1)
		local Sound = need(c, "Sound")
		for _, name in { "calm", "fight", "night", "final" } do
			local cut = Sound.CUTS[name]
			t.truthy(cut[2] - cut[1] >= 60 and cut[2] - cut[1] <= 90, name)
		end
		local S = need(c, "State")
		S.yard = { phase = "calm", till = S.now() + 60 }
		t.eq(Sound.theme("calm"), "calm")
		t.eq(Sound.theme("hot"), "final")
		S.yard = { phase = "night", till = S.now() + 60 }
		t.eq({ Sound.theme("calm"), Sound.theme("fight") }, { "night", "fight" })
	end)

	t.test("доучить: до покупки видно три карточки, из лавки попадаешь туда же", function()
		local e = game_()
		local now = math.floor(e:serverTime())
		local c = join(e, 1, { train = { from = now - 100, till = now + 3000 } })
		local Hud = need(c, "Hud")
		Hud.open("train")
		e:run(0.8)
		for i = 1, 3 do
			t.truthy(Stage.button(c, "next-" .. i), `карточка {i}`)
		end
		t.truthy(Stage.button(c, "train60"), "доучить")
		Hud.back()
		Hud.open("shop", "train60")
		e:run(0.6)
		t.eq(Hud.page, "train")
	end)
end
