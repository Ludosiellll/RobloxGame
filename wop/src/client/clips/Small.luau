--!strict
-- Предметы, шары, машины и змеи. Приёмы двуногого, смягчённые под тело без шеи, и свои движения там, где тело другое.
local Biped = require("./Biped") :: any
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi

-- hip, torso — во сколько раз слабее повороты
local function derive(own: { [string]: any }, hip: number, torso: number): any
	local fam: any = { base = table.clone(Biped.base), lag = table.clone(Biped.lag), clips = {} }
	for name, clip in Biped.clips do
		fam.clips[name] = table.clone(clip)
	end
	for name, v in own do
		fam.base[name] = v
	end
	fam.tune = function(P: any)
		for i = 1, 3 do
			P.hip[i] *= hip
			P.torso[i] *= torso
		end
		P.armR[2] *= (hip + torso) / 2 + 0.1 -- меньше разворот — меньше и поправка рукой
		P.armL[2] *= (hip + torso) / 2 + 0.1
	end
	return fam
end
local guardR, guardL = { -42, 0, 22 }, { -52, 0, -22 }

-- ==== предмет на ножках
local thing = derive({ hip = { 0, 8, 0, 0, -0.02, 0 }, torso = { 0, 4, 0 }, armR = guardR, armL = guardL, foreR = { -78, 0, 0 }, foreL = { -70, 0, 0 }, stepL = { 0, -6, 0, 0, 0, 0.12 }, stepR = { 0, 22, 0, 0.02, 0, -0.1 } }, 0.6, 0.5)
thing.clips.idle = { len = 1.8, loop = true, fn = function(t: number, P: any) -- пританцовывает всем телом
	local w = t / 0.9 * 2 * pi
	local a = sin(w / 2)
	P.hip[5] += abs(sin(w / 2 + 0.5)) * 0.035 - 0.03
	P.torso[3] += a * 4
	P.torso[1] += sin(w) * 1.5
	P.armR[1] += sin(w - 0.7) * 6
	P.armL[1] += sin(w + 0.7) * 6
end }
thing.live = function(t: number, P: any, clip: string)
	P.rotor[2] += if clip == "ko" then 0 else t * 700 % 360
end
local function waddle(len: number, long: number, tilt: number, lean: number, bob: number): any
	return { len = len, loop = true, fn = function(t: number, P: any)
		local w = t / len * 2 * pi
		for i, side in { "L", "R" } do
			local s, p = P["step" .. side], w + (i - 1) * pi
			local up = max(0, cos(p))
			s[1], s[2], s[5], s[6] = up * 26 - sin(p) * 16, 0, up * up * 0.16, sin(p) * long
			P["arm" .. side][1] = -20 + sin(p) * 40
		end
		P.hip[1], P.hip[2], P.hip[3], P.hip[5] = 0, sin(w) * 14, 0, abs(cos(w)) * bob - 0.03
		P.torso[1], P.torso[2], P.torso[3] = lean, 0, cos(w) * tilt
	end }
end
thing.clips.walk, thing.clips.run = waddle(0.6, 0.2, 16, 6, 0.06), waddle(0.36, 0.3, 14, 26, 0.1)
thing.clips.charge = { len = 1.0, hit = 0.46, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.76, "angry" } }, keys = { -- падает всем весом
	{ 0.24, "out", { root = { 0, 0, 0, 0, 0, -0.2 }, hip = { 0, 0, 0, 0, -0.06, -0.06 }, torso = { -34, 0, 0 }, armR = { 30, 0, 50 }, armL = { 30, 0, -50 }, stepR = { 0, 10, 0, 0, 0, -0.24 } } },
	{ 0.46, "in", { root = { 0, 0, 0, 0, 0.12, 0.9 }, hip = { 0, 0, 0, 0, 0, 0.1 }, torso = { 76, 0, 0 }, armR = { 70, 0, 40 }, armL = { 70, 0, -40 }, stepL = { 50, 0, 0, 0, 0.1, -0.3 }, stepR = { 50, 0, 0, 0, 0.1, -0.36 } } },
	{ 0.6, "settle", { torso = { 66, 0, 0 } } },
	{ 1.0, "io", rest = true },
} }

