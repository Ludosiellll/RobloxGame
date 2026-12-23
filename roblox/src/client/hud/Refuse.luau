--!strict
-- Почему кнопке нечего предложить, хотя человек стоит у нужного места: заняты руки, моржу некогда, внутри уже двое.
-- Условия берём у Offer: спрашиваем его ещё раз, как будто руки пусты. Без обращений к Roblox.

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Offer = require("@game/ReplicatedStorage/Shared/core/Offer")
local Reach = require("@game/ReplicatedStorage/Shared/core/Reach")
local Types = require("@game/ReplicatedStorage/Shared/core/Types")

export type Refusal = { key: string, action: string }

local Refuse = {}

local EMPTY: { [string]: boolean } = { take = true, help = true, tea = true, fetch = true, pot = true, heart = true, dive = true, gong = true }

function Refuse.why(s: Types.Snapshot, id: number, x: number, y: number, z: number, now: number, near: Offer.Near): Refusal?
	local p = s.players[tostring(id)]
	local phase = s.run.phase
	if p == nil or phase == "door" or phase == "result" or p.alarm or p.rope or p.helper or (p.down and p.down > now) then
		return nil
	end
	if p.state ~= "house" and p.state ~= "hold" then
		return nil
	end
	local host, home = near.host, p.state == "house"
	if home and phase == "quiet" then
		if host and p.holds == "tea" and Reach.host(x, z, host.x, host.z, Config.tea.giveRange, 0) then
			return { key = "hint.busy", action = "give" }
		elseif host and p.holds == "favour" and Reach.host(x, z, host.x, host.z, Config.favour.range, 0) then
			return { key = "hint.busy", action = "serve" }
		elseif p.holds == nil and s.host.act == "yawn" and s.tea.divers >= Config.tea.seats and Reach.mouth(x, y, z, 0) then
			return { key = "hint.seats", action = "dive" }
		end
	end
	if p.holds == nil or p.turning then
		return nil
	end
	local me = table.clone(p)
	me.holds = nil
	local free = table.clone(s)
	free.players = table.clone(s.players)
	free.players[tostring(id)] = me
	free.items = table.clone(s.items)
	free.items[p.holds] = nil :: any
	if p.holds == "heart" then
		free.items.heart = { state = "held", x = 0, y = 0, z = 0 } -- Offer ждёт, что Сердце есть всегда
	end
	local offer = Offer.best(free, id, x, y, z, now, near)
	return if offer and EMPTY[offer.action] then { key = "hint.handsFull", action = offer.action } else nil
end

return Refuse
