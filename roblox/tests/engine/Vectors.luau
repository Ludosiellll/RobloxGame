--!strict
-- Vector3, Vector2 и CFrame. Свои таблицы быстрее, чем userdata из Lune, и умеют всё, что в Roblox.
local Kind = require("./Kind")

local kind: any, num: any = Kind.new, Kind.number
local setmetatable: any, getmetatable: any, freeze: any = setmetatable, getmetatable, table.freeze
local sqrt, abs, sin, cos, atan2, floor = math.sqrt, math.abs, math.sin, math.cos, math.atan2, math.floor

local Data: any = { typeof = Kind.typeof }

----------------------------------------------------------------------- Vector3

local V3M: any = {}
local V3G: any = {}
local V3 = kind("Vector3", V3M, V3G)
local function v3(x: number, y: number, z: number): any
	return freeze(setmetatable({ X = x, Y = y, Z = z }, V3) :: any)
end
local function needV3(v: any, where: string): any
	if getmetatable(v) ~= V3 then
		error(`invalid argument to {where} (Vector3 expected, got {Data.typeof(v)})`, 3)
	end
	return v
end
V3.__add = function(a: any, b: any)
	needV3(a, "Vector3 +")
	needV3(b, "Vector3 +")
	return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a: any, b: any)
	needV3(a, "Vector3 -")
	needV3(b, "Vector3 -")
	return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__mul = function(a: any, b: any)
	if type(b) == "number" then
		return v3(a.X * b, a.Y * b, a.Z * b)
	elseif type(a) == "number" then
		return v3(b.X * a, b.Y * a, b.Z * a)
	end
	needV3(b, "Vector3 *")
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a: any, b: any)
	if type(b) == "number" then
		return v3(a.X / b, a.Y / b, a.Z / b)
	elseif type(a) == "number" then
		return v3(a / b.X, a / b.Y, a / b.Z)
	end
	needV3(b, "Vector3 /")
	return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__idiv = function(a: any, b: any)
	return if type(b) == "number" then v3(a.X // b, a.Y // b, a.Z // b) else v3(a.X // b.X, a.Y // b.Y, a.Z // b.Z)
end
V3.__unm = function(a: any)
	return v3(-a.X, -a.Y, -a.Z)
end
V3.__eq = function(a: any, b: any)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
V3.__tostring = function(a: any)
	return `{a.X}, {a.Y}, {a.Z}`
end
V3G.Magnitude = function(a: any)
	return sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z)
end
V3G.Unit = function(a: any)
	local m = sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z)
	return v3(a.X / m, a.Y / m, a.Z / m)
end
function V3M.Dot(a: any, b: any): number
	needV3(b, "Dot")
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
function V3M.Cross(a: any, b: any)
	needV3(b, "Cross")
	return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end
function V3M.Lerp(a: any, b: any, k: any)
	needV3(b, "Lerp")
	num(k, "Lerp")
	return v3(a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k, a.Z + (b.Z - a.Z) * k)
end
function V3M.FuzzyEq(a: any, b: any, eps: any)
	local e = eps or 1e-5
	return abs(a.X - b.X) <= e and abs(a.Y - b.Y) <= e and abs(a.Z - b.Z) <= e
end
function V3M.Angle(a: any, b: any, axis: any)
	local c = a:Cross(b)
	local angle = atan2(c.Magnitude, a:Dot(b))
	return if axis and c:Dot(axis) < 0 then -angle else angle
end
local function each3(f: (number) -> number)
	return function(a: any)
		return v3(f(a.X), f(a.Y), f(a.Z))
	end
end
V3M.Abs = each3(abs)
V3M.Floor = each3(floor)
V3M.Ceil = each3(math.ceil)
V3M.Sign = each3(math.sign)
function V3M.Max(a: any, b: any)
	return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
end
function V3M.Min(a: any, b: any)
	return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
end

local Vector3: any = {
	new = function(x: any, y: any, z: any)
		return v3(num(x or 0, "Vector3.new"), num(y or 0, "Vector3.new"), num(z or 0, "Vector3.new"))
	end,
	zero = v3(0, 0, 0),
	one = v3(1, 1, 1),
	xAxis = v3(1, 0, 0),
	yAxis = v3(0, 1, 0),
	zAxis = v3(0, 0, 1),
}
Data.v3 = v3
Data.Vector3 = Vector3

----------------------------------------------------------------------- Vector2

local V2M: any = {}
local V2G: any = {}
local V2 = kind("Vector2", V2M, V2G)
local function v2(x: number, y: number): any
	return freeze(setmetatable({ X = x, Y = y }, V2) :: any)