-- ==== шары, слизь, рыбы, осьминоги, насекомые: щупальца, лапки, плавники живут сами
local blob = derive({ hip = { 0, 6, 0, 0, 0, 0 }, torso = { 0, 4, 0 }, armR = guardR, armL = guardL, foreR = { -78, 0, 0 }, foreL = { -70, 0, 0 }, stepL = { 0, -6, 0, 0, 0, 0.08 }, stepR = { 0, 16, 0, 0.02, 0, -0.06 } }, 0.55, 0.55)
blob.live = function(t: number, P: any, clip: string)
	local dead = clip == "ko" or clip == "knockdown"
	local go = if clip == "walk" then 9 elseif clip == "run" then 16 else 0
	local mad = if clip:sub(1, 4) == "tell" then 2.2 elseif dead then 0 else 1
	for i = 1, 8 do
		local a = t * 2.4 * mad + go * t * 0.4 - i * 0.8
		P["ten" .. i][1] += sin(a) * 7 + (if dead then 24 else 0)
		P["tenb" .. i][1] += sin(a - 0.8) * 13
		P["tenc" .. i][1] += sin(a - 1.6) * 18
		P["ten" .. i][3] += cos(a * 0.7) * 6
	end
	for i, side in { "L", "R" } do
		local d = if i == 2 then 1 else -1
		for n = 1, 4 do -- лапки: через одну
			local s = P["step" .. side .. n]
			if go > 0 then
				local p = t * go + (n + i) % 2 * pi
				s[5] += max(0, cos(p)) * 0.16
				s[6] += sin(p) * 0.2
			elseif dead then
				s[5] += 0.5
				s[4] -= d * 0.45
			else
				s[5] += max(0, sin(t * 3 + n * 1.7 + i) - 0.9) * 0.6
			end
		end
		if not dead then
			P["wing" .. side][3] += d * sin(t * 44) * 26
			P["tip" .. side][3] += d * sin(t * 44 - 0.9) * 20
			P["fin" .. side][3] += d * sin(t * 5) * 14
			P["fin" .. side][2] += sin(t * 5 - 0.8) * 8
		end
	end
	-- попит: от удара пузыри вдавливаются парами по кругу, от слабого — половина; поднимаются, когда боец приходит в себя
	local pops = if clip == "hurt" then 4 elseif clip == "hurt_big" or dead or clip == "summon" then 8 else 0
	for i = 1, pops do
		local p = max(0, min(1, (t - i * 0.03) * 28))
		P["pop" .. i][6] -= (p * p * (3 - 2 * p)) * 0.21
	end
	P.tail1[2] += if dead then 0 else sin(t * (if go > 0 then 14 else 5)) * (if go > 0 then 26 else 13)
	for i = 1, 5 do
		P["sting" .. i][1] += sin(t * 2.2 - i * 0.5) * 3
	end
	P.claw[1] += max(0, sin(t * 6)) * 14
