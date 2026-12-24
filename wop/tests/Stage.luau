--!strict
-- Поднимает игру целиком на поддельном движке из ../roblox/tests/engine.
local fs = require("@lune/fs") :: any
local serde = require("@lune/serde") :: any

local Engine = require("../../roblox/tests/engine/Engine") :: any
local Stage = {}
Stage.Engine = Engine
Stage.Enum, Stage.Random = Engine.Data.Enum, Engine.Data.Random
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Stage%.?l?u?a?u?$", ""))

local files: { [string]: string }? = nil
local function read(): { [string]: string }
	if files then
		return files
	end
	local out = {}
	local function walk(dir: string)
		for _, name in fs.readDir(root .. dir) do
			local path = dir .. "/" .. name
			if fs.isDir(root .. path) then
				walk(path)
			elseif name:match("%.luau$") then
				out[path] = fs.readFile(root .. path)
			end
		end
	end
	walk("src")
	files = out
	return out
end

function Stage.new(options: any?): any
	local o = table.clone(options or {})
	o.project = serde.decode("json", fs.readFile(root .. "default.project.json"))
	o.files = if o.patch then table.clone(read()) else read()
	for path, fn in o.patch or {} do
		o.files[path] = fn(o.files[path])
	end
	local e = Engine.new(o)
	e:start()
	return e
end

function Stage.errors(e: any): string
	local out = {}
	for _, x in e.errors do
		table.insert(out, `[{string.format("%.1f", x.t)} {x.world}] {x.message}\n{x.trace}`)
		if #out >= 6 then
			break
		end
	end
	return table.concat(out, "\n")
end
function Stage.button(c: any, name: string): any
	return c:find(function(d: any)
		return d.name == name
	end)[1]
end

return Stage