end
local function needV2(v: any, where: string)
	if getmetatable(v) ~= V2 then
		error(`invalid argument to {where} (Vector2 expected, got {Data.typeof(v)})`, 3)
	end
end
V2.__add = function(a: any, b: any)
	needV2(b, "Vector2 +")
	return v2(a.X + b.X, a.Y + b.Y)
end
V2.__sub = function(a: any, b: any)
	needV2(b, "Vector2 -")
	return v2(a.X - b.X, a.Y - b.Y)
end
V2.__mul = function(a: any, b: any)
	if type(b) == "number" then
		return v2(a.X * b, a.Y * b)
	elseif type(a) == "number" then
		return v2(b.X * a, b.Y * a)
	end
	needV2(b, "Vector2 *")
	return v2(a.X * b.X, a.Y * b.Y)
end
V2.__div = function(a: any, b: any)
	return if type(b) == "number" then v2(a.X / b, a.Y / b) else v2(a.X / b.X, a.Y / b.Y)
end
V2.__unm = function(a: any)
	return v2(-a.X, -a.Y)
end
V2.__eq = function(a: any, b: any)
	return a.X == b.X and a.Y == b.Y
end
V2.__tostring = function(a: any)
	return `{a.X}, {a.Y}`
end
V2G.Magnitude = function(a: any)
	return sqrt(a.X * a.X + a.Y * a.Y)
end
V2G.Unit = function(a: any)
	local m = sqrt(a.X * a.X + a.Y * a.Y)
	return v2(a.X / m, a.Y / m)
end
function V2M.Dot(a: any, b: any)
	return a.X * b.X + a.Y * b.Y
end
function V2M.Cross(a: any, b: any)
	return a.X * b.Y - a.Y * b.X
end
function V2M.Lerp(a: any, b: any, k: any)
	return v2(a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k)
end
function V2M.Abs(a: any)
	return v2(abs(a.X), abs(a.Y))
end
function V2M.Max(a: any, b: any)
	return v2(math.max(a.X, b.X), math.max(a.Y, b.Y))
end
function V2M.Min(a: any, b: any)
	return v2(math.min(a.X, b.X), math.min(a.Y, b.Y))
end
Data.v2 = v2
Data.Vector2 = {
	new = function(x: any, y: any)
		return v2(num(x or 0, "Vector2.new"), num(y or 0, "Vector2.new"))
	end,
	zero = v2(0, 0),
	one = v2(1, 1),
	xAxis = v2(1, 0),
	yAxis = v2(0, 1),
} :: any

------------------------------------------------------------------------ CFrame
-- Поля a..i — матрица поворота по строкам.

local CFM: any = {}
local CFG: any = {}
local CF = kind("CFrame", CFM, CFG)
local function cf(x: any, y: any, z: any, a: any, b: any, c: any, d: any, e: any, f: any, g: any, h: any, i: any): any
	return freeze(setmetatable({ X = x, Y = y, Z = z, a = a, b = b, c = c, d = d, e = e, f = f, g = g, h = h, i = i }, CF) :: any)
end
local function needCF(v: any, where: string)
	if getmetatable(v) ~= CF then
		error(`invalid argument to {where} (CFrame expected, got {Data.typeof(v)})`, 3)
	end
end
CF.__mul = function(p: any, q: any)
	local mt = getmetatable(q)
	if mt == CF then
		local a, b, c, d, e, f, g, h, i = p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i
		local x, y, z = q.X, q.Y, q.Z
		local A, B, C, D, E, F, G, H, I = q.a, q.b, q.c, q.d, q.e, q.f, q.g, q.h, q.i
		return cf(
			p.X + a * x + b * y + c * z, p.Y + d * x + e * y + f * z, p.Z + g * x + h * y + i * z,
			a * A + b * D + c * G, a * B + b * E + c * H, a * C + b * F + c * I,
			d * A + e * D + f * G, d * B + e * E + f * H, d * C + e * F + f * I,
			g * A + h * D + i * G, g * B + h * E + i * H, g * C + h * F + i * I
		)
	end
	needV3(q, "CFrame *")
	return p:PointToWorldSpace(q)
end
CF.__add = function(p: any, v: any)
	needV3(v, "CFrame +")
	return cf(p.X + v.X, p.Y + v.Y, p.Z + v.Z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i)
end
CF.__sub = function(p: any, v: any)
	needV3(v, "CFrame -")
	return cf(p.X - v.X, p.Y - v.Y, p.Z - v.Z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i)
