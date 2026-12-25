--!strict
-- Значки за вехи (data/Badges). Условие смотрит на сохранение, поэтому значок догонит и тех, кто дошёл до появления номера. Нет номера — тишина.
local BadgeService = game:GetService("BadgeService")

local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local List = require("@game/ReplicatedStorage/Shared/data/Badges")
local Season = require("@game/ReplicatedStorage/Shared/core/Season")

local Log = require("./Log")
local Seat = require("./Seat")
local Store = require("./Store")
local Train = require("./Train")

type Profile = Store.Profile
local Badges = {}
local EVERY, RETRY = 5, 120
local after: { [Player]: number } = {} -- Roblox отказал: до какого времени не спрашивать
local next_ = 0

-- Одноразовые дела в сохранении не видны: помечаем сами.
local function deed(p: Profile, key: string): boolean
	return type(p.more.deeds) == "table" and p.more.deeds[key] == true
end
Badges.rules = {
	win = function(p: Profile): boolean
		return p.wins >= 1
	end,
	floor2 = function(p: Profile): boolean
		return p.floors >= 2
	end,
	floor4 = function(p: Profile): boolean
		return p.floors >= 4
	end,
	gen5 = function(p: Profile): boolean
		return p.gen >= 5 or p.models > 0
	end,
	boss = function(p: Profile): boolean
		return deed(p, "boss")
	end,
	cage = function(p: Profile): boolean
		return deed(p, "cage") or p.prisoner ~= nil
	end,
	star5 = function(p: Profile): boolean
		for _, n in p.words do
			if Economy.stars(n) >= 5 then
				return true
			end
		end
		return false
	end,
	rooms = function(p: Profile): boolean
		local n = 0
		for _ in p.rooms do
			n += 1
		end
		return n >= 6
	end,
	season = function(p: Profile): boolean
		return p.season.free >= Season.STEPS
	end,
	ladder = function(p: Profile): boolean
		return p.rung >= Train.lastRung or p.models > 0
	end,
} :: { [string]: (Profile) -> boolean }

local function given(p: Profile): { [string]: boolean }
	if type(p.more.badges) ~= "table" then
		p.more.badges = {}
	end
	return p.more.badges
end

-- true — значок у игрока; nil — Roblox не ответил или значок выключен
local function award(user: number, id: number): boolean?
	local ok, has = pcall(function(): boolean
		if not (BadgeService :: any):GetBadgeInfoAsync(id).IsEnabled then
			return false
		end
		return (BadgeService :: any):AwardBadgeAsync(user, id) == true or BadgeService:UserHasBadgeAsync(user, id)
	end)
	return if ok and has then true else nil
end

function Badges.start()
	Seat.onDid(function(player, key)
		local p = Store.get(player)
		if p and (key == "boss" or key == "cage") then
			p.more.deeds = if type(p.more.deeds) == "table" then p.more.deeds else {}
			p.more.deeds[key] = true
		end
	end)
end
function Badges.leave(player: Player)
	after[player] = nil
end
-- За раз каждому не больше одного: у службы есть предел запросов.
function Badges.step(t: number)
	if t < next_ then
		return
	end
	next_ = t + EVERY
	for _, seat in Seat.list() do
		local p = Store.get(seat.player)
		if not p or (after[seat.player] or 0) > t then
			continue
		end
		local have = given(p)
		for _, b in List do
			if b.id > 0 and not have[b.key] and Badges.rules[b.key](p) then
				if award(seat.player.UserId, b.id) then
					have[b.key] = true
					Log.event(seat.player, `badge_{b.key}`)
				elseif Seat.of(seat.player) == seat then
					after[seat.player] = t + RETRY
				end
				break
			end
		end
	end
end

return Badges
