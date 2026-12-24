--!strict
-- Птицы бьют крыльями и клювом, драконы — почти как двуногие, но с шеей, хвостом и крыльями.
-- Крыло: rz у правого + вверх, − вниз; tip — вторая половина.
local Biped = require("./Biped") :: any
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
type Pose = { [string]: { number } }

local base: Pose = {
	hip = { 4, 10, 0, 0, -0.02, 0 }, neck = { 4, 0, 0 }, head = { -6, -10, 0 },
	wingR = { 0, 30, -60 }, wingL = { 0, -30, 60 }, tipR = { 0, 112, 10 }, tipL = { 0, -112, -10 },
	stepL = { 0, -8, 0, 0, 0, 0.1 }, stepR = { 0, 18, 0, 0.02, 0, -0.06 },
}
local lag = { neck = 0.012, head = 0.025, tipL = 0.045, tipR = 0.045, tail1 = 0.03, jaw = 0.02 }
local C: { [string]: any } = {}
-- оба крыла разом: подъём, вперёд, кончик
local function wings(up: number, front: number, tip: number, rest: any?): any
	local out = rest or {}
	out.wingR, out.wingL, out.tipR, out.tipL = { 0, -front, up }, { 0, front, -up }, { 0, 0, tip }, { 0, 0, -tip }
	return out
end
local function flap(P: any, a: number, tip: number, front: number)
	P.wingR[1], P.wingR[2], P.wingR[3], P.tipR[3] = 0, -front, a, tip
	P.wingL[1], P.wingL[2], P.wingL[3], P.tipL[3] = 0, front, -a, -tip
end

C.idle = { len = 2.2, loop = true, fn = function(t: number, P: any)
	local w = t / 2.2 * 2 * pi
	local a = sin(w)
	P.hip[5] += a * 0.014 - 0.01
	P.neck[1] += sin(w - 0.7) * 3
	-- голова птицы стоит, потом резко поворачивается
	local k = t % 1.1
	local turn = if t < 1.1 then 1 else -1
	P.head[2] += turn * (if k < 0.1 then k * 100 - 5 else 5)
	P.head[3] += turn * (if k < 0.1 then k * 160 - 8 else 8)
	P.wingR[3] += a * 3
	P.wingL[3] -= a * 3
end }
-- ==== стойки птицы
local function stand(name: string, len: number, fn: (number, any) -> ())
	C["idle_" .. name] = { len = len, loop = true, fn = function(t: number, P: any)
		fn(t / len * 2 * pi, P)
	end }
