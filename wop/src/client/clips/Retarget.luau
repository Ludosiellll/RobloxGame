--!strict
-- Повадка на чужом теле: клип записан для двуногого, здесь его каналы перекладываются на лапы, крылья, колёса и предмет.
-- family — своё семейство тела (стойка, хвост, мотор), way — повадка, shape — форма предмета.
local Biped = require("./Biped") :: any
local Doll = require("./WayDoll")
local Shape = require("./WayShape")
local Way = require("./Way")

type Pose = { [string]: { number } }
type Tune = (P: any, t: number, clip: string) -> ()
local Retarget = {}
local sin, cos, abs, max, min, rad, deg = math.sin, math.cos, math.abs, math.max, math.min, math.rad, math.deg
local clamp = math.clamp
local ZERO: { number } = { 0, 0, 0, 0, 0, 0 }

-- где кисть относительно плеча: вбок наружу, вверх, вперёд; длина руки — 1
local function hand(arm: { number }, fore: { number }, side: number): (number, number, number)
	local x, y, z = 0, 0, 0
	for i = 1, 2 do
		local rx, rz = rad((arm[1] or 0) + (if i == 2 then fore[1] or 0 else 0)), rad((arm[3] or 0) + (if i == 2 then fore[3] or 0 else 0))
		local dx, dy = sin(rz), -cos(rz)
		local dz = dy * sin(rx)
		dy *= cos(rx)
		local ry = rad(arm[2] or 0)
		x += (dx * cos(ry) + dz * sin(ry)) * side * 0.5
		y += dy * 0.5
		z += (dz * cos(ry) - dx * sin(ry)) * 0.5
	end
	return x, y, z
end
local function flapping(clip: string): boolean
	return clip ~= "ko" and clip ~= "knockdown" and clip ~= "lose" and clip ~= "guard" and clip ~= "dodge"
end
-- упал: на спине зверь и машина не лежат, поэтому наклон назад-вперёд переходит в крен. k — во сколько раз
local function topple(P: any, k: number, up: number)
	local r = P.root
	local fall = clamp(abs(r[1]) / 88, 0, 1)
	if abs(r[1]) > 110 then -- стойка на руках: у зверя и машины её нет, лежат на спине
		r[5] *= 1 - clamp((abs(r[1]) - 110) / 60, 0, 1)
	end
	r[3] += (if r[1] < 0 then 1 else -1) * fall * 88 * k
	r[1] *= 1 - fall * 0.95
	r[5] += fall * up
end

local MAKE: { [string]: (base: Pose, way: Way.Way, shape: string?) -> Tune } = {}

MAKE.beast = function(base: Pose, way: Way.Way): Tune
	local own: Pose, hold: { number } = way.base, way.beast
	local hx, hy, hz = hand(own.armR, own.foreR or ZERO, 1)
	local lx, ly, lz = hand(own.armL, own.foreL or ZERO, -1)
	local function d(P: any, name: string, i: number): number
		return P[name][i] - ((own[name] or ZERO)[i] or 0)
	end
	return function(P: any, _t: number, clip: string)
		local gait = clip == "walk" or clip == "run"
		local rx, ry, rz = hand(P.armR, P.foreR, 1)
		local qx, qy, qz = hand(P.armL, P.foreL, -1)
		local up = clamp(min(ry - hy, qy - ly), 0, 1.4) -- обе руки вверх — встал на дыбы
		if gait then
			up = 0
		end
		local pitch = clamp(d(P, "hip", 1) * 0.7 + d(P, "torso", 1) * 0.45, -46, 34) - up * 26
		local yaw, roll = d(P, "hip", 2) * 0.6 + d(P, "torso", 2) * 0.35, d(P, "hip", 3) * 0.8 + d(P, "torso", 3) * 0.4
		for i, side in { "R", "L" } do
			local f, b = P["stepF" .. side], P["stepB" .. side]
			local bf, bb = base["stepF" .. side], base["stepB" .. side]
			local k = "step" .. side
			for n = 1, 6 do
				b[n] = (bb[n] or 0) + d(P, k, n) * (if n == 6 then 0.75 elseif n == 4 then 0.7 else 0.8)
				if gait then -- рысь: передняя идёт с задней наискосок
					local o = if i == 1 then "stepL" else "stepR"
					f[n] = (bf[n] or 0) + (if n == 4 or n == 2 then 0 else d(P, o, n) * 0.8)
				else
					f[n] = bf[n] or 0
				end
			end
			if not gait then
				local x, y, z = rx - hx, ry - hy, rz - hz
				if i == 2 then
					x, y, z = qx - lx, qy - ly, qz - lz
				end
				f[4] += (if i == 1 then 1 else -1) * x * 0.25
				f[5] += max(0, y) * 0.7
				f[6] += clamp(z * 0.5, -0.4, 0.6)
				f[1] += max(0, y) * 30
			end
		end
		local hip, neck, head = P.hip, P.neck, P.head
		local h2, h3, n1 = d(P, "head", 2), d(P, "head", 3), d(P, "head", 1)
		local x, y, z = d(P, "hip", 4) * 0.8, d(P, "hip", 5) * 0.6, d(P, "hip", 6) * 0.5
		hip[1], hip[2], hip[3] = base.hip[1] + hold[1] + pitch, base.hip[2] + yaw, base.hip[3] + roll
		hip[4], hip[5], hip[6] = x, max(-0.26, base.hip[5] + hold[2] + y), z
		neck[1], neck[2], neck[3] = base.neck[1] + hold[3] + d(P, "torso", 1) * -0.25 + n1 * 0.3 + up * 14, h2 * 0.35 - yaw * 0.3, h3 * 0.4
		head[1], head[2], head[3] = base.head[1] + hold[4] + n1 * 0.5, base.head[2] + h2 * 0.6, h3 * 0.6
		for i = 1, 3 do
			P.torso[i] = 0
		end
		if clip == "ko" or clip == "knockdown" then
			topple(P, 1, 0)
		end
		local a = rad(P.root[1])
		P.root[5] *= 1 - (1 - cos(a)) * 0.22 -- вниз головой он ниже человека
	end
