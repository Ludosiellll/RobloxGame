--!strict
-- Дом и вещи из файлов: где лежат, как найти деталь по имени и как поставить дом на план.
-- Договор имён — docs/HOUSE_IMPORT.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

export type Goal = { at: Vector3, size: Vector3 }

local Import = {}

local FILES = { "WalrusHouse", "WalrusHold" }
local TAIL = "_Node" -- так импорт переименовывает узел, если сетка названа так же

local indexes: { [Instance]: { [string]: Instance } } = {}

local function solid(found: Instance): boolean
	return found:IsA("BasePart") or found:FindFirstChildWhichIsA("BasePart", true) ~= nil
end

-- Обход идёт сверху вниз, поэтому узел-родитель важнее одноимённой сетки внутри него.
local function index(root: Instance): { [string]: Instance }
	local known = indexes[root]
	if known then
		return known
	end
	local out: { [string]: Instance } = {}
	for _, d in root:GetDescendants() do
		local name = d.Name
		if name:sub(-#TAIL) == TAIL then
			name = name:sub(1, -#TAIL - 1)
		end
		if not out[name] and solid(d) then
			out[name] = d
		end
	end
	indexes[root] = out
	return out
end

function Import.within(root: Instance, name: string): Instance?
	return index(root)[name]
end

function Import.files(): { Instance }
	local out = {}
	for _, name in FILES do
		local found = Workspace:FindFirstChild(name)
		if found then
			table.insert(out, found)
		end
	end
	return out
end

-- Деталь дома: сначала из файла, потом из серого варианта.
function Import.house(name: string): Instance?
	for _, root in Import.files() do
		local found = index(root)[name]
		if found then
			return found
		end
	end
	local world = Workspace:FindFirstChild("World")
	return if world then index(world)[name] else nil
end

-- Деталь только из файла: по ней решают, рисовать ли своё.
function Import.given(name: string): Instance?
	for _, root in Import.files() do
		local found = index(root)[name]
		if found then
			return found
		end
	end
	return nil
end

-- Есть ли в файлах хоть одно имя с таким началом.
function Import.any(start: string): boolean
	for _, root in Import.files() do
		for name in index(root) do
			if name:sub(1, #start) == start then
				return true
			end
		end
	end
	return false
end

-- Все детали дома с таким началом имени, вместе с серым вариантом.
function Import.each(start: string, fn: (name: string, found: Instance) -> ())
	local roots = Import.files()
	local world = Workspace:FindFirstChild("World")
	if world then
		table.insert(roots, world)
	end
	for _, root in roots do
		for name, found in index(root) do
			if name:sub(1, #start) == start then
				fn(name, found)
			end
		end
	end
end

function Import.model(name: string): Instance?
	local models = ReplicatedStorage:FindFirstChild("Models")
	return if models then index(models)[name] else nil
end

function Import.parts(found: Instance): { BasePart }
	local out: { BasePart } = {}
	if found:IsA("BasePart") then
		table.insert(out, found)
	end
	for _, d in found:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end

-- Габариты по осям мира.
function Import.bounds(found: Instance): (Vector3, Vector3)
	local lo: Vector3, hi: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in Import.parts(found) do
		local cf, half = p.CFrame, p.Size / 2
		local x, y, z = cf.XVector * half.X, cf.YVector * half.Y, cf.ZVector * half.Z
		local e: Vector3 = Vector3.new(
			math.abs(x.X) + math.abs(y.X) + math.abs(z.X),
			math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y),
			math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)
		)
		lo = lo:Min(cf.Position - e) :: Vector3
		hi = hi:Max(cf.Position + e) :: Vector3
	end
	return lo, hi
end

local function median(list: { number }): number
	table.sort(list)
	local n = #list
	return if n % 2 == 1 then list[(n + 1) / 2] else (list[n / 2] + list[n / 2 + 1]) / 2
end

-- Как поставить файл, чтобы названные детали легли на план: поворот на четверти, масштаб, сдвиг.
-- nil — опорных деталей мало или файл на план не похож.
function Import.fit(root: Instance, goals: { [string]: Goal }): (number?, number, Vector3)
	local from: { Vector3 }, to: { Vector3 } = {}, {}
	for name, goal in goals do
		local found = index(root)[name]
		if found then
			local lo, hi = Import.bounds(found)
			table.insert(from, (lo + hi) / 2)
			table.insert(to, goal.at)
		end
	end
	if #from < 3 then
		return nil, 1, Vector3.zero
	end
	local best, bestTurn, bestScale, bestShift = math.huge, nil :: number?, 1, Vector3.zero
	for quarter = 0, 3 do
		local turn = CFrame.Angles(0, quarter * math.pi / 2, 0)
		local a, b = Vector3.zero, Vector3.zero
		local turned = {}
		for i, p in from do
			turned[i] = turn * p
			a += turned[i] / #from
			b += to[i] / #from
		end
		local top, low = 0, 0
		for i, p in turned do
			top += (p - a):Dot(to[i] - b)
			low += (p - a):Dot(p - a)
		end
		local scale = if low > 1e-6 then top / low else 1
		if scale <= 0 then
			continue
		end
		if math.abs(scale - 1) < 0.02 then
			scale = 1
		end
		-- медиана, а не среднее: одна ошибочная деталь не должна сдвигать весь дом
		local xs, ys, zs = {}, {}, {}
		for i, p in turned do
			local d = to[i] - p * scale
			table.insert(xs, d.X)
			table.insert(ys, d.Y)
			table.insert(zs, d.Z)
		end
		local shift = Vector3.new(median(xs), median(ys), median(zs))
		local off = {}
		for i, p in turned do
			table.insert(off, (p * scale + shift - to[i]).Magnitude)
		end
		local score = median(off)
		if score < best then
			best, bestTurn, bestScale, bestShift = score, quarter, scale, shift
		end
	end
	if best > 4 then
		return nil, 1, Vector3.zero
	end
	return bestTurn, bestScale, bestShift
end

function Import.move(root: Instance, quarter: number, scale: number, shift: Vector3)
	local to = CFrame.new(shift) * CFrame.Angles(0, quarter * math.pi / 2, 0)
	for _, p in Import.parts(root) do
		local cf = p.CFrame
		p.Size *= scale
		p.CFrame = to * (CFrame.new(cf.Position * scale) * cf.Rotation)
	end
end

-- Только картинка: ни столкновений, ни лучей, ни касаний, ни связок, ни чужих скриптов.
function Import.still(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
end

return Import
