--!strict
-- Двуногий. Углы: rx вперёд-вниз у туловища +, рука вперёд-вверх −; ry — разворот, замах правой рукой +; rz у правой руки + наружу.
-- step — стопа от своего места: { носок, разворот, наклон, x, y, z }. root несёт всё вместе со стопами, hip — только тело.
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
type Pose = { [string]: { number } }

local base: Pose = {
	hip = { 0, 14, 0, 0, -0.045, 0 }, torso = { 7, 8, 0 }, head = { -5, -20, 0 },
	armR = { -28, 6, 16 }, foreR = { -92, 0, 0 }, handR = { 0, 0, 0 }, armL = { -46, -8, -14 }, foreL = { -84, 0, 0 }, handL = { 0, 0, 0 },
	stepL = { 0, -4, 0, 0, 0, 0.17 }, stepR = { 0, 30, 0, 0.02, 0, -0.17 },
}
local lag = { foreR = 0.012, handR = 0.03, foreL = 0.015, handL = 0.03, head = 0.03, tail1 = 0.03, tail2 = 0.06, tail3 = 0.09, tail4 = 0.12, jaw = 0.02, tipL = 0.05, tipR = 0.05 }

local C: { [string]: any } = {}

C.idle = { len = 2.4, loop = true, fn = function(t: number, P: any)
	local a = sin(t / 2.4 * 2 * pi)
	local b = sin(t / 2.4 * 2 * pi - 0.9)
	P.hip[5] += -0.018 + a * 0.018
	P.hip[4] += b * 0.022
	P.torso[1] += a * 1.8
	P.torso[3] += b * 1.5
	P.armR[1] += b * 4
	P.armL[1] += b * 5
	P.foreR[1] -= a * 5
	P.foreL[1] -= a * 6
	P.head[1] -= a * 1.6
	P.head[3] += b * 2
end }

-- ==== стойки: как боец стоит, пока ничего не делает (R.stance из data/Looks). Обычная боевая — сам idle
local function set(P: any, name: string, x: number, y: number, z: number)
	local v = P[name]
	v[1], v[2], v[3] = x, y, z
end
local function feet(P: any, wide: number, long: number, turn: number)
	local l, r = P.stepL, P.stepR
	l[2], l[4], l[6], r[2], r[4], r[6] = -turn, -wide, long, turn, wide, -long
end
local function stand(name: string, len: number, fn: (number, any) -> ())
	C["idle_" .. name] = { len = len, loop = true, fn = function(t: number, P: any)
		fn(t / len * 2 * pi, P)
	end }
end
stand("boast", 3, function(w, P) -- хвастун: рука в бок, вторая играет бицепсом
	local pump = max(0, sin(w * 2)) ^ 2
	P.hip[2], P.hip[4], P.hip[5] = 4, 0.03, -0.01
	set(P, "torso", -9 - pump * 5, 4 + sin(w) * 5, 3)
	set(P, "head", -2, 16 + sin(w) * 14, -5 - pump * 6)
	set(P, "armL", 8, 0, -50)
	set(P, "foreL", -26, 0, 96)
	set(P, "armR", -6, 0, 84 + pump * 10)
	set(P, "foreR", 0, 0, 84 + pump * 34)
	feet(P, 0.07, 0.04, 20)
end)
stand("slouch", 3.6, function(w, P) -- сутулый: руки висят, голова впереди
	local a = sin(w)
	P.hip[2], P.hip[5], P.hip[6] = 0, -0.075 + a * 0.012, -0.05
	set(P, "torso", 31 + a * 2, sin(w - 0.6) * 4, sin(w) * 2)
	set(P, "head", -12 - a * 3, 0, 8 + sin(w - 0.8) * 3)
	set(P, "armR", -36 + sin(w - 0.7) * 6, 0, 4)
	set(P, "armL", -34 + sin(w - 1.1) * 6, 0, -4)
	set(P, "foreR", -6, 0, 0)
	set(P, "foreL", -8, 0, 0)
	feet(P, 0, 0.03, -4)
end)
stand("stately", 4, function(w, P) -- важный: руки за спиной, подбородок вверх, носок постукивает
	local a = sin(w)
	P.hip[2], P.hip[5] = 0, a * 0.008
	set(P, "torso", -7 + a * 1.5, a * 2, 0)
	set(P, "head", -7, sin(w - 0.5) * 12, 0)
	set(P, "armR", 34, 0, 20)
	set(P, "armL", 34, 0, -20)
	set(P, "foreR", -8, 0, -74)
	set(P, "foreL", -8, 0, 74)
	feet(P, 0.01, 0, 26)
	P.stepR[1] = -max(0, sin(w * 4)) * 14
	P.stepR[6] = 0.08
end)
stand("bounce", 0.9, function(w, P) -- прыгучий: скачет с ноги на ногу
	local up = abs(sin(w))
	local a = sin(w)
	P.root[5] = up * 0.13
	P.hip[2], P.hip[3], P.hip[5] = a * 10, a * -4, -0.1 * (1 - up)
	set(P, "torso", 8 - up * 6, a * -8, a * 6)
	set(P, "head", -6 + up * 4, 0, a * -9)
	set(P, "armR", -30 - a * 26, 0, 34 + up * 12)
	set(P, "armL", -30 + a * 26, 0, -34 - up * 12)
	set(P, "foreR", -86, 0, 0)
	set(P, "foreL", -86, 0, 0)
	feet(P, 0.03, 0, 10)
	P.stepR[1], P.stepL[1] = up * 24, up * 24
	P.stepR[5], P.stepL[5] = max(0, a) * 0.12, max(0, -a) * 0.12
end)
stand("sneak", 3.2, function(w, P) -- крадущийся: присел, когти впереди, озирается
	local a = sin(w)
	P.hip[2], P.hip[4], P.hip[5] = 8, a * 0.07, -0.19 + abs(a) * 0.03
	set(P, "torso", 40, a * 8, a * -4)
	set(P, "head", -34, sin(w - 0.7) * 26, 6)
	set(P, "armR", -84 + a * 7, -8, 16)
	set(P, "armL", -78 - a * 7, 8, -16)
	set(P, "foreR", -58 - a * 14, 0, 0)
	set(P, "foreL", -66 + a * 14, 0, 0)
	set(P, "handR", 34 + a * 16, 0, 0)
	set(P, "handL", 34 - a * 16, 0, 0)
	feet(P, 0.08, 0.16, 16)
	P.stepL[1], P.stepR[1] = 14, 24
end)
stand("flail", 1.2, function(w, P) -- безумный: дёргается, руки над головой
	local a, b = sin(w), sin(w * 2)
	P.hip[2], P.hip[3], P.hip[5] = a * 14, a * 6, -0.05 + abs(b) * 0.03
	set(P, "torso", 4 + b * 4, a * -10, a * -10)
	set(P, "head", -4, a * 16, 16 + b * 10)
	set(P, "armR", -26, 0, 116 + b * 14)
	set(P, "armL", -26, 0, -104 + a * 18)
	set(P, "foreR", 0, 0, 46 - a * 26)
	set(P, "foreL", 0, 0, -52 - b * 24)
	feet(P, 0.09, 0, 18)
end)
stand("shrink", 2, function(w, P) -- испуганный: сжался, кулаки у рта, колени внутрь
	local a, z = sin(w), sin(w * 12)
	P.hip[2], P.hip[4], P.hip[5], P.hip[6] = 0, z * 0.006, -0.11 + a * 0.01, -0.06
	set(P, "torso", 15 + a * 2, z * 0.8, 0)
	set(P, "head", 4, sin(w) * 18, z * 1.5)
	set(P, "armR", -66 + z, -30, -4)
	set(P, "armL", -66 - z, 30, 4)
	set(P, "foreR", -112, 0, 0)
	set(P, "foreL", -112, 0, 0)
	feet(P, -0.04, 0, -24)
end)
stand("hang", 3, function(w, P) -- руки вперёд, кисти висят
	local a = sin(w)
	P.hip[2], P.hip[5] = a * 4, -0.02
	set(P, "torso", 7, a * 5, sin(w - 0.6) * 5)
	set(P, "head", 4, 0, 15 + a * 6)
	set(P, "armR", -84 + a * 7, 0, 3)
	set(P, "armL", -72 - a * 7, 0, -3)
	set(P, "foreR", -8, 0, 0)
	set(P, "foreL", -14, 0, 0)
	set(P, "handR", 48, 0, 0)
	set(P, "handL", 48, 0, 0)
	feet(P, 0, 0.05, 6)
end)
stand("ballet", 5, function(w, P) -- на носке, руки кольцом, в конце — оборот
	local t = w / (2 * pi)
	local turn = math.clamp((t - 0.74) / 0.22, 0, 1)
	P.root[2] = turn * turn * (3 - 2 * turn) * 360
	P.hip[2], P.hip[5] = 0, 0.1 + sin(w * 2) * 0.012
	set(P, "torso", -4, 0, sin(w) * 3)
	set(P, "head", -4, 0, sin(w) * 7)
	set(P, "armR", -10, 0, 142)
	set(P, "armL", -10, 0, -142)
	set(P, "foreR", 0, 0, 50)
	set(P, "foreL", 0, 0, -50)
	P.stepL[1], P.stepL[4], P.stepL[5], P.stepL[6] = 34, 0.14, 0.08, 0
	P.stepR[1], P.stepR[2], P.stepR[4], P.stepR[5], P.stepR[6] = 30, 70, 0.06, 0.46, 0.04
end)
stand("skate", 2.6, function(w, P) -- боком на доске, руки ловят равновесие
	local a = sin(w)
	P.hip[2], P.hip[5] = 58, -0.13 + a * 0.02
	set(P, "torso", 14, 4, a * 5)
	set(P, "head", -8, -50, a * 5)
	set(P, "armR", 6, 0, 70 + a * 10)
	set(P, "armL", -8, 0, -58 + a * 12)
	set(P, "foreR", -24, 0, 0)
	set(P, "foreL", -30, 0, 0)
	P.stepL[2], P.stepL[4], P.stepL[6] = 74, 0.15, 0.34
	P.stepR[2], P.stepR[4], P.stepR[6] = 66, -0.15, -0.34
end)

