--!strict
-- Сценки сбоев, вторая половина. Кто и когда их запускает — Glitch.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Puppet = require("../Puppet") :: any
local State = require("../State")

type D = Duel.Duel
type A = Actor.Actor
export type Row = { dress: any?, start: ((d: D, who: number, a: A) -> { Acts.Act? }?)?, stop: ((d: D, a: A) -> ())? }

local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, at, say = CFrame.new, CFrame.Angles, Extras.at, Extras.say
local tr = State.tr
local function hex(s: string): Color3
	return Color3.fromHex(s)
end
-- повторять fn каждые sec секунд
local function every(d: D, sec: number, fn: (n: number) -> ()): Acts.Act
	return Acts.add(d, math.huge, function()
		local left, n = 0.1, 0
		return function(_: number, _: number, dt: number)
			left -= dt
			if left <= 0 then
				left, n = sec, n + 1
				fn(n)
			end
		end
	end)
end
local function hop(a: A, up: number)
	if not a.path and a.busy <= 0 then
		Actor.go(a, a.x, a.z, 0.24, up)
	end
end

local ROWS: { [string]: Row } = {
	turbo = { start = function(d, who, a)
		Duel.sound(d, "charge", 1.4)
		a.spin = { t = 0, dur = 0.5, turns = 2 }
		a.tilt = 0.42 -- рвётся вперёд
		return { Acts.add(d, math.huge, function(x) -- за спиной два сопла, пламя длиной с бойца
			local pods, fire = {}, {}
			for i = 1, 2 do
				pods[i] = x.bit("cyl", V(1.3, 0.62, 0.62) * d.u, hex("#e4492b"), M.Metal)
				fire[i] = { x.bit("wedge", V(1, 1, 1), hex("#ff8a2b"), M.Neon), x.bit("wedge", V(1, 1, 1), hex("#fff0a8"), M.Neon) }
			end
			return function(t: number)
				local k = math.min(1, t / 0.25)
				for i, pod in pods do
					local side = i * 2 - 3
					local base = at(d, who, -a.r * 0.75, a.h * 0.55 + side * 0.36, side * 0.3) * turn(0, 0, -a.side * 0.16)
					Acts.move(pod, base)
					for n, b in fire[i] do
						local long = (2.3 - n * 0.7 + math.sin(t * 40 + i * 2 + n) * 0.35) * k * d.u
						Acts.size(b, V(0.42 * d.u, 0.6 * d.u / n, long + 0.02))
						Acts.move(b, base * cf(a.side * (0.6 * d.u + long / 2), 0, (n - 1) * 0.1 * d.u) * turn(0, -a.side * math.pi / 2, 0))
					end
				end
			end
		end), every(d, 0.16, function()
			local p = at(d, who, -1, 0.15, 0).Position
			Fx.throw(Fx.chip("ball", M.Neon, V(0.3, 0.3, 0.3), { grav = -2, up = 1, speed = 5, life = 0.35 }), p, d.cf:VectorToWorldSpace(V(a.side, 0.1, 0)), 2, hex("#ff8a2b"), d.u)
		end) }
	end, stop = function(_, a)
		a.tilt = 0
	end },
	ducks = { start = function(d, who, a)
		say(d, who, tr("Кря"))
		return { Acts.add(d, math.huge, function(x) -- утята идут следом
			local list, trace = {}, {} :: { any }
			for i = 1, 5 do
				list[i] = x.thing("duck", 0.75)
			end
			local quack = 0
			return function(t: number, _: number, dt: number)
				table.insert(trace, 1, { a.x + a.side * 0.9, a.z })
				if #trace > 90 then
					table.remove(trace)
				end
				for i, b in list do
					local p = trace[math.min(#trace, i * 9)]
					local x2, z2 = p[1] + a.side * i * 0.62, p[2] + math.sin(i * 2) * 0.35
					Acts.put(b, d.cf * cf(V(x2, math.abs(math.sin(t * 9 + i)) * 0.18, z2) * d.u) * turn(0, -a.side * 1.2, math.sin(t * 9 + i) * 0.15), math.min(1, t * 4 / i))
				end
				quack -= dt
				if quack <= 0 then
					quack = 0.7
					Duel.sound(d, "duck", 0.9 + math.random() * 0.4, 0.5)
				end
			end
		end) }
	end },
	minusminus = { start = function(d, who, a)
		return { Acts.add(d, math.huge, function(x) -- два красных минуса сталкиваются в зелёный плюс и держатся за спиной
			local red, green = hex("#ff4a3d"), hex("#62e07a")
			local p, q = x.bit("box", V(2.6, 0.75, 0.4) * d.u, red, M.Neon), x.bit("box", V(2.6, 0.75, 0.42) * d.u, red, M.Neon)
			local rang = false
			return function(t: number)
				local k = math.clamp((t - 0.35) / 0.4, 0, 1)
				k *= k
				local base = at(d, who, -0.2, a.h * 0.5 + 1.1 + math.sin(t * 2.6) * 0.12, -1.1)
				Acts.move(p, base * cf(-2.6 * (1 - k) * d.u, 0.9 * (1 - k) * d.u, 0))
				Acts.move(q, base * cf(2.6 * (1 - k) * d.u, -0.5 * (1 - k) * d.u, 0) * turn(0, 0, k * math.pi / 2))
				if k >= 1 and not rang then
					rang = true
					Acts.paint(p, green, M.Neon)
					Acts.paint(q, green, M.Neon)
					Duel.sound(d, "chime", 1.5)
					Duel.punch(d, V(0, 0.5, 0), 0.4)
					Puppet.flash(a.P, green)
					Fx.star(base.Position, green, 3 * d.u, 11)
				end
			end
		end) }
	end },
	copies = { start = function(d, who, a)
		Duel.sound(d, "pop", 1.5)
		return { Extras.friend(d, who, a.own, 0.72, 1.2, 0.9), Extras.friend(d, who, a.own, 0.6, 1.5, -1.2) }
	end },
	memory = { start = function(d, who, a)
		Fx.tint(0.02, 0.05, -0.6, hex("#ffe2b0"), 5)
		Duel.cue(d, 1.5, function()
			Fx.tint(0, 0, 0)
		end)
		Duel.sound(d, "rewind", 1.2, 0.6)
		return { Acts.add(d, math.huge, function(x)
			local s = { x.thing("star", 0.55), x.thing("star", 0.55), x.thing("star", 0.55) }
			return function(t: number)
				for i, b in s do
					local q = t * 1.8 + i * 2.09
					Acts.put(b, at(d, who, math.cos(q) * 1.1, a.h + 0.5, math.sin(q) * 1.1), math.min(1, t * 3))
				end
			end
		end) }
	end },

	notexture = { dress = { colors = { "#ff00dc", "#23262b", "#ff00dc" }, mat = nil, skin = "#ff00dc" }, start = function(d, _, a)
		if a.i == 2 then
			return nil
		end
		Duel.sound(d, "static")
		return { Acts.add(d, math.huge, function(x) -- шахматка на полу и пустые кубы
			local tiles, cubes = {}, {}
			for i = 0, 17 do
				tiles[i + 1] = x.bit("box", V(1.6, 0.06, 1.2) * d.u, hex(if (i % 6 + i // 6) % 2 == 0 then "#ff00dc" else "#23262b"))
			end
			for i = 1, 3 do
				cubes[i] = x.thing("broken", 0.7)
			end
			return function(t: number)
				for i, b in tiles do
					local n = i - 1
					Acts.move(b, d.cf * cf(V((n % 6 - 2.5) * 1.6, if t * 12 > n then 0.04 else -3, (n // 6 - 1) * 1.2) * d.u))
				end
				for i, c in cubes do
					Acts.put(c, d.cf * cf(V((i - 2) * 3.4, 3.7 + math.sin(t * 2 + i) * 0.3, -d.cam * 1.4) * d.u) * turn(t + i, t * 0.7, 0), math.min(1, t * 3))
				end
			end
		end) }
	end },
	upside = { start = function(d, _, a)
		a.over = math.pi
		Duel.sound(d, "slide", 0.7, 0.6)
		return { every(d, 0.6, function()
			a.over = math.pi + math.random() * 0.24 - 0.12
		end) }
	end, stop = function(d, a)
		a.over = 0
		Duel.sound(d, "thud")
	end },
	rewind = { start = function(d, _, a)
		a.spin = { t = 0, dur = 1.3, turns = -3 }
		Actor.go(a, a.side * 4.6, 0, 1.2, 0, 0)
		if a.i == 2 then
			return nil
		end
		Duel.sound(d, "rewind")
		Fx.tint(0.03, 0.1, -0.8, hex("#cfe0ff"), 12)
		Duel.cue(d, 1.4, function()
			Fx.tint(0, 0, 0)
		end)
		return { Acts.add(d, 1.7, function(x)
			local face, h, m = x.thing("clock", 2.6), x.thing("hand", 2.4), x.thing("hand", 1.6)
			return function(t: number)
				local base = Extras.middle(d, 4, -1.2)
				local k = Acts.env(t, 1.7, 0.2)
				Acts.put(face, base, k)
				Acts.put(h, base * cf(0, 0, 0.42 * d.u) * turn(0, 0, t * 14), k)
				Acts.put(m, base * cf(0, 0, 0.44 * d.u) * turn(0, 0, t * 3), k)
			end
		end) }
	end },
	zerog = { start = function(d, _, a)
		a.float = 1
		if a.i == 2 then
			return nil
		end
		Duel.sound(d, "wind", 0.6, 0.5)
		return { Acts.add(d, math.huge, function(x) -- вещи всплывают
			local list = { x.thing("duck", 0.7), x.thing("toast", 0.8), x.thing("book", 0.7), x.thing("pillow", 0.6), x.thing("clock", 0.5) }
			return function(t: number)
				for i, b in list do
					Acts.put(b, d.cf * cf(V((i - 3) * 2.4, 1 + ((t * 0.35 + i * 0.37) % 1) * 4, -d.cam * (0.8 + i % 2)) * d.u) * turn(t * 0.8 + i, t * 0.5, i), math.min(1, t * 2))
				end
			end
		end) }
	end, stop = function(d, a)
		a.float = 0
		Duel.sound(d, "thud", 0.9)
	end },
	loading = { start = function(d, _, a)
		if a.i == 2 then
			return nil
		end
		Duel.sound(d, "tick")
		return { Acts.add(d, math.huge, function(x) -- полоса доползает почти до конца и встаёт
			local back, bar = x.bit("box", V(6, 0.7, 0.2) * d.u, hex("#23262b")), x.bit("box", V(1, 1, 1), hex("#8fe06a"), M.Neon)
			return function(t: number)
				local k = if t < 1.2 then t / 1.2 * 0.95 else 0.99 + math.sin(t * 20) * 0.002
				local base = Extras.middle(d, 5, -1.2)
				Acts.move(back, base)
				local w = 5.8 * k * d.u
				Acts.size(bar, V(w, 0.5 * d.u, 0.22 * d.u))
				Acts.move(bar, base * cf(-2.9 * d.u + w / 2, 0, 0.03 * d.u))
			end
		end) }
	end },
	ad = { start = function(d, _, a)
		if a.i == 2 then
			return nil
		end
		Duel.sound(d, "chime", 0.8)
		say(d, 1, tr("Тостер мечты! Звоните сейчас!"), 2.6)
		return { Acts.add(d, math.huge, function(x) -- рекламный экран с крутящимся товаром
			local s, t1, t2, horn = x.thing("screen", 0.8, hex("#ffd23c")), x.thing("toast", 1.7), x.thing("star", 1), x.thing("megaphone", 1.1)
			return function(t: number)
				local base = Extras.middle(d, 3.7, -1.7)
				local k = math.min(1, t * 4)
				Acts.put(s, base, k)
				Acts.put(t1, base * cf(0, 0, 0.7 * d.u) * turn(0, t * 3, 0), k)
				Acts.put(t2, base * cf(1.5 * d.u, 0.7 * d.u, 0.4 * d.u) * turn(0, 0, t * 2), k)
				Acts.put(horn, base * cf(-1.6 * d.u, -0.5 * d.u, 0.8 * d.u) * turn(0, 0.5 + math.sin(t * 9) * 0.1, 0), k)
			end
		end) }
	end },
	lava = { start = function(d, _, a)
		if a.i == 2 then
			return { every(d, 0.75, function()
				hop(a, 0.5)
			end) }
		end
		Duel.sound(d, "hit_lava")
		return { every(d, 0.8, function()
			hop(a, 0.5)
		end), Acts.add(d, math.huge, function(x) -- пол краснеет, торчат островки, лопаются пузыри
			local pool = x.bit("cyl", V(0.12 * d.u, 1, 1), hex("#ff5a1f"), M.Neon)
			local rocks = {}
			for i = 1, 7 do
				rocks[i] = x.bit("cyl", V(0.2 * d.u, (1 + i % 3 * 0.4) * d.u, (1 + i % 3 * 0.4) * d.u), hex("#3a2622"), M.Slate)
			end
			local next = 0.4
			return function(t: number)
				local w = 11 * d.u * math.min(1, t / 0.6)
				Acts.size(pool, V(0.12 * d.u, w, math.min(w, 5.2 * d.u)))
				Acts.move(pool, d.cf * turn(0, 0, math.pi / 2))
				for i, b in rocks do
					local s = math.sin(i * 2.4)
					Acts.move(b, d.cf * cf(V((i - 4) * 1.5, 0.04 + math.sin(t * 2 + i) * 0.03, s * 1.4) * d.u) * turn(0, 0, math.pi / 2))
				end
				if t > next then
					next = t + 0.35
					local p = d.cf * cf(V(math.random() * 9 - 4.5, 0.15, math.random() * 3 - 1.5) * d.u)
					Fx.throw(Fx.chip("ball", M.Neon, V(0.22, 0.22, 0.22), { grav = 14, up = 7, speed = 1.5, splat = true }), p.Position, V(0, 1, 0), 3, hex("#ff8a2b"), d.u)
				end
			end
		end) }
	end },
	trade = { start = function(d, who, a)
		local foe = d.hud[3 - who].el
		local mine = Fx.color(foe)
		if a.i == 1 then
			Duel.sound(d, "swing", 0.8)
			Acts.add(d, 1.1, function(x) -- два больших шара меняются местами по дуге
				local list = {}
				for i = 1, 2 do
					for n = 1, 4 do
						list[#list + 1] = { b = x.bit("ball", V(1, 1, 1) * (1.7 - n * 0.3) * d.u, Fx.color(d.hud[i].el), M.Neon), i = i, n = n }
					end
				end
				return function(t: number)
					for _, c in list do
						local k = math.clamp((t - 0.15 - (c.n - 1) * 0.05) / 0.7, 0, 1)
						k = k * k * (3 - 2 * k)
						local A, B = Duel.body(d, c.i, 0.7), Duel.body(d, 3 - c.i, 0.7)
						Acts.move(c.b, cf(A:Lerp(B, k) + V(0, math.sin(k * math.pi) * (if c.i == 1 then 2.8 else 1.2) * d.u, 0)))
					end
				end
			end)
		end
		Duel.cue(d, 0.95, function() -- шар дошёл: боец красится в чужую стихию
			if a.gone then
				return
			end
			local own = "#" .. mine:ToHex()
			a.skin.trade = nil
			Actor.dress(a, d, "trade", { colors = { own, a.own.colors[2], a.own.colors[3] }, skin = if a.own.skin then own else nil })
			Puppet.flash(a.P, mine)
			Fx.star(Duel.body(d, who, 0.5), mine, 2.6 * d.u, 10)
			Fx.element(foe, Duel.body(d, who, 0.5), V(0, 1, 0), 1.4, d.u)
			Duel.sound(d, foe, nil, 0.7)
		end)
		return { Acts.add(d, math.huge, function(x) -- под ногами круг новой стихии
			local ring = x.bit("ring", V(1, 1, 1), mine, M.Neon)
			return function(t: number)
				local w = 3.6 * d.u * math.clamp((t - 0.95) / 0.2, 0, 1) + 0.05
				Acts.size(ring, V(w, w, 0.25 * d.u))
				Acts.move(ring, at(d, who, 0, 0.08 - a.y, 0) * turn(math.pi / 2, 0, t))
			end
		end) }
	end, stop = function(d, a)
		Actor.dress(a, d, "trade", nil)
	end },
	physics = { start = function(d, _, a)
		local own = every(d, 0.45, function(n)
			a.over = math.sin(n * 2.3 + a.i) * 0.45
			hop(a, 0.5 + math.random() * 0.7)
			Puppet.squash(a.P, 0.8)
		end)
		if a.i == 2 then
			return { own }
		end
		Duel.sound(d, "boot")
		return { own, Acts.add(d, math.huge, function(x) -- огромный мяч скачет по рингу
			local ball, dot = x.bit("ball", V(1.5, 1.5, 1.5) * d.u, hex("#e4492b")), x.bit("cyl", V(1.53, 0.75, 0.75) * d.u, WHITE)
			return function(t: number)
				local c = d.cf * cf(V(math.sin(t * 0.9) * 4.6, 0.75 + math.abs(math.sin(t * 3.4)) * 2.6, -d.cam * 1.5) * d.u) * turn(t * 4, t * 2, 0)
				Acts.move(ball, c)
				Acts.move(dot, c)
			end
		end) }
	end, stop = function(_, a)
		a.over = 0
	end },
	crowd = { start = function(d, _, a)
		if a.i == 2 then
			return nil
		end
		local call = tr(({ hit = "Бей!", guard = "Закройся!", dodge = "Обойди!" })[d.F.call or "hit"])
		return { every(d, 0.62, function(n)
			local p = d.cf * cf(V((n % 4 - 1.5) * 3.2, 0.6, -d.cam * 2.6) * d.u)
			Extras.fling(d, call, p.Position, function()
				return p.Position + V(0, 5 * d.u, 0)
			end, 0.6, 0.7, hex("#ffd23c"))
			Duel.sound(d, "clap", 1, 0.6)
		end), Extras.over(d, 1, "megaphone", { y = 1.1, bob = 0.2 }) }
	end },
}
return ROWS
