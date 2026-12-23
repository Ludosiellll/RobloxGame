--!strict
-- Рисованные предметы из простых тел. Спецификация — список тел, Group — жёсткая группа, которую двигают целиком.
-- Столкновений, лучей и касаний у этих частей нет: правила считает Layout.

local Batch = require("./Batch")

export type Kind = "box" | "egg" | "ball" | "rod" | "wedge"
export type Spec = { kind: Kind, size: Vector3, at: CFrame, color: Color3, glow: boolean?, alpha: number?, name: string? }
export type Group = {
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	sizes: { Vector3 },
	scale: number,
	shown: boolean,
	home: Instance,
	last: CFrame?,
}

local Shapes = {}

local rad = math.rad

-- Углы в градусах, порядок как у CFrame.Angles.
local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(rad(rx or 0), rad(ry or 0), rad(rz or 0))
end
Shapes.at = at

function Shapes.box(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, rx: number?, ry: number?, rz: number?): Spec
	return { kind = "box" :: Kind, size = Vector3.new(sx, sy, sz), at = at(x, y, z, rx, ry, rz), color = color }
end

-- Яйцо: шар, вытянутый по размеру. Светиться не умеет (Neon не действует на SpecialMesh), для света есть ball.
function Shapes.egg(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, rx: number?, ry: number?, rz: number?): Spec
	return { kind = "egg" :: Kind, size = Vector3.new(sx, sy, sz), at = at(x, y, z, rx, ry, rz), color = color }
end

function Shapes.ball(d: number, x: number, y: number, z: number, color: Color3): Spec
	return { kind = "ball" :: Kind, size = Vector3.new(d, d, d), at = CFrame.new(x, y, z), color = color }
end

-- Палка вдоль оси y толщиной d. У цилиндра Roblox ось — x, поэтому доворот внутри.
function Shapes.rod(d: number, length: number, x: number, y: number, z: number, color: Color3, rx: number?, ry: number?, rz: number?): Spec
	return { kind = "rod" :: Kind, size = Vector3.new(length, d, d), at = at(x, y, z, rx, ry, rz) * CFrame.Angles(0, 0, math.pi / 2), color = color }
end

function Shapes.wedge(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, rx: number?, ry: number?, rz: number?): Spec
	return { kind = "wedge" :: Kind, size = Vector3.new(sx, sy, sz), at = at(x, y, z, rx, ry, rz), color = color }
end

function Shapes.glow(spec: Spec): Spec
	spec.glow = true
	return spec
end

function Shapes.fade(spec: Spec, alpha: number): Spec
	spec.alpha = alpha
	return spec
end

function Shapes.named(spec: Spec, name: string): Spec
	spec.name = name
	return spec
end

-- Кольцо из count яиц вокруг оси y.
function Shapes.ring(out: { Spec }, count: number, radius: number, thick: number, y: number, color: Color3)
	local length = 2 * math.pi * radius / count * 1.15
	for i = 1, count do
		local a = i / count * math.pi * 2
		table.insert(out, Shapes.egg(length, thick, thick, math.sin(a) * radius, y, math.cos(a) * radius, color, 0, math.deg(a), 0))
	end
end

local SHAPE: { [Kind]: Enum.PartType } = {
	box = Enum.PartType.Block,
	egg = Enum.PartType.Block,
	ball = Enum.PartType.Ball,
	rod = Enum.PartType.Cylinder,
	wedge = Enum.PartType.Wedge,
}