local function stride(len: number, long: number, lift: number, bob: number, lean: number, swing: number, crouch: number): any
	return { len = len, loop = true, fn = function(t: number, P: any)
		local w = t / len * 2 * pi
		for i, side in { "L", "R" } do
			local p = w + (if i == 1 then 0 else pi)
			local s = P["step" .. side]
			local up = max(0, cos(p))
			s[1] = sin(p) * -18 + up * 26 -- носок вверх впереди, вниз сзади
			s[2] = 0
			s[4] = 0
			s[5] = up * up * lift
			s[6] = sin(p) * long
			local arm, fore = P["arm" .. side], P["fore" .. side]
			local d = if i == 1 then -1 else 1
			arm[1] = -18 + sin(p) * swing
			arm[2] = 0
			arm[3] = d * 12
			fore[1] = -62 - max(0, -sin(p)) * 34
		end
		P.hip[1] = lean * 0.3
		P.hip[2] = sin(w) * -10
		P.hip[3] = cos(w) * 3
		P.hip[5] = -crouch + abs(cos(w)) * bob
		P.torso[1] = lean
		P.torso[2] = sin(w) * 16
		P.torso[3] = cos(w) * -3
		P.head[1] = -lean * 0.9 + sin(2 * w) * 2
		P.head[2] = sin(w) * -7
	end }
end
C.walk = stride(0.72, 0.34, 0.16, 0.05, 8, 34, 0.07)
C.run = stride(0.46, 0.58, 0.3, 0.12, 20, 62, 0.12)

-- ==== замахи: ждут приказа, поэтому дышат на месте
local function breath(speed: number, k: number): (number, any) -> ()
	return function(t: number, P: any)
		local a = sin(t * speed)
		P.torso[1] += a * k
		P.hip[5] += a * 0.008 * k
		P.armR[1] += a * k * 0.8
		P.head[1] -= a * k * 0.6
	end
