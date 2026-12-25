--!strict
-- Примета ложного замаха: до окна приказа боец выдаёт себя лицом и телом. Ключи — data/Cues, решает ядро (tells[i].cue).
-- Каждая примета разворачивает лицо к зрителю: со спины подмигивание не разглядеть.
-- Видов два. one — одно движение вбок или назад. two — в час привычки: корпус дважды качнулся из стороны в сторону, взгляд забегал.
-- Вид берётся из того, что игроку и так видно (Habit.plan), а не из задуманного обмана: примета намекает, но бывает и у честного замаха.
local Acts = require("./Acts")
local Anim = require("../Anim") :: any
local Duel = require("./Duel")
local Habit = require("@game/ReplicatedStorage/Shared/core/Habit") :: any
local Puppet = require("../Puppet") :: any

type D = Duel.Duel
-- mood — лицо; look — куда скосил глаза (вбок от врага, вверх); lean — наклон назад и вбок; shake — дрожь; still — замер
type Way = { mood: string, look: { number }, lean: { number }, shake: number?, still: boolean? }
local Tell = {}
Tell.LEAD, Tell.LONG = 0.75, 1.15 -- за сколько до окна и сколько длится
Anim.faces.wink = { lid = 2, tilt = 0, low = 10, brow = 0.05, roll = 0, mouth = "smirk", jaw = 4, gaze = 0, skew = 46 } -- один глаз закрыт, бровь над другим поднята

local WAYS: { [string]: Way } = {
	angry = { mood = "shout", look = { 0, 3 }, lean = { -0.16, 0 }, shake = 1.3 }, -- рычит слишком громко
	shout = { mood = "shout", look = { 0, 1 }, lean = { -0.34, 0 }, shake = 0.5 }, -- кричит, а сам отклонился
	sly = { mood = "wink", look = { 5, 1 }, lean = { 0, 0.14 } },
	proud = { mood = "proud", look = { 3, -4 }, lean = { -0.3, 0 } },
	calm = { mood = "bored", look = { 7, 0 }, lean = { 0, 0.05 } },
	kind = { mood = "glum", look = { 4, -4 }, lean = { 0.14, 0.12 } },
	happy = { mood = "joy", look = { 5, 0 }, lean = { 0.12, 0 }, shake = 1 },
	goofy = { mood = "goofy", look = { 4, 3 }, lean = { 0, 0.24 } },
	mad = { mood = "mad", look = { 0, 1 }, lean = { 0, 0 }, still = true },
	scared = { mood = "stern", look = { 0, 1 }, lean = { 0, 0 }, still = true },
	sleepy = { mood = "wink", look = { 2, 1 }, lean = { 0.1, 0.1 } },
	hurt = { mood = "joy", look = { 5, 1 }, lean = { 0, 0 } },
	dizzy = { mood = "stern", look = { 0, 1 }, lean = { 0, 0 }, still = true },
}
Tell.ways = WAYS

function Tell.kind(F: any, who: number): string
	local me = F.who[who]
	local plan = if Habit.sly(me) then Habit.plan(F, me) else nil
	return if plan and plan ~= F.tell[who] and plan == Habit.lie(F.tell[who], true) then "two" else "one"
end

function Tell.cue(d: D, who: number, key: string)
	local a = d.A[who]
	if a.gone or not d.near then
		return
	end
	local way = WAYS[key] or WAYS.calm
	local two = Tell.kind(d.F, who) == "two"
	local face, tilt, over = a.P.moodName, a.tilt, a.over
	if not a.still then
		a.turned = { z = a.z + d.cam * 7, till = Tell.LONG, back = false }
	end
	Duel.sound(d, "pop", 1.7, 0.35)
	if two then
		Duel.cue(d, 0.3, function()
			Duel.sound(d, "pop", 2.1, 0.35)
		end)
	end
	Acts.add(d, Tell.LONG, function()
		return function(t: number)
			if a.gone then
				return
			end
			local k = Acts.env(t, Tell.LONG, 0.14)
			local act = a.P.act
			if act and act.clip:sub(1, 4) == "hurt" then -- клип боли держит своё лицо, а нам нужно это
				Puppet.stop(a.P)
			end
			Puppet.mood(a.P, way.mood)
			local head = Duel.body(d, who, 0.85)
			local sway = math.sin(t / Tell.LONG * 4 * math.pi) -- туда-сюда два раза
			Puppet.look(a.P, head + d.cf:VectorToWorldSpace(Vector3.new(if two then 7 * sway else a.side * way.look[1], way.look[2], d.cam * 5)) * d.u)
			a.tilt, a.over = tilt + way.lean[1] * k, over + (if two then 0.34 * sway else way.lean[2] * a.side) * k
			if way.shake then
				Puppet.shake(a.P, way.shake * k)
			elseif way.still and not two then
				a.ease = 0 -- перестал качаться
			end
		end
	end).done = function()
		a.tilt, a.over = tilt, over
		if not a.gone then
			Puppet.look(a.P, nil)
			if a.P.moodName == way.mood then
				Puppet.mood(a.P, face)
			end
		end
	end
end

return Tell