end
blob.clips.idle = { len = 2, loop = true, fn = function(t: number, P: any)
	local a = sin(t / 2 * 2 * pi)
	P.hip[5] += a * 0.05
	P.torso[1] += sin(t / 2 * 2 * pi - 0.8) * 3
	P.torso[3] += sin(t / 2 * 2 * pi + 0.6) * 3
	P.armR[1] += a * 6
	P.armL[1] += a * 5
end }
blob.clips.walk = { len = 0.5, loop = true, fn = function(t: number, P: any) -- прыг-прыг
	local w = t / 0.5 * 2 * pi
	local up = max(0, sin(w))
	P.root[5] = up * 0.16
	P.torso[1] = 8 - cos(w) * 8
	P.stepL[1], P.stepR[1] = up * 30, up * 30
end }
blob.clips.run = { len = 0.36, loop = true, fn = function(t: number, P: any)
	local w = t / 0.36 * 2 * pi
	local up = max(0, sin(w))
	P.root[5] = up * 0.22
	P.torso[1] = 20 - cos(w) * 10
	P.stepL[1], P.stepR[1] = up * 40, up * 40
	P.armR[1], P.armL[1] = 40, 40
end }
blob.clips.bite = { len = 0.76, hit = 0.32, mood = { { 0, "shout" }, { 0.32, "angry" } }, keys = {
	{ 0.2, "out", { root = { 0, 0, 0, 0, 0, -0.18 }, torso = { -30, 0, 0 }, head = { -20, 0, 0 }, jaw = { 30 } } },
	{ 0.32, "in", { root = { 0, 0, 0, 0, 0.12, 0.62 }, torso = { 30, 0, 0 }, head = { 14, 0, 0 }, jaw = { -6 }, armR = { 50, 0, 30 }, armL = { 50, 0, -30 } } },
	{ 0.42, "lin", { torso = { 30, 0, 16 } } },
	{ 0.52, "io", { torso = { 30, 0, -16 } } },
	{ 0.76, "io", rest = true },
} }

-- ==== машины: колёса, башня, винт
local machine = derive({ hip = { 0, 4, 0, 0, 0, 0 }, torso = { 0, 0, 0 }, armR = { -56, 0, 26 }, armL = { -66, 0, -26 }, foreR = { -66, 0, 0 }, foreL = { -58, 0, 0 }, boom1 = { -14, 0, 0 }, boom2 = { 16, 0, 0 }, boom3 = { 10, 0, 0 } }, 0.3, 0.3)
machine.live = function(t: number, P: any, clip: string)
	local dead = clip == "ko" or clip == "knockdown"
	if not dead then
		P.torso[5] += sin(t * 46) * 0.006 -- мотор
		P.torso[3] += sin(t * 31) * 0.35
		P.rotor[2] += t * 1500 % 360
		P.rotor2[1] += t * 1700 % 360
		P.prop[3] += t * 1600 % 360
	end
	local go = if clip == "walk" then 10 elseif clip == "run" then 17 else 0
	for i, side in { "L", "R" } do -- паучьи лапы под корпусом: через одну
		for n = 1, 4 do
			local s = P["step" .. side .. n]
			local p = t * (if go > 0 then go else 3) + (n + i) % 2 * pi
			s[5] += if dead then 0.5 elseif go > 0 then max(0, cos(p)) * 0.3 else max(0, sin(p + n) - 0.86) * 1.2
			s[6] += if go > 0 then sin(p) * 0.3 else 0
		end
	end
	P.turret[2] += if clip == "idle" then sin(t * 0.9) * 9 else 0
	P.boom1[1] += sin(t * 1.6) * 3
	P.boom2[1] += sin(t * 1.6 - 0.7) * 5
	P.boom3[1] += sin(t * 1.6 - 1.4) * 8
end
machine.clips.idle = { len = 2, loop = true, fn = function(t: number, P: any)
	local a = sin(t * pi)
	P.torso[1] += a * 1.2
	P.armR[1] += a * 6
	P.armL[1] += sin(t * pi - 0.8) * 6
end }
local function drive(len: number, turns: number, lean: number): any
	return { len = len, loop = true, fn = function(t: number, P: any)
		local w = t / len * 2 * pi
		P.wheel[1] = t / len * 360 * turns
		P.torso[1], P.torso[3], P.torso[5] = lean + sin(w) * 1.5, sin(w * 2) * 2.4, abs(sin(w * 2)) * 0.03
		P.armR[1], P.armL[1] = -30 + sin(w) * 20, -30 - sin(w) * 20
	end }
