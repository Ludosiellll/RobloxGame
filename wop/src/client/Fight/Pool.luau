--!strict
-- Запас деталей для эффектов: берём и возвращаем, ничего не создаём посреди боя. Все движения кадра уходят одним вызовом.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Pool = {}
Pool.small = UserInputService.TouchEnabled -- телефон: запас и число брызг меньше
Pool.AWAY = CFrame.new(0, -4000, 0)

local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace
Pool.folder = folder

export type Shape = string -- box, ball, cyl, wedge, ring или kit:имя — деталь из набора лепки, у каждой свой запас
export type Bit = { part: BasePart, shape: Shape, at: CFrame, size: Vector3, used: boolean, mesh: SpecialMesh?, color: Color3 }

local free: { [string]: { Bit } } = { box = {}, ball = {}, cyl = {}, wedge = {}, ring = {} }
local parts: { BasePart }, frames: { CFrame } = {}, {}
Pool.count = 0
Pool.used = 0 -- сколько сейчас в деле
Pool.cap = math.huge -- больше этого мелочь не появляется: Свалка на телефоне держит общий счёт деталей
local room: { [string]: number } = {} -- сколько простых деталей держать; созданные сверх того после приёма удаляем
local KEEP, spare = 20, 0 -- столько деталей лепки ждёт следующего броска (рой из двух сеток — 18), лишние удаляем: запас не растёт

-- кольцо: старая сетка самого Roblox, размер снят с файла
local RING, RING_SIZE = "rbxassetid://3270017", Vector3.new(1.115, 1.115, 0.8)

-- деталь лепки: копия из набора, а пока его нет — шар того же размера
local function sculpt(name: string): BasePart
	local kit = ReplicatedStorage:FindFirstChild("Kit")
	local from = kit and kit:FindFirstChild(name)
	if from and from:IsA("BasePart") then
		return from:Clone()
	end
	local p = Instance.new("Part")
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function new(shape: Shape): Bit
	local p: BasePart
	if shape:sub(1, 4) == "kit:" then
		p = sculpt(shape:sub(5))
		p.Name = shape:sub(5)
	elseif shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if shape == "cyl" then
			q.Shape = Enum.PartType.Cylinder
		elseif shape == "ball" then
			q.Shape = Enum.PartType.Ball
		end
		p = q
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	if p:IsA("Part") or p:IsA("WedgePart") then
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	end
	p.Size = Vector3.one
	p.CFrame = Pool.AWAY
	local mesh: SpecialMesh? = nil
	if shape == "ring" then
		mesh = Instance.new("SpecialMesh");
		(mesh :: SpecialMesh).MeshType = Enum.MeshType.FileMesh;
		(mesh :: SpecialMesh).MeshId = RING;
		(mesh :: SpecialMesh).Parent = p
	end
	p.Parent = folder
	Pool.count += 1
	return { part = p, shape = shape, at = Pool.AWAY, size = Vector3.one, used = false, mesh = mesh, color = p.Color }
end

function Pool.start()
	local k = if Pool.small then 1 else 2
	local stock: { [string]: number } = { box = 70 * k, ball = 60 * k, cyl = 32, wedge = if Pool.small then 26 else 64, ring = if Pool.small then 6 else 10 } -- запас и есть предел мелочи: на телефоне счёт деталей расписан до штуки
	for shape, n in stock do
		room[shape] = n + 12
		for _ = 1, n do
			table.insert(free[shape], new(shape :: any))
		end
	end
end

-- Размер меняем, только если он правда другой: для движка это дорого.
function Pool.size(b: Bit, size: Vector3)
	if (b.size - size).Magnitude > 0.004 then
		b.size = size
		if b.mesh then
			b.mesh.Scale = Vector3.new(size.X, size.Y, size.Z) / RING_SIZE
		else
			b.part.Size = size
		end
	end
end
function Pool.paint(b: Bit, color: Color3, material: Enum.Material?, trans: number?)
	if b.color ~= color then
		b.color = color
		b.part.Color = color
	end
	local m, t = material or Enum.Material.SmoothPlastic, trans or 0
	if b.part.Material ~= m then
		b.part.Material = m
	end
	if b.part.Transparency ~= t then
		b.part.Transparency = t
	end
end

-- Запас кончился — nil: мелочь просто не появится. must — создать ещё, это крупная вещь сцены.
function Pool.take(shape: Shape, size: Vector3, color: Color3, material: Enum.Material?, trans: number?, must: boolean?): Bit?
	if not must and Pool.used >= Pool.cap then
		return nil
	end
	free[shape] = free[shape] or {}
	local b = table.remove(free[shape])
	if not b then
		if not must then
			return nil
		end
		b = new(shape)
	elseif shape:sub(1, 4) == "kit:" then
		spare -= 1
	end
	local x = b :: Bit
	x.used = true
	Pool.used += 1
	Pool.size(x, size)
	Pool.paint(x, color, material, trans)
	return x
end
function Pool.give(b: Bit)
	if b.used then
		b.used = false
		Pool.used -= 1
		if b.shape:sub(1, 4) == "kit:" then
			if spare >= KEEP then
				Pool.count -= 1
				b.part:Destroy()
				return
			end
			spare += 1
		elseif #free[b.shape] >= (room[b.shape] or math.huge) then
			Pool.count -= 1
			b.part:Destroy()
			return
		end
		Pool.move(b, Pool.AWAY)
		table.insert(free[b.shape], b)
	end
end

function Pool.move(b: Bit, cf: CFrame)
	b.at = cf
	table.insert(parts, b.part)
	table.insert(frames, cf)
end
-- То же для чужих деталей: обломки бойца, след оружия.
function Pool.shift(part: BasePart, cf: CFrame)
	table.insert(parts, part)
	table.insert(frames, cf)
end
function Pool.flush()
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
end

return Pool
