--!strict
-- Загружает чертёж и клипы без Studio: настоящие CFrame, Vector3 и Color3 даёт lune.
local fs = require("@lune/fs") :: any
local luau = require("@lune/luau") :: any
local roblox = require("@lune/roblox") :: any
local Second = require("./Second") :: { any }
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Rigs%.?l?u?a?u?$", ""))
local done: { [string]: any } = {}
local extra: { [string]: any } = {} -- подмены для тестов: game, Instance…

local function load(path: string): any
	if done[path] then
		return done[path]
	end
	local dir = path:match("^(.*)/[^/]+$") :: string
	local env = setmetatable({
		Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
		require = function(to: any): any
			local at = if type(to) == "string" and to:sub(1, 1) == "@" then "src/shared/" .. (to:match("Shared/(.*)$") :: string) else dir .. "/" .. tostring(to)
			local out: { string } = {}
			for bit in at:gmatch("[^/]+") do
				if bit == ".." then
					table.remove(out)
				elseif bit ~= "." then
					table.insert(out, bit)
				end
			end
			return load(table.concat(out, "/"))
		end,
	}, { __index = getfenv(0) :: any })
	for k, v in extra do
		rawset(env :: any, k, v)
	end
	local code = luau.compile(fs.readFile(root .. path .. ".luau"), { optimizationLevel = 1, debugLevel = 1 })
	done[path] = luau.load(code, { debugName = path, environment = env })()
	return done[path]
end

-- Боец из одной строки словаря: тест и просмотр не зависят от разбора слов. id может иметь вещи через плюс: «рыцар+sword».
local SKIN = { "#f0c9a0", "#e0a070", "#a86b42", "#ffd9b8" }
local HAIR = { "#3a2418", "#17181c", "#c98a3a", "#8a4a24", "#d9d2c4" }
-- словарь и тела второй волны, которых в нём ещё нет
local known: { [any]: { any } } = {}
local function all(nouns: { any }): { any }
	if not known[nouns] then
		local list, seen = table.clone(nouns), {}
		for _, n in nouns do
			seen[n.id] = true
		end
		for _, n in Second do
			if not seen[n.id] then
				table.insert(list, n)
			end
		end
		known[nouns] = list
	end
	return known[nouns]
end
local function fighter(nouns: { any }, id: string, mat: string?): any
	local bits = id:split("+")
	for i, n in all(nouns) do
		if n.id == bits[1] then
			local kit = table.clone(n.kit)
			table.move(bits, 2, #bits, #kit + 1, kit)
			local f = { id = n.id, name = n.id, plan = n.plan, colors = table.clone(n.colors), kit = kit, scale = n.scale or 1, wide = 1, neck = n.neck or 0, fly = n.fly, nowings = n.nowings, body = n.body, eyes = n.eyes, stuff = n.stuff, mat = if mat ~= "" then mat else nil } :: any
			if n.mon then
				f.skin = n.colors[1]
			elseif n.role then
				f.skin, f.colors[3] = SKIN[i % #SKIN + 1], HAIR[i % #HAIR + 1]
			end
			return f
		end
	end
	error("нет в словаре: " .. id)
end

return { all = all, extra = extra, fighter = fighter, load = load, root = root, roblox = roblox }
