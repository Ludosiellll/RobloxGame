--!strict
-- Кукла: большая голова, короткие руки, таз и грудь — одна деталь. Повадку на ней видно только по всему телу: наклон, ширина ног, рост, качание.
-- Наклоны таза и груди складываем в один, а каждой повадке даём крупную примету поверх обычного клипа.
local Doll = {}
local sin, cos, abs, max, floor, rad, clamp = math.sin, math.cos, math.abs, math.max, math.floor, math.rad, math.clamp

-- примета стойки: наклон, крен, поворот, присед, ноги врозь, правая нога вперёд; soft — доля наклонов клипа, cap — предел
type Mark = { pitch: number?, roll: number?, yaw: number?, low: number?, wide: number?, front: number?, soft: number?, cap: number? }
local MARK: { [string]: Mark } = {
	brute = { pitch = 8, wide = 0.2 },
	guard = { pitch = -7, wide = 0.12 },
	machine = {},
	royal = { pitch = -10, yaw = 26, front = 0.24 },
	boxer = { front = -0.2, wide = 0.05, pitch = 5 },
	acrobat = { wide = 0.08, low = -0.1 },
	ninja = { pitch = 12, front = 0.24, low = -0.1 },
	rubber = { pitch = -6 },
	goof = { pitch = -4 },
	coward = { pitch = -14, yaw = -38, low = -0.14 },
	spooky = { roll = 13, low = -0.06 },
	mage = {},
	cute = { wide = 0.03 },
	prowl = { soft = 0.95, cap = 74, low = -0.12 },
	flyer = { pitch = 12 },
}
local TAU = math.pi * 2
-- движение поверх покоя, ходьбы и победы; w — фаза клипа
type Move = { [string]: (P: any, w: number, t: number) -> () }
local NONE: Mark = {}
local MOVE: { [string]: Move } = {
	brute = {
		idle = function(P, w) -- переваливается с ноги на ногу
			P.hip[3] += sin(w) * 9
			P.hip[4] -= sin(w) * 0.1
			P.head[3] -= sin(w - 0.5) * 8
		end,
		walk = function(P, w)
			P.hip[3] += sin(w) * 12
			P.head[3] -= sin(w - 0.4) * 9
		end,
	},
	machine = {
		idle = function(P, w) -- корпус поворачивается щелчками, как башня
			local a = (w / TAU * 4) % 4
			local k = floor(a)
			local f = clamp((a - k) * 7, 0, 1)
			local list = { 0, 46, 0, -46 }
			P.hip[2] += list[(k - 1) % 4 + 1] + (list[k % 4 + 1] - list[(k - 1) % 4 + 1]) * f
		end,
	},
	royal = {
		idle = function(P, w)
			P.hip[3] += sin(w) * 5
		end,
	},
	rubber = {
		idle = function(P, w) -- гнётся волной вправо и влево
			P.hip[3] += sin(w) * 15
			P.hip[4] -= sin(w) * 0.14
			P.head[3] += sin(w - 1.1) * 26
			P.root[5] += max(0, sin(2 * w)) * 0.12
		end,
		walk = function(P, w)
			P.hip[3] += sin(w) * 14
			P.head[3] += sin(w - 1.1) * 20
		end,
		run = function(P, w)
			P.hip[1] += sin(2 * w) * 12
			P.head[1] += sin(2 * w - 1.2) * 20
		end,
	},
	goof = {
		idle = function(P, w) -- балансирует на одной ноге
			P.root[3] += sin(w) * 11
			P.root[4] -= sin(w) * 0.06
			P.stepR[5] += 0.34
			P.stepR[6] += 0.34 + sin(2 * w) * 0.08
			P.stepR[1] -= 30
			P.hip[1] += -6 + sin(2 * w) * 6
		end,
		walk = function(P, w)
			P.hip[3] += sin(w) * 10
			P.hip[1] += sin(2 * w) * 9
			P.head[1] -= sin(2 * w - 1) * 16
		end,
	},
	coward = {
		idle = function(P, w, t) -- пятится и озирается, весь трясётся
			P.hip[4] += sin(t * 47) * 0.025
			P.hip[6] -= 0.1 + max(0, sin(w)) * 0.12
			P.hip[2] += sin(w) * 14
		end,
	},
	spooky = {
		idle = function(P, w)
			P.hip[3] += sin(w) * 8
			P.hip[4] -= sin(w) * 0.12
		end,
		walk = function(P, w)
			P.hip[3] += cos(w) * 10
			P.hip[4] -= cos(w) * 0.08
		end,
	},
	cute = {
		idle = function(P, w) -- подпрыгивает на месте
			P.root[5] += max(0, sin(2 * w)) * 0.22
		end,
	},
	flyer = {
		idle = function(P, w)
			P.root[5] += sin(w - 0.6) * 0.1
		end,
	},
	boxer = {
		idle = function(P, w) -- челнок: вперёд-назад на носках
			P.root[6] += sin(w) * 0.16
			P.root[5] += abs(sin(w)) * 0.1
			P.hip[2] += sin(w) * 8
		end,
	},
}
local BIG = { jab = true, slam = true, beam = true, kick2 = true, dodge = true, born = true, win = true }

