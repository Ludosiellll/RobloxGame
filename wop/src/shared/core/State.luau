--!strict
-- Состояние боя и мелкие действия с ним. Правила — Clash (стычка), Twist (сбой, дописка, джейлбрейк), порядок тактов — Fight.
local Glitches = require("../data/Glitches")
local N = require("../data/Numbers")
local Rng = require("./Rng")
local Rules = require("./Rules")
local Types = require("../Types")

type Order = Types.Order
export type Reason = { text: string, args: any?, who: number, v: number, kind: string } -- text по-русски, перевод в en/Fight; v — доля урона
export type Who = {
	f: Rules.Fighter, i: number, ai: string, hp: number, max: number, meter: number, will: number, star: Order, mood: string, el: string, adv: number,
	last: { Order }, habit: { number }, glitch: string?, power: number,
	shield: number, grow: number, quick: number, help: number, half: number, green: number, wall: boolean, plus: boolean,
	stars: boolean, boost: { n: number, k: number }?, clone: number, cap: number, legends: number, lost: number, dealt: number,
	at: { [string]: number }, -- состояние джейлбрейка → до какой стычки держится: cage sleep oneword play fridge
	streak: string?, special: boolean?, -- каким приказом выиграл прошлую стычку; редкий приём уже был
	burn: { el: string, n: number }?, used: boolean?, -- горит или отравлен; вещь уже ударила
	lie: number?, lied: boolean, fake: boolean, plan: Order?, habitKey: string, wit: number, manner: { [number]: number }, fell: boolean, -- plan: что сделает вместо замаха; habitKey: привычка (core/Habit); wit: поправка соперника, насколько он замечает манеру; manner: веса правил (core/Manner); fell: проиграл прошлую стычку; lie, lied, fake: доля обманных замахов бота; обманул в прошлой стычке; обманет в этой
	tally: { idle: number, tricked: number, tired: number, bored: number, lost: { [string]: number } }, -- для совета проигравшему
	skip: boolean, -- бот или запись: решает Fight.bot
}
-- лента: что боец показал (nil — замах был скрыт), что сделал и была ли примета
export type Past = { tell: Order?, order: Order, cue: boolean }
export type F = {
	past: { any }, -- прошлые стычки раунда по порядку: { clash, win, [1]: Past, [2]: Past }, docs/FIGHT.md
	m: Types.Match, r: () -> number, who: { Who }, why: { Reason }, n: number, clash: number, kind: string, t: number,
	tell: { Order }, ask: { Types.Tell }, draws: { { key: string, who: number } }, glitchDone: boolean, twistDone: boolean, call: Order?, blind: boolean,
	win: number?, save: any, mind: any, -- mind: что сильный бот запомнил о привычках врага; на бой не влияет
	turn: number, last: number, late: number, stake: number?, turned: boolean, -- вид раунда (data/Paces); turned: перед стычкой был сбой или дописка
	ev: { Types.Event }, beat: Types.Beat?,
}

local State = {}
State.ORDERS = { "hit", "guard", "dodge" } :: { Order }

function State.round(d: number): number
	return math.floor(d * 10 + 0.5) / 10
end

function State.push(F: F, t: number, k: string, who: number, v: any?)
	table.insert(F.ev, { t = t, k = k, who = who, v = v or {} })
end

-- Стычка по счёту обычного раунда, где сбой живёт в третьей и четвёртой: таблицы сбоев написаны для неё
function State.phase(F: F): number
	return F.clash - F.turn + 2
end

-- сбой, который сейчас действует на бойца: свой или общий
function State.glitches(F: F, me: Who): { Glitches.Glitch }
	local out = {}
	local at = State.phase(F)
	if at == 3 or at == 4 then
		for _, d in F.draws do
			if d.who == 0 or d.who == me.i and me.glitch == d.key then
				table.insert(out, Glitches.by[d.key])
			end
		end
	end
	return out
end

function State.meter(F: F, me: Who, d: number, t: number)
	if d > 0 and me.ai == "deep" then
		d *= if F.clash <= 1 then N.ai.deepSlow elseif F.clash >= 3 then N.ai.deepFast else 1
	end
	local v = math.clamp(me.meter + d, 0, 100)
	if v ~= me.meter then
		me.meter = v
		State.push(F, t, "meter", me.i, { v = v, d = d })
	end
end

function State.heal(F: F, me: Who, d: number, t: number)
	local v = State.round(math.min(d, me.max - me.hp))
	if v > 0 then
		me.hp = State.round(me.hp + v)
		State.push(F, t, "heal", me.i, { d = v })
	end
end

-- safe — не добивает. Возвращает, сколько здоровья ушло.
function State.hurt(F: F, me: Who, d: number, t: number, v: any, safe: boolean?): number
	d = State.round(d)
	if me.shield > 0 and d > 0 then
		local eat = math.min(me.shield, d)
		me.shield = State.round(me.shield - eat)
		d = State.round(d - eat)
		State.push(F, t, "status", me.i, { key = "shield", on = me.shield > 0, left = me.shield })
	end
	if safe then
		d = math.min(d, math.max(0, me.hp - 1))
	elseif me.hp - d < 1 then -- на полоске ноль — значит, упал
		d = me.hp
	end
	me.hp = State.round(me.hp - d)
	me.lost += d
	F.who[3 - me.i].dealt += d
	v.d = State.round(d)
	v.hp = math.max(0, me.hp)
	State.push(F, t, "hurt", me.i, v)
	return d
end

function State.status(F: F, me: Who, key: string, on: boolean, t: number)
	State.push(F, t, "status", me.i, { key = key, on = on })
end

-- приказ по шансам в порядке State.ORDERS; r — от 0 до 1
function State.pick(r: number, w: { number }): Order
	local x = r * (w[1] + w[2] + w[3])
	for k, o in State.ORDERS do
		x -= w[k]
		if x < 0 then
			return o
		end
	end
	return "dodge"
end

-- своя цепочка случайностей для решения, которое не должно сдвинуть бой (бот)
function State.aside(F: F, salt: number): () -> number
	return Rng.new((F.m.seed * 7919 + F.m.round * 613 + F.n * 101 + salt) % 4294967296)
end

return State
