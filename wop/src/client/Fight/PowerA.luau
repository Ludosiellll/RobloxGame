--!strict
-- Приёмы бойцов, часть 1: паутина, резиновая рука, молния, огонь, лёд, раскол пола, тень, луч.
local Acts = require("./Acts")
local Actor = require("./Actor")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Kit = require("./PowerKit")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any

local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, hex = CFrame.new, CFrame.Angles, Color3.fromHex
local rope, put, away, pop, smooth, out, HALF = Kit.rope, Kit.put, Kit.away, Kit.pop, Kit.smooth, Kit.out, Kit.HALF
local sin, cos, pi = math.sin, math.cos, math.pi

local SILK, STONE, INK = hex("#f4f7fa"), hex("#6f6a63"), hex("#140c22")
-- сеть: spokes лучей и rings колец; F — плоскость сети, r — размер
local function net(x: Acts.Act, spokes: number, rings: number): (F: CFrame, r: number, w: number) -> ()
	local a, b = {}, {}
	for i = 1, spokes do
		a[i] = x.bit("cyl", V(0.1, 0.1, 0.1), SILK)
		for k = 1, rings do
			table.insert(b, { b = x.bit("cyl", V(0.1, 0.1, 0.1), SILK), i = i, k = k / (rings + 0.35) })
		end
	end
	return function(F: CFrame, r: number, w: number)
		local function at(i: number, k: number): Vector3
			local q = i / spokes * 2 * pi + 0.2
			return (F * cf(cos(q) * r * k, sin(q) * r * k, 0)).Position
		end
		for i, s in a do
			rope(s, F.Position, at(i, 1), w)
		end
		for _, s in b do
			rope(s.b, at(s.i, s.k), at(s.i + 1, s.k), w * 0.7)
		end
	end
end

