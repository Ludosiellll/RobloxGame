--!strict
-- Карточки-слова: словарь их знает, русский согласован, подсказывают то, чего не хватает.
local Cards = require("../src/shared/Cards")
local Lexicon = require("../src/shared/core/Lexicon") :: any
local Rules = require("../src/shared/core/Rules") :: any
local Text = require("../src/shared/core/Text")
local Traits = require("../src/shared/data/Traits") :: any

return function(t: any)
	t.test("словарь знает каждую карточку на двух языках", function()
		for _, n in Cards.all.nouns do
			for _, w in { n[1], n[3] } do
				t.truthy(Lexicon.parse(w).main, `существо «{w}»`)
			end
		end
		for _, list in { Cards.all.adj, Cards.all.mood } do
			for _, a in list do
				for _, w in { Cards.agree(a, "м", "ru"), Cards.agree(a, "ж", "ru"), a[3] } do
					local p = Lexicon.parse(w .. (if Text.latin(w) then " cat" else " кот"))
					t.truthy(p.main and (#p.traits > 0 or Rules.elementOf(w)), `признак «{w}»`)
				end
			end
		end
		for _, g in Cards.all.gear do
			t.truthy(#Lexicon.parse("кот " .. g[1]).unknown == 0 and #Lexicon.parse("cat " .. g[2]).unknown == 0, `вещь «{g[1]}»`)
		end
		for _, p in Cards.all.patch do
			for _, w in { p[1], p[2] } do
				local ok = false
				for _, row in Traits.patches do
					for _, s in row.stems do
						ok = ok or Text.starts(w, s)
					end
				end
				t.truthy(ok, `дописка «{w}»`)
			end
		end
	end)
	t.test("в пустом поле — кого создать, дальше — какой он и с чем", function()
		for seed = 1, 60 do
			local list = Cards.deal("", "ru", seed)
			t.eq(#list, 5)
			t.eq(list[1].sub, "кто")
			local next = Cards.deal("акула", "ru", seed)
			t.eq(#next, 5)
			for _, c in next do
				t.truthy(c.sub ~= "кто")
				if c.front then
					t.truthy(c.text:match("ая$"), `акула и «{c.text}»`)
				end
			end
		end
	end)
	t.test("карточка встаёт туда, где слово звучит по-русски", function()
		local s = Cards.add("", { text = "кот", sub = "кто", front = false })
		s = Cards.add(s, { text = "с мечом", sub = "с чем", front = false })
		s = Cards.add(s, { text = "ледяной", sub = "из чего", front = true })
		t.eq(s, "ледяной кот с мечом")
	end)
	t.test("начал с признака — существа того же рода", function()
		for seed = 1, 40 do
			for _, c in Cards.deal("ледяная", "ru", seed) do
				t.eq(c.sub, "кто")
				local ok = false
				for _, n in Cards.all.nouns do
					ok = ok or n[1] == c.text and n[2] == "ж"
				end
				t.truthy(ok, `ледяная {c.text}`)
			end
		end
	end)
	t.test("одно слово дважды не предлагают", function()
		for seed = 1, 60 do
			local seen = {}
			for _, c in Cards.deal("злой кот с мечом", "ru", seed) do
				t.truthy(not seen[c.text] and c.text ~= "злой" and c.text ~= "с мечом", c.text)
				seen[c.text] = true
			end
		end
	end)
end
