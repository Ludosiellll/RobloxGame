--!strict
-- Клетка: победил живого — его боец сидит у тебя 12 часов и работает. Хозяин видит, у кого он, и может отбить боем с записью.
local Actions = require("./Actions")
local Base = require("./Base")
local Goals = require("./Goals")
local Seat = require("./Seat")
local Store = require("./Store")

local Capture = {}
Capture.HOURS, Capture.GEN = 12, 4
type Catch = { p: string, ai: string, nick: string, user: number, mine: string, from: Player?, till: number }
local offers: { [Player]: Catch } = {} -- клетка занята: спрашиваем, менять ли

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

local function put(player: Player, x: Catch)
	local p = Store.get(player)
	if not p then
		return
	end
	Base.sum(player) -- доложить накопленное по старой ставке
	local till = now() + Capture.HOURS * 3600
	p.prisoner = { p = x.p, ai = x.ai, nick = x.nick, till = till }
	p.more.cageUser = x.user
	Base.sum(player)
	Goals.count(player, "cage")
	Seat.me(player)
	-- хозяин мог уже уйти: тогда он ничего не потерял
	local owner = if x.from then Store.get(x.from) else nil
	if owner and x.from then
		owner.grudge = { p = x.p, nick = Seat.nick(player), foe = x.mine, ai = p.ai or "gpd", till = till }
		owner.more.grudgeUser = player.UserId
		Seat.me(x.from)
		Seat.toast(x.from, "Твой «{p}» в клетке у {nick}. Отбей его!", { p = x.p, nick = Seat.nick(player) })
	end
end

-- foe — проигравшая сторона матча, mine — чем победили. Вернёт, что стало с пленником: taken или offer.
function Capture.won(player: Player, foe: any, mine: string): string?
	local p = Store.get(player)
	if not p or p.gen < Capture.GEN then
		return nil
	end
	local x: Catch = { p = foe.last, ai = foe.ai, nick = foe.nick, user = foe.user, mine = mine, from = foe.player, till = now() + 60 }
	if p.prisoner and p.prisoner.till > now() then
		offers[player] = x
		Seat.tell(player, "offer", { kind = "cage", p = x.p, nick = x.nick, ai = x.ai, have = p.prisoner.p, till = x.till })
		return "offer"
	end
	put(player, x)
	return "taken"
end

-- Отбил: обида закрыта, и если обидчик здесь, клетка пустеет.
function Capture.back(player: Player)
	local p = Store.get(player)
	if not p or not p.grudge then
		return
	end
	local prompt, holder = p.grudge.p, Seat.user(p.more.grudgeUser or 0)
	p.grudge, p.more.grudgeUser = nil, nil
	Seat.me(player)
	local h = if holder then Store.get(holder.player) else nil
	if holder and h and h.prisoner and h.prisoner.p == prompt and h.more.cageUser == player.UserId then
		Base.sum(holder.player)
		h.prisoner, h.more.cageUser = nil, nil
		Base.sum(holder.player)
		Seat.me(holder.player)
		Seat.toast(holder.player, "{nick} отбил своего бойца. Клетка пуста.", { nick = Seat.nick(player) })
	end
end

function Capture.start()
	-- true — посадить нового вместо прежнего; false — отказаться, а без предложения отпустить того, кто сидит
	Actions.on("cage", function(c, on)
		local x = offers[c.player]
		offers[c.player] = nil
		if x and x.till > now() then
			if on == true then
				put(c.player, x)
			end
		elseif on == false and c.p.prisoner then
			Base.sum(c.player)
			c.p.prisoner, c.p.more.cageUser = nil, nil
			Base.sum(c.player)
			Seat.me(c.player)
		end
	end)
end
function Capture.leave(player: Player)
	offers[player] = nil
	for _, x in offers do
		if x.from == player then
			x.from = nil
		end
	end
end

return Capture