end
machine.clips.walk, machine.clips.run = drive(0.7, 1, -3), drive(0.5, 2, -8)
machine.clips.tell_hit = { len = 2, hold = true, mood = { { 0, "angry" } }, fn = function(t: number, P: any) -- буксует
	P.wheel[1] = t * 1400 % 360
	P.torso[4] = sin(t * 38) * 0.016
end, keys = {
	{ 0.12, "out", { hip = { 0, 0, 0, 0, 0, 0.05 } } },
	{ 0.42, "back", { hip = { 0, 14, 0, 0, 0, -0.26 }, torso = { -13, 10, 0 }, armR = { 40, 20, 34 }, foreR = { -110, 0, 0 }, armL = { -80, 0, -14 }, turret = { 0, -10, 0 }, boom1 = { -46, 0, 0 }, boom2 = { -30, 0, 0 }, boom3 = { -30, 0, 0 } } },
} }
machine.clips.charge = { len = 1.05, hit = 0.44, mood = { { 0, "angry" }, { 0.28, "shout" }, { 0.8, "angry" } }, fn = function(t: number, P: any)
	P.wheel[1] = if t < 0.24 then t * 1500 elseif t < 0.44 then 360 + (t - 0.24) * 1300 else 260
end, keys = {
	{ 0.24, "out", { root = { 0, 0, 0, 0, 0, -0.42 }, torso = { 6, 0, 0 } } },
	{ 0.44, "in", { root = { 0, 0, 0, 0, 0.02, 1.1 }, torso = { -16, 0, 0 }, armR = { 30, 0, 40 }, armL = { 30, 0, -40 } } },
	{ 0.5, "snap", { root = { 0, 0, 0, 0, 0.1, 1.14 }, torso = { 24, 0, 0, 0, 0.06, 0 } } },
	{ 0.74, "settle", { root = { 0, 0, 0, 0, 0, 0.9 }, torso = { 0, 0, 0 } } },
	{ 1.05, "io", rest = true },
} }
machine.clips.slam = { len = 1.15, hit = 0.56, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.86, "angry" } }, keys = { -- на дыбы и вниз
	{ 0.36, "out", { root = { 0, 0, 0, 0, 0.3, 0.16 }, hip = { -140, 0, 0, 0, 0.24, -0.1 }, armR = { -150, 0, 20 }, armL = { -150, 0, -20 }, boom1 = { -56, 0, 0 }, boom2 = { -40, 0, 0 } } },
	{ 0.46, "io", { root = { 0, 0, 0, 0, 0.36, 0.3 }, hip = { -150, 0, 0, 0, 0.26, -0.1 } } },
	{ 0.56, "in", { root = { 0, 0, 0, 0, 0, 0.6 }, hip = { 24, 0, 0, 0, 0, 0 }, torso = { 20, 0, 0, 0, -0.05, 0 }, armR = { -40, 0, 10 }, armL = { -40, 0, -10 }, foreR = { -10, 0, 0 }, foreL = { -10, 0, 0 }, boom1 = { 20, 0, 0 }, boom2 = { 14, 0, 0 } } },
	{ 0.8, "settle", { hip = { 0, 0, 0, 0, 0, 0 }, torso = { 6, 0, 0 } } },
	{ 1.15, "io", rest = true },
} }
machine.clips.shoot = { len = 0.8, hit = 0.26, mood = { { 0, "angry" }, { 0.22, "shout" }, { 0.5, "angry" } }, keys = {
	{ 0.2, "back", { turret = { 0, 0, 0 }, torso = { 6, 0, 0 }, armR = { -90, -10, 0 }, foreR = { -4, 0, 0 } } },
	{ 0.26, "in", { torso = { 8, 0, 0 } } },
	{ 0.32, "snap", { root = { 0, 0, 0, 0, 0, -0.22 }, torso = { -36, 0, 0 }, turret = { -4, 0, 0, 0, 0, -0.16 }, armR = { -118, -10, 0 } } },
	{ 0.56, "settle", { torso = { 6, 0, 0 }, turret = { 0, 0, 0 } } },
	{ 0.8, "io", rest = true },
} }
machine.clips.win1 = { len = 1.2, loop = true, mood = { { 0, "happy" } }, fn = function(t: number, P: any) -- крутит пончики
	P.root[2], P.torso[3], P.wheel[1] = t / 1.2 * 360, 26, t * 1200
	P.armR[1], P.armL[1], P.foreR[1], P.foreL[1] = -160, -160, -20 + sin(t * 20.944) * 14, -20 - sin(t * 20.944) * 14
end }