function Doll.tune(way: string, pace: { [string]: number }): (P: any, t: number, clip: string) -> ()
	local mark: Mark = MARK[way] or NONE
	local move: Move = MOVE[way] or {} :: any
	local soft, cap = mark.soft or 0.56, mark.cap or 46
	return function(P: any, t: number, clip: string)
		local hip, torso, head, root = P.hip, P.torso, P.head, P.root
		local up = max(0, cos(rad(root[1]))) * max(0, cos(rad(root[3]))) -- лежит или летит кувырком — примета не нужна
		if BIG[clip] and not mark.soft then
			soft, cap = 0.74, 56
		else
			soft, cap = mark.soft or 0.56, mark.cap or 46
		end
		local raw = hip[1] + torso[1]
		local sum = clamp(raw * soft, -cap, cap)
		local cut = raw - sum
		sum += (mark.pitch or 0) * up
		hip[1], torso[1] = sum * 0.35, sum * 0.65
		hip[2] += (mark.yaw or 0) * up
		hip[3] = hip[3] * 0.8 + (mark.roll or 0) * up
		torso[3] *= 0.8
		head[2] -= (mark.yaw or 0) * up * 0.8
		P.armR[1] += cut * 0.5
		P.armL[1] += cut * 0.5
		hip[5] += (mark.low or 0) * up
		P.stepR[4] += (mark.wide or 0) * up
		P.stepL[4] -= (mark.wide or 0) * up
		P.stepR[6] += (mark.front or 0) * up
		P.stepL[6] -= (mark.front or 0) * up
		local f: any = move[clip]
		if f then
			(f :: any)(P, t / (pace[clip] or 1) * TAU, t)
		end
		head[1] = clamp(head[1] + cut * 0.6 - (mark.pitch or 0) * up * 0.7, -52, 52)
		head[3] = clamp(head[3], -46, 46)
		hip[5] = max(hip[5], -0.3)
		local c = cos(rad(root[1])) * cos(rad(root[3]))
		if c < 0.3 then -- лежит или вверх ногами: большой голове нужно место над полом
			root[5] = max(root[5], (0.58 - (2.8 - abs(sum) * 0.018) * math.min(c, 0)) * math.min(1, (0.3 - c) / 0.3) + (if clip == "run" then 0.8 else 0)) -- в кувырке на бегу под полом не должны остаться ни пучок, ни шляпа
		end
		-- руки тянутся только в приёме (там щель закрывает резина), у лежачего — собраны, иначе кулак уйдёт под пол
		local far = if clip == "idle" or clip == "walk" or clip == "run" then 0 else clamp(c / 0.3, 0, 1)
		if far < 1 then
			for _, name in { "foreR", "foreL" } do
				for i = 4, 6 do
					P[name][i] *= far
				end
			end
		end
	end
end

