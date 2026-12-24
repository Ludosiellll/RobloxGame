--!strict
-- Четвероногие. Корпус держит hip (rx + — носом вниз), лапы — step{F|B}{L|R} = { носок, разворот, наклон, x, y, z } от своих мест.
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
type Pose = { [string]: { number } }

local base: Pose = {
	hip = { 2, 6, 0, 0, -0.035, 0 }, torso = { 0, 0, 0 }, neck = { 6, 0, 0 }, head = { -8, -6, 0 }, earL = { 0, 0, 0 }, earR = { 0, 0, 0 },
	stepFL = { 0, -6, 0, 0, 0, 0.12 }, stepFR = { 0, 10, 0, 0, 0, -0.04 }, stepBL = { 0, -8, 0, 0, 0, -0.02 }, stepBR = { 0, 12, 0, 0.02, 0, -0.12 },
}
local lag = { neck = 0.012, head = 0.03, jaw = 0.02, earL = 0.06, earR = 0.06 }
local C: { [string]: any } = {}

-- хвост, уши и хобот живут в любом клипе
local function live(t: number, P: any, clip: string)
	if clip == "ko" or clip == "knockdown" then
		return
	end
	local fast = if clip:sub(1, 4) == "tell" or clip:sub(1, 3) == "win" then 2.4 else 1
	for i = 1, 5 do
		local tail = P["tail" .. i]
		tail[2] += sin(t * 3.1 * fast - i * 0.7) * (7 + i * 3)
		tail[1] += (if i == 1 then 34 elseif i < 4 then 9 else -4) + sin(t * 2.3 - i * 0.6) * 4
	end
	for i = 1, 4 do
		P["trunk" .. i][1] += sin(t * 2 - i * 0.7) * 5
		P["trunk" .. i][3] += sin(t * 1.4 - i * 0.6) * 5
	end
	local a = sin(t * 2.6)
	local twitch = max(0, sin(t * 1.7) - 0.86) * 90
	P.earL[3] += a * 2 + twitch
	P.earR[3] -= a * 2
end

C.idle = { len = 2.6, loop = true, fn = function(t: number, P: any)
	local w = t / 2.6 * 2 * pi
	local a, b = sin(w), sin(w - 0.8)
	P.hip[5] += a * 0.016 - 0.012
	P.hip[3] += b * 1.6
	P.neck[1] += b * 3
	P.head[1] -= a * 3
	P.head[3] += b * 3
end }
-- ==== стойки зверя, имена те же, что у двуногого
local function stand(name: string, len: number, fn: (number, any) -> ())
	C["idle_" .. name] = { len = len, loop = true, fn = function(t: number, P: any)
		fn(t / len * 2 * pi, P)
	end }
