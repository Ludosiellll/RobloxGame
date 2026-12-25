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

	t.test("короткое слово внутри длинного не считается, страх не превращает в того, кого боятся", function()
		for _, x in {
			{ "кола с ментосом", "кол", "полиц" }, { "t rex with tiny arms that cant reach stuff", "динозавр", "жук" }, { "дракон но он розовый и боится мышей", "дракон", "мыш" }, { "лев который боится кошек", "лев", "кот" },
			{ "a dragon that is afraid of mice", "дракон", "мыш" }, { "giant scared of spiders", nil, "паук" }, { "кот который ненавидит собак", "кот", "собак" },
		} do
			local p = Lexicon.parse(x[1] :: string)
			t.truthy(p.main and (x[2] == nil or p.main.id == x[2]), `{x[1]}: {p.main and p.main.id}`)
			t.truthy(not p.second or p.second.id ~= x[3], `{x[1]}: лишнее {x[3]}`)
			t.truthy(body(x[1] :: string).tags.cat == nil or x[2] == "лев" or x[2] == "кот", x[1] :: string)
		end
		t.eq(body("дракон но он розовый и боится мышей").char, "coward")
		t.eq(body("скелет который ничего не боится").char, "brave")
		t.eq(body("медведь которого все боятся").char, "scary")
	end)

	t.test("гелик, рука и дорожная техника", function()
		for _, x in { { "гелик", "машин" }, { "гелендваген", "машин" }, { "рука", "длиннорук" }, { "a giant hand that slaps people", "длиннорук" }, { "огромная ладонь", "длиннорук" }, { "асфальтоукладчик", "экскаватор" }, { "дорожный каток", "экскаватор" }, { "бетономешалка", "экскаватор" }, { "road roller", "экскаватор" }, { "грейдер", "экскаватор" }, { "blox fruits luffy", "резинов-пират" } } do
			t.eq(body(x[1]).id, x[2], x[1])
		end
		local f = body("я на гелике")
		t.truthy(f.me and f.mount == "машин" and not f.guess)
	end)

	t.test("«кидается какашками»: у налёта есть вещь", function()
		for _, x in { { "злой хомяк который кидается какашками", "какаш" }, { "monkey that throws poop", "какаш" } } do
			local got
			for _, m in body(x[1]).moves do
				got = got or m.thing
			end
			t.eq(got, x[2], x[1])
			t.truthy(Shot.look(got), got)
		end
	end)

	t.test("шестьдесят детских фраз: главный — тот, о ком речь", function()
		local n = 0
		for text, id in ("мой брат на самокате=человек;капибара в ванне с уточкой=капибар;трёхглазый кот с крыльями=кот;учитель физры со свистком=учител;ледяной тираннозавр=динозавр;бутерброд с колбасой убийца=хлеб;кот космонавт на ракете=кот;пылесос который сосёт души=пылесос;дед мороз с автоматом=санта;золотая рыбка миллионер=рыб;дождевой червяк в короне=черв;чайник плюётся кипятком=чайник;осьминог играет на барабанах=кракен;маленькая но злая белка=белк;скелет на велосипеде=скелет;директор школы дракон=дракон;двухголовая овца=овц;шаурма ниндзя=шаурм;тётя из столовой с половником=девушк;бешеный огурец=огур;черепаха с пушкой на спине=черепах;дерево которое бегает=дерев;паук из шоколада=паук;телефон с разбитым экраном=телефон;принцесса с топором=королев;хомяк на танке=хомяк;привидение боится света=призрак;робот повар кидает блины=робот;лягушка в скафандре=лягуш;снеговик с огнемётом=снеговик;my little sister on a unicorn=девушк;a cat with laser eyes and a jetpack=кот;evil broccoli=морков;pizza delivery guy on a motorcycle=курьер;shark in a business suit=акул;chicken nugget knight=наггетс;zombie teacher with a giant pencil=учител;a snail that is super fast=улитк;robot dog made of gold=собак;wizard frog casting lightning=лягуш;two headed snake=змея;angry toaster shooting bread=тостер;baby dinosaur with a pacifier=динозавр;ninja turtle eating pizza=черепах;banana pirate ship=корабл;a cloud that rains tacos=облак;invisible elephant=слон;vampire bunny=кролик;fire truck with arms=грузовик;dad with a grill=пап;penguin riding a polar bear=пингвин;a broken vending machine=холодильник;cactus who wants a hug=кактус;alien cow from mars=коров;sleepy sloth with a pillow=зверь;monster made of trash bags=монстр;skibidi hamster=хомяк;ghost afraid of the dark=призрак;a sword that is alive=меч;blue slime king=король-слиз"):gmatch("([^=;]+)=([^;]+)") do
			n += 1
			local f = body(text)
			t.eq(f.id, id, text)
			t.truthy(f.count == 1 or f.count == nil, text)
		end
		t.eq(n, 60)
		t.eq(body("трёхглазый кот с крыльями").eyes, 3)
	end)
end
