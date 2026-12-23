--!strict
-- Одна стрелка и одна строка за раз. Новичку — в тихой части, внутри моржа и в громкой части — всем.
local Geo = require("./Geo")
local Hold = require("./Hold")
local Layout = require("./Layout")
local Offer = require("./Offer")
local Types = require("./Types")
local Water = require("./Water")

export type Step = { x: number, y: number, z: number, key: string }

type Snapshot = Types.Snapshot
type PlayerView = Types.PlayerView

local Guide = {}

local S = Layout.spots
local RUN_TO_CHEST = 9 -- столько уходит от колокола до сундука и обратно

local function tubStep(s: Snapshot, now: number, key: string): Step
	local t = Geo.railAt(Layout.rail, s.tub.s)
	return { x = t.x, y = Water.at(s.water, now, t.x, t.z) + 4, z = t.z, key = key }
end

local function nearestItem(s: Snapshot, x: number, z: number, now: number): Step?
	local best: Step? = nil
	local bestD = math.huge
	for _, item in s.items do
		if item.state == "shelf" or item.state == "floor" or item.state == "float" then
			local d = Geo.distance(x, z, item.x, item.z)
			if d < bestD then
				bestD = d
				local y = math.max(item.y, if item.state == "float" then Water.at(s.water, now, item.x, item.z) else item.y)
				best = { x = item.x, y = y + 2, z = item.z, key = "guide.grab" }
			end
		end
	end
	return best
end

local function inHold(s: Snapshot, p: PlayerView, now: number): Step?
	local function to(at: Hold.Place, key: string): Step
		return { x = at.x, y = at.y + 4, z = at.z, key = key }
	end
	if p.holds == "heart" or s.host.belly then
		return to(Hold.bell, "guide.bell")
	end
	local wait = if p.bellAt ~= nil then p.bellAt - now else 0
	if s.items.heart.state == "chest" and (p.voluntary or wait > RUN_TO_CHEST) then
		return to(Hold.chest, "guide.heart")
	end
	return to(Hold.bell, if wait > 0 then "guide.waitBell" else "guide.bell")
end

local function loud(s: Snapshot, p: PlayerView, x: number, z: number, now: number): Step?
	if p.rope then
		return nil
	end
	if p.state == "tub" then
		return tubStep(s, now, if s.tub.state == "sailing" then "guide.row" else "guide.wait")
	end
	if s.wheel.openAt ~= nil then
		return tubStep(s, now, "guide.tub")
	end
	if p.holds ~= nil then
		return tubStep(s, now, "guide.put")
	end
	if p.turning then
		return nil
	end
	if #s.wheel.turning >= 2 then
		return nearestItem(s, x, z, now)
	end
	return { x = S.wheel.x, y = S.wheel.y + 5, z = S.wheel.z, key = "guide.wheel" }
end

local function lessonStep(s: Snapshot, p: PlayerView, x: number, z: number, now: number, host: { x: number, z: number }?): Step?
	if p.alarm then
		return nil
	end
	if p.holds == "tea" then
		return if host then { x = host.x, y = 15, z = host.z, key = "guide.give" } else nil
	elseif p.holds ~= nil then
		return tubStep(s, now, "guide.put")
	end
	if s.host.act == "sip" or s.host.act == "yawn" then
		return { x = S.chairMouth.x, y = 8, z = S.chairMouth.z, key = if s.host.act == "yawn" then "guide.dive" else "guide.near" }
	end
	local spoon: Types.ItemView = s.items.spoon
	if s.tub.sum == 0 and spoon.state == "shelf" then
		return { x = spoon.x, y = spoon.y + 3, z = spoon.z, key = "guide.spoon" }
	end
	if s.tea.state == "ready" then
		return { x = S.kettle.x, y = S.kettle.y + 3, z = S.kettle.z, key = "guide.tea" }
	end
	return nearestItem(s, x, z, now)
end

-- lesson — показывать ли шаги тихой части. По умолчанию по метке новичка в снимке,
-- но она гаснет после первого промаха, поэтому клиент запоминает её на весь первый заход и передаёт сам.
function Guide.step(s: Snapshot, id: number, now: number, x: number, y: number, z: number, near: Offer.Near?, lesson: boolean?): Step?
	local p = s.players[tostring(id)]
	local phase = s.run.phase
	if p == nil or p.state == "wait" or p.state == "moving" or phase == "door" or phase == "result" then
		return nil
	end
	if p.state == "hold" then
		return inHold(s, p, now)
	end
	if phase ~= "quiet" then
		return loud(s, p, x, z, now)
	end
	local learning = if lesson ~= nil then lesson else p.newcomer
	return if learning then lessonStep(s, p, x, z, now, if near then near.host else nil) else nil
end

return Guide