end
stand("boast", 3, function(w, P) -- грудь колесом, крылья в боки
	local a = sin(w)
	P.hip[1], P.neck[1], P.head[1], P.head[2] = -15 + a * 2, -8, 4, a * 20
	P.wingR[2], P.wingR[3], P.tipR[2], P.tipR[3] = 0, -14 + a * 5, 0, -96
	P.wingL[2], P.wingL[3], P.tipL[2], P.tipL[3] = 0, 14 - a * 5, 0, 96
end)
stand("slouch", 3.4, function(w, P)
	local a = sin(w)
	P.hip[1], P.hip[5], P.neck[1], P.head[1], P.head[3] = 14, -0.04, 34 + a * 4, -12, 10 + a * 4
end)
stand("stately", 4, function(w, P)
	P.hip[1], P.neck[1], P.head[1], P.head[2] = -10, -10, 2, sin(w) * 34
end)
stand("bounce", 0.8, function(w, P)
	local a, up = sin(w), abs(sin(w))
	P.root[5], P.hip[2], P.hip[3], P.head[3] = up * 0.13, a * 12, a * 6, a * -14
	P.wingR[2], P.wingR[3], P.wingL[2], P.wingL[3] = 0, -34 + up * 40, 0, 34 - up * 40
	P.tipR[2], P.tipL[2] = 30, -30
	P.stepL[1], P.stepR[1] = up * 30, up * 30
end)
stand("sneak", 3, function(w, P)
	local a = sin(w)
	P.hip[1], P.hip[5], P.neck[1], P.head[1], P.head[2] = 20, -0.07, 40, -36, a * 30
end)
stand("flail", 1.2, function(w, P)
	local a, b = sin(w), sin(w * 2)
	P.hip[2], P.head[3], P.head[2] = a * 12, 18 + b * 16, a * 20
	flap(P, 10 + b * 34, 16, 0)
	P.tipR[2], P.tipL[2] = 0, 0
end)
stand("shrink", 2, function(w, P)
	local z = sin(w * 12)
	P.hip[1], P.hip[4], P.hip[5], P.neck[1], P.head[2] = 6, z * 0.006, -0.08, 14, sin(w) * 24
	P.wingR[2], P.wingL[2] = -10, 10
end)
C.fly = { len = 0.5, loop = true, fn = function(t: number, P: any)
	local w = t / 0.5 * 2 * pi
	flap(P, sin(w) * 42 + 8, sin(w - 1.1) * 34, 6)
	P.root[5] = 0.42 - sin(w - 0.5) * 0.07
	P.hip[1] = 8
	P.stepL[1], P.stepR[1] = 46, 46
	P.stepL[5], P.stepR[5], P.stepL[6], P.stepR[6] = 0.1, 0.06, -0.1, -0.14
end }
local function hop(len: number, long: number, bob: number, lean: number, wing: number): any
	return { len = len, loop = true, fn = function(t: number, P: any)
		local w = t / len * 2 * pi
		for i, side in { "L", "R" } do
			local s, p = P["step" .. side], w + (i - 1) * pi
			local up = max(0, cos(p))
			s[1], s[2], s[5], s[6] = up * 44 - 6, 0, up * 0.14, sin(p) * long
		end
		P.hip[1], P.hip[2], P.hip[3], P.hip[5] = lean, sin(w) * 9, cos(w) * 7, abs(cos(w)) * bob - 0.02
		P.head[1], P.head[2], P.head[3], P.head[6] = -lean, sin(w) * -9, cos(w) * -7, sin(2 * w) * 0.05
		if wing > 0 then
			flap(P, sin(w * 2) * wing - 14, sin(w * 2 - 1) * 24, 0)
		end
	end }
end
C.walk = hop(0.62, 0.17, 0.04, 6, 0)
C.run = hop(0.36, 0.26, 0.09, 20, 34)

local function tremble(speed: number, k: number): (number, any) -> ()
	return function(t: number, P: any)
		local a = sin(t * speed)
		P.wingR[3] += a * 5 * k
		P.wingL[3] -= a * 5 * k
		P.tipR[3] += a * 8 * k
		P.tipL[3] -= a * 8 * k
		P.hip[5] += a * 0.006
	end
end
C.tell_hit = { len = 2, hold = true, mood = { { 0, "angry" } }, fn = tremble(13, 1), keys = {
	{ 0.12, "out", { hip = { 10, 6, 0, 0, -0.05, 0 } } },
	{ 0.42, "back", { hip = { -18, 34, -6, 0, -0.02, -0.16 }, neck = { -14, 0, 0 }, head = { 24, -34, 0 }, wingR = { 0, 46, 40 }, tipR = { 0, 0, 26 }, wingL = { 0, 30, 40 }, tipL = { 0, 0, 10 }, stepR = { 0, 30, 0, 0.03, 0, -0.22 }, stepL = { 0, 0, 0, 0, 0, 0.16 } } },
	{ 2, "lin", { hip = { -21, 38, -7, 0, -0.04, -0.18 } } },
} }
C.tell_guard = { len = 2, hold = true, mood = { { 0, "scared" } }, fn = tremble(19, 0.5), keys = {
	{ 0.1, "out", { hip = { -6, 0, 0, 0, 0.02, 0 } } },
	{ 0.36, "back", { hip = { 14, 0, 0, 0, -0.1, -0.06 }, neck = { 10, 0, 0, 0, -0.06, 0 }, head = { -14, 0, 0 }, wingR = { 0, -76, -16 }, tipR = { 0, -52, 0 }, wingL = { 0, 76, 16 }, tipL = { 0, 52, 0 }, stepL = { 0, -16, 0, -0.04, 0, 0 }, stepR = { 0, 16, 0, 0.04, 0, 0 } } },
} }
C.tell_dodge = { len = 0.8, loop = true, mood = { { 0, "sly" } }, fn = function(t: number, P: any)
	local w = t / 0.4 * 2 * pi
	local a, b = sin(w), abs(cos(w))
	P.root[5] = b * 0.09
	P.hip[1], P.hip[2], P.hip[3], P.hip[4] = 10, a * 12, a * -14, a * 0.12
	P.head[1], P.head[3] = -10, a * 18
	flap(P, -20 + b * 22, -10 + b * 20, -20)
	P.stepL[4], P.stepL[5], P.stepR[4], P.stepR[5] = -0.06, max(0, a) * 0.1, 0.06, max(0, -a) * 0.1
end }

