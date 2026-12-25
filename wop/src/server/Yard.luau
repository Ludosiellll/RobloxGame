--!strict
-- Двор: следит за распорядком (core/Cycle), будит босса, турнир и ночь, рассылает Types.Yard.
-- Сверх Types.Yard: n (номер круга); boss: name, hits, down, word, won; tour: key, name, text, need, champ.
local Players = game:GetService("Players")

local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Bosses = require("@game/ReplicatedStorage/Shared/data/Bosses")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Themes = require("@game/ReplicatedStorage/Shared/data/Themes")
local Tours = require("@game/ReplicatedStorage/Shared/data/Tours")

local Actions = require("./Actions")
local Boss = require("./Boss")
local Filter = require("./Filter")
local Match = require("./Match")
local Melee = require("./Melee")
local Moves = require("./Moves")
local Night = require("./Night")
local Party = require("./Party")
local Poster = require("./Poster")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Tour = require("./Tour")

local Yard = {}
Yard.CLEAR = 75 -- за столько до босса и турнира площадку больше не занимаем
local was = "" -- фаза и круг, которые уже начались
local sent, rain = 0, nil :: { text: string, nick: string, till: number }?

local function cycle(now: number): Cycle.Now
	return Cycle.at(now, #Bosses.list, 3, #Tours.rules, #Themes.list)
end
function Yard.view(now: number): any
	local c = cycle(now)
	return { phase = c.phase, till = c.till, n = c.n, boss = Boss.view, tour = Tour.view, party = Party.view, call = Party.open(), dealer = if c.phase == "night" then c.dealer else nil, rain = rain, cup = Cycle.cup(now).at }
end
local dirty = true
local function touch()
	dirty = true
end
Boss.touch, Tour.touch, Party.touch = touch, touch, touch
local partied = "" -- круг и половина, где общий раунд по расписанию уже был
local called = "" -- каким клиенты видели Yard.call

-- Общий раунд: сам в свой час, если его не опередил созванный; кнопка — пока свободны и Двор, и время до босса или турнира.
local function rounds(c: Cycle.Now, now: number)
	local day = c.t < Cycle.TOUR
	local stop = now - c.t + (if day then Cycle.TOUR else Cycle.LENGTH)
	Party.stop = if Boss.view or Tour.view then nil else stop
	local half = `{c.n} {day}`
	if Party.stop and not Party.view and partied ~= half and c.t >= (if day then Cycle.PARTY else Cycle.PARTY2) and stop - now >= Party.NEED then
		partied = half
		task.spawn(Party.run, if day then c.theme else c.theme2, stop, nil, false, if day then "pairs" else "brawl")
	end
	local x = Party.open()
	local key = if x then `{x.at} {x.till} {x.n}` else ""
	if key ~= called then
		called = key
		touch()
	end
end

function Yard.step(now: number)
	local c = cycle(now)
	local soon = (if c.t < Cycle.TOUR then Cycle.TOUR else Cycle.LENGTH) - c.t
	Match.closed[0] = c.phase == "boss" or c.phase == "tour" or soon < Yard.CLEAR or Party.view ~= nil and Party.view.kind == "brawl"
	if rain and rain.till < now then
		rain = nil
		touch()
	end
	local sign = `{c.n} {c.phase}`
	if sign == was then
		rounds(c, now)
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
		local view = Yard.view(now)
		for _, player in Players:GetPlayers() do
			local mine = Boss.seen(player)
			local x = view
			if mine ~= view.boss then
				x = table.clone(view)
				x.boss = mine
			end
			Net.get("World"):FireClient(player, "yard", x)
		end
	end
end

-- Купленное из запаса: слово боссу, дождь из слова, плакат, «Снова на босса».
local function use(c: Actions.Ctx, key: any, raw: any)
	if key == "bossback" then
		if Boss.isDown(c.player) and Shop.take(c.player, "bossback") then
			Boss.revive(c.player)
		end
		return
	elseif key == "poster" then
		Poster.use(c, raw)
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
	local word = Text.clean(raw, 24)
	if word ~= "" and not Public.whole(word) then -- другие увидят только слова словаря
		Seat.toast(c.player, "Этого слова нет в словаре, другим его показать нельзя. Возьми другое.")
		return
	end
	local text = Filter(c.player, word, 24, 2)
	if not text or Seat.of(c.player) ~= c.seat or key == "rain" and rain or key == "bossword" and not Boss.awake() or not Shop.take(c.player, key) then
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
	Actions.on("join", function(c, what, on)
		if what == "boss" then
			Boss.enter(c.player)
		elseif what == "tour" then
			Tour.enter(c.player)
		elseif what == "party" then
			Party.enter(c.player, on)
		end
	end)
	Actions.on("call", function(c, what, alone, theme, kind)
		if what == "party" then
			Party.call(c.player, alone, theme, kind)
		end
	end)
	Actions.on("vote", function(c, i)
		Party.vote(c.player, i)
	end)
	Actions.on("use", use)
	table.insert(Moves.words, function(c, text)
		return Party.write(c.player, text) or Boss.write(c.player, text)
	end)
	table.insert(Moves.leaves, function(c)
		Boss.leave(c.player)
		Tour.leave(c.player)
		Party.out(c.player)
	end)
	table.insert(Moves.orders, Melee.order)
	Moves.busy = Party.waits
end
function Yard.join(player: Player)
	Net.get("World"):FireClient(player, "yard", Yard.view(workspace:GetServerTimeNow()))
end

return Yard