end
CF.__eq = function(p: any, q: any)
	return p.X == q.X and p.Y == q.Y and p.Z == q.Z and p.a == q.a and p.b == q.b and p.c == q.c
		and p.d == q.d and p.e == q.e and p.f == q.f and p.g == q.g and p.h == q.h and p.i == q.i
end
CF.__tostring = function(p: any)
	return table.concat({ p:GetComponents() }, ", ")
end
CFG.Position = function(p: any)
	return v3(p.X, p.Y, p.Z)
end
CFG.Rotation = function(p: any)
	return cf(0, 0, 0, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i)
end
CFG.XVector = function(p: any)
	return v3(p.a, p.d, p.g)
end
CFG.YVector = function(p: any)
	return v3(p.b, p.e, p.h)
end
CFG.ZVector = function(p: any)
	return v3(p.c, p.f, p.i)
end
CFG.RightVector = CFG.XVector
CFG.UpVector = CFG.YVector
CFG.LookVector = function(p: any)
	return v3(-p.c, -p.f, -p.i)
end
function CFM.GetComponents(p: any)
	return p.X, p.Y, p.Z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i
end
CFM.components = CFM.GetComponents
function CFM.Inverse(p: any)
	local x, y, z = p.X, p.Y, p.Z
	return cf(
		-(p.a * x + p.d * y + p.g * z), -(p.b * x + p.e * y + p.h * z), -(p.c * x + p.f * y + p.i * z),
		p.a, p.d, p.g, p.b, p.e, p.h, p.c, p.f, p.i
	)
end
function CFM.PointToWorldSpace(p: any, v: any)
	return v3(
		p.X + p.a * v.X + p.b * v.Y + p.c * v.Z,
		p.Y + p.d * v.X + p.e * v.Y + p.f * v.Z,
		p.Z + p.g * v.X + p.h * v.Y + p.i * v.Z
	)
end
function CFM.PointToObjectSpace(p: any, v: any)
	local x, y, z = v.X - p.X, v.Y - p.Y, v.Z - p.Z
	return v3(p.a * x + p.d * y + p.g * z, p.b * x + p.e * y + p.h * z, p.c * x + p.f * y + p.i * z)
end
function CFM.VectorToWorldSpace(p: any, v: any)
	return v3(p.a * v.X + p.b * v.Y + p.c * v.Z, p.d * v.X + p.e * v.Y + p.f * v.Z, p.g * v.X + p.h * v.Y + p.i * v.Z)
end
function CFM.VectorToObjectSpace(p: any, v: any)
	return v3(p.a * v.X + p.d * v.Y + p.g * v.Z, p.b * v.X + p.e * v.Y + p.h * v.Z, p.c * v.X + p.f * v.Y + p.i * v.Z)
end
function CFM.ToWorldSpace(p: any, q: any)
	needCF(q, "ToWorldSpace")
	return p * q
end
function CFM.ToObjectSpace(p: any, q: any)
	needCF(q, "ToObjectSpace")
	return p:Inverse() * q
end
function CFM.ToEulerAnglesXYZ(p: any)
	return atan2(-p.f, p.i), math.asin(math.clamp(p.c, -1, 1)), atan2(-p.b, p.a)
end
function CFM.ToEulerAnglesYXZ(p: any)
	return math.asin(math.clamp(-p.f, -1, 1)), atan2(p.c, p.i), atan2(p.d, p.e)
end
CFM.ToOrientation = CFM.ToEulerAnglesYXZ
function CFM.ToAxisAngle(p: any)
	local c = math.clamp((p.a + p.e + p.i - 1) / 2, -1, 1)
	local angle = math.acos(c)
	local axis = v3(p.h - p.f, p.c - p.g, p.d - p.b)
	local m = axis.Magnitude
	return if m < 1e-6 then v3(1, 0, 0) else axis / m, angle
end
function CFM.FuzzyEq(p: any, q: any, eps: any)
	local e = eps or 1e-5
	return p.Position:FuzzyEq(q.Position, e) and p.XVector:FuzzyEq(q.XVector, e) and p.YVector:FuzzyEq(q.YVector, e)
end
function CFM.AngleBetween(p: any, q: any)
	local _, angle = (p.Rotation:Inverse() * q.Rotation):ToAxisAngle()
	return angle
end

