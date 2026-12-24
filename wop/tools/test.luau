--!strict
-- Запуск проверок: lune run promptfight/tools/test.luau (из любой папки).
-- Каждый файл tests/*.spec.luau возвращает function(t), где t — набор из tests/TestKit.luau.
local fs = require("@lune/fs")
local process = require("@lune/process")
local TestKit = require("../tests/TestKit")

local only = process.args[1]
local root = "../tests/"
local dir = (debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tools/test%.?l?u?a?u?$", "tests")
local names = {}
for _, name in fs.readDir(dir) do
	if name:match("%.spec%.luau$") and (not only or name:find(only, 1, true)) then
		table.insert(names, name)
	end
end
table.sort(names)

local passed, failed = 0, 0
for _, name in names do
	local t = TestKit.new()
	local ok, err = pcall(function()
		(require)(root .. name:gsub("%.luau$", ""))(t)
	end)
	if not ok then
		failed += 1
		print(`FAIL {name}: {err}`)
	end
	local p, f, errors = t.summary()
	passed += p
	failed += f
	for _, e in errors do
		print(`FAIL {name} › {e}`)
	end
end
print(`{passed} passed, {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
