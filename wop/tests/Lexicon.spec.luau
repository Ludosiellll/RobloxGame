--!strict
-- Словарь: частые слова узнаются, кривые не роняют разбор, у каждого другого имени есть цель.
local Aliases = require("../src/shared/data/Aliases")
local Kits = require("../src/shared/data/Kits")
local Lexicon = require("../src/shared/core/Lexicon")
local Nouns = require("../src/shared/data/Nouns")
local Prompts = require("../tests/Prompts")
local Recipe = require("../src/shared/Recipe")
local Rules = require("../src/shared/core/Rules")
local Text = require("../src/shared/core/Text")
local Traits = require("../src/shared/data/Traits")
local Words = require("../src/shared/core/Words")

return function(t: any)
	local function body(s: string): string?
		local m = Lexicon.parse(s).main
		return m and m.id
	end
	local function has(s: string, id: string): boolean
		local p = Lexicon.parse(s)
		for _, x in p.traits do
			if x.t.id == id then
				return true
			end
		end
		for _, x in p.items do
			if x.id == id then
				return true
			end
		end
		return false
	end

	t.test("слитные русские слова не роняют разбор", function()
		t.eq(body("котопёс"), "кот")
		t.eq(body("слонопотам"), "слон")
		for _, w in { "щитоносец", "снегоход", "паровоз", "ёжикопёс", "мечерыба", "водопад", "ооооо", "еееееее", "ёёёё", "ъыьъыь", "самосвал", "рукожоп" } do
			t.truthy(utf8.len(Recipe.build(Recipe.new(w)).name), w)
		end
	end)

	t.test("любые знаки разбираются", function()
		local r = 1
		local set = { "a", "z", "о", "е", "ё", "п", "я", "щ", "7", " ", "-", "'", "🔥", "é", "中", "\u{200D}", "!", "ї", "к", "о", "т" }
		for _ = 1, 3000 do
			local s = ""
			for _ = 1, 1 + r % 14 do
				r = (r * 48271) % 2147483647
				s ..= set[r % #set + 1]
			end
			local f = Recipe.build(Recipe.new(s))
			t.truthy(utf8.len(f.name) and f.hp >= 80, s)
			Lexicon.patch(s)
		end
		for _, s in { "", " ", "\255\254", "\208", string.rep("кот ", 60), string.rep("щ", 200) } do
			Recipe.build(Recipe.new(s))
			Lexicon.patch(s)
		end
	end)

	t.test("не меньше 95 % частых слов узнано", function()
		local known, all, main = 0, 0, 0
		for _, s in Prompts do
			local p = Lexicon.parse(s)
			known += p.known
			all += p.known + #p.unknown
			main += if p.main then 1 else 0
		end
		t.truthy(#Prompts >= 400 and known / all >= 0.95 and main / #Prompts >= 0.95, `{known / all} {main / #Prompts}`)
	end)

	t.test("тело: по-английски последнее, по-русски первое, профессия уступает", function()
		for s, id in {
			["fire dragon"] = "дракон", ["cat with a sword"] = "кот", ["wizard frog"] = "лягуш", ["frog wizard"] = "лягуш", ["pirate with a cannon"] = "пират", ["cheese dragon"] = "дракон",
			["кот программист"] = "кот", ["робот учитель"] = "робот", ["директор школы"] = "учител", ["дракон из бумаги"] = "дракон", ["торнадо из ножей"] = "торнадо", ["sword"] = "меч", ["ice"] = "снежинк",
			["firedragon"] = "дракон", ["dargon"] = "дракон", ["doggooo"] = "собак", ["c4t"] = "кот", ["🔥🐉"] = "дракон", ["щит"] = "рыцар",
		} do
			t.eq(body(s), id, s)
		end
	end)

	t.test("признаки, вещи и отрицание", function()
		t.truthy(has("angry cat", "angry"), "angry")
		t.truthy(has("злой кот", "angry"), "злой")
		t.truthy(has("каменный кот", "stone") and has("stone cat", "stone"))
		t.truthy(has("кот с мечом", "меч") and has("cat with a sword", "меч"))
		t.truthy(not has("cat without sword", "меч") and not has("кот без меча", "меч"), "без меча")
		t.eq(Recipe.build(Recipe.new("two cats")).count, 2)
		t.eq(#Lexicon.parse("зюмбрик кот").unknown, 1)
		t.eq(Recipe.build(Recipe.new("зюмбрик кот")).guess, false)
		t.eq(Recipe.build(Recipe.new("зюмбрик")).guess, true)
		t.eq(body("зюмбрик"), nil)
		t.eq(Recipe.build(Recipe.new("зюмбрик", { hint = "кот" })).id, "кот")
	end)

	t.test("словарь большой, у каждой строки есть цель, каждая вещь нарисована", function()
		local n, seen = 0, {}
		for line in Aliases.text:gmatch("[^\n]+") do
			local to, list = line:match("^(.-): (.+)$")
			for k, x in (to :: string):split(" ") do
				t.truthy(Words.byId[x] or Words.look(x), `{x} в «{to}»`)
			end
			for w in (list :: string):gmatch("%S+") do
				if not seen[w] then
					seen[w] = true
					n += 1
				end
			end
		end
		t.truthy(n >= 1500, `слов {n}`)
		for e, w in Words.emoji do
			for part in w:gmatch("[^-]+") do
				t.truthy(Words.look(part), `{e} → {w}`)
			end
		end
		local slots: { [string]: number } = {}
		local orders = 0
		for _, x in Traits.all do
			slots[x.slot] = (slots[x.slot] or 0) + 1
			orders += if x.move then 1 else 0
			for _, k in x.kit do
				t.truthy((Kits :: any)[k], `нет вещи {k}`)
			end
			if x.color then
				t.truthy(x.color:match("^#%x%x%x%x%x%x$"), x.id)
			end
		end
		for _, x in Nouns do
			for _, k in x.kit do
				t.truthy((Kits :: any)[k], `нет вещи {k} у {x.id}`)
			end
			t.eq(body((x.stems[1]:gsub("%-", " "))), x.id)
		end
		t.truthy(#Nouns >= 296 and slots.mat >= 40 and slots.char >= 25 and orders >= 60 and slots.place >= 10, `{#Nouns} {slots.mat} {slots.char} {orders} {slots.place}`)
	end)

	t.test("дописка говорит, что будет", function()
		for s, kind in {
			["щит"] = "shield", ["shield"] = "shield", ["лечение"] = "heal", ["heal"] = "heal", ["rocket"] = "strike", ["лазер"] = "strike", ["grow"] = "grow", ["больше"] = "grow", ["faster"] = "speed", ["быстрее"] = "speed",
			["friends"] = "help", ["армия"] = "help", ["fire"] = "element", ["огонь"] = "element", ["sword"] = "strike", ["cat"] = "help", ["iron"] = "shield", ["зюмбрик"] = "hat", ["crown"] = "hat", ["wings"] = "speed",
		} do
			t.eq(Lexicon.patch(s).kind, kind, s)
		end
		t.eq(Lexicon.patch("fire").el, "fire")
		t.eq(Lexicon.patch("cat").body, "кот")
	end)

	t.test("разбор быстрее миллисекунды", function()
		local best = 1
		for _ = 1, 4 do -- машина занята другим: важна лучшая из попыток
			local at = os.clock()
			for _, s in Prompts do
				Rules.fighter(Lexicon.fromWords(s))
			end
			best = math.min(best, (os.clock() - at) / #Prompts)
		end
		t.truthy(best < 0.001, `{best}`)
		t.eq(Text.cut("котопёс", 3), "кот")
	end)
end
