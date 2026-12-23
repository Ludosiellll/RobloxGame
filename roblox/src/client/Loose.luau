--!strict
-- Детали дома, которые качаются: гонг, колокол, крышка сундука, маятник. Ищем по имени из docs/HOUSE_IMPORT.md,
-- а если имени нет — по месту: поэтому работает и с серым домом, и с домом из файла.

local Import = require("@game/ReplicatedStorage/Shared/Import")
local Store = require("./Store")

type Ctx = Store.Ctx
export type Swing = { parts: { { part: BasePart, home: CFrame } }, pivot: CFrame, last: number }

local Loose = {}

local BOB = Vector3.new(12, 6, -21.9)
local BEAT = 2 * math.pi / 2 -- туда и обратно за две секунды

local bob: Swing? = nil

-- inside отбирает детали по середине, если по имени name ничего не нашлось. Невидимые стены не трогаем.
function Loose.find(pivot: Vector3, inside: (at: Vector3, size: Vector3) -> boolean, name: string?): Swing
	local swing: Swing = { parts = {}, pivot = CFrame.new(pivot), last = 0 }
	local function take(part: BasePart)
		table.insert(swing.parts, { part = part, home = part.CFrame })
	end
	local found = if name then Import.house(name) else nil
	if found then
		for _, part in Import.parts(found) do
			take(part)
		end
		return swing
	end
	local roots: { Instance } = Import.files()
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(roots, world)
	end
	for _, root in roots do
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 and not d.CanCollide and inside(d.Position, d.Size) then
				take(d)
			end
		end
	end
	return swing
end

-- Поворот вокруг оси x (или z), проходящей через pivot.
function Loose.turn(swing: Swing, angle: number, axis: string?)
	if math.abs(angle - swing.last) < 1e-4 then
		return
	end
	swing.last = angle
	local turned = swing.pivot * (if axis == "z" then CFrame.Angles(0, 0, angle) else CFrame.Angles(angle, 0, 0)) * swing.pivot:Inverse()
	for _, p in swing.parts do
		p.part.CFrame = turned * p.home
	end
end

function Loose.start(_ctx: Ctx)
	bob = Loose.find(BOB, function()
		return false
	end, "clock-bob")
end

function Loose.step(ctx: Ctx, _dt: number)
	if bob then
		Loose.turn(bob, 0.16 * math.sin(ctx.store.now() * BEAT), "z")
	end
end

return Loose