local LIST: { [string]: Kit.Power } = {
	web = { color = "#f4f7fa", sound = { "slide", 1.7 },
		hit = function(d, _, on, dir, k) -- клякса паутины прилипла к груди и держится
			Kit.add(d, 1.1, function(x)
				local draw = net(x, Kit.n(8), 1)
				return function(t: number)
					if Kit.gone(d, on) then
						draw(Pool.AWAY, 0, 0)
						return
					end
					local p = Duel.body(d, on, 0.56) - dir * d.A[on].r * 0.7 * d.u
					draw(CFrame.lookAt(p, p + dir), 1.15 * k * d.u * pop(t / 0.12), 0.09 * d.u * out(t, 1.1, 0.25))
				end
			end)
		end,
		shot = function(d, by, from, to, dur, on) -- две нити прилипли и дёрнули врага к себе
			local stick = dur * 0.45
			if on and not d.A[on].still then
				Duel.cue(d, stick, function()
					local a, b = d.A[on], d.A[by]
					local gap = b.x - a.x
					Actor.pull(a, math.sign(gap) * math.clamp(math.abs(gap) - 2.2, 0, 2.6), 0.35, 0, (dur - stick) * 1.7)
					Duel.sound(d, "swing", 1.5, 0.6)
				end)
			end
			Kit.add(d, dur + 0.14, function(x)
				local a, b = x.bit("cyl", V(0.1, 0.1, 0.1), SILK), x.bit("cyl", V(0.1, 0.1, 0.1), SILK)
				local draw = net(x, Kit.n(7), 1)
				return function(t: number)
					local p, q = from(), to()
					local k = math.min(1, t / stick)
					local tip = p:Lerp(q, smooth(k))
					local slack = V(0, sin(t * 60) * 0.1 * d.u * (if k < 1 then 1 else 0.3), 0)
					local w = 0.1 * d.u * out(t, dur + 0.14, 0.1)
					rope(a, p, tip + slack, w)
					rope(b, p + V(0, 0.22 * d.u, 0), tip - slack, w)
					draw(Kit.aim(tip, p), (0.3 + 0.8 * k) * d.u, w * 0.8)
				end
			end)
		end,
		ward = function(d, who, dur) -- сеть перед собой
			Kit.add(d, dur, function(x)
				local draw = net(x, Kit.n(9), 2)
				return function(t: number)
					draw(Kit.at(d, who, 0.55, d.A[who].front + 0.35), d.A[who].h * 0.62 * d.u * pop(t / 0.16), 0.1 * d.u * out(t, dur, 0.15))
				end
			end)
		end },
	stretch = { sound = { "hit_rubber", 0.8 },
		hit = function(d, _, on, dir, k) -- раздутый кулак впечатался и отпружинил
			local skin = Kit.skin(d.A[3 - on] or d.A[on])
			Puppet.squash(d.A[on].P, 0.8 * k)
			Kit.add(d, 0.42, function(x)
				local ball, ring = x.bit("ball", V(1, 1, 1), skin), x.bit("ring", V(1, 1, 1), WHITE, M.Neon)
				return function(t: number)
					local p = Duel.body(d, on, 0.56) - dir * (d.A[on].r + 0.3 + t * 2.4) * d.u
					local s = 1.7 * k * d.u * pop(t / 0.07) * out(t, 0.42, 0.2)
					local flat = 1 - 0.45 * math.exp(-t * 16) * cos(t * 50)
					put(ball, CFrame.lookAt(p, p + dir), V(s * (2 - flat), s * (2 - flat), s * flat))
					put(ring, CFrame.lookAt(p, p + dir), V(1 + t * 9, 1 + t * 9, 0.4) * d.u * out(t, 0.42, 0.3))
				end
			end)
		end,
		shot = function(d, by, from, to, dur) -- рука вытянулась через весь ринг и с хлопком вернулась
			local skin = Kit.skin(d.A[by])
			local n = Kit.n(8)
			Kit.add(d, dur + 0.32, function(x)
				local parts, fist = {}, x.bit("ball", V(1, 1, 1), skin)
				for i = 1, n do
					parts[i] = x.bit("cyl", V(0.1, 0.1, 0.1), if i % 3 == 0 then skin:Lerp(WHITE, 0.25) else skin)
				end
				return function(t: number)
					local p, q = from(), to()
					local k = if t < dur then smooth(t / dur) ^ 1.6 else 1 - smooth((t - dur) / 0.3)
					local side = (q - p):Cross(V(0, 1, 0))
					side = if side.Magnitude > 0.01 then side.Unit else V(0, 0, 1)
					local wave = 0.75 * d.u * (1 - math.min(1, t / dur)) + (if t > dur then 0.5 * d.u * sin((t - dur) * 40) * k else 0)
					local function at(s: number): Vector3
						return p:Lerp(q, k * s) + V(0, sin(s * 9 - t * 22) * wave * s * (1 - s) * 4, 0) + side * cos(s * 9 - t * 22) * wave * 0.6 * s * (1 - s) * 4
					end
					for i, b in parts do
						rope(b, at((i - 1) / n), at(i / n), (0.42 - 0.16 * k) * d.u)
					end
					put(fist, Kit.aim(at(1), q + (q - p)), V(1, 1, 1.15) * (0.6 + 0.5 * k) * d.u)
				end
			end)
		end,
		ward = function(d, who, dur) -- надул пузо: удар пружинит
			local skin = Kit.skin(d.A[who])
			Kit.add(d, dur, function(x)
				local ball, dot = x.bit("ball", V(1, 1, 1), skin), x.bit("ball", V(1, 1, 1), skin:Lerp(Color3.new(), 0.35))
				return function(t: number)
					local k = pop(t / 0.18) * out(t, dur, 0.15)
					local wob = 1 + 0.07 * sin(t * 34)
					local s = d.A[who].h * 0.62 * d.u * k
					local F = Kit.at(d, who, 0.46, d.A[who].r * 0.7)
					put(ball, F, V(s * wob, s / wob, s * 0.8))
					put(dot, F * cf(0, 0, -s * 0.4), V(1, 1, 0.5) * s * 0.09)
				end
			end)
		end },
	lightning = { color = "#ffe45c", sound = { "electric", 1.1 },
		hit = function(d, _, on, dir, k, color) -- разряд прошивает насквозь: мигает, искры бьют в пол
			for i = 0, 3 do
				Duel.cue(d, i * 0.07, function()
					if Kit.gone(d, on) then
						return
					end
					local p, a = Duel.body(d, on, 0.3 + i * 0.18), i * 1.9
					Puppet.flash(d.A[on].P, if i % 2 == 0 then color else INK)
					Fx.bolt(p, V(p.X + cos(a) * 1.9 * d.u * k, d.floor, p.Z + sin(a) * 1.4 * d.u), color, 0.13 * d.u * k, 0.1)
				end)
			end
			Fx.light(Duel.body(d, on, 0.6), color, 5 * k, 14 * d.u, 0.25)
			Fx.star(Duel.body(d, on, 0.6) - dir * 0.4 * d.u, color, 2.6 * k * d.u, 11)
		end,
		shot = function(d, by, from, to, dur, on, color) -- цепь: с руки в пол, с пола во врага, с врага на столбы
			Kit.add(d, dur + 0.22, function(x)
				local ball = x.bit("ball", V(1, 1, 1), WHITE, M.Neon)
				local last, n = -1, 0
				return function(t: number)
					local p, q = from(), to()
					put(ball, cf(p), Vector3.one * (0.7 + 0.25 * sin(t * 70)) * d.u * out(t, dur + 0.22, 0.2))
					if t - last > 0.05 then
						last, n = t, n + 1
						local k = math.min(1, t / dur)
						local mid = p:Lerp(q, 0.5)
						mid = V(mid.X, if n % 2 == 0 then d.floor + 0.2 * d.u else mid.Y + 1.6 * d.u, mid.Z)
						Fx.bolt(p, p:Lerp(mid, math.min(1, k * 2)), color, 0.16 * d.u, 0.08)
						if k > 0.5 then
							Fx.bolt(mid, mid:Lerp(q, k * 2 - 1), color, 0.16 * d.u, 0.08)
						end
						if k >= 1 and on then
							local s = if n % 2 == 0 then 1 else -1
							Fx.bolt(q, q + d.cf:VectorToWorldSpace(V(d.A[on].side * 2.4, 1.8 * s, 1.5 * s) * d.u), color, 0.1 * d.u, 0.08)
						end
					end
				end
			end)
			Fx.light(Kit.hand(d, by), color, 4, 14 * d.u, dur)
		end,
		ward = function(d, who, dur, color) -- клетка из разрядов
			local r = d.A[who].r + 0.7
			for i = 0, math.floor(dur / 0.07) do
				Duel.cue(d, i * 0.07, function()
					if not Kit.gone(d, who) then
						local p = Duel.body(d, who, 0)
						local function at(n: number, y: number): Vector3
							local a = n * 2.1 + i * 0.6
							return V(p.X + cos(a) * r * d.u, p.Y + y * d.u, p.Z + sin(a) * r * d.u)
						end
						Fx.bolt(at(i, 0.1), at(i + 0.6, d.A[who].h * 1.05), color, 0.1 * d.u, 0.1)
						if not Pool.small then
							Fx.bolt(at(i + 1.5, 0.1), at(i + 0.9, d.A[who].h * 1.05), color, 0.08 * d.u, 0.1)
						end
					end
				end)
			end
		end },
	fire = { color = "#ff7a1f", sound = { "fire", 1 },
		hit = function(d, _, on, dir, k, color) -- горит: языки лижут его ещё секунду
			Fx.element("fire", Duel.body(d, on, 0.5), dir, 1.6 * k, d.u)
			Kit.add(d, 1, function(x)
				local bits = {}
				for i = 1, Kit.n(7) do
					bits[i] = x.bit("wedge", V(0.1, 0.1, 0.1), if i % 3 == 0 then hex("#ffd23c") else color, M.Neon)
				end
				return function(t: number)
					for i, b in bits do
						if Kit.gone(d, on) then
							away(b)
							continue
						end
						local q = (t * 2.2 + i * 0.37) % 1
						local a = i * 2.4 + t * 2
						local r = d.A[on].r * (1.05 - q * 0.7) * d.u
						local s = sin(q * pi) * out(t, 1, 0.3) * k * d.u
						put(b, cf(Duel.body(d, on, 0.15 + q * 0.85) + V(cos(a) * r, 0, sin(a) * r)) * turn(0, -a, 0) * turn(0, 0, sin(t * 20 + i) * 0.3), V(0.42 * s, 1.15 * s, 0.5 * s))
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- огненный шар растёт в полёте, за ним горит дорожка
			Kit.add(d, dur + 0.55, function(x)
				local core, shell, tail, path = x.bit("ball", V(1, 1, 1), hex("#fff2a8"), M.Neon), x.bit("ball", V(1, 1, 1), color, M.Neon, 0.35), {}, {}
				for i = 1, 3 do
					tail[i] = x.bit("wedge", V(1, 1, 1), if i == 2 then hex("#ffd23c") else color, M.Neon)
				end
				for i = 1, Kit.n(6) do
					path[i] = x.bit("wedge", V(1, 1, 1), if i % 2 == 0 then hex("#ffd23c") else color, M.Neon)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					local k = math.min(1, t / dur)
					local F = Kit.aim(p0:Lerp(q, k), q + (q - p0))
					local s = if t < dur then (0.6 + 0.9 * k) * d.u else 0
					put(core, F, Vector3.one * s * 0.62)
					put(shell, F, Vector3.one * s * (1 + 0.1 * sin(t * 60)))
					for i, b in tail do
						put(b, F * turn(0, 0, i * 2.1 + t * 14) * cf(0, 0.22 * s, 0.85 * s) * turn(0, pi, 0), V(0.4, 0.5, 1.7) * s)
					end
					for i, b in path do
						local since = t - i / #path * dur
						local h = if since < 0 then 0 else pop(since / 0.1) * math.clamp((0.5 - since) / 0.3, 0, 1)
						local p = p0:Lerp(q, i / #path)
						put(b, cf(p.X, d.floor + 0.45 * h * d.u, p.Z) * turn(0, i * 2, sin(t * 26 + i) * 0.25), V(0.5, 0.95, 0.5) * h * d.u)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- стена огня
			Kit.add(d, dur, function(x)
				local bits = {}
				local n = Kit.n(9)
				for i = 1, n do
					bits[i] = x.bit("wedge", V(1, 1, 1), if i % 2 == 0 then hex("#ffd23c") else color, M.Neon)
				end
				return function(t: number)
					local F = Kit.floor(d, who, d.A[who].front + 0.4)
					for i, b in bits do
						local h = d.A[who].h * (0.55 + 0.25 * sin(t * 17 + i * 1.9)) * pop(t / 0.15) * out(t, dur, 0.18)
						put(b, F * cf(((i - 0.5) / n - 0.5) * 2.7 * d.u, h * 0.5 * d.u, (i % 2) * 0.25 * d.u) * turn(0, i * 1.7, 0), V(0.5 * d.u, h * d.u, 0.55 * d.u))
					end
				end
			end)
		end },
	ice = { color = "#8fd8ff", sound = { "ice", 1 },
		hit = function(d, _, on, _, k, color) -- из пола вокруг него вырастают сосульки и хватают за ноги
			Kit.add(d, 0.95, function(x)
				local bits = {}
				for i = 1, Kit.n(7) do
					bits[i] = x.bit("wedge", V(1, 1, 1), if i % 3 == 0 then WHITE else color, M.Ice)
				end
				local p = Duel.body(d, on, 0)
				p = V(p.X, d.floor, p.Z)
				return function(t: number)
					for i, b in bits do
						local a = i / #bits * 2 * pi
						local h = (1.1 + (i % 3) * 0.55) * k * d.u * pop((t - i * 0.012) / 0.09) * out(t, 0.95, 0.2)
						put(b, cf(p + V(cos(a), 0, sin(a)) * (d.A[on].r + 0.2) * d.u + V(0, h * 0.42, 0)) * turn(0, -a, 0) * turn(0, 0, -0.42), V(0.5 * k * d.u, h, 0.5 * k * d.u))
					end
				end
			end)
			Fx.element("ice", Duel.body(d, on, 0.5), V(0, 1, 0), 1.1 * k, d.u)
		end,
		shot = function(d, _, from, to, dur, _, color) -- по полу бежит ледяная дорожка, над ней копьё
			Kit.add(d, dur + 0.5, function(x)
				local spear, tip, path = x.bit("wedge", V(1, 1, 1), color, M.Ice), x.bit("wedge", V(1, 1, 1), WHITE, M.Ice), {}
				local n = Kit.n(8)
				for i = 1, n do
					path[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then color else WHITE, M.Ice, 0.15)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					local k = math.min(1, t / dur)
					local F = Kit.aim(p0:Lerp(q, k), q + (q - p0)) * turn(0, 0, t * 16)
					local s = if t < dur then pop(t / 0.08) * d.u else 0
					put(spear, F * turn(0, pi, 0), V(0.42, 0.5, 2.3) * s)
					put(tip, F * turn(0, pi, pi) * cf(0, 0.1 * s, 0), V(0.36, 0.42, 1.7) * s)
					for i, b in path do
						local since = t - i / n * dur
						local h = if since < 0 then 0 else pop(since / 0.08) * out(t, dur + 0.5, 0.2)
						local p = p0:Lerp(q, (i - 0.3) / n)
						put(b, cf(p.X, d.floor + 0.05 * d.u, p.Z) * turn(0, i * 1.3, 0), V(1.35 * h, 0.1, 1 * h) * d.u)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- глыбы льда встают стеной и лопаются
			Kit.add(d, dur + 0.2, function(x)
				local bits = {}
				for i = 1, 5 do
					bits[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then color:Lerp(WHITE, 0.35) else color, M.Ice, 0.12)
				end
				local broke = false
				return function(t: number)
					local F = Kit.floor(d, who, d.A[who].front + 0.45)
					if t > dur - 0.12 and not broke then
						broke = true
						Fx.element("ice", (F * cf(0, 1.4 * d.u, 0)).Position, V(0, 1, 0), 0.8, d.u)
					end
					for i, b in bits do
						local h = d.A[who].h * (0.95 - math.abs(i - 3) * 0.2) * pop((t - math.abs(i - 3) * 0.02) / 0.1)
						local fall = math.max(0, t - dur + 0.12)
						put(b, F * cf((i - 3) * 0.62 * d.u * (1 + fall * 3), (h * 0.48 - fall * fall * 30) * d.u, 0) * turn(fall * 5 * (i - 3), (i - 3) * 0.12, (i - 3) * -0.1), V(0.68, h, 0.5) * d.u * out(t, dur + 0.2, 0.12))
					end
				end
			end)
		end },
	smash = { color = "#cbb79a", sound = { "crash", 0.8 },
		hit = function(d, _, on, _, k, color) -- пол трескается лучами, плиты встают дыбом
			Duel.punch(d, V(0, -1, 0), 0.7 * k)
			Kit.add(d, 1.1, function(x)
				local lines, slabs = {}, {}
				for i = 1, Kit.n(7) do
					lines[i] = x.bit("box", V(1, 1, 1), hex("#1d1a18"))
				end
				for i = 1, Kit.n(6) do
					slabs[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then color else STONE)
				end
				local p = Duel.body(d, on, 0)
				p = V(p.X, d.floor + 0.04 * d.u, p.Z)
				return function(t: number)
					local g, e = pop(t / 0.1), out(t, 1.1, 0.3)
					for i, b in lines do
						local long = (1.6 + (i % 3) * 0.7) * k * g * d.u
						put(b, cf(p) * turn(0, i / #lines * 2 * pi + 0.3, 0) * cf(0, 0, -long / 2) * turn(0, 0.12 * (i % 2 * 2 - 1), 0), V(0.16 * e * d.u, 0.05 * d.u, long))
					end
					for i, b in slabs do
						local a = i / #slabs * 2 * pi
						put(b, cf(p) * turn(0, a, 0) * cf(0, 0.3 * g * d.u, -(1.15 + 0.35 * k) * d.u) * turn(-0.75 * g * e, 0, 0), V(1.05 * k, 0.24, 0.95 * k) * g * e * d.u)
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- по полу к врагу бежит горб: плита за плитой подпрыгивает
			local n = Kit.n(8)
			Kit.add(d, dur + 0.45, function(x)
				local bits = {}
				for i = 1, n do
					bits[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then color else STONE)
				end
				local p0, seen = from(), 0
				return function(t: number)
					local q = to()
					for i, b in bits do
						local since = t - i / n * dur + 0.04
						local h = if since < 0 then 0 else sin(math.min(1, since / 0.34) * pi)
						if since >= 0 and i > seen then
							seen = i
							Duel.punch(d, V(0, -0.4, 0), 0.12)
							Fx.puff(V(p0.X + (q.X - p0.X) * i / n, d.floor, p0.Z + (q.Z - p0.Z) * i / n), 2, color, d.u, 0.8, 0.9)
						end
						local p = p0:Lerp(q, i / n)
						local s = 0.8 + i / n * 0.7
						put(b, cf(p.X, d.floor + h * 0.85 * s * d.u - 0.1 * d.u, p.Z) * turn(h * 0.6, i * 0.9, h * 0.4 * (i % 2 * 2 - 1)), V(1.15 * s, 0.45, 1.05 * s) * (if h > 0.02 then d.u else 0))
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- выдернул кусок пола и встал за ним
			Kit.add(d, dur, function(x)
				local a, b, c = x.bit("box", V(1, 1, 1), color), x.bit("box", V(1, 1, 1), STONE), x.bit("box", V(1, 1, 1), STONE)
				return function(t: number)
					local g = pop(t / 0.14) * out(t, dur, 0.14)
					local h = d.A[who].h * 0.95 * g
					local F = Kit.floor(d, who, d.A[who].front + 0.45) * turn(-0.12, 0, 0)
					put(a, F * cf(0, h * 0.45 * d.u, 0), V(1.7, h, 0.45) * d.u)
					put(b, F * cf(-1.05 * d.u, h * 0.28 * d.u, 0.1 * d.u) * turn(0, 0, 0.2), V(0.7, h * 0.66, 0.5) * d.u)
					put(c, F * cf(1.05 * d.u, h * 0.32 * d.u, 0.1 * d.u) * turn(0, 0, -0.16), V(0.7, h * 0.74, 0.5) * d.u)
				end
			end)
		end },
	shadow = { color = "#6b3fd1", sound = { "dark", 1 },
		hit = function(d, _, on, dir, k, color) -- тени-руки выстреливают из-под ног и хватают
			Kit.add(d, 0.8, function(x)
				local pool, arms = x.bit("cyl", V(1, 1, 1), INK), {}
				for i = 1, Kit.n(5) do
					arms[i] = { x.bit("cyl", V(1, 1, 1), INK), x.bit("ball", V(1, 1, 1), INK), x.bit("ball", V(1, 1, 1), color, M.Neon) }
				end
				local p = Duel.body(d, on, 0)
				p = V(p.X, d.floor + 0.05 * d.u, p.Z)
				return function(t: number)
					local e = out(t, 0.8, 0.25)
					local r = 3.4 * k * pop(t / 0.12) * e * d.u
					put(pool, cf(p) * turn(0, 0, HALF), V(0.05 * d.u, r, r))
					for i, a in arms do
						local q = i / #arms * 2 * pi + 0.4
						local foot = p + V(cos(q), 0, sin(q)) * 1.25 * k * d.u
						local to = if Kit.gone(d, on) then foot else Duel.body(d, on, 0.35 + (i % 3) * 0.2) + V(cos(q), 0, sin(q)) * 0.55 * d.u
						local tip = foot:Lerp(to, pop(t / 0.14) * e)
						rope(a[1], foot, tip, 0.2 * d.u * e)
						put(a[2], cf(tip), Vector3.one * 0.5 * d.u * e)
						put(a[3], cf(tip) * cf(0, 0.12 * d.u, 0) + dir * -0.16 * d.u, Vector3.one * 0.13 * d.u * e)
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- тень ползёт по полу и встаёт у врага за спиной шипами
			Kit.add(d, dur + 0.45, function(x)
				local n = Kit.n(6)
				local blots, spikes, eyes = {}, {}, { x.bit("ball", V(1, 1, 1), color, M.Neon), x.bit("ball", V(1, 1, 1), color, M.Neon) }
				for i = 1, n do
					blots[i] = x.bit("cyl", V(1, 1, 1), INK)
				end
				for i = 1, Kit.n(5) do
					spikes[i] = x.bit("wedge", V(1, 1, 1), if i == 2 then color else INK)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					local k, e = math.min(1, t / dur), out(t, dur + 0.45, 0.2)
					local head = V(0, 0, 0)
					for i, b in blots do -- змеится
						local s = math.max(0, k - (i - 1) * 0.07)
						local p = p0:Lerp(q, s) + d.cf:VectorToWorldSpace(V(0, 0, sin(s * 12) * 0.55 * d.u))
						p = V(p.X, d.floor + (0.09 - i * 0.008) * d.u, p.Z)
						head = if i == 1 then p else head
						local r = (1.7 - i * 0.16) * d.u * e
						put(b, cf(p) * turn(0, 0, HALF), V(0.05 * d.u, r, r))
					end
					for i, b in eyes do
						put(b, cf(head + d.cf:VectorToWorldSpace(V(0, 0.06, (i - 1.5) * 0.5) * d.u)), if t < dur then V(0.3, 0.1, 0.18) * d.u else Vector3.zero)
					end
					for i, b in spikes do
						local h = (1.6 + (i % 2) * 0.9) * pop((t - dur + 0.03) / 0.08) * e * d.u
						local a = i / #spikes * 2 * pi
						put(b, cf(q.X + cos(a) * 0.8 * d.u, d.floor + h * 0.45, q.Z + sin(a) * 0.8 * d.u) * turn(0, -a, 0.25), if t > dur - 0.03 then V(0.42 * d.u, h, 0.42 * d.u) else Vector3.zero)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- закутался в тьму, видны одни глаза
			Kit.add(d, dur, function(x)
				local pool, veil, eyes = x.bit("cyl", V(1, 1, 1), INK), {}, { x.bit("ball", V(1, 1, 1), color, M.Neon), x.bit("ball", V(1, 1, 1), color, M.Neon) }
				for i = 1, Kit.n(6) do
					veil[i] = x.bit("ball", V(1, 1, 1), INK, nil, 0.12)
				end
				return function(t: number)
					local g = pop(t / 0.16) * out(t, dur, 0.18)
					local h, r = d.A[who].h, (d.A[who].r + 0.35) * d.u
					put(pool, Kit.floor(d, who) * turn(0, 0, HALF), V(0.05 * d.u, r * 3 * g, r * 3 * g))
					for i, b in veil do
						local a = i * 2.4 + t * 5
						put(b, cf(Duel.body(d, who, (i - 0.5) / #veil * 0.9) + V(cos(a), 0, sin(a)) * r * 0.45), V(r * 1.5, h * 0.36 * d.u, r * 1.5) * g)
					end
					for i, b in eyes do
						put(b, Kit.at(d, who, 0.78, d.A[who].r + 0.75) * cf((i - 1.5) * 0.55 * d.u, 0, 0) * turn(0, 0, (i - 1.5) * 0.5), V(0.38, 0.14, 0.12) * d.u * g)
					end
				end
			end)
		end },
	beam = { sound = { "laser", 1 },
		hit = function(d, _, on, dir, k, color) -- выжженный диск света за спиной
			Fx.light(Duel.body(d, on, 0.5), color, 5 * k, 16 * d.u, 0.3)
			Kit.add(d, 0.5, function(x)
				local disc, ring, rays = x.bit("cyl", V(1, 1, 1), color, M.Neon, 0.35), x.bit("ring", V(1, 1, 1), WHITE, M.Neon), {}
				for i = 1, Kit.n(6) do
					rays[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then WHITE else color, M.Neon)
				end
				return function(t: number)
					local p = Duel.body(d, on, 0.55) + dir * 1.1 * d.u
					local F = CFrame.lookAt(p, p + dir)
					local g, e = pop(t / 0.1), out(t, 0.5, 0.25)
					put(disc, F * turn(0, HALF, 0), V(0.06 * d.u, 2.6 * k * g * e * d.u, 2.6 * k * g * e * d.u))
					put(ring, F, V(3.4 * k * g * d.u, 3.4 * k * g * d.u, 0.5 * e * d.u))
					for i, b in rays do
						local long = (1.5 + 3 * g) * k * d.u
						put(b, F * turn(0, 0, i / #rays * 2 * pi) * turn(0.35, 0, 0) * cf(0, 0, -long * 0.6), V(0.12 * e * d.u, 0.12 * e * d.u, long))
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- набирает свет в ладонях и бьёт толстым лучом с кольцами
			local charge = dur * 0.4
			Duel.sound(d, "charge", 1.6, 0.4)
			Kit.add(d, dur + 0.28, function(x)
				local orb, core, shell, rings = x.bit("ball", V(1, 1, 1), WHITE, M.Neon), x.bit("cyl", V(1, 1, 1), WHITE, M.Neon), x.bit("cyl", V(1, 1, 1), color, M.Neon, 0.4), {}
				for i = 1, Kit.n(4) do
					rings[i] = x.bit("ring", V(1, 1, 1), color, M.Neon)
				end
				return function(t: number)
					local p, q = from(), to()
					local e = out(t, dur + 0.28, 0.2)
					put(orb, cf(p), Vector3.one * (0.3 + math.min(1, t / charge) * 0.9 + 0.1 * sin(t * 80)) * e * d.u)
					local k = math.clamp((t - charge) / (dur - charge), 0, 1)
					local tip = p:Lerp(q + (q - p).Unit * (if t > dur then 1.6 * d.u else 0), k)
					local w = (0.85 + 0.12 * sin(t * 75)) * e * d.u
					rope(core, p, tip, if k > 0 then w * 0.5 else 0)
					rope(shell, p, tip, if k > 0 then w else 0)
					for i, b in rings do
						local s = (t * 3.2 + i / #rings) % 1
						local r = (1.3 + s * 0.8) * e * d.u
						put(b, Kit.aim(p:Lerp(tip, s), q), if k > 0 then V(r, r, 0.4 * d.u) else Vector3.zero)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- световой щит-линза
			Kit.add(d, dur, function(x)
				local disc, ring, ring2 = x.bit("cyl", V(1, 1, 1), color, M.Neon, 0.6), x.bit("ring", V(1, 1, 1), WHITE, M.Neon), x.bit("ring", V(1, 1, 1), color, M.Neon)
				return function(t: number)
					local r = d.A[who].h * 1.15 * pop(t / 0.14) * out(t, dur, 0.14) * d.u
					local F = Kit.at(d, who, 0.52, d.A[who].front + 0.4)
					put(disc, F * turn(0, HALF, 0), V(0.05 * d.u, r * 0.94, r * 0.94))
					put(ring, F, V(r, r, 0.5 * d.u))
					local s = r * (0.35 + 0.5 * ((t * 2.4) % 1))
					put(ring2, F, V(s, s, 0.35 * d.u))
				end
			end)
		end },
}
return LIST
