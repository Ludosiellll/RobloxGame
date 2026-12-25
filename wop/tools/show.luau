--!strict
-- Как ядро поняло промпт: lune run tools/show.luau "кот с мечом" "ice dragon"
local process = require("@lune/process") :: any
local Lexicon = require("../src/shared/core/Lexicon")
local Recipe = require("../src/shared/Recipe")

for _, x in process.args do
	local p, f: any = Lexicon.parse(x), Recipe.build(Recipe.new(x))
	local moves = {}
	for _, o in { "hit", "guard", "dodge" } do
		local m = f.moves[o]
		table.insert(moves, `{o} {m.name}/{m.kind}/{m.el}{if m.thing then " (" .. m.thing .. ")" else ""}`)
	end
	local more = {}
	for _, k in { "mount", "clear", "pair", "me", "mat", "char", "heads", "eyes", "gift" } do
		if f[k] then
			table.insert(more, `{k}={if type(f[k]) == "table" then f[k].key else tostring(f[k])}`)
		end
	end
	print(`{x}\n   {f.id}{if p.second then " + " .. p.second.id else ""}{if f.guess then " (угадано)" else ""}, {f.mood}, ×{f.count}, {table.concat(f.kit, " ")}, {table.concat(more, " ")}\n   {table.concat(moves, "; ")}{if #p.unknown > 0 then "\n   НЕ ПОНЯТО: " .. table.concat(p.unknown, ", ") else ""}`)
end
