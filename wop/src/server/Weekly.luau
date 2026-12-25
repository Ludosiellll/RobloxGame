--!strict
-- Слова недели (data/Weeks): выиграл бой со словом — оно сразу получает следующую звезду, раз за неделю каждое. Собрал все восемь — теневые монеты.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Weeks = require("@game/ReplicatedStorage/Shared/data/Weeks")

local Log = require("./Log")
local Seat = require("./Seat")
local Store = require("./Store")
local Words = require("./Words")

type Profile = Store.Profile
type State = { n: number, done: { [string]: boolean }, paid: boolean? }
local Weekly = {}
Weekly.GEN = 4 -- раньше новичку хватает своих дел

local function week(): number
	return Economy.week(workspace:GetServerTimeNow())
end
-- Состояние этой недели; второе — оно новое и ещё не записано в сохранение.
local function look(p: Profile): (State, boolean)
	local n, w = week(), p.more.weekly
	if type(w) == "table" and w.n == n and type(w.done) == "table" then
		return w, false
	end
	return { n = n, done = {} }, true
end
local function fresh(p: Profile): (State, boolean)
	local w, new = look(p)
	p.more.weekly = w
	return w, new
end

-- Бой выигран этим промптом. Зовёт Goals.fought.
function Weekly.won(player: Player, p: Profile, prompt: string)
	local w = fresh(p)
	local keys, left = Words.keys(prompt), 0
	for _, x in Weeks.at(w.n).words do
		if not w.done[x.key] and table.find(keys, x.key) then
			w.done[x.key] = true
			Words.star(p, x.key)
			Seat.tell(player, "reward", { kind = "weekword", ru = x.ru, en = x.en, stars = Economy.stars(p.words[x.key]) })
			Log.event(player, "week_word")
		end
		left += if w.done[x.key] then 0 else 1
	end
	if left == 0 and not w.paid then
		w.paid = true
		p.shadow += Economy.weekly.shadow
		Seat.tell(player, "reward", { kind = "weekly", shadow = Economy.weekly.shadow })
		Log.event(player, "week_all")
	end
end

function Weekly.start()
	Seat.view(function(_, p, me)
		local w = look(p)
		me.weekly = { n = w.n, till = Economy.weekEnd(workspace:GetServerTimeNow()), done = w.done, paid = w.paid }
	end)
end
-- Новая неделя: говорим один раз, при входе или когда она началась.
local function news(player: Player, p: Profile)
	local w, new = fresh(p)
	if new then
		if p.gen >= Weekly.GEN then
			Seat.tell(player, "reward", { kind = "week", n = w.n })
		end
		Seat.me(player)
	end
end
function Weekly.join(player: Player, _seat: Seat.Seat, p: Profile)
	news(player, p)
end
function Weekly.step(_: number)
	for _, seat in Seat.list() do
		local p = Store.get(seat.player)
		if p then
			news(seat.player, p)
		end
	end
end

return Weekly