C.jab = { len = 0.64, hit = 0.22, mood = { { 0, "angry" }, { 0.14, "shout" }, { 0.46, "angry" } }, keys = { -- пощёчина крылом
	{ 0.13, "out", { root = { 0, 0, 0, 0, 0, -0.05 }, hip = { -6, 48, -8, 0, 0, -0.08 }, head = { 0, -50, 0 }, wingR = { 0, 40, 34 }, tipR = { 0, 30, 10 }, wingL = { 0, 30, 30 } } },
	{ 0.22, "in", { root = { 0, 0, 0, 0, 0.06, 0.52 }, hip = { 8, -40, 10, 0, 0, 0.1 }, head = { -6, 44, 0 }, wingR = { 0, -62, 4 }, tipR = { 0, -10, 0 }, wingL = { 0, 40, 20 }, stepL = { 0, 0, 0, 0, 0, 0.2 }, stepR = { 40, 0, 0, 0, 0.08, -0.2 } } },
	{ 0.32, "out", { root = { 0, 0, 0, 0, 0, 0.56 }, hip = { 8, -56, 10, 0, 0, 0.1 }, wingR = { 0, -84, 0 }, tipR = { 0, -40, 0 } } },
	{ 0.64, "io", rest = true },
} }
C.slam = { len = 1.2, hit = 0.62, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.9, "angry" } }, keys = { -- взлёт и пике
	{ 0.12, "out", wings(50, 0, 20, { hip = { 8, 0, 0, 0, -0.1, 0 } }) },
	{ 0.26, "in", wings(-56, 0, -30, { root = { 0, 0, 0, 0, 0.7, 0.1 }, hip = { -10, 0, 0, 0, 0, 0 }, stepL = { 60, 0, 0, 0, 0.1, -0.1 }, stepR = { 60, 0, 0, 0, 0.1, -0.1 } }) },
	{ 0.42, "out", wings(58, 0, 20, { root = { 0, 0, 0, 0, 1.0, 0.2 }, hip = { 10, 0, 0, 0, 0, 0 } }) },
	{ 0.5, "io", { root = { 0, 0, 0, 0, 1.02, 0.28 }, hip = { 50, 0, 0, 0, 0, 0 }, neck = { -10, 0, 0 }, head = { -20, 0, 0 } } },
	{ 0.62, "in", wings(40, 50, 20, { root = { 0, 0, 0, 0, 0.1, 0.72 }, hip = { 30, 0, 0, 0, 0, 0 }, neck = { 20, 0, 0 }, head = { -30, 0, 0 }, stepL = { -30, 0, 0, -0.04, 0.06, 0.3 }, stepR = { -30, 0, 0, 0.04, 0.06, 0.3 } }) },
	{ 0.72, "out", { root = { 0, 0, 0, 0, 0, 0.74 }, hip = { 12, 0, 0, 0, -0.1, 0 }, stepL = { 0, -10, 0, -0.04, 0, 0.1 }, stepR = { 0, 10, 0, 0.04, 0, 0.1 } } },
	{ 1.2, "io", rest = true },
} }
C.bite = { len = 0.74, hit = 0.26, mood = { { 0, "angry" }, { 0.2, "shout" }, { 0.3, "angry" } }, keys = { -- клюёт дважды
	{ 0.16, "out", { hip = { -12, 0, 0, 0, 0, -0.1 }, neck = { -30, 0, 0 }, head = { 20, 0, 0 }, wingR = { 0, 30, -30 }, wingL = { 0, -30, 30 }, jaw = { 20 } } },
	{ 0.26, "in", { root = { 0, 0, 0, 0, 0, 0.5 }, hip = { 30, 0, 0, 0, 0, 0.06 }, neck = { 40, 0, 0, 0, 0, 0 }, head = { -30, 0, 0, 0, 0, 0.08 }, wingR = { 0, 40, 20 }, wingL = { 0, -40, -20 }, jaw = { -4 }, stepL = { 0, 0, 0, 0, 0, 0.16 } } },
	{ 0.36, "io", { hip = { 14, 0, 0, 0, 0, 0.04 }, neck = { 4, 0, 0 }, head = { -6, 0, 0 }, jaw = { 18 } } },
	{ 0.44, "in", { hip = { 32, 0, 0, 0, 0, 0.06 }, neck = { 44, 0, 0 }, head = { -32, 0, 0, 0, 0, 0.08 }, jaw = { -4 } } },
	{ 0.74, "io", rest = true },
} }
C.charge = { len = 0.95, hit = 0.42, mood = { { 0, "angry" }, { 0.26, "shout" }, { 0.7, "angry" } }, keys = {
	{ 0.2, "out", wings(20, -30, 10, { root = { 0, 0, 0, 0, 0, -0.24 }, hip = { 16, 0, 0, 0, -0.1, -0.06 } }) },
	{ 0.42, "in", wings(-20, -66, 0, { root = { 0, 0, 0, 0, 0.3, 1.0 }, hip = { 62, 0, 0, 0, 0, 0 }, neck = { 10, 0, 0 }, head = { -50, 0, 0 }, stepL = { 80, 0, 0, 0, 0.16, -0.36 }, stepR = { 80, 0, 0, 0, 0.16, -0.36 } }) },
	{ 0.56, "out", wings(50, 0, 20, { root = { 0, 0, 0, 0, 0.36, 0.9 }, hip = { -20, 0, 0, 0, 0, 0 }, head = { 0, 0, 0 }, neck = { 0, 0, 0 } }) },
	{ 0.72, "in", { root = { 0, 0, 0, 0, 0, 0.7 }, stepL = { 0, 0, 0, 0, 0, 0.1 }, stepR = { 0, 0, 0, 0, 0, 0 } } },
	{ 0.95, "io", rest = true },
} }
C.shoot = { len = 0.76, hit = 0.28, mood = { { 0, "angry" }, { 0.24, "shout" }, { 0.5, "angry" } }, keys = { -- взмах вперёд: перья летят
	{ 0.2, "out", wings(46, -40, 20, { hip = { -14, 0, 0, 0, 0.0, -0.08 } }) },
	{ 0.28, "in", wings(0, 74, 0, { root = { 0, 0, 0, 0, 0.04, 0.1 }, hip = { 14, 0, 0, 0, 0, 0.08 }, jaw = { 18 } }) },
	{ 0.4, "out", wings(-20, 84, -10, { root = { 0, 0, 0, 0, 0, -0.06 } }) },
	{ 0.76, "io", rest = true },
} }
C.guard = { len = 0.7, hit = 0.1, mood = { { 0, "scared" }, { 0.3, "angry" } }, keys = {
	{ 0.1, "snap", { hip = { 16, 0, 0, 0, -0.1, -0.06 }, wingR = { 0, -80, -12 }, tipR = { 0, -58, 0 }, wingL = { 0, 80, 12 }, tipL = { 0, 58, 0 } } },
	{ 0.18, "out", { root = { 0, 0, 0, 0, 0, -0.18 } } },
	{ 0.44, "settle", { root = { 0, 0, 0, 0, 0, -0.14 } } },
	{ 0.7, "io", rest = true },
} }
C.dodge = { len = 0.7, hit = 0.18, mood = { { 0, "scared" }, { 0.24, "sly" } }, keys = {
	{ 0.08, "out", wings(40, 0, 20, { hip = { 6, 0, 0, 0, -0.1, 0 } }) },
	{ 0.22, "out", wings(-40, 0, -30, { root = { 0, 0, 14, -0.6, 0.6, -0.16 }, stepL = { 50, 0, 0, 0, 0.1, 0 }, stepR = { 50, 0, 0, 0, 0.1, 0 } }) },
	{ 0.36, "io", wings(30, 0, 20, { root = { 0, 0, 0, -0.72, 0.4, -0.1 } }) },
	{ 0.48, "in", { root = { 0, 0, 0, -0.72, 0, -0.1 }, stepL = base.stepL, stepR = base.stepR } },
	{ 0.7, "io", rest = true },
} }
C.hurt = { len = 0.5, mood = { { 0, "hurt" }, { 0.4, "angry" } }, keys = {
	{ 0.06, "snap", wings(10, 0, 20, { root = { 0, 0, 0, 0, 0.05, -0.2 }, hip = { -24, -16, 8, 0, 0, 0 }, neck = { 20, 0, 0 }, head = { -30, 14, 10 } }) },
	{ 0.22, "settle", { root = { 0, 0, 0, 0, 0, -0.22 }, hip = { 6, 0, 0, 0, -0.03, 0 }, head = { 0, -10, 0 } } },
	{ 0.5, "io", rest = true },
} }
C.hurt_big = { len = 0.95, mood = { { 0, "hurt" }, { 0.78, "angry" } }, keys = {
	{ 0.08, "snap", wings(30, 40, 30, { root = { -20, 0, 0, 0, 0.3, -0.4 }, hip = { -30, 0, 0, 0, 0, 0 }, neck = { 30, 0, 0 }, head = { -20, 0, 20 }, stepL = { -50, 0, 0, 0, 0.1, 0.2 }, stepR = { -50, 0, 0, 0, 0.16, 0.24 } }) },
	{ 0.24, "io", wings(-30, 20, -20, { root = { 10, 0, 0, 0, 0.32, -0.62 } }) },
	{ 0.38, "in", wings(40, 0, 20, { root = { 0, 0, 0, 0, 0, -0.74 }, hip = { 14, 0, 0, 0, -0.1, 0 }, stepL = { 0, -10, 0, -0.05, 0, 0.1 }, stepR = { 0, 10, 0, 0.05, 0, 0 } }) },
	{ 0.95, "io", rest = true },
} }
C.knockdown = { len = 0.8, hold = true, mood = { { 0, "hurt" }, { 0.5, "dizzy" } }, keys = {
	{ 0.12, "out", wings(30, 30, 20, { root = { -40, 0, 0, 0, 0.3, -0.4 } }) },
	{ 0.36, "in", wings(6, 0, 0, { root = { -90, 0, 0, 0, 0.42, -0.4 }, hip = { 0, 0, 0, 0, 0, 0 }, neck = { 10, 0, 0 }, stepL = { -40, 0, 0, -0.04, 0.12, 0.14 }, stepR = { -30, 0, 0, 0.04, 0.16, 0.1 } }) },
	{ 0.46, "out", { root = { -90, 0, 0, 0, 0.52, -0.5 } } },
	{ 0.58, "in", { root = { -90, 0, 0, 0, 0.42, -0.55 } } },
} }
C.ko = { len = 1.2, hold = true, mood = { { 0, "hurt" }, { 0.5, "dizzy" }, { 0.85, "dead" } }, keys = {
	{ 0.12, "snap", wings(20, 0, 20, { hip = { -20, 0, 0, 0, 0, 0 }, head = { -30, 0, 0 } }) },
	{ 0.4, "io", wings(-50, 0, -10, { hip = { 14, 0, 12, 0, -0.06, 0 }, head = { 20, 0, -20 } }) },
	{ 0.68, "in", wings(8, 0, 4, { root = { -90, 0, 0, 0, 0.42, 0.2 }, hip = { 0, 0, 0, 0, 0, 0 }, neck = { -10, 0, 0 }, head = { -10, 0, 14 }, stepL = { -40, 0, 0, -0.04, 0.12, 0.14 }, stepR = { -30, 0, 0, 0.04, 0.16, 0.1 } }) },
	{ 0.78, "out", wings(20, 0, 10, { root = { -90, 0, 0, 0, 0.5, 0.2 } }) },
	{ 0.9, "in", wings(4, 0, 2, { root = { -90, 0, 0, 0, 0.42, 0.2 } }) },
	{ 1.2, "lin", { jaw = { 10 } } },
} }
C.dizzy = { len = 1.6, loop = true, mood = { { 0, "dizzy" } }, fn = function(t: number, P: any)
	local w = t / 1.6 * 2 * pi
	P.hip[1], P.hip[3], P.hip[4] = cos(w) * 7, sin(w) * 12, sin(w) * 0.07
	P.neck[1], P.neck[3], P.head[3] = cos(w - 0.5) * 16, sin(w - 0.5) * 18, sin(w - 1) * 16
	flap(P, -40 + sin(w) * 10, -14, 0)
end }
C.born = { len = 1.0, mood = { { 0, "blink" }, { 0.44, "shout" }, { 0.8, "angry" } }, keys = {
	{ 0, "lin", wings(-80, 60, -10, { hip = { 20, 0, 0, 0, -0.14, 0 }, neck = { 30, 0, 0 } }) },
	{ 0.3, "io", { hip = { 24, 0, 0, 0, -0.16, 0 } } },
	{ 0.5, "out", wings(60, 0, 24, { root = { 0, 0, 0, 0, 0.4, 0 }, hip = { -20, 0, 0, 0, 0, 0 }, neck = { -10, 0, 0 }, head = { -10, 0, 0 }, jaw = { 16 } }) },
	{ 0.68, "in", wings(-30, 0, -10, { root = { 0, 0, 0, 0, 0, 0 }, hip = { 10, 0, 0, 0, -0.1, 0 } }) },
	{ 1.0, "settle", rest = true },
} }
C.win1 = { len = 0.8, loop = true, mood = { { 0, "shout" } }, fn = function(t: number, P: any)
	local w = t / 0.4 * 2 * pi
	P.root[5] = max(0, sin(w / 2 * 1)) * 0.22
	P.hip[1], P.hip[2] = -16, sin(w / 2) * 14
	P.neck[1], P.head[1] = -6, 4 + sin(w) * 5
	flap(P, 44 + sin(w) * 26, 20 + sin(w - 1) * 20, 0)
end }
C.lose = { len = 2.2, loop = true, mood = { { 0, "hurt" } }, fn = function(t: number, P: any)
	local a = sin(t / 2.2 * 2 * pi)
	P.hip[1], P.hip[5], P.neck[1], P.head[1], P.head[3] = 14, -0.08 + a * 0.01, 34, 10 + a * 3, a * 8
	flap(P, -82, -6, 20)
end }

