--!strict
-- Типы данных Roblox на Lua: цвета, UDim2, Enum, TweenInfo, RaycastParams и остальные.
-- Свои, а не из Lune: там нет Random, TweenInfo и RaycastParams, а Enum нельзя сделать ключом таблицы.
local Api = require("./api") :: any
local Kind = require("./Kind")
local Vectors = require("./Vectors") :: any

local kind: any, num: any = Kind.new, Kind.number
local setmetatable: any, getmetatable: any, freeze: any = setmetatable, getmetatable, table.freeze
local floor = math.floor

local Data: any = table.clone(Vectors)
Data.register = Kind.register
local v2, v3, cf, V2, needV3 = Vectors.v2, Vectors.v3, Vectors.cf, Vectors.V2, Vectors.needV3
local Vector3, CFrame = Vectors.Vector3, Vectors.CFrame

------------------------------------------------------------------------ Color3

local C3M: any = {}
local C3 = kind("Color3", C3M, {})
C3.__eq = function(a: any, b: any)
	return a.R == b.R and a.G == b.G and a.B == b.B
end
C3.__tostring = function(a: any)
	return `{a.R}, {a.G}, {a.B}`
end
local function c3(r: number, g: number, b: number): any
	return freeze(setmetatable({ R = r, G = g, B = b }, C3) :: any)
end
function C3M.Lerp(a: any, b: any, k: any)
	if getmetatable(b) ~= C3 then
		error(`invalid argument to Color3:Lerp (Color3 expected, got {Data.typeof(b)})`, 2)
	end
	return c3(a.R + (b.R - a.R) * k, a.G + (b.G - a.G) * k, a.B + (b.B - a.B) * k)
end
function C3M.ToHSV(a: any)
	local hi, lo = math.max(a.R, a.G, a.B), math.min(a.R, a.G, a.B)
	local d = hi - lo
	local h = 0
	if d > 0 then
		h = if hi == a.R then ((a.G - a.B) / d) % 6 elseif hi == a.G then (a.B - a.R) / d + 2 else (a.R - a.G) / d + 4
	end
	return h / 6, if hi == 0 then 0 else d / hi, hi
end
function C3M.ToHex(a: any)
	return string.format("%02x%02x%02x", math.round(a.R * 255), math.round(a.G * 255), math.round(a.B * 255))
end
local Color3: any = {
	new = function(r: any, g: any, b: any)
		return c3(num(r or 0, "Color3.new"), num(g or 0, "Color3.new"), num(b or 0, "Color3.new"))
	end,
	fromRGB = function(r: any, g: any, b: any)
		return c3(num(r or 0, "Color3.fromRGB") / 255, num(g or 0, "Color3.fromRGB") / 255, num(b or 0, "Color3.fromRGB") / 255)
	end,
	fromHex = function(hex: string)
		local s: any = (hex:gsub("^#", ""))
		if #s == 3 then
			s = (s:gsub("(%x)", "%1%1"))
		end
		local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
		if #s ~= 6 or not r or not g or not b then
			error(`Unable to convert characters to hex value: {hex}`, 2)
		end
		return c3(r / 255, g / 255, b / 255)
	end,
	fromHSV = function(h: number, s: number, v: number)
		local function f(n: number): number
			local k = (n + h * 6) % 6
			return v - v * s * math.max(0, math.min(k, 4 - k, 1))
		end
		return c3(f(5), f(3), f(1))
	end,
}
C3M.toHSV = nil
Data.Color3 = Color3

-------------------------------------------------------------------- UDim, Rect

local UD = kind("UDim", {}, {})
UD.__eq = function(a: any, b: any)
	return a.Scale == b.Scale and a.Offset == b.Offset
end
UD.__tostring = function(a: any)
	return `{a.Scale}, {a.Offset}`
end
local function ud(s: number, o: number): any
	return freeze(setmetatable({ Scale = s, Offset = o }, UD) :: any)
end
UD.__add = function(a: any, b: any)
	return ud(a.Scale + b.Scale, a.Offset + b.Offset)