local CFrame: any = {}
Data.CFrame = CFrame
CFrame.identity = cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
local function fromAxes(pos: any, x: any, y: any, z: any): any
	return cf(pos.X, pos.Y, pos.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end
function CFrame.fromMatrix(pos: any, x: any, y: any, z: any)
	return fromAxes(pos, x, y, z or x:Cross(y).Unit)
end
function CFrame.lookAlong(at: any, dir: any, up: any)
	needV3(at, "CFrame.lookAlong")
	needV3(dir, "CFrame.lookAlong")
	if dir.Magnitude < 1e-9 then
		return cf(at.X, at.Y, at.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end
	local z = -dir.Unit
	local x = (up or Vector3.yAxis):Cross(z)
	if x.Magnitude < 1e-6 then
		x = v3(0, 0, if z.Y > 0 then -1 else 1):Cross(z)
	end
	x = x.Unit
	return fromAxes(at, x, z:Cross(x), z)
end
function CFrame.lookAt(at: any, target: any, up: any)
	needV3(at, "CFrame.lookAt")
	needV3(target, "CFrame.lookAt")
	return CFrame.lookAlong(at, target - at, up)
end
function CFrame.fromAxisAngle(axis: any, angle: any)
	needV3(axis, "CFrame.fromAxisAngle")
	local u = axis.Unit
	local c, s = cos(angle), sin(angle)
	local t = 1 - c
	local x, y, z = u.X, u.Y, u.Z
	return cf(0, 0, 0, t * x * x + c, t * x * y - s * z, t * x * z + s * y, t * x * y + s * z, t * y * y + c, t * y * z - s * x, t * x * z - s * y, t * y * z + s * x, t * z * z + c)
end
function CFrame.Angles(rx: any, ry: any, rz: any)
	num(rx, "CFrame.Angles")
	num(ry, "CFrame.Angles")
	num(rz, "CFrame.Angles")
	local a, b, c, d, e, f = cos(rx), sin(rx), cos(ry), sin(ry), cos(rz), sin(rz)
	return cf(0, 0, 0, c * e, -c * f, d, a * f + b * d * e, a * e - b * d * f, -b * c, b * f - a * d * e, b * e + a * d * f, a * c)
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromOrientation(rx: any, ry: any, rz: any)
	return CFrame.Angles(0, ry, 0) * CFrame.Angles(rx, 0, 0) * CFrame.Angles(0, 0, rz)
end
CFrame.fromEulerAnglesYXZ = CFrame.fromOrientation
function CFrame.fromEulerAngles(rx: any, ry: any, rz: any, order: any)
	local name: string = if order then order.Name else "XYZ"
	local r = { X = CFrame.Angles(rx, 0, 0), Y = CFrame.Angles(0, ry, 0), Z = CFrame.Angles(0, 0, rz) } :: any
	return r[name:sub(1, 1)] * r[name:sub(2, 2)] * r[name:sub(3, 3)]
end
function CFrame.fromRotationBetweenVectors(from: any, to: any)
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-9 then
		return if from:Dot(to) > 0 then CFrame.identity else CFrame.fromAxisAngle(if abs(from.X) < 0.9 * from.Magnitude then from:Cross(Vector3.xAxis) else from:Cross(Vector3.yAxis), math.pi)
	end
	return CFrame.fromAxisAngle(axis, from:Angle(to))
end
function CFrame.new(...: any)
	local n = select("#", ...)
	local a, b, c, d, e, f, g = ...
	if n == 0 then
		return CFrame.identity
	elseif getmetatable(a) == V3 then
		return if b ~= nil then CFrame.lookAt(a, b) else cf(a.X, a.Y, a.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end
	for i = 1, n do
		num(select(i, ...), "CFrame.new")
	end
	if n == 3 then
		return cf(a, b, c, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 7 then
		local m = sqrt(d * d + e * e + f * f + g * g)
		local x, y, z, w = d / m, e / m, f / m, g / m
		return cf(a, b, c, 1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y))
	elseif n == 12 then
		return (cf :: any)(...)
	end
	error(`Invalid number of arguments to CFrame.new: {n}`, 2)
end
function CFM.Lerp(p: any, q: any, k: any)
	needCF(q, "CFrame:Lerp")
	num(k, "CFrame:Lerp")
	local rel = p:Inverse() * q
	local axis, angle = rel:ToAxisAngle()
	local r = if abs(angle) < 1e-9 then p.Rotation else p.Rotation * CFrame.fromAxisAngle(axis, angle * k)
	return r + p.Position:Lerp(q.Position, k)
end
function CFM.Orthonormalize(p: any)
	local x = p.XVector.Unit
	local y = p.YVector
	y = (y - x * x:Dot(y)).Unit
	return fromAxes(p.Position, x, y, x:Cross(y))
end
Data.isCF = function(v: any): boolean
	return getmetatable(v) == CF
end
Data.V2 = V2
Data.cf = cf
Data.needV3 = needV3
Data.V3 = V3

return Data
