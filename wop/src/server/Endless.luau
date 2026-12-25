--!strict
-- Бесконечная лестница: один раунд на бой, каждый следующий соперник сильнее, проиграл — назад до вехи. Рекорд навсегда и таблица сезона.
-- Открыта тем, кто прошёл лестницу. Джейлбрейки здесь у всех одни и те же три, а не свои: таблица общая.
local Climb = require("@game/ReplicatedStorage/Shared/core/Climb")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Season = require("@game/ReplicatedStorage/Shared/core/Season")

local Actions = require("./Actions")
local Board = require("./Board")
local Bout = require("./Bout")
local Filter = require("./Filter")
local Match = require("./Match")
local Night = require("./Night")
local Queue = require("./Queue")
local Seat = require("./Seat")
local Store = require("./Store")

type Profile = Store.Profile
local Endless = {}
local season = Season.at(workspace:GetServerTimeNow())
local changed: { [number]: number } = {} -- игрок → рекорд сезона, которого ещё нет в хранилище
local board: { season: number, till: number, top: { Board.Row } } = { season = season.no, till = season.till, top = {} }

function Endless.open(p: Profile): boolean
	return p.models > 0 or p.rung >= Climb.LAST
end
local function fresh(p: Profile)
	if p.endless.n ~= season.n then
		p.endless.n, p.endless.run, p.endless.top = season.n, 0, 0
	end
end

-- ЕДИНАЯ дерётся тем, что игрок писал чаще всего.
-- Рядом стоят другие, поэтому свои слова прошли проверку заново: ждёт фильтр, игрок в это время занят.
function Endless.prompts(player: Player, p: Profile, foe: any, lang: string): { string }
	local out = {}
	for i, x in foe.prompts do
		out[i] = x[if lang == "ru" then 1 else 2]
	end
	if foe.key == "one" then
		local list = table.clone(p.album)
		table.sort(list, function(a: any, b: any)
			return a.n > b.n or a.n == b.n and a.p < b.p
		end)
		Seat.busy(player, "story")
		for i = 1, 3 do
			out[i] = if list[i] then Filter.stored(player, list[i].p) else out[i]
		end
		if Seat.of(player) then
			Seat.busy(player, nil)
		end
	end
	return out
end

function Endless.play(player: Player)
	local seat, p = Seat.of(player), Store.get(player)
	if not seat or not p or not p.ai or seat.busy or not Endless.open(p) then
		return
	end
	fresh(p)
	local e, run = p.endless, p.endless.run
	local at, n = e.n, run + 1
	local s = Climb.endless(at, n)
	local prompts = Endless.prompts(player, p, s.foe, seat.lang)
	if Seat.of(player) ~= seat then
		return
	end
	e.run = Climb.rest(run) -- бросил бой — как проиграл; победа вернёт
	local d = Match.begin({
		kind = "story", place = Seat.ring(seat), rung = n, endless = true, best = 1, conds = s.conds, teach = Bout.teach(p.fights), jail = Night.shared({ player }),
		sides = { Queue.me(player), { nick = s.foe.nick, ai = s.foe.ai, bot = true, prompts = prompts, power = s.power, skill = s.skill } },
		over = function(_: any, _: number, won: boolean): any
			if e.n ~= at then
				return nil -- сезон сменился посреди боя
			end
			local record: boolean = won and n > e.best
			if won then
				e.run, e.best = n, math.max(e.best, n)
				if n > e.top then
					e.top = n
					changed[player.UserId] = n
				end
			end
			return { run = e.run, best = e.best, record = record }
		end,
		again = function()
			Endless.play(player)
		end,
	} :: any)
	if not d then
		e.run = run
	end
end

local function sync()
	local at = season
	local store = Store.sorted(`WoP_endless_{at.n}`)
	Board.put(store, changed)
	local top = Board.top(store, 20)
	if at == season then
		board.top = top or board.top
		Net.get("World"):FireAllClients("endless", board)
	end
end

function Endless.start()
	game:BindToClose(sync)
	Actions.on("endless", function(c)
		Endless.play(c.player)
	end)
	Seat.view(function(_, p, me)
		fresh(p)
		me.endless = { open = Endless.open(p), run = p.endless.run, top = p.endless.top, best = p.endless.best }
	end)
end
function Endless.join(player: Player)
	Net.get("World"):FireClient(player, "endless", board)
end
local nextSync = 0
function Endless.step(t: number)
	if t >= season.till then
		season = Season.at(t)
		changed = {}
		board = { season = season.no, till = season.till, top = {} }
		for _, s in Seat.list() do
			Seat.me(s.player)
		end
	end
	if t >= nextSync then
		nextSync = t + 80
		sync()
	end
end

return Endless
