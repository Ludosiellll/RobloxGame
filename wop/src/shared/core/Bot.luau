--!strict
-- Решения бота и записи: читает замах, помнит повторы врага, бережёт волю. skill 0 — новичок, 1 — сильный. Случайности боя не трогает.
local Clash = require("./Clash")
local Glitches = require("../data/Glitches")
local Habit = require("./Habit")
local Jails = require("../data/Jails")
local Lexicon = require("./Lexicon")
local Mind = require("./Mind")
local N = require("../data/Numbers")
local Patch = require("./Patch")
local State = require("./State")
local Types = require("../Types")

type Order = Types.Order
local Bot = {}
local ORDERS = State.ORDERS

local BLANK = { 0.35, 0.2, 0, 0.45 }
-- чего ждать от врага: замах, его привычки в этом бою, остаток воли
local function guess(F: State.F, foe: State.Who, skill: number): { [string]: number }
	local told = F.ask[foe.i].order
	-- память о враге приходит с умом плавно: новичок ждёт чего попало, обычный бот уже помнит бой
	local h, wise, sum = foe.habit, math.clamp((skill - 0.1) / 0.5, 0, 1), 0
	local all = h[1] + h[2] + h[3] + h[4]
	h = table.clone(h)
	for k, blank in BLANK do
		h[k] = blank * (1 - wise) + h[k] / all * wise
		sum += h[k]
	end
	local q: { [string]: number } = {}
	for _, o in ORDERS do
		q[o] = h[4] / 3
	end
	if told then
		q[told] += h[1] * (if foe.will == 0 then 2 else 1)
	else
		local lean = foe.f.lean :: any
		for _, o in ORDERS do
			q[o] += h[1] * lean[o] / (lean.hit + lean.guard + lean.dodge)
		end
	end
	if told and F.ask[foe.i].cue then -- примету обычный игрок замечает, но верит ей не всегда; привычку врага знает со второго раунда
		local own = if Habit.sly(foe) and F.m.round > 1 then Habit.plan(F, foe) else nil
		if own then
			q[own] += h[1] * N.bot.learn * wise
		end
		q[Habit.lie(told)] += h[1] * N.bot.notice * wise * (if own then 0.5 else 1)
	end
	q[N.counter[F.tell[3 - foe.i]]] += h[2]
	if foe.last[1] then
		q[foe.last[1]] += h[3]
	end
	for _, o in ORDERS do
		q[o] /= sum
	end
	for _, g in State.glitches(F, foe) do -- сбой оставил врагу один приказ, и это видно
		local only = g.only and g.only[State.phase(F)]
		if only then
			q = { hit = 0, guard = 0, dodge = 0 }
			q[only] = 1
		end
	end
	return q
end

-- сколько здоровья принесёт приказ в среднем
local function worth(F: State.F, me: State.Who, foe: State.Who, order: Order, q: { [string]: number }): number
	local pow, add = Clash.power(F, me, order)
	local told = F.tell[me.i]
	local k = if order == told then N.tell elseif me.will > 0 then N.bluff else N.tired
	local sum, all = 0, 0
	for _, o in ORDERS do
		all += q[o]
		if N.beats[order] == o then
			sum += q[o] * ((N.win[order].d + add) * k * pow + N.win[order].me * 0.08)
		elseif N.beats[o] == order then
			local fp, fa = Clash.power(F, foe, o)
			sum -= q[o] * ((N.win[o].d + fa) * fp - N.win[order].foe * 0.02)
		else
			sum += q[o] * N.draw[order] * (k * pow - 1)
		end
	end
	return sum / all - (if order ~= told then 1 else 0)
end