end
C.tell_hit = { len = 2, hold = true, mood = { { 0, "angry" } }, fn = breath(9, 1.6), keys = {
	{ 0.12, "out", { hip = { 0, 4, 0, 0, 0.02, 0.04 }, torso = { 2, -8, 0 } } },
	{ 0.42, "back", { hip = { 0, 40, 0, 0, -0.17, -0.16 }, torso = { 6, 42, -8 }, head = { 4, -74, 6 }, armR = { 48, 24, 34 }, foreR = { -118 }, handR = { 14 }, armL = { -74, -30, -6 }, foreL = { -38 }, stepR = { 0, 46, 0, 0.06, 0, -0.42 }, stepL = { 0, 0, 0, 0, 0, 0.24 } } },
	{ 2, "lin", { torso = { 9, 48, -9 }, armR = { 56, 26, 38 } } },
} }
C.tell_guard = { len = 2, hold = true, mood = { { 0, "scared" } }, fn = breath(16, 0.8), keys = {
	{ 0.1, "out", { hip = { 0, 6, 0, 0, 0.03, 0 }, torso = { -8, 0, 0 } } },
	{ 0.36, "back", { hip = { 6, 0, 0, 0, -0.2, -0.08 }, torso = { 24, 0, 0 }, head = { 8, 0, 0 }, armR = { -76, -34, 4 }, foreR = { -112 }, armL = { -86, 34, -4 }, foreL = { -106 }, handR = { 0, 0, 0 }, stepR = { 0, 24, 0, 0.12, 0, -0.1 }, stepL = { 0, -24, 0, -0.12, 0, 0.1 } } },
} }
C.tell_dodge = { len = 1.2, hold = false, loop = true, mood = { { 0, "sly" } }, fn = function(t: number, P: any)
	local w = t / 0.6 * 2 * pi
	local a, b = sin(w), abs(cos(w))
	P.hip[2], P.hip[4], P.hip[5] = 0, a * 0.2, -0.2 + b * 0.09
	P.hip[3] = a * -7
	P.torso[1], P.torso[2], P.torso[3] = 20, a * -12, a * -13
	P.head[1], P.head[2], P.head[3] = -12, 0, a * 14
	local r, l = P.armR, P.armL
	r[1], r[3], l[1], l[3] = -34 - a * 12, 34, -34 + a * 12, -34
	P.foreR[1], P.foreL[1] = -74, -74
	local sl, sr = P.stepL, P.stepR
	sl[2], sl[4], sl[5], sl[6] = -22, -0.2, max(0, a) * 0.1, 0.04
	sr[2], sr[4], sr[5], sr[6] = 22, 0.2, max(0, -a) * 0.1, 0.04
end }

