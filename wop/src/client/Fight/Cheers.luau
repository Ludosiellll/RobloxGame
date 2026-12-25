--!strict
-- Купленный праздник победы (Recipe.cheer): салют, уточки, окна с ошибками, памятник, дискотека, тарелка. Только вид: победитель открыт, итог выходит вовремя.
local Acts = require("./Acts")
local Actor = require("./Actor")
local Duel = require("./Duel")
local FinishKit = require("./FinishKit")
local Fx = require("../Fx")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local State = require("../State")

type D = Duel.Duel
type Make = (x: Acts.Act, d: D, who: number) -> (t: number, dt: number) -> ()
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, hex = CFrame.new, CFrame.Angles, Color3.fromHex
local spot, smoke = FinishKit.spot, FinishKit.smoke
local UP = turn(0, 0, math.pi / 2)
local GOLD, NEON = hex("#ffc52e"), { hex("#ff4f8b"), hex("#38d0ff"), hex("#ffd23c"), hex("#5df08a") }
local Cheers = {}
local MOVES = { "win1", "taunt", "win3" } -- танец из поз победы
local ABOVE: { [string]: number } = { rockets = 1.2, ducks = 0.6, errors = 0.8, statue = 0.4, disco = 1, ufo = 2 } -- сколько места над головой нужно в кадре
local LITE = State.touch -- телефон: деталей вдвое меньше
local HOLD = 7 -- секунд: дольше итог на экране не держат

