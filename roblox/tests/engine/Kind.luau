--!strict
-- Как делаются типы данных: общая метатаблица, имя для typeof, ошибка на чужое поле.
local Kind = {}

local getmetatable: any = getmetatable
local kinds: { [any]: string } = {}

function Kind.typeof(v: any): string
	if type(v) == "table" then
		local mt = getmetatable(v)
		if mt then
			return kinds[mt] or "table"
		end
	end
	return typeof(v)
end

function Kind.register(mt: any, name: string)
	kinds[mt] = name
end

function Kind.new(name: string, methods: any, getters: any): any
	local mt: any = {}
	mt.__index = function(self: any, key: any): any
		local m = methods[key]
		if m ~= nil then
			return m
		end
		if getters[key] then
			return (getters[key] :: any)(self)
		end
		error(`{tostring(key)} is not a valid member of {name}`, 2)
	end
	mt.__newindex = function(_, key: any)
		error(`{name} is read-only ({tostring(key)})`, 2)
	end
	kinds[mt] = name
	return mt
end

function Kind.number(v: any, where: string): number
	if type(v) ~= "number" then
		error(`invalid argument to {where} (number expected, got {Kind.typeof(v)})`, 3)
	end
	return v
end

return Kind
