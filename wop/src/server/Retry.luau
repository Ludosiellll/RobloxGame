--!strict
-- «Ещё попытка»: проиграл на лестнице 1:2 — решающий раунд заново, счёт снова 1:1. Соперник, его промпт и условие те же, свой промпт прежний или новый.
-- Начать ступень с 0:0 можно всегда и даром, поэтому после 0:2 товар не продаём: бесплатный путь там лучше.
-- Не больше трёх раз на ступень в сутки. В бесконечной лестнице попыток нет: у неё общая таблица.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")

local Actions = require("./Actions")
local Bout = require("./Bout")
local Log = require("./Log")
local Match = require("./Match")
local Night = require("./Night")
local Queue = require("./Queue")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

type Profile = Store.Profile
type Lost = { o: Match.Options, rung: number, models: number, back: any }
local Retry = {}
Retry.MOST = 3
local lost: { [Player]: Lost } = {}

local function used(p: Profile): { [string]: number }
	local today, x = Economy.day(workspace:GetServerTimeNow()), p.more.retry
	if type(x) ~= "table" or x.day ~= today or type(x.n) ~= "table" then
		x = { day = today, n = {} }
		p.more.retry = x
	end
	return x.n
end
local function step(p: Profile): string
	return `{p.models}-{p.rung}`
end
-- Сколько попыток осталось на этой ступени сегодня; 0 — переигрывать нечего.
function Retry.left(player: Player, p: Profile): number
	local x = lost[player]
	if not x or x.rung ~= p.rung or x.models ~= p.models then
		return 0
	end
	return math.max(0, Retry.MOST - (tonumber(used(p)[step(p)]) or 0))
end
function Retry.forget(player: Player)
	lost[player] = nil
end
-- Проиграл ступень. Зовёт Story из over: счёт уже окончательный.
function Retry.lost(player: Player, p: Profile, d: Match.Live, i: number)
	local foe = 3 - i
	lost[player] = nil
	if d.best == 2 and d.score[i] == 1 and d.score[foe] == 2 then
		lost[player] = { o = d.o, rung = p.rung, models = p.models, back = {
			score = { 1, 1 }, cond = d.cond, keep = if d.sides[i].kept then i else foe, last = { d.sides[1].last, d.sides[2].last },
		} }
	end
end

function Retry.play(player: Player)
	local seat, p = Seat.of(player), Store.get(player)
	if not seat or not p or (p.credits.retry or 0) < 1 then
		return
	end
	local d = Match.of(player)
	if d and d.state == "done" then -- итог ещё на экране
		Match.leave(player, true)
		while Match.runs(d) do
			task.wait()
		end
		if Seat.of(player) ~= seat then
			return
		end
	end
	local x = lost[player]
	if not x or Retry.left(player, p) == 0 then
		Seat.toast(player, "Попытка в запасе: пригодится после поражения 1:2 на лестнице.")
		return
	elseif seat.busy or (p.credits.retry or 0) < 1 then
		return
	end
	local o = table.clone(x.o)
	o.sides = { Queue.me(player), x.o.sides[2] }
	o.jail, o.teach, o.back = Night.own(player), Bout.teach(p.fights), x.back
	if Match.begin(o) then
		lost[player] = nil
		local n = used(p)
		n[step(p)] = (tonumber(n[step(p)]) or 0) + 1
		Shop.take(player, "retry")
		Log.event(player, "retry_used")
	end
end

function Retry.start()
	Shop.gate("retry", function(player)
		local p = Store.get(player)
		return p ~= nil and (p.credits.retry or 0) < 1 and Retry.left(player, p) > 0
	end)
	Actions.on("retry", function(c)
		Retry.play(c.player)
	end)
	Seat.view(function(player, p, me)
		local n = Retry.left(player, p)
		me.retry = if n > 0 then { left = n } else nil
	end)
end
function Retry.leave(player: Player)
	lost[player] = nil
end

return Retry