end

local function wings(base: Pose, way: Way.Way, soft: boolean): Tune
	local own: Pose = way.base
	local _, hy, hz = hand(own.armR, own.foreR or ZERO, 1)
	local _, ly, lz = hand(own.armL, own.foreL or ZERO, -1)
	local open = (own.root and own.root[5] or 0) > 0.1 -- летает: крылья раскрыты и машут сами
	local bird = base.neck ~= nil and base.torso == nil
	return function(P: any, t: number, clip: string)
		local air = max(0, P.root[5] - 0.2)
		local lean = P.root[1]
		if P.tail1 and abs(lean) > 45 and abs(lean) < 135 then -- лёжа хвост стелется вдоль ног, а не торчит из пола
			P.tail1[1] -= (abs(lean) - 45) * 2.1 * (if abs(lean) > 90 then (135 - abs(lean)) / 45 else 1)
		end
		local beat = if air > 0 and flapping(clip) then sin(t * 11) * min(1, air * 2.4) * 24 else 0
		for i, side in { "R", "L" } do
			local s = if i == 1 then 1 else -1
			local _, y, z = hand(P["arm" .. side], P["fore" .. side], s)
			local by, bz = if i == 1 then hy else ly, if i == 1 then hz else lz
			local up, front = deg(math.asin(clamp(y, -1, 1))), z
			local was = deg(math.asin(clamp(by, -1, 1)))
			local w, q, bw, bq = P["wing" .. side], P["tip" .. side], base["wing" .. side], base["tip" .. side]
			local out = min(1, abs(up - was) / 40 + abs(front - bz) * 0.8)
			if open then
				w[1], w[2], w[3] = 0, s * front * -58, s * (up * 0.85 + beat)
				q[1], q[2], q[3] = 0, s * front * -20, s * (-8 - beat * 0.7)
			else
				w[1], w[2], w[3] = 0, bw[2] * (1 - out) - s * (front - bz) * 52, bw[3] * (1 - out) + s * (out * up * 0.9 + beat)
				q[1], q[2], q[3] = 0, bq[2] * (1 - out), bq[3] * (1 - out) + s * -beat * 0.7
			end
		end
		if bird then -- у птицы нет поясницы: наклон делят таз и шея
			P.hip[1] = clamp(P.hip[1] + P.torso[1] * 0.45, -40, 50)
			P.hip[2] += P.torso[2] * 0.4
			P.hip[3] += P.torso[3] * 0.5
			P.neck[1], P.neck[2], P.neck[3] = P.torso[1] * 0.35, P.torso[2] * 0.3, P.torso[3] * 0.3
			for i = 1, 3 do
				P.torso[i] = 0
			end
		elseif soft then
			P.neck[1] += P.torso[1] * -0.12
			P.torso[2] *= 0.8
		end
	end
end
MAKE.bird = function(base: Pose, way: Way.Way): Tune
	return wings(base, way, false)