local LIST: { [string]: Make } = {
	rockets = function(x, d, who) -- шесть ракет по очереди за спиной
		local list = {}
		for i = 1, 3 do
			list[i] = { b = x.thing("rocket", 0.8), n = -1 }
		end
		local spark = Fx.chip("ball", M.Neon, V(0.22, 0.22, 0.22), { speed = 10, up = 1, grav = 6, drag = 1.8, life = 1.2 })
		return function(t: number)
			for i, r in list do
				local s = t - i * 0.35
				local n, e = math.floor(s / 1.4), s % 1.4 / 0.6
				local side = (if (i + n) % 2 == 0 then 1 else -1) * (2.2 + n % 3 * 0.7)
				local top = d.A[who].h * 0.8 + 0.6 + (i * 7 + n) % 3 * 0.6
				local p = spot(d, who, side, top * math.min(1, e), -3.5)
				if s < 0 or e > 1 or t > 6 then
					Acts.put(r.b, Pool.AWAY)
				else
					Acts.put(r.b, p * turn(-math.pi / 2, 0, 0))
				end
				if s > 0 and e >= 1 and r.n < n and t < 6 then
					r.n = n
					Fx.star(p.Position, WHITE, 1.6 * d.u, 8)
					Fx.throw(spark, p.Position, V(0, 0, 0), if LITE then 8 else 14, NEON[(i + n) % #NEON + 1], d.u)
					Duel.sound(d, "boom", 1.6, 0.4)
				end
			end
		end
	end,
	ducks = function(x, d, who) -- дождь из уточек: падают вокруг, подпрыгивают и остаются
		local list = {}
		for i = 1, if LITE then 5 else 9 do
			local side = if i % 2 == 0 then 1 else -1
			list[i] = { b = x.thing("duck", 0.9), at = 0.1 + i * 0.16, x = side * (d.A[who].r + 1 + i * 0.28), z = (i * 5 % 4) * 0.7 - 1.6, hit = 0 }
		end
		return function(t: number)
			for i, q in list do
				local s = t - q.at
				local y, hits = 0, 0
				if s < 0 then
					Acts.put(q.b, Pool.AWAY)
					continue
				elseif s < 0.55 then
					y = 9 * (1 - (s / 0.55) ^ 2)
				elseif s < 1 then
					y, hits = math.sin((s - 0.55) / 0.45 * math.pi) * 1.3, 1
				elseif s < 1.25 then
					y, hits = math.sin((s - 1) / 0.25 * math.pi) * 0.4, 2
				else
					y, hits = math.abs(math.sin(t * 5 + i)) * 0.14, 2
				end
				if hits > q.hit then
					q.hit = hits
					if i % 3 == 1 then
						Duel.sound(d, "duck", 0.9 + i * 0.04, 0.6)
					end
				end
				Acts.put(q.b, spot(d, who, q.x, y, q.z) * turn(0, math.sin(i * 3) * 0.7 + (if hits == 0 then s * 6 else 0), 0))
			end
		end
	end,
	errors = function(x, d, who) -- окна с ошибками выскакивают одно за другим по бокам
		local list = {}
		for i = 1, if LITE then 6 else 8 do
			list[i] = {
				back = x.bit("box", V(2.2, 1.3, 0.06) * d.u, hex("#f4f1ea")), top = x.bit("box", V(2.2, 0.28, 0.08) * d.u, if i % 3 == 0 then hex("#e4492b") else hex("#2f7cff")),
				cross = x.bit("box", V(0.18, 0.18, 0.1) * d.u, WHITE), ok = x.bit("box", V(0.7, 0.26, 0.09) * d.u, hex("#9aa3ad")), mark = x.bit("ball", V(0.42, 0.42, 0.1) * d.u, hex("#e4492b")), on = false,
			}
		end
		return function(t: number)
			for i, w in list do
				local s = t - 0.1 - i * 0.17
				local k = math.clamp(s / 0.12, 0, 1)
				local side = if i % 2 == 0 then 1 else -1
				local n = (i - 1) // 2
				local at = spot(d, who, side * (d.A[who].r + 1.5 + n * 0.32), 1.2 + n * 0.85, -0.7 - n * 0.25)
				if k <= 0 or t > HOLD - 0.4 then
					at = Pool.AWAY
				elseif not w.on then
					w.on = true
					Duel.sound(d, "no", 1 + i * 0.05, 0.4)
				end
				at *= cf(0, (k - 1) * 0.3 * d.u, 0)
				Acts.move(w.back, at)
				Acts.move(w.top, at * cf(0, 0.52 * d.u, 0.02 * d.u))
				Acts.move(w.cross, at * cf(0.95 * d.u, 0.52 * d.u, 0.05 * d.u) * turn(0, 0, 0.78))
				Acts.move(w.ok, at * cf(0.6 * d.u, -0.4 * d.u, 0.03 * d.u))
				Acts.move(w.mark, at * cf(-0.7 * d.u, 0, 0.03 * d.u))
			end
		end
	end,
	statue = function(x, d, who) -- рядом поднимается золотой памятник ему самому: ниже пояса всё закрыто итогом, поэтому постамент высокий
		local a, u = d.A[who], d.u
		local k = 0.72
		local foot = a.h * 0.4
		local P = Puppet.new(a.f, u * k, d.folder)
		Puppet.play(P, "win1", { fade = 0 })
		if P.act then
			P.act.t = 0.35
		end
		Puppet.step(P, spot(d, who, 0, 0, 0), 0.01)
		local parts, off = Puppet.shatter(P), {}
		local from = spot(d, who, 0, 0, 0)
		for i, p in parts do
			off[i] = from:ToObjectSpace(p.CFrame)
			p.Color, p.Material = if i % 4 == 0 then hex("#e0a31c") else GOLD, M.Metal
		end
		x.done = function()
			for _, p in parts do
				p:Destroy()
			end
		end
		local w = a.r * 2 * k + 0.8
		local base, top = x.bit("box", V(w, foot, w) * u, hex("#6d7178"), M.Slate), x.bit("box", V(w + 0.3, 0.2, w + 0.3) * u, hex("#8b9097"), M.Slate)
		local side = a.r + a.r * k + 0.9
		local set, dust = false, 0
		Duel.sound(d, "slide", 0.6, 0.6)
		return function(t: number)
			local e = 1 - (1 - math.clamp((t - 0.15) / 0.9, 0, 1)) ^ 3
			local low = (e - 1) * (a.h * k + foot + 0.3)
			local at = spot(d, who, side + (if e < 1 then math.sin(t * 60) * 0.03 else 0), low, -0.6)
			for i, p in parts do
				Pool.shift(p, at * cf(0, (foot + 0.1) * u, 0) * off[i])
			end
			Acts.move(base, at * cf(0, foot / 2 * u, 0))
			Acts.move(top, at * cf(0, foot * u, 0))
			if e < 1 and t - dust > 0.15 then
				dust = t
				smoke(d, spot(d, who, side, 0.2, -1).Position, 2, "#efe6d6")
			elseif e >= 1 and not set then
				set = true
				Fx.star(at.Position + V(0, a.h * k * 0.9 * u, 0), WHITE, 1.8 * u, 6)
				Duel.sound(d, "chime", 1.2, 0.8)
			end
		end
	end,
	disco = function(x, d, who) -- зеркальный шар, цветные пятна бегут по занавесу, победитель танцует
		local a, u = d.A[who], d.u
		local ball, rope = x.bit("ball", V(1.6, 1.6, 1.6) * u, hex("#cfd8e0"), M.Metal), x.bit("cyl", V(4, 0.07, 0.07) * u, hex("#2d323b"))
		local faces, pads, rays = {}, {}, {}
		for i = 1, if LITE then 7 else 12 do
			faces[i] = x.bit("box", V(0.26, 0.26, 0.06) * u, if i % 2 == 0 then WHITE else NEON[i % #NEON + 1], M.Neon)
		end
		for i = 1, if LITE then 6 else 10 do
			pads[i] = x.bit("cyl", V(0.05, 1, 1) * u, NEON[i % #NEON + 1], M.Neon, 0.35)
		end
		for i = 1, 4 do
			rays[i] = x.bit("box", V(1, 1, 1), NEON[i], M.Neon, 0.72)
		end
		local beat = 0
		return function(t: number)
			local e = 1 - (1 - math.clamp(t / 0.6, 0, 1)) ^ 3
			local up = a.h * 0.95 + 0.2 + (1 - e) * 6
			local c = spot(d, who, a.r + 1.4, up, -0.8)
			Acts.move(ball, c)
			Acts.move(rope, c * cf(0, 2.6 * u, 0) * UP)
			for i, b in faces do
				Acts.move(b, c * turn(0, t * 1.6 + i * 2.1, 0) * turn(math.asin(((i * 5) % 12 / 6 - 0.92) * 0.85), 0, 0) * cf(0, 0, 0.79 * u))
			end
			for i, b in pads do
				local far = (i * 1.31 + t * 1.5) % 13 - 6.5
				Acts.move(b, spot(d, who, far, a.h * 0.45 + (i * 5 % 7) / 7 * (a.h * 0.6 + 1), -3.6) * turn(0, math.pi / 2, 0))
			end
			for i, b in rays do -- лучи только за спиной
				local w = math.sin(t * 1.3 + i * 1.7) * 2.8 + (i - 2.5) * 1.4
				local p, q = c.Position, spot(d, who, w, 0.5, -3.6).Position
				Acts.size(b, V(0.22 * u, 0.22 * u, (q - p).Magnitude))
				Acts.move(b, CFrame.lookAt((p + q) / 2, q))
			end
			if t / 0.5 > beat and not a.gone and t < 6 then -- качается в такт, каждые четыре доли новая поза
				if beat % 4 == 0 then
					Actor.play(a, MOVES[beat // 4 % #MOVES + 1], { fade = 0.12 })
				end
				beat += 1
				Puppet.squash(a.P, 0.6)
				Duel.sound(d, if beat % 2 == 0 then "clap" else "tick", 1, 0.4)
			end
		end
	end,
	ufo = function(x, d, who) -- тарелка светит лучом и приподнимает победителя
		local a, u = d.A[who], d.u
		local dish, rim, dome = x.bit("ball", V(3.8, 0.8, 3.8) * u, hex("#aab4bf"), M.Metal), x.bit("cyl", V(0.14, 4.1, 4.1) * u, hex("#5c6670"), M.Metal), x.bit("ball", V(1.6, 1.4, 1.6) * u, hex("#8ff0c0"), M.Glass, 0.35)
		local lamps, ray, spotlight = {}, {}, x.bit("cyl", V(0.05, 3, 3) * u, hex("#b8ffd9"), M.Neon, 0.45)
		for i = 1, if LITE then 5 else 8 do
			lamps[i] = x.bit("ball", V(0.3, 0.3, 0.3) * u, NEON[i % #NEON + 1], M.Neon)
		end
		for i = 1, 3 do -- края луча: сам боец остаётся чистым
			ray[i] = x.bit("box", V(1, 1, 1), hex("#b8ffd9"), M.Neon, 0.78)
		end
		local low = 0
		Duel.sound(d, "drone", 0.6, 0.8)
		return function(t: number, dt: number)
			local come = 1 - math.clamp(t / 0.8, 0, 1)
			local away = math.max(0, t - 5.6)
			local c = spot(d, who, come * come * 9 - away * away * 9, a.h + 1.9 + come * 3 + away * away * 7 + math.sin(t * 2) * 0.1, -0.6) * turn(0.12, 0, -come * 0.5 + math.sin(t * 1.4) * 0.05)
			Acts.move(dish, c)
			Acts.move(rim, c * UP)
			Acts.move(dome, c * cf(0, 0.5 * u, 0))
			for i, b in lamps do
				local w = t * 2 + i / #lamps * 6.28
				Acts.move(b, c * cf(math.cos(w) * 1.95 * u, -0.1 * u, math.sin(w) * 1.95 * u))
			end
			local on = come == 0 and away == 0
			local w = a.r + 0.7
			for i, b in ray do
				local p, q = c * V((i - 2) * 0.7 * u, -0.3 * u, -0.4 * u), spot(d, who, (i - 2) * w, 0.05, -1).Position
				Acts.size(b, V(0.5 * u, 0.06 * u, (q - p).Magnitude))
				Acts.move(b, if on then CFrame.lookAt((p + q) / 2, q) else Pool.AWAY)
			end
			Acts.move(spotlight, if on then spot(d, who, 0, 0.05, 0) * UP else Pool.AWAY)
			local want = if on then 0.75 + math.sin(t * 2.2) * 0.12 else 0
			low += (want - low) * math.min(1, dt * 4)
			if not a.gone and not a.path then
				a.y = low -- Actor сам опустит, когда луч погаснет
			end
		end
	end,
}
Cheers.list = LIST

function Cheers.start(d: D, who: number, key: string?): boolean
	local make = LIST[key or ""]
	if not make or d.A[who].gone then
		return false
	end
	d.fx.above = ABOVE[key :: string] / d.A[who].h
	Acts.add(d, HOLD, function(x)
		local move = make(x, d, who)
		return function(t: number, _: number, dt: number)
			move(t, dt)
		end
	end)
	return true
end
return Cheers
