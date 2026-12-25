--!strict
-- Приглашённый друг: сыграл первый бой — обоим общий облик, позвавшему за следующих ещё награды. Считаем не больше пяти друзей.
-- Кто позвал, говорит Roblox (GetJoinData().ReferredByPlayerId), а не LaunchData: её в ссылке может подделать любой.
-- От накрутки: друг в игре впервые, аккаунту не меньше трёх дней, он в друзьях у позвавшего, бой сыгран; один человек засчитан один раз навсегда.
-- Правила: create.roblox.com/docs/production/promotion/referral-system
local Log = require("./Log")
local Seat = require("./Seat")
local Store = require("./Store")

type Profile = Store.Profile
type Gift = { look: string?, key: string?, shadow: number? }
local Invites = {}
Invites.MOST, Invites.AGE = 5, 3 -- друзей; дней аккаунту друга
Invites.PAUSE, Invites.CHECK = 30, 120 -- секунд до новой попытки; как часто смотрим, не дошёл ли друг на другом сервере
Invites.gifts = {
	{ look = "skin", key = "duo" }, { shadow = 10 }, { look = "title", key = "host" }, { shadow = 10 }, { look = "title", key = "crowd" },
} :: { Gift }
local NAME = "prompts_invites" -- u<UserId позвавшего> → список друзей
local busy: { [Player]: boolean } = {}
local after: { [Player]: number } = {} -- раньше этого времени Roblox не спрашиваем
local look: { [Player]: number } = {}

local function count(p: Profile): number
	local n = p.more.invited
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, Invites.MOST) else 0
end
local function ids(old: any): { number }
	local out: { number } = {}
	for _, id in if type(old) == "table" then old else {} do
		if type(id) == "number" and #out < Invites.MOST then
			table.insert(out, id)
		end
	end
	return out
end
-- Дописать друга в список: уже там — ничего, мест нет — тоже. Чистая функция.
function Invites.add(old: any, id: number): { number }
	local out = ids(old)
	if #out < Invites.MOST and not table.find(out, id) then
		table.insert(out, id)
	end
	return out
end

-- Позвавшему: наградить за всех, за кого ещё не награждали.
local function settle(player: Player, n: number)
	local p = Store.get(player)
	while p and count(p) < math.min(n, Invites.MOST) do
		p.more.invited = count(p) + 1
		local g = Invites.gifts[p.more.invited]
		if g.key then
			p.got[g.key] = true
		end
		p.shadow += g.shadow or 0
		Seat.tell(player, "reward", { kind = "invite", n = p.more.invited, look = g.look, key = g.key, shadow = g.shadow })
		Log.event(player, "invite_counted", p.more.invited)
		Seat.me(player)
	end
end
local function check(player: Player)
	local store = Store.open(NAME)
	local ok, list = pcall(function()
		return if store then (store:GetAsync(`u{player.UserId}`)) else nil
	end)
	local seat = Seat.of(player)
	if ok and seat and seat.ready then
		settle(player, #ids(list))
	end
end

-- Друг сыграл первый бой.
local function credit(player: Player, seat: Seat.Seat, p: Profile)
	local host: number = p.more.host
	local ok, friends = pcall(function()
		return player:IsFriendsWithAsync(host)
	end)
	if ok and not friends then
		p.more.host = nil
		return
	end
	local store = Store.open(NAME)
	local n = 1
	ok = ok and pcall(function()
		if store then
			n = #ids(store:UpdateAsync(`u{host}`, function(old: any)
				return Invites.add(old, player.UserId)
			end))
		end
	end)
	if not ok or Seat.of(player) ~= seat then -- вышел или сеть: запишем заново, дважды он в список не попадёт
		return
	end
	p.more.host = nil
	p.got.duo = true
	local owner = Seat.user(host)
	Seat.tell(player, "reward", { kind = "invited", nick = if owner then Seat.nick(owner.player) else nil })
	Log.event(player, "invite_joined")
	Seat.me(player)
	if owner and owner.ready then
		settle(owner.player, if store then n else 1)
	end
end

function Invites.start()
	Seat.view(function(_, p, me)
		me.invites = { n = count(p), most = Invites.MOST }
	end)
end
function Invites.join(player: Player, _seat: Seat.Seat, p: Profile)
	if type(p.more.host) ~= "number" then
		p.more.host = nil
	end
	if p.fights == 0 and not p.more.host then
		local ok, data = pcall(function(): any
			return player:GetJoinData()
		end)
		local id = if ok and type(data) == "table" then data.ReferredByPlayerId else nil
		if type(id) == "number" and id > 0 and id ~= player.UserId and player.AccountAge >= Invites.AGE then
			p.more.host = id
		end
	end
end
function Invites.leave(player: Player)
	busy[player], after[player], look[player] = nil, nil, nil
end
function Invites.step(t: number)
	for _, seat in Seat.list() do
		local player, p = seat.player, Store.get(seat.player)
		if not p or busy[player] then
			continue
		elseif p.more.host and p.fights > 0 and t >= (after[player] or 0) then
			busy[player], after[player] = true, t + Invites.PAUSE
			task.spawn(function()
				credit(player, seat, p)
				busy[player] = nil
			end)
		elseif count(p) < Invites.MOST and p.fights > 0 and t >= (look[player] or 0) then
			look[player] = t + Invites.CHECK
			task.spawn(check, player)
		end
	end
end

return Invites
