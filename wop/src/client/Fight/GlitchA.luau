--!strict
-- Сценки сбоев, первая половина. Кто и когда их запускает — Glitch.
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
		return { Acts.add(d, math.huge, function(x) -- из спины огромная рука в жёлтой перчатке, в ней кувалда
			local yellow = hex("#ffc52e")
			local arm, cuff, palm = x.bit("cyl", V(1, 1, 1), hex(a.f.colors[1])), x.bit("cyl", V(0.4, 1, 1) * d.u, WHITE), x.bit("ball", V(1.35, 1.35, 1.35) * d.u, yellow)
			local fingers = {}
			for i = 1, 3 do
				fingers[i] = x.bit("ball", V(0.62, 0.62, 0.62) * d.u, yellow)
			end
			local pole, head = x.bit("cyl", V(2.4, 0.24, 0.24) * d.u, hex("#9a6238"), M.Wood), x.bit("box", V(1.9, 1.05, 1.05) * d.u, hex("#5c6670"), M.Metal)
			return function(t: number)
				local k = math.min(1, t / 0.3)
				d.fx["high" .. who] = d.t + 0.2
				local swing = math.sin(t * 4) * 0.4
				local base = at(d, who, -0.3, a.h * 0.6, -0.3).Position
				local wrist = at(d, who, (-1.5 + swing * 0.5) * k, a.h * 0.6 + (a.h * 0.2 + 0.4) * k, -0.2) * turn(0, 0, -a.side * (0.35 + swing) * -1)
				local hand = wrist.Position
				Acts.size(arm, V((hand - base).Magnitude + 0.02, 0.5 * d.u, 0.5 * d.u))
				Acts.move(arm, CFrame.lookAt((base + hand) / 2, hand + V(0, 0.01, 0)) * turn(0, math.pi / 2, 0))
				Acts.move(cuff, wrist * cf(0, -0.5 * d.u, 0) * turn(0, 0, math.pi / 2))
				Acts.move(palm, wrist)
				for i, b in fingers do
					Acts.move(b, wrist * cf((i - 2) * 0.42 * d.u, 0.2 * d.u, 0.55 * d.u))
				end
				Acts.move(pole, wrist * cf(0, 0.6 * d.u, 0.2 * d.u) * turn(0, 0, math.pi / 2))
				Acts.move(head, wrist * cf(0, 1.7 * d.u, 0.2 * d.u))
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
	thirdeye = { dress = { eyes = 3 }, start = function(d, who, a)
		Duel.sound(d, "light", 0.8)
		return { Acts.add(d, math.huge, function(x) -- над головой открывается огромный глаз и светит на врага
			local ball, iris, dot = x.bit("ball", V(1, 1, 1), WHITE), x.bit("cyl", V(1, 1, 1), hex("#b04bff"), M.Neon), x.bit("cyl", V(1, 1, 1), hex("#1c0f2b"))
			local beam = x.bit("cyl", V(1, 1, 1), hex("#c58bff"), M.Neon, 0.72)
			return function(t: number)
				local k = math.clamp((t - 0.15) / 0.25, 0, 1)
				d.fx["high" .. who] = d.t + 0.2
				local w = 1.7 * d.u * (0.1 + 0.9 * k)
				local open = if t % 2.6 > 2.45 then 0.12 else k -- моргает
				local mid = at(d, who, 0.1, a.h + 1.15 + math.sin(t * 2.4) * 0.12, 0.2)
				local foe = Duel.body(d, 3 - who, 0.5)
				-- смотрит на врага, но зрачок виден и зрителю
				local look = CFrame.lookAt(mid.Position, foe:Lerp((mid * cf(0, 0, 6 * d.u)).Position, 0.45))
				Acts.size(ball, V(w, w, w))
				Acts.move(ball, mid)
				Acts.size(iris, V(0.12 * d.u, w * 0.62 * open + 0.02, w * 0.62))
				Acts.move(iris, look * cf(0, 0, -w * 0.46) * turn(0, math.pi / 2, 0))
				Acts.size(dot, V(0.16 * d.u, w * 0.3 * open + 0.02, w * 0.3))
				Acts.move(dot, look * cf(0, 0, -w * 0.48) * turn(0, math.pi / 2, 0))
				local far = (foe - mid.Position).Magnitude
				Acts.size(beam, V(far * k + 0.05, 0.5 * d.u, 0.5 * d.u))
				Acts.move(beam, CFrame.lookAt(mid.Position:Lerp(foe, 0.5 * k), foe) * turn(0, math.pi / 2, 0))
			end
		end) }
	end },
}
return ROWS
