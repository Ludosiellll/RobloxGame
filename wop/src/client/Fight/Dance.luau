--!strict
-- Пока игрок выбирает приказ, бой живёт: оба кружат, враг раз за разом замахивается всем телом, свой примеривается, пугает выпадом и дразнится.
-- Чужое движение говорит то же, что значок: «ударит» отводится назад и наскакивает, «закроется» врастает в пол, «обойдёт» качается вбок.
-- Здесь только сдвиги и наклоны поверх клипов: Duel ведёт бойца к месту, Actor наклоняет.
local Actor = require("./Actor")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Puppet = require("../Puppet") :: any

type D = Duel.Duel
export type Pose = { dx: number, dz: number, bend: number, roll: number, hop: number } -- dx — к врагу
local Dance = {}
local sin, cos, pi = math.sin, math.cos, math.pi
Dance.HOLD = 0.7 -- столько свой боец показывает собственный замах, прежде чем начнёт ходить
Dance.PART = 1.05 -- длина одной выходки

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function pose(dx: number?, dz: number?, bend: number?, roll: number?, hop: number?): Pose
	return { dx = dx or 0, dz = dz or 0, bend = bend or 0, roll = roll or 0, hop = hop or 0 }
end

-- Замах врага всем телом, t — секунды от начала окна. Второе значение — миг, когда топнул
function Dance.wind(order: string?, t: number): (Pose, number)
	if order == "hit" then -- отвёлся назад, наскочил, вернулся. С каждым разом злее
		local n, p = math.modf(t / 1.05)
		local k = math.min(1.25, 0.85 + n * 0.14)
		local back = smooth(p / 0.45) * (1 - smooth((p - 0.52) / 0.12))
		local jump = smooth((p - 0.52) / 0.12) * (1 - smooth((p - 0.74) / 0.26))
		return pose((-0.5 * back + 0.75 * jump) * k, 0, (-0.3 * back + 0.22 * jump) * k, 0, 0.32 * k * sin(pi * math.clamp((p - 0.52) / 0.18, 0, 1))), n + (if p >= 0.68 then 1 else 0)
	elseif order == "guard" then -- врастает в пол: ниже, шире, с ноги на ногу
		local n, p = math.modf(t / 0.62)
		local side = if n % 2 == 0 then 1 else -1
		local lift = sin(pi * math.clamp(p / 0.55, 0, 1))
		return pose(-0.2 - 0.15 * smooth(t / 1.5), 0, 0.14, 0.13 * side * lift, 0.1 * lift), n + (if p >= 0.55 then 1 else 0)
	elseif order == "dodge" then -- качается, как вратарь: вбок и обратно
		local w = t / 0.92 * 2 * pi
		return pose(-0.1, 0.85 * sin(w), 0.05, 0.24 * cos(w), 0.24 * math.abs(sin(w))), math.floor(t / 0.46)
	end
	return pose(0, 0.3 * sin(t * 2.2), 0, 0.05 * sin(t * 2.2), 0), 0 -- замах спрятан сбоем: просто ходит
end

-- выходки своего бойца, пока приказа нет
local HOT, CALM = { "feint", "taunt", "feint", "weave" }, { "weave", "feint", "taunt", "weave" }
function Dance.part(stance: string, n: number, t: number): (string?, number, number)
	if t < Dance.HOLD then
		return nil, 0, 0
	end
	local k, p = math.modf((t - Dance.HOLD) / Dance.PART)
	local list = if stance == "hot" then HOT else CALM
	return list[(k + n) % #list + 1], p, k + 1
end
function Dance.play(kind: string?, p: number): Pose
	if kind == "feint" then -- дёрнулся вперёд, будто бьёт, и отскочил
		local go = smooth((p - 0.12) / 0.14) * (1 - smooth((p - 0.42) / 0.2))
		return pose(1.05 * go - 0.25 * smooth(p / 0.12) * (1 - go), 0, 0.26 * go - 0.08, 0, 0.2 * sin(pi * math.clamp((p - 0.42) / 0.24, 0, 1)))
	elseif kind == "weave" then
		return pose(0.1, 0.7 * sin(p * 2 * pi), 0.08, 0.17 * cos(p * 2 * pi) * sin(pi * p), 0.14 * math.abs(sin(p * 2 * pi)))
	end
	return pose()
end

function Dance.start(d: D, tells: { any })
	d.fx.dance = { t = 0, tells = tells, part = { 0, 0 }, beat = { 0, 0 }, way = if (d.n + d.id) % 2 == 0 then 1 else -1 }
end

local function ease(a: Actor.Actor, x: Pose, dt: number)
	local k = 1 - math.exp(-dt * 22)
	a.bend += (x.bend - a.bend) * k
	a.roll += (x.roll - a.roll) * k
	a.hop += (x.hop - a.hop) * k
end
local REST = pose()

-- до Duel.step: он идёт к тому месту, которое сказано здесь
function Dance.step(d: D, dt: number)
	local x = d.fx.dance
	if not x or d.phase ~= "choose" or not d.near then
		d.fx.dance, d.fx.walk = nil, nil
		for _, a in d.A do
			if a.bend ~= 0 or a.roll ~= 0 or a.hop ~= 0 then
				ease(a, REST, dt)
				if math.abs(a.bend) + math.abs(a.roll) + a.hop < 0.004 then
					a.bend, a.roll, a.hop = 0, 0, 0
				end
			end
		end
		return
	end
	dt *= d.rate
	x.t += dt
	local room = math.max(0, (d.home * 1.7 - d.A[1].front - d.A[2].front - 0.2) / 2) -- больше этого вперёд нельзя: упрётся
	local walk: any = { turn = sin(x.t * 0.95) * 0.42 * x.way }
	for i, a in d.A do
		local p = REST
		if a.still or a.gone or a.down then
			p = REST
		elseif i == d.mine then
			if d.order then -- приказ отдан: подобрался и ждёт
				p = pose(0.3, 0, 0.12)
			else
				local kind, k, n = Dance.part(a.stance, d.n, x.t)
				p = Dance.play(kind, k)
				if kind and n ~= x.part[i] then
					x.part[i] = n
					if kind == "taunt" then
						Actor.play(a, "taunt", { fade = 0.12, speed = 1.25 })
						a.turned = { z = a.z + d.cam * 5, till = Dance.PART * 0.8, back = false }
					elseif kind == "feint" then
						Actor.play(a, "tell_" .. d.F.tell[i], { fade = 0.1, speed = 1.3 })
					else
						Puppet.stop(a.P)
					end
				end
			end
		else
			local tell = x.tells[i]
			local n
			p, n = Dance.wind(if tell then tell.order else nil, x.t)
			if n > x.beat[i] then -- топнул
				x.beat[i] = n
				Fx.puff(Duel.point(d, a.x, 0.1, a.z), 2, Color3.fromHex("#efe6d6"), d.u, 0.6)
				Puppet.squash(a.P, if tell.order == "guard" then 0.45 else 0.3)
				Duel.sound(d, "swing", 0.7, 0.14)
			end
		end
		walk[i] = { math.min(p.dx, room), p.dz }
		ease(a, p, dt)
	end
	d.fx.walk = walk
end

return Dance