end
stand("boast", 3, function(w, P) -- грудь вперёд, лапа на весу
	local a = sin(w)
	P.hip[1], P.hip[2], P.hip[5] = -11, 10, 0.01
	P.neck[1], P.head[1], P.head[2], P.head[3] = -12 + a * 2, 2, a * 14, 6
	P.stepFR[1], P.stepFR[5], P.stepFR[6] = 46, 0.24 + a * 0.03, 0.1
end)
stand("slouch", 3.6, function(w, P) -- голова у земли
	local a = sin(w)
	P.hip[1], P.hip[5] = 8, -0.09 + a * 0.012
	P.neck[1], P.head[1], P.head[3] = 46 + a * 4, -20, 10 + a * 4
	P.earL[3], P.earR[3] = 34, -34
end)
stand("stately", 4, function(w, P) -- сидит
	local a = sin(w)
	P.hip[1], P.hip[2], P.hip[5], P.hip[6] = -36, 0, -0.1 + a * 0.006, -0.06
	P.neck[1], P.head[1], P.head[2] = 14, 18, sin(w - 0.5) * 18
	P.stepFL[6], P.stepFR[6], P.stepBL[6], P.stepBR[6] = -0.06, -0.06, 0.16, 0.16
	P.stepBL[4], P.stepBR[4] = -0.08, 0.08
end)
stand("bounce", 0.8, function(w, P) -- зовёт играть
	local a, up = sin(w), abs(sin(w))
	P.root[5] = up * 0.1
	P.hip[1], P.hip[2], P.hip[3], P.hip[5] = 8 - up * 12, a * 9, a * 4, -0.09 * (1 - up)
	P.neck[1], P.head[3] = 0, a * -12
	P.stepFL[1], P.stepFR[1], P.stepFL[5], P.stepFR[5] = up * 30, up * 30, up * 0.1, up * 0.1
end)
stand("sneak", 3, function(w, P) -- припал грудью, зад вверх, виляет
	local a = sin(w * 2)
	P.hip[1], P.hip[3], P.hip[4], P.hip[5] = 22, a * 5, a * 0.03, -0.12
	P.neck[1], P.head[1], P.head[2] = 24, -40, sin(w) * 14
	P.stepFL[6], P.stepFR[6] = 0.22, 0.12
end)
stand("flail", 1.2, function(w, P) -- трясёт головой, перебирает лапами
	local a, b = sin(w), sin(w * 2)
	P.hip[2], P.hip[3], P.hip[5] = a * 9, b * 4, -0.05
	P.neck[1], P.head[2], P.head[3] = 2, a * 20, 20 + b * 14
	P.stepFL[5], P.stepFR[5] = max(0, b) * 0.12, max(0, -b) * 0.12
end)
stand("shrink", 2, function(w, P) -- прижался к земле и дрожит
	local z = sin(w * 12)
	P.hip[1], P.hip[4], P.hip[5], P.hip[6] = -4, z * 0.006, -0.17, -0.08
	P.neck[1], P.head[1], P.head[2] = 22, -6, sin(w) * 16
	P.earL[3], P.earR[3] = 46, -46
	P.stepFL[4], P.stepFR[4] = 0.05, -0.05
end)
C.walk = { len = 0.8, loop = true, fn = function(t: number, P: any)
	local w = t / 0.8 * 2 * pi
	for name, shift in { FL = 0, BR = 0.35, FR = pi, BL = pi + 0.35 } :: { [string]: number } do
		local s, p = P["step" .. name], w + shift
		local up = max(0, cos(p))
		s[1], s[2], s[4], s[5], s[6] = up * 30, 0, 0, up * up * 0.16, sin(p) * 0.24
	end
	P.hip[1], P.hip[2], P.hip[3], P.hip[5] = sin(2 * w) * 2.5, sin(w) * 4, cos(w) * 3, -0.03 + abs(cos(w)) * 0.035
	P.neck[1] = 6 + sin(2 * w - 0.6) * 5
	P.head[1], P.head[2] = -8 - sin(2 * w - 0.9) * 4, sin(w) * -5
end }
C.run = { len = 0.46, loop = true, fn = function(t: number, P: any) -- галоп: передние вместе, задние вслед
	local w = t / 0.46 * 2 * pi
	for name, shift in { FL = 0.35, FR = 0, BL = pi + 0.5, BR = pi + 0.2 } :: { [string]: number } do
		local s, p = P["step" .. name], w + shift
		local up = max(0, cos(p))
		s[1], s[2], s[4], s[5], s[6] = up * 50 - 10, 0, 0, up * 0.24, sin(p) * 0.42
	end
	P.root[5] = max(0, sin(w - 0.6)) * 0.14
	P.hip[1], P.hip[2], P.hip[5] = sin(w) * 13, 0, -0.03
	P.neck[1] = 22 - sin(w - 0.4) * 12
	P.head[1] = -24 + sin(w - 0.8) * 8
	P.earL[1], P.earR[1] = -34, -34
end }

local function growl(speed: number, k: number): (number, any) -> ()
	return function(t: number, P: any)
		local a = sin(t * speed)
		P.hip[5] += a * 0.008 * k
		P.hip[4] += sin(t * speed * 2.3) * 0.004 * k
		P.neck[1] += a * k
		P.jaw[1] += abs(a) * 3
	end
