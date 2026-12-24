--!strict
-- Друзья на одном сервере: обоим на десятую часть больше токенов за всё заработанное.
local Seat = require("./Seat")

local Friends = {}
Friends.BONUS = 1.1
local known: { [string]: boolean } = {} -- пара UserId → друзья ли
local count: { [Player]: number } = {}

local function pair(a: Player, b: Player): string
	return `{math.min(a.UserId, b.UserId)}-{math.max(a.UserId, b.UserId)}`
end
function Friends.with(player: Player): number
	return count[player] or 0
end
function Friends.mult(player: Player): number
	return if Friends.with(player) > 0 then Friends.BONUS else 1
end

function Friends.step()
	local list = Seat.list()
	for i, a in list do
		for j = i + 1, #list do
			local b = list[j].player
			local key = pair(a.player, b)
			if known[key] == nil then -- Roblox не ответил — спросим через секунду
				local ok, yes = pcall(function()
					return a.player:IsFriendsWithAsync(b.UserId)
				end)
				if ok then
					known[key] = yes == true
				end
			end
		end
	end
	for _, a in Seat.list() do
		local n = 0
		for _, b in Seat.list() do
			n += if a ~= b and known[pair(a.player, b.player)] then 1 else 0
		end
		local was = count[a.player] or 0
		count[a.player] = n
		if n ~= was then
			if was == 0 then
				Seat.toast(a.player, "Друг рядом: токенов на {n} % больше", { n = math.round((Friends.BONUS - 1) * 100) })
			end
			Seat.me(a.player)
		end
	end
end

function Friends.start()
	Seat.view(function(player, _, me)
		me.friends = Friends.with(player)
	end)
end
function Friends.leave(player: Player)
	count[player] = nil
	for key in known do
		if key:find(`^{player.UserId}%-`) or key:find(`%-{player.UserId}$`) then
			known[key] = nil
		end
	end
end

return Friends
