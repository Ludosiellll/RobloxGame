--!strict
-- Вид игрока для промпта «я с мечом»: цвет кожи, а если их можно узнать — футболка, штаны и лысина. Собирает server/Avatar, рисует Rig (f.avatar).
local Lexicon = require("./Lexicon")
local Text = require("./Text")

export type Look = { skin: string?, hair: string?, shirt: string?, pants: string?, style: string? } -- цвета "#rrggbb"
local Avatar = {}
local STYLES = Text.set("short long bun curly mohawk tuft bald")

-- Снимок из сети или хранилища: остаются только знакомые поля.
function Avatar.clean(x: any): Look?
	if type(x) ~= "table" then
		return nil
	end
	local out: any = {}
	for _, key in { "skin", "hair", "shirt", "pants" } do
		local v = x[key]
		if type(v) == "string" and v:find("^#%x%x%x%x%x%x$") then
			out[key] = v:lower()
		end
	end
	out.style = if type(x.style) == "string" and STYLES[x.style] then x.style else nil
	return out
end

-- Боец — сам игрок: его вид, а пока вид неизвестен — пустая таблица (обычный человек). Другой боец — nil.
function Avatar.face(prompt: string, look: Look?): Look?
	return if Lexicon.parse(prompt).me then look or {} else nil
end

-- Промпт для записи: чужие слова убирает show (Public.text или фильтр), а «я» остаётся, иначе боец стал бы другим.
function Avatar.keep(prompt: string, show: (string) -> string): string
	if not Lexicon.parse(prompt).me then
		return show(prompt)
	end
	local rest = {}
	for w in prompt:gmatch("%S+") do
		if not Lexicon.parse(w).me then
			table.insert(rest, w)
		end
	end
	local mark = if prompt:find("%a") then "me" else "я"
	return if #rest == 0 then mark else `{mark} {show(table.concat(rest, " "))}`
end

return Avatar