for name in table.clone(machine.clips) do -- машина стоит по-своему
	if name:sub(1, 5) == "idle_" then
		machine.clips[name] = nil
	end
end

-- ==== змеи: torso, chest, neck — поднятая часть, tail1… — хвост по земле
local S: { [string]: any } = {}
local base = { hip = { 0, 0, 0 }, torso = { 0, 0, 0 }, chest = { 0, 0, 0 }, neck = { 0, 0, 0 }, head = { 0, 0, 0 }, armR = guardR, armL = guardL, foreR = { -78, 0, 0 }, foreL = { -70, 0, 0 } }
local function live(t: number, P: any, clip: string)
	local dead = clip == "ko" or clip == "knockdown"
	local go = if clip == "walk" then 8 elseif clip == "run" then 14 else 1.6
	for i = 1, 7 do
		P["tail" .. i][2] += if dead then 14 else sin(t * go - i * 1.15) * 30 + (if i == 1 then 8 else 0)
	end
	if not dead then
		for i, n in { "torso", "chest", "neck", "head" } do
			for _, tag in { "", "2", "3" } do
				local v = P[n .. tag]
				local shift = if tag == "" then 0 else 1.7 * (tonumber(tag) :: number)
				v[3] += sin(t * (if go > 2 then go else 1.9) - i * 0.7 + shift) * (if n == "head" then -7 else 4)
				if tag ~= "" then
					local main = P[n]
					v[1] = main[1] * 0.8 + sin(t * 2 + shift) * 5
					v[2] = main[2] * 0.6
				end
			end
		end
		if clip == "idle" and t % 2.6 < 0.3 then
			P.jaw[1] += 12
		end
	end
