--!strict
-- Приёмы бойцов, часть 2: колдовство, когти, звук, яд, еда, ветер, техника, двойники.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Kit = require("./PowerKit")
local Lite = require("./Lite")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local Things = require("./Things")

local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, hex = CFrame.new, CFrame.Angles, Color3.fromHex
local rope, put, pop, smooth, out, HALF = Kit.rope, Kit.put, Kit.pop, Kit.smooth, Kit.out, Kit.HALF
local sin, cos, pi = math.sin, math.cos, math.pi

local GOLD, STEEL = hex("#ffd23c"), hex("#5c6670")
local RAINBOW = { hex("#ff5fa8"), hex("#ffd23c"), hex("#7be0ff"), hex("#a98bff"), hex("#8cf07a") }
local FOOD = { "торт", "помидор", "бургер", "пончик", "арбуз", "яйц", "банан" }
local function dish(i: number): string
	return Things.sculpt(FOOD[(i - 1) % #FOOD + 1]) or "toast"
end

-- круг с письменами: кольцо, квадраты и огни по краю
local function rune(x: Acts.Act, color: Color3): (F: CFrame, r: number, t: number) -> ()
	local ring, box, dots = x.bit("ring", V(1, 1, 1), color, M.Neon), {}, {}
	for i = 1, 8 do
		box[i] = x.bit("box", V(1, 1, 1), if i > 4 then WHITE else color, M.Neon)
	end
	for i = 1, Kit.n(5) do
		dots[i] = x.bit("ball", V(1, 1, 1), RAINBOW[i], M.Neon)
	end
	return function(F: CFrame, r: number, t: number)
		put(ring, F, V(r * 2, r * 2, r * 0.22))
		for i, b in box do
			local G = F * turn(0, 0, (if i > 4 then -t * 2.4 + 0.78 else t * 1.8) + i * HALF)
			put(b, G * cf(0, r * 0.62, 0), V(r * 1.24, r * 0.06, r * 0.05))
		end
		for i, b in dots do
			local a = i / #dots * 2 * pi - t * 3
			put(b, F * cf(cos(a) * r, sin(a) * r, 0), Vector3.one * (r * 0.2))
		end
	end
end
-- двойник: своя кукла попроще, бежит из точки в точку. move ведёт его каждый кадр
local function twin(d: Duel.Duel, who: number, dur: number, move: (P: any, t: number, dt: number) -> CFrame)
	if not d.near or Kit.gone(d, who) then
		return
	end
	local a = d.A[who]
	local P = Puppet.new(a.f, d.u, d.folder)
	Lite.cut(P, if Pool.small then 14 else 24)
	for _, p in P.parts do
		p.Transparency = math.max(p.Transparency, 0.25)
		p.CastShadow = false
	end
	local last = Pool.AWAY
	Kit.add(d, dur, function()
		return function(t: number, _: number, dt: number)
			last = move(P, t, dt)
			Puppet.step(P, last, dt)
		end
	end).done = function()
		Fx.puff((last * cf(0, a.h * 0.5 * d.u, 0)).Position, 6, WHITE, d.u, 1, 1)
		Puppet.destroy(P)
	end
end
-- смерч: кольца одно над другим
local function funnel(x: Acts.Act, n: number, color: Color3): (p: Vector3, h: number, r: number, t: number) -> ()
	local rings, bits = {}, {}
	for i = 1, n do
		rings[i] = x.bit("ring", V(1, 1, 1), if i % 2 == 0 then WHITE else color)
	end
	for i = 1, Kit.n(5) do
		bits[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then hex("#efe6d6") else color)
	end
	return function(p: Vector3, h: number, r: number, t: number)
		for i, b in rings do
			local k = i / n
			local w = r * (0.3 + 0.75 * k) * 2
			put(b, cf(p + V(cos(t * 9 + i) * r * 0.16, h * k, sin(t * 9 + i) * r * 0.16)) * turn(HALF + sin(t * 11 + i) * 0.16, 0, 0), V(w, w, h / n * 1.5))
		end
		for i, b in bits do
			local k = (t * 0.9 + i * 0.21) % 1
			local a = t * 15 + i * 2
			put(b, cf(p + V(cos(a) * r * (0.4 + k), h * k, sin(a) * r * (0.4 + k))) * turn(a, a, 0), V(0.5, 0.06, 0.24) * r)
		end
	end
end

local LIST: { [string]: Kit.Power } = {
	magic = { color = "#a98bff", sound = { "chime", 1 },
		hit = function(d, _, on, dir, k, color) -- круг вспыхивает на груди, из него летят звёзды
			for i = 1, 3 do
				Duel.cue(d, (i - 1) * 0.09, function()
					if not Kit.gone(d, on) then
						local a = i * 2.1
						Fx.star(Duel.body(d, on, 0.55) + V(cos(a), sin(a), 0) * 0.9 * d.u, RAINBOW[i], 1.5 * k * d.u, 8)
					end
				end)
			end
			Kit.add(d, 0.6, function(x)
				local draw = rune(x, color)
				return function(t: number)
					local p = Duel.body(d, on, 0.55) - dir * d.A[on].r * 0.8 * d.u
					draw(CFrame.lookAt(p, p + dir), 1.5 * k * d.u * pop(t / 0.12) * out(t, 0.6, 0.2), t * 2)
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- пять огоньков расходятся веером и сходятся в цель
			Kit.add(d, dur + 0.12, function(x)
				local draw, orbs = rune(x, color), {}
				for i = 1, 5 do
					orbs[i] = { x.bit("ball", V(1, 1, 1), RAINBOW[i], M.Neon), x.bit("wedge", V(1, 1, 1), RAINBOW[i], M.Neon, 0.3) }
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					local way = if (q - p0).Magnitude > 0.1 then (q - p0).Unit else V(1, 0, 0)
					local G = CFrame.lookAt(p0, p0 + way)
					draw(G * cf(0, 0, -0.4 * d.u), 1.2 * d.u * pop(t / 0.1) * out(t, dur, 0.15), t)
					for i, o in orbs do
						local function at(k: number): Vector3
							local a = i / 5 * 2 * pi + k * 3
							return p0:Lerp(q, k) + (G.RightVector * cos(a) + G.UpVector * sin(a)) * sin(k * pi) * 2.1 * d.u
						end
						local k = math.clamp(t / dur, 0, 1) ^ 1.4
						local s = if t < dur then 0.55 * d.u else 0
						put(o[1], cf(at(k)), Vector3.one * s)
						put(o[2], Kit.aim(at(k), at(math.max(0, k - 0.05))) * cf(0, 0, -s * 1.1), V(0.5, 0.6, 2) * s)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color)
			Kit.add(d, dur, function(x)
				local draw = rune(x, color)
				return function(t: number)
					draw(Kit.at(d, who, 0.55, d.A[who].front + 0.35), d.A[who].h * 0.58 * d.u * pop(t / 0.16) * out(t, dur, 0.15), t)
				end
			end)
		end },
	claws = { color = "#fff2dc", sound = { "swing", 1.6 },
		hit = function(d, _, on, dir, k, color) -- три длинных росчерка поперёк
			local lean = if d.t % 2 < 1 then 1 else -1
			Kit.add(d, 0.45, function(x)
				local cuts = {}
				for i = 1, 6 do
					cuts[i] = x.bit("box", V(1, 1, 1), if i > 3 then hex("#e4492b") else color, M.Neon)
				end
				return function(t: number)
					local p = Duel.body(d, on, 0.55) - dir * (d.A[on].r + 0.15) * d.u
					local F = CFrame.lookAt(p, p + dir) * turn(0, 0, 0.75 * lean)
					for i, b in cuts do
						local n = (i - 1) % 3
						local g = smooth((t - n * 0.025) / 0.07)
						local long = 3 * k * g * d.u
						put(b, F * cf((n - 1) * 0.6 * k * d.u, (1 - g) * 1.4 * d.u, if i > 3 then -0.05 * d.u else 0), V((if i > 3 then 0.3 else 0.15) * k * out(t, 0.45, 0.25) * d.u, long, 0.05 * d.u))
					end
				end
			end)
			Fx.throw(Fx.chip("box", M.Neon, V(0.08, 0.5, 0.08), { grav = 14, up = 3, speed = 6 }), Duel.body(d, on, 0.55), dir, Kit.n(6), WHITE, d.u)
		end,
		shot = function(d, _, from, to, dur, _, color) -- три серпа воздуха один за другим
			Kit.add(d, dur + 0.16, function(x)
				local arcs = {}
				for i = 1, 3 do
					arcs[i] = {}
					for n = 1, 4 do
						arcs[i][n] = x.bit("box", V(1, 1, 1), if n == 1 or n == 4 then hex("#e4492b") else color, M.Neon)
					end
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					for i, arc in arcs do
						local k = (t - (i - 1) * 0.06) / dur
						local F = Kit.aim(p0:Lerp(q, math.clamp(k, 0, 1.1)), q + (q - p0)) * turn(0, 0, (i - 2) * 0.7)
						local s = if k > 0 and k < 1.1 then (0.8 + 0.6 * k) * d.u else 0
						for n, b in arc do
							local a = (n - 2.5) * 0.52
							put(b, F * cf(0, sin(a) * 1.3 * s, (1 - cos(a)) * 1.5 * s) * turn(-a, 0, 0), V(0.12 * s, 0.76 * s, 0.26 * s))
						end
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- скрестил когти: шесть клинков крестом
			Kit.add(d, dur, function(x)
				local cuts = {}
				for i = 1, 6 do
					cuts[i] = x.bit("wedge", V(1, 1, 1), color, M.Metal)
				end
				return function(t: number)
					local F = Kit.at(d, who, 0.6, d.A[who].front + 0.3)
					local g = pop(t / 0.12) * out(t, dur, 0.12)
					for i, b in cuts do
						local s = if i > 3 then 1 else -1
						put(b, F * turn(0, 0, s * 0.72) * cf(((i - 1) % 3 - 1) * 0.42 * d.u, 0, 0.1 * s * d.u), V(0.16, d.A[who].h * 0.9 * g, 0.34) * d.u)
					end
				end
			end)
		end },
	sound = { color = "#ff5fa8", sound = { "boom", 1.5 },
		hit = function(d, _, on, dir, k, color) -- тело звенит, от него расходятся круги
			Puppet.shake(d.A[on].P, 2.2 * k)
			Kit.add(d, 0.55, function(x)
				local rings = {}
				for i = 1, 4 do
					rings[i] = x.bit("ring", V(1, 1, 1), if i % 2 == 0 then WHITE else color, M.Neon)
				end
				return function(t: number)
					local p = Duel.body(d, on, 0.55) - dir * 0.4 * d.u
					for i, b in rings do
						local s = (t - (i - 1) * 0.06) / 0.34
						local r = 4.2 * k * smooth(s) * d.u
						put(b, CFrame.lookAt(p, p + dir), if s > 0 and s < 1 then V(r, r, 0.6 * (1 - s) * d.u) else Vector3.zero)
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- крик: кольца растут от рта до врага
			Kit.add(d, dur + 0.2, function(x)
				local n = Kit.n(8)
				local rings = {}
				for i = 1, n do
					rings[i] = x.bit("ring", V(1, 1, 1), if i % 3 == 0 then WHITE elseif i % 3 == 1 then color else GOLD, M.Neon)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					for i, b in rings do
						local s = (t - (i - 1) / n * dur * 0.55) / (dur * 0.6)
						local r = (0.5 + 2.6 * s) * (1 + 0.08 * sin(t * 90)) * d.u
						put(b, Kit.aim(p0:Lerp(q, math.clamp(s, 0, 1)), q + (q - p0)), if s > 0 and s < 1.02 then V(r, r, 0.55 * d.u) else Vector3.zero)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- столбики громкости скачут стеной
			Kit.add(d, dur, function(x)
				local bars = {}
				for i = 1, Kit.n(7) do
					bars[i] = x.bit("box", V(1, 1, 1), RAINBOW[(i - 1) % 5 + 1], M.Neon)
				end
				return function(t: number)
					local F = Kit.floor(d, who, d.A[who].front + 0.4)
					local e = pop(t / 0.12) * out(t, dur, 0.12)
					for i, b in bars do
						local h = d.A[who].h * (0.35 + 0.65 * math.abs(sin(t * 13 + i * 1.7))) * e
						put(b, F * cf((i - (#bars + 1) / 2) * 0.46 * d.u, h * 0.5 * d.u, 0), V(0.34, h, 0.3) * d.u)
					end
				end
			end)
		end },
	poison = { color = "#8be04a", sound = { "poison", 1 },
		hit = function(d, _, on, _, k, color) -- позеленел, пузыри лезут вверх, под ногами лужа
			Puppet.flash(d.A[on].P, color)
			Kit.add(d, 1.1, function(x)
				local pool, bits = x.bit("cyl", V(1, 1, 1), color, M.Glass, 0.15), {}
				for i = 1, Kit.n(8) do
					bits[i] = x.bit("ball", V(1, 1, 1), if i % 3 == 0 then hex("#d8ff9a") else color, M.Glass, 0.2)
				end
				return function(t: number)
					if Kit.gone(d, on) then
						t = 1.09
					end
					local p = Duel.body(d, on, 0)
					local r = 2.9 * k * pop(t / 0.2) * out(t, 1.1, 0.3) * d.u
					put(pool, cf(p.X, d.floor + 0.05 * d.u, p.Z) * turn(0, 0, HALF), V(0.07 * d.u, r, r * 0.8))
					for i, b in bits do
						local q = (t * 1.5 + i * 0.29) % 1
						local a = i * 2.4
						local s = sin(math.min(1, q * 1.15) * pi) * (0.3 + (i % 3) * 0.14) * k * out(t, 1.1, 0.25) * d.u
						put(b, cf(p + V(cos(a) * d.A[on].r * d.u, (0.1 + q * 1.1) * d.A[on].h * d.u, sin(a) * d.A[on].r * d.u)), Vector3.one * s)
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- тягучий плевок дугой, капли остаются на полу
			Kit.add(d, dur + 0.5, function(x)
				local blobs, drops, n = {}, {}, Kit.n(5)
				for i = 1, 5 do
					blobs[i] = x.bit("ball", V(1, 1, 1), if i == 1 then hex("#d8ff9a") else color, M.Glass, 0.12)
				end
				for i = 1, n do
					drops[i] = x.bit("cyl", V(1, 1, 1), color, M.Glass, 0.15)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					for i, b in blobs do
						local k = math.max(0, t / dur - (i - 1) * 0.055)
						local s = (1.05 - i * 0.14) * (1 + 0.14 * sin(t * 30 + i)) * d.u
						put(b, cf(p0:Lerp(q, k) + V(0, sin(k * pi) * 1.7 * d.u, 0)), if t < dur then V(s, s * 0.85, s) else Vector3.zero)
					end
					for i, b in drops do
						local since = t - i / (n + 1) * dur - 0.09
						local r = (0.5 + (i % 3) * 0.3) * pop(since / 0.1) * out(t, dur + 0.5, 0.2) * d.u
						local p = p0:Lerp(q, i / (n + 1))
						put(b, cf(p.X, d.floor + 0.05 * d.u, p.Z) * turn(0, 0, HALF), if since > 0 then V(0.06 * d.u, r, r) else Vector3.zero)
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- вонючее облако
			Kit.add(d, dur, function(x)
				local bits = {}
				for i = 1, Kit.n(8) do
					bits[i] = x.bit("ball", V(1, 1, 1), if i % 2 == 0 then color else hex("#5fae3c"), nil, 0.25)
				end
				return function(t: number)
					local g = pop(t / 0.18) * out(t, dur, 0.18)
					for i, b in bits do
						local a = i * 2.4 + t * 1.6
						local r = (d.A[who].front + 0.15) * d.u
						put(b, cf(Duel.body(d, who, 0.12 + (i / #bits) * 0.8) + V(cos(a) * r, sin(t * 4 + i) * 0.12 * d.u, sin(a) * r)), Vector3.one * (1.15 + (i % 3) * 0.3) * g * d.u)
					end
				end
			end)
		end },
	food = { color = "#ff9ecb", sound = { "hit_paper", 0.8 },
		hit = function(d, _, on, dir, k) -- тортом в лицо, крем во все стороны
			Kit.add(d, 0.95, function(x)
				local cake, cream = x.thing(dish(1), 1.35 * k), {}
				for i = 1, Kit.n(7) do
					cream[i] = x.bit("ball", V(1, 1, 1), if i % 3 == 0 then hex("#ff7fa3") else hex("#fff3dc"))
				end
				return function(t: number)
					local p = Duel.body(d, on, 0.8) - dir * (d.A[on].r * 0.6 + 0.1) * d.u
					local slip = math.max(0, t - 0.35) ^ 2 * 5
					Things.put(cake, CFrame.lookAt(p - V(0, slip * d.u, 0), p + dir - V(0, slip * d.u, 0)) * turn(HALF, 0, 0), pop(t / 0.06) * math.max(0.02, out(t, 0.95, 0.2)))
					for i, b in cream do
						local a = i / #cream * 2 * pi
						local v = V(cos(a) * 2.6, 2.6 + sin(a) * 2, sin(a) * 1.6) * t * k
						local s = (0.42 - t * 0.3) * k * d.u
						put(b, cf(p + (v - V(0, 9 * t * t, 0)) * d.u), Vector3.one * math.max(0, s))
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur) -- обед летит очередью: первое, второе и компот
			local n = if Pool.small then 4 else 6
			Kit.add(d, dur + 0.3, function(x)
				local list = {}
				for i = 1, n do
					list[i] = x.thing(dish(i + 1), 1.05)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					for i, b in list do
						local k = (t - (i - 1) * 0.05) / dur
						local over = math.max(0, k - 1) -- попал и отскочил вверх
						local p = p0:Lerp(q, math.clamp(k, 0, 1)) + V(0, (sin(math.clamp(k, 0, 1) * pi) * (0.5 + (i % 3) * 0.7) + over * 3 - over * over * 6) * d.u, 0) + d.cf:VectorToWorldSpace(V(0, 0, sin(i * 2.4) * (sin(math.clamp(k, 0, 1) * pi) + over * 2) * 0.8 * d.u))
						Things.put(b, if k > 0 then cf(p) * turn(t * 9 + i, i, t * 6) else Pool.AWAY, math.max(0.02, out(t, dur + 0.3, 0.12)))
					end
				end
			end)
		end,
		ward = function(d, who, dur) -- прикрылся огромным блином со стопкой
			local pan = Things.sculpt("блин") or "patty"
			Kit.add(d, dur, function(x)
				local big = x.thing(pan, 2.5)
				return function(t: number)
					local F = Kit.at(d, who, 0.5, d.A[who].front + 0.45)
					Things.put(big, F * turn(-HALF, 0, 0) * turn(0, t * 2.5, 0) * turn(sin(t * 20) * 0.06, 0, 0), math.max(0.02, pop(t / 0.14) * out(t, dur, 0.14)))
				end
			end)
		end },
	wind = { color = "#d6f3ee", sound = { "wind", 1.2 },
		hit = function(d, _, on, _, k, color) -- закрутило и подбросило
			if not d.A[on].still then
				d.A[on].spin = { t = 0, dur = 0.55, turns = 2 }
				Actor.pull(d.A[on], 0, 0.7 * k, 0, 0.6)
			end
			Kit.add(d, 0.75, function(x)
				local draw = funnel(x, Kit.n(6), color)
				return function(t: number)
					local e = pop(t / 0.12) * out(t, 0.75, 0.25)
					local p = Duel.body(d, on, 0)
					draw(V(p.X, d.floor, p.Z), d.A[on].h * 1.1 * k * e * d.u, (d.A[on].r + 0.4) * e * d.u, t)
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- смерч бежит по полу, виляя
			Kit.add(d, dur + 0.15, function(x)
				local draw = funnel(x, Kit.n(6), color)
				local p0 = from()
				return function(t: number)
					local q = to()
					local k = math.min(1, t / dur)
					local p = p0:Lerp(q, k) + d.cf:VectorToWorldSpace(V(0, 0, sin(k * 10) * 0.7 * (1 - k) * d.u))
					local e = pop(t / 0.1) * out(t, dur + 0.15, 0.15)
					draw(V(p.X, d.floor, p.Z), (2.2 + 1.6 * k) * e * d.u, (0.8 + 0.7 * k) * e * d.u, t)
				end
			end)
		end,
		ward = function(d, who, dur, color) -- сам стоит в середине смерча
			Kit.add(d, dur, function(x)
				local draw = funnel(x, Kit.n(7), color)
				return function(t: number)
					local e = pop(t / 0.16) * out(t, dur, 0.18)
					local p = Duel.body(d, who, 0)
					draw(V(p.X, d.floor, p.Z), d.A[who].h * 1.05 * e * d.u, (d.A[who].r + 0.55) * e * d.u, t)
				end
			end)
		end },
	tech = { color = "#59e0ff", sound = { "glitch", 1.4 },
		hit = function(d, _, on, dir, k, color) -- прицел защёлкнулся, тело брызнуло квадратиками
			Kit.add(d, 0.6, function(x)
				local corners, cubes = {}, {}
				for i = 1, 8 do
					corners[i] = x.bit("box", V(1, 1, 1), color, M.Neon)
				end
				for i = 1, Kit.n(7) do
					cubes[i] = x.bit("box", V(1, 1, 1), if i % 3 == 0 then WHITE elseif i % 3 == 1 then color else hex("#2f7cff"), M.Neon)
				end
				local p0 = Duel.body(d, on, 0.55)
				return function(t: number)
					local p = Duel.body(d, on, 0.55) - dir * (d.A[on].r + 0.2) * d.u
					local F = CFrame.lookAt(p, p + dir)
					local r = (1.1 + 1.6 * (1 - pop(t / 0.12))) * k * d.u
					local e = out(t, 0.6, 0.2)
					for i, b in corners do
						local q = math.floor((i - 1) / 2) * HALF + HALF / 2
						local c = F * turn(0, 0, q) * cf(0, r * 1.414, 0) * turn(0, 0, HALF / 2 + (if i % 2 == 0 then HALF else 0))
						put(b, c * cf(0, -0.25 * k * d.u, 0) * turn(0, 0, 0), V(0.11, 0.5 * k, 0.08) * e * d.u)
					end
					for i, b in cubes do
						local a = i * 2.4
						local step = math.floor(t * 20) / 20 -- летят рывками, как пиксели
						local s = 0.34 * k * (1 - t / 0.6) * d.u
						put(b, cf(p0 + (dir * 2 + V(cos(a) * 1.4, 1 + sin(a) * 1.8, sin(a * 1.7))) * step * 2.6 * k * d.u), Vector3.one * s)
					end
				end
			end)
		end,
		shot = function(d, _, from, to, dur, _, color) -- три ракетки с дымом рисуют петли
			Kit.add(d, dur + 0.1, function(x)
				local list, lines, last = {}, {}, 0
				for i = 1, 3 do
					list[i] = x.thing("rocket", 0.95)
					lines[i] = x.bit("cyl", V(1, 1, 1), color, M.Neon, 0.3)
				end
				local p0 = from()
				return function(t: number)
					local q = to()
					local side = d.cf:VectorToWorldSpace(V(0, 0, 1))
					for i, r in list do
						local function at(k: number): Vector3
							return p0:Lerp(q, k) + (V(0, sin(k * pi) * (1.9 - i * 0.6), 0) + side * sin(k * 2 * pi) * (i - 2) * 1.5) * d.u
						end
						local k = math.clamp(t / dur - (i - 1) * 0.04, 0, 1)
						Things.put(r, if t < dur then Kit.aim(at(k), at(math.min(1.02, k + 0.03))) * turn(0, pi, 0) else Pool.AWAY, 1)
						rope(lines[i], at(math.max(0, k - 0.09)), at(k), if t < dur then 0.24 * d.u else 0)
						if t - last > 0.05 and i == math.floor(t * 20) % 3 + 1 then
							last = t
							Fx.puff(at(k), 1, WHITE, d.u, 0.7, 0.3)
						end
					end
				end
			end)
		end,
		ward = function(d, who, dur, color) -- голограмма из сот
			Kit.add(d, dur, function(x)
				local bits, frame = {}, {}
				local n = if Pool.small then 6 else 9
				for i = 1, n do
					bits[i] = x.bit("box", V(1, 1, 1), if i % 4 == 0 then WHITE else color, M.Neon, 0.45)
				end
				for i = 1, 2 do
					frame[i] = x.bit("box", V(1, 1, 1), STEEL, M.Metal)
				end
				return function(t: number)
					local F = Kit.at(d, who, 0.5, d.A[who].front + 0.45)
					local e = out(t, dur, 0.14)
					local rows = n / 3
					local h = d.A[who].h * 1.05
					for i, b in bits do
						local c, r = (i - 1) % 3 - 1, math.floor((i - 1) / 3)
						local g = pop((t - (r + math.abs(c)) * 0.025) / 0.09) * e
						put(b, F * cf(c * 0.86 * d.u, ((r + 0.5) / rows - 0.5) * h * d.u, math.abs(c) * 0.22 * d.u) * turn(0, c * -0.4, 0), V(0.8, h / rows * 0.92, 0.06) * g * d.u)
					end
					for i, b in frame do
						put(b, F * cf((i - 1.5) * 2.75 * d.u, 0, 0.42 * d.u), V(0.14, h * e, 0.14) * d.u)
					end
				end
			end)
		end },
	clones = { color = "#e8f1ff", sound = { "pop", 1.2 },
		hit = function(d, by, on, dir) -- следом бьют двойники: справа и слева
			for i = 1, if Pool.small then 1 else 2 do
				local side = (i * 2 - 3) * 1.5
				Duel.cue(d, 0.05 + i * 0.05, function()
					local a = d.A[by]
					local started = false
					twin(d, by, 0.55, function(P, t)
						local b = d.A[on]
						if not started then
							started = true
							Puppet.play(P, "jab", { fade = 0.02, speed = 1.5 })
						end
						local x = b.x + a.side * (a.front + b.front) * (1.5 - 0.7 * smooth(t / 0.2))
						local z = b.z + side * (1.2 - 0.4 * smooth(t / 0.2))
						local at = V(x, 0, z)
						return d.cf * cf(at * d.u) * turn(0, math.atan2(b.x - x, b.z - z), 0)
					end)
					Fx.star(Duel.body(d, on, 0.5) - dir * 0.3 * d.u + V(0, 0, 0), WHITE, 1.2 * d.u, 7)
				end)
			end
		end,
		shot = function(d, by, _, to, dur) -- двойник отделяется, бежит через ринг и врезается головой
			local a = d.A[by]
			local x0, z0 = a.x, a.z
			twin(d, by, dur + 0.05, function(P, t)
				local q = d.cf:PointToObjectSpace(to()) / d.u
				local k = math.min(1, t / dur)
				if t < 0.05 then
					Puppet.move(P, 2)
				elseif k > 0.55 and not P.act then
					Puppet.play(P, "slam", { fade = 0.05, speed = 1.6 })
				end
				local x, z = x0 + (q.X - x0) * k, z0 + (q.Z - z0) * k
				return d.cf * cf(V(x, sin(math.clamp((k - 0.5) / 0.5, 0, 1) * pi) * 1.1, z) * d.u) * turn(0, math.atan2(q.X - x0, q.Z - z0), 0)
			end)
		end,
		ward = function(d, who, dur) -- двойник выскочил вперёд и принял удар
			local a = d.A[who]
			local f = d.A[3 - who] or a
			local started = false
			twin(d, who, dur, function(P, t)
				if not started then
					started = true
					Puppet.play(P, "guard", { fade = 0.03, hold = true })
				end
				local way = if f.x > a.x then 1 else -1
				local x = a.x + way * (a.front * 0.6 + 0.75) * smooth(t / 0.14)
				return d.cf * cf(V(x, sin(smooth(t / 0.14) * pi) * 0.5, a.z + d.cam * 0.7) * d.u) * turn(0, way * HALF, 0)
			end)
		end },
}
return LIST
