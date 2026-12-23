--!strict
-- С какой скоростью человек идёт и плывёт. Клиент ставит её своему персонажу, сервер по ней ловит нечестных.
local Config = require("./Config")
local Layout = require("./Layout")
local Types = require("./Types")

local Move = {}

local C = Config.carry
local WADE = 1 -- с этой глубины вода мешает идти
local SWIM = 3.5 -- с этой он плывёт

local sizes: { [string]: string } = { heart = "heart", tea = "small", favour = "small", pepper = "small" }
for _, it in Layout.loot do
	sizes[it.id] = it.size
end

local function speeds(s: Types.Snapshot, p: Types.PlayerView): (number, number)
	local size = if p.holds ~= nil then sizes[p.holds] else nil
	if size == nil then
		return C.empty, C.swimEmpty
	elseif size == "medium" then
		return C.medium, C.swimMedium
	elseif size == "large" then
		if p.helper ~= nil then
			return C.largeTogether, C.swimLargeTogether
		end
		-- остался один играющий — катит, как одиночка
		return if s.run.count == 1 or s.run.active <= 1 then C.largeSolo else C.largeAloneInTeam, C.swimLargeAlone
	elseif size == "heart" then
		return C.heart, C.swimEmpty
	end
	return C.small, C.swimSmall
end

-- Стоит ли на месте: лежит, улыбается, на канате, пойман или сидит в ванне.
function Move.rooted(s: Types.Snapshot, id: number, now: number?): boolean
	local p = s.players[tostring(id)]
	if p == nil then
		return false
	end
	local t = now or 0
	local h = s.host
	return p.state == "tub"
		or p.rope ~= nil
		or (p.down ~= nil and p.down > t)
		or (p.smile ~= nil and p.smile > t)
		or (h.act == "take" and h.target ~= nil and (h.target == id or p.helper == h.target))
end

-- depth — сколько воды над полом под человеком. now уточняет сроки, без него верим снимку.
function Move.speed(s: Types.Snapshot, id: number, depth: number, now: number?): number
	local p = s.players[tostring(id)]
	if p == nil then
		return C.empty
	end
	if Move.rooted(s, id, now) then
		return 0
	end
	local walk, swim = speeds(s, p)
	swim = math.min(walk, swim)
	return walk + (swim - walk) * math.clamp((depth - WADE) / (SWIM - WADE), 0, 1)
end

return Move
