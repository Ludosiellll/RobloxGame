--!strict
-- Купленное рождение (Recipe.birth): молния, дрон с коробкой, торт, лужа глюков. Только вид: длится столько же, сколько обычное,
-- к мигу, когда слово становится телом, вещь на месте, а сразу после убирается — боец и промпт открыты.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local FinishKit = require("./FinishKit")
local Fx = require("../Fx")
local Pool = require("./Pool")
local State = require("../State")

type D = Duel.Duel
type Make = (x: Acts.Act, d: D, who: number, k: number) -> (s: number, dt: number) -> ()
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, hex = CFrame.new, CFrame.Angles, Color3.fromHex
local spot, smoke = FinishKit.spot, FinishKit.smoke
local UP = turn(0, 0, math.pi / 2)
local CREAM, BERRY, GOLD, BOLT = hex("#fff3dc"), hex("#ff7fa3"), hex("#ffd23c"), hex("#fff2a8")
local Entry = {}
local LITE = State.touch -- телефон: мелочи меньше
-- за сколько секунд до рождения вещь выходит на сцену и сколько ещё убирается
Entry.lead, Entry.tail = { bolt = 0.55, drone = 0.75, cake = 0.75, puddle = 0.75 } :: { [string]: number }, 0.55

local function out(s: number, dur: number): number
	return math.clamp(1 - s / dur, 0, 1)
end

