--!strict
-- По сети идёт не боец, а рецепт: слова и уровни. Боец из него у всех выходит одинаковый.
local Lexicon = require("./core/Lexicon")
local Rules = require("./core/Rules")
local Types = require("./Types")

export type Fighter = Rules.Fighter
local Recipe = {}

-- последние собранные бойцы: один и тот же рецепт нужен картинке, бою и карточке
local cache: { [string]: Fighter }, count = {}, 0
function Recipe.build(r: Types.Recipe): Fighter
	local key = r.prompt .. "\0" .. (r.hint or "")
	local f = cache[key]
	if not f then
		if count >= 200 then
			cache, count = {}, 0
		end
		f = Rules.fighter(Lexicon.fromWords(r.prompt, r.hint))
		cache[key] = f
		count += 1
	end
	return f
end

-- рецепт бота или записи по одному промпту
function Recipe.new(prompt: string, more: any?): Types.Recipe
	local r: any = { prompt = prompt, ai = "gpd", nick = "", user = 0, bot = true, ghost = false, power = 1, accuracy = 0, heat = 0, patches = 3, seed = 0 }
	for k, v in more or {} do
		r[k] = v
	end
	return r
end

return Recipe