end
UD.__sub = function(a: any, b: any)
	return ud(a.Scale - b.Scale, a.Offset - b.Offset)
end
Data.UDim = {
	new = function(s: any, o: any)
		return ud(num(s or 0, "UDim.new"), num(o or 0, "UDim.new"))
	end,
}
local UD2M: any = {}
local UD2 = kind("UDim2", UD2M, {
	Width = function(a: any)
		return a.X
	end,
	Height = function(a: any)
		return a.Y
	end,
})
local function ud2(x: any, y: any): any
	return freeze(setmetatable({ X = x, Y = y }, UD2) :: any)
end
UD2.__eq = function(a: any, b: any)
	return a.X == b.X and a.Y == b.Y
end
UD2.__tostring = function(a: any)
	return `\{{a.X}}, \{{a.Y}}`
end
UD2.__add = function(a: any, b: any)
	return ud2(a.X + b.X, a.Y + b.Y)
end
UD2.__sub = function(a: any, b: any)
	return ud2(a.X - b.X, a.Y - b.Y)
end
function UD2M.Lerp(a: any, b: any, k: any)
	return ud2(
		ud(a.X.Scale + (b.X.Scale - a.X.Scale) * k, a.X.Offset + (b.X.Offset - a.X.Offset) * k),
		ud(a.Y.Scale + (b.Y.Scale - a.Y.Scale) * k, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * k)
	)
end
Data.UDim2 = {
	new = function(a: any, b: any, c: any, d: any)
		if getmetatable(a) == UD then
			return ud2(a, b or ud(0, 0))
		end
		local w = "UDim2.new"
		return ud2(ud(num(a or 0, w), num(b or 0, w)), ud(num(c or 0, w), num(d or 0, w)))
	end,
	fromScale = function(x: any, y: any)
		return ud2(ud(num(x or 0, "UDim2.fromScale"), 0), ud(num(y or 0, "UDim2.fromScale"), 0))
	end,
	fromOffset = function(x: any, y: any)
		return ud2(ud(0, num(x or 0, "UDim2.fromOffset")), ud(0, num(y or 0, "UDim2.fromOffset")))
	end,
}
local RECT = kind("Rect", {}, {
	Width = function(a: any)
		return a.Max.X - a.Min.X
	end,
	Height = function(a: any)
		return a.Max.Y - a.Min.Y
	end,
})
RECT.__eq = function(a: any, b: any)
	return a.Min == b.Min and a.Max == b.Max
end
Data.Rect = {
	new = function(a: any, b: any, c: any, d: any)
		if getmetatable(a) == V2 then
			return freeze(setmetatable({ Min = a, Max = b }, RECT) :: any)
		end
		return freeze(setmetatable({ Min = v2(a or 0, b or 0), Max = v2(c or 0, d or 0) }, RECT) :: any)
	end,
}

------------------------------------------------------- диапазоны и дорожки

local NR = kind("NumberRange", {}, {})
NR.__eq = function(a: any, b: any)
	return a.Min == b.Min and a.Max == b.Max