-- Зверь: стойку видно по наклону спины. sit — сел столбиком.
local BEAST: { [string]: Mark } = {
	brute = { pitch = 14, wide = 0.12, low = -0.05 },
	guard = { pitch = -34, low = -0.12 },
	machine = {},
	royal = { pitch = -16, yaw = 16 },
	boxer = { pitch = -8 },
	acrobat = { pitch = 24, low = -0.02, front = 0.2 },
	ninja = { pitch = 6, low = -0.22, front = 0.24 },
	rubber = {},
	goof = { pitch = -6 },
	coward = { pitch = -20, yaw = -44, low = -0.2 },
	spooky = { roll = 16, pitch = 8 },
	mage = { pitch = -10 },
	cute = {},
	prowl = { pitch = 12, low = -0.2, front = 0.12 },
	flyer = { pitch = 14 },
}
function Doll.beast(way: string, pace: { [string]: number }): (P: any, t: number, clip: string) -> ()
	local mark: Mark, move: Move = BEAST[way] or NONE, MOVE[way] or {} :: any
	return function(P: any, t: number, clip: string)
		local up = max(0, cos(rad(P.root[1]))) * max(0, cos(rad(P.root[3])))
		if clip == "walk" or clip == "run" then
			up *= 0.6
		end
		local hip = P.hip
		hip[1] += (mark.pitch or 0) * up
		hip[2] += (mark.yaw or 0) * up
		hip[3] += (mark.roll or 0) * up
		hip[5] = max(-0.32, hip[5] + (mark.low or 0) * up)
		P.neck[1] -= (mark.pitch or 0) * up * 0.5
		P.head[1] -= (mark.pitch or 0) * up * 0.35
		P.head[2] -= (mark.yaw or 0) * up * 0.8
		for i, side in { "R", "L" } do
			local s = if i == 1 then 1 else -1
			P["stepF" .. side][4] += s * (mark.wide or 0) * up
			P["stepF" .. side][6] += (mark.front or 0) * up
		end
		local f: any = move[clip]
		if f and clip == "idle" then
			(f :: any)(P, t / (pace[clip] or 1) * TAU, t)
			if way == "goof" then -- поднял переднюю лапу
				P.stepFR[5] += 0.4
				P.stepFR[6] += 0.16
			end
		end
	end
end

-- Машина на месте: колёса на земле, а кузов стоит и дышит по-своему. low — просела или задрала кузов, wide — размах качания, front — частота
local CAR: { [string]: Mark } = {
	brute = { pitch = 9, low = 0.2, wide = 5, front = 2 },
	guard = { pitch = -3, low = -0.1, wide = 1, front = 1 },
	machine = { wide = 1.5, front = 6 },
	royal = { pitch = -14, yaw = 20, low = 0.1, wide = 3, front = 1 },
	boxer = { pitch = 4, wide = 9, front = 2 },
	acrobat = { roll = 20, low = 0.24, wide = 6, front = 1 },
	ninja = { pitch = 7, yaw = -14, low = -0.18, wide = 1, front = 1 },
	rubber = { low = 0.16, wide = 15, front = 1 },
	goof = { pitch = -7, roll = -11, yaw = -16, low = 0.12, wide = 10, front = 3 },
	coward = { pitch = -9, yaw = -40, low = -0.08, wide = 3, front = 9 },
	spooky = { roll = -17, low = 0.12, wide = 7, front = 1 },
	mage = { pitch = -5, low = 0.42, wide = 5, front = 1 },
	cute = { pitch = -4, low = 0.14, wide = 7, front = 4 },
	prowl = { pitch = 11, low = 0, wide = 4, front = 1 },
	flyer = { pitch = -18, low = 0.42, wide = 4, front = 1 },
}
function Doll.car(way: string, pace: { [string]: number }): (P: any, t: number, clip: string) -> ()
	local mark: Mark = CAR[way] or NONE
	local n = mark.front or 1
	return function(P: any, t: number, clip: string)
		if clip == "idle" or clip == "walk" or clip == "run" then -- низкая: вытянутые руки ушли бы под пол
			for _, name in { "foreR", "foreL" } do
				for i = 4, 6 do
					P[name][i] = 0
				end
			end
		end
		if clip ~= "idle" and clip ~= "guard" and clip ~= "taunt" then
			return
		end
		local w = t / (pace[clip] or 1) * TAU
		local body, k = P.torso, if clip == "idle" then 1 else 0.6
		body[1] += (mark.pitch or 0) * k
		body[2] += (mark.yaw or 0) * k
		body[3] += ((mark.roll or 0) + sin(w * n) * (mark.wide or 0)) * k
		body[5] += ((mark.low or 0) + abs(sin(w * n)) * (mark.wide or 0) * 0.012) * k
		if way == "coward" then
			body[2] += sin(w) * 26 * k
		elseif way == "machine" and P.turret then
			P.turret[2] += sin(w) * 40 * k
		end
	end
end
return Doll
