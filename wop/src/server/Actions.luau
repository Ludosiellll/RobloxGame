--!strict
-- Просьбы клиента. Каждый модуль говорит, какие он понимает; частоту и готовность игрока проверяем здесь.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Seat = require("./Seat")
local Store = require("./Store")

export type Ctx = { player: Player, seat: Seat.Seat, p: Store.Profile }

local Actions = {}
Actions.MOST = 800
local list: { [string]: (c: Ctx, ...any) -> () } = {}
local left: { [Player]: { n: number, at: number } } = {}

function Actions.on(name: string, fn: (c: Ctx, ...any) -> ())
	assert(not list[name], `действие {name} занято`)
	list[name] = fn
end

local function allowed(player: Player): boolean
	local t = os.clock()
	local b = left[player] or { n = Config.burst, at = t }
	left[player] = b
	b.n = math.min(Config.burst, b.n + (t - b.at) * Config.rate)
	b.at = t
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

function Actions.forget(player: Player)
	left[player] = nil
end

function Actions.start()
	Net.get("Do").OnServerEvent:Connect(function(player: Player, action: any, ...: any)
		for i = 1, math.min(8, select("#", ...)) do -- самый длинный промпт — 90 знаков; строку на мегабайты не разбираем
			local x = select(i, ...)
			if type(x) == "string" and #x > Actions.MOST then
				return
			end
		end
		local seat, p = Seat.of(player), Store.get(player)
		local fn = if type(action) == "string" then list[action] else nil
		if fn and seat and seat.ready and p and allowed(player) then
			fn({ player = player, seat = seat, p = p }, ...)
		end
	end)
end

return Actions
