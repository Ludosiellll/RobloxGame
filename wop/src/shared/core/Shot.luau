--!strict
-- Модель летящей вещи по ключу thing: сетки из data/Kit с готовыми цветами. Одна и та же для ядра, экрана и тестов.
local Kits = require("../data/Kits") :: { [string]: any }
local Shots = require("../data/Shots")
local Things = require("../data/Things") :: { [string]: any }
local Text = require("./Text")
local Traits = require("../data/Traits")
local Words = require("./Words")

export type Mesh = Shots.Mesh -- n — ключ data/Kit (id, size, at); color nil — красить не надо, цвета уже в сетке
local Shot = {}
local ENDS = {}
for _, e in Traits.ends do
	ENDS[e] = true
end
local PLAIN = { "#f7f4ee", "#d9342b", "#3b4148" }

function Shot.look(thing: string): { Mesh }?
	if Shots.extra[thing] then
		return Shots.extra[thing]
	end
	local row = Things[thing] or Kits[thing]
	if not row then
		return nil
	end
	local noun = Words.byId[thing]
	local colors: { string } = if noun then noun.colors else PLAIN
	local out: { Mesh } = {}
	for _, m in row.mesh do
		local k = tonumber(m.c)
		table.insert(out, { n = m.n, color = if k then colors[k + 1] elseif m.c == "own" then nil else m.c, mat = m.mat })
	end
	return out
end

-- чем кидается тот, кто «бросает бананы» или «стреляет котами»
function Shot.of(noun: any?, item: any?): string?
	local kit = item and item.kit[1]
	if noun and Things[noun.id] then
		return noun.id
	end
	return if kit and Kits[kit] then kit else nil
end

-- «камни», «ядрами», «bones»: слово, которое само не тело и не вещь, но кинуть его можно
function Shot.word(w: string): string?
	for k = Text.len(w), 3, -1 do
		local thing = Shots.words[Text.cut(w, k)]
		if thing and (k == Text.len(w) or ENDS[w:sub(#Text.cut(w, k) + 1)]) then
			return thing
		end
	end
	return nil
end

return Shot
