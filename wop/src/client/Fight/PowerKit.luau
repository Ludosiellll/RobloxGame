--!strict
-- Общее для приёмов бойца (Power): верёвка между точками, куда он смотрит, цвет кожи. Деталей мало: на телефоне ещё меньше.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Pool = require("./Pool")

type D = Duel.Duel
export type Point = () -> Vector3
-- hit — удар дошёл: k — сила, 1 обычный; shot — летит к to ровно dur секунд, on — в кого (nil — мимо); ward — закрылся на dur секунд
export type Power = {
	color: string?, -- свой цвет; nil — цвет стихии
	sound: { any }, -- звук и высота
	hit: (d: D, by: number, on: number, dir: Vector3, k: number, color: Color3) -> (),
	shot: (d: D, by: number, from: Point, to: Point, dur: number, on: number?, color: Color3) -> (),
	ward: (d: D, who: number, dur: number, color: Color3) -> (),
}
local Kit = {}
local V, cf, turn = Vector3.new, CFrame.new, CFrame.Angles
local HALF = math.pi / 2

function Kit.n(n: number): number
	return if not Pool.small then n else math.ceil(n * (if Pool.used > 90 then 0.3 else 0.5)) -- на телефоне в тесном бою мелочи ещё меньше
end
function Kit.smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
-- выскочить с перелётом
function Kit.pop(k: number): number
	k = math.clamp(k, 0, 1)
	return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
end
-- 1 почти всё время, в последние edge секунд уходит в ноль
function Kit.out(t: number, dur: number, edge: number): number
	return math.clamp((dur - t) / edge, 0, 1)
end
-- круглая палка от a до b
function Kit.rope(b: Pool.Bit, from: Vector3, to: Vector3, w: number)
	local long = (to - from).Magnitude
	if long < 0.03 or w <= 0 then
		Pool.move(b, Pool.AWAY)
		return
	end
	Pool.size(b, V(long, w, w))
	Pool.move(b, CFrame.lookAt((from + to) / 2, to) * turn(0, HALF, 0))
end
function Kit.away(b: Pool.Bit)
	Pool.move(b, Pool.AWAY)
end
-- размер и место разом; слишком мелкое убираем
function Kit.put(b: Pool.Bit, at: CFrame, size: Vector3)
	if math.min(size.X, size.Y, size.Z) < 0.01 then
		Pool.move(b, Pool.AWAY)
		return
	end
	Pool.size(b, size)
	Pool.move(b, at)
end
-- место у бойца: −Z смотрит на врага, y — доля роста, x — к врагу в единицах боя
function Kit.at(d: D, who: number, y: number, x: number?): CFrame
	local a = d.A[who]
	local p = Duel.body(d, who, y)
	local look = d.cf:VectorToWorldSpace(V(-a.side, 0, 0))
	return CFrame.lookAt(p, p + look) * cf(0, 0, -(x or 0) * d.u)
end
function Kit.floor(d: D, who: number, x: number?): CFrame -- то же на полу
	local at = Kit.at(d, who, 0, x)
	return cf(0, d.floor - at.Position.Y + 0.05 * d.u, 0) * at
end
function Kit.aim(from: Vector3, to: Vector3): CFrame
	return if (to - from).Magnitude > 0.05 then CFrame.lookAt(from, to) else cf(from)
end
-- откуда бьёт: правая ладонь, у зверя морда
function Kit.hand(d: D, i: number): Vector3
	local a = d.A[i]
	return Actor.at(a, if a.family == "biped" or a.family == "thing" then "hand" else "face").Position
end
function Kit.skin(a: Actor.Actor): Color3
	return Color3.fromHex(a.f.skin or a.f.colors and a.f.colors[1] or "#e8b98f")
end
function Kit.gone(d: D, i: number?): boolean
	return i == nil or d.A[i].gone
end
-- звёзды, кольцо и толчок одной строкой
function Kit.bang(d: D, p: Vector3, color: Color3, k: number)
	Fx.star(p, color, 2 * k * d.u, 9)
	Duel.punch(d, V(0, 0.3, 0), 0.25 * k)
end
Kit.add, Kit.HALF = Acts.add, HALF
return Kit