local pick = State.pick
-- обычный игрок: смотрит на замах и последние приказы врага, выбирает неточно
local function plain(F: State.F, who: number, skill: number): { number }
	local me, foe = F.who[who], F.who[3 - who]
	local q = guess(F, foe, skill)
	local cool = N.bot.cool + N.bot.wild * (1 - skill) -- насколько часто выбирает не лучшее
	local w, all, top = {}, 0, -math.huge
	for k, o in ORDERS do
		w[k] = worth(F, me, foe, o, q)
		top = math.max(top, w[k])
	end
	for k in ORDERS do
		w[k] = math.exp((w[k] - top) / cool)
		all += w[k]
	end
	for k in ORDERS do
		w[k] /= all
	end
	return w
end
function Bot.trick(skill: number): number
	return N.bot.trick * math.clamp((skill - 0.12) / 0.2, 0, 1) * math.clamp((0.75 - skill) / 0.4, 0, 1)
end

-- Насколько хитёр соперник лестницы с таким умом: nil — честный (первые пять ступеней), с N.lie.from у него есть привычка, 1 — последняя ступень, выше — думает как сильный (Fight.cue)
function Bot.lies(skill: number): number?
	if skill < 0.095 then
		return nil
	elseif skill < N.lie.skill then
		return 0.2 + 0.4 * math.clamp((skill - 0.0975) / 0.15, 0, 1) * 0.999
	end
	local x = (skill - N.lie.skill) / 0.274
	return if x <= 1 then N.lie.from + (1 - N.lie.from) * x else 1 + math.min(1, (x - 1) * 0.274 / (1 - N.lie.skill - 0.274))
end

function Bot.order(F: State.F, who: number, skill: number): Order?
	local r = State.aside(F, who * 31)
	local teach = F.m.teach
	local me = F.who[who]
	if me.lie and me.lie > 0 then -- обман решён заранее и виден по примете (Fight.cue); без обмана делает что показал
		return me.plan or F.tell[who]
	end
	-- пока открыты не все приказы, бот не обманывает
	if teach and not (teach.hit and teach.guard and teach.dodge) or r() > 0.4 + skill * 0.7 then -- новичок согласен с замахом, а то и вовсе не успел нажать
		return if r() < 0.3 + skill * 0.4 then F.tell[who] else nil
	end
	-- простой обман: замах одним, а удар тем, что бьёт ответ на этот замах. Первые соперники лестницы так не умеют
	if not me.lie and me.will > 0 and r() < Bot.trick(skill) then
		return N.counter[N.counter[F.tell[who]]] :: Order
	end
	if skill > 0.6 and r() < (skill - 0.6) / 0.4 then
		return pick(r(), Mind.odds(F, who))
	end
	return pick(r(), plain(F, who, skill))
end

-- Джейлбрейк один на матч, поэтому бот достаёт его, когда проигрывает раунд и матч. На лестнице это карточки игрока, их не трогает.
local function escape(F: State.F, who: number): string?
	local m = F.m
	local me, foe = F.who[who], F.who[3 - who]
	local behind = m.score[3 - who] > m.score[who] or m.best == 1
	if m.kind == "story" or m.kind == "daily" or not behind or me.hp >= foe.hp then
		return nil
	end
	local best, top = nil, 0.55
	for _, j in m.jail or {} do
		if j.chance > top and Jails.by[j.key] then
			best, top = j.key, j.chance
		end
	end
	return best
end

function Bot.input(F: State.F, who: number, skill: number): Types.Input
	local r = State.aside(F, who * 57)
	if F.kind == "clash" then
		return { order = Bot.order(F, who, skill) }
	elseif F.kind == "glitch" then
		for _, d in F.draws do
			if d.who == who then
				return { fix = if r() < 0.5 + skill * 0.5 then Glitches.by[d.key].keep ~= true else r() < 0.5 }
			end
		end
	elseif F.kind == "patch" then
		local clever = r() < skill - 0.2
		local jail = if clever then escape(F, who) else nil
		if jail then
			return { jail = jail }
		end
		return { patch = if clever then Patch.best(F, F.who[who]) else Patch.cards[math.floor(r() * #Patch.cards) + 1] }
	end
	return {}
end

Bot.cards = Patch.cards
Bot.read = Lexicon.patch
return Bot
