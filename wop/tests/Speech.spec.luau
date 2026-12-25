--!strict
-- Как игрок пишет на самом деле: броски, опечатки, мемы.
local Lexicon = require("../src/shared/core/Lexicon")
local Recipe = require("../src/shared/Recipe")
local Shots = require("../src/shared/data/Shots") :: any
local Shot = require("../src/shared/core/Shot")

local function body(p: string): any
	return Recipe.build(Recipe.new(p)) :: any
end

return function(t: any)
	t.test("«кидает X» бросает X, а сам боец прежний", function()
		for _, x in {
			{ "собака кидает кости", "собака", "bone" }, { "собака кидается костями", "собака", "bone" }, { "a dog that throws bones", "dog", "bone" }, { "пицца кидается сыром", "пицца", "сыр" }, { "кот бросает бананы", "кот", "банан" },
			{ "снеговик кидает снежки", "снеговик", "snowball" }, { "penguin that throws snowballs", "penguin", "snowball" }, { "гном кидается золотом", "гном", "монет" }, { "granny throws shoes", "granny", "тапок" }, { "котик швыряет камни", "котик", "rock" },
			{ "пират стреляет ядрами", "пират", "cannonball" }, { "свинья кидается грязью", "свинья", "mud" }, { "хомяк плюётся семечками", "хомяк", "nut" }, { "рыцарь бросает мечи", "рыцарь", "меч" }, { "duck that shoots eggs", "duck", "яйц" }, { "клоун кидает торты", "клоун", "торт" },
		} do
			local f, plain = body(x[1]), body(x[2])
			local ok = false
			for _, m in f.moves do
				ok = ok or m.thing == x[3] and m.kind == "throw"
			end
			t.truthy(ok, `{x[1]}: не летит {x[3]}`)
			t.truthy(f.id == plain.id and f.mat == plain.mat and f.element == plain.element and f.second == plain.second, `{x[1]}: тело изменилось`)
			t.eq({ f.colors[1], f.colors[2] }, { plain.colors[1], plain.colors[2] }, x[1]) -- третий — случайные волосы
		end
	end)

	t.test("лазеры из глаз — луч, огонь — струя", function()
		for _, x in { { "робот стреляет лазерами из глаз", "electric" }, { "robot shooting lasers", "electric" }, { "дракон стреляет огнём", "fire" }, { "a cat that shoots rainbow", "light" } } do
			local ok = false
			for _, m in body(x[1]).moves do
				ok = ok or m.kind == "beam" and m.el == x[2] and m.thing ~= "rock"
			end
			t.truthy(ok, x[1])
		end
	end)

	t.test("у каждого слова-снаряда есть модель", function()
		for w, thing in Shots.words do
			t.truthy(Shot.look(thing), `{w}: {thing}`)
		end
	end)

	t.test("опечатки в длинных фразах и косвенных падежах", function()
		for _, x in {
			{ "я на диназавре с мичом", "я на динозавре с мечом" }, { "медветь с топором", "медведь с топором" }, { "рыцырь на лошаде", "рыцарь на лошади" }, { "кракадил", "крокодил" }, { "хамяк ниндзя", "хомяк ниндзя" }, { "бигимот с молатком", "бегемот с молотком" },
			{ "валшебник", "волшебник" }, { "сабака", "собака" }, { "ведмедь", "медведь" }, { "dagon with a swrod", "dragon with a sword" }, { "elefant", "elephant" }, { "skelaton on a hourse", "skeleton on a horse" }, { "penguen", "penguin" },
		} do
			local a, b = body(x[1]), body(x[2])
			t.truthy(not a.guess and a.id == b.id and a.mount == b.mount, `{x[1]}: {a.id} {tostring(a.mount)}`)
			t.eq(a.kit, b.kit, x[1])
		end
	end)

	t.test("где уверенности мало — вопрос без чужих имён, где всё ясно — молчим", function()
		local d: any = Lexicon.doubt("shrak")
		t.truthy(d and d.word == "shrak" and d.ru:match("^Это .+%?$") and d.en:match("^Is it an? .+%?$") and not d.ru:lower():find("shrek"), d and d.ru)
		t.truthy(not body(d.fixed).guess, d.fixed)
		for _, p in { "медведь с мечом", "собака кидает кости", "dragon on fire", "динозавр", "зюмбрик", "", "кот" } do
			t.eq(Lexicon.doubt(p), nil, p)
		end
	end)

	t.test("мемы узнаются и живут без чужих имён", function()
		local ALIEN = { "луффи", "luffy", "бист", "beast", "stalker" }
		for p, id in {
			["сталкер в противогазе"] = "сталкер", stalker = "сталкер", ["попит"] = "попит", ["pop it"] = "попит", ["симпл димпл"] = "попит", ["какашка"] = "какашк", poop = "какашк", luffy = "резинов-пират", ["луффи"] = "резинов-пират", mrbeast = "даритель", ["мистер бист"] = "даритель",
			["фокси"] = "лис", ["гренни"] = "бабушк", ["эль примо"] = "боксёр", ["тун тун сахур"] = "человек",
		} do
			local f = body(p)
			t.truthy(f.id == id and not f.guess, `{p}: {f.id}`)
			for _, m in f.moves do
				for _, bad in ALIEN do
					t.truthy(not m.name:lower():find(bad, 1, true) and not m.en:lower():find(bad, 1, true), `{p}: {m.name}`)
				end
			end
		end
	end)
end
