--!strict
-- Детали дома, которые качаются: гонг, колокол, крышка сундука. Ищем по месту, а не по имени,
-- поэтому работает и с серым домом, и с импортированным.

local Loose = {}

export type Swing = { parts: { { part: BasePart, home: CFrame } }, pivot: CFrame, last: number }

local function roots(): { Instance }
	local out: { Instance } = {}
	for _, name in { "World", "WalrusHouse" } do
		local found = workspace:FindFirstChild(name)
		if found then
			table.insert(out, found)
		end
	end
	return out
end

-- inside отбирает детали по середине. Невидимые стены не трогаем.
function Loose.find(pivot: Vector3, inside: (at: Vector3, size: Vector3) -> boolean): Swing
	local swing: Swing = { parts = {}, pivot = CFrame.new(pivot), last = 0 }
	for _, root in roots() do
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 and not d.CanCollide and inside(d.Position, d.Size) then
				table.insert(swing.parts, { part = d, home = d.CFrame })
			end
		end
	end
	return swing
end

-- Поворот вокруг оси x, проходящей через pivot.
function Loose.turn(swing: Swing, angle: number)
	if math.abs(angle - swing.last) < 1e-4 then
		return
	end
	swing.last = angle
	local turned = swing.pivot * CFrame.Angles(angle, 0, 0) * swing.pivot:Inverse()
	for _, p in swing.parts do
		p.part.CFrame = turned * p.home
	end
end

return Loose
