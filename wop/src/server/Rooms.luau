--!strict
-- Пристройки базы: покупка раз и навсегда, редкая комната — одна на выбор. Что дают — data/Rooms и core/Economy, как выглядят — Annex.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local List = require("@game/ReplicatedStorage/Shared/data/Rooms")

local Actions = require("./Actions")
local Base = require("./Base")
local Log = require("./Log")
local Seat = require("./Seat")

local Rooms = {}

local function build(c: Actions.Ctx, key: any)
	local player, p = c.player, c.p
	local r = if type(key) == "string" then List.by[key] else nil
	if not r or p.rooms[r.key] then
		return
	elseif p.floors < r.floor then
		Seat.toast(player, "Сначала нужен этаж {n}", { n = r.floor })
		return
	end
	local price, old = Economy.roomPrice(p.rooms, r.key)
	Base.sum(player) -- доложить накопленное по старой ставке
	if not Base.spend(player, price, "room") then
		Seat.toast(player, "Не хватает токенов: {n}", { n = price - p.tokens })
		return
	end
	if old then
		p.rooms[old] = nil
	end
	p.rooms[r.key] = true
	Base.sum(player)
	Seat.tell(player, "reward", { kind = "room", key = r.key })
	Seat.did(player, "room")
	Log.event(player, `room_{r.key}`)
	Seat.me(player)
end

function Rooms.start()
	Actions.on("room", build)
end

return Rooms
