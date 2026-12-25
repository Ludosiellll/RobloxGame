--!strict
-- Предметы ходят и бьют по своей форме: высокое качается и хлещет всем телом, круглое катится, плоское шлёпает, длинное вертится.
-- Лицо у предмета на корпусе, поэтому корпус наклоняется не больше LEAN: бьют руки, сжатие и прыжок. Кувырком круглое идёт только в беге.
-- Остальное (покой, дальний удар, защита, боль, победа) — от повадки; она же задаёт темп.
local Way = require("./Way")
local K, back, clip, loop, at, flip, ramp, bell = Way.key, Way.back, Way.clip, Way.loop, Way.at, Way.flip, Way.ramp, Way.bell
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
local ANGRY = { { 0, "angry" }, { 0.3, "shout" }, { 0.8, "angry" } }
local Shape = {}
local MID = 1.05 -- середина предмета над полом: вокруг неё он катится и вертится

-- какая форма у тела такого размера
function Shape.of(size: Vector3): string
	local w, h, d = max(size.X, 0.01), max(size.Y, 0.01), max(size.Z, 0.01)
	local side = max(w, d)
	if h > side * 1.55 then
		return "tall"
	elseif side > h * 1.7 and side > math.min(w, d) * 1.6 then
		return "long"
	elseif math.min(w, h, d) < math.max(w, h, d) * 0.42 then
		return "flat"
	end
	return "round"
end

local function tuck(P: any) -- ноги поджаты, руки прижаты: ничего не мешает катиться
	at(P.stepR, -30, 0, 0, 0, 0.42, 0.3)
	at(P.stepL, -30, 0, 0, 0, 0.42, 0.3)
	at(P.armR, 10, 0, 20)
	at(P.armL, 10, 0, -20)
	P.foreR[1], P.foreL[1] = -110, -110
end
local function feet(P: any, w: number, long: number, lift: number)
	for i, side in { "L", "R" } do
		local p = w + (i - 1) * pi
		local up = max(0, cos(p))
		at(P["step" .. side], up * 20, 0, 0, 0, up * up * lift, sin(p) * long)
	end
end

