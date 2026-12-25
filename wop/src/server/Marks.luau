--!strict
-- Большие вехи (data/Marks): считает законченные обучения за всё время и говорит, что уже открыто. Само ничего не отнимает и не продаёт.
local List = require("@game/ReplicatedStorage/Shared/data/Marks")

local Log = require("./Log")
local Seat = require("./Seat")
local Store = require("./Store")

local Marks = {}

-- Сколько обучений закончено. Сохранения, где их ещё не считали, — по поколению.
local function done(p: Store.Profile): number
	local n = p.more.trained
	return math.max(if type(n) == "number" and n == n then n else 0, p.gen - 1)
end
function Marks.has(player: Player, key: string): boolean
	local p, m = Store.get(player), List.by[key]
	return p ~= nil and done(p) >= m.need
end
-- Открытые вехи: ключ → true.
function Marks.of(p: Store.Profile): { [string]: boolean }
	local out = {}
	for _, m in List.list do
		if done(p) >= m.need then
			out[m.key] = true
		end
	end
	return out
end

function Marks.start()
	Seat.onDid(function(player, key)
		local p = Store.get(player)
		if key ~= "train" or not p then
			return
		end
		local was = if type(p.more.trained) == "number" then p.more.trained else p.gen - 2 -- поколение уже выросло
		p.more.trained = math.max(was, 0) + 1
		for _, m in List.list do
			if m.need == p.more.trained then
				Seat.tell(player, "reward", { kind = "mark", key = m.key })
				Log.event(player, `mark_{m.key}`)
			end
		end
	end)
	Seat.view(function(_, p, me)
		me.marks = { n = done(p), have = Marks.of(p) }
	end)
end
function Marks.join(_: Player, _: Seat.Seat, p: Store.Profile)
	p.more.trained = done(p)
end

return Marks