end
C.tell_hit = { len = 2, hold = true, mood = { { 0, "angry" } }, fn = growl(11, 1.4), keys = {
	{ 0.12, "out", { hip = { -4, 4, 0, 0, 0.03, 0.04 } } },
	{ 0.42, "back", { hip = { 15, 14, -3, 0, -0.1, -0.24 }, neck = { 26, -8, 0 }, head = { -34, -10, 6 }, stepFL = { 0, -10, 0, -0.03, 0, 0.26 }, stepFR = { 40, 10, 0, 0.05, 0.2, 0.12 }, stepBL = { 0, -10, 0, -0.03, 0, -0.1 }, stepBR = { 0, 14, 0, 0.03, 0, -0.18 } } },
	{ 2, "lin", { hip = { 18, 16, -4, 0, -0.12, -0.28 } } },
} }
C.tell_guard = { len = 2, hold = true, mood = { { 0, "scared" } }, fn = growl(17, 0.8), keys = {
	{ 0.1, "out", { hip = { 0, 0, 0, 0, 0.03, 0 } } },
	{ 0.36, "back", { hip = { -4, 0, 0, 0, -0.17, -0.1 }, neck = { 44, 0, 0 }, head = { -18, 0, 0 }, earL = { -20, 0, 40 }, earR = { -20, 0, -40 }, stepFL = { 0, -20, 0, -0.1, 0, 0.1 }, stepFR = { 0, 20, 0, 0.1, 0, 0.1 }, stepBL = { 0, -14, 0, -0.08, 0, 0 }, stepBR = { 0, 14, 0, 0.08, 0, 0 } } },
} }
C.tell_dodge = { len = 1.1, loop = true, mood = { { 0, "sly" } }, fn = function(t: number, P: any)
	local w = t / 0.55 * 2 * pi
	local a, b = sin(w), abs(cos(w))
	P.hip[1], P.hip[2], P.hip[3], P.hip[4], P.hip[5] = 10, a * 10, a * -8, a * 0.16, -0.13 + b * 0.07
	P.neck[1], P.neck[3] = 14, a * 12
	P.head[1], P.head[3] = -20, a * 10
	for name, d in { FL = -1, BL = -1, FR = 1, BR = 1 } :: { [string]: number } do
		local s = P["step" .. name]
		s[2], s[4], s[5], s[6] = d * 12, d * 0.1, max(0, -a * d) * 0.1, if name:sub(1, 1) == "F" then 0.12 else -0.06
	end
end }