-- s — секунды до (меньше нуля) и после рождения; k — размер бойца
local LIST: { [string]: Make } = {
	bolt = function(x, d, who, k) -- на полу разгорается метка, в неё бьёт молния, по полу бегут искры
		local u, struck = d.u, false
		local mark = x.bit("cyl", V(0.05, 1, 1), GOLD, M.Neon, 0.35)
		local bits, arcs = {}, {}
		for i = 1, 8 do
			bits[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then WHITE else BOLT, M.Neon)
		end
		for i = 1, if LITE then 4 else 6 do
			arcs[i] = x.bit("box", V(1, 1, 1), BOLT, M.Neon)
		end
		return function(s: number)
			local grow = math.clamp((s + 0.55) / 0.5, 0, 1)
			local r = 2.6 * k * u * grow * out(s - 0.1, 0.35)
			Acts.size(mark, V(0.05 * u, r, r))
			Acts.move(mark, if r > 0.01 then spot(d, who, 0, 0.06, 0) * UP else Pool.AWAY)
			local on = s > -0.22 and s < 0.08 and math.floor(s * 40) % 4 ~= 3
			for i, b in bits do
				if on then
					local function at(n: number): Vector3
						local side = if n >= #bits then 0 else math.sin(n * 2.4 + math.floor(s * 20) * 1.7) * 0.75
						return spot(d, who, side, 12 * (1 - n / #bits), -0.7).Position
					end
					local p, q = at(i - 1), at(i)
					Acts.size(b, V(0.42 * k * u * out(math.max(0, s), 0.1), 0.42 * k * u * out(math.max(0, s), 0.1), (q - p).Magnitude * 1.06))
					Acts.move(b, CFrame.lookAt((p + q) / 2, q))
				else
					Acts.move(b, Pool.AWAY)
				end
			end
			for i, b in arcs do
				local e = math.clamp(s / 0.4, 0, 1)
				if e > 0 and e < 1 then
					local w = i / #arcs * 6.28 + 0.3
					Acts.size(b, V(0.9 * (1 - e) + 0.02, 0.07, 0.07) * u)
					Acts.move(b, spot(d, who, 0, 0.12, 0) * turn(0, w + math.sin(s * 60 + i) * 0.25, 0) * cf((0.8 + e * 2.2) * k * u, 0, 0))
				else
					Acts.move(b, Pool.AWAY)
				end
			end
			if s > -0.22 and not struck then
				struck = true
				Duel.sound(d, "bolt", 0.9, 1)
				Duel.punch(d, V(0, -1, 0), 0.7)
			end
		end
	end,
	drone = function(x, d, who, k) -- дрон приносит коробку, она раскрывается, дрон улетает
		local u, open = d.u, false
		local w, h = 2.1 * k, 2 * k
		local kraft, dark, tape = hex("#c99a63"), hex("#2d323b"), hex("#e9d9b8")
		local walls: { Pool.Bit }, tapes: { Pool.Bit } = {}, {}
		for i = 1, 4 do
			walls[i], tapes[i] = x.bit("box", V(w, h, 0.1) * u, kraft), x.bit("box", V(0.34 * k, h * 1.01, 0.12) * u, tape)
		end
		local lid = x.bit("box", V(w, 0.1, w) * u, kraft)
		local hull, lamp = x.bit("box", V(1.1, 0.34, 0.7) * u, WHITE), x.bit("ball", V(0.2, 0.2, 0.2) * u, hex("#ff5a4a"), M.Neon)
		local arms: { Pool.Bit }, fans: { Pool.Bit } = {}, {}
		for i = 1, 2 do
			arms[i] = x.bit("box", V(2.3, 0.1, 0.12) * u, dark)
		end
		for i = 1, 4 do
			fans[i] = x.bit("box", V(0.95, 0.04, 0.12) * u, hex("#9aa3ad"))
		end
		Duel.sound(d, "drone", 1.1, 0.7)
		return function(s: number)
			local come = 1 - math.clamp((s + 0.75) / 0.5, 0, 1)
			local gone = math.max(0, s + 0.12)
			local fall = math.clamp((s + 0.25) / 0.2, 0, 1) ^ 2
			local high = h + 1 + come * come * 5 + gone * gone * 16
			local ship = spot(d, who, 4 * come * come + 5 * gone * gone, high, 0) * turn(0, 0, -come * 0.35 - gone * 0.5)
			Acts.move(hull, ship)
			Acts.move(lamp, ship * cf(0, -0.1 * u, 0.36 * u))
			for i, b in arms do
				Acts.move(b, ship * turn(0, (i * 2 - 3) * 0.6, 0))
			end
			for i, b in fans do
				local a = (i - 1) * math.pi / 2
				local px, pz = math.cos(a + 0.6 * (if i % 2 == 0 then -1 else 1)) * 1.05, math.sin(a + 0.4) * 0.65
				Acts.move(b, ship * cf(px * u, 0.14 * u, pz * u) * turn(0, s * 45 + i, 0))
			end
			local box = spot(d, who, 4 * come * come, (high - 1 - h) * (1 - fall), 0)
			local e = math.clamp(s / 0.2, 0, 1)
			local leave = out(s - 0.25, 0.28) -- стенки легли и ушли в пол
			for i = 1, 4 do
				local hinge = box * turn(0, (i - 1) * math.pi / 2, 0) * cf(0, -(1 - leave) * 0.2 * u, w / 2 * u) * turn(e * e * 1.53, 0, 0)
				local at = if leave > 0 then hinge * cf(0, h / 2 * u, 0) else Pool.AWAY
				Acts.move(walls[i], at)
				Acts.move(tapes[i], at)
			end
			Acts.move(lid, if s < 0 then box * cf(0, h * u, 0) else spot(d, who, 1.5 + s * 8, h + s * 9, -1.5) * turn(s * 9, 0, s * 7))
			if s >= 0 and not open then
				open = true
				Duel.sound(d, "tear", 1, 0.9)
				smoke(d, spot(d, who, 0, 0.2, 0).Position, 8, "#efe0c4")
			end
		end
	end,
	cake = function(x, d, who, k) -- торт вырастает, дрожит, боец выпрыгивает из верхушки
		local u, burst = d.u, false
		local tiers = { { 3, 0, 0.8, CREAM }, { 3.08, 0.62, 0.2, BERRY }, { 2.2, 0.8, 0.7, CREAM }, { 2.28, 1.36, 0.18, BERRY } }
		local bits: { Pool.Bit }, fire: { Pool.Bit } = {}, {}
		for i, q in tiers do
			bits[i] = x.bit("cyl", V((q :: any)[3] * k, (q :: any)[1] * k, (q :: any)[1] * k) * u, (q :: any)[4])
		end
		local sticks: { Pool.Bit } = {}
		for i = 1, 3 do
			sticks[i], fire[i] = x.bit("cyl", V(0.5, 0.12, 0.12) * k * u, if i == 2 then hex("#5ad1ff") else GOLD), x.bit("ball", V(0.14, 0.24, 0.14) * k * u, hex("#ff9d2e"), M.Neon)
		end
		local crumb = Fx.chip("box", M.SmoothPlastic, V(0.24, 0.2, 0.24), { speed = 8, up = 9, grav = 26, life = 0.7, spin = 9 })
		Duel.sound(d, "pop", 0.7, 0.7)
		return function(s: number)
			local e = math.clamp((s + 0.75) / 0.3, 0, 1)
			local rise = 1 + 2.7 * (e - 1) ^ 3 + 1.7 * (e - 1) ^ 2 -- чуть больше и назад
			local shake = if s > -0.3 and s < 0 then math.sin(s * 80) * 0.07 * k else 0
			local down = math.max(0, s) / 0.22 -- остатки уходят в пол
			for i, b in bits do
				local q: any = tiers[i]
				Acts.move(b, if down < 1 and not (burst and i > 2) then spot(d, who, shake * i * 0.5, ((q[2] + q[3] / 2) * rise - down * 1.2) * k, 0) * UP else Pool.AWAY)
			end
			for i, b in sticks do
				local fly = math.max(0, s)
				local side = (i - 2) * 0.55 * k
				local at = spot(d, who, side * (1 + fly * 9) + shake * 2, (1.75 * rise) * k + fly * 11 - fly * fly * 26, 0.2) * turn(0, 0, fly * 9)
				Acts.move(b, if s < 0.5 then at * UP else Pool.AWAY)
				Acts.move(fire[i], if s < 0 then at * cf(0, 0.36 * k * u, 0) else Pool.AWAY)
			end
			if s >= 0 and not burst then
				burst = true
				local p = spot(d, who, 0, 1.3 * k, 0).Position
				Fx.throw(crumb, p, V(0, 1, 0), if LITE then 5 else 10, CREAM, u)
				Fx.throw(crumb, p, V(0, 1, 0), if LITE then 4 else 8, BERRY, u)
				Duel.sound(d, "hit_wet", 1.2, 0.9)
				Actor.go(d.A[who], d.A[who].x, d.A[who].z, 0.34, 1.7)
			end
		end
	end,
	puddle = function(x, d, who, k) -- лужа битых цветов: пузырится кубиками, боец поднимается из неё
		local u, up = d.u, false
		local COLORS = { hex("#ff00dc"), hex("#15161a"), hex("#19e6d2") }
		local pads, cubes = {}, {}
		for i = 1, if LITE then 6 else 9 do
			pads[i] = x.bit("box", V(1, 0.05, 1) * u, COLORS[i % 3 + 1], if i % 3 == 1 then M.SmoothPlastic else M.Neon)
		end
		for i = 1, if LITE then 4 else 7 do
			cubes[i] = x.bit("box", V(0.26, 0.26, 0.26) * u, COLORS[i % 3 + 1], M.Neon)
		end
		Duel.sound(d, "glitch", 0.8, 0.8)
		return function(s: number)
			local open = math.clamp((s + 0.75) / 0.35, 0, 1) * out(s - 0.25, 0.28)
			local jump = math.floor((s + 1) * 14) -- картинка рвётся рывками
			for i, b in pads do
				local w = i * 2.4
				local r = math.sqrt(i / #pads) * 1.35 * k * open
				local j = math.sin(i * 12.9 + jump * 78.2)
				Acts.size(b, V((0.8 + 0.5 * j) * k * open + 0.01, 0.05, (0.75 - 0.35 * j) * k * open + 0.01) * u)
				Acts.move(b, if open > 0 then spot(d, who, math.cos(w) * r + j * 0.12, 0.05 + i * 0.012, math.sin(w) * r * 0.8) else Pool.AWAY)
			end
			for i, b in cubes do
				local e = (s + 0.6 + i * 0.13) % 0.6 / 0.6
				local w = i * 1.9
				local far = 1.35 * k -- по краю, чтобы не закрывать бойца
				Acts.move(b, if open > 0.4 then spot(d, who, math.cos(w) * far, e * 1.9, math.sin(w) * far * 0.7 - 0.4) * turn(jump, jump * 0.7, 0) else Pool.AWAY)
			end
			if s >= 0 and not up then
				up = true
				local a = d.A[who]
				a.y = -a.h * 0.9
				Actor.go(a, a.x, a.z, 0.32, 0.35)
				Duel.sound(d, "static", 1.2, 0.6)
			end
		end
	end,
}
Entry.list = LIST

-- s = 0 — миг рождения; зовёт Birth, когда до него осталось Entry.lead
function Entry.start(d: D, who: number, key: string, size: number): Acts.Act?
	local make = LIST[key]
	if not make then
		return nil
	end
	local lead = Entry.lead[key]
	return Acts.add(d, lead + Entry.tail, function(x)
		local move = make(x, d, who, math.clamp(size, 0.8, 1.5))
		return function(t: number, _: number, dt: number)
			move(t - lead, dt)
		end
	end)
end
return Entry
