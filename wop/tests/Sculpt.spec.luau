--!strict
-- Понято или угадано, и что лепить нейросети: parse().exact и parse().phrase.
local Lang = require("../src/shared/core/Lang")
local LangEn = require("../src/shared/data/LangEn") :: any
local LangRough = require("../src/shared/data/LangRough") :: any
local LangRu = require("../src/shared/data/LangRu") :: any
local Lexicon = require("../src/shared/core/Lexicon")
local Phrases = require("../tests/Phrases")
local Words = require("../src/shared/core/Words") :: any

return function(t: any)
	local function phrase(s: string): string?
		return Lexicon.parse(s).phrase
	end

	t.test("200 промптов: наше тело, лепка, бессмыслица", function()
		local n: { [string]: number } = {}
		for line in Phrases:gmatch("[^\n]+") do
			local want, text = line:sub(1, 1), line:sub(3)
			local p = Lexicon.parse(text)
			local got = if p.exact then "=" elseif p.phrase then "+" else "-"
			n[got] = (n[got] or 0) + 1
			t.truthy(got == want, `«{text}»: ждали {want}, вышло {got} ({p.phrase})`)
		end
		t.eq(n["="] + n["+"] + n["-"], 200)
	end)

	t.test("фраза: предмет и видимые свойства, без действий, имён и вещи в руках", function()
		for text, want in {
			["giant rusty saxophone"] = "giant rusty saxophone", ["saxofone"] = "saxophone", ["angry stapler with wings"] = "angry stapler", ["ржавый саксофон с мечом"] = "rusty saxophone",
			["большой ядерный реактор"] = "big nuclear reactor", ["зуб дракона"] = "dragon tooth", ["робот из сыра"] = "cheese robot", ["робот из магазина"] = "robot", ["a bowl of soup"] = "bowl of soup",
			["саксофоном"] = "saxophone", ["лампочек"] = "light bulb", ["чайничек"] = "small kettle", ["my sister's hair dryer"] = "hair dryer", ["fish and chips"] = "fish and chips", ["cat eating pizza"] = "cat", ["летучей мыши"] = "bat", ["rollercoaster"] = "roller coaster",
		} do
			t.eq(phrase(text), want)
		end
		for _, text in { "shrek with a sword", "шрек с мечом", "наруто", "asdfgh", "hagrid with a cat", "" } do
			t.eq(phrase(text), nil)
		end
	end)

	t.test("фраза не длиннее 60 знаков, строчная и латиницей", function()
		local long = "gigantic ancient radioactive transparent mechanical underwater "
		for _, text in { long .. long .. "saxophone", "огромный древний радиоактивный прозрачный механический подводный ядерный реактор из шоколада", "refrigerator dishwasher skyscraper helicopter locomotive typewriter" } do
			local s = phrase(text) :: string
			t.truthy(#s <= 60 and s:match("^[a-z][a-z %-]*$") ~= nil, s)
		end
		t.truthy((phrase(long .. long .. "saxophone") :: string):find("saxophone$") ~= nil)
	end)

	t.test("переводы пишутся так, как обещано серверу", function()
		for _, part in { "noun", "pair", "look" } do
			for _, line in LangRu[part] do
				for x in line:gmatch("%S+") do
					local en = x:match("=(.+)$")
					t.truthy(en ~= nil and en:match("^[a-z][a-z_%-]*$") ~= nil and #en < 40, x)
				end
			end
		end
	end)

	t.test("неточные записи есть в словаре", function()
		for _, line in LangRough.rough do
			for w in line:gmatch("%S+") do
				local f = if w:find("-", 1, true) then Words.phrase(w:split("-"), 1) else Words.look(w)
				t.truthy(f ~= nil, w)
			end
		end
	end)

	t.test("списки не тормозят: все буквы сразу — до 0,1 с, промпт — до 5 мс", function()
		local from = os.clock()
		for _, list in { LangEn.thing, LangEn.idea, LangEn.other, LangRu.noun, LangRu.other } do
			for c in list do
				Lang.word(c .. "zzzz")
			end
		end
		t.truthy(os.clock() - from < 0.1, `все буквы: {os.clock() - from}`)
		from = os.clock()
		for line in Phrases:gmatch("[^\n]+") do
			Lexicon.parse(line:sub(3))
		end
		t.truthy((os.clock() - from) / 200 < 0.005, `промпт: {(os.clock() - from) / 200}`)
	end)
end
