--!strict
-- Одно главное действие для большой кнопки. Условия те же, что проверит сервер, только без запаса:
-- кнопка обещает лишь то, что случится.
local Config = require("./Config")
local Geo = require("./Geo")
local Hold = require("./Hold")
local Layout = require("./Layout")
local Reach = require("./Reach")
local Types = require("./Types")
local Water = require("./Water")

export type Offer = { action: string, arg: any?, key: string, urgent: boolean }
-- Чего нет в снимке: где сейчас морж и остальные люди. Ключи — строки, как в снимке.
export type Near = { host: { x: number, z: number }?, players: { [string]: { x: number, y: number, z: number } }? }

type Snapshot = Types.Snapshot
type PlayerView = Types.PlayerView

local Offer = {}

local large: { [string]: boolean } = {}
for _, it in Layout.loot do
	large[it.id] = it.size == "large"
end

local function offer(action: string, key: string, arg: any?, urgent: boolean?): Offer
	return { action = action, arg = arg, key = key, urgent = urgent == true }
end

local function cut(s: Snapshot, id: number, x: number, z: number, near: Near): Offer?
	if near.players == nil then
		return nil
	end
	for key, at in near.players do
		local q = s.players[key]
		local other = tonumber(key)
		if q and q.rope and other ~= nil and other ~= id then
			local hx, hz = at.x, at.z
			if near.host then
				hx, hz = near.host.x, near.host.z
			end
			local dx, dz = hx - at.x, hz - at.z
			local k = math.clamp(((x - at.x) * dx + (z - at.z) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
			if Geo.distance(x, z, at.x + dx * k, at.z + dz * k) <= Config.attack.rope.cutRange then
				return offer("cut", "btn.cut", other, true)
			end
		end
	end
	return nil
end

local function inHold(s: Snapshot, p: PlayerView, x: number, y: number, z: number, now: number): Offer?
	local loud = s.run.phase ~= "quiet"
	local open = if loud then p.bellAt == nil or now >= p.bellAt else s.host.belly
	if open and s.host.act ~= "inhale" and Reach.inHold(x, z, Hold.bell, 0) then
		return offer("bell", "btn.bell", nil, true)
	end
	if p.holds == nil and s.items.heart.state == "chest" and Reach.inHold(x, z, Hold.chest, 0) then
		return offer("heart", "btn.heart")
	end
	for i, got in s.pearls do
		if not got and Reach.inHold(x, z, Hold.pearls[i], 0) then
			return offer("pearl", "btn.pearl", i)
		end
	end
	if (p.swing == nil or now >= p.swing) and Hold.swing(x, y, z) then
		return offer("swing", "btn.swing")
	end
	return nil
end

local function busy(s: Snapshot, id: number, p: PlayerView, now: number): boolean
	local h = s.host
	return (p.down ~= nil and p.down > now)
		or (p.smile ~= nil and p.smile > now)
		or (h.act == "take" and h.target ~= nil and (h.target == id or p.helper == h.target))
end

local function take(s: Snapshot, x: number, y: number, z: number, now: number, near: Near): Offer?
	local best, bestD = nil, math.huge
	for id, item in s.items do
		local played = item.state == "host" and s.host.act == "chore" and s.host.chore == id
		if item.state == "shelf" or item.state == "floor" or item.state == "float" or played then
			local iy = if item.state == "float" then math.max(item.y, Water.at(s.water, now, item.x, item.z)) else item.y
			local d = Geo.distance(x, z, item.x, item.z)
			if d < bestD and Reach.item(x, y, z, item.x, iy, item.z, 0) then
				best, bestD = offer("take", "btn.take", id), d
			end
		elseif item.state == "held" and large[id] and item.by ~= nil and near.players then
			local key = tostring(item.by)
			local lead, at = s.players[key], near.players[key]
			if lead and at and lead.helper == nil and lead.alarm == nil and lead.rope == nil and not busy(s, item.by, lead, now) then
				local d = Geo.distance(x, z, at.x, at.z)
				if d < bestD and Reach.near(x, y, z, at.x, at.y, at.z, Config.carry.helperJoin, 6) then
					best, bestD = offer("help", "btn.help", id), d
				end
			end
		end
	end
	return best
end

function Offer.best(s: Snapshot, id: number, x: number, y: number, z: number, now: number, near: Near?): Offer?
	local p = s.players[tostring(id)]
	local phase = s.run.phase
	if p == nil or phase == "door" or phase == "result" then
		return nil
	end
	local around: Near = near or {}
	if p.alarm then
		return if p.alarm.trust then offer("polite", "btn.polite", nil, true) else nil
	end
	if p.rope then
		return offer("struggle", "btn.struggle", nil, true)
	end
	if busy(s, id, p, now) then
		return nil
	end
	if p.state == "tub" then
		if s.tub.state == "sailing" then
			return offer("row", "btn.row")
		end
		return if s.wheel.openAt == nil then offer("stand", "btn.stand") else nil
	elseif p.state == "hold" then
		return inHold(s, p, x, y, z, now)
	elseif p.state ~= "house" then
		return nil
	end

	local quiet = phase == "quiet"
	local h = s.host
	local rope = if p.cutting then nil else cut(s, id, x, z, around)
	if rope then
		return rope
	end
	if quiet and h.act == "yawn" and p.holds == nil and s.tea.divers < Config.tea.seats and Reach.mouth(x, y, z, 0) then
		return offer("dive", "btn.dive", nil, true)
	end
	local host = around.host
	local glows = h.belly and h.act ~= "inhale" and h.act ~= "sneeze"
	if host then
		if h.thirsty and p.holds == "tea" and Reach.host(x, z, host.x, host.z, Config.tea.giveRange, 0) then
			return offer("give", "btn.give")
		end
		if h.free and p.holds == "favour" and Reach.host(x, z, host.x, host.z, Config.favour.range, 0) then
			return offer("serve", "btn.serve")
		end
		if glows and p.holds == "pepper" and Reach.host(x, z, host.x, host.z, Config.hold.pepperRange, 0) then
			return offer("pepper", "btn.pepper", nil, true)
		end
	end
	if glows and p.holds == nil and s.pepper.state == "table" and Reach.pepper(x, y, z, 0) then
		return offer("pot", "btn.pot", nil, true)
	end
	-- пока ворота закрыты, у ванны нужнее складывать добычу, чем сидеть
	if s.wheel.openAt ~= nil and s.tub.state ~= "arrived" and Reach.tub(x, z, s.tub.s, Config.tub.boardRange, 0) then
		return offer("sit", "btn.sit", nil, true)
	end
	if phase == "loud" and s.wheel.openAt == nil and Reach.wheel(x, y, z, 0) then
		return if p.turning then nil else offer("wheel", "btn.wheel", true)
	end
	if p.holds ~= nil then
		if s.items[p.holds] ~= nil and Reach.tub(x, z, s.tub.s, Config.quiet.depositRange, 0) then
			return offer("put", "btn.put")
		end
		return nil
	end
	if quiet and s.tea.state == "ready" and Reach.kettle(x, y, z, 0) then
		return offer("tea", "btn.tea")
	end
	local item = take(s, x, y, z, now, around)
	if item then
		return item
	end
	-- просимое — только когда брать больше нечего
	local f = s.favour
	if quiet and f and f.state == "wait" and Reach.favour(x, y, z, f.x, f.y, f.z, 0) then
		return offer("fetch", "btn.fetch")
	end
	local g = s.run.gong
	local struck = g ~= nil and table.find(g.by, id) ~= nil
	if quiet and not struck and now - s.run.start >= Config.gong.minTime and Reach.gong(x, y, z, 0) then
		return offer("gong", "btn.gong")
	end
	return nil
end

return Offer
