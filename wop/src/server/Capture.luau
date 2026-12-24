--!strict
-- Клетка: победил живого или его запись — боец сидит у тебя 12 часов и работает. Хозяин видит, у кого он, и может отбить боем с записью.
local Actions = require("./Actions")
local Base = require("./Base")
local Filter = require("./Filter")
local Goals = require("./Goals")
local Inbox = require("./Inbox")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Seat = require("./Seat")
local Store = require("./Store")

local Capture = {}
Capture.HOURS, Capture.GEN = 12, 4
type Catch = { p: string, ai: string, nick: string, user: number, mine: string, till: number }
local offers: { [Player]: Catch } = {} -- клетка занята: спрашиваем, менять ли

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

-- Бойца игрока забрали: сам он ничего не теряет, но может отбить.
local function lost(player: Player, g: { p: string, nick: string, foe: string, ai: string, till: number }, by: number)
	local p = Store.get(player)
	if p then
		p.grudge = g
		p.more.grudgeUser = by
		Seat.me(player)
		Seat.toast(player, "Твой «{p}» в клетке у {nick}. Отбей его!", { p = g.p, nick = g.nick })
	end
end
local function free(player: Player, prompt: string, by: number, nick: string)
	local p = Store.get(player)
	if p and p.prisoner and p.more.cageUser == by and Public.text(p.prisoner.p) == Public.text(prompt) then
		Base.sum(player)
		p.prisoner, p.more.cageUser = nil, nil
		Base.sum(player)
		Seat.me(player)
		Seat.toast(player, "{nick} отбил своего бойца. Клетка пуста.", { nick = nick })
	end
end

local function put(player: Player, x: Catch)
	local p = Store.get(player)
	if not p then
		return
	end
	Base.sum(player) -- доложить накопленное по старой ставке
	local till = now() + Capture.HOURS * 3600
	p.prisoner = { p = Public.text(x.p), ai = x.ai, nick = x.nick, till = till }
	p.more.cageUser = x.user
	Base.sum(player)
	Goals.count(player, "cage")
	Seat.me(player)
	local g = { p = x.p, nick = Seat.nick(player), foe = Public.text(x.mine), ai = p.ai or "gpd", till = till }
	local owner = Seat.user(x.user)
	if owner and Store.get(owner.player) then
		lost(owner.player, g, player.UserId)
	elseif x.user > 0 then -- его здесь нет: узнает, когда войдёт
		Inbox.send(x.user, { kind = "caged", by = player.UserId, nick = g.nick, p = Public.text(x.p), foe = g.foe, ai = g.ai, till = till })
	end
end

-- foe — проигравшая сторона матча, mine — чем победили. Вернёт, что стало с пленником: taken или offer.
function Capture.won(player: Player, foe: any, mine: string): string?
	local p = Store.get(player)
	if not p or p.gen < Capture.GEN then
		return nil
	end
	local x: Catch = { p = foe.last, ai = foe.ai, nick = foe.nick, user = foe.user, mine = mine, till = now() + 60 }
	if p.prisoner and p.prisoner.till > now() then
		offers[player] = x
		Seat.tell(player, "offer", { kind = "cage", p = Public.text(x.p), nick = x.nick, ai = x.ai, have = Filter.stored(player, p.prisoner.p), till = x.till })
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
	local g, by = p.grudge, tonumber(p.more.grudgeUser) or 0
	p.grudge, p.more.grudgeUser = nil, nil
	Seat.me(player)
	local holder = Seat.user(by)
	if holder then
		free(holder.player, g.p, player.UserId, Seat.nick(player))
	elseif by > 0 then
		Inbox.send(by, { kind = "freed", by = player.UserId, nick = Seat.nick(player), p = Public.text(g.p), till = g.till })
	end
end

function Capture.start()
	Inbox.read(function(player, list)
		for _, x in list do
			if x.till <= now() then
				continue
			elseif x.kind == "freed" then
				free(player, x.p, x.by, x.nick)
			elseif x.kind == "caged" and x.foe then
				lost(player, { p = Filter.stored(player, x.p), nick = x.nick, foe = x.foe, ai = x.ai or "gpd", till = math.min(x.till, now() + Capture.HOURS * 3600) }, x.by)
			end
		end
	end)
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
end

return Capture
