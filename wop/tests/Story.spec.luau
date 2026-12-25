--!strict
local Ask = require("../src/shared/core/Ask") :: any
local Bosses = require("../src/shared/data/Bosses") :: any
local Factions = require("../src/shared/data/Factions") :: any
local Lexicon = require("../src/shared/core/Lexicon") :: any
local Lines = require("../src/shared/data/Lines") :: any
local Puzzles = require("../src/shared/data/Puzzles") :: any
local Story = require("../src/shared/data/Story") :: any
local Text = require("../src/shared/core/Text") :: any
local Themes = require("../src/shared/data/Themes") :: any
local Tours = require("../src/shared/data/Tours") :: any
local enStory = require("../src/shared/data/en/Story") :: any
local enLines = require("../src/shared/data/en/Lines") :: any
local enYard = require("../src/shared/data/en/Yard") :: any

return function(t: any)
	local function known(pair: { string }, where: string, bad: { string })
		for i, p in pair do
			local n = #Text.words(p)
			if n < 1 or n > 8 or Text.len(p) > 90 then
				table.insert(bad, `{where}: длина «{p}»`)
			end
			local x = Lexicon.parse(p)
			if not x.main then
				table.insert(bad, `{where}: «{p}» — тело не узнали`)
			end
			if (i == 1) == (p:match("^[%w%p ]+$") ~= nil) then
				table.insert(bad, `{where}: «{p}» не на том языке`)
			end
		end
	end
	t.test("лестница: 8 глав по 5 соперников и боссу, всё переведено, слова известны словарю", function()
		t.eq({ #Story.chapters, #Story.rungs }, { 8, 48 })
		local bad, keys, seen = {}, {}, {}
		for n, r in Story.rungs do
			t.eq(r.n, n)
			t.eq(r.boss, n % 6 == 0)
			t.truthy(not keys[r.key], r.key)
			keys[r.key] = true
			t.truthy(Factions[r.ai] and #r.prompts == 3)
			for _, p in r.prompts do
				known(p, r.key, bad)
				if seen[p[1]] then
					table.insert(bad, `повтор «{p[1]}»`)
				end
				seen[p[1]] = true
			end
			for _, s in { r.nick, r.who, r.before, r.win, r.lose } do
				t.truthy(s == "…" or enStory[s], s)
			end
		end
		for _, c in Story.chapters do
			t.truthy(enStory[c.name] and enStory[c.intro] and enStory[c.page])
		end
		t.eq(table.concat(bad, "\n"), "")
		t.eq(Story.at(0).n, 1)
		t.eq(Story.at(48).n, 1)
	end)
	t.test("реплики: 5 характеров, 8 поводов, 3 возраста, без повторов и с переводом", function()
		local seen = {}
		for _, ai in Factions.list do
			for _, kind in Lines.kinds do
				local list = Lines.all[ai][kind]
				t.eq(#list, 12)
				for _, s in list do
					t.truthy(not seen[s], s)
					seen[s] = true
					t.truthy(enLines[s] or enStory[s], s)
					t.truthy(Text.len(s) <= 130 and Text.len(enLines[s]) <= 140, `длинно: {s}`)
					t.eq(s:find("{w}", 1, true) ~= nil, enLines[s]:find("{w}", 1, true) ~= nil, s)
				end
			end
		end
		for i = 0, 20 do
			local a = Lines.pick("gem", "win", 1 + i, i / 21)
			t.truthy(Lines.pick("gem", "win", 1 + i, i / 21, a) ~= a)
		end
	end)
	t.test("60 заданий дня: образец подходит на обоих языках, враг сам под условие не годится случайно", function()
		t.eq(#Puzzles.list, 60)
		local bad, seen = {}, {}
		for i, p in Puzzles.list do
			known(p.foe, `враг {i}`, bad)
			known(p.sample, `образец {i}`, bad)
			for _, s in p.sample do
				if not Puzzles.fits(p, s) then
					table.insert(bad, `{i}: «{s}» не подходит под «{p.text}»`)
				end
			end
			t.truthy(not seen[p.text], p.text)
			seen[p.text] = true
			t.truthy(enStory[p.text] and enStory[p.hint], p.text)
		end
		t.eq(table.concat(bad, "\n"), "")
		local days = {}
		for d = 20000, 20059 do
			local _, i = Puzzles.today(d)
			t.truthy(not days[i])
			days[i] = true
		end
	end)
	t.test("темы общего раунда: не меньше 40, у каждой четыре годных бойца на двух языках, подсказка и перевод", function()
		local enParty = require("../src/shared/data/en/Party") :: any
		t.truthy(#Themes.list >= 40)
		local bad, seen = {}, {}
		for _, x in Themes.list do
			t.truthy(not seen[x.key] and enParty[x.text], x.key)
			seen[x.key] = true
			t.eq(#x.prompts, 4, x.key)
			for _, p in x.prompts do
				known(p, x.key, bad)
				for _, s in p do
					if not Ask.fits(x.ask, s) then
						table.insert(bad, `{x.key}: «{s}» мимо темы`)
					end
				end
			end
			t.eq((Themes.hint(x, "ru") == nil), x.ask.any == nil)
			t.eq((Themes.hint(x, "en") == nil), x.ask.any == nil)
		end
		t.eq(table.concat(bad, "\n"), "")
		t.eq({ Ask.fits({ any = { "food", "fire" } }, "робот"), Ask.fits({ any = { "food", "fire" } }, "дракон"), Ask.fits({ any = { "food" } }, "злой суп") }, { false, true, true })
	end)
	t.test("проверки ловят нарушения", function()
		for _, x in {
			{ { most = 2 }, "злой кот с мечом", false }, { { most = 2 }, "кот с мечом", true }, { { group = "food" }, "котёл", false }, { { group = "animal" }, "котлета", false },
			{ { group = "animal" }, "Коты", true }, { { none = { "fire" } }, "огненный кот", false }, { { none = { "fire" } }, "дракон", false }, { { same = true }, "кот", false },
			{ { same = true }, "big bad bear", true }, { { without = "о" }, "robot", false }, { { without = "о" }, "кот", false }, { { short = 4 }, "злой танк", true }, { { short = 4 }, "робот", false },
			{ { plain = true }, "ледяной кот", false }, { { group = "food" }, "", false }, { { tiny = true, group = "food" }, "маленький торт", true }, { { group = "sea" }, "акулёнок", true },
		} :: { any } do
			t.eq(Ask.fits(x[1], x[2]), x[3], x[2])
		end
	end)
	t.test("боссы и правила турнира: слабости проверяемы, у ботов хватает годных промптов", function()
		t.eq({ #Bosses.list, #Tours.rules }, { 8, 10 })
		local bad = {}
		for _, b in Bosses.list do
			known(b.prompt, b.key, bad)
			t.eq(#b.weak, 3)
			for _, s in { b.name, b.intro, b.half, b.dead, b.won, b.weak[1].say, b.weak[2].say, b.weak[3].say } do
				t.truthy(enYard[s], s)
			end
			for _, w in b.weak do
				Ask.fits(w.ask, "злой кот") -- группа слов существует
			end
		end
		for _, r in Tours.rules do
			t.eq(#r.prompts, 8, r.key)
			for _, p in r.prompts do
				known(p, r.key, bad)
				for _, s in p do
					if not Ask.fits(r.ask, s) then
						table.insert(bad, `{r.key}: «{s}» против правила`)
					end
				end
			end
		end
		for _, w in Tours.wishes do
			t.truthy(enYard[w.text] and Ask.fits(w.ask, w.sample[1]) and Ask.fits(w.ask, w.sample[2]), w.text)
		end
		t.eq(table.concat(bad, "\n"), "")
	end)
end
