--!strict
-- Вид бойца из рецепта: модель, повадка, лицо, приём и рост переходят на собранного бойца. На бой не влияют (docs/DREAM.md).
-- Старый рецепт без вида читаем сами: паспорт из тех же слов у всех выходит одинаковый.
local Passport = require("@game/ReplicatedStorage/Shared/core/Passport") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe") :: any

export type Kind = { way: string, face: string, trick: string, size: string, dream: string? }
local Look = {}
local hidden: { [string]: boolean } = {}
local made: { [string]: Kind }, count = {}, 0

function Look.kind(r: any): Kind
	if r.way then
		return { way = r.way, face = r.face or "cheeky", trick = r.trick or "smash", size = r.size or "normal", dream = r.dream }
	end
	local key: string = r.prompt or ""
	local k = made[key]
	if not k then
		local ok, p = pcall(Passport.make, key)
		local new: Kind = if ok then { way = p.way :: string, face = p.face :: string, trick = p.power :: string, size = p.size :: string, dream = nil :: string? } else { way = "goof", face = "cheeky", trick = "smash", size = "normal", dream = nil :: string? }
		if count >= 60 then
			made, count = {}, 0
		end
		made[key], count = new, count + 1
		return new
	end
	return k
end
-- f — боец из Recipe.build: он общий на всю игру, поэтому вид пишем в копию
function Look.of(r: any, f: any): any
	local k, out = Look.kind(r), table.clone(f)
	out.way, out.face, out.trick, out.size, out.dream = k.way, k.face, k.trick, k.size, Look.wish(r)
	return out
end
-- боец из рецепта сразу со своим видом: карточка, база, рейд
function Look.build(r: any): any
	return Look.of(r, Recipe.build(r))
end
-- какая модель ему положена; на которую пожаловались, той нет
function Look.wish(r: any): string?
	local key: string? = r.dream
	return if key and not hidden[key] then key else nil
end
function Look.hide(key: string)
	hidden[key] = true
end
return Look
