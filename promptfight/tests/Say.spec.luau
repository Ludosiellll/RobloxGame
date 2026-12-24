--!strict
-- Всё, что видит игрок, есть на обоих языках.
local fs = require("@lune/fs") :: any
local Config = require("../src/shared/Config")
local English = require("../src/shared/data/English") :: any
local Numbers = require("../src/shared/data/Numbers") :: any
local Say = require("../src/shared/Say")

local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Say%.spec%.?l?u?a?u?$", "")) .. "src/"

return function(t: any)
	local function russian(s: string): boolean
		return s:find("[\208\209]") ~= nil
	end
	t.test("строки кода", function()
		local lost = {}
		for _, path in { "client", "server/Duel.luau", "server/Game.luau", "shared/core/Rules.luau" } do
			local files = if path:find("%.luau$") then { path } else {}
			if #files == 0 then
				for _, f in fs.readDir(root .. path) do
					table.insert(files, path .. "/" .. f)
				end
			end
			for _, f in files do
				local code = fs.readFile(root .. f):gsub("%-%-[^\n]*", "")
				for s in code:gsub('\\"', "\1"):gmatch('"([^"\n]*)"') do
					s = s:gsub("\1", '"')
					if russian(s) and not English[s] and s ~= "лав" then
						table.insert(lost, s)
					end
				end
			end
		end
		t.eq(table.concat(lost, "\n"), "")
	end)
	t.test("данные", function()
		local lost = {}
		local function look(x: any, key: any)
			if type(x) == "string" then
				if russian(x) and not English[x] and key ~= "unit" then
					table.insert(lost, x)
				end
			elseif type(x) == "table" then
				for k, y in x do
					look(y, k)
				end
			end
		end
		look(Config, nil)
		for _, k in { "elements", "upgrades", "ais", "rivals", "orders", "asks", "daily" } do
			look(Numbers[k], nil)
		end
		t.eq(table.concat(lost, "\n"), "")
	end)
	t.test("перевод без русских букв и с теми же вставками", function()
		for ru, en in English do
			t.truthy(not russian(en), en)
			for hole in ru:gmatch("{%w+}") do
				t.truthy(en:find(hole, 1, true), ru)
			end
		end
	end)
	t.test("подстановка и удары", function()
		t.eq(Say.to("en", "Раунд", nil), "Раунд")
		t.eq(Say.to("en", "Кубков: {n}", { n = 3 }), "Cups: 3")
		t.eq(Say.to("en", "прыжок со шкафа"), "closet jump")
		t.eq(Say.to("ru", "closet jump"), "прыжок со шкафа")
	end)
end