end
MAKE.dragon = function(base: Pose, way: Way.Way): Tune
	return wings(base, way, true)
end

-- лицо предмета на корпусе: лишний наклон вперёд переходит в присед, выпад и руки
local function upright(P: any, clip: string, from: number?)
	if clip == "ko" or clip == "knockdown" or clip == "lose" or clip == "born" or clip == "getup" then
		return
	end
	local free = 1 - clamp((abs(P.root[1]) - (from or 60)) / 40, 0, 1) -- кувырок не трогаем
	local over = (P.root[1] + P.hip[1] + P.torso[1] - Shape.LEAN) * free
	if over > 0 then
		local soft = P.hip[1] + P.torso[1]
		local cut = min(over, max(0, soft))
		local k = if soft > 0 then 1 - cut / soft else 1
		P.hip[1] *= k
		P.torso[1] *= k
		P.root[1] -= over - cut
		over = min(over, 50)
		P.hip[5] -= over * 0.004
		P.root[6] += over * 0.006
		P.armR[1] -= over * 0.7
		P.armL[1] -= over * 0.7
	end
end
-- в каких клипах тело крутится через голову: их не выпрямляем
local function flips(way: Way.Way): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for name, c: any in way.clips do
		out[name] = c.fn ~= nil and not c.loop
		for _, key in c.keys or {} do
			for _, x in key do
				local root = if type(x) == "table" then x.root else nil
				if root and abs(root[1]) > 120 then
					out[name] = true
				end
			end
		end
	end
	return out
end

MAKE.machine = function(_: Pose, way: Way.Way): Tune
	local own: Pose = way.base
	local car: { number } = way.car -- тангаж, крен, занос, подскок, высота, обороты
	local pace, spin = way.pace, flips(way)
	return function(P: any, t: number, clip: string)
		if clip == "walk" or clip == "run" then -- машина едет, а не шагает
			local fast = clip == "run"
			local w = t * (if fast then 11 else 7) * pace
			local k = if fast then 1.35 else 1
			for _, name in { "root", "hip", "torso" } do
				for i = 1, 6 do
					P[name][i] = 0
				end
			end
			P.root[1] = -car[1] * k * (0.7 + 0.3 * sin(w))
			P.root[2] = if car[3] == 180 then 180 + sin(w * 0.5) * 8 else sin(w * 0.5) * car[3] * k
			P.root[3] = sin(w * 0.5 + 1.3) * car[2] * k
			P.root[5] = max(0, sin(w)) * car[4] * k + car[5] * (1 + sin(w * 0.6) * 0.12)
			P.torso[1], P.torso[3], P.torso[5] = -max(0, cos(w)) * car[4] * 22, sin(w * 2) * 1.6, abs(sin(w)) * 0.025
			P.wheel[1] += t * 520 * car[6] * k
			return
		end
		local r = P.root
		local lunge = r[6]
		for i, k in { 0.42, 0.7, 0.55 } do -- кузов качается на рессорах, а не гнётся
			P.torso[i] = P.torso[i] * k * 0.5 + (P.hip[i] - (own.hip[i] or 0)) * k
			P.hip[i] = 0
		end
		P.hip[4], P.hip[5], P.hip[6] = P.hip[4] * 0.5, (P.hip[5] - (own.hip[5] or 0)) * 0.35, P.hip[6] * 0.6
		P.wheel[1] += lunge * 210
		if clip == "ko" or clip == "knockdown" then
			topple(P, 2, 0.85) -- на крышу
		elseif abs(r[1]) > 60 and abs(r[1]) < 110 and clip ~= "dodge" and clip ~= "win" and clip ~= "slam" then
			r[1] *= 0.6
		end
		local n = 0
		for i, side in { "L", "R" } do -- ступней нет, но у ходячих машин есть лапы
			n = i
			P["step" .. side][5] = max(0, P["step" .. side][5])
		end
		P.turret[2] += P.head[2] * 0.5 * n / 2
		if not spin[clip] then
			upright(P, clip, 200)
		end
	end
end

