--!strict
-- Поза пары: наездник сидит и бьёт сам, верховой бежит под ним, падает и радуется вместе с ним. Чистая функция, чертёж пары — shared/rig/Ride.
local Anim = require("./Anim")
local Face = require("./Face")

type Pose = { [string]: { number } }
local Ride = {}
local sin, abs, max, min, clamp, pi = math.sin, math.abs, math.max, math.min, math.clamp, math.pi

-- эти клипы верховой играет сам; под ударами наездника он скачет, под замахом стоит
local OWN: { [string]: boolean } = {}
for x in ("hurt hurt_big knockdown getup stun dizzy ko lose sleep dance win1 win2 win3 born glitch taunt guard dodge jailbreak hug"):gmatch("%S+") do
	OWN[x] = true
end
local FALL: { [string]: number } = { ko = 1, knockdown = 0.8, getup = 0.8, sleep = 0.7, hurt_big = 0.7 }

local function put(pose: Pose, name: string): { number }
	local v = pose[name]
	if not v then
		v = { 0, 0, 0, 0, 0, 0 }
		pose[name] = v
	end
	return v
end
local function set(pose: Pose, name: string, from: { number }, k: number)
	local v = put(pose, name)
	for i = 1, 6 do
		v[i] += ((from[i] or 0) - v[i]) * k
	end
end
local function turn(pose: Pose, name: string, x: number, y: number, z: number)
	local v = put(pose, name)
	v[1], v[2], v[3] = x, y, z
end

export type Go = { speed: number?, phase: number?, dist: number?, time: number? }

-- вещь: колёса катятся на путь dist, летающая висит и покачивается
local function thing(U: any, S: Pose, clip: string, t: number, len: number, o: Go, dist: number)
	local s, time = min(1.6, o.speed or 0), o.time or t
	for _, v in S do
		for i = 1, 6 do
			v[i] = 0
		end
	end
	local body, root = put(S, "body"), put(S, "root")
	body[1] = -s * 3
	if U.fly then
		body[5] = sin(time * 2.1) * 0.05
		body[3] = sin(time * 1.4) * 3
		body[1] += s * 7 + sin(time * 1.7) * 1.5
		for i, name in { "front", "back" } do -- ковёр идёт волной
			put(S, name)[1] = sin(time * 4 + i * 1.7) * 11 - (if i == 1 then 6 else 0)
		end
		local f = put(S, "flame")
		f[3], f[6] = time * 700 % 360, sin(time * 47) * 0.05
	else
		body[5] = abs(sin(time * 9)) * 0.012 * (0.4 + s)
	end
	put(S, "wheel")[1] = dist / 0.4 * 57.3 % 360
	put(S, "pedals")[1] = dist / 0.8 * 57.3 % 360
	if clip == "ko" or clip == "knockdown" then
		local k = clamp((t / len - 0.2) / 0.4, 0, 1)
		root[3] = -66 * k * k
		root[5] = 0.1 * k
		body[5] -= (if U.fly then U.high / U.k * 0.5 else 0) * k
	elseif clip == "getup" then
		root[3] = -66 * (1 - clamp(t / len / 0.7, 0, 1))
	elseif clip:sub(1, 3) == "win" or clip == "dance" or clip == "taunt" then -- на заднем колесе
		body[1] -= 6 + 6 * abs(sin(t * 4))
		root[5] = abs(sin(t * 5)) * 0.1
	end
end