local function mute(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

function Shapes.part(spec: Spec, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Shape = SHAPE[spec.kind]
	p.Size = spec.size
	p.CFrame = spec.at
	p.Color = spec.color
	p.Material = if spec.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Transparency = spec.alpha or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	mute(p)
	if spec.name then
		p.Name = spec.name
	end
	if spec.kind == "egg" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

-- pivot — точка в координатах спецификации, которая становится началом группы.
function Shapes.group(name: string, specs: { Spec }, parent: Instance, pivot: Vector3?): Group
	local model = Instance.new("Model")
	model.Name = name
	local group: Group = { model = model, parts = {}, offsets = {}, sizes = {}, scale = 1, shown = true, home = parent, last = nil }
	local back = CFrame.new(-(pivot or Vector3.zero))
	for _, spec in specs do
		table.insert(group.parts, Shapes.part(spec, model))
		table.insert(group.offsets, back * spec.at)
		table.insert(group.sizes, spec.size)
	end
	model.Parent = parent
	return group
end

-- Готовая модель вместо заглушки: подгоняется по наибольшему размеру, низ по центру становится началом.
function Shapes.fromModel(source: Instance, name: string, size: number, parent: Instance): Group?
	local model = Instance.new("Model")
	model.Name = name
	local copy = source:Clone()
	copy.Parent = model
	local parts: { BasePart } = {}
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			mute(d)
			table.insert(parts, d)
			local cf, half = d.CFrame, d.Size / 2
			local e = Vector3.new(
				math.abs(cf.XVector.X) * half.X + math.abs(cf.YVector.X) * half.Y + math.abs(cf.ZVector.X) * half.Z,
				math.abs(cf.XVector.Y) * half.X + math.abs(cf.YVector.Y) * half.Y + math.abs(cf.ZVector.Y) * half.Z,
				math.abs(cf.XVector.Z) * half.X + math.abs(cf.YVector.Z) * half.Y + math.abs(cf.ZVector.Z) * half.Z
			)
			lo = lo:Min(cf.Position - e)
			hi = hi:Max(cf.Position + e)
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	if #parts == 0 then
		model:Destroy()
		return nil
	end
	local span = hi - lo
	local fit = size / math.max(span.X, span.Y, span.Z, 0.01)
	local base = CFrame.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	local group: Group = { model = model, parts = parts, offsets = {}, sizes = {}, scale = 0, shown = true, home = parent, last = nil }
	for _, p in parts do
		local rel = base:ToObjectSpace(p.CFrame)
		table.insert(group.offsets, CFrame.new(rel.Position * fit) * rel.Rotation)
		table.insert(group.sizes, p.Size * fit)
	end
	Shapes.scale(group, 1)
	model.Parent = parent
	return group
end

function Shapes.place(group: Group, cf: CFrame)
	if not group.shown or group.last == cf then
		return
	end
	group.last = cf
	local k = group.scale
	local offsets = group.offsets
	for i, part in group.parts do
		local o = offsets[i]
		Batch.move(part, if k == 1 then cf * o else cf * CFrame.new(o.Position * k) * o.Rotation)
	end
end

-- Меняет размеры частей: дорого, звать только в коротких моментах.
function Shapes.scale(group: Group, k: number)
	if math.abs(group.scale - k) < 0.004 then
		return
	end
	group.scale = k
	group.last = nil
	for i, part in group.parts do
		part.Size = group.sizes[i] * k
	end
end

function Shapes.show(group: Group, on: boolean)
	if group.shown ~= on then
		group.shown = on
		group.last = nil
		group.model.Parent = if on then group.home else nil
	end
end

function Shapes.paint(group: Group, color: Color3, name: string?)
	for _, part in group.parts do
		if name == nil or part.Name == name then
			part.Color = color
		end
	end
end

function Shapes.find(group: Group, name: string): BasePart?
	for _, part in group.parts do
		if part.Name == name then
			return part
		end
	end
	return nil
end

-- Контур тушью вокруг всего, что лежит в container. Один Highlight на много предметов.
function Shapes.outline(container: Instance, color: Color3)
	local h = Instance.new("Highlight")
	h.Name = "Ink"
	h.FillTransparency = 1
	h.OutlineColor = color
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = container
	h.Parent = container
end

function Shapes.light(parent: Instance, color: Color3, brightness: number, range: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = false
	l.Parent = parent
	return l
end

return Shapes
