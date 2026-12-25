--!strict
-- Концы боя, часть 3, магия и рой: памятник, превращение, мелочь, пузырь, дыра, вихрь, сувениры, воздушный шар.
local Acts = require("./Acts")
local Duel = require("./Duel")
local FinishKit = require("./FinishKit")
local Fx = require("../Fx")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local State = require("../State")

local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn = CFrame.new, CFrame.Angles
local spot, smoke, hold = FinishKit.spot, FinishKit.smoke, FinishKit.hold
local STONE: { [string]: { string } } = { ice = { "#bfe9ff", "#9fd4f2", "Ice" }, metal = { "#ffc52e", "#e0a31c", "Metal" }, light = { "#ffc52e", "#e0a31c", "Metal" } }
local TURN = { { "лягушка", "Ква!" }, { "курица", "Ко-ко!" }, { "капуста", "Хрум?" } } -- в кого превращают и что он на это говорит
Recipe.build(Recipe.new(TURN[1][1]))

local SCENES: { [string]: FinishKit.Scene } = {
	statue = { dur = 2.5, stay = true, text = "Памятник проигравшему", make = function(x, d, who, last) -- окаменел, снизу вырос постамент, сел голубь
		local a, u = d.A[who], d.u
		local look = STONE[last.el] or { "#9a9ea6", "#85898f", "Slate" }
		local q = FinishKit.pile(x, d, who, "win1", 0.35)
		for i, p in q.parts do
			p.Color, p.Material = Color3.fromHex(look[if i % 4 == 0 then 2 else 1]), (M :: any)[look[3]]
		end
		local w = a.r * 2 + 0.9
		local base = x.bit("box", V(w, 0.8, w) * u, Color3.fromHex("#6d7178"), M.Slate)
		local top = x.bit("box", V(w + 0.3, 0.2, w + 0.3) * u, Color3.fromHex("#8b9097"), M.Slate)
		local bird = x.thing("duck", 0.8)
		local sat = false
		Fx.star(q.mid.Position, WHITE, 2 * u, 8)
		smoke(d, q.mid.Position, 8, "#c9ccd1")
		Duel.sound(d, "crash", 1.5, 0.7)
		return function(t: number)
			local up = 0.9 * (1 - (1 - math.clamp((t - 0.4) / 0.45, 0, 1)) ^ 3)
			local shake = if t > 0.4 and t < 0.85 then math.sin(t * 70) * 0.04 * u else 0
			for i, p in q.parts do
				Pool.shift(p, q.mid * cf(shake, up * u, 0) * q.off[i])
			end
			Acts.move(base, spot(d, who, 0, up - 0.6, 0))
			Acts.move(top, spot(d, who, 0, up - 0.1, 0))
			local fly = math.clamp((t - 1) / 0.5, 0, 1)
			Acts.put(bird, spot(d, who, 4 * (1 - fly), a.h + up + 3 * (1 - fly) ^ 2, 0), if t < 1 then 0.02 else 1)
			if fly >= 1 and not sat then
				sat = true
				Duel.sound(d, "duck", 1, 0.9)
			end
			d.fx.focus = { q.mid.Position + V(0, u, 0) }
		end
	end },
	frog = { dur = 2.6, text = "Превращён", make = function(x, d, who) -- облако, а в нём уже совсем другой зверь; удивился и ускакал
		local a, u = d.A[who], d.u
		local row = TURN[(d.m.seed + d.F.clash) % #TURN + 1]
		local f = Recipe.build(Recipe.new(row[1]))
		local P = Puppet.new(f, u * 0.62, d.folder)
		local swapped, said, hop = false, false, 0
		Puppet.play(a.P, "stun", { hold = true, fade = 0.05 })
		Puppet.mood(P, "scared")
		FinishKit.away(P, 0.01)
		x.done = function()
			Puppet.destroy(P)
			Fx.say(a, nil)
		end
		return function(t: number, _: number, dt: number)
			if t < 0.4 then
				hold(d, who, spot(d, who, 0, a.h * 0.5, 0) * turn(0, t * t * 60, 0), 1 - t * 0.6, dt)
				return
			end
			if not swapped then
				swapped = true
				FinishKit.away(a.P, dt)
				local p = spot(d, who, 0, 1, 0).Position
				smoke(d, p, 14, "#d9b8ff")
				Fx.star(p, Color3.fromHex("#c58bff"), 2.4 * u, 10)
				Duel.sound(d, "pop", 0.7, 1)
				Duel.sound(d, "chime", 1.3, 0.8)
			end
			local go = math.clamp((t - 1.5) / 1.1, 0, 1)
			local bounce = math.abs(math.sin(math.max(0, t - 1.5) * 9)) * 0.9
			local c = spot(d, who, go * 5.5, bounce, 0.6) * turn(0, a.side * d.cam * (if go > 0 then 1.35 else 0.3 * math.sin(t * 5)), 0)
			Puppet.step(P, c, dt)
			if t > 0.7 and not said then
				said = true
				Fx.say(a, c.Position + V(0, 2.2 * u, 0), State.tr(row[2]), 1.2)
			end
			if go > 0 and math.floor((t - 1.5) * 9 / math.pi) > hop then
				hop += 1
				Duel.sound(d, "slide", 1.6, 0.4)
			end
			d.fx.focus = { c.Position + V(0, u, 0) }
		end
	end },
	tiny = { dur = 2.5, text = "Съёжился", make = function(_, d, who) -- стал с мышь и забегал у ног победителя
		local a, u = d.A[who], d.u
		Duel.sound(d, "slide", 1.9, 1)
		return function(t: number, _: number, dt: number)
			local s = math.clamp(t / 0.5, 0, 1)
			local k = 1 - 0.76 * (s + math.sin(s * math.pi * 4) * 0.12 * (1 - s))
			if t < 0.8 then
				hold(d, who, spot(d, who, 0, a.h * 0.5 * k, 0), k, dt)
				return
			end
			local w = (t - 0.8) * 5.2
			local foe = d.A[3 - who]
			local gap = math.abs(foe.x - a.x) + foe.r + 1
			local run = math.min(1, (t - 0.8) / 0.4)
			local p0 = spot(d, who, 0, a.h * 0.5 * k + math.abs(math.sin(t * 22)) * 0.12, 0)
			local ringAt = spot(d, who, -gap * 0.5 + math.cos(w) * gap * 0.5, a.h * 0.5 * k + math.abs(math.sin(t * 22)) * 0.12, math.sin(w) * 1.7 + 0.3)
			Puppet.move(a.P, 2)
			Puppet.mood(a.P, "scared")
			hold(d, who, cf(p0.Position:Lerp(ringAt.Position, run)) * p0.Rotation * turn(0, -w - math.pi / 2 * 0, 0), k, dt)
			Puppet.look(foe.P, d.fx.focus[1])
			if t % 0.16 < dt then
				smoke(d, d.fx.focus[1] - V(0, 0.3 * u, 0), 1, "#efe6d6")
			end
		end
	end },
	bubble = { dur = 2.5, text = "Улетел в пузыре", make = function(x, d, who) -- пузырь поднял, покачал и лопнул высоко
		local a, u, popped = d.A[who], d.u, false
		local size = (math.max(a.h, a.r * 2) + 0.9) * u
		local ball = x.bit("ball", V(1, 1, 1) * size, Color3.fromHex("#8fd8ff"), M.Glass, 0.62)
		local shine = x.bit("ball", V(0.18, 0.28, 0.08) * size, WHITE, M.Neon, 0.15)
		local wet = Fx.chip("ball", M.Glass, V(0.2, 0.2, 0.2), { grav = 24, up = 4, speed = 8, life = 0.8, trans = 0.2 })
		Puppet.play(a.P, "stun", { hold = true, speed = 0.6 })
		Puppet.mood(a.P, "scared")
		Duel.sound(d, "water", 1.3, 0.8)
		return function(t: number, _: number, dt: number)
			local grow = 1 - (1 - math.min(1, t / 0.3)) ^ 3
			local q = math.clamp((t - 0.35) / 1.55, 0, 1)
			local c = spot(d, who, 1.6 * q + math.sin(t * 3) * 0.25, a.h * 0.5 + 0.5 * grow + 4.6 * q * q, -1.5 * q) * turn(math.sin(t * 2.3) * 0.3, math.sin(t * 1.7) * 0.6, math.sin(t * 2.9) * 0.35)
			if t < 1.95 then
				hold(d, who, c, 1, dt)
				local s = size * grow
				Acts.size(ball, V(s * (1 + math.sin(t * 8) * 0.04), s * (1 - math.sin(t * 8) * 0.04), s))
				Acts.move(ball, cf(c.Position))
				Acts.move(shine, cf(c.Position) * spot(d, who, 0, 0, 0).Rotation * cf(-0.24 * size, 0.27 * size, 0.33 * size) * turn(0, 0, 0.6))
			else
				if not popped then
					popped = true
					Acts.move(ball, Pool.AWAY)
					Acts.move(shine, Pool.AWAY)
					Fx.throw(wet, c.Position, V(0, 0, 0), 14, Color3.fromHex("#bfeaff"), u)
					Fx.star(c.Position, WHITE, 1.8 * u, 9)
					Duel.sound(d, "pop", 1.4, 1)
				end
				hold(d, who, c * cf(0, 12 * (t - 1.95) * u, 0), math.max(0.02, 1 - (t - 1.95) * 3), dt)
				d.fx.focus = { c.Position }
			end
		end
	end },
	hole = { dur = 2.5, text = "Засосало", make = function(x, d, who) -- в полу дыра: закрутило, вытянуло, назад вылетел один тапок
		local a, u, spat = d.A[who], d.u, false
		local hole = x.bit("cyl", V(0.06, 1, 1), Color3.fromHex("#0c0813"), M.SmoothPlastic)
		local rim = x.bit("cyl", V(0.05, 1, 1), Color3.fromHex("#8a4fd6"), M.Neon)
		local shoe = x.thing(FinishKit.shoe(), 0.9)
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.3 })
		Puppet.mood(a.P, "scared")
		Duel.sound(d, "dark", 0.8, 1)
		return function(t: number, _: number, dt: number)
			local open = math.min(1, t / 0.35) * math.clamp((2.35 - t) / 0.2, 0.02, 1)
			local r = (a.r * 2 + 1.6) * u * open * (1 + math.sin(t * 9) * 0.03)
			Acts.size(hole, V(0.06 * u, r, r))
			Acts.size(rim, V(0.05 * u, r * 1.12, r * 1.12))
			Acts.move(hole, spot(d, who, 0, 0.1, 0) * turn(0, 0, math.pi / 2))
			Acts.move(rim, spot(d, who, 0, 0.07, 0) * turn(0, 0, math.pi / 2))
			local q = math.clamp((t - 0.35) / 1, 0, 1)
			local k = math.max(0.02, 1 - q * q * 0.95)
			if q < 1 then
				hold(d, who, spot(d, who, math.sin(t * 12) * 0.3 * q, a.h * 0.5 * k + (1 - q) * 0.5 * math.min(1, t * 3) - q * q * 0.6, 0) * turn(0, t * t * 13, math.sin(t * 10) * 0.25), k, dt)
			end
			d.fx.focus = { spot(d, who, 0, 1.5, 0).Position }
			if t > 1.6 and not spat then
				spat = true
				FinishKit.away(a.P, dt)
				Duel.sound(d, "pop", 0.8, 1)
			end
			local f = math.clamp((t - 1.6) / 0.6, 0, 1)
			Acts.put(shoe, if spat then spot(d, who, 1.7 * f, 0.25 + math.sin(f * math.pi) * 2.6, 0.8 * f) * turn(f * 9, 0.5, 0) else Pool.AWAY, 1)
		end
	end },
	whirl = { dur = 2.5, text = "Унесло ветром", make = function(x, d, who) -- вихрь подхватил и раскрутил до неба
		local a, u = d.A[who], d.u
		local bits = {}
		for i = 1, 18 do
			bits[i] = x.bit("box", V(1, 0.1, 0.16) * u, if i % 3 == 0 then WHITE else Color3.fromHex("#b9dcd8"), M.SmoothPlastic, 0.25)
		end
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.4 })
		Puppet.mood(a.P, "dizzy")
		Duel.sound(d, "wind", 0.8, 1)
		return function(t: number, _: number, dt: number)
			local q = math.clamp((t - 0.3) / 1.9, 0, 1)
			local drift = 3.2 * q
			for i, b in bits do
				local h = i / #bits
				local w = t * 13 + i * 2.1
				local r = (0.5 + h * 1.9) * math.min(1, t * 4)
				local s = (0.7 + h * 1.6) * math.clamp((2.45 - t) * 5, 0.02, 1)
				Acts.size(b, V(s, 0.09, 0.16) * u)
				Acts.move(b, spot(d, who, drift + math.cos(w) * r + math.sin(t * 4 + h * 4) * 0.25, h * 5.6, math.sin(w) * r) * turn(0, -w - math.pi / 2, 0.12))
			end
			local w = t * 9
			hold(d, who, spot(d, who, drift + math.cos(w) * 1.3 * math.min(1, q * 4), a.h * 0.5 + 7.5 * q * q, math.sin(w) * 1.3 * math.min(1, q * 4)) * turn(q * 5, t * 14, 0.4), 1 - q * 0.45, dt)
			d.fx.focus = { spot(d, who, drift, math.min(5, a.h * 0.5 + 5 * q * q), 0).Position }
		end
	end },
	strip = { dur = 2.6, text = "Разобрали на сувениры", make = function(x, d, who) -- унесли по детальке, глаза последними
		local u = d.u
		local q = FinishKit.pile(x, d, who)
		local order: { number } = {}
		for i in q.parts do
			order[i] = i
		end
		local function late(i: number): number
			return (if q.parts[i].Name:lower():find("eye") then 100 else 0) - q.off[i].Y / u + (i * 7 % 5) * 0.2
		end
		table.sort(order, function(m, n)
			return late(m) < late(n)
		end)
		local start: { number } = {}
		for n, i in order do
			start[i] = 0.3 + 1.5 * n / #order
		end
		local tick = 0
		Duel.sound(d, "wind", 1.6, 0.7)
		return function(t: number)
			for i, p in q.parts do
				local e = math.max(0, t - start[i]) / 0.75
				local at = q.off[i]
				local out = at.X + (if i % 2 == 0 then 1 else -1) * e * e * 3 * u
				Pool.shift(p, if e > 1.4 then Pool.AWAY else q.mid * cf(out, at.Y + e * e * 6 * u + math.sin(t * 24 + i) * 0.08 * u * math.min(1, e * 6), at.Z) * at.Rotation * turn(e * 3, e * 2, 0))
			end
			if t > 0.3 and t < 1.9 and t - tick > 0.12 then
				tick = t
				Duel.sound(d, "pop", 1.2 + t * 0.4, 0.4)
			end
			d.fx.focus = { q.mid.Position }
		end
	end },
	balloon = { dur = 2.5, text = "Надулся и улетел", make = function(x, d, who) -- раздулся, оторвался от пола и поплыл на ниточке
		local a, u, puffs = d.A[who], d.u, 0
		local thread = x.bit("box", V(0.05, 1.8, 0.05) * u, WHITE, M.SmoothPlastic)
		Puppet.play(a.P, "stun", { hold = true, speed = 0.5 })
		Puppet.mood(a.P, "scared")
		return function(t: number, _: number, dt: number)
			local steps = math.min(3, math.floor(t / 0.24) + math.min(1, t % 0.24 / 0.08))
			local k = 1 + steps * 0.15
			if t < 0.72 and t - puffs > 0.23 then
				puffs = t
				Puppet.squash(a.P, -0.6)
				Duel.sound(d, "slide", 1.2 + t, 0.7)
			end
			local q = math.clamp((t - 0.8) / 1.7, 0, 1)
			local c = spot(d, who, 2.4 * q * q + math.sin(t * 2.6) * 0.3 * q, a.h * 0.5 * k + 6 * q * q, -q) * turn(0, math.sin(t * 1.6) * 0.5, math.sin(t * 2.6) * 0.22)
			hold(d, who, c, k, dt)
			Acts.move(thread, if t > 0.72 then c * cf(0, (-a.h * 0.5 * k - 0.9) * u, 0) else Pool.AWAY)
		end
	end },
}
return SCENES