-- ==== удары. hit — касание; после него пара кадров задержки, перелёт и возврат в стойку
C.jab = { len = 0.62, hit = 0.2, mood = { { 0, "angry" }, { 0.14, "shout" }, { 0.45, "angry" } }, keys = {
	{ 0.12, "out", { root = { 0, 0, 0, 0, 0, -0.06 }, hip = { 0, 44, 0, 0, -0.13, -0.12 }, torso = { 0, 34, -6 }, head = { 0, -66, 0 }, armR = { 34, 20, 26 }, foreR = { -128 }, armL = { -70, -20, -8 }, foreL = { -60 } } },
	{ 0.2, "in", { root = { 0, 0, 0, 0, 0, 0.5 }, hip = { 6, -34, 0, 0, -0.14, 0.2 }, torso = { 14, -38, 4 }, head = { -8, 58, 0 }, armR = { -90, 66, 0 }, foreR = { -4 }, handR = { 0 }, armL = { 24, 0, -26 }, foreL = { -112 }, stepL = { 0, 0, 0, 0, 0, 0.42 }, stepR = { 34, 20, 0, 0.02, 0.1, -0.44 } } },
	{ 0.29, "lin", { root = { 0, 0, 0, 0, 0, 0.54 }, torso = { 16, -42, 4 }, armR = { -90, 72, 0 } } },
	{ 0.62, "io", rest = true },
} }
C.slash = { len = 0.82, hit = 0.34, mood = { { 0, "angry" }, { 0.26, "shout" }, { 0.6, "angry" } }, keys = {
	{ 0.24, "out", { root = { 0, 0, 0, 0, 0, -0.1 }, hip = { 0, 42, 0, 0, -0.12, -0.12 }, torso = { -4, 52, -10 }, head = { 0, -78, 4 }, armR = { -128, 70, 10 }, foreR = { -74 }, handR = { 10 }, armL = { -66, -20, -10 }, foreL = { -50 }, stepR = { 0, 40, 0, 0.05, 0, -0.32 } } },
	{ 0.34, "in", { root = { 0, 0, 0, 0, 0, 0.46 }, hip = { 6, -26, 0, 0, -0.2, 0.16 }, torso = { 22, -30, 8 }, head = { -14, 48, 0 }, armR = { -74, 48, 8 }, foreR = { -12 }, handR = { 70 }, armL = { 30, 0, -40 }, foreL = { -70 }, stepL = { 0, 0, 0, 0, 0, 0.44 }, stepR = { 34, 20, 0, 0, 0.1, -0.42 } } },
	{ 0.44, "out", { hip = { 6, -44, 0, 0, -0.22, 0.18 }, torso = { 26, -50, 12 }, armR = { -46, -10, 0 }, foreR = { -20 }, handR = { 78 } } },
	{ 0.56, "lin", { torso = { 26, -60, 12 }, armR = { -40, -20, 0 } } },
	{ 0.82, "io", rest = true },
} }
C.slam = { len = 1.15, hit = 0.52, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.8, "angry" } }, keys = {
	{ 0.16, "out", { hip = { 0, 0, 0, 0, -0.26, 0 }, torso = { 26, 0, 0 }, head = { -14, 0, 0 }, armR = { 10, 0, 16 }, foreR = { -60 }, armL = { 10, 0, -16 }, foreL = { -60 }, stepL = { 0, -8, 0, 0, 0, 0.08 }, stepR = { 0, 8, 0, 0, 0, -0.08 } } },
	{ 0.36, "out", { root = { 0, 0, 0, 0, 0.62, 0.24 }, hip = { -6, 0, 0, 0, 0.0, 0 }, torso = { -26, 0, 0 }, head = { 24, 0, 0 }, armR = { -178, 0, 8 }, foreR = { -56 }, handR = { -8 }, armL = { -178, 0, -8 }, foreL = { -56 }, handL = { -8 }, stepL = { 46, -6, 0, 0, 0.18, -0.24 }, stepR = { 50, 8, 0, 0, 0.26, -0.34 } } },
	{ 0.44, "io", { root = { 0, 0, 0, 0, 0.66, 0.4 }, torso = { -30, 0, 0 } } },
	{ 0.52, "in", { root = { 0, 0, 0, 0, 0, 0.62 }, hip = { 12, 0, 0, 0, -0.34, 0 }, torso = { 46, 0, 0 }, head = { -30, 0, 0 }, armR = { -48, -10, 4 }, foreR = { -8 }, handR = { 58 }, armL = { -48, 10, -4 }, foreL = { -8 }, handL = { 40 }, stepL = { 0, -14, 0, -0.08, 0, 0.14 }, stepR = { 0, 14, 0, 0.08, 0, -0.06 } } },
	{ 0.72, "settle", { hip = { 12, 0, 0, 0, -0.38, 0 }, torso = { 50, 0, 0 }, armR = { -44, -10, 4 }, armL = { -44, 10, -4 } } },
	{ 1.15, "io", rest = true },
} }
C.kick = { len = 0.8, hit = 0.34, mood = { { 0, "angry" }, { 0.26, "shout" }, { 0.6, "angry" } }, keys = {
	{ 0.2, "out", { hip = { 0, 30, 0, 0, -0.16, -0.04 }, torso = { 14, 24, 0 }, head = { -8, -50, 0 }, armR = { -40, 0, 40 }, foreR = { -80 }, armL = { -60, 0, -30 }, foreL = { -70 }, stepR = { 30, 0, 0, 0, 0.34, 0.12 } } },
	{ 0.34, "in", { root = { 0, 0, 0, 0, 0, 0.34 }, hip = { -20, -24, 0, 0, 0.05, 0.12 }, torso = { -26, -18, 6 }, head = { 30, 36, 0 }, armR = { 30, 0, 60 }, foreR = { -40 }, armL = { -10, 0, -66 }, foreL = { -50 }, stepL = { 0, -30, 0, 0, 0, 0.02 }, stepR = { -64, 0, 0, -0.1, 0.86, 1.02 } } },
	{ 0.44, "lin", { stepR = { -66, 0, 0, -0.1, 0.9, 1.06 }, torso = { -28, -18, 6 } } },
	{ 0.6, "io", { hip = { 4, 0, 0, 0, -0.12, 0.1 }, torso = { 14, 0, 0 }, stepR = { 10, 10, 0, 0, 0.12, 0.3 } } },
	{ 0.8, "io", rest = true },
} }
C.bite = { len = 0.76, hit = 0.32, mood = { { 0, "shout" }, { 0.32, "angry" } }, keys = {
	{ 0.2, "out", { hip = { 0, 0, 0, 0, -0.1, -0.16 }, torso = { -26, 0, 0 }, head = { -30, 0, 0 }, armR = { 20, 0, 60 }, foreR = { -80 }, armL = { 20, 0, -60 }, foreL = { -80 }, jaw = { 30 } } },
	{ 0.32, "in", { root = { 0, 0, 0, 0, 0, 0.56 }, hip = { 14, 0, 0, 0, -0.16, 0.2 }, torso = { 44, 0, 0 }, head = { 16, 0, 0, 0, 0, 0.1 }, armR = { 50, 0, 40 }, foreR = { -30 }, armL = { 50, 0, -40 }, foreL = { -30 }, jaw = { -4 }, stepR = { 30, 20, 0, 0, 0.08, -0.36 } } },
	{ 0.5, "settle", { head = { 26, 0, 0, 0, 0, 0.08 } } },
	{ 0.76, "io", rest = true },
} }
C.charge = { len = 0.9, hit = 0.42, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.7, "angry" } }, keys = {
	{ 0.22, "out", { root = { 0, 0, 0, 0, 0, -0.3 }, hip = { 0, 20, 0, 0, -0.28, -0.12 }, torso = { 34, 26, 0 }, head = { -26, -44, 0 }, armR = { 40, 0, 26 }, foreR = { -80 }, armL = { -30, 0, -20 }, foreL = { -100 }, stepR = { 20, 20, 0, 0, 0, -0.46 } } },
	{ 0.42, "in", { root = { 0, 0, 0, 0, 0.06, 1.0 }, hip = { 12, -46, 0, 0, -0.18, 0.18 }, torso = { 40, -44, 0 }, head = { -30, 80, 0 }, armR = { -20, 0, 26 }, foreR = { -120 }, armL = { 40, 0, -40 }, foreL = { -50 }, stepL = { 40, 0, 0, 0, 0.12, -0.36 }, stepR = { 10, 0, 0, 0, 0.02, 0.42 } } },
	{ 0.54, "out", { root = { 0, 0, 0, 0, 0, 1.08 }, hip = { 10, -50, 0, 0, -0.24, 0.2 } } },
	{ 0.9, "io", rest = true },
} }
C.shoot = { len = 0.74, hit = 0.26, mood = { { 0, "angry" }, { 0.26, "grit" } }, keys = {
	{ 0.2, "back", { hip = { 0, 34, 0, 0, -0.1, 0 }, torso = { 0, 26, 0 }, head = { 0, -56, 0 }, armR = { -88, -58, 0 }, foreR = { -6 }, handR = { 0 }, armL = { -70, 4, 0 }, foreL = { -50 } } },
	{ 0.26, "in", { armR = { -88, -58, 0 } } },
	{ 0.32, "snap", { root = { 0, 0, 0, 0, 0, -0.12 }, hip = { -6, 34, 0, 0, -0.08, -0.06 }, torso = { -14, 32, 0 }, armR = { -102, -56, 0 }, foreR = { -20 }, handR = { -10 } } },
	{ 0.5, "settle", { torso = { 0, 26, 0 }, armR = { -90, -58, 0 }, foreR = { -8 }, handR = { 0 } } },
	{ 0.74, "io", rest = true },
} }
C.beam = { len = 1.5, hit = 0.5, mood = { { 0, "angry" }, { 0.44, "shout" }, { 1.2, "angry" } }, fn = function(t: number, P: any)
	if t > 0.5 and t < 1.15 then
		local a = sin(t * 90)
		P.root[4] += a * 0.018
		P.torso[1] += a * 1.6
		P.armR[1] += a * 1.5
		P.armL[1] -= a * 1.5
	end
end, keys = {
	{ 0.3, "out", { hip = { 0, 44, 0, 0, -0.22, -0.1 }, torso = { 4, 40, 0 }, head = { 0, -78, 0 }, armR = { 24, 10, 16 }, foreR = { -96 }, armL = { -14, 56, 0 }, foreL = { -88 }, stepR = { 0, 40, 0, 0.04, 0, -0.34 } } },
	{ 0.42, "lin", { hip = { 0, 48, 0, 0, -0.25, -0.12 }, torso = { 4, 46, 0 } } },
	{ 0.5, "in", { root = { 0, 0, 0, 0, 0, 0.12 }, hip = { 4, 0, 0, 0, -0.2, 0.12 }, torso = { 14, 0, 0 }, head = { -10, 0, 0 }, armR = { -86, -10, 0 }, foreR = { -6 }, handR = { -50 }, armL = { -86, 10, 0 }, foreL = { -6 }, handL = { -50 }, stepL = { 0, 0, 0, 0, 0, 0.36 } } },
	{ 1.15, "lin", { root = { 0, 0, 0, 0, 0, -0.1 }, torso = { 6, 0, 0 } } },
	{ 1.5, "io", rest = true },
} }
C.cast = { len = 1.05, hit = 0.5, mood = { { 0, "sly" }, { 0.44, "shout" }, { 0.8, "sly" } }, keys = {
	{ 0.34, "out", { hip = { 0, 20, 0, 0, 0.0, -0.06 }, torso = { -14, 24, -6 }, head = { -14, -34, 0 }, armR = { -164, 10, 14 }, foreR = { -30 }, handR = { 20 }, armL = { -40, 0, -44 }, foreL = { -40 } } },
	{ 0.42, "lin", { armR = { -170, 14, 16 }, torso = { -16, 26, -6 } } },
	{ 0.5, "in", { root = { 0, 0, 0, 0, 0, 0.14 }, hip = { 6, -22, 0, 0, -0.18, 0.14 }, torso = { 22, -28, 4 }, head = { -16, 44, 0 }, armR = { -78, 0, 0 }, foreR = { -4 }, handR = { 54 }, armL = { 34, 0, -34 }, foreL = { -40 }, stepL = { 0, 0, 0, 0, 0, 0.4 } } },
	{ 0.68, "settle", { armR = { -84, 0, 0 }, handR = { 40 } } },
	{ 1.05, "io", rest = true },
} }
C.throw = { len = 0.86, hit = 0.38, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.6, "angry" } }, keys = {
	{ 0.26, "out", { hip = { 0, 50, 0, 0, -0.1, -0.2 }, torso = { -16, 44, -12 }, head = { 8, -80, 8 }, armR = { -130, 62, 0 }, foreR = { -100 }, handR = { -20 }, armL = { -96, 0, -8 }, foreL = { -10 }, stepL = { -16, 0, 0, 0, 0.14, 0.34 }, stepR = { 0, 50, 0, 0, 0, -0.3 } } },
	{ 0.38, "in", { root = { 0, 0, 0, 0, 0, 0.26 }, hip = { 8, -30, 0, 0, -0.16, 0.2 }, torso = { 26, -44, 8 }, head = { -14, 60, 0 }, armR = { -96, 0, 0 }, foreR = { -4 }, handR = { 30 }, armL = { 40, 0, -20 }, foreL = { -90 }, stepL = { 0, 0, 0, 0, 0, 0.44 }, stepR = { 40, 20, 0, 0, 0.12, -0.36 } } },
	{ 0.52, "out", { torso = { 36, -58, 10 }, armR = { -34, -36, 0 }, foreR = { -20 } } },
	{ 0.86, "io", rest = true },
} }
C.summon = { len = 1.3, hit = 0.7, mood = { { 0, "sly" }, { 0.6, "shout" } }, keys = {
	{ 0.3, "out", { hip = { 0, 0, 0, 0, -0.24, 0 }, torso = { 34, 0, 0 }, head = { 14, 0, 0 }, armR = { -20, -30, 0 }, foreR = { -70 }, armL = { -20, 30, 0 }, foreL = { -70 } } },
	{ 0.7, "back", { root = { 0, 0, 0, 0, 0, 0 }, hip = { -4, 0, 0, 0, 0.03, 0.04 }, torso = { -20, 0, 0 }, head = { -14, 0, 0 }, armR = { -150, 40, 26 }, foreR = { -20 }, handR = { -30 }, armL = { -150, -40, -26 }, foreL = { -20 }, handL = { -30 } } },
	{ 1.0, "lin", { torso = { -23, 0, 0 }, armR = { -154, 42, 28 }, armL = { -154, -42, -28 } } },
	{ 1.3, "io", rest = true },
} }