-- ==== дракон: приёмы двуногого, свои замахи и хвост
local dragon: any = { base = table.clone(Biped.base), lag = table.clone(Biped.lag), clips = {}, soft = true }
for name, clip in Biped.clips do
	dragon.clips[name] = table.clone(clip)
end
dragon.base.hip, dragon.base.torso, dragon.base.head, dragon.base.neck = { 0, 10, 0, 0, -0.05, 0 }, { 2, 6, 0 }, { -4, -14, 0 }, { 0, 0, 0 }
dragon.base.armR, dragon.base.armL, dragon.base.foreR, dragon.base.foreL = { -34, 0, 14 }, { -40, 0, -14 }, { -62, 0, 0 }, { -58, 0, 0 }
dragon.base.wingR, dragon.base.wingL, dragon.base.tipR, dragon.base.tipL = { 0, 34, 34 }, { 0, -34, -34 }, { 0, 14, -34 }, { 0, -14, 34 }
dragon.tune = function(P: any)
	P.torso[1] *= 0.72
	P.torso[2] *= 0.7
	P.hip[2] *= 0.7
	P.neck[1] += P.torso[1] * -0.12
end
dragon.live = function(t: number, P: any, clip: string)
	local still = clip == "ko" or clip == "knockdown"
	for i = 1, 4 do
		local tail = P["tail" .. i]
		if still then
			tail[1] += 6
		else
			tail[2] += sin(t * 2.2 - i * 0.6) * (5 + i * 2.5) - P.hip[2] * 0.12
			tail[1] += sin(t * 1.7 - i * 0.5) * 3
		end
	end
	if not still then
		local a = if clip == "run" or clip == "slam" or clip:sub(1, 3) == "win" then sin(t * 13) * 26 else sin(t * 2.4) * 5
		P.wingR[3] += a
		P.wingL[3] -= a
		P.tipR[3] += sin(t * (if a > 6 or a < -6 then 13 else 2.4) - 1) * math.abs(a) * 0.5
		P.tipL[3] -= sin(t * (if a > 6 or a < -6 then 13 else 2.4) - 1) * math.abs(a) * 0.5
	end