end
S.idle = { len = 2.6, loop = true, fn = function(t: number, P: any)
	local a = sin(t / 2.6 * 2 * pi)
	P.torso[1] += a * 3
	P.chest[1] -= a * 5
	P.neck[1] += a * 2
end }
S.walk = { len = 0.785, loop = true, fn = function(_: number, P: any)
	P.torso[1], P.chest[1], P.head[1] = 8, -4, -4
end }
S.run = { len = 0.449, loop = true, fn = function(_: number, P: any)
	P.torso[1], P.chest[1], P.neck[1], P.head[1] = 26, 4, 4, -34
end }
S.tell_hit = { len = 2, hold = true, mood = { { 0, "angry" } }, fn = function(t: number, P: any)
	P.neck[3] += sin(t * 12) * 4
	P.jaw[1] += 8 + sin(t * 24) * 6
end, keys = {
	{ 0.12, "out", { torso = { 6, 0, 0 } } },
	{ 0.42, "back", { root = { 0, 0, 0, 0, 0, -0.1 }, torso = { -52, 0, 0 }, chest = { 22, 0, 0 }, neck = { 46, 0, 0 }, head = { -14, 0, 0 } } },
	{ 2, "lin", { torso = { -58, 0, 0 } } },
} }
S.tell_guard = { len = 2, hold = true, mood = { { 0, "scared" } }, keys = {
	{ 0.36, "back", { torso = { 20, 24, 0, 0, -0.03, 0 }, chest = { 14, 0, 0 }, neck = { 16, -20, 0 }, head = { -40, 0, 0 } } },
} }
S.tell_dodge = { len = 0.9, loop = true, mood = { { 0, "sly" } }, fn = function(t: number, P: any)
	local a = sin(t / 0.45 * 2 * pi)
	P.root[4] = a * 0.1
	P.torso[3], P.chest[3], P.neck[3], P.head[3] = a * 20, a * -24, a * -14, a * 18
end }
S.jab = { len = 0.66, hit = 0.22, mood = { { 0, "angry" }, { 0.12, "shout" }, { 0.26, "angry" } }, keys = { -- выпад
	{ 0.13, "out", { root = { 0, 0, 0, 0, 0, -0.08 }, torso = { -44, 0, 0 }, chest = { 20, 0, 0 }, neck = { 40, 0, 0 }, head = { -14, 0, 0 }, jaw = { 26 } } },
	{ 0.22, "in", { root = { 0, 0, 0, 0, 0, 0.44 }, torso = { 16, 0, 0 }, chest = { 32, 0, 0 }, neck = { 12, 0, 0 }, head = { -62, 0, 0 }, jaw = { -4 } } },
	{ 0.31, "lin", { root = { 0, 0, 0, 0, 0, 0.48 }, head = { -62, 0, 14 } } },
	{ 0.66, "io", rest = true },
} }
S.bite = { len = 0.84, hit = 0.3, mood = { { 0, "shout" }, { 0.32, "angry" } }, keys = {
	{ 0.2, "out", { root = { 0, 0, 0, 0, 0, -0.12 }, torso = { -56, 0, 0 }, chest = { 24, 0, 0 }, neck = { 46, 0, 0 }, head = { -16, 0, 0 }, jaw = { 34 } } },
	{ 0.3, "in", { root = { 0, 0, 0, 0, 0.04, 0.62 }, torso = { 20, 0, 0 }, chest = { 30, 0, 0 }, neck = { 14, 0, 0 }, head = { -66, 0, 0 }, jaw = { -6 } } },
	{ 0.4, "lin", { head = { -66, 0, 24 }, neck = { 16, 0, 14 } } },
	{ 0.5, "io", { head = { -66, 0, -24 }, neck = { 16, 0, -14 } } },
	{ 0.84, "io", rest = true },
} }
S.slam = { len = 1.1, hit = 0.52, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.8, "angry" } }, keys = { -- вытянулся и хлестнул сверху
	{ 0.34, "out", { root = { 0, 0, 0, 0, 0.1, 0 }, torso = { -44, 0, 0, 0, 0.14, 0 }, chest = { 14, 0, 0, 0, 0.1, 0 }, neck = { 4, 0, 0, 0, 0.1, 0 }, head = { 20, 0, 0 } } },
	{ 0.44, "io", { torso = { -54, 0, 0, 0, 0.16, 0 } } },
	{ 0.52, "in", { root = { 0, 0, 0, 0, 0, 0.4 }, torso = { 40, 0, 0 }, chest = { 40, 0, 0 }, neck = { 14, 0, 0 }, head = { -50, 0, 0 } } },
	{ 0.72, "settle", { torso = { 34, 0, 0 } } },
	{ 1.1, "io", rest = true },
} }
S.slash = { len = 0.9, hit = 0.4, mood = { { 0, "sly" }, { 0.3, "shout" }, { 0.6, "angry" } }, keys = { -- хвостом с разворота
	{ 0.14, "out", { root = { 0, 30, 0, 0, 0, 0 }, torso = { 20, 0, 0 } } },
	{ 0.4, "in", { root = { 0, -190, 0, 0, 0.05, 0.4 }, torso = { 30, 0, 0 }, tail1 = { -6, -20, 0 }, tail2 = { 0, -24, 0 }, tail3 = { 0, -20, 0 } } },
	{ 0.56, "out", { root = { 0, -320, 0, 0, 0, 0.3 } } },
	{ 0.9, "io", { root = { 0, -360, 0, 0, 0, 0 }, torso = { 0, 0, 0 }, tail1 = { 0, 0, 0 }, tail2 = { 0, 0, 0 }, tail3 = { 0, 0, 0 } } },
} }
S.charge = { len = 0.95, hit = 0.44, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.7, "angry" } }, keys = { -- пружиной
	{ 0.22, "out", { root = { 0, 0, 0, 0, 0, -0.2 }, torso = { 26, 0, 0, 0, -0.06, 0 }, chest = { 20, 0, 0 }, neck = { 10, 0, 0 }, head = { -50, 0, 0 } } },
	{ 0.44, "in", { root = { -14, 0, 0, 0, 0.5, 0.96 }, torso = { 34, 0, 0 }, chest = { 30, 0, 0 }, neck = { 14, 0, 0 }, head = { -60, 0, 0 } } },
	{ 0.62, "in", { root = { 0, 0, 0, 0, 0, 0.9 } } },
	{ 0.95, "io", rest = true },
} }
S.shoot = { len = 0.8, hit = 0.32, mood = { { 0, "angry" }, { 0.26, "shout" }, { 0.5, "angry" } }, keys = {
	{ 0.24, "out", { torso = { -34, 0, 0 }, chest = { -6, 0, 0 }, neck = { 20, 0, 0 }, head = { 0, 0, 0 } } },
	{ 0.32, "in", { torso = { 24, 0, 0 }, chest = { 14, 0, 0 }, neck = { 14, 0, 0 }, head = { -50, 0, 0 }, jaw = { 26 } } },
	{ 0.42, "snap", { root = { 0, 0, 0, 0, 0, -0.08 }, torso = { 4, 0, 0 }, head = { -20, 0, 0 }, jaw = { 12 } } },
	{ 0.8, "io", rest = true },
} }
S.guard = { len = 0.7, hit = 0.1, mood = { { 0, "scared" }, { 0.3, "angry" } }, keys = {
	{ 0.1, "snap", { torso = { 24, 30, 0, 0, -0.04, 0 }, chest = { 16, 0, 0 }, neck = { 18, -20, 0 }, head = { -46, 0, 0 } } },
	{ 0.18, "out", { root = { 0, 0, 0, 0, 0, -0.18 } } },
	{ 0.44, "settle", { root = { 0, 0, 0, 0, 0, -0.14 } } },
	{ 0.7, "io", rest = true },
} }
S.dodge = { len = 0.62, hit = 0.18, mood = { { 0, "scared" }, { 0.2, "sly" } }, keys = {
	{ 0.18, "out", { root = { 0, 0, 0, -0.6, 0.04, -0.1 }, torso = { 0, 0, 40 }, chest = { 0, 0, -30 }, neck = { 0, 0, -24 }, head = { 0, 0, 20 } } },
	{ 0.36, "settle", { root = { 0, 0, 0, -0.64, 0, -0.1 }, torso = { 0, 0, -10 }, chest = { 0, 0, 8 } } },
	{ 0.62, "io", rest = true },
} }
S.hurt = { len = 0.5, mood = { { 0, "hurt" }, { 0.4, "angry" } }, keys = {
	{ 0.06, "snap", { root = { 0, 0, 0, 0, 0, -0.16 }, torso = { -40, 10, 0 }, chest = { -10, 0, 14 }, neck = { 20, 0, 10 }, head = { -30, 20, 0 } } },
	{ 0.24, "settle", { torso = { 10, 0, 0 }, chest = { 4, 0, -8 }, neck = { 0, 0, 0 }, head = { 0, 0, 0 } } },
	{ 0.5, "io", rest = true },
} }
S.hurt_big = { len = 0.9, mood = { { 0, "hurt" }, { 0.74, "angry" } }, keys = {
	{ 0.08, "snap", { root = { -12, 0, 0, 0, 0.16, -0.4 }, torso = { -70, 0, 0 }, chest = { -20, 0, 20 }, neck = { 10, 0, 20 }, head = { -30, 0, 20 } } },
	{ 0.32, "in", { root = { 0, 0, 0, 0, 0, -0.64 }, torso = { 34, 0, 0 }, chest = { 14, 0, -14 }, neck = { 10, 0, -14 }, head = { 0, 0, -14 } } },
	{ 0.9, "settle", rest = true },
} }
S.knockdown = { len = 0.7, hold = true, mood = { { 0, "hurt" }, { 0.4, "dizzy" } }, keys = {
	{ 0.12, "out", { root = { 0, 0, 0, 0, 0.1, -0.4 }, torso = { -60, 0, 0 }, chest = { -20, 0, 0 } } },
	{ 0.36, "in", { root = { 0, 0, 0, 0, 0, -0.7 }, torso = { 44, 30, 0 }, chest = { 46, 0, 0 }, neck = { 16, 0, 20 }, head = { -30, 0, 60 } } },
	{ 0.6, "settle", { torso = { 46, 30, 0 } } },
} }
S.ko = { len = 1.1, hold = true, mood = { { 0, "hurt" }, { 0.5, "dizzy" }, { 0.8, "dead" } }, keys = {
	{ 0.12, "snap", { torso = { -50, 0, 0 }, chest = { -16, 0, 0 }, head = { -30, 0, 0 } } },
	{ 0.4, "io", { torso = { -20, 0, 26 }, chest = { 0, 0, 20 }, neck = { 0, 0, 20 }, head = { 0, 0, 20 } } },
	{ 0.66, "in", { torso = { 46, 40, 0 }, chest = { 46, 0, 0 }, neck = { 14, 0, 26 }, head = { -26, 0, 90 } } },
	{ 0.76, "out", { torso = { 38, 40, 0 } } },
	{ 0.9, "in", { torso = { 46, 40, 0 } } },
	{ 1.1, "lin", { jaw = { 16 } } },
} }
S.dizzy = { len = 1.7, loop = true, mood = { { 0, "dizzy" } }, fn = function(t: number, P: any)
	local w = t / 1.7 * 2 * pi
	for i, n in { "torso", "chest", "neck", "head" } do
		P[n][1], P[n][3] = cos(w - i * 0.5) * 12, sin(w - i * 0.5) * 16
	end
end }
S.born = { len = 1.0, mood = { { 0, "blink" }, { 0.44, "shout" }, { 0.8, "angry" } }, keys = {
	{ 0, "lin", { torso = { 44, 0, 0 }, chest = { 40, 0, 0 }, neck = { 20, 0, 0 }, head = { -30, 0, 0 } } },
	{ 0.3, "io", { torso = { 46, 0, 0 } } },
	{ 0.52, "out", { root = { 0, 0, 0, 0, 0.2, 0 }, torso = { -40, 0, 0, 0, 0.08, 0 }, chest = { 14, 0, 0 }, neck = { 4, 0, 0 }, head = { 10, 0, 0 }, jaw = { 20 } } },
	{ 1.0, "settle", rest = true },
} }
S.win1 = { len = 1.2, loop = true, mood = { { 0, "happy" } }, fn = function(t: number, P: any) -- кобра под дудочку
	local w = t / 1.2 * 2 * pi
	P.root[2] = sin(w) * 20
	P.torso[1], P.torso[3], P.chest[3], P.neck[3], P.head[3] = -30, sin(w) * 22, sin(w - 0.8) * 24, sin(w - 1.6) * 20, sin(w - 2.2) * -20
	P.chest[1], P.jaw[1] = 14, abs(sin(w)) * 12
end }

return { blob = blob, thing = thing, machine = machine, serpent = { base = base, lag = { chest = 0.012, neck = 0.024, head = 0.036, jaw = 0.03, tail1 = 0.02, tail2 = 0.04, tail3 = 0.06 }, clips = S, live = live } } :: any
