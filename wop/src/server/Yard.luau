--!strict
-- Двор: следит за распорядком (core/Cycle), будит босса, турнир и ночь, рассылает Types.Yard.
-- Сверх Types.Yard: n (номер круга); boss: name, hits, down, word, won; tour: key, name, text, need, champ.
local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Bosses = require("@game/ReplicatedStorage/Shared/data/Bosses")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Tours = require("@game/ReplicatedStorage/Shared/data/Tours")

local Actions = require("./Actions")
local Boss = require("./Boss")
local Filter = require("./Filter")
local Match = require("./Match")
local Moves = require("./Moves")
local Night = require("./Night")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Tour = require("./Tour")

local Yard = {}
Yard.CLEAR = 75 -- за столько до босса и турнира площадку больше не занимаем
local was = "" -- фаза и круг, которые уже начались
local sent, rain = 0, nil :: { text: string, nick: string, till: number }?

local function cycle(now: number): Cycle.Now
	return Cycle.at(now, #Bosses.list, 3, #Tours.rules)
end
function Yard.view(now: number): any
	local c = cycle(now)
	return { phase = c.phase, till = c.till, n = c.n, boss = Boss.view, tour = Tour.view, dealer = if c.phase == "night" then c.dealer else nil, rain = rain }
end
local dirty = true
local function touch()
	dirty = true
end
Boss.touch, Tour.touch = touch, touch

function Yard.step(now: number)
	local c = cycle(now)
	local soon = (if c.t < Cycle.TOUR then Cycle.TOUR else Cycle.LENGTH) - c.t
	Match.closed[0] = c.phase == "boss" or c.phase == "tour" or soon < Yard.CLEAR
	if rain and rain.till < now then
		rain = nil
		touch()
	end
	local sign = `{c.n} {c.phase}`
	if sign == was then
		return
	end
	was = sign
	touch()
	Night.open(c.phase == "night", c.till)
	if c.phase == "boss" then
		task.spawn(Boss.run, c)
	elseif c.phase == "tour" then
		task.spawn(Tour.run, c)
	end
end
function Yard.frame(now: number)
	if dirty and now - sent > 0.2 then
		dirty, sent = false, now
		Net.get("World"):FireAllClients("yard", Yard.view(now))
	end
end

-- Купленное из запаса: слово боссу, дождь из слова, «Снова на босса».
local function use(c: Actions.Ctx, key: any, raw: any)
	if key == "bossback" then
		if Boss.isDown(c.player) and Shop.take(c.player, "bossback") then
			Boss.revive(c.player)
		end
		return
	elseif key ~= "bossword" and key ~= "rain" or (c.p.credits[key] or 0) < 1 then
		return
	elseif key == "bossword" and not Boss.awake() then
		Seat.toast(c.player, "Босс ещё спит. Слово подождёт в запасе.")
		return
	elseif key == "rain" and rain then
		Seat.toast(c.player, "Дождь уже идёт. Твой будет следующим.")
		return
	end
	local text = Filter(c.player, Text.clean(raw, 24), 24, 2)
	if not text or Seat.of(c.player) ~= c.seat or key == "rain" and rain or not Shop.take(c.player, key) then
		return
	end
	if key == "rain" then
		rain = { text = text, nick = Seat.nick(c.player), till = workspace:GetServerTimeNow() + 60 }
	else
		Boss.word(text, Seat.nick(c.player))
	end
	touch()
end

function Yard.start()
	Actions.on("join", function(c, what)
		if what == "boss" then
			Boss.enter(c.player)
		elseif what == "tour" then
			Tour.enter(c.player)
		end
	end)
	Actions.on("use", use)
	table.insert(Moves.words, function(c, text)
		return Boss.write(c.player, text)
	end)
	table.insert(Moves.leaves, function(c)
		Boss.leave(c.player)
		Tour.leave(c.player)
	end)
end
function Yard.join(player: Player)
	Net.get("World"):FireClient(player, "yard", Yard.view(workspace:GetServerTimeNow()))
end

return Yard
