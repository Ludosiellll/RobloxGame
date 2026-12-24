--!strict
-- Что словарь понимает: доля узнанных слов на списке tests/Prompts.luau. lune run tools/words.luau [main|fresh|fresh2 [all]] или свой промпт
local process = require("@lune/process") :: any
local t0 = os.clock()
local Lexicon = require("../src/shared/core/Lexicon")
local Rules = require("../src/shared/core/Rules")
local FILES = { fresh = "Fresh", fresh2 = "Fresh2" } :: { [string]: string }
local which = FILES[process.args[1] or ""] or "Prompts"
local Prompts = (require :: any)("../tests/" .. which) :: { string }
local load = os.clock() - t0

local function show(text: string)
	local p = Lexicon.parse(text)
	local f = Rules.fighter(Lexicon.fromWords(text))
	local tr = {}
	for _, x in p.traits do
		table.insert(tr, x.t.id)
	end
	for _, x in p.items do
		table.insert(tr, "+" .. x.id)
	end
	print(string.format("%-34s %-12s %-10s %-28s %s", text, p.main and p.main.id or "?", p.second and p.second.id or "", table.concat(tr, " "), table.concat(p.unknown, ",")), f.char or "", f.element)
end
if process.args[2] == "all" then
	for _, x in Prompts do
		show(x)
	end
elseif process.args[1] and not FILES[process.args[1]] and process.args[1] ~= "main" then
	show(table.concat(process.args, " "))
	print(Rules.fighter(Lexicon.fromWords(table.concat(process.args, " "))))
else
	local known, all, bodies = 0, 0, 0
	local t = os.clock()
	local lost = {}
	for _, x in Prompts do
		local p = Lexicon.parse(x)
		known += p.known
		all += p.known + #p.unknown
		bodies += if p.main then 1 else 0
		table.move(p.unknown, 1, #p.unknown, #lost + 1, lost)
	end
	print(string.format("слов узнано %.1f %%, тел %.1f %%, загрузка %.0f мс, разбор %.3f мс", 100 * known / all, 100 * bodies / #Prompts, load * 1000, (os.clock() - t) * 1000 / #Prompts))
	print(table.concat(lost, " "))
end
