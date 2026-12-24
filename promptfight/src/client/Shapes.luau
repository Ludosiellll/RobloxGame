--!strict
-- Детали: коробка, шар любой вытянутости, цилиндр, конус и кольцо. Конуса и кольца среди деталей Roblox нет,
-- поэтому берём две старые сетки самого Roblox; не загрузились — конус складываем из четырёх клиньев, кольцо из брусков.
local ContentProvider = game:GetService("ContentProvider")

local Shapes = {}

local CONE, RING = "rbxassetid://1033714", "rbxassetid://3270017"
-- собственные размеры сеток: измерены по файлам
local CONE_SIZE, RING_SIZE = Vector3.new(2.009, 0.75, 2.009), Vector3.new(1.115, 1.115, 0.8)
Shapes.meshes = true

local parts: { BasePart }, frames: { CFrame } = {}, {}

-- Все движения за кадр уходят одним вызовом: на телефоне это главный запас скорости.
function Shapes.move(part: BasePart, cf: CFrame)
	table.insert(parts, part)
	table.insert(frames, cf)
end
function Shapes.flush()
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
end

-- Для окошек альбома: там пакетный перенос не годится.
function Shapes.place()
	for i, p in parts do
		p.CFrame = frames[i]
	end
	table.clear(parts)
	table.clear(frames)
end

function Shapes.preload()
	local ok = pcall(function()
		ContentProvider:PreloadAsync({ CONE, RING }, function(_, status: Enum.AssetFetchStatus)
			if status == Enum.AssetFetchStatus.Failure then
				Shapes.meshes = false
			end
		end)
	end)
	Shapes.meshes = Shapes.meshes and ok
end

local function plain(class: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance?): BasePart
	local p = Instance.new(class :: any) :: BasePart
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = size.X * size.Y * size.Z > 0.6
	p.Parent = parent
	return p
end
Shapes.plain = plain

export type Bit = { part: BasePart, at: CFrame, size: Vector3, mesh: DataModelMesh?, unit: Vector3? }

-- Одна фигура чертежа: обычно одна деталь, без сеток — несколько.
function Shapes.make(s: string, size: Vector3, color: Color3, glow: boolean, parent: Instance): { Bit }
	local out: { Bit } = {}
	if s == "box" then
		out[1] = { part = plain("Part", size, CFrame.identity, color, parent), at = CFrame.identity, size = size }
	elseif s == "ball" then
		local round = glow and math.max(size.X, size.Y, size.Z) < 1.25 * math.min(size.X, size.Y, size.Z)
		local p = plain("Part", size, CFrame.identity, color, parent)
		if round then
			(p :: Part).Shape = Enum.PartType.Ball
		else
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		out[1] = { part = p, at = CFrame.identity, size = size }
	elseif s == "cyl" then
		if math.abs(size.X - size.Z) < 0.06 * size.X then
			local turned = Vector3.new(size.Y, size.X, size.X)
			local p = plain("Part", turned, CFrame.identity, color, parent);
			(p :: Part).Shape = Enum.PartType.Cylinder
			out[1] = { part = p, at = CFrame.Angles(0, 0, math.pi / 2), size = turned }
		else -- овальный: сетка стоит вдоль Y и берёт меньшую сторону, до овала её тянет Scale
			local d = math.min(size.X, size.Z)
			local round = Vector3.new(d, size.Y, d)
			local p = plain("Part", round, CFrame.identity, color, parent)
			local m = Instance.new("CylinderMesh")
			m.Scale = Vector3.new(size.X / d, 1, size.Z / d)
			m.Parent = p
			out[1] = { part = p, at = CFrame.identity, size = round }
		end
	elseif Shapes.meshes then
		local p = plain("Part", size, CFrame.identity, color, parent)
		local m, unit = Instance.new("SpecialMesh"), if s == "cone" then CONE_SIZE else RING_SIZE
		m.MeshType = Enum.MeshType.FileMesh
		m.MeshId = if s == "cone" then CONE else RING
		m.Scale = size / unit
		m.Parent = p
		out[1] = { part = p, at = CFrame.identity, size = size, mesh = m, unit = unit }
	elseif s == "cone" then
		local half = Vector3.new(size.X / 2, size.Y, size.Z / 2)
		for i = 0, 3 do
			local flat = if i % 2 == 0 then half else Vector3.new(half.Z, half.Y, half.X)
			local turn = CFrame.Angles(0, i * math.pi / 2, 0)
			-- высокий угол CornerWedge — справа спереди, он смотрит в середину
			table.insert(out, { part = plain("CornerWedgePart", flat, CFrame.identity, color, parent), at = turn * CFrame.new(-flat.X / 2, 0, flat.Z / 2), size = flat })
		end
	else
		for i = 0, 7 do
			local a = i * math.pi / 4
			local long = Vector3.new(size.X * 0.36, size.Y * 0.2, size.Z * 0.2)
			table.insert(out, { part = plain("Part", long, CFrame.identity, color, parent), at = CFrame.new(math.cos(a) * size.X * 0.42, math.sin(a) * size.Y * 0.42, 0) * CFrame.Angles(0, 0, a + math.pi / 2), size = long })
		end
	end
	if glow then
		for _, b in out do
			b.part.Material = Enum.Material.Neon
		end
	end
	return out
end

-- k — множители по осям самой фигуры
function Shapes.resize(b: Bit, k: Vector3)
	local turned = b.at * CFrame.new()
	-- оси детали могут быть повёрнуты относительно фигуры на прямой угол
	local x, y, z = turned.RightVector, turned.UpVector, turned.LookVector
	local own = Vector3.new(math.abs(x.X) * k.X + math.abs(x.Y) * k.Y + math.abs(x.Z) * k.Z, math.abs(y.X) * k.X + math.abs(y.Y) * k.Y + math.abs(y.Z) * k.Z, math.abs(z.X) * k.X + math.abs(z.Y) * k.Y + math.abs(z.Z) * k.Z)
	b.part.Size = b.size * own
	if b.mesh and b.unit then
		(b.mesh :: SpecialMesh).Scale = b.size * own / b.unit
	end
end

return Shapes
