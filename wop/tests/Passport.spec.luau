--!strict
-- Паспорт бойца: слова игрока не теряются, чужих имён в описании нет, списки значений — из docs/DREAM.md.
local Heroes = require("../src/shared/core/Heroes")
local Lang = require("../src/shared/core/Lang")
local Words = require("../src/shared/core/Words") :: any
local Phrases = require("../tests/Phrases") :: any
local Passport = require("../src/shared/core/Passport")
local Swap = require("../src/shared/data/LangSwap") :: any

local function set(list: { string }): { [string]: boolean }
	local out = {}
	for _, w in list do
		out[w] = true
	end
	return out
end
local WAYS, FACES, POWERS, SIZES = set(Passport.WAYS), set(Passport.FACES), set(Passport.POWERS), set(Passport.SIZES)
local KINDS = set({ "person", "beast", "winged", "car", "thing" })
local function has(form: string, word: string): boolean
	return (" " .. form .. " "):find("%f[%w]" .. word .. "%f[%W]") ~= nil
end

return function(t: any)
	t.test("всё видимое из фразы доходит до описания", function()
		for text, words in {
			["трусливый холодильник, который кидается льдом"] = "cowardly refrigerator ice", ["бабушкин диван"] = "floral sofa", ["жаба на велике"] = "frog riding bicycle", ["самурай с огненными волосами"] = "samurai fiery hair",
			["сырник с ракетницей"] = "pancake rocket launcher", ["шаурма"] = "shawarma", ["моя училка по математике"] = "math teacher lady", ["самый сильный в мире"] = "strong superhero", ["робот из мусора"] = "robot trash", ["корова с крыльями"] = "cow wings",
			["унитаз с ногами"] = "toilet legs", ["волк в овечьей шкуре"] = "wolf sheep costume", ["каторый стриляет лазирами робот"] = "robot laser", ["злобная сасиска"] = "angry sausage", ["дракон с тремя головами"] = "dragon three heads",
			["fire breathing dragon riding a skateboard"] = "fire dragon riding skateboard", ["banana in a top hat"] = "banana top hat", ["a robot made of cheese"] = "robot cheese", ["stone golem covered in moss"] = "stone golem moss", ["fridge full of snakes"] = "fridge snakes",
		} :: { [string]: string } do
			local form = Passport.make(text, 1).form
			for w in words:gmatch("%S+") do
				t.truthy(has(form, w), `«{text}» → {form}: нет «{w}»`)
			end
		end
	end)

	t.test("действие идёт в силу и повадку", function()
		t.eq(Passport.make("трусливый холодильник, который кидается льдом").power, "ice")
		t.eq(Passport.make("трусливый холодильник, который кидается льдом").face, "coward")
		t.eq(Passport.make("cat that shoots lightning").power, "lightning")
		t.eq(Passport.make("танцующий кактус").way, "acrobat")
		t.eq(Passport.make("гитарист").power, "sound")
	end)

	t.test("одно тело с нарисованными глазами: лицо своё", function()
		for _, text in { "акула", "жаба на велике", "паук", "бабушка на скейте" } do
			local p = Passport.make(text)
			t.eq(p.kind, "thing", text)
			t.eq(p.face, "own", text)
			t.truthy(not p.form:find("blank face"), p.form)
		end
		t.truthy(Passport.make("банан на велике").face ~= "own")
	end)

	t.test("вид бойца", function()
		for text, kind in { ["кот"] = "beast", ["кот в костюме"] = "person", ["дракон"] = "winged", ["голубь"] = "winged", ["повар"] = "person", ["стул"] = "thing", ["стул с ногами"] = "person", ["гоночная машина"] = "car", ["toaster"] = "thing", ["hot dog"] = "thing" } :: { [string]: string } do
			t.eq(Passport.make(text).kind, kind, text)
		end
	end)

	t.test("известные имена: падежи, ошибки, добавки", function()
		for text, id in {
			["халк"] = "hulk", ["баба яга"] = "yaga", ["бабу ягу"] = "yaga", ["кощей бессмертный"] = "koschei", ["чилавек паук"] = "spiderman", ["бетмен"] = "batman", ["толстый наруто в костюме банана"] = "naruto", ["spidermen"] = "spiderman", ["граф дракула"] = "dracula", ["зевс"] = "zeus", ["медуза горгона"] = "medusa",
		} :: { [string]: string } do
			t.eq(Passport.make(text).hero, id, text)
		end
		local p = Passport.make("толстый наруто в костюме банана")
		t.truthy(has(p.form, "fat") and has(p.form, "banana") and has(p.form, "spiky"), p.form)
		t.eq(Passport.make("flash drive").hero, nil)
		t.eq(Passport.make("гора").hero, nil)
	end)

	t.test("в описании нет ни одного имени из списков", function()
		Heroes.at({ "x" }, 1)
		local count = 0
		for _, h in Heroes.all do
			count += 1
			t.truthy(WAYS[h.way] and FACES[h.face] and POWERS[h.power] and SIZES[h.size] and KINDS[h.kind], h.id)
			t.truthy(Words.byId[h.body] ~= nil, `{h.id}: нет тела {h.body}`)
			t.truthy(#h.form <= 230, `{h.id}: длинно`)
			t.truthy(not h.form:find("logo") and not h.form:find("emblem") and not h.form:find("no legs") and not h.form:find("no arms"), h.id)
			local ws = h.form:lower():gsub("[^%w%-]", " "):split(" ")
			for i, w in ws do
				local f = if w ~= "" then Heroes.at(ws, i) else nil
				if f and f.hero and not Lang.word(w) then
					error(`{h.id}: в описании имя «{w}»`)
				end
			end
		end
		t.truthy(count >= 250, tostring(count))
	end)

	t.test("живой человек — обычный боец по занятию", function()
		for _, text in { "месси", "elon musk", "дональд трамп", "mrbeast" } do
			local p = Passport.make(text)
			t.eq(p.hero, nil)
			t.eq(p.kind, "person")
			t.truthy(p.sure)
			for w in text:gmatch("%S+") do
				t.truthy(not has(p.form, w), p.form)
			end
		end
	end)

	t.test("любой промпт даёт годный паспорт, одинаковый каждый раз", function()
		local list = { "", " ", "фыва", "asdkjh", "🔥🐸", "1000", "и", "с", "the", "🙂", string.rep("огромный дракон ", 30), "ящик с эмодзи 🎸" }
		for x in (Phrases :: string):gmatch("[=+%-] ([^\n]+)") do
			table.insert(list, x)
		end
		for _, text in list do
			if type(text) == "string" then
				for _, level in { 1, 5, 10 } do
					local p = Passport.make(text, level)
					t.truthy(WAYS[p.way] and FACES[p.face] and POWERS[p.power] and SIZES[p.size] and KINDS[p.kind], text)
					t.truthy(#p.form <= Passport.LIMIT and #p.form > 20 and not p.form:find("[^\32-\126]"), `{text}: {p.form}`)
					t.truthy(p.key:match("^d%x+$") ~= nil)
					t.eq(Passport.make(text, level).form, p.form)
					if p.kind ~= "thing" and p.kind ~= "car" then
						local own = p.form:gsub("blank face without eyes and mouth", "")
						t.truthy(not has(own, "eyes") and not has(own, "mouth") and not has(own, "teeth"), own)
					end
					t.truthy(not p.form:find("no legs") and not p.form:find("no arms"), p.form)
				end
			end
		end
	end)

	t.test("прокачка только добавляет", function()
		for _, text in { "злой кактус в шляпе", "толстый наруто в костюме банана", "дракон", "школьник с рюкзаком", "гоночная машина" } do
			local low, high = Passport.make(text, 1), Passport.make(text, 10)
			for part in low.form:gmatch("[^,]+") do
				t.truthy(high.form:find(part, 1, true) ~= nil, `{text}: пропало «{part}»`)
			end
			t.truthy(#high.form > #low.form)
			t.eq(high.way .. high.face .. high.power .. high.size, low.way .. low.face .. low.power .. low.size)
		end
	end)

	t.test("слова, которые Roblox путает с чужими именами", function()
		for w in Swap.words do
			local form = Passport.make(`{w} with a crown`).form
			if w == "toad" then
				t.truthy(has(form, "frog"), form)
				t.truthy(not has(form, "toad"), form)
			end
		end
		t.truthy(not has(Passport.make("жаба").form, "toad"))
		t.truthy(not has(Passport.make("a toad").form, "toad"))
	end)

	t.test("незнакомое разное, а не одно и то же", function()
		local seen, n = {}, 0
		for _, w in { "фыва", "цукен", "ячсмит", "qwerty", "zzxxq", "бырвалг", "пщщщ", "ололо", "мяумурр", "жжжук" } do
			local p = Passport.make(w)
			if not seen[p.form] then
				seen[p.form] = true
				n += 1
			end
		end
		t.truthy(n >= 5, tostring(n))
		t.truthy(not Passport.make("фыва").sure)
	end)

	t.test("наружу слова игрока не идут", function()
		local look: any = Passport.look(Passport.make("кот на велике"))
		t.eq(look.form, nil)
		t.eq(look.hero, nil)
	end)
end