end
dragon.clips.bite = { len = 0.82, hit = 0.34, mood = { { 0, "shout" }, { 0.34, "angry" } }, keys = {
	{ 0.22, "out", { hip = { -8, 0, 0, 0, -0.06, -0.16 }, torso = { -20, 0, 0 }, neck = { -34, 0, 0 }, head = { 26, 0, 0 }, jaw = { 30 }, armR = { 10, 0, 40 }, armL = { 10, 0, -40 } } },
	{ 0.34, "in", { root = { 0, 0, 0, 0, 0, 0.6 }, hip = { 14, 0, 0, 0, -0.14, 0.14 }, torso = { 32, 0, 0 }, neck = { 48, 0, 0, 0, 0, 0.05 }, head = { -62, 0, 0, 0, 0, 0.05 }, jaw = { -6 }, armR = { 50, 0, 20 }, armL = { 50, 0, -20 }, stepL = { 0, 0, 0, 0, 0, 0.4 }, stepR = { 34, 20, 0, 0, 0.08, -0.4 } } },
	{ 0.44, "lin", { head = { -62, 0, 18 } } },
	{ 0.54, "io", { head = { -62, 0, -18 } } },
	{ 0.82, "io", rest = true },
} }
dragon.clips.beam = { len = 1.5, hit = 0.5, mood = { { 0, "angry" }, { 0.44, "shout" }, { 1.2, "angry" } }, fn = function(t: number, P: any)
	if t > 0.5 and t < 1.15 then
		P.root[4] += sin(t * 90) * 0.016
		P.head[2] += sin((t - 0.5) * 9) * 10
	end
end, keys = {
	{ 0.36, "out", { hip = { -8, 0, 0, 0, 0, -0.14 }, torso = { -24, 0, 0 }, neck = { -34, 0, 0 }, head = { 24, 0, 0 }, armR = { 20, 0, 40 }, armL = { 20, 0, -40 } } },
	{ 0.5, "in", { hip = { 8, 0, 0, 0, -0.16, 0.12 }, torso = { 24, 0, 0 }, neck = { 44, 0, 0 }, head = { -58, 0, 0 }, jaw = { 20 }, armR = { 60, 0, 30 }, armL = { 60, 0, -30 }, stepL = { 0, -10, 0, -0.08, 0, 0.36 }, stepR = { 0, 20, 0, 0.08, 0, -0.3 } } },
	{ 1.15, "lin", { root = { 0, 0, 0, 0, 0, -0.16 } } },
	{ 1.5, "io", rest = true },
} }
dragon.clips.shoot = { len = 0.8, hit = 0.32, mood = { { 0, "angry" }, { 0.26, "shout" }, { 0.5, "angry" } }, keys = {
	{ 0.24, "out", { torso = { -20, 0, 0 }, neck = { -30, 0, 0 }, head = { 20, 0, 0 } } },
	{ 0.32, "in", { root = { 0, 0, 0, 0, 0, 0.1 }, torso = { 20, 0, 0 }, neck = { 36, 0, 0 }, head = { -46, 0, 0 }, jaw = { 18 } } },
	{ 0.4, "snap", { root = { 0, 0, 0, 0, 0, -0.08 }, torso = { 8, 0, 0 }, neck = { 16, 0, 0 }, head = { -26, 0, 0 }, jaw = { 10 } } },
	{ 0.8, "io", rest = true },
} }
dragon.clips.slash = { len = 0.95, hit = 0.42, mood = { { 0, "sly" }, { 0.3, "shout" }, { 0.7, "angry" } }, keys = { -- хвостом с разворота
	{ 0.16, "out", { hip = { 0, 34, 0, 0, -0.1, 0 }, torso = { 10, 20, 0 }, head = { 0, -40, 0 } } },
	{ 0.42, "in", { root = { 0, -200, 0, 0, 0, 0.4 }, hip = { 14, 0, 0, 0, -0.16, 0 }, torso = { 20, 0, 0 }, tail1 = { 8, -30, 0 }, tail2 = { 0, -24, 0 }, tail3 = { 0, -20, 0 } } },
	{ 0.6, "out", { root = { 0, -330, 0, 0, 0, 0.3 }, tail1 = { 0, 20, 0 }, tail2 = { 0, 16, 0 }, tail3 = { 0, 10, 0 } } },
	{ 0.95, "io", { root = { 0, -360, 0, 0, 0, 0 }, hip = dragon.base.hip, torso = dragon.base.torso, head = dragon.base.head, tail1 = { 0, 0, 0 }, tail2 = { 0, 0, 0 }, tail3 = { 0, 0, 0 } } },
} }

return { bird = { base = base, lag = lag, clips = C, live = function(t: number, P: any, clip: string)
	P.tail1[1] += if clip:sub(1, 4) == "tell" then 14 + sin(t * 14) * 6 else sin(t * 2.6) * 4
end }, dragon = dragon } :: any
