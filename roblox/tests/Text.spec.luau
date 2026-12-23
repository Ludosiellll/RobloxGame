--!strict
local Config = require("../src/shared/core/Config")
local Layout = require("../src/shared/core/Layout")
local Text = require("../src/shared/core/Text")

return function(t: any)
	t.test("every line has both languages and at most five words", function()
		for _, key in Text.keys() do
			for _, lang in Text.languages do
				local line = Text.get(lang, key)
				local words = 0
				for word in string.gmatch(line, "%S+") do
					words += 1
					t.truthy(not string.find(word, "^%u%u%u+$"), `{key}: capitals in "{line}"`)
				end
				t.truthy(words >= 1 and words <= 5, `{key} {lang}: {words} words in "{line}"`)
			end
			t.truthy(Text.get("ru", key) ~= Text.get("en", key), `{key} is not translated`)
		end
	end)
	t.test("placeholders are the same in both languages", function()
		for _, key in Text.keys() do
			local function names(lang: string): { string }
				local out = {}
				for name in string.gmatch(Text.get(lang, key), "{(%w+)}") do
					table.insert(out, name)
				end
				table.sort(out)
				return out
			end
			t.eq(names("en"), names("ru"), key)
		end
	end)
	t.test("arguments, full language codes and unknown keys", function()
		t.eq(Text.get("en", "hint.gong", { have = 1, need = 2 }), "1 of 2")
		t.eq(Text.get("ru-ru", "hint.gong", { have = 1, need = 2 }), "1 из 2")
		t.eq(Text.get("de", "btn.take"), "Take")
		t.eq(Text.get(nil, "btn.take"), "Take")
		t.eq(Text.get("en", "no.such.key"), "no.such.key")
	end)
	t.test("the walrus is always polite: no shouting and no familiar forms", function()
		local familiar = { "ты", "тебя", "тебе", "твой", "твоя", "твоё", "твои", "вор", "воры" }
		for _, key in Text.keys() do
			if string.sub(key, 1, 4) ~= "say." then
				continue
			end
			for _, lang in Text.languages do
				local line = Text.get(lang, key)
				t.truthy(not string.find(line, "!", 1, true), `{key}: "{line}"`)
				for word in string.gmatch(line, "[^%s%.,%?]+") do
					t.truthy(not table.find(familiar, word), `{key}: "{line}"`)
				end
			end
		end
	end)
	t.test("frequent lines come in two or three variants, any of them can be asked by number", function()
		for _, key in { "alarm", "polite", "caught", "miss", "thanks" } do
			t.eq(Text.variants(`say.{key}`), 3, key)
		end
		for _, key in { "door", "again", "found", "shelf", "search", "yawn", "hiccup", "swallow", "free", "stun", "grabmiss", "favour.salt", "favour.key", "favour.cloth", "favour.pillow" } do
			t.eq(Text.variants(`say.{key}`), 2, key)
		end
		t.eq(Text.variants("say.tea"), 1)
		t.eq(Text.variants("say.nothing"), 0)
		t.truthy(Text.get("ru", "say.alarm.2") ~= Text.get("ru", "say.alarm.1"))
		t.eq(Text.get("ru", "say.alarm"), Text.get("ru", "say.alarm.1"), "no number: the first one")
		t.eq(Text.get("ru", "say.tea.1"), Text.get("ru", "say.tea"), "a single line answers to its number")
		t.eq(Text.get("ru", "say.nothing.2"), "say.nothing.2")
	end)
	t.test("everything the walrus asks for has a line, an arrow and a name", function()
		for _, f in Layout.favours do
			for _, key in { `say.favour.{f.id}`, `guide.favour.{f.id}`, `item.{f.id}` } do
				t.truthy(Text.variants(key) > 0, key)
			end
		end
		for _, key in { "btn.fetch", "btn.serve", "btn.pot", "guide.stairs", "guide.serve", "guide.pot", "guide.pepper", "say.sew", "say.late", "item.pepper" } do
			t.eq(Text.variants(key), 1, key)
		end
	end)
	t.test("every thing and level has a name", function()
		for _, it in Layout.loot do
			t.truthy(Text.get("ru", `item.{it.id}`) ~= `item.{it.id}`, it.id)
		end
		for i in Config.levels do
			t.truthy(Text.get("en", `level.{i}`) ~= `level.{i}`)
		end
	end)
end