local LIST: { [string]: (k: number, base: Way.Pose) -> { [string]: any } } = {
	tall = function(k, base)
		return {
			walk = loop(0.8 * k, function(w, P) -- метроном: верх отстаёт от низа
				feet(P, w, 0.2, 0.16)
				at(P.hip, 4, 0, cos(w) * 14, cos(w) * -0.08, 0, 0)
				at(P.torso, 0, sin(w) * 10, cos(w - 0.9) * -10)
				P.armR[1], P.armL[1] = -20 + sin(w) * 30, -20 - sin(w) * 30
			end),
			run = loop(0.5 * k, function(w, P) -- вытянулся вперёд и подгибается на каждом шаге
				feet(P, w, 0.34, 0.24)
				at(P.hip, 18 + sin(2 * w) * 7, 0, cos(w) * 15, 0, abs(cos(w)) * 0.08, 0)
				at(P.torso, sin(2 * w - 1) * 5, 0, cos(w - 0.9) * -10)
				P.armR[1], P.armL[1] = 40, 40
			end),
			jab = clip(0.85 * k, 0.36 * k, ANGRY, { -- отогнулся назад дугой, вытянулся и хлестнул обеими руками
				K(0.24 * k, "out", { root = { 0, 0, 0, 0, 0, -0.2 }, hip = { -30, 0, 16, 0, -0.16, 0 }, torso = { -14, 0, 12 }, aR = { 60, 0, 30 }, aL = { 60, 0, -30 }, fR = -20, fL = -20 }),
				K(0.36 * k, "in", { root = { 0, 0, 0, 0, 0.3, 0.7 }, hip = { 18, 0, -12, 0, 0.1, 0 }, torso = { 10, 0, -10 }, aR = { -118, 0, 4 }, aL = { -96, 0, -4 }, fR = 0, fL = 0, sL = { 0, 0, 0, 0, 0, 0.3 } }),
				K(0.48 * k, "out", { root = { 0, 0, 0, 0, 0, 0.7 }, hip = { 14, 0, 10, 0, -0.24, 0 }, aR = { -40, 0, 0 }, aL = { -30, 0, 0 } }),
				back(0.85 * k),
			}),
			slam = clip(1.25 * k, 0.6 * k, ANGRY, { -- вытянулся струной вверх, сложился и вбил кулаками
				K(0.16 * k, "out", { hip = { 8, 0, 0, 0, -0.3, 0 }, aR = { 30, 0, 24 }, aL = { 30, 0, -24 } }),
				K(0.4 * k, "out", { root = { -20, 0, 0, 0, 1.25, 0.1 }, hip = { 0, 0, 0, 0, 0.12, 0 }, aR = { -176, 0, 8 }, aL = { -176, 0, -8 }, fR = 0, fL = 0 }),
				K(0.48 * k, "lin", { root = { -24, 0, 0, 0, 1.3, 0.2 } }),
				K(0.6 * k, "in", { root = { 16, 0, 0, 0, 0, 0.6 }, hip = { 6, 0, 0, 0, -0.3, 0 }, aR = { -34, 0, 6 }, aL = { -34, 0, -6 } }),
				K(0.74 * k, "out", { root = { 6, 0, 0, 0, 0.3, 0.6 }, hip = { 0, 0, 14, 0, 0.1, 0 }, torso = { 0, 0, 14 } }),
				K(0.9 * k, "in", { root = { 0, 0, 0, 0, 0, 0.5 }, hip = { 0, 0, -12, 0, -0.1, 0 }, torso = { 0, 0, -12 } }),
				back(1.25 * k),
			}),
		}
	end,
	round = function(k, base)
		local function roll(len: number, hop: number): any
			return loop(len, function(w, P)
				tuck(P)
				at(P.root, 0, 0, sin(w) * 6, 0, -0.42, 0)
				at(P.hip, 0)
				at(P.torso, 0)
				flip(P, math.deg(w), abs(sin(w)) * hop, MID + 0.36)
			end)
		end
		return {
			walk = loop(0.9 * k, function(w, P) -- перекатывается с бока на бок, как неваляшка
				feet(P, w, 0.18, 0.2)
				at(P.root, 0, sin(w) * 14, cos(w) * 27, cos(w) * -0.3, abs(cos(w)) * 0.08, 0)
				at(P.hip, 0)
				at(P.torso, 0)
				P.armR[3], P.armL[3] = 40 + cos(w) * 24, -40 + cos(w) * 24
			end),
			run = roll(0.5 * k, 0.24),
			jab = clip(0.9 * k, 0.4 * k, ANGRY, { -- раскрутился волчком, лицо мелькает, и врезался кулаком
				K(0.1 * k, "out", { sR = { 0, 0, 0, 0, 0.42, 0.3 }, sL = { 0, 0, 0, 0, 0.42, 0.3 }, aR = { 10, 0, 20 }, aL = { 10, 0, -20 }, fR = -110, fL = -110 }),
				K(0.24 * k, "lin", { root = { 0, 0, 0, 0, 0, -0.3 } }),
				K(0.4 * k, "in", { root = { 12, 0, 0, 0, 0.1, 0.9 }, aR = { -96, 0, 0 }, fR = 0 }),
				K(0.52 * k, "out", { root = { 0, 0, 0, 0, 0.4, 0.5 } }),
				back(0.9 * k),
			}, { fn = function(t: number, P: any)
				local a = ramp(t, 0, 0.4 * k)
				if a < 1 then
					P.root[2] += a * 720
					P.root[5] += 0.3 * bell(t, 0, 0.42 * k)
				end
			end }),
			slam = clip(1.2 * k, 0.6 * k, ANGRY, { -- высоко подпрыгнул мячом и плюхнулся
				K(0.14 * k, "out", { hip = { 0, 0, 0, 0, -0.2, 0 } }),
				K(0.4 * k, "out", { root = { 0, 0, 0, 0, 1.7, 0.3 }, hip = { 0, 0, 0, 0, 0, 0 }, aR = { -20, 0, 130 }, aL = { -20, 0, -130 }, fR = 0, fL = 0, sR = { 0, 0, 0, 0.1, 0.2, 0 }, sL = { 0, 0, 0, -0.1, 0.2, 0 } }),
				K(0.6 * k, "in", { root = { 0, 0, 0, 0, -0.3, 0.6 }, sR = { 0, 0, 0, 0.3, 0.3, 0 }, sL = { 0, 0, 0, -0.3, 0.3, 0 } }),
				K(0.76 * k, "out", { root = { 0, 0, 0, 0, 0.4, 0.6 } }),
				K(0.9 * k, "in", { root = { 0, 0, 0, 0, 0, 0.6 } }),
				back(1.2 * k),
			}),
		}
	end,
	flat = function(k, base)
		local function flop(len: number, up: number): any
			return loop(len, function(w, P) -- переставляет углы: с ребра на ребро
				local h = abs(sin(w))
				at(P.root, 0, sin(w) * 34, sin(w) * -24, sin(w) * 0.16, h * up, 0)
				at(P.hip, 0)
				at(P.torso, 0)
				at(P.stepR, 0, 0, 0, 0, max(0, sin(w)) * 0.16, 0)
				at(P.stepL, 0, 0, 0, 0, max(0, -sin(w)) * 0.16, 0)
				at(P.armR, 0, 0, 60 + sin(w) * 30)
				at(P.armL, 0, 0, -60 + sin(w) * 30)
			end)
		end
		return {
			walk = flop(0.9 * k, 0.16), run = flop(0.5 * k, 0.4),
			jab = clip(0.8 * k, 0.36 * k, ANGRY, { -- замах боком и шлепок плашмя
				K(0.22 * k, "out", { root = { -10, -44, -14, 0, 0, -0.1 }, aR = { 0, 0, 90 }, aL = { 0, 0, -90 }, fR = 0, fL = 0 }),
				K(0.36 * k, "in", { root = { 18, -14, 0, 0, 0.2, 0.7 }, aR = { -90, 0, 30 }, aL = { -90, 0, -30 } }),
				K(0.46 * k, "out", { root = { 10, -60, 0, 0, 0, 0.6 } }),
				back(0.8 * k, "back"),
			}),
			slam = clip(1.1 * k, 0.5 * k, ANGRY, { -- взлетел, крутнулся тарелкой вокруг своей середины и шлёпнулся
				K(0.12 * k, "out", { hip = { 0, 0, 0, 0, -0.24, 0 } }),
				K(0.3 * k, "out", { root = { -18, 0, 0, 0, 1.1, 0 }, hip = { 0, 0, 0, 0, 0, 0 }, aR = { 0, 0, 120 }, aL = { 0, 0, -120 }, sR = { 0, 0, 0, 0.1, 0.3, 0 }, sL = { 0, 0, 0, -0.1, 0.3, 0 } }),
				K(0.4 * k, "lin", { root = { -20, 0, 0, 0, 1.2, 0.2 } }),
				K(0.5 * k, "in", { root = { 20, 0, 0, 0, 0, 0.8 }, hip = { 0, 0, 0, 0, -0.26, 0 }, aR = { -80, 0, 60 }, aL = { -80, 0, -60 }, sR = { 0, 0, 0, 0.16, 0, 0 }, sL = { 0, 0, 0, -0.16, 0, 0 } }),
				K(0.72 * k, "settle", { root = { 8, 0, 0, 0, 0.06, 0.7 } }),
				back(1.1 * k),
			}, { fn = function(t: number, P: any)
				local a = ramp(t, 0.1 * k, 0.42 * k)
				if a < 1 then
					local q = a * 2 * pi
					P.root[3] -= a * 360
					P.root[4] -= MID * sin(q)
					P.root[5] += MID * (1 - cos(q))
				end
			end }),
		}
	end,
	long = function(k, base)
		return {
			walk = loop(0.7 * k, function(w, P) -- виляет концами
				feet(P, w, 0.16, 0.12)
				at(P.hip, 0, sin(w) * 30, 0, 0, abs(cos(w)) * 0.06, 0)
				at(P.torso, 0, sin(w - 0.8) * 14, sin(w) * 5)
			end),
			run = loop(0.44 * k, function(w, P) -- летит пропеллером
				tuck(P)
				at(P.root, 12, math.deg(w), 0, 0, 0.5, 0)
				at(P.hip, 0)
				at(P.torso, 0)
			end),
			jab = clip(0.9 * k, 0.4 * k, ANGRY, { -- оборот с размаха: бьёт концом
				K(0.18 * k, "out", { hip = { 0, 60, 0, 0, -0.1, -0.1 }, torso = { 0, 20, 0 } }),
				K(0.4 * k, "in", { root = { 0, -430, 0, 0, 0.1, 0.5 }, hip = { 0, 60, 0, 0, 0, 0 } }),
				K(0.54 * k, "out", { root = { 0, -520, 0, 0, 0, 0.5 } }),
				K(0.9 * k, "io", { root = { 0, -720, 0, 0, 0, 0 }, hip = base.hip, torso = base.torso }),
			}),
			slam = clip(1.2 * k, 0.6 * k, ANGRY, { -- встал на дыбы концом вверх и рубанул
				K(0.36 * k, "out", { root = { -30, 0, 0, 0, 1.1, -0.4 }, aR = { -160, 0, 20 }, aL = { -160, 0, -20 } }),
				K(0.48 * k, "lin", { root = { -34, 0, 0, 0, 1.2, -0.3 } }),
				K(0.6 * k, "in", { root = { 20, 0, 0, 0, 0, 0.5 }, hip = { 0, 0, 0, 0, -0.28, 0 }, aR = { -40, 0, 10 }, aL = { -40, 0, -10 } }),
				K(0.8 * k, "settle", { root = { 6, 0, 0, 0, 0, 0.4 } }),
				back(1.2 * k),
			}),
		}
	end,
}
Shape.list = LIST
Shape.LEAN = 24 -- дальше лицо уходит в пол
function Shape.clips(shape: string, pace: number, base: Way.Pose): { [string]: any }
	return (LIST[shape] or LIST.round)(1 / pace, base)
end
-- форма слышна и в покое: добавка поверх любого клипа повадки
function Shape.sway(shape: string, P: any, t: number, k: number)
	if shape == "tall" then
		P.hip[3] += sin(t * 2.1) * 6 * k
		P.torso[3] += sin(t * 2.1 - 0.8) * 5 * k
	elseif shape == "round" then
		P.root[3] += sin(t * 2.6) * 7 * k
		P.root[4] += sin(t * 2.6) * -0.1 * k
	elseif shape == "flat" then
		P.root[2] += sin(t * 1.7) * 18 * k
	else
		P.hip[2] += sin(t * 1.9) * 12 * k
		P.hip[1] += sin(t * 2.6) * 4 * k
	end
end
return Shape