-- ==== удары
C.jab = { len = 0.66, hit = 0.22, mood = { { 0, "angry" }, { 0.14, "shout" }, { 0.46, "angry" } }, keys = {
	{ 0.12, "out", { root = { 0, 0, 0, 0, 0, -0.06 }, hip = { -14, 16, 0, 0, 0.0, -0.14 }, neck = { -6, 0, 0 }, head = { 4, -16, 0 }, stepFR = { 40, 0, 0, 0.12, 0.34, -0.04 } } },
	{ 0.22, "in", { root = { 0, 0, 0, 0, 0, 0.44 }, hip = { -6, -22, 8, 0, 0.03, 0.18 }, neck = { 14, 0, 0 }, head = { -8, 18, 0 }, stepFR = { -40, -20, 0, -0.22, 0.36, 0.72 }, stepFL = { 0, 0, 0, 0, 0, 0.2 }, stepBL = { 20, 0, 0, 0, 0.03, -0.3 }, stepBR = { 20, 0, 0, 0, 0.03, -0.38 } } },
	{ 0.32, "lin", { root = { 0, 0, 0, 0, 0, 0.48 }, stepFR = { -20, -30, 0, -0.34, 0.2, 0.7 } } },
	{ 0.66, "io", rest = true },
} }
C.slash = { len = 0.9, hit = 0.36, mood = { { 0, "angry" }, { 0.24, "shout" }, { 0.66, "angry" } }, keys = {
	{ 0.26, "out", { root = { 0, 0, 0, 0, 0, -0.1 }, hip = { -34, 20, 0, 0, 0.12, -0.16 }, neck = { 20, 0, 0 }, head = { 14, -14, 0 }, stepFR = { 50, 0, 0, 0.2, 0.86, 0.0 }, stepFL = { 40, 0, 0, -0.1, 0.6, 0.1 } } },
	{ 0.36, "in", { root = { 0, 0, 0, 0, 0, 0.56 }, hip = { 6, -20, 6, 0, -0.02, 0.2 }, neck = { 20, 0, 0 }, head = { -20, 14, 0 }, stepFR = { -30, -20, 0, -0.3, 0.12, 0.76 }, stepFL = { 0, 0, 0, 0, 0.0, 0.3 }, stepBL = { 20, 0, 0, 0, 0.03, -0.3 }, stepBR = { 20, 0, 0, 0, 0.03, -0.36 } } },
	{ 0.56, "settle", { hip = { 9, -26, 6, 0, -0.06, 0.2 } } },
	{ 0.9, "io", rest = true },
} }
C.slam = { len = 1.15, hit = 0.56, mood = { { 0, "angry" }, { 0.28, "shout" }, { 0.84, "angry" } }, keys = {
	{ 0.14, "out", { hip = { 10, 0, 0, 0, -0.16, 0 }, head = { -14, 0, 0 } } },
	{ 0.4, "out", { root = { 0, 0, 0, 0, 0.3, 0.2 }, hip = { -52, 0, 0, 0, 0.22, -0.14 }, neck = { 28, 0, 0 }, head = { 22, 0, 0 }, stepFL = { 60, 0, 0, -0.04, 0.96, 0.02 }, stepFR = { 60, 0, 0, 0.04, 1.0, 0.0 }, stepBL = { 24, 0, 0, 0, -0.1, 0.1 }, stepBR = { 24, 0, 0, 0, -0.1, 0.1 } } },
	{ 0.48, "io", { root = { 0, 0, 0, 0, 0.34, 0.34 }, hip = { -56, 0, 0, 0, 0.24, -0.14 } } },
	{ 0.56, "in", { root = { 0, 0, 0, 0, 0, 0.56 }, hip = { 16, 0, 0, 0, -0.14, 0.12 }, neck = { 34, 0, 0 }, head = { -36, 0, 0 }, stepFL = { 0, -20, 0, -0.14, 0, 0.3 }, stepFR = { 0, 20, 0, 0.14, 0, 0.3 }, stepBL = { 30, 0, 0, 0, 0.1, -0.16 }, stepBR = { 30, 0, 0, 0, 0.1, -0.16 } } },
	{ 0.78, "settle", { hip = { 12, 0, 0, 0, -0.2, 0.12 }, neck = { 40, 0, 0 } } },
	{ 1.15, "io", rest = true },
} }
C.kick = { len = 0.95, hit = 0.42, mood = { { 0, "sly" }, { 0.34, "shout" }, { 0.7, "sly" } }, keys = { -- разворот и задними копытами
	{ 0.22, "io", { root = { 0, 150, 0, 0, 0.04, 0.24 }, hip = { 8, 0, 0, 0, -0.1, 0.1 }, neck = { 10, 0, 0 }, head = { -4, 26, 0 } } },
	{ 0.32, "io", { root = { 0, 178, 0, 0, 0, 0.36 }, hip = { 20, 0, 0, 0, -0.08, 0.16 }, stepBL = { 60, 0, 0, 0, 0.3, 0.16 }, stepBR = { 60, 0, 0, 0, 0.3, 0.16 } } },
	{ 0.42, "in", { root = { 0, 180, 0, 0, 0, 0.5 }, hip = { 36, 0, 0, 0, 0.12, 0.06 }, neck = { -10, 0, 0 }, head = { -20, 34, 0 }, stepBL = { 80, 0, 0, 0, 0.78, -0.6 }, stepBR = { 80, 0, 0, 0, 0.84, -0.66 } } },
	{ 0.54, "lin", { hip = { 34, 0, 0, 0, 0.12, 0.06 } } },
	{ 0.7, "io", { root = { 0, 190, 0, 0, 0, 0.3 }, hip = { 2, 0, 0, 0, -0.06, 0 }, stepBL = { 0, 0, 0, 0, 0, 0 }, stepBR = { 0, 0, 0, 0, 0, 0 } } },
	{ 0.95, "io", { root = { 0, 360, 0, 0, 0, 0 }, hip = base.hip, neck = base.neck, head = base.head, stepBL = base.stepBL, stepBR = base.stepBR } },
} }
C.bite = { len = 0.78, hit = 0.32, mood = { { 0, "shout" }, { 0.32, "angry" } }, keys = {
	{ 0.2, "out", { root = { 0, 0, 0, 0, 0, -0.14 }, hip = { -4, 0, 0, 0, -0.14, -0.2 }, neck = { -22, 0, 0 }, head = { -4, 0, 0 }, jaw = { 26 } } },
	{ 0.32, "in", { root = { 0, 0, 0, 0, 0.05, 0.56 }, hip = { 8, 0, 0, 0, 0.0, 0.24 }, neck = { 44, 0, 0, 0, 0, 0.08 }, head = { -42, 0, 0, 0, 0, 0.06 }, jaw = { -6 }, stepFL = { 0, 0, 0, 0, 0, 0.3 }, stepFR = { 0, 0, 0, 0, 0, 0.3 }, stepBL = { 34, 0, 0, 0, 0.05, -0.34 }, stepBR = { 34, 0, 0, 0, 0.05, -0.38 } } },
	{ 0.42, "lin", { head = { -42, 0, 16, 0, 0, 0.06 } } },
	{ 0.52, "io", { head = { -42, 0, -16, 0, 0, 0.06 } } },
	{ 0.78, "io", rest = true },
} }
C.charge = { len = 0.95, hit = 0.44, mood = { { 0, "angry" }, { 0.3, "shout" }, { 0.7, "angry" } }, keys = {
	{ 0.14, "out", { hip = { 10, 0, 0, 0, -0.08, -0.14 }, neck = { 40, 0, 0 }, head = { -4, 0, 0 }, stepFR = { 40, 0, 0, 0, 0.16, 0.12 } } },
	{ 0.26, "io", { root = { 0, 0, 0, 0, 0, -0.2 }, hip = { 14, 0, 0, 0, -0.12, -0.2 }, stepFR = { 20, 0, 0, 0, 0, -0.18 } } },
	{ 0.44, "in", { root = { 0, 0, 0, 0, 0.05, 1.02 }, hip = { 4, 0, 0, 0, 0.0, 0.2 }, neck = { 62, 0, 0 }, head = { 4, 0, 0 }, stepFL = { 40, 0, 0, 0, 0.12, -0.2 }, stepFR = { 40, 0, 0, 0, 0.12, -0.3 }, stepBL = { 50, 0, 0, 0, 0.08, -0.46 }, stepBR = { 50, 0, 0, 0, 0.08, -0.5 } } },
	{ 0.52, "out", { root = { 0, 0, 0, 0, 0.1, 1.08 }, hip = { 14, 0, 0, 0, 0.06, 0.1 } } },
	{ 0.66, "io", { root = { 0, 0, 0, 0, 0, 0.94 }, neck = { -10, 0, 0 }, head = { -14, 0, 0 }, stepFL = { 0, 0, 0, 0, 0, 0.2 }, stepFR = { 0, 0, 0, 0, 0, 0.2 }, stepBL = { 0, 0, 0, 0, 0, 0 }, stepBR = { 0, 0, 0, 0, 0, 0 } } },
	{ 0.95, "io", rest = true },
} }
C.shoot = { len = 0.8, hit = 0.32, mood = { { 0, "angry" }, { 0.26, "shout" }, { 0.5, "angry" } }, keys = {
	{ 0.24, "out", { hip = { -10, 0, 0, 0, 0.0, -0.14 }, neck = { -26, 0, 0 }, head = { -6, 0, 0 } } },
	{ 0.32, "in", { root = { 0, 0, 0, 0, 0, 0.1 }, hip = { 8, 0, 0, 0, -0.08, 0.14 }, neck = { 38, 0, 0 }, head = { -38, 0, 0 }, jaw = { 16 } } },
	{ 0.4, "snap", { root = { 0, 0, 0, 0, 0, -0.08 }, hip = { 2, 0, 0, 0, -0.06, -0.06 }, neck = { 14, 0, 0 }, head = { -28, 0, 0 }, jaw = { 10 } } },
	{ 0.8, "io", rest = true },
} }
C.beam = { len = 1.5, hit = 0.5, mood = { { 0, "angry" }, { 0.44, "shout" }, { 1.2, "angry" } }, fn = function(t: number, P: any)
	if t > 0.5 and t < 1.15 then
		P.root[4] += sin(t * 90) * 0.016
		P.head[1] += sin(t * 70) * 1.5
	end
end, keys = {
	{ 0.36, "out", { hip = { -14, 0, 0, 0, 0.0, -0.16 }, neck = { -34, 0, 0 }, head = { 0, 0, 0 } } },
	{ 0.5, "in", { hip = { 10, 0, 0, 0, -0.1, 0.1 }, neck = { 40, 0, 0 }, head = { -44, 0, 0 }, jaw = { 18 }, stepFL = { 0, -10, 0, -0.08, 0, 0.22 }, stepFR = { 0, 10, 0, 0.08, 0, 0.22 } } },
	{ 1.15, "lin", { root = { 0, 0, 0, 0, 0, -0.18 } } },
	{ 1.5, "io", rest = true },
} }

