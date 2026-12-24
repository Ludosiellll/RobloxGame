--!strict
-- Сценка: набор деталей из запаса, который живёт заданное время и сам себя двигает. На них стоят легенды, сбои и джейлбрейки.
local Duel = require("./Duel")
local Pool = require("./Pool")
local Things = require("./Things")

export type Act = {
	d: Duel.Duel, t: number, dur: number, bits: { Pool.Bit }, things: { Things.Thing }, move: (t: number, k: number, dt: number) -> (), done: (() -> ())?,
	bit: (shape: string, size: Vector3, color: Color3, mat: Enum.Material?, trans: number?) -> Pool.Bit, thing: (name: string, k: number?, color: Color3?) -> Things.Thing,
}
local Acts = {}
local acts: { Act } = {}

-- dur — секунды показа, math.huge — пока не остановят. make получает сценку, заводит детали и возвращает, как их двигать.
function Acts.add(d: Duel.Duel, dur: number, make: (Act) -> (t: number, k: number, dt: number) -> ()): Act
	local a = { d = d, t = 0, dur = dur, bits = {}, things = {} } :: any
	a.bit = function(shape: string, size: Vector3, color: Color3, mat: Enum.Material?, trans: number?): Pool.Bit
		local b = Pool.take(shape :: any, size, color, mat, trans, true) :: Pool.Bit
		table.insert(a.bits, b)
		return b
	end
	a.thing = function(name: string, k: number?, color: Color3?): Things.Thing
		local t = Things.make(name, d.u * (k or 1), color)
		table.insert(a.things, t)
		return t
	end
	a.move = make(a)
	table.insert(acts, a)
	return a
end
local function free(a: Act)
	for _, b in a.bits do
		Pool.give(b)
	end
	for _, t in a.things do
		Things.free(t)
	end
	if a.done then
		a.done()
	end
end
function Acts.stop(a: Act?)
	local i = if a then table.find(acts, a) else nil
	if i then
		table.remove(acts, i)
		free(a :: Act)
	end
end
function Acts.clear(d: Duel.Duel)
	for i = #acts, 1, -1 do
		if acts[i].d == d then
			local a = acts[i]
			table.remove(acts, i)
			free(a)
		end
	end
end
function Acts.step(dt: number)
	for i = #acts, 1, -1 do
		local a = acts[i]
		if not a then
			continue
		end
		local s = dt * a.d.rate
		a.t += s
		if a.t >= a.dur then
			table.remove(acts, i)
			free(a)
		else
			a.move(a.t, if a.dur == math.huge then 0 else a.t / a.dur, s)
		end
	end
end

-- появиться и уйти: 0 → 1 → 0, края по 0,2 с
function Acts.env(t: number, dur: number, edge: number?): number
	local e = edge or 0.2
	local k = math.min(1, t / e, (dur - t) / e)
	return if k <= 0 then 0 else 1 - (1 - k) ^ 2
end

Acts.move, Acts.size, Acts.paint, Acts.put = Pool.move, Pool.size, Pool.paint, Things.put
return Acts