local SPINE: { [string]: number } = { torso = 0.35, chest = 0.4, neck = 0.35 }
MAKE.serpent = function(base: Pose, way: Way.Way): Tune
	local own: Pose = way.base
	return function(P: any, _t: number, clip: string)
		local h, w = P.hip, P.torso
		local b1 = (w[1] - (own.torso[1] or 0)) + (h[1] - (own.hip[1] or 0)) * 0.6
		local b2, b3 = w[2] - (own.torso[2] or 0), w[3] - (own.torso[3] or 0)
		h[1], h[2], h[3] = 0, (h[2] - (own.hip[2] or 0)) * 0.7, (h[3] - (own.hip[3] or 0)) * 0.6
		h[5] = max(-0.1, h[5] - (own.hip[5] or 0))
		for name: string, k: number in SPINE do
			local v, q = P[name], base[name] or ZERO
			v[1], v[2], v[3] = q[1] + b1 * k, q[2] + b2 * k, q[3] + b3 * k
		end
		P.head[1] = P.head[1] * 0.6
		if clip == "ko" or clip == "knockdown" then
			topple(P, 1, 0)
		end
	end
end

local function thing(_: Pose, _way: Way.Way, shape: string?): Tune
	return function(P: any, t: number, clip: string)
		-- туловище одно на всё тело: наклоны таза и груди складываются, поэтому слабее
		for i = 1, 3 do
			P.torso[i] *= 0.6
			P.hip[i] *= if i == 2 then 0.9 else 0.8
		end
		if shape and (clip == "idle" or clip == "taunt" or clip == "win") then
			Shape.sway(shape, P, t, 1)
		end
		upright(P, clip)
	end
end
MAKE.thing, MAKE.blob = thing, thing

-- замах, оглушение: общий язык боя остаётся, но осанка — своя
local function tint(way: Way.Way): Tune
	local plus: { any } = {}
	local share: { [string]: number } = { root = 1, hip = 0.6, torso = 0.55, head = 0.5 }
	for name: string, k: number in share do
		local a: { number }, b: { number } = way.base[name] or ZERO, Biped.base[name] or ZERO
		local v: { number } = {}
		for i = 1, 6 do
			v[i] = ((a[i] or 0) - (b[i] or 0)) * k
		end
		table.insert(plus, { name, v })
	end
	return function(P: any)
		for _, x in plus do
			local v = P[x[1]]
			for i = 1, 6 do
				v[i] += x[2][i]
			end
		end
	end
end

-- Семейство «тело + повадка»: общий язык (замахи, сбои) — от тела, остальное — от повадки.
function Retarget.family(name: string, fam: any, way: Way.Way, shape: string?, call: string): any
	local span: { [string]: number } = {}
	for key, c in way.clips do
		span[key] = c.len
	end
	local fit = Doll.tune(call, span)
	local out: any = { base = {}, lag = fam.lag, clips = {}, live = fam.live, tune = fam.tune }
	local two = name == "biped" or name == "thing" or name == "blob" or name == "dragon"
	local color = tint(way)
	local before: any = fam.tune
	for key: string, c: any in fam.clips do
		if key ~= "fly" and key:sub(1, 5) ~= "idle_" then
			local x = table.clone(c)
			if two and (key:sub(1, 5) == "tell_" or key == "stun" or key == "dizzy") then
				x.tune = function(P: any, t: number, clip: string)
					if before then
						(before :: any)(P, t, clip)
					end
					color(P, t, clip)
					if name == "thing" or name == "blob" then
						upright(P, clip)
					end
					if shape == "doll" then
						fit(P, t, clip)
					end
				end
			end
			out.clips[key] = x
		end
	end
	for key: string, v: any in fam.base do
		out.base[key] = v
	end
	-- что есть у тела, но чего нет у двуногого (крылья, стрела, шея), стоит как у тела
	local base: Pose = table.clone(fam.base)
	for key, v in way.base do
		base[key] = v
	end
	local tune: Tune = if MAKE[name] then MAKE[name](fam.base, way, if shape == "doll" then nil else shape) else function() end
	if name == "beast" or name == "machine" then
		local was: Tune, mark = tune, if name == "beast" then Doll.beast(call, span) else Doll.car(call, span)
		tune = function(P: any, t: number, clip: string)
			was(P, t, clip)
			mark(P, t, clip)
		end
	end
	local own = way.clips
	if shape == "doll" then
		local was: Tune = tune
		tune = function(P: any, t: number, clip: string)
			was(P, t, clip)
			fit(P, t, clip)
		end
	elseif shape then
		own = table.clone(own)
		for key, c in Shape.clips(shape, way.pace, base) do
			own[key] = c
		end
		own.slash, own.bite, own.charge = own.jab, own.jab, own.slam
	end
	for key, c in own do
		if key ~= "kick2" then
			local x = table.clone(c)
			x.base, x.lag, x.tune, x.tracks = base, way.lag, tune, nil
			out.clips[key] = x
		end
	end
	return out
end

return Retarget