-- ==== ответы и урон
C.guard = { len = 0.7, hit = 0.1, mood = { { 0, "scared" }, { 0.3, "angry" } }, keys = {
	{ 0.1, "snap", { hip = { -4, 0, 0, 0, -0.18, -0.1 }, neck = { 48, 0, 0 }, head = { -14, 0, 0 }, stepFL = { 0, -20, 0, -0.1, 0, 0.14 }, stepFR = { 0, 20, 0, 0.1, 0, 0.14 } } },
	{ 0.18, "out", { root = { 0, 0, 0, 0, 0, -0.2 } } },
	{ 0.44, "settle", { root = { 0, 0, 0, 0, 0, -0.16 } } },
	{ 0.7, "io", rest = true },
} }
C.dodge = { len = 0.62, hit = 0.18, mood = { { 0, "scared" }, { 0.2, "sly" } }, keys = {
	{ 0.07, "out", { hip = { 4, 0, -8, 0, -0.16, 0 } } },
	{ 0.2, "out", { root = { 0, -20, 0, -0.75, 0.2, -0.12 }, hip = { -6, 0, 18, 0, 0, 0 }, neck = { 0, 0, -14 }, stepFL = { 40, 0, 0, 0, 0.12, 0.1 }, stepFR = { 40, 0, 0, 0, 0.18, -0.1 }, stepBL = { 40, 0, 0, 0, 0.1, 0 }, stepBR = { 40, 0, 0, 0, 0.18, -0.16 } } },
	{ 0.32, "in", { root = { 0, -10, 0, -0.85, 0, -0.1 }, hip = { 4, 0, -4, 0, -0.14, 0 }, neck = { 10, 0, 0 }, stepFL = { 0, -10, 0, -0.06, 0, 0.12 }, stepFR = { 0, 10, 0, 0, 0, 0 }, stepBL = { 0, 0, 0, -0.06, 0, 0 }, stepBR = { 0, 0, 0, 0, 0, -0.1 } } },
	{ 0.62, "io", rest = true },
} }
C.hurt = { len = 0.5, mood = { { 0, "hurt" }, { 0.4, "angry" } }, keys = {
	{ 0.06, "snap", { root = { 0, 0, 0, 0, 0, -0.18 }, hip = { -10, -12, 6, 0, -0.02, -0.08 }, neck = { -30, 10, 0 }, head = { -14, 16, 12 } } },
	{ 0.2, "settle", { root = { 0, 0, 0, 0, 0, -0.2 }, neck = { 14, 0, 0 }, head = { -4, -8, -6 } } },
	{ 0.5, "io", rest = true },
} }
C.hurt_big = { len = 0.85, mood = { { 0, "hurt" }, { 0.7, "angry" } }, keys = {
	{ 0.07, "snap", { root = { 0, 0, 0, 0, 0.12, -0.34 }, hip = { -24, -20, 12, 0, 0.05, -0.12 }, neck = { -40, 10, 0 }, head = { -20, 20, 20 }, jaw = { 20 }, stepFL = { 40, 0, 0, 0, 0.4, 0.14 }, stepFR = { 40, 0, 0, 0, 0.44, 0.1 } } },
	{ 0.3, "in", { root = { 0, 0, 0, 0, 0, -0.62 }, hip = { 14, 0, -10, 0, -0.2, 0 }, neck = { 40, 0, 0 }, head = { 0, 0, -20 }, stepFL = { 0, -20, 0, -0.12, 0, 0.16 }, stepFR = { 0, 20, 0, 0.12, 0, 0.1 } } },
	{ 0.5, "settle", { hip = { 8, 0, -4, 0, -0.16, 0 } } },
	{ 0.85, "io", rest = true },
} }
C.knockdown = { len = 0.8, hold = true, mood = { { 0, "hurt" }, { 0.5, "dizzy" } }, keys = {
	{ 0.12, "out", { root = { 0, 0, -30, 0.1, 0.36, -0.4 }, hip = { -10, 0, 0, 0, 0, 0 }, neck = { -30, 0, 0 }, stepFL = { 40, 0, 0, 0, 0.1, 0.2 }, stepFR = { 40, 0, 0, 0, 0.1, 0.3 } } },
	{ 0.36, "in", { root = { 0, 0, -90, -0.45, 0.3, -0.8 }, hip = { 0, 0, 0, 0, 0, 0 }, neck = { 10, 0, 20 }, head = { 0, 0, 10 }, stepFL = { 30, 0, 0, 0, 0.1, 0.24 }, stepFR = { 50, 0, 0, 0, 0.16, 0.34 }, stepBL = { 20, 0, 0, 0, 0.06, -0.2 }, stepBR = { 40, 0, 0, 0, 0.12, -0.3 } } },
	{ 0.48, "out", { root = { 0, 0, -90, -0.45, 0.42, -0.9 } } },
	{ 0.6, "in", { root = { 0, 0, -90, -0.45, 0.3, -0.95 }, neck = { 20, 0, -8 }, head = { 0, 0, -6 } } },
} }
C.ko = { len = 1.15, hold = true, mood = { { 0, "hurt" }, { 0.5, "dizzy" }, { 0.85, "dead" } }, keys = {
	{ 0.1, "snap", { hip = { -26, 0, 0, 0, 0.05, -0.1 }, neck = { -40, 0, 0 }, head = { -20, 0, 14 } } },
	{ 0.34, "io", { hip = { 4, 0, 10, 0, -0.1, 0 }, neck = { 10, 0, 0 }, head = { 0, 0, -20 } } },
	{ 0.62, "in", { root = { 0, 0, -90, -0.4, 0.3, -0.2 }, hip = { 0, 0, 0, 0, 0, 0 }, neck = { 0, 0, 24 }, head = { -10, 0, 10 }, stepFL = { 10, 0, 0, 0, 0, 0.2 }, stepFR = { 10, 0, 0, 0, 0.02, 0.26 }, stepBL = { 10, 0, 0, 0, 0, -0.16 }, stepBR = { 10, 0, 0, 0, 0.02, -0.2 } } },
	{ 0.74, "out", { root = { 0, 0, -90, -0.4, 0.4, -0.2 } } },
	{ 0.86, "in", { root = { 0, 0, -90, -0.4, 0.3, -0.2 }, neck = { 4, 0, -10 }, head = { -8, 0, -8 } } },
	{ 1.15, "lin", { jaw = { 14 } } },
} }
C.getup = { len = 0.7, mood = { { 0, "hurt" }, { 0.3, "angry" } }, keys = {
	{ 0, "lin", { root = { 0, 0, -90, -0.45, 0.3, -0.95 } } },
	{ 0.24, "io", { root = { 0, 0, -30, -0.1, 0.06, -0.7 }, hip = { 0, 0, 0, 0, -0.2, 0 }, neck = { 30, 0, 0 } } },
	{ 0.42, "back", { root = { 0, 0, 0, 0, 0, -0.5 }, hip = { 0, 0, 0, 0, -0.1, 0 }, neck = { 0, 0, 0 } } },
	{ 0.7, "io", rest = true },
} }
C.dizzy = { len = 1.8, loop = true, mood = { { 0, "dizzy" } }, fn = function(t: number, P: any)
	local w = t / 1.8 * 2 * pi
	P.hip[3], P.hip[4], P.hip[5] = sin(w) * 9, sin(w) * 0.08, -0.12
	P.neck[1], P.neck[3] = 24 + cos(w) * 14, sin(w) * 18
	P.head[1], P.head[3] = -10 + cos(w - 0.6) * 12, sin(w - 0.6) * 18
	P.stepFL[4], P.stepFR[4], P.stepBL[4], P.stepBR[4] = -0.12, 0.12, -0.1, 0.1
end }
C.born = { len = 1.0, mood = { { 0, "blink" }, { 0.44, "shout" }, { 0.8, "angry" } }, keys = {
	{ 0, "lin", { hip = { 0, 0, 0, 0, -0.26, 0 }, neck = { 50, 0, 0 }, head = { 20, 0, 0 } } },
	{ 0.3, "io", { hip = { 4, 0, 0, 0, -0.28, 0 } } },
	{ 0.5, "out", { root = { 0, 0, 0, 0, 0.42, 0 }, hip = { -22, 0, 0, 0, 0.04, 0 }, neck = { -20, 0, 0 }, head = { -20, 0, 0 }, jaw = { 16 }, stepFL = { 40, 0, 0, 0, 0.3, 0.14 }, stepFR = { 40, 0, 0, 0, 0.3, 0.14 } } },
	{ 0.66, "in", { root = { 0, 0, 0, 0, 0, 0 }, hip = { 8, 0, 0, 0, -0.16, 0 }, neck = { 20, 0, 0 }, head = { -20, 0, 0 }, stepFL = { 0, -10, 0, -0.08, 0, 0.16 }, stepFR = { 0, 10, 0, 0.08, 0, 0.1 } } },
	{ 1.0, "settle", rest = true },
} }
C.win1 = { len = 1.6, loop = true, mood = { { 0, "shout" } }, fn = function(t: number, P: any) -- стоит на задних и ревёт
	local w = t / 0.8 * 2 * pi
	local up = abs(sin(w))
	P.root[5] = max(0, sin(w)) * 0.12
	P.hip[1], P.hip[2], P.hip[5], P.hip[6] = -40 + up * 5, 0, 0.12, -0.1
	P.neck[1], P.head[1], P.head[3] = 4 - up * 10, 10, sin(w) * 8
	P.stepFL[1], P.stepFL[5], P.stepFL[6] = 50, 0.74 + sin(w * 2) * 0.12, 0.14
	P.stepFR[1], P.stepFR[5], P.stepFR[6] = 50, 0.74 - sin(w * 2) * 0.12, 0.14
	P.jaw[1] += up * 10
end }
C.win2 = { len = 0.9, loop = true, mood = { { 0, "happy" } }, fn = function(t: number, P: any) -- прыжки с вилянием
	local w = t / 0.45 * 2 * pi
	local up = max(0, sin(w))
	P.root[5], P.hip[2], P.hip[3] = up * 0.3, sin(w / 2) * 22, sin(w / 2) * 8
	P.hip[5] = -0.1 * (1 - up)
	P.neck[1], P.head[3] = -6, sin(w / 2) * -16
	for _, n in { "FL", "FR", "BL", "BR" } do
		P["step" .. n][1] = up * 40
	end
end }
C.taunt = { len = 1.3, mood = { { 0, "sly" } }, keys = {
	{ 0.2, "back", { hip = { 26, 0, 0, 0, -0.06, -0.1 }, neck = { -20, 0, 0 }, head = { -12, 0, 14 }, stepFL = { 0, -10, 0, 0, 0, 0.3 }, stepFR = { 0, 10, 0, 0, 0, 0.3 } } },
	{ 0.45, "io", { hip = { 26, 14, 0, 0, -0.06, -0.1 }, head = { -12, 0, -14 } } },
	{ 0.7, "io", { hip = { 26, -14, 0, 0, -0.06, -0.1 }, head = { -12, 0, 14 } } },
	{ 0.95, "io", { hip = { 26, 14, 0, 0, -0.06, -0.1 }, head = { -12, 0, -14 } } },
	{ 1.3, "io", rest = true },
} }
C.lose = { len = 2.2, loop = true, mood = { { 0, "hurt" } }, fn = function(t: number, P: any)
	local a = sin(t / 2.2 * 2 * pi)
	P.hip[1], P.hip[5] = 6, -0.16 + a * 0.015
	P.neck[1], P.head[1], P.head[3] = 52 + a * 3, 10, a * 8
	P.earL[3], P.earR[3] = 50, -50
end }
C.sleep = { len = 3, loop = true, mood = { { 0, "sleepy" } }, fn = function(t: number, P: any)
	local a = sin(t / 3 * 2 * pi)
	P.hip[5], P.hip[1] = -0.24 + a * 0.02, 2
	P.neck[1], P.head[1], P.head[3] = 60 + a * 4, -4, 14
	P.stepFL[6], P.stepFR[6] = 0.3, 0.26
	P.stepBL[4], P.stepBR[4] = -0.12, 0.12
end }

return { base = base, lag = lag, clips = C, live = live } :: any