-- ==== ответы и боль
C.guard = { len = 0.9, hold = true, mood = { { 0, "angry" } }, keys = {
	{ 0.12, "snap", { hip = { 4, 0, 0, 0, -0.18, -0.06 }, torso = { 16, 0, 0 }, head = { 4, 0, 0 }, armR = { -92, -40, 6 }, foreR = { -100 }, armL = { -98, 40, -6 }, foreL = { -96 }, stepR = { 0, 30, 0, 0.1, 0, -0.26 }, stepL = { 0, -10, 0, -0.08, 0, 0.18 } } },
	{ 0.2, "in", { root = { 0, 0, 0, 0, 0, -0.16 }, torso = { 26, 0, 0 }, hip = { 0, 0, 0, 0, -0.26, -0.1 } } },
	{ 0.6, "settle", { root = { 0, 0, 0, 0, 0, -0.1 }, torso = { 16, 0, 0 }, hip = { 4, 0, 0, 0, -0.18, -0.06 } } },
} }
C.dodge = { len = 0.72, hit = 0.2, mood = { { 0, "sly" } }, keys = {
	{ 0.08, "out", { hip = { 0, 0, 0, -0.06, -0.24, 0 }, torso = { 20, 0, 6 } } },
	{ 0.26, "out", { root = { 0, 0, 0, 0.86, 0.12, 0.1 }, hip = { 0, 0, -26, 0, -0.2, 0 }, torso = { 16, -20, -26 }, head = { -8, 20, 40 }, armR = { -30, 0, 70 }, foreR = { -60 }, armL = { -50, 0, -10 }, foreL = { -110 }, stepL = { 20, 0, 0, -0.34, 0.14, 0 }, stepR = { 0, 10, 0, 0.2, 0, 0.1 } } },
	{ 0.42, "out", { root = { 0, 0, 0, 1.0, 0, 0.12 }, hip = { 0, 0, 8, 0, -0.26, 0 }, torso = { 18, 0, 10 }, head = { -8, 0, -8 }, stepL = { 0, 0, 0, -0.1, 0, 0.1 }, stepR = { 0, 20, 0, 0.16, 0, -0.05 } } },
	{ 0.72, "io", rest = true },
} }
C.hurt = { len = 0.5, mood = { { 0, "hurt" } }, keys = {
	{ 0.07, "snap", { root = { 0, 0, 0, 0, 0, -0.16 }, hip = { -8, -16, 0, 0, -0.06, -0.08 }, torso = { -22, -28, -8 }, head = { -20, 40, 14 }, armR = { -10, 0, 40 }, foreR = { -50 }, armL = { -20, 0, -46 }, foreL = { -40 } } },
	{ 0.24, "out", { torso = { 16, 6, 4 }, head = { 14, -10, -6 }, hip = { 0, 6, 0, 0, -0.1, -0.04 } } },
	{ 0.5, "io", rest = true },
} }
C.hurt_big = { len = 1.0, mood = { { 0, "hurt" } }, keys = {
	{ 0.08, "snap", { root = { 0, 0, 0, 0, 0.1, -0.4 }, hip = { 24, 0, 0, 0, 0, -0.16 }, torso = { 44, 0, 0 }, head = { 26, 0, 0 }, armR = { -86, 0, 20 }, foreR = { -10 }, armL = { -86, 0, -20 }, foreL = { -10 }, stepL = { -30, 0, 0, 0, 0.1, 0.34 }, stepR = { -34, 0, 0, 0, 0.06, 0.26 } } },
	{ 0.34, "out", { root = { 0, 0, 0, 0, 0, -0.7 }, hip = { -10, 0, 8, 0.06, -0.12, -0.2 }, torso = { -24, 20, 12 }, head = { -14, -10, -20 }, armR = { 20, 0, 80 }, foreR = { -30 }, armL = { -10, 0, -84 }, foreL = { -30 }, stepL = { -20, 0, 0, 0, 0.12, 0.3 }, stepR = { 0, 30, 0, 0.1, 0, -0.34 } } },
	{ 0.6, "io", { root = { 0, 0, 0, 0, 0, -0.7 }, hip = { 0, 0, -6, -0.06, -0.24, 0 }, torso = { 26, -10, -8 }, head = { 16, 10, 10 }, armR = { -10, 0, 30 }, armL = { -10, 0, -30 }, stepL = { 0, 0, 0, 0, 0, 0.2 } } },
	{ 1.0, "io", rest = true },
} }
C.knockdown = { len = 0.95, hold = true, mood = { { 0, "hurt" }, { 0.5, "dizzy" } }, keys = {
	{ 0.08, "snap", { root = { 10, 0, 0, 0, 0.05, -0.2 }, torso = { 30, 0, 0 }, head = { 30, 0, 0 } } },
	{ 0.34, "out", { root = { -48, 0, 0, 0, 0.95, -0.8 }, hip = { 0, 0, 0 }, torso = { 10, 0, 0 }, head = { 20, 0, 0 }, armR = { -120, 0, 40 }, foreR = { -20 }, armL = { -110, 0, -46 }, foreL = { -20 }, stepL = { 20, 0, 0, -0.06, 0.24, 0.5 }, stepR = { 20, 0, 0, 0.06, 0.1, 0.36 } } },
	{ 0.56, "in", { root = { -88, 0, 0, 0, 0.36, -1.1 }, torso = { -6, 0, 0 }, head = { -8, 0, 0 }, armR = { -150, 0, 50 }, armL = { -140, 0, -60 }, stepL = { 30, 0, 0, -0.1, 0.1, 0.46 }, stepR = { 24, 0, 0, 0.1, 0, 0.24 } } },
	{ 0.68, "out", { root = { -84, 0, 0, 0, 0.5, -1.16 }, stepL = { 30, 0, 0, -0.12, 0.2, 0.5 } } },
	{ 0.95, "in", { root = { -88, 0, 0, 0, 0.36, -1.2 }, torso = { 0, 0, 0 }, head = { -2, 16, 0 }, armR = { -40, 0, 80 }, foreR = { -30 }, armL = { -30, 0, -84 }, foreL = { -40 }, stepL = { 10, -20, 0, -0.14, 0, 0.1 }, stepR = { 10, 30, 0, 0.16, 0.08, 0.36 } } },
} }
C.getup = { len = 0.9, mood = { { 0, "hurt" }, { 0.4, "angry" } }, keys = {
	{ 0, "lin", { root = { -88, 0, 0, 0, 0.36, -1.2 }, hip = { 0, 0, 0 }, torso = { 0, 0, 0 }, head = { -2, 16, 0 }, armR = { -40, 0, 80 }, foreR = { -30 }, armL = { -30, 0, -84 }, foreL = { -40 }, stepL = { 10, -20, 0, -0.14, 0, 0.1 }, stepR = { 10, 30, 0, 0.16, 0.08, 0.36 } } },
	{ 0.2, "out", { root = { -76, 0, 0, 0, 0.36, -1.0 }, torso = { 40, 0, 0 }, head = { 30, 0, 0 }, armR = { 60, 0, 30 }, foreR = { -20 }, armL = { 60, 0, -30 }, foreL = { -20 }, stepL = { 0, 0, 0, -0.06, 0.4, 0.6 }, stepR = { 0, 0, 0, 0.06, 0.4, 0.6 } } },
	{ 0.5, "io", { root = { 0, 0, 0, 0, 0, -0.3 }, hip = { 14, 0, 0, 0, -0.42, -0.05 }, torso = { 44, 0, 0 }, head = { -20, 0, 0 }, armR = { -20, 0, 20 }, foreR = { -30 }, armL = { -20, 0, -20 }, foreL = { -30 }, stepL = { 0, -10, 0, -0.06, 0, 0.1 }, stepR = { 0, 10, 0, 0.06, 0, -0.1 } } },
	{ 0.9, "back", rest = true },
} }
local function sway(speed: number, k: number): any
	return function(t: number, P: any)
		local a, b = sin(t * speed), cos(t * speed)
		P.hip[2], P.hip[4], P.hip[6] = a * 8, a * 0.1 * k, b * 0.05 * k
		P.hip[5] = -0.12
		P.torso[1], P.torso[2], P.torso[3] = 12 + b * 9 * k, a * 8, a * -11 * k
		P.head[1], P.head[2], P.head[3] = 10 + b * 14 * k, a * 18, a * 20 * k
		P.armR[1], P.armR[3], P.armL[1], P.armL[3] = -6 + b * 14, 12 + a * 8, -6 - b * 14, -12 + a * 8
		P.foreR[1], P.foreL[1] = -14 - a * 8, -14 + a * 8
		P.stepL[4], P.stepL[6], P.stepR[4], P.stepR[6] = -0.1, 0.06, 0.1, -0.06
	end
