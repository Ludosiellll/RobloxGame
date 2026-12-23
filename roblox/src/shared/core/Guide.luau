--!strict
-- Одна стрелка и одна строка за раз. Внутри моржа и в громкой части — всем, в тихой — новичку,
-- а остальным только когда в руках просимое или перечница и когда брать больше нечего.
local Config = require("./Config")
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
local GALLERY = Layout.gallery
local RUN_TO_CHEST = 9 -- столько уходит от колокола до сундука и обратно
local FOOT = 2 -- на столько подножие лестницы ближе стены, у которой она начинается

local function tubStep(s: Snapshot, now: number, key: string): Step
	local t = Geo.railAt(Layout.rail, s.tub.s)
	return { x = t.x, y = Water.at(s.water, now, t.x, t.z) + 4, z = t.z, key = key }
end

-- Подножие ближней лестницы. Когда дом залит — место, где ступени выходят из воды.
local function foot(s: Snapshot, x: number, z: number, now: number): { x: number, y: number, z: number, zTop: number }
	local best, bestD = nil, math.huge
	local level = Water.level(s.water, now)
	for _, st in GALLERY.stairs do
		local at = { x = (st.x0 + st.x1) / 2, y = level, z = st.zBottom - math.max(FOOT, level / GALLERY.top * (st.zBottom - st.zTop)), zTop = st.zTop }
		local d = Geo.distance(x, z, at.x, at.z)
		if d < bestD then
			best, bestD = at, d
		end
	end
	return best :: any
end

-- К тому, что на галерее, ведёт не сквозь пол, а по лестнице: подножие, верхняя площадка, цель.
local function climb(s: Snapshot, x: number, y: number, z: number, now: number, to: Step): Step
	if y >= GALLERY.bottom then
		return to
	end
	for _, st in GALLERY.stairs do
		local h = GALLERY.top * (st.zBottom - z) / (st.zBottom - st.zTop)
		if x >= st.x0 - 0.5 and x <= st.x1 + 0.5 and z >= st.zTop - 1 and z <= st.zBottom and y >= h - 1.5 then
			return { x = (st.x0 + st.x1) / 2, y = GALLERY.top + 4, z = st.zTop - 2, key = "guide.stairs" }
		end
	end
	local at = foot(s, x, z, now)
	return { x = at.x, y = at.y + 4, z = at.z, key = "guide.stairs" }
end

local function nearestItem(s: Snapshot, x: number, y: number, z: number, now: number): Step?
	local best: Step? = nil
	local bestD = math.huge
	for _, item in s.items do
		if item.state == "shelf" or item.state == "floor" or item.state == "float" then
			local up = item.y >= GALLERY.bottom and y < GALLERY.bottom
			local d: number
			if up then
				local at = foot(s, x, z, now)
				d = Geo.distance(x, z, at.x, at.z) + (at.z - at.zTop) * 1.3 + Geo.distance(at.x, at.zTop, item.x, item.z)
			else
				d = Geo.distance(x, z, item.x, item.z)
			end
			if d < bestD then
				bestD = d
				local top = if item.state == "float" then math.max(item.y, Water.at(s.water, now, item.x, item.z)) else item.y
				local step = { x = item.x, y = top + 2, z = item.z, key = "guide.grab" }
				best = if up then climb(s, x, y, z, now, step) else step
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

local function loud(s: Snapshot, p: PlayerView, x: number, y: number, z: number, now: number): Step?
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
		return nearestItem(s, x, y, z, now)
	end
	return climb(s, x, y, z, now, { x = S.wheel.x, y = S.wheel.y + 5, z = S.wheel.z, key = "guide.wheel" })
end

-- Помочь хозяину или другу внутри может каждый, не только новичок.
local function errand(s: Snapshot, p: PlayerView, host: { x: number, z: number }?): Step?
	if p.holds == "favour" or p.holds == "pepper" then
		return if host then { x = host.x, y = 15, z = host.z, key = if p.holds == "favour" then "guide.serve" else "guide.pepper" } else nil
	end
	if p.holds == nil and s.host.belly and s.host.act ~= "inhale" and s.pepper.state == "table" then
		return { x = S.pepper.x, y = S.pepper.y + 3, z = S.pepper.z, key = "guide.pot" }
	end
	return nil
end

local function favourStep(s: Snapshot): Step?
	local f = s.favour
	return if f and f.state == "wait" then { x = f.x, y = f.y + 3, z = f.z, key = `guide.favour.{f.id}` } else nil
end

local function lessonStep(s: Snapshot, p: PlayerView, x: number, y: number, z: number, now: number, host: { x: number, z: number }?): Step?
	if p.holds == "tea" then
		return if host then { x = host.x, y = 15, z = host.z, key = "guide.give" } else nil
	elseif p.holds ~= nil then
		return tubStep(s, now, "guide.put")
	end
	if (s.host.act == "sip" or s.host.act == "yawn") and s.tea.divers < Config.tea.seats then
		return { x = S.chairMouth.x, y = 8, z = S.chairMouth.z, key = if s.host.act == "yawn" then "guide.dive" else "guide.near" }
	end
	local spoon: Types.ItemView = s.items.spoon
	if s.tub.sum == 0 and spoon.state == "shelf" then
		return { x = spoon.x, y = spoon.y + 3, z = spoon.z, key = "guide.spoon" }
	end
	if s.tea.state == "ready" then
		return { x = S.kettle.x, y = S.kettle.y + 3, z = S.kettle.z, key = "guide.tea" }
	end
	return nearestItem(s, x, y, z, now) or favourStep(s)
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
	local host = if near then near.host else nil
	if phase ~= "quiet" then
		return if p.holds == "pepper" then errand(s, p, host) else loud(s, p, x, y, z, now)
	end
	if p.alarm then
		return nil
	end
	local help = errand(s, p, host)
	if help or p.holds == "favour" or p.holds == "pepper" then
		return help
	end
	if if lesson ~= nil then lesson else p.newcomer then
		return lessonStep(s, p, x, y, z, now, host)
	end
	return if p.holds == nil and nearestItem(s, x, y, z, now) == nil then favourStep(s) else nil
end

return Guide
