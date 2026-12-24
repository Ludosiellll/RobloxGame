--!strict
-- Что видят другие: только слова словаря, предлоги, артикли и союзы. Боец из показанного выходит тот же самый.
local fs = require("@lune/fs") :: any
local Lexicon = require("../src/shared/core/Lexicon") :: any
local Prompts = require("./Prompts") :: any
local Public = require("../src/shared/core/Public") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Text = require("../src/shared/core/Text") :: any

return function(t: any)
	t.test("узнанные слова и предлоги остаются, незнакомые — «…»", function()
		for from, to in {
			["огненный кот"] = "огненный кот",
			["Рыцарь с мечом и щитом"] = "Рыцарь с мечом и щитом",
			["Кот Зюзя с мечом"] = "Кот … с мечом",
			["зюмбрик"] = "…",
			["зюмбрик мумбрик кот"] = "… кот",
			["a big red dragon from hell"] = "a big red dragon from hell",
			["кот без шляпы"] = "кот без шляпы",
			["doggooo"] = "doggo",
			["T-Rex с пушкой"] = "T-Rex с пушкой",
			["my big dragon"] = "big dragon",
			[""] = "",
		} do
			t.eq(Public.text(from), to, from)
		end
	end)

	t.test("ни телефона, ни адреса, ни разговора", function()
		t.eq(Public.text("3 кота"), "три кота")
		t.eq(Public.text("2 dogs"), "two dogs")
		for _, p in { "dragon 89161234567", "кот 8 916 123 45 67", "два три два три три два", "кот к о т и к а в с", "call me 2 3 2 3", "сто десять три два", "a b c d e f", "5 6 7 8 9", "ten 2 three 3" } do
			local out = Public.text(p)
			t.truthy(not out:find("%d"), `{p} → {out}`)
			local n, letters, was = 0, 0, false
			for _, w in Text.tokens(out) do
				local x = Lexicon.parse(w)
				n += if x.count or x.traits[1] and x.traits[1].t.slot == "count" then 1 else 0
				local single = Text.len(w) == 1
				letters += if single and was then 1 else 0
				was = single
			end
			t.truthy(n <= 1 and letters == 0, `{p} → {out}`)
		end
		for _, w in { "ты", "я", "мой", "you", "me", "she", "они", "наш" } do
			t.eq(Public.text(`кот {w}`), "кот")
		end
	end)

	t.test("хвост знакомого слова не прячет чужое", function()
		for _, w in { "драконпривет", "крокодилвася", "медведьпишимне", "взрывпривет" } do
			for _, out in { Public.text(w), Public.patch(w) } do
				for _, bad in { "привет", "вася", "пиши" } do
					t.truthy(not out:find(bad, 1, true), `{w} → {out}`)
				end
			end
		end
		for _, w in { "дракончик", "слоновий кот", "крокодилище", "драконами" } do
			t.eq(Public.text(w), w)
		end
	end)

	t.test("повторный проход ничего не меняет; ни одного слова вне словаря", function()
		local all: { string } = {}
		local function walk(x: any)
			if type(x) == "string" then
				table.insert(all, x)
			elseif type(x) == "table" then
				for _, y in x do
					walk(y)
				end
			end
		end
		walk(Prompts)
		t.truthy(#all > 20)
		for _, p in all do
			local once = Public.text(p)
			t.eq(Public.text(once), once, p)
			t.eq(Public.patch(Public.patch(p)), Public.patch(p), p)
			t.eq(#Lexicon.parse(once).unknown, 0, `{p} → {once}`)
		end
	end)

	t.test("боец из показанного — тот же и у автора, и у зрителя", function()
		for _, p in { "огненный кот", "зюмбрик", "огненный зюмбрик", "кот Зюзя с мечом", "blorbo", "angry blorbo with a sword", "ледяной дракон", "Мурзик", "doggooo", "3 кота", "my cat you" } do
			local shown = Public.recipe(Recipe.new(p))
			t.eq(shown.prompt, Public.text(p))
			local a, b = table.clone(Recipe.build(Recipe.new(p))), table.clone(Recipe.build(shown))
			t.eq(a.name, Text.cut(p, 26))
			a.name, b.name, a.unknown, b.unknown = nil, nil, nil, nil
			t.eq(a, b, p)
		end
		t.eq(Recipe.build(Recipe.new("кот Зюзя")).unknown, "зюзя")
		t.eq(Recipe.build(Public.recipe(Recipe.new("кот Зюзя"))).unknown, "…")
	end)

	t.test("разные незнакомые слова — разные существа", function()
		local seen, n = {}, 0
		for _, p in { "зюмбрик", "мурзилла", "blorbo", "шмындрик", "фуфлыга", "квазик", "plimpo", "бумбасик" } do
			local f = Recipe.build(Public.recipe(Recipe.new(p)))
			t.truthy(f.guess, p)
			local key = `{f.plan} {f.colors[1]} {f.kit[1]} {f.kit[2]}`
			n += if seen[key] then 0 else 1
			seen[key] = true
		end
		t.truthy(n >= 7, `всего {n}`)
	end)

	t.test("дописка: слова эффектов видны, чужие нет, действие то же", function()
		for from, to in { ["щит"] = "щит", ["ракета Зюзя"] = "ракета …", ["shield"] = "shield", ["блямба"] = "…" } do
			t.eq(Public.patch(from), to, from)
			t.eq(Lexicon.patch(Public.patch(from)).kind, Lexicon.patch(from).kind, from)
		end
	end)

	t.test("служебные слова Lexicon здесь или показаны, или убраны, но не «…»", function()
		local here = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Public%.spec.*$", ""))
		local code = fs.readFile(here .. "src/shared/core/Lexicon.luau")
		for _, name in { "PREP", "HELD", "NOT", "FILL" } do
			local list = code:match(`local {name} = Text%.set%("(.-)"%)`)
			t.truthy(list, name)
			for w in (list :: string):gmatch("%S+") do
				if not w:match("^%d+$") then
					local out = Public.text(w)
					t.truthy(out == w or out == "" and name == "FILL", `{name}: {w} → {out}`)
				end
			end
		end
	end)

	t.test("годится ли слово для дождя и босса", function()
		t.eq(Public.whole("пельмень"), true)
		t.eq(Public.whole("зюзя"), false)
		t.eq(Public.whole("и"), false)
		t.eq(Public.whole("ты"), false)
	end)
end
