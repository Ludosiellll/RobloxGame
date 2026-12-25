--!strict
-- Таблица паспортов: lune run tools/passport.luau СПИСОК.txt [поколение]. По одному промпту в строке.
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local Passport = require("../src/shared/core/Passport")
for line in (fs.readFile(process.args[1]) :: string):gmatch("[^\n]+") do
	local p = Passport.make(line, tonumber(process.args[2]) or 1)
	local form = p.form:gsub(", low poly.*$", ""):gsub(", blank face without eyes and mouth", ""):gsub(", standing upright in T%-pose", "")
	print(`{line} -> {form} | {p.kind} | {p.way} {p.face} {p.power} {p.size}{if p.hero then " @" .. p.hero else ""}{if p.sure then "" else " ?"}`)
end
