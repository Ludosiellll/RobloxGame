--!strict
-- Обучение: поколения по часам, урок из трёх, ночное слово. Время идёт и без игрока.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Lessons = require("@game/ReplicatedStorage/Shared/data/Lessons")
local Rng = require("@game/ReplicatedStorage/Shared/core/Rng")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Actions = require("./Actions")
local Base = require("./Base")
local Log = require("./Log")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")
local Words = require("./Words")

type Profile = Store.Profile
local Train = {}
Train.nightGen = 4 -- с какого поколения ИИ просится учиться ночью
Train.lastRung = 48 -- вся лестница: дальше «Новая модель»

local away: { [Player]: number } = {} -- сколько секунд человека не было, пока шло обучение: нужно «Ночной смене»
local function now(): number
	return workspace:GetServerTimeNow()
end

------------------------------------------------------------------------------- уроки

-- Три карточки после поколения. Зависят только от игрока и поколения: видны заранее, перезаход их не меняет.
function Train.cards(p: Profile, user: number): { Types.Card }
	local gen = p.gen + 1
	local r = Rng.new((user * 31 + gen * 7919 + p.models * 104729) % 2147483647)
	local lines: { Lessons.Lesson }, extra: { Lessons.Lesson }, endless: { Lessons.Lesson } = {}, {}, {}
	for _, item in Lessons.list do
		local x: any = item
		if gen < x.gen then
			continue
		elseif x.kind == "line" then
			if (p.up :: any)[x.key] < x.max then
				table.insert(lines, x)
			end
		elseif x.kind == "perk" then
			if not Base.perk(p, x.key) then
				table.insert(extra, x)
			end
		else
			table.insert(endless, x)
		end
	end
	local out: { Types.Card } = {}
	local function draw(from: { Lessons.Lesson }): boolean
		if #from == 0 then
			return false
		end
		local x = table.remove(from, math.floor(r() * #from) + 1) :: Lessons.Lesson
		table.insert(out, { key = if x.kind == "word" then Lessons.words[math.floor(r() * #Lessons.words) + 1] else x.key, kind = x.kind, rarity = x.rarity, value = x.value })
		return true
	end
	if p.gen == 1 then -- первый урок у всех одинаковый: линии и слово
		table.insert(out, { key = "context", kind = "line", rarity = 1 })
		table.insert(out, { key = "params", kind = "line", rarity = 1 })
	else
		draw(lines)
		if not (r() < 0.6 and draw(extra)) and not draw(lines) then
			draw(endless)
		end
	end
	while #out < 3 and (draw(endless) or draw(lines) or draw(extra)) do
	end
	return out
end

local function learn(c: Actions.Ctx, n: any)
	local player, p = c.player, c.p
	local card = if type(n) == "number" and p.lessons then p.lessons[n] else nil
	if not card then
		return
	end
	p.lessons = nil
	local value = card.value or 0
	if card.kind == "line" then
		local line = Lessons.by[card.key]
		if line then
			(p.up :: any)[card.key] = math.min(line.max, (p.up :: any)[card.key] + 1)
		end
	elseif card.kind == "perk" then
		if not Base.perk(p, card.key) then
			table.insert(p.perks, card.key)
		end
		Base.sum(player)
	elseif card.kind == "word" then
		Words.add(p, Words.keys(card.key), value, true)
	elseif card.kind == "tokens" then
		Base.pay(player, 60 + Base.sum(player).rate * value, "lesson")
	elseif card.kind == "shadow" or card.kind == "fame" then
		(p :: any)[card.kind] += value
	end
	Seat.tell(player, "reward", { kind = "lesson", key = card.key, card = card.kind })
	Log.event(player, `lesson_{if card.kind == "word" then "word" else card.key}`)
	Log.funnel(player, 7)
	Seat.me(player)
end

--------------------------------------------------------------------------- поколения

local function start(player: Player, p: Profile)
	if p.train or p.lessons or not p.ai then
		return
	end
	local k = (if p.ai == "deep" then 0.85 else 1) * (if Base.perk(p, "quick") then 0.9 else 1) * (1 - Economy.rooms(p.rooms, "train"))
	local t = now()
	local compute = Base.sum(player).compute
	local need = Economy.trainTime(p.gen, compute, k)
	local skip = math.min(need, p.rush)
	p.rush -= skip
	local x: Economy.Train = { from = t, till = t + need, at = t, work = Economy.work(p.gen) * k }
	Economy.hurry(x, compute, skip)
	p.train = x
	Log.funnel(player, 6)
	Seat.me(player)
end

local function finish(player: Player, p: Profile)
	local cards = Train.cards(p, player.UserId)
	p.train, away[player] = nil, nil
	p.gen += 1
	p.lessons = cards
	Seat.tell(player, "reward", { kind = "gen", gen = p.gen })
	Seat.did(player, "train")
	Seat.me(player)
end

-- Лестница пройдена: сила с нуля, слова, облики и база остаются, токенов навсегда больше.
local function model(c: Actions.Ctx)
	local p = c.p
	if c.seat.busy or p.rung < Train.lastRung then
		return
	end
	Base.sum(c.player)
	p.models += 1
	p.gen, p.rung, p.story = 1, 0, 0
	p.up = { context = 0, params = 0, accuracy = 0, patches = 0 }
	p.perks, p.lessons, p.train = {}, nil, nil
	Base.sum(c.player)
	Seat.tell(c.player, "reward", { kind = "model", models = p.models })
	Seat.me(c.player)
end

-------------------------------------------------------------------------------- ночь

function Train.picks(p: Profile, user: number): { string }
	local r = Rng.new((user * 17 + p.nights * 6151 + 5) % 2147483647)
	local pool, out = table.clone(Lessons.words), {} :: { string }
	for _ = 1, 3 do
		table.insert(out, table.remove(pool, math.floor(r() * #pool) + 1) :: string)
	end
	return out
end

local function night(c: Actions.Ctx, word: any)
	local player, p = c.player, c.p
	if p.gen < Train.nightGen or not table.find(Train.picks(p, player.UserId), word) then
		return
	end
	if not p.night then
		p.night = { word = word, till = now() + Economy.nightTime }
		Log.event(player, "night")
		Log.funnel(player, 10)
		Seat.did(player, "night")
		Seat.me(player)
	elseif not p.night.more and p.night.word ~= word and p.night.till > now() and Shop.take(player, "night2") then
		p.night.more = word
		Seat.me(player)
	end
end

local function wake(c: Actions.Ctx)
	local n = c.p.night
	if not n or n.till > now() then
		return
	end
	c.p.night = nil
	c.p.nights += 1
	for _, word in { n.word, n.more :: string } do
		for _, key in Words.keys(word) do
			Words.star(c.p, key)
		end
		table.insert(c.p.wakes, word)
		while #c.p.wakes > 10 do
			table.remove(c.p.wakes, 1)
		end
		Seat.tell(c.player, "reward", { kind = "wake", word = word })
	end
	Seat.did(c.player, "wake")
	Seat.me(c.player)
end

-- Утренний боец ждёт бесплатного боя: его слово. woke — бой сыгран.
function Train.waking(player: Player): string?
	local p = Store.get(player)
	return if p then p.wakes[1] else nil
end
function Train.woke(player: Player)
	local p = Store.get(player)
	if p and p.wakes[1] then
		table.remove(p.wakes, 1)
		Seat.me(player)
	end
end

------------------------------------------------------------------------ жизнь модуля

-- «Ночная смена»: пока человека не было, обучение шло вдвое быстрее. Ответ о пропуске может прийти позже входа.
local function shift(player: Player)
	local p, seconds = Store.get(player), away[player]
	if p and p.train and seconds and Shop.has(player, "nightshift") then
		away[player] = nil
		Economy.hurry(p.train, Base.sum(player).compute, seconds)
		Seat.me(player)
	end
end


function Train.start()
	Actions.on("train", function(c)
		start(c.player, c.p)
	end)
	Actions.on("lesson", learn)
	Actions.on("model", model)
	Actions.on("night", night)
	Actions.on("wake", wake)
	for _, key in { "train10", "train60", "train480" } do
		Shop.on(key, function(player, p, item)
			if p.train then
				Economy.hurry(p.train, Base.sum(player).compute, item.skip or 0)
			else
				p.rush += item.skip or 0 -- обучение кончилось, пока шла оплата: пригодится следующему
			end
		end)
	end
	Shop.late(function(player, key)
		if key == "nightshift" then
			shift(player)
		end
	end)
	-- Новая карта ускоряет и то обучение, что уже идёт.
	table.insert(Base.onCompute, function(_player: Player, p: Profile, was: number, is: number)
		local t = now()
		if p.train and p.train.till > t then
			Economy.retrain(p.train, p.gen, was, is, t)
		end
	end)
	Seat.view(function(player, p, me)
		me.stars = Words.stars(p)
		me.wake = p.wakes[1]
		me.rush = p.rush
		if p.gen >= Train.nightGen and (not p.night or not p.night.more) then
			me.nightPick = Train.picks(p, player.UserId)
		end
		if p.train then
			me.next = Train.cards(p, player.UserId)
		end
	end)
end

function Train.join(player: Player, _seat: Seat.Seat, p: Profile)
	if p.train then
		away[player] = math.max(0, now() - math.max(p.seen, p.train.from))
		shift(player)
	end
end
function Train.leave(player: Player)
	away[player] = nil
end

function Train.step(t: number)
	for _, seat in Seat.list() do
		local p = Store.get(seat.player)
		if p and p.train and p.train.till <= t then
			finish(seat.player, p)
		end
	end
end

return Train