end
Data.NumberRange = {
	new = function(a: any, b: any)
		num(a, "NumberRange.new")
		if b ~= nil and b < a then
			error("NumberRange: invalid range", 2)
		end
		return freeze(setmetatable({ Min = a, Max = b or a }, NR) :: any)
	end,
}
local NSK = kind("NumberSequenceKeypoint", {}, {})
Data.NumberSequenceKeypoint = {
	new = function(t: any, v: any, e: any)
		return freeze(setmetatable({ Time = num(t, "NumberSequenceKeypoint.new"), Value = num(v, "NumberSequenceKeypoint.new"), Envelope = e or 0 }, NSK) :: any)
	end,
}
local CSK = kind("ColorSequenceKeypoint", {}, {})
Data.ColorSequenceKeypoint = {
	new = function(t: any, c: any)
		if getmetatable(c) ~= C3 then
			error("ColorSequenceKeypoint.new: Color3 expected", 2)
		end
		return freeze(setmetatable({ Time = num(t, "ColorSequenceKeypoint.new"), Value = c }, CSK) :: any)
	end,
}
local function sequence(name: string, keypoint: any, make: (any, any) -> any): any
	local mt = kind(name, {}, {})
	mt.__eq = function(a: any, b: any)
		if #a.Keypoints ~= #b.Keypoints then
			return false
		end
		for i, k in a.Keypoints do
			if k.Time ~= b.Keypoints[i].Time or k.Value ~= b.Keypoints[i].Value then
				return false
			end
		end
		return true
	end
	return {
		new = function(a: any, b: any)
			local points: any
			if type(a) == "table" and getmetatable(a) == nil then
				points = table.clone(a)
				if #points < 2 or #points > 20 then
					error(`{name}: requires 2 to 20 keypoints`, 2)
				end
				for i, k in points do
					if getmetatable(k) ~= keypoint then
						error(`{name}: keypoint expected, got {Data.typeof(k)}`, 2)
					elseif i > 1 and k.Time < points[i - 1].Time then
						error(`{name}: all keypoints must be ordered by time`, 2)
					end
				end
				if points[1].Time ~= 0 or points[#points].Time ~= 1 then
					error(`{name}: must start at time=0 and end at time=1`, 2)
				end
			else
				points = { make(0, a), make(1, if b == nil then a else b) }
			end
			return freeze(setmetatable({ Keypoints = freeze(points) }, mt) :: any)
		end,
	}
end
Data.NumberSequence = sequence("NumberSequence", NSK, function(t: any, v: any)
	return Data.NumberSequenceKeypoint.new(t, v)
end)
Data.ColorSequence = sequence("ColorSequence", CSK, function(t: any, v: any)
	return Data.ColorSequenceKeypoint.new(t, v)
end)

-------------------------------------------------------------------------- Enum

local EI = kind("EnumItem", {
	IsA = function(self: any, name: string)
		return self.EnumType.name == name
	end,
}, {})
EI.__tostring = function(a: any)
	return `Enum.{a.EnumType.name}.{a.Name}`
end
local EN: any = { kind = "Enum" }
Kind.register(EN, "Enum")
EN.__tostring = function(a: any)
	return a.name
end
EN.__index = function(self: any, key: any)
	if key == "GetEnumItems" then
		return function(me: any)
			local out = {}
			for _, item in me.items do
				table.insert(out, item)
			end
			table.sort(out, function(a: any, b: any)
				return a.Value < b.Value
			end)
			return out
		end
	elseif key == "FromName" then
		return function(me: any, name: string)
			return me.items[name]
		end
	elseif key == "FromValue" then
		return function(me: any, value: number)
			return me.byValue[value]
		end
	end
	local item = self.items[key] or self.items[self.legacy[key]]
	if not item then
		error(`{tostring(key)} is not a valid member of "Enum.{self.name}"`, 2)
	end
	return item
end
local Enum: any = setmetatable({}, {
	__index = function(self: any, name: any)
		local raw = Api.enums[name]
		if not raw then
			error(`{tostring(name)} is not a valid member of "Enum" (or not in tests/engine/api.luau)`, 2)
		end
		local e: any = { name = name, items = {}, byValue = {}, legacy = Api.legacy[name] or {} }
		setmetatable(e, EN)
		for item, value in raw do
			local v = freeze(setmetatable({ Name = item, Value = value, EnumType = e }, EI) :: any)
			e.items[item] = v
			e.byValue[value] = v
		end
		rawset(self, name, e)
		return e
	end,
} :: any)
Data.Enum = Enum

---------------------------------------------------------------------- остальное

local FONT = kind("Font", {}, {
	Bold = function(a: any)
		return a.Weight.Value >= 600
	end,
})
FONT.__eq = function(a: any, b: any)
	return a.Family == b.Family and a.Weight == b.Weight and a.Style == b.Style
end
local Font: any = {}
Data.Font = Font
function Font.new(family: any, weight: any, style: any)
	if type(family) ~= "string" then
		error("Font.new: family must be a string", 2)
	end
	return freeze(setmetatable({ Family = family, Weight = weight or Enum.FontWeight.Regular, Style = style or Enum.FontStyle.Normal }, FONT) :: any)
end
function Font.fromName(name: string, weight: any, style: any)
	return Font.new(`rbxasset://fonts/families/{name}.json`, weight, style)
end
function Font.fromId(id: number, weight: any, style: any)
	return Font.new(`rbxassetid://{id}`, weight, style)
end
function Font.fromEnum(font: any)
	local name = font.Name
	local weight = Enum.FontWeight.Regular
	for suffix, w in { Bold = "Bold", Medium = "Medium", Black = "Heavy", Light = "Light", Semibold = "SemiBold" } :: { [string]: string } do
		if name:sub(-#suffix) == suffix and #name > #suffix then
			name = name:sub(1, -#suffix - 1)
			weight = Enum.FontWeight[w]
			break
		end
	end
	return Font.fromName(name, weight)
end

local BC = kind("BrickColor", {}, {})
BC.__eq = function(a: any, b: any)
	return a.Number == b.Number
end
local BRICKS = { [194] = { "Medium stone grey", 163, 162, 165 }, [1] = { "White", 242, 243, 243 }, [26] = { "Black", 27, 42, 53 }, [21] = { "Bright red", 196, 40, 28 }, [23] = { "Bright blue", 13, 105, 172 }, [24] = { "Bright yellow", 245, 205, 48 } } :: any
local function brick(n: number): any
	local b = BRICKS[n] or BRICKS[194]
	return freeze(setmetatable({ Number = n, Name = b[1], Color = Color3.fromRGB(b[2], b[3], b[4]) }, BC) :: any)
end
Data.BrickColor = {
	new = function(a: any)
		if type(a) == "number" then
			return brick(a)
		end
		for n, b in BRICKS do
			if b[1] == a then
				return brick(n)
			end
		end
		error(`not implemented in mock: BrickColor "{tostring(a)}"`, 2)
	end,
}

local PP = kind("PhysicalProperties", {}, {})
Data.PhysicalProperties = {
	new = function(density: any, friction: any, elasticity: any, frictionWeight: any, elasticityWeight: any)
		if type(density) ~= "number" then
			density = 0.7
		end
		return freeze(setmetatable({ Density = density, Friction = friction or 0.3, Elasticity = elasticity or 0.5, FrictionWeight = frictionWeight or 1, ElasticityWeight = elasticityWeight or 1 }, PP) :: any)
	end,
}

local TI = kind("TweenInfo", {}, {})
Data.TweenInfo = {
	new = function(time: any, style: any, direction: any, repeatCount: any, reverses: any, delayTime: any)
		if style ~= nil and Data.typeof(style) ~= "EnumItem" then
			error("TweenInfo.new: EasingStyle expected", 2)
		end
		if direction ~= nil and Data.typeof(direction) ~= "EnumItem" then
			error("TweenInfo.new: EasingDirection expected", 2)
		end
		return freeze(setmetatable({
			Time = time or 1,
			EasingStyle = style or Enum.EasingStyle.Quad,
			EasingDirection = direction or Enum.EasingDirection.Out,
			RepeatCount = repeatCount or 0,
			Reverses = reverses or false,
			DelayTime = delayTime or 0,
		}, TI) :: any)
	end,
}

-- Изменяемые наборы настроек: чужое поле или чужой тип — ошибка.
local function params(name: string, spec: any, methods: any?): any
	local mt: any = { kind = name }
	Kind.register(mt, name)
	mt.__index = function(self: any, key: any)
		if methods and methods[key] then
			return methods[key]
		end
		if spec[key] == nil then
			error(`{tostring(key)} is not a valid member of {name}`, 2)
		end
		return self.values[key]
	end
	mt.__newindex = function(self: any, key: any, value: any)
		if spec[key] == nil then
			error(`{tostring(key)} is not a valid member of {name}`, 2)
		end
		local want = Data.typeof(spec[key])
		if Data.typeof(value) ~= want then
			error(`{name}.{key}: {want} expected, got {Data.typeof(value)}`, 2)
		end
		self.values[key] = if want == "table" then table.clone(value) else value
	end
	return {
		new = function()
			return setmetatable({ values = table.clone(spec) }, mt)
		end,
	}
end
local filterMethods = {
	AddToFilter = function(self: any, what: any)
		local list = table.clone(self.values.FilterDescendantsInstances)
		if Data.typeof(what) == "Instance" then
			table.insert(list, what)
		else
			for _, v in what do
				table.insert(list, v)
			end
		end
		self.values.FilterDescendantsInstances = list
	end,
}
Data.RaycastParams = params("RaycastParams", {
	FilterDescendantsInstances = {},
	FilterType = Enum.RaycastFilterType.Exclude,
	IgnoreWater = false,
	CollisionGroup = "Default",
	RespectCanCollide = false,
	BruteForceAllSlow = false,
}, filterMethods)
Data.OverlapParams = params("OverlapParams", {
	FilterDescendantsInstances = {},
	FilterType = Enum.RaycastFilterType.Exclude,
	MaxParts = 0,
	CollisionGroup = "Default",
	RespectCanCollide = false,
	Tolerance = 0,
	BruteForceAllSlow = false,
}, filterMethods)

local RR = kind("RaycastResult", {}, {})
function Data.rayResult(inst: any, position: any, normal: any, distance: number, material: any): any
	return freeze(setmetatable({ Instance = inst, Position = position, Normal = normal, Distance = distance, Material = material }, RR) :: any)
end

local RAY = kind("Ray", {
	ClosestPoint = function(self: any, p: any)
		local d = self.Direction.Unit
		return self.Origin + d * math.max(0, (p - self.Origin):Dot(d))
	end,
}, {
	Unit = function(self: any)
		return Data.Ray.new(self.Origin, self.Direction.Unit)
	end,
})
Data.Ray = {
	new = function(origin: any, direction: any)
		return freeze(setmetatable({ Origin = needV3(origin, "Ray.new"), Direction = needV3(direction, "Ray.new") }, RAY) :: any)
	end,
} :: any

local PCP: any = { kind = "Path2DControlPoint" }
Kind.register(PCP, "Path2DControlPoint")
PCP.__index = function(_, key: any)
	error(`{tostring(key)} is not a valid member of Path2DControlPoint`, 2)
end
Data.Path2DControlPoint = {
	new = function(position: any, left: any, right: any)
		for _, v in { position, left, right } :: { any } do
			if getmetatable(v) ~= UD2 then
				error(`Path2DControlPoint.new: UDim2 expected, got {Data.typeof(v)}`, 2)
			end
		end
		local zero = ud2(ud(0, 0), ud(0, 0))
		return setmetatable({ Position = position or zero, LeftTangent = left or zero, RightTangent = right or zero }, PCP) :: any
	end,
}

local RANDOM = kind("Random", {
	NextNumber = function(self: any, a: any, b: any)
		local s = self.state
		s.seed = (s.seed * 1103515245 + 12345) % 2147483648
		local k = s.seed / 2147483648
		return if a then a + (b - a) * k else k
	end,
	NextInteger = function(self: any, a: any, b: any)
		if b < a then
			error("Random:NextInteger: invalid range", 2)
		end
		return a + floor(self:NextNumber() * (b - a + 1))
	end,
	NextUnitVector = function(self: any)
		local z, angle = self:NextNumber(-1, 1), self:NextNumber(0, math.pi * 2)
		local r = math.sqrt(1 - z * z)
		return v3(r * math.cos(angle), r * math.sin(angle), z)
	end,
	Shuffle = function(self: any, t: any)
		for i = #t, 2, -1 do
			local j = self:NextInteger(1, i)
			t[i], t[j] = t[j], t[i]
		end
	end,
	Clone = function(self: any)
		return Data.Random.new(self.state.seed)
	end,
}, {})
local nextSeed = 1
Data.Random = {
	new = function(seed: any)
		if seed == nil then
			nextSeed += 7919
			seed = nextSeed
		end
		return freeze(setmetatable({ state = { seed = floor(math.abs(num(seed, "Random.new"))) % 2147483648 } }, RANDOM) :: any)
	end,
} :: any

local FLAGS = kind("Faces", {}, {})
Data.Faces = {
	new = function(...: any)
		local out: any = { Top = false, Bottom = false, Left = false, Right = false, Front = false, Back = false }
		for _, v in { ... } do
			out[v.Name] = true
		end
		return freeze(setmetatable(out, FLAGS) :: any)
	end,
}
local CONTENT = kind("Content", {}, {})
Data.Content = {
	fromUri = function(uri: string)
		return freeze(setmetatable({ Uri = uri, SourceType = Enum.ContentSourceType.Uri }, CONTENT) :: any)
	end,
	none = freeze(setmetatable({ Uri = nil, SourceType = nil }, CONTENT) :: any),
}

--------------------------------------------------- значения по умолчанию из api

local function list(text: string): { number }
	local out = {}
	for part in text:gmatch("[^,]+") do
		table.insert(out, if part == "inf" then math.huge elseif part == "-inf" then -math.huge else tonumber(part) :: number)
	end
	return out
end

-- Значение типа want из строки text; text == nil — ноль этого типа.
function Data.parse(want: string, text: string?): any
	if want == "string" or want == "ContentId" then
		return text or ""
	elseif want == "number" then
		return if text then list(text)[1] else 0
	elseif want == "boolean" then
		return text == "true"
	elseif want:sub(1, 1) == "#" then
		local e = Enum[want:sub(2)]
		return if text then e[text] else e:GetEnumItems()[1]
	elseif want == "Vector3" then
		return if text then (v3 :: any)(unpack(list(text))) else Vector3.zero
	elseif want == "Vector2" then
		return if text then (v2 :: any)(unpack(list(text))) else v2(0, 0)
	elseif want == "Color3" then
		return if text then (c3 :: any)(unpack(list(text))) else c3(0, 0, 0)
	elseif want == "CFrame" then
		return if text then (cf :: any)(unpack(list(text))) else CFrame.identity
	elseif want == "UDim2" then
		return (Data.UDim2.new :: any)(unpack(if text then list(text) else {}))
	elseif want == "UDim" then
		return (Data.UDim.new :: any)(unpack(if text then list(text) else {}))
	elseif want == "Rect" then
		return (Data.Rect.new :: any)(unpack(if text then list(text) else {}))
	elseif want == "NumberRange" then
		return (Data.NumberRange.new :: any)(unpack(if text then list(text) else { 0 }))
	elseif want == "BrickColor" then
		return brick(if text then tonumber(text) :: number else 194)
	elseif want == "Font" then
		local family, weight, style = (text or "rbxasset://fonts/families/LegacyArial.json,Regular,Normal"):match("^(.-),(%w+),(%w+)$")
		return Font.new(family, Enum.FontWeight[weight], Enum.FontStyle[style])
	elseif want == "NumberSequence" or want == "ColorSequence" then
		local points = {}
		for part in (text or (if want == "NumberSequence" then "0,1,0;1,1,0" else "0,1,1,1;1,1,1,1")):gmatch("[^;]+") do
			local n = list(part)
			table.insert(points, if want == "NumberSequence" then Data.NumberSequenceKeypoint.new(n[1], n[2], n[3]) else Data.ColorSequenceKeypoint.new(n[1], c3(n[2], n[3], n[4])))
		end
		return (Data :: any)[want].new(points)
	elseif want == "Faces" then
		return Data.Faces.new(unpack(Enum.NormalId:GetEnumItems()))
	end
	return nil
end

return Data
