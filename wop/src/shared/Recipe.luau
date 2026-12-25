--!strict
-- По сети идёт не боец, а рецепт: слова и уровни. Боец из него у всех выходит одинаковый.
local Public = require("./core/Public")
local Rules = require("./core/Rules")
local Types = require("./Types")

export type Fighter = Rules.Fighter
local Recipe = {}

-- последние собранные бойцы: один и тот же рецепт нужен картинке, бою и карточке
local cache: { [string]: Fighter }, count = {}, 0
function Recipe.build(r: Types.Recipe): Fighter
	local code: number? = (r :: any).code -- число вместо незнакомых слов, если промпт чужой
	local me: boolean? = (r :: any).me -- боец — сам игрок («я с мечом»), слова «я» в чужом промпте нет
	local a = (r :: any).avatar -- вид игрока: только для «я»
	local key = `{r.prompt}\0{r.hint or ""}\0{code or ""}\0{me or ""}`
	if a then
		key ..= `\0{a.skin or ""}{a.hair or ""}\0{a.shirt or ""}\0{a.pants or ""}\0{a.style or ""}`
	end
	local f = cache[key]
	if not f then
		if count >= 200 then
			cache, count = {}, 0
		end
		f = Rules.fighter(Public.fighter(r.prompt, code, r.hint, me))
		if (f :: any).me then
			(f :: any).avatar = a
		end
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
