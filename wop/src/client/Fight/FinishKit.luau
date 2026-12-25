--!strict
-- Общее для концов боя: место проигравшего, как вести его целиком и как разобрать на детали.
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Pool = require("./Pool")
local Things = require("./Things")
local Puppet = require("../Puppet") :: any

type D = Duel.Duel
export type Last = { by: number, move: any, el: string, legend: boolean, trick: string? }
-- stay — остаётся лежать и стоять, пока победитель празднует
export type Scene = { dur: number, text: string?, stay: boolean?, make: (x: Acts.Act, d: D, who: number, last: Last, dir: Vector3) -> (t: number, k: number, dt: number) -> () }
export type Pile = { parts: { BasePart }, off: { CFrame }, size: { Vector3 }, mid: CFrame }
local Kit = {}
local cf, WHITE = CFrame.new, Color3.new(1, 1, 1)

-- место проигравшего: x от него наружу, y вверх, z к камере; лицом к зрителю
function Kit.spot(d: D, who: number, x: number, y: number, z: number): CFrame
	return Extras.at(d, who, -x, y - d.A[who].y - d.A[who].lift, z)
end
function Kit.smoke(d: D, p: Vector3, n: number, hex: string)
	Fx.puff(p, n, Color3.fromHex(hex), d.u, 0.9, 0.9)
end
-- вести живого бойца: середина тела в c, k — рост
function Kit.hold(d: D, who: number, c: CFrame, k: number, dt: number)
	local a = d.A[who]
	Puppet.scale(a.P, k)
	Puppet.step(a.P, c * cf(0, -a.h * 0.5 * k * d.u, 0), dt)
	d.fx.focus = { c.Position }
end
-- убрать куклу со сцены сразу: далёких Puppet двигает через два кадра на третий, а ждать нельзя
function Kit.away(P: any, dt: number)
	P.skip = 2
	Puppet.step(P, Pool.AWAY, dt)
end
-- развернуть к зрителю и поставить ровно: дальше тело разбирают на детали
function Kit.face(d: D, who: number, clip: string?, at: number?)
	local P = d.A[who].P
	Puppet.play(P, clip or "idle", { fade = 0 })
	if at and P.act then
		P.act.t = at
	end
	Puppet.step(P, Kit.spot(d, who, 0, 0, 0), 0.01)
end
function Kit.wink(d: D, p: Vector3)
	Fx.star(p, WHITE, 3.4 * d.u, 4)
	Fx.star(p, Color3.fromHex("#ffd23c"), 2 * d.u, 8)
	Duel.sound(d, "chime", 1.7, 0.9)
end
-- Разобрать на детали: где каждая относительно середины тела. Уберутся сами вместе со сценкой.
function Kit.pile(x: Acts.Act, d: D, who: number, clip: string?, at: number?): Pile
	Kit.face(d, who, clip, at)
	local mid = Kit.spot(d, who, 0, d.A[who].h * 0.5, 0)
	local q: Pile = { parts = Puppet.shatter(d.A[who].P), off = {}, size = {}, mid = mid }
	for i, p in q.parts do
		q.off[i], q.size[i] = mid:ToObjectSpace(p.CFrame), p.Size
	end;
	(x :: any).late = function() -- детали бывают и посреди сценки, поэтому не x.done
		for _, p in q.parts do
			p:Destroy()
		end
	end
	return q
end
-- расплющить поперёк взгляда: детали становятся блинами
function Kit.flat(q: Pile, u: number, k: number)
	for i, p in q.parts do
		local at, s = q.off[i], q.size[i]
		local n = at:VectorToObjectSpace(Vector3.zAxis)
		local function thin(size: number, side: number): number
			return math.max(0.012 * u, size * k * (1.09 - math.min(1, math.abs(side))))
		end
		p.Size = Vector3.new(thin(s.X, n.X), thin(s.Y, n.Y), thin(s.Z, n.Z))
		q.off[i] = cf(at.X * 1.1 * k, at.Y * k, at.Z * 0.12 * k) * at.Rotation
	end
end
-- от съеденного и затянутого остаётся только тапок
function Kit.shoe(): string
	return Things.sculpt("slipper") or "stone"
end
return Kit
