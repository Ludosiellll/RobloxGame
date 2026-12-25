--!strict
-- Поднимает игру целиком на поддельном движке из ../roblox/tests/engine.
local fs = require("@lune/fs") :: any
local serde = require("@lune/serde") :: any

-- Служба моделей. options.dream(фраза, n) → секунд до ответа, ошибка?, части по именам запроса, которых нет; без неё — предел. Заказы складываются в engine.dreams.
local Api = require("../../roblox/tests/engine/api") :: any
Api.classes.GenerationService = {
	base = "Instance", create = false, service = true,
	methods = { GenerateModelAsync = "Dictionary,Dictionary,Dictionary?|y" }, props = {}, defaults = { ClassName = "GenerationService", Name = "GenerationService" },
}
local Engine = require("../../roblox/tests/engine/Engine") :: any
Engine.Instances.class("GenerationService").GenerateModelAsync = function(d: any, inputs: any, schema: any): any
	local e, S = d.world.engine, Engine.Scheduler
	local groups = if schema.PredefinedSchema == "Body1" then { "body" } else schema.SchemaDefinition.Groups
	e.dreams = e.dreams or {}
	table.insert(e.dreams, { p = inputs.TextPrompt, t = e.t, n = inputs.MaxTriangles, groups = groups })
	assert(#groups <= 8, "Schema is not a valid type")
	assert(inputs.MaxTriangles <= 6000 and inputs.Size.X > 0 and #inputs.TextPrompt <= 400 and not inputs.TextPrompt:find("[\128-\255]"), "GenerateModelAsync")
	local wait, err, lost = 0.1, "Rate limit exceeded", nil :: any
	if e.options.dream then
		wait, err, lost = e.options.dream(inputs.TextPrompt, #e.dreams)
	end
	S.sleep(d.world, coroutine.running(), wait, false)
	coroutine.yield()
	if err then
		error(err, 0)
	end
	local V, model = d.world.globals.Vector3, Engine.Instances.make(d.world, "Model")
	for i, name in groups do
		if not table.find(lost or {}, name) then
			local group, mesh = Engine.Instances.make(d.world, "Model"), Engine.Instances.make(d.world, "MeshPart")
			group.proxy.Name, mesh.proxy.Name = name, name .. "_geom"
			mesh.proxy.Size = V.new(0.4, 0.5, 0.4)
			mesh.proxy.Position = V.new(if name:find("left") then 0.5 elseif name:find("right") then -0.5 else 0, i / 10, 0) -- стороны перепутаны: так бывает
			mesh.proxy.Parent, group.proxy.Parent = group.proxy, model.proxy
		end
	end
	return model.proxy
end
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