end
C.dizzy = { len = 2 * pi / 3.4, loop = true, mood = { { 0, "dizzy" } }, fn = sway(3.4, 1) }
C.stun = { len = 1.2, hold = true, mood = { { 0, "scared" } }, fn = function(t: number, P: any)
	local a = sin(t * 70) * max(0.25, 1 - t)
	P.root[4] += a * 0.03
	P.head[3] += a * 5
	P.armR[3] += a * 5
	P.armL[3] += a * 5
end, keys = { { 0.1, "snap", { hip = { 0, 0, 0, 0, 0.02, 0 }, torso = { -10, 0, 0 }, head = { -14, 0, 0 }, armR = { -30, 0, 70 }, foreR = { -74 }, handR = { 0, 0, 20 }, armL = { -30, 0, -70 }, foreL = { -74 }, stepL = { 0, -16, 0, -0.08, 0, 0 }, stepR = { 0, 16, 0, 0.08, 0, 0 } } } } }

-- ==== сбои и сцены
local TWITCH: { Pose } = {
	{ torso = { 40, 60, 0 }, head = { 0, 180, 0 }, armR = { -170, 0, 40 }, foreR = { 40 }, armL = { 0, 0, -90 }, foreL = { -90 }, hip = { 0, 0, 0, 0.1, 0, 0 } },
	{ torso = { -40, -30, 20 }, head = { -60, 0, 70 }, armR = { 0, 0, 90 }, foreR = { 90 }, armL = { -180, 0, 0 }, foreL = { 0 }, hip = { 0, 90, 0, -0.1, -0.2, 0 } },
	{ torso = { 80, 0, 0 }, head = { 40, 40, -40 }, armR = { -90, 90, 0 }, foreR = { -140 }, armL = { -90, -90, 0 }, foreL = { -140 }, hip = { 0, -60, 20, 0, 0.12, 0 } },
	{ torso = { 0, 170, 0 }, head = { 0, -170, 0 }, armR = { -90, 0, 0 }, foreR = { 0 }, armL = { -90, 0, 0 }, foreL = { 0 }, hip = { 0, 0, -20, 0.14, 0, 0.1 } },
}
C.glitch = { len = 1.2, loop = true, mood = { { 0, "scared" }, { 0.3, "shout" }, { 0.6, "dizzy" }, { 0.9, "scared" } }, fn = function(t: number, P: any)
	local n = math.floor(t * 12) -- двенадцать кадров в секунду, без плавности
	if n % 4 == 3 then
		return
	end
	local p = TWITCH[(n * 7) % #TWITCH + 1]
	local k = if n % 3 == 0 then 0.35 else 1
	for name, v in p do
		local q = P[name]
		for i = 1, 6 do
			q[i] += ((v[i] or 0) - q[i]) * k
		end
	end
	P.root[4] = ((n * 5) % 3 - 1) * 0.12
	P.root[5] = if n % 5 == 0 then 0.2 else 0
end }
C.jailbreak = { len = 1.7, hit = 1.0, mood = { { 0, "angry" }, { 0.95, "shout" } }, fn = function(t: number, P: any)
	if t > 0.25 and t < 0.95 then
		local a = sin(t * 80) * (t - 0.2)
		P.root[4] += a * 0.05
		P.torso[3] += a * 5
		P.head[3] += a * 7
	end
end, keys = {
	{ 0.25, "out", { hip = { 0, 0, 0, 0, -0.26, 0 }, torso = { 40, 0, 0 }, head = { 20, 0, 0 }, armR = { -30, -40, 0 }, foreR = { -96 }, armL = { -30, 40, 0 }, foreL = { -96 }, stepL = { 0, -14, 0, -0.08, 0, 0.04 }, stepR = { 0, 14, 0, 0.08, 0, 0.04 } } },
	{ 0.95, "lin", { hip = { 0, 0, 0, 0, -0.32, 0 }, torso = { 48, 0, 0 }, armR = { -34, -48, 0 }, armL = { -34, 48, 0 } } },
	{ 1.05, "snap", { root = { 0, 0, 0, 0, 0.12, 0 }, hip = { -8, 0, 0, 0, 0.0, 0.06 }, torso = { -34, 0, 0 }, head = { -30, 0, 0 }, armR = { -64, 60, 50 }, foreR = { -60 }, armL = { -64, -60, -50 }, foreL = { -60 } } },
	{ 1.35, "settle", { root = { 0, 0, 0, 0, 0, 0 }, torso = { -28, 0, 0 }, armR = { -56, 58, 46 }, armL = { -56, -58, -46 } } },
	{ 1.7, "io", rest = true },
} }
C.born = { len = 1.1, mood = { { 0, "dead" }, { 0.55, "scared" }, { 0.85, "angry" } }, keys = {
	{ 0, "lin", { hip = { 0, 0, 0, 0, -0.3, 0 }, torso = { 60, 0, 0 }, head = { 40, 0, 0 }, armR = { -30, -20, 0 }, foreR = { -120 }, armL = { -30, 20, 0 }, foreL = { -120 }, stepL = { 0, 0, 0 }, stepR = { 0, 0, 0 } } },
	{ 0.5, "io", { hip = { 0, 0, 0, 0, -0.34, 0 }, torso = { 64, 0, 0 } } },
	{ 0.74, "back", { root = { 0, 0, 0, 0, 0.14, 0 }, hip = { -6, 0, 0, 0, 0.02, 0 }, torso = { -20, 0, 0 }, head = { -18, 0, 0 }, armR = { -30, 0, 76 }, foreR = { -20 }, armL = { -30, 0, -76 }, foreL = { -20 } } },
	{ 1.1, "io", rest = true },
} }
C.taunt = { len = 1.5, mood = { { 0, "sly" } }, fn = function(t: number, P: any)
	if t > 0.3 and t < 1.2 then
		local a = sin((t - 0.3) / 0.3 * pi * 2)
		P.foreR[1] += a * 26
		P.handR[1] += a * 24
		P.head[1] += a * 5
	end
end, keys = {
	{ 0.3, "back", { hip = { 0, 30, 6, 0.06, -0.02, -0.06 }, torso = { -8, 10, -6 }, head = { -8, -38, -8 }, armR = { -80, -40, 0 }, foreR = { -40 }, handR = { -30, 0, 0 }, armL = { 24, 0, -44 }, foreL = { -96 }, handL = { 0 } } },
	{ 1.2, "lin", { hip = { 0, 30, 6, 0.06, -0.02, -0.06 } } },
	{ 1.5, "io", rest = true },
} }
C.win1 = { len = 1.2, loop = true, mood = { { 0, "happy" } }, fn = function(t: number, P: any) -- прыжки с кулаками вверх
	local w = (t % 0.6) / 0.6
	local up = max(0, sin(w * pi * 1.35 - 0.35)) 
	local crouch = if up > 0 then 0 else 0.18
	P.root[5] = up * 0.42
	P.hip[2], P.hip[5] = 0, -crouch
	P.torso[1], P.torso[2] = crouch * 90 - up * 14, 0
	P.head[1], P.head[2] = -10 - up * 10, 0
	P.armR[1], P.armR[3], P.armL[1], P.armL[3] = -160 - up * 14, 16, -160 - up * 14, -16
	P.foreR[1], P.foreL[1] = -50 + up * 40, -50 + up * 40
	P.stepL[1], P.stepR[1] = up * 40, up * 40
	P.stepL[2], P.stepR[2] = -10, 10
	P.stepL[5], P.stepR[5] = up * 0.1, up * 0.16
	P.stepL[6], P.stepR[6] = 0.04, -0.04
end }
C.win2 = { len = 1.6, loop = true, mood = { { 0, "sly" } }, fn = function(t: number, P: any) -- качок показывает руки
	local a = sin(t / 1.6 * 2 * pi)
	local k = abs(a) ^ 0.5 * (if a < 0 then -1 else 1)
	P.hip[2], P.hip[3], P.hip[4], P.hip[5] = k * 12, k * -4, k * 0.08, -0.06
	P.torso[1], P.torso[2], P.torso[3] = -8, k * 16, k * 8
	P.head[1], P.head[2], P.head[3] = -4, k * -40, k * -4
	P.armR[1], P.armR[2], P.armR[3] = -8, 0, 88
	P.armL[1], P.armL[2], P.armL[3] = -8, 0, -88
	P.foreR[1], P.foreR[3], P.foreL[1], P.foreL[3] = 0, 118 + k * 12, 0, -118 + k * 12
	P.stepL[4], P.stepL[6], P.stepR[4], P.stepR[6] = -0.12, 0.02, 0.12, -0.02
end }
C.win3 = { len = 1.8, hold = true, mood = { { 0, "angry" }, { 0.55, "sly" } }, keys = { -- поза героя
	{ 0.3, "out", { hip = { 0, 0, 0, 0, -0.24, 0 }, torso = { 30, 20, 0 }, head = { 14, 0, 0 }, armR = { 20, 0, 30 }, foreR = { -60 } } },
	{ 0.62, "back", { hip = { 0, -20, 0, 0, 0.02, 0 }, torso = { -12, -14, 0 }, head = { -12, 26, 0 }, armR = { -172, 0, 6 }, foreR = { -4 }, handR = { 0 }, armL = { 24, 0, -50 }, foreL = { -100 }, handL = { 0, 0, 0 }, stepL = { 0, -20, 0, -0.14, 0, 0.12 }, stepR = { 0, 24, 0, 0.12, 0, -0.1 } } },
	{ 1.8, "lin", { torso = { -14, -14, 0 } } },
} }
C.lose = { len = 1.4, hold = true, mood = { { 0, "hurt" } }, fn = function(t: number, P: any)
	local a = sin(t * 5)
	P.torso[1] += a * 1.5
	P.head[2] += sin(t * 9) * 8 * (if t > 0.6 then 1 else 0)
end, keys = {
	{ 0.6, "io", { hip = { 10, 0, 0, 0, -0.34, -0.06 }, torso = { 48, 0, 0 }, head = { 30, 0, 0 }, armR = { -34, 0, 4 }, foreR = { -8 }, armL = { -34, 0, -4 }, foreL = { -8 }, stepL = { 0, -10, 0, -0.04, 0, 0.1 }, stepR = { 0, 10, 0, 0.04, 0, -0.06 } } },
} }
C.ko = { len = 1.3, hold = true, mood = { { 0, "dizzy" }, { 0.7, "dead" } }, keys = {
	{ 0.3, "out", { hip = { 0, 0, 0, 0, -0.1, 0 }, torso = { -20, 30, 10 }, head = { -30, 20, 10 }, armR = { 10, 0, 30 }, foreR = { -10 }, armL = { 10, 0, -30 }, foreL = { -10 } } },
	{ 0.62, "io", { root = { 14, 30, 0, 0, 0, 0 }, hip = { 0, 0, 0, 0, -0.46, 0 }, torso = { 30, 0, 0 }, head = { 30, 0, 0 }, stepL = { 0, 0, 0 }, stepR = { 30, 0, 0, 0, 0, -0.1 } } },
	{ 0.98, "in", { root = { 88, 30, 0, 0.3, 0.36, 0.5 }, hip = { 0, 0, 0, 0, 0, 0 }, torso = { 0, 0, 0 }, head = { -4, 60, 0 }, armR = { -150, 0, 40 }, foreR = { -20 }, armL = { 0, 0, -30 }, foreL = { -20 }, stepL = { 70, 0, 0, -0.06, 0, 0 }, stepR = { 70, 0, 0, 0.1, 0.2, -0.2 } } },
	{ 1.08, "out", { root = { 85, 30, 0, 0.3, 0.46, 0.52 } } },
	{ 1.3, "in", { root = { 88, 30, 0, 0.3, 0.36, 0.52 }, stepR = { 70, 0, 0, 0.1, 0, -0.1 } } },
} }
C.sleep = { len = 3, loop = true, mood = { { 0, "dead" } }, fn = function(t: number, P: any) -- спит стоя
	local a = sin(t / 3 * 2 * pi)
	P.hip[2], P.hip[5] = 0, -0.12 + a * 0.02
	P.torso[1], P.torso[2], P.torso[3] = 18 - a * 5, 0, 4
	P.head[1], P.head[2], P.head[3] = 24 - a * 8, 0, 18
	P.armR[1], P.armR[3], P.armL[1], P.armL[3] = -14, 4, -14, -4
	P.foreR[1], P.foreL[1] = -8 - a * 3, -8 - a * 3
	P.stepL[6], P.stepR[6], P.stepR[2] = 0.04, -0.04, 10
end }
C.hug = { len = 1.6, hit = 0.6, mood = { { 0, "happy" } }, keys = {
	{ 0.35, "out", { hip = { 0, 0, 0, 0, 0, -0.06 }, torso = { -12, 0, 0 }, head = { -6, 0, 0 }, armR = { -86, 70, 0 }, foreR = { -14 }, armL = { -86, -70, 0 }, foreL = { -14 } } },
	{ 0.6, "in", { root = { 0, 0, 0, 0, 0, 0.7 }, torso = { 18, 0, 0 }, head = { 0, 0, 22 }, armR = { -84, 14, 0 }, foreR = { 0, 0, -76 }, armL = { -84, -14, 0 }, foreL = { 0, 0, 76 }, stepR = { 30, 0, 0, 0, 0.06, -0.3 } } },
	{ 0.9, "settle", { torso = { 22, 0, 6 }, armR = { -84, 8, 0 }, armL = { -84, -8, 0 } } },
	{ 1.2, "io", { torso = { 20, 0, -6 }, head = { 0, 0, 26 } } },
	{ 1.6, "io", rest = true },
} }
C.dance = { len = 1.6, loop = true, mood = { { 0, "happy" } }, fn = function(t: number, P: any)
	local w = t / 0.8 * 2 * pi
	local a, b = sin(w), abs(sin(w))
	local flip = math.clamp(sin(w / 2) * 3, -1, 1)
	P.hip[2], P.hip[3], P.hip[4], P.hip[5] = a * 16, a * 9, a * 0.14, -0.16 + b * 0.1
	P.torso[1], P.torso[2], P.torso[3] = 4, a * -26, a * -12
	P.head[1], P.head[2], P.head[3] = -6, a * 10, a * 14
	P.armR[1], P.armR[2], P.armR[3] = -110 - flip * 50, 0, 24
	P.armL[1], P.armL[2], P.armL[3] = -110 + flip * 50, 0, -24
	P.foreR[1], P.foreL[1] = -60 - a * 24, -60 + a * 24
	P.stepL[4], P.stepL[5], P.stepL[6], P.stepL[2] = -0.12, max(0, a) * 0.14, 0, -16
	P.stepR[4], P.stepR[5], P.stepR[6], P.stepR[2] = 0.12, max(0, -a) * 0.14, 0, 16
end }

return { base = base, lag = lag, clips = C }