-- pose — поза наездника из Anim.sample для clip в секунду t; досаживает его в седло и дописывает позу верхового.
-- o: speed — скорость шага, phase — доля шага, dist — пройденный путь, time — часы бойца.
function Ride.pose(R: any, clip: string, t: number, pose: Pose, o: Go?): Pose
	local U = R.under
	if not U then
		return pose
	end
	local go: Go = o or {}
	local info = Anim.info(R.family, clip)
	local still = clip:sub(1, 4) == "idle" or clip == "walk" or clip == "run" or clip == "fly"
	local fall = FALL[clip] or 0
	-- выпад и прыжок наездника достаются верховому: пара летит вперёд вместе
	local root, hip, torso = put(pose, "root"), put(pose, "hip"), put(pose, "torso")
	local dx, dy, dz = root[4] + hip[4], max(0, root[5] + max(0, hip[5])) * 0.6, root[6] + hip[6]
	if still or fall > 0 then
		dx, dy, dz = 0, 0, if fall > 0 then dz * 0.5 else 0
	end
	local S: Pose = U.S or {}
	U.S = S
	local time = go.time or t
	if U.thing then
		thing(U, S, clip, t, info.len, go, (go.dist or 0) + dz)
	else
		local fam: string = U.family
		if OWN[clip] then
			local own = Anim.info(fam, clip)
			Anim.sample(fam, clip, if own.loop then t else t / info.len * own.len, S)
		elseif info.hit > 0 and clip:sub(1, 4) ~= "tell" then -- удар: разбег до цели и назад
			Anim.sample(fam, "run", t * 1.15, S)
		else
			local rest = if U.fly and Anim.info(fam, "fly").name == "fly" then "fly" else "idle"
			local s = go.speed or 0
			if s > 0.03 then
				U.A, U.B = U.A or {}, U.B or {}
				local step = if s > 1.4 then "run" else "walk"
				Anim.mix(Anim.sample(fam, rest, time, U.A), Anim.sample(fam, step, (go.phase or t) * Anim.info(fam, step).len, U.B), min(1, s * 1.4), S)
			else
				Anim.sample(fam, rest, time, S)
			end
		end
		local mood = Anim.mood(fam, clip, t) or U.R.mood
		Face.apply(U.R, S, Anim.face(if OWN[clip] then mood else U.R.mood) :: any, 0, 0)
	end
	local mr = put(S, "root")
	mr[4] += dx / U.k
	mr[5] += dy / U.k
	mr[6] += dz / U.k
	for name, v in S do
		local key = U.names[name]
		if not key then
			key = "m:" .. name
			U.names[name] = key
		end
		local to = put(pose, key)
		for i = 1, 6 do
			to[i] = v[i]
		end
	end
	put(pose, "m:follow")[1] = max(0.45, if fall == 1 and not U.thing then 0.86 else fall)

	-- наездник: корень на месте, таз только качается
	local calm = 1 - fall
	for i, lim in { 24, 40, 20 } do
		root[i] = clamp(root[i], -lim, lim) * (if fall > 0 then 0.35 else 0.6)
		hip[i] = clamp(hip[i], -lim, lim) * (0.35 + 0.65 * calm)
	end
	for i = 4, 6 do
		root[i], hip[i] = 0, clamp(hip[i], -0.06, 0.06)
	end
	if fall > 0 then -- обмяк, а не лёг отдельно от седла
		torso[1] = clamp(torso[1], -20, 38)
	end
	for name, v in U.set do
		if name == "reachL" or name == "reachR" then
			if still then
				local side = name:sub(6)
				turn(pose, "arm" .. side, v[1], 0, v[3])
				turn(pose, "fore" .. side, v[4], 0, 0)
				turn(pose, "hand" .. side, 0, 0, 0)
			end
		else
			local own = put(pose, name)
			local x, y, z = own[1], own[2], own[3]
			set(pose, name, v, 1)
			own[1] += clamp(x, -20, 20) * 0.6
			own[2] += clamp(y, -30, 30) * 0.6
			own[3] += clamp(z, -20, 20) * 0.6
		end
	end
	if still and (U.set.reachL or U.set.reachR) then
		local a = sin(time * 2.6)
		turn(pose, "hip", 0, 0, 0)
		turn(pose, "torso", U.lean + a * 1.2, 0, sin(time * 1.3) * 1.5)
		turn(pose, "head", -U.lean - a, 0, sin(time * 1.3 - 0.8) * 3)
	elseif still and R.index.torso and U.turn == nil and not U.set.hip then
		put(pose, "hip")[2] *= 0.3
	end
	if U.turn and R.index.head then -- боком на доске: лицом к врагу
		local head = put(pose, "head")
		torso[2] += 26
		head[2] += 46
	end
	for name, v in U.step do
		local to = put(pose, name)
		for i = 1, 6 do
			to[i] = v[i]
		end
	end
	-- самокат: правая нога отталкивается
	local s = go.speed or 0
	if U.thing == "scooter" and s > 0.05 and #R.legs == 2 then
		local a = (go.phase or t) * 2 * pi
		local v, push = put(pose, R.legs[2].step), min(1, s)
		v[4] += 0.18 * push
		v[5] += (max(0, sin(a)) * 0.22 - 0.24) * push
		v[6] += math.cos(a) * 0.36 * push
		v[1] = max(0, -sin(a)) * 20
	elseif U.thing == "bike" then
		local a = put(S, "pedals")[1] / 57.3
		for _, l in R.legs do
			local v, w = put(pose, l.step), a + (if l.rest.X > 0 then 0 else pi)
			v[5] += (math.cos(w) + 1) * 0.12
			v[6] += sin(w) * 0.17
			v[1] = 0
		end
	end
	return pose
end

return Ride
