--!strict
-- Сидит ли человек. Humanoid.SeatPart движок иногда не очищает после вставания (devforum.roblox.com/t/3657125),
-- поэтому верим только шву: SeatWeld на сиденье, другой конец которого — корень этого человека.

local Seats = {}

-- Шов, который держит человека на сиденье, или nil.
function Seats.weld(humanoid: Humanoid): JointInstance?
	local seat = humanoid.SeatPart
	local root = humanoid.RootPart
	if not seat or not root then
		return nil
	end
	for _, d in seat:GetChildren() do
		if d.Name == "SeatWeld" and d:IsA("JointInstance") and d.Part1 == root then
			return d
		end
	end
	return nil
end

function Seats.sits(humanoid: Humanoid): boolean
	return Seats.weld(humanoid) ~= nil
end

return Seats
