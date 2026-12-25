--!strict
-- Сезон игрока: очки за дела, ступени выдаются сами, забирать не нужно. Кончился — очки с нуля, полученное остаётся.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Season = require("@game/ReplicatedStorage/Shared/core/Season")

local Base = require("./Base")
local Log = require("./Log")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

type Profile = Store.Profile
local Seasons = {}

local function now(): number
	return workspace:GetServerTimeNow()
end
local function fresh(p: Profile): Season.Now
	local s = Season.at(now())
	if p.season.n ~= s.n then
		p.season = { n = s.n, points = 0, free = 0, plus = 0, day = 0, today = 0 }
	end
	return s
end

local function give(player: Player, p: Profile, step: number, plus: boolean)
	local r = Season.reward(p.season.n, step, plus)
	local out: any = { kind = "season", step = step, plus = plus }
	if r.kind == "look" and r.key and not p.got[r.key] then
		p.got[r.key] = true
		out.look, out.key = r.look, r.key
	elseif r.kind == "look" then -- набор вернулся по кругу, а облик уже есть
		out.shadow = Season.AGAIN
	elseif r.kind == "jail" and r.key then
		p.jails[r.key] = (p.jails[r.key] or 0) + 1
		out.jail = r.key
	elseif r.kind == "shadow" then
		out.shadow = r.value
	else
		out.tokens = Base.pay(player, Season.tokens(step, Economy.nominal(p.slots, Base.perk(p, "miner"), p.rooms)), "season")
	end
	p.shadow += out.shadow or 0
	Seat.tell(player, "reward", out)
end
-- Выдать всё, до чего дошёл. «Плюс» купили посреди сезона — его дорожка догонит.
local function settle(player: Player, p: Profile)
	local step = Season.step(p.season.points)
	while p.season.free < step do
		p.season.free += 1
		give(player, p, p.season.free, false)
		Log.event(player, "season_step", p.season.free)
		Seat.me(player)
	end
	while p.season.plus < step and Shop.has(player, "plus") do
		p.season.plus += 1
		give(player, p, p.season.plus, true)
		Seat.me(player)
	end
end

function Seasons.add(player: Player, points: number)
	local p = Store.get(player)
	if not p then
		return
	end
	fresh(p)
	local s, day = p.season, Economy.day(now())
	if s.day ~= day then
		s.day, s.today = day, 0
	end
	local n = math.min(points, Season.DAY - s.today, Season.STEPS * Season.NEED - s.points)
	if n > 0 then
		s.today += n
		s.points += n
		settle(player, p)
		Seat.me(player)
	end
end

function Seasons.start()
	Seat.onDid(function(player, key)
		if Season.deeds[key] then
			Seasons.add(player, Season.deeds[key])
		end
	end)
	Seat.view(function(player, p, me)
		local s, x = fresh(p), p.season
		me.season = {
			n = s.n, no = s.no, key = s.key, name = s.name, till = s.till, points = x.points, step = Season.step(x.points), free = x.free, plus = x.plus, has = Shop.has(player, "plus"),
			today = if x.day == Economy.day(now()) then x.today else 0,
		}
	end)
end
function Seasons.step(_: number)
	for _, seat in Seat.list() do
		local p = Store.get(seat.player)
		if p then
			local n = p.season.n
			if fresh(p).n ~= n then
				Seat.me(seat.player)
			end
			settle(seat.player, p)
		end
	end
end

return Seasons
