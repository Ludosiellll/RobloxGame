--!strict
-- Приём бойца (r.trick): чем бьёт, что летит, чем закрывается. Один и тот же приём видно в каждом ударе, поэтому героя узнают по нему.
-- Только вид: урон, исход и время удара считает ядро. Сами приёмы — в PowerA и PowerB.
local Duel = require("./Duel")
local Fx = require("../Fx")
local Kit = require("./PowerKit")

type D = Duel.Duel
local Power = {}
local LIST: { [string]: Kit.Power } = {}
for _, part in { require("./PowerA"), require("./PowerB") } :: { any } do
	for name, p in part do
		LIST[name] = p
	end
end
Power.list = LIST
Power.skin = Kit.skin

local function of(d: D, who: number): Kit.Power?
	return LIST[d.A[who].f.trick or ""]
end
-- свой цвет приёма, а если его нет — цвет стихии
function Power.color(d: D, who: number, el: string?): Color3
	local p = of(d, who)
	return if p and p.color then Color3.fromHex(p.color) else Fx.color(el or d.A[who].f.element)
end
-- k: 1 обычный удар, 0.5 тычок, до 1.8 с зарядом
function Power.hit(d: D, by: number, on: number, dir: Vector3, k: number, el: string?)
	local p = of(d, by)
	if not p or not d.near or d.A[on].gone then
		return
	end
	p.hit(d, by, on, dir, math.clamp(k, 0.4, 1.9), Power.color(d, by, el))
	Duel.sound(d, p.sound[1], p.sound[2], 0.55 + 0.25 * k)
end
-- from — кто пускает; whose — чей приём (отбитый летит обратно хозяину). false — рисовать нечего
function Power.shot(d: D, from: number, to: Kit.Point, dur: number, on: number?, el: string?, whose: number?): boolean
	local owner = whose or from
	local p = of(d, owner)
	if not p or not d.near or d.A[from].gone then
		return false
	end
	local start = Kit.hand(d, from)
	p.shot(d, from, if whose and whose ~= from then function()
		return start
	end else function()
		return if d.A[from].gone then start else Kit.hand(d, from)
	end, to, dur, on, Power.color(d, owner, el))
	Duel.sound(d, p.sound[1], p.sound[2] * 1.15, 0.6)
	return true
end
function Power.ward(d: D, who: number, dur: number)
	local p, key = of(d, who), "ward" .. who
	if not p or not d.near or d.A[who].gone or (d.fx[key] or -1) > d.t then
		return
	end
	d.fx[key] = d.t + dur
	p.ward(d, who, dur, Power.color(d, who))
	Duel.sound(d, p.sound[1], p.sound[2] * 0.8, 0.45)
end
return Power
