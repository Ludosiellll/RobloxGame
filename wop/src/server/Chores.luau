--!strict
-- Мелкие дела раз в две-четыре минуты: выбило пробки, крыса грызёт провод, баг из монитора, пыль. Не заметил — ничего не потерял.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")

local Actions = require("./Actions")
local Base = require("./Base")
local Log = require("./Log")
local Seat = require("./Seat")
local Store = require("./Store")

type State = { next: number, id: number, kind: string?, slot: string?, at: number, till: number }

local Chores = {}
local states: { [Player]: State } = {}
local ids = 0

local function pause(): number
	return math.random(Economy.choreEvery[1], Economy.choreEvery[2])
end

-- Пыль садится, где есть что греть; крыса идёт к проводам купленного железа.
local function pick(p: Store.Profile): (string, string?)
	local slots: { string } = {}
	for id in p.slots do
		if id:find("compute", 1, true) then
			table.insert(slots, id)
		end
	end
	local kinds = if #slots > 0 then { "power", "rat", "bug", "dust" } else { "power", "bug" }
	return kinds[math.random(#kinds)], if #slots > 0 then slots[math.random(#slots)] else nil
end

function Chores.start()
	Actions.on("chores", function(c, id)
		local s = states[c.player]
		if not s or not s.kind or s.id ~= id then
			return
		end
		local t = workspace:GetServerTimeNow()
		if t > s.till or t - s.at < Economy.chores[s.kind].min then
			return -- поздно или быстрее, чем могут руки
		end
		local kind = s.kind
		s.kind, s.next = nil, t + pause()
		if kind == "dust" then
			Base.sum(c.player)
			c.p.cooled = t + Economy.cooled
		end
		local got = Base.pay(c.player, Economy.chore(kind, Base.sum(c.player).rate) * (if Base.perk(c.p, "handy") then 2 else 1), "chore")
		Seat.tell(c.player, "reward", { kind = "chore", chore = kind, tokens = got })
		Log.event(c.player, `chore_{kind}`)
		Seat.did(c.player, "chore")
		Seat.me(c.player)
	end)
	Seat.view(function(player, _, me)
		local s = states[player]
		me.chore = if s and s.kind then { id = s.id, kind = s.kind, slot = s.slot, till = s.till } else nil
	end)
end

function Chores.join(player: Player, _seat: Seat.Seat, p: Store.Profile)
	-- первое дело новичка — на пятой минуте: до этого ему и так есть чем заняться
	states[player] = { next = workspace:GetServerTimeNow() + (if p.fights == 0 then 270 else 60), id = 0, kind = nil, slot = nil, at = 0, till = 0 }
end
function Chores.leave(player: Player)
	states[player] = nil
end

function Chores.step(t: number)
	for player, s in states do
		local seat, p = Seat.of(player), Store.get(player)
		if not seat or not seat.ready or not p then
			continue
		elseif s.kind then
			if t > s.till then
				s.kind, s.next = nil, t + pause()
				Seat.me(player)
			end
		elseif t >= s.next and not seat.busy and p.ai then -- в бою не дёргаем
			ids += 1
			s.id, s.at, s.till = ids, t, t + Economy.choreLife
			s.kind, s.slot = pick(p)
			Seat.me(player)
		end
	end
end

return Chores
