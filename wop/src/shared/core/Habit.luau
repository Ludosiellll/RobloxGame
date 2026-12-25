--!strict
-- Привычка врага: когда он соврёт. Одна на соперника, решает его имя, поэтому в новом матче она та же. Видно её по бою, намекает на неё beat.say.
local Foes = require("../data/Foes")
local Habits = require("../data/Habits")
local N = require("../data/Numbers")
local Rng = require("./Rng")
local State = require("./State")
local Types = require("../Types")

local Habit = {}

function Habit.of(nick: string?, ai: string?): string
	-- 3119 подобрано: на лестнице привычки идут вперемешку, соседние соперники врут по-разному
	return Habits.own[nick or ""] or Habits.list[Rng.hash(`3119{nick or ""}/{ai or ""}`) // 4096 % #Habits.list + 1]
end

-- насколько хитёр: 0 — на четырнадцатой ступени, 1 — на последней; nil — привычки ещё нет, обман выдаёт одна примета
function Habit.sly(me: State.Who): number?
	local k = me.lie or 0
	return if k < N.lie.from then nil else math.min(1, (k - N.lie.from) / (1 - N.lie.from)) ^ 0.7
end

-- во сколько раз чаще обычного врёт этот соперник
function Habit.often(nick: string?): number
	local own = Foes[nick or ""]
	return if own then own.lie else 1
end

-- насколько привычка окрепла: на четырнадцатой ступени враг ей следует через раз, с восемнадцатой — всегда
function Habit.grown(me: State.Who): number
	local x = ((me.lie or 0) - N.lie.from) / (1 - N.lie.from)
	return if x < 0 then 0 else math.min(1, N.lie.hint + (1 - N.lie.hint) * x / N.lie.whole)
end

-- Что боец сделает по привычке именно сейчас; nil — не тот случай. Всё, на что она смотрит, игроку видно.
function Habit.plan(F: State.F, me: State.Who): Types.Order?
	local tell = F.tell[me.i]
	local lie = N.counter[N.counter[tell]] :: Types.Order
	local key = me.habitKey
	if me.will == 0 then -- без воли обман слабый, на него идёт только тот, у кого это привычка
		return if key == "broke" then lie else nil
	elseif key == "sore" then
		return if me.fell then lie else nil
	elseif key == "turn" then
		return if F.turned then lie else nil
	elseif key == "twice" then
		return if F.clash % 2 == 0 and me.last[1] ~= nil and me.last[1] ~= tell then me.last[1] else nil
	end
	return nil
end

-- реплика в первом такте раунда
function Habit.say(F: State.F): { who: number, ru: string, en: string }?
	for _, me in F.who do
		if me.skip and Habit.sly(me) then
			local x = Habits.by[me.habitKey].hint
			local line = x[(F.m.round - 1) % #x + 1]
			return { who = me.i, ru = line[1], en = line[2] }
		end
	end
	return nil
end
return Habit
