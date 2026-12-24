--!strict
-- Помост золотых: стоять на нём может только хозяин «Золотого контейнера». Остальных мягко ставим рядом со ступеньками.
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Seat = require("./Seat")
local Shop = require("./Shop")

local Vip = {}
local HALF = Vector3.new(7.4, 4.5, 3.4) -- кто стоит на помосте: пол его на 0,2 ниже Places.vip. Выше — просто перепрыгивает
local OUT = Places.vip * CFrame.new(-5.4, 0, -8) -- перед ступеньками, лицом к площадке
local told: { [Player]: number } = {}

function Vip.inside(at: Vector3): boolean
	local p = Places.vip:PointToObjectSpace(at)
	return math.abs(p.X) < HALF.X and math.abs(p.Z) < HALF.Z and p.Y > -1 and p.Y < HALF.Y
end

local nextLook = 0
function Vip.frame(now: number)
	if now < nextLook then
		return
	end
	nextLook = now + 0.2
	for _, seat in Seat.list() do
		local player = seat.player
		local body = player.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		if body and root and root:IsA("BasePart") and not Shop.has(player, "gold") and Shop.knows(player, "gold") and Vip.inside(root.Position) then
			body:PivotTo(OUT)
			if (told[player] or 0) < now then
				told[player] = now + 8
				Seat.toast(player, "Помост — для хозяев «Золотого контейнера».")
			end
		end
	end
end
function Vip.leave(player: Player)
	told[player] = nil
end

return Vip
