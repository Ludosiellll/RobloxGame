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
	t.test("every thing and level has a name", function()
		for _, it in Layout.items do
			t.truthy(Text.get("ru", `item.{it.id}`) ~= `item.{it.id}`, it.id)
		end
		for i in Config.levels do
			t.truthy(Text.get("en", `level.{i}`) ~= `level.{i}`)
		end
	end)
end
