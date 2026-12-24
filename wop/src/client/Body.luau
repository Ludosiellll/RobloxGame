--!strict
-- Двигать модель из мира: детали помнят своё место от точки опоры, поэтому не разъезжаются, сколько ни двигай.
local Body = {}
export type Body = { model: Model, parts: { BasePart }, rel: { CFrame }, size: { Vector3 }, k: number, to: { CFrame }, height: number }

-- Опора — начало координат заготовки со склада (атрибут Foot), у остальных — середина низа.
function Body.of(m: Model): Body
	local foot = m:GetAttribute("Foot") :: CFrame?
	local box, extent = m:GetBoundingBox()
	local base = if foot then m:GetPivot() * foot else box * CFrame.new(0, -extent.Y / 2, 0)
	local back = base:Inverse()
	local b: Body = { model = m, parts = {}, rel = {}, size = {}, k = 1, to = {}, height = extent.Y }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(b.parts, p)
			table.insert(b.rel, back * p.CFrame)
			table.insert(b.size, p.Size)
		end
	end
	return b
end
function Body.put(b: Body, at: CFrame, k: number?)
	local s = k or 1
	if s ~= b.k then
		b.k = s
		for i, p in b.parts do
			p.Size = b.size[i] * s
		end
	end
	for i, r in b.rel do
		b.to[i] = at * (if s == 1 then r else CFrame.new(r.Position * s) * r.Rotation)
	end
	workspace:BulkMoveTo(b.parts, b.to, Enum.BulkMoveMode.FireCFrameChanged)
end
function Body.show(b: Body, parent: Instance)
	b.model.Parent = parent
end
function Body.drop(b: Body?)
	if b then
		b.model:Destroy()
	end
end

return Body
