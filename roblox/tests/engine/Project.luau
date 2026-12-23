--!strict
-- Раскладывает файлы по default.project.json так, как это делает Rojo, и отдаёт исходники скриптов.
local fs = require("@lune/fs") :: any
local luau = require("@lune/luau") :: any
local serde = require("@lune/serde") :: any

local Data = require("./Data") :: any
local Instances = require("./Instances") :: any

local Project: any = {}

local here = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""))
Project.root = (here:gsub("tests/engine/Project%.?l?u?a?u?$", ""))

local bytecode: { [string]: any } = {}
local memory: { [string]: string } = {} -- файлы из строк, для проверок самого движка
local sets = 0

-- Скомпилированный файл; компилируется один раз на все миры.
-- fs в Lune останавливает поток, поэтому читать можно только заранее, при сборке дерева.
function Project.compile(path: string): any
	if not bytecode[path] then
		bytecode[path] = luau.compile(memory[path] or fs.readFile(path), { optimizationLevel = 1, debugLevel = 2 })
	end
	return bytecode[path]
end

-- files: { ["src/server/Main.server.luau"] = текст }. Возвращает папку, от которой считаются пути.
function Project.virtual(files: { [string]: string }): string
	sets += 1
	local base = `mem{sets}/`
	for path, source in files do
		memory[base .. path] = source
	end
	return base
end

local function isFile(path: string): boolean
	return memory[path] ~= nil or fs.isFile(path)
end
local function list(path: string): { string }
	local seen: any, out = {}, {}
	for name in memory do
		if name:sub(1, #path + 1) == path .. "/" then
			local entry = (name:sub(#path + 2):match("^[^/]+") :: any) :: string
			if not seen[entry] then
				seen[entry] = true
				table.insert(out, entry)
			end
		end
	end
	if #out == 0 and fs.isDir(path) then
		out = fs.readDir(path)
	end
	table.sort(out)
	return out
end

function Project.load(path: string, env: any): any
	return luau.load(Project.compile(path), { debugName = (path:gsub("^.*/roblox/", "")), environment = env, injectGlobals = false })
end

local function convert(p: any, value: any): any
	if type(value) == "table" then
		if p.type == "Vector3" or p.type == "Color3" or p.type == "Vector2" or p.type == "UDim2" or p.type == "CFrame" then
			return Data.parse(p.type, table.concat(value, ","))
		end
		error(`not implemented in mock: a table value for {p.name} in the project file`, 0)
	end
	return Instances.convert(p.type, value, p.name)
end

local function script(name: string): (string?, string?)
	for suffix, class in { [".server.luau"] = "Script", [".client.luau"] = "LocalScript", [".server.lua"] = "Script", [".client.lua"] = "LocalScript" } :: any do
		if name:sub(-#suffix) == suffix then
			return class, name:sub(1, -#suffix - 1)
		end
	end
	local plain = name:match("^(.+)%.luau?$")
	if plain then
		return "ModuleScript", plain
	end
	return nil, nil
end

local function fromPath(world: any, path: string, name: string, parent: any)
	if isFile(path) then
		local class, plain = script(path:match("[^/]+$") :: string)
		if class then
			local d = Instances.make(world, class)
			d.name = if name ~= "" then name else plain
			d.source = path
			Project.compile(path)
			d.static = true
			Instances.setParent(d, parent)
		elseif path:match("%.rbxmx?$") or path:match("%.json$") then
			world.engine:note("project", `{path} is skipped by the mock`)
		end
		return
	end
	local entries = list(path)
	local d: any = nil
	for _, entry in entries do
		local class, plain = script(entry)
		if class and plain == "init" then
			d = Instances.make(world, class)
			d.source = `{path}/{entry}`
			Project.compile(d.source)
		end
	end
	d = d or Instances.make(world, "Folder")
	d.name = name
	d.static = true
	Instances.setParent(d, parent)
	for _, entry in entries do
		local class, plain = script(entry)
		if not (class and plain == "init") and entry:sub(1, 1) ~= "." then
			fromPath(world, `{path}/{entry}`, if isFile(`{path}/{entry}`) then "" else entry, d)
		end
	end
end

-- project — содержимое файла проекта; base — папка, от которой считаются $path.
function Project.build(world: any, project: any, base: string)
	local function fill(node: any, d: any)
		for key, value in node["$properties"] or {} do
			local p = d.desc.props[key]
			if not p then
				error(`{key} is not a property of {d.desc.name} (default.project.json)`, 0)
			end
			d.props[key] = convert(p, value)
		end
		for key, child in node do
			if key:sub(1, 1) ~= "$" then
				local class = child["$className"]
				-- необязательный файл: { optional = "…" }, нет его — нет и узла
				local path = child["$path"]
				if type(path) == "table" then
					path = path.optional
					if not (isFile(base .. path) or fs.isDir(base .. path)) then
						continue
					end
				end
				local existing = Instances.find(d, key, false)
				if existing then
					fill(child, existing)
				elseif Instances.describe(class or "Folder") and class and Instances.describe(class).service then
					fill(child, world:service(class))
				elseif path then
					fromPath(world, base .. path, key, d)
				else
					local made = Instances.make(world, class or "Folder")
					made.name = key
					made.static = true
					Instances.setParent(made, d)
					fill(child, made)
				end
			end
		end
	end
	fill(project.tree, world.root)
end

function Project.read(): any
	return serde.decode("json", fs.readFile(Project.root .. "default.project.json"))
end

return Project
