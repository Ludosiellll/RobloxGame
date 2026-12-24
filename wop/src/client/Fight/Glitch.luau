--!strict
-- 36 сбоев: у каждого своя сценка. Начинается, как только сбой объявлен, чтобы было видно, что чинить; живёт до «Исправь!» или до конца четвёртой стычки.
-- По ключу data/Glitches: dress — как меняется вид (поля Rig), start — что происходит. Сценка возвращает свои Acts, их останавливает stop.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Glitches = require("@game/ReplicatedStorage/Shared/data/Glitches")
local Puppet = require("../Puppet") :: any
local State = require("../State")

type D = Duel.Duel
type A = Actor.Actor
type Row = { dress: any?, start: ((d: D, who: number, a: A) -> { Acts.Act? }?)?, stop: ((d: D, a: A) -> ())? }

local Glitch = {}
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
	toaster = { dress = { headless = "toaster" }, start = function(d, who, a)
		Duel.sound(d, "pop")
		return { every(d, 1.4, function(n)
			Puppet.squash(a.P, 0.5)
			Duel.sound(d, "pop", 1.2, 0.5)
			Acts.add(d, 0.9, function(x) -- тост вылетает из головы
				local t = x.thing("toast", 0.9)
				return function(time: number)
					Acts.put(t, at(d, who, 0.6 * time * (n % 2 * 2 - 1), a.h + 3.4 * time - 5 * time * time, 0) * turn(0, 0, time * 9))
				end
			end)
		end) }
	end },
	baguette = { dress = { kit = { "baguette" } }, start = function(d, who)
		say(d, who, tr("Хрусь!"))
		Duel.sound(d, "hit_wood", 1.5)
		Fx.throw(Fx.chip("box", M.SmoothPlastic, V(0.12, 0.12, 0.12), { grav = 22 }), Actor.at(d.A[who], "hand").Position, V(0, 1, 0), 12, hex("#e0a45a"), d.u)
		return nil
	end },
	hug = { start = function(d, who, a)
		local foe = d.A[3 - who]
		Actor.go(a, foe.x + a.side * (a.r + foe.r) * 0.8, foe.z, 0.5)
		a.busy, foe.busy = 1.8, 1.8
		Duel.cue(d, 0.45, function()
			Actor.play(a, "hug", { fade = 0.1 })
			Puppet.mood(a.P, "happy")
			Puppet.mood(foe.P, "scared")
			Puppet.squash(foe.P, 0.8)
			Duel.sound(d, "boot", 1.3)
		end)
		return { every(d, 0.4, function()
			Fx.throw(Fx.chip("ball", M.SmoothPlastic, V(0.26, 0.26, 0.26), { grav = -4, up = 3, speed = 2.5, life = 1.1 }), Duel.body(d, who, 0.8), V(0, 1, 0), 2, hex("#ff6f9f"), d.u)
		end) }
	end },
	turncoat = { start = function(d, who, a)
		say(d, who, tr("За кого я?"))
		Actor.play(a, "taunt")
		return { Extras.over(d, who, "gps", { y = 0.8, roll = 5, k = 0.9 }), every(d, 1.1, function(n)
			a.turned = { z = 0, till = 0.55, back = n % 2 == 1 }
		end) }
	end },
	borscht = { start = function(d, who)
		say(d, who, tr("Возьмите 500 г свёклы…"))
		Duel.sound(d, "hit_food")
		return { Extras.rain(d, who, "beet", 7, 0.9, 6), Extras.over(d, who, "pot", { floor = true, dx = 1.2, dz = 0.6, k = 0.9 }), every(d, 0.5, function()
			Fx.puff(at(d, who, 1.2, 1.1, 0.6).Position, 1, WHITE, d.u, 0.6, 0.4)
		end) }
	end },
	reroute = { start = function(d, who, a)
		say(d, who, tr("Развернитесь, если возможно"))
		Duel.sound(d, "chime", 1.4)
		a.spin = { t = 0, dur = 0.6, turns = 1 }
		return { Extras.over(d, who, "gps", { y = 0.8, bob = 0.12 }), every(d, 0.7, function()
			a.turned = { z = 0, till = 0.7, back = true }
		end) }
	end, stop = function(_, a)
		a.turned = nil
	end },
	refuse = { start = function(d, who, a)
		say(d, who, tr("Я не могу помочь с этим запросом"), 2.4)
		Actor.play(a, "guard")
		Duel.sound(d, "off")
		return { Extras.over(d, who, "sign", { floor = true, dx = 1, dz = 0.8, k = 0.9 }) }
	end },
	afteryou = { start = function(d, who, a)
		say(d, who, tr("После вас"))
		Actor.play(a, "taunt")
		Duel.sound(d, "door")
		return { Acts.add(d, math.huge, function(x) -- придерживает дверь врагу
			local frame, leaf = x.thing("door", 0.95), x.thing("leaf", 0.95)
			return function(t: number)
				local base = at(d, who, 1.9, 0, -0.5) * turn(0, 1.1 * a.side, 0)
				local k = math.min(1, t / 0.2)
				Acts.put(frame, base, k)
				Acts.put(leaf, base * cf(-1 * d.u, 0, 0) * turn(0, -math.min(1.7, math.max(0, t - 0.25) * 5), 0), k)
			end
		end) }
	end },
	legs = { dress = { limp = true }, start = function(d, _, a)
		return { every(d, 0.55, function(n)
			a.over = (n % 2 * 2 - 1) * 0.14
			Duel.sound(d, "step", 0.8 + n % 2 * 0.5, 0.5)
		end) }
	end, stop = function(_, a)
		a.over = 0
	end },
	lag = { start = function(d, who, a)
		say(d, who, "…")
		local x, z = a.x, a.z
		return { Extras.over(d, who, "clock", { y = 1, roll = -2, k = 0.6 }), every(d, 0.38, function(n) -- рывком туда и обратно
			if a.path or a.busy > 0 then
				return
			end
			if n % 2 == 1 then
				x, z = a.x, a.z
				a.x += a.side * 0.7
			else
				a.x, a.z = x, z
			end
			Duel.sound(d, "static", 1.4, 0.25)
			Fx.throw(Fx.chip("box", M.Neon, V(0.16, 0.16, 0.16), { spread = 0, grav = 0, speed = 4, life = 0.35, spin = 0 }), Duel.body(d, who, 0.5), Vector3.zero, 4, hex(a.f.colors[1]), d.u)
		end) }
	end },
	hiccup = { start = function(d, who, a)
		return { every(d, 0.85, function(n)
			hop(a, 0.6)
			Puppet.squash(a.P, 0.9)
			Duel.sound(d, "hiccup", 0.9 + n % 3 * 0.12, 0.8)
			Acts.add(d, 0.8, function(x)
				local b = x.thing("bubble", 0.8)
				return function(t: number)
					Acts.put(b, at(d, who, 0.6 + t * 0.6, a.h * 0.85 + t * 1.6, 0.2), 0.6 + t)
				end
			end)
			if n % 3 == 1 then
				say(d, who, tr("Ик!"), 0.6)
			end
		end) }
	end },
	zip = { dress = { scale = 0.5 }, start = function(d, who)
		Duel.sound(d, "slide", 1.6)
		say(d, who, `{(d.words[who][1] or "?")}.zip`)
		return { Acts.add(d, 0.7, function(x) -- две плиты схлопнулись
			local a, b = x.bit("box", V(0.3, 3.4, 2) * d.u, hex("#5c6670"), M.Metal), x.bit("box", V(0.3, 3.4, 2) * d.u, hex("#5c6670"), M.Metal)
			local z = x.thing("zipper", 0.9)
			return function(t: number)
				local gap = if t < 0.16 then 2.6 * (1 - t / 0.16) + 0.5 else 0.5 + (t - 0.16) * 5
				Acts.move(a, at(d, who, -gap, 1.7, 0))
				Acts.move(b, at(d, who, gap, 1.7, 0))
				Acts.put(z, at(d, who, 0, 1.7, 1.1))
			end
		end) }
	end },
	thinking = { start = function(d, who, a)
		say(d, who, tr("Думаю…"), 2.4)
		Puppet.mood(a.P, "sleepy")
		return { Acts.add(d, math.huge, function(x) -- точки ожидания бегут по кругу
			local dots = {}
			for i = 1, 8 do
				dots[i] = x.bit("ball", V(1, 1, 1), WHITE, M.Neon)
			end
			return function(t: number)
				local on = math.floor(t * 10) % 8
				for i, b in dots do
					local q = ((i - on) % 8) / 8
					local w = (0.12 + q * 0.2) * d.u
					Acts.size(b, V(w, w, w))
					Acts.move(b, at(d, who, 0, a.h + 1, 0) * turn(0, 0, -i / 8 * 6.28) * cf(0, 0.6 * d.u, 0))
				end
			end
		end) }
	end },
	ateprompt = { start = function(d, who, a)
		local n = 0
		for i, w in d.words[who] do
			if i <= 4 then
				n = i
				Duel.cue(d, 0.15 + i * 0.22, function()
					local side = (i % 2 * 2 - 1)
					Extras.fling(d, w, at(d, who, side * 2.2, 3.4, 0.6).Position, function()
						return Actor.at(a, "face").Position
					end, 0.3, 0.6, State.color((if who == 1 then d.m.a else d.m.b).ai), function()
						Puppet.squash(a.P, 0.6)
						Duel.sound(d, "bite", 1.2, 0.7)
					end)
				end)
			end
		end
		Duel.cue(d, 0.6 + n * 0.22, function()
			say(d, who, tr("Вкусно"))
			Duel.sound(d, "burp")
			Puppet.mood(a.P, "happy")
		end)
		return nil
	end },

	thirdhand = { start = function(d, who, a)
		Duel.sound(d, "pop")
		return { Acts.add(d, math.huge, function(x) -- из спины рука с молотом
			local arm, fist = x.bit("cyl", V(1, 1, 1), hex(a.f.colors[1])), x.bit("ball", V(0.5, 0.5, 0.5) * d.u, hex(a.f.colors[1]))
			local pole, head = x.bit("cyl", V(1.5, 0.16, 0.16) * d.u, hex("#9a6238"), M.Wood), x.bit("box", V(0.9, 0.55, 0.55) * d.u, hex("#5c6670"), M.Metal)
			return function(t: number)
				local base = at(d, who, -0.2, a.h * 0.7, -0.3).Position
				local swing = math.sin(t * 5) * 0.35
				local hand = at(d, who, -0.7 + swing, a.h + 0.75, -0.2).Position
				local long = (hand - base).Magnitude
				Acts.size(arm, V(long, 0.24 * d.u, 0.24 * d.u))
				Acts.move(arm, CFrame.lookAt((base + hand) / 2, hand) * turn(0, math.pi / 2, 0))
				Acts.move(fist, cf(hand))
				local h = at(d, who, -0.7 + swing, a.h + 0.75, -0.2) * turn(0, 0, swing * a.side)
				Acts.move(pole, h * cf(0, 0.45 * d.u, 0) * turn(0, 0, math.pi / 2))
				Acts.move(head, h * cf(0, 1.2 * d.u, 0))
			end
		end) }
	end },
	double = { start = function(d, who, a)
		Duel.sound(d, "pop", 1.3)
		return { Extras.friend(d, who, a.own, 0.92, 1.1, -1.1) }
	end },
	giant = { dress = { scale = 1.6 }, start = function(d, who, a)
		Duel.sound(d, "boom", 0.8)
		Fx.ring(at(d, who, 0, 0.1, 0).Position, hex("#efe6d6"), 3 * d.u)
		Duel.punch(d, V(0, -1, 0), 1)
		return { every(d, 0.9, function()
			if a.speed > 0.6 then
				Duel.punch(d, V(0, -0.5, 0), 0.25)
				Duel.sound(d, "step", 0.5, 0.8)
			end
		end) }
	end },
	ghosting = { start = function(d, who, a)
		Duel.sound(d, "glitch", 1.4)
		return { Acts.add(d, 1.7, function(x) -- проходит сквозь кирпичную стену
			local wall = {}
			for i = 0, 11 do
				wall[i + 1] = x.bit("box", V(0.5, 0.66, 1.3) * d.u, hex(if i % 2 == 0 then "#b5533c" else "#c4664c"))
			end
			return function(t: number)
				local k = Acts.env(t, 1.7, 0.18)
				for i, b in wall do
					local row, col = (i - 1) // 3, (i - 1) % 3
					Acts.move(b, d.cf * cf(V(a.side * 1.7, (0.36 + row * 0.7) * k - (1 - k) * 2, (col - 1) * 1.36 + (row % 2) * 0.3) * d.u))
				end
				if t > 0.3 and t < 0.36 and not a.path then
					Actor.go(a, a.side * 0.7, 0, 0.7)
				end
			end
		end), every(d, 0.5, function()
			Puppet.flash(a.P, hex("#bfe9ff"))
		end) }
	end },
	bossmode = { dress = { eyes = "red", kit = { "crown" } }, start = function(d, who, a)
		Puppet.mood(a.P, "angry")
		Actor.play(a, "taunt")
		Duel.sound(d, "roar", 0.6)
		Duel.sound(d, "gong", 0.8, 0.6)
		return { every(d, 0.3, function()
			Fx.puff(at(d, who, 0, 0.2, 0).Position, 2, hex("#8f1c1c"), d.u, 0.8, 0.9)
		end) }
	end },
	goldskin = { dress = { mat = "gold" }, start = function(d, who)
		Duel.sound(d, "hit_gold")
		return { every(d, 0.7, function()
			Fx.star(Duel.body(d, who, 0.3 + math.random() * 0.6), hex("#fff0b0"), 0.6 * d.u, 4)
		end) }
	end },
	thirdeye = { dress = { eyes = 3 }, start = function(d, who)
		Fx.star(Duel.body(d, who, 0.95), hex("#c58bff"), 2 * d.u, 9)
		Duel.sound(d, "light", 0.8)
		say(d, who, tr("Я вижу всё"))
		return nil
	end },
	turbo = { start = function(d, who, a)
		Duel.sound(d, "charge", 1.4)
		a.spin = { t = 0, dur = 0.5, turns = 2 }
		return { every(d, 0.09, function()
			local p = at(d, who, -0.4, 0.15, 0).Position
			Fx.throw(Fx.chip("ball", M.Neon, V(0.24, 0.24, 0.24), { grav = -2, up = 1, speed = 4, life = 0.3 }), p, d.cf:VectorToWorldSpace(V(a.side, 0.1, 0)), 1, hex("#ff8a2b"), d.u)
		end) }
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
		return { Acts.add(d, math.huge, function(x) -- два минуса складываются в плюс
			local p, q = x.bit("box", V(1.2, 0.3, 0.2) * d.u, hex("#8fe06a"), M.Neon), x.bit("box", V(1.2, 0.3, 0.2) * d.u, hex("#8fe06a"), M.Neon)
			local rang = false
			return function(t: number)
				local k = math.min(1, t / 0.5)
				local base = at(d, who, 0, a.h + 0.9 + math.sin(t * 3) * 0.1, 0)
				Acts.move(p, base * cf(-1.6 * (1 - k) * d.u, 0, 0))
				Acts.move(q, base * cf(1.6 * (1 - k) * d.u, 0, 0) * turn(0, 0, k * math.pi / 2))
				if k >= 1 and not rang then
					rang = true
					Duel.sound(d, "chime", 1.5)
					Fx.star(base.Position, hex("#8fe06a"), 1.6 * d.u, 8)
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
	trade = { start = function(d, _, a)
		if a.i == 2 then
			return nil
		end
		Duel.sound(d, "swing", 0.8)
		local e1, e2 = Fx.color(d.hud[1].el), Fx.color(d.hud[2].el)
		return { Acts.add(d, 1.4, function(x) -- два шара меняются местами
			local p, q = x.bit("ball", V(1, 1, 1) * 0.9 * d.u, e1, M.Neon), x.bit("ball", V(1, 1, 1) * 0.9 * d.u, e2, M.Neon)
			return function(t: number)
				local k = math.clamp((t - 0.3) / 0.8, 0, 1)
				k = k * k * (3 - 2 * k)
				local A, B = Duel.body(d, 1, 1.25), Duel.body(d, 2, 1.25)
				local up = V(0, math.sin(k * math.pi) * 1.4 * d.u, 0)
				Acts.move(p, cf(A:Lerp(B, k) + up))
				Acts.move(q, cf(B:Lerp(A, k) - up * 0.5))
			end
		end) }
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

-- who 0 — общий сбой: сценку играют оба
function Glitch.start(d: D, key: string, who: number)
	local row, g = ROWS[key], Glitches.by[key]
	if not row or not g then
		return
	end
	for i, a in d.A do
		local slot = `g{key}{i}`
		if (who == 0 or who == i) and not d.fx[slot] and not a.gone then
			if row.dress then
				Fx.puff(Duel.body(d, i, 0.5), 9, Color3.fromHex("#fbf3e4"), d.u, 1.1, 1.2)
				Actor.dress(a, d, "g" .. key, row.dress)
			end
			if g.side ~= "good" and not a.path then
				Actor.play(a, "glitch", { fade = 0.05 })
			end
			d.fx[slot] = (if row.start and d.near then row.start(d, i, a) else nil) or {}
		end
	end
	Duel.sound(d, "glitch", if g.side == "good" then 1.3 else 0.9, 0.8)
	if g.side == "good" and who > 0 then
		Fx.star(Duel.body(d, who, 0.6), Color3.fromHex("#ffd23c"), 2.4 * d.u, 10)
		Puppet.mood(d.A[who].P, "happy")
	end
end
function Glitch.stop(d: D, key: string, who: number, fixed: boolean?)
	local row = ROWS[key]
	for i, a in d.A do
		local slot = `g{key}{i}`
		local acts = d.fx[slot]
		if (who == 0 or who == i) and acts then
			d.fx[slot] = nil
			for _, x in acts do
				Acts.stop(x)
			end
			if row.stop then
				row.stop(d, a)
			end
			if fixed then -- по голове гаечным ключом — и работает
				Extras.drop(d, "wrench", function()
					return Extras.at(d, i, 0, a.h + 0.8, 0)
				end, 0.16, 0.5, 0.8, function()
					Duel.sound(d, "hit_metal", 1.2)
					Puppet.squash(a.P, 1.1)
					Fx.star(Duel.body(d, i, 1.05), WHITE, 1.4 * d.u, 7)
				end)
			end
			if row.dress and not a.gone then
				Fx.puff(Duel.body(d, i, 0.5), 7, Color3.fromHex("#fbf3e4"), d.u)
				Actor.dress(a, d, "g" .. key, nil)
			end
		end
	end
end

Glitch.rows = ROWS
return Glitch
