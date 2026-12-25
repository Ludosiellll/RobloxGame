--!strict
-- Концы боя, часть 2, удары: в экран, ракетой, штопором, гвоздём, проглочен, башенкой, ломтиками.
local Acts = require("./Acts")
local Actor = require("./Actor")
local Duel = require("./Duel")
local FinishKit = require("./FinishKit")
local Fx = require("../Fx")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local State = require("../State")

local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn = CFrame.new, CFrame.Angles
local spot, smoke, hold = FinishKit.spot, FinishKit.smoke, FinishKit.hold
local GOLD = Color3.fromHex("#ffd23c")

local SCENES: { [string]: FinishKit.Scene } = {
	glass = { dur = 2.5, text = "Привет экрану!", make = function(x, d, who) -- влетел в экран, расплющился и съехал вниз
		local a, u = d.A[who], d.u
		local side = a.side * d.cam
		local flat: FinishKit.Pile? = nil
		local squeak = false
		local cracks = {}
		for i = 1, 9 do
			cracks[i] = x.bit("box", V(1, 1, 1) * 0.01, WHITE, Enum.Material.Neon, 0.1)
		end
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.3 })
		Duel.sound(d, "swing", 0.7, 1)
		return function(t: number, _: number, dt: number)
			local cam = workspace.CurrentCamera :: Camera
			local far = 5 * u
			local high = 2 * far * math.tan(math.rad(cam.FieldOfView) / 2)
			local k = high * 0.66 / ((a.h + 0.4) * u) -- в две трети экрана, какого бы роста ни был
			local wide = math.min(0.24 * high * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y), high * 0.5)
			local slide = math.clamp((t - 1.05) / 1.3, 0, 1)
			local glass = cam.CFrame * cf(side * wide, high * (0.02 - slide * slide * 0.95), -far) * turn(0, 0, side * (0.16 + slide * 0.2))
			if t < 0.36 then
				local q = (t / 0.36) ^ 2
				hold(d, who, spot(d, who, 0, a.h * 0.5, 0):Lerp(glass, q) * turn(0, 0, (1 - q) * 6), 1 + (k - 1) * q, dt)
				d.fx.focus = nil
				return
			end
			local pile = flat
			if not pile then
				Puppet.scale(a.P, 1)
				local new = FinishKit.pile(x, d, who, "hurt_big", 0.12)
				FinishKit.flat(new, u * k, k)
				flat, pile = new, new
				Duel.punch(d, V(0, 0.3, 0), 1)
				Duel.sound(d, "thud", 1.2, 1)
			end
			if t > 1.05 and not squeak then
				squeak = true
				Duel.sound(d, "slide", 1.8, 0.8)
			end
			for i, b in cracks do -- трещины на стекле остаются там, где влетел
				local w = i / #cracks * 6.28 + i % 3 * 0.25
				local long = high * (0.1 + i % 4 * 0.05)
				Acts.size(b, V(long, 0.004 * far, 0.002 * far))
				Acts.move(b, cam.CFrame * cf(side * wide, 0.02 * high, -far * 1.03) * turn(0, 0, w) * cf(long * 0.5 + 0.17 * high, 0, 0) * turn(0, 0, (i % 2 - 0.5) * 0.3))
			end
			local wave = 1 + 0.1 * math.sin(t * 40) * math.max(0, 1 - (t - 0.36) * 4)
			for i, p in (pile :: FinishKit.Pile).parts do
				local at = (pile :: FinishKit.Pile).off[i]
				Pool.shift(p, glass * cf(at.X * wave, at.Y / wave, at.Z) * at.Rotation)
			end
		end
	end },
	rocket = { dur = 2.6, stay = true, text = "Приземлился", make = function(_, d, who) -- вверх ракетой, салют, обратно вверх ногами в пол
		local a, u, puffs, state = d.A[who], d.u, 0, 0
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.4 })
		Duel.sound(d, "swing", 0.6, 1)
		return function(t: number, _: number, dt: number)
			local y, upside = a.h * 0.5, 0
			if t < 0.2 then
				Puppet.shake(a.P, 1)
			elseif t < 0.75 then
				y += ((t - 0.2) / 0.55) ^ 2 * 12
			elseif t < 1.35 then
				y, upside = 40, math.pi
			else
				local q = math.min(1, (t - 1.35) / 0.28)
				y, upside = 11 * (1 - q * q) + a.h * 0.1, math.pi
			end
			local kick = if state == 2 then math.sin(t * 16) * 0.12 * math.max(0, 1 - (t - 1.63) * 0.9) else 0
			hold(d, who, spot(d, who, 0, y, 0) * turn(0, t * (if t < 1.3 then 9 else 0), upside + kick), 1, dt)
			d.fx.focus = if t < 0.75 then { spot(d, who, 0, math.min(y, 5.5), 0).Position } else { spot(d, who, 0, 1.6, 0).Position }
			if t > 0.2 and t < 0.75 and t - puffs > 0.04 then
				puffs = t
				smoke(d, spot(d, who, 0, y - a.h * 0.6, 0).Position, 2, "#fbf3e4")
			end
			if t >= 0.85 and state == 0 then
				state = 1
				local p = spot(d, who, 0, 6, -1).Position
				local color = State.color((if who == 1 then d.m.a else d.m.b).ai)
				Fx.star(p, color, 4 * u, 14)
				Fx.throw(Fx.chip("ball", Enum.Material.Neon, V(0.2, 0.2, 0.2), { speed = 13, up = 1, grav = 7, drag = 1.6, life = 1.1 }), p, V(0, 0, 0), 16, color, u)
				Fx.throw(Fx.chip("ball", Enum.Material.Neon, V(0.16, 0.16, 0.16), { speed = 9, up = 1, grav = 7, drag = 1.6, life = 1.1 }), p, V(0, 0, 0), 10, GOLD, u)
				Duel.sound(d, "boom", 1.5, 0.8)
			elseif t >= 1.63 and state == 1 then
				state = 2
				Duel.punch(d, V(0, -1, 0), 1.2)
				Duel.sound(d, "thud", 0.7, 1)
				smoke(d, spot(d, who, 0, 0.2, 0).Position, 12, "#efe6d6")
				Fx.ring(spot(d, who, 0, 0.1, 0).Position, WHITE, 2.4 * u, 0.35)
			end
		end
	end },
	drill = { dur = 2.4, stay = true, text = "Ввинтился в пол", make = function(x, d, who) -- закрутился волчком и ушёл в пол по макушку
		local a, u, puffs = d.A[who], d.u, 0
		local stars = { x.thing("star", 0.5), x.thing("star", 0.5), x.thing("star", 0.5) }
		Puppet.play(a.P, "stun", { hold = true, fade = 0.05 })
		Duel.sound(d, "wind", 1.7, 1)
		return function(t: number, _: number, dt: number)
			local q = math.clamp((t - 0.35) / 1.15, 0, 1)
			local spin = 14 * math.min(t, 1.5) + 11 * math.min(t, 1.5) ^ 2
			hold(d, who, spot(d, who, 0, a.h * (0.5 - q * 0.78), 0) * turn(0, spin, math.sin(t * 9) * 0.1 * (1 - q)), 1, dt)
			d.fx.focus = { spot(d, who, 0, 1.4, 0).Position }
			if q > 0 and q < 1 and t - puffs > 0.07 then
				puffs = t
				Fx.throw(Fx.chip("box", Enum.Material.Slate, V(0.18, 0.18, 0.18), { speed = 6, up = 7, grav = 24, life = 0.7, spin = 9 }), spot(d, who, 0, 0.15, 0).Position, V(0, 1, 0), 3, Color3.fromHex("#8b8f97"), u)
				smoke(d, spot(d, who, 0, 0.15, 0).Position, 1, "#efe6d6")
			end
			for i, s in stars do
				local w = t * 5 + i / 3 * 6.28
				Acts.put(s, spot(d, who, math.cos(w) * 1.1, a.h * 0.24 + 0.9, math.sin(w) * 1.1), math.clamp((t - 1.5) * 6, 0.02, 1))
			end
		end
	end },
	nail = { dur = 2.4, stay = true, text = "Забит по шляпку", make = function(x, d, who) -- три удара молотом сверху, каждый загоняет на треть
		local a, u, hits = d.A[who], d.u, 0
		local hammer = x.thing("anvil", 1.15)
		local BLOWS = { 0.4, 0.8, 1.25 }
		Puppet.play(a.P, "stun", { hold = true, fade = 0.05 })
		Puppet.mood(a.P, "scared")
		return function(t: number, _: number, dt: number)
			local deep, last = 0, 0
			for i, at in BLOWS do
				if t >= at then
					deep, last = i, at
				end
			end
			if deep > hits then
				hits = deep
				Puppet.squash(a.P, 1.3)
				Duel.punch(d, V(0, -0.9, 0), 0.6 + deep * 0.2)
				Duel.sound(d, "hit_metal", 1.2 - deep * 0.12, 1)
				Fx.star(spot(d, who, 0, a.h * (1 - 0.24 * (deep - 1)), 0.4).Position, WHITE, 1.4 * u, 7)
				smoke(d, spot(d, who, 0, 0.15, 0).Position, 6, "#efe6d6")
			end
			local sink = 0.24 * (math.max(0, deep - 1) + (if deep > 0 then math.min(1, (t - last) / 0.05) else 0))
			hold(d, who, spot(d, who, 0, a.h * (0.5 - sink), 0), 1, dt)
			d.fx.focus = { spot(d, who, 0, 2, 0).Position }
			local next = BLOWS[deep + 1]
			local from = if deep > 0 then last else 0
			local up = if next then math.sin(math.clamp((t - from) / (next - from), 0, 1) ^ 1.6 * math.pi) * 2.4 else math.min(9, ((t - last) * 3.4) ^ 2)
			Acts.put(hammer, spot(d, who, 0, a.h * (1 - sink) + up, 0), if next == nil and up > 7 then 0.02 else 1)
		end
	end },
	gulp = { dur = 2.4, text = "Приятного аппетита", make = function(x, d, who) -- проглотил целиком, облизнулся и сплюнул тапок
		local a, foe, u, state = d.A[who], d.A[3 - who], d.u, 0
		local shoe = x.thing(FinishKit.shoe(), 0.9)
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.4 })
		Puppet.mood(a.P, "scared")
		local from = spot(d, who, 0, a.h * 0.5, 0)
		return function(t: number, _: number, dt: number)
			local mouth = Actor.at(foe, "face").Position
			if t < 0.62 then
				local q = math.clamp((t - 0.12) / 0.5, 0, 1)
				local p = from.Position:Lerp(mouth, q * q) + V(0, math.sin(q * math.pi) * 1.1 * u, 0)
				hold(d, who, cf(p) * from.Rotation * turn(0, 0, q * 7), 1 - 0.92 * q * q, dt)
				return
			end
			if state == 0 then
				state = 1
				FinishKit.away(a.P, dt)
				d.fx.focus = nil
				Puppet.squash(foe.P, 1.2)
				Puppet.mood(foe.P, "joy")
				Duel.sound(d, "burp", 1.2, 1)
			elseif state == 1 and t > 1.35 then
				state = 2
				Puppet.squash(foe.P, 1)
				Duel.sound(d, "pop", 0.8, 1)
				smoke(d, mouth, 4, "#fbf3e4")
			end
			if state == 2 then
				local q = math.min(1, (t - 1.35) / 0.55)
				d.fx.focus = { from.Position }
				local land = V(from.Position.X, d.floor + 0.25 * u, from.Position.Z)
				Acts.put(shoe, cf(mouth:Lerp(land, q) + V(0, math.sin(q * math.pi) * 1.6 * u, 0)) * from.Rotation * turn(q * 8, 0.6, 0), 1)
			else
				Acts.put(shoe, Pool.AWAY, 1)
			end
		end
	end },
	neat = { dur = 2.6, stay = true, text = "Сложен аккуратно", make = function(x, d, who) -- разрубили по швам, и детали сами сложились башенкой: крупные вниз
		local u = d.u
		local q = FinishKit.pile(x, d, who)
		local order: { number } = {}
		for i in q.parts do
			order[i] = i
		end
		table.sort(order, function(m, n)
			local p, r = q.size[m], q.size[n]
			return p.X * p.Y * p.Z > r.X * r.Y * r.Z
		end)
		local N, y = math.min(8, #order), 0
		local to: { CFrame } = {}
		for n, i in order do
			local s = q.size[i]
			if n <= N then -- в башню
				to[i] = spot(d, who, 0, 0, 0) * cf(0, y + s.Y * 0.46, 0) * turn(0, (n % 3 - 1) * 0.35, 0)
				y += s.Y * 0.9
			else -- мелочь кружком у подножия
				local w = n * 2.4
				to[i] = spot(d, who, 0, 0, 0) * cf(math.cos(w) * 1.5 * u, s.Y * 0.5, math.sin(w) * 1.2 * u + 0.5 * u)
			end
		end
		local cuts, put = 0, 0
		return function(t: number)
			if cuts < 3 and t > 0.06 + cuts * 0.14 then
				cuts += 1
				Duel.sound(d, "swing", 1.2 + cuts * 0.14, 0.8)
				Fx.star(spot(d, who, 0, d.A[who].h * cuts * 0.25, d.A[who].r + 0.3).Position, WHITE, 1.2 * u, 4)
			end
			for n, i in order do
				local from = if n <= N then 0.75 + n * 0.14 else 0.8 + n % 6 * 0.1
				local e = math.clamp((t - from) / 0.24, 0, 1)
				local gap = q.off[i].Position * (0.12 * math.clamp((t - 0.45) / 0.15, 0, 1)) -- сначала разошёлся по швам
				local start = q.mid * cf(gap) * q.off[i]
				Pool.shift(q.parts[i], start:Lerp(to[i], e * e * (3 - 2 * e)) + V(0, math.sin(e * math.pi) * 0.8 * u, 0))
				if n <= N and e >= 1 and put < n then
					put = n
					Duel.sound(d, "pop", 0.8 + n * 0.09, 0.6)
				end
			end
			d.fx.focus = { q.mid.Position }
		end
	end },
	slices = { dur = 2.5, stay = true, text = "Нарезан ломтиками", make = function(x, d, who) -- взмахи, облачко — и стоит колбаска из ломтей его цвета, с глазами; потом съезжает веером
		local a, u = d.A[who], d.u
		local N, cuts, cut = 6, 0, false
		local h, r = a.h * 0.86, math.clamp(a.r * 1.25, 0.75, 1.5)
		local skin = Color3.fromHex(a.f.colors[1])
		local list = {}
		for i = 1, N do
			list[i] = { x.bit("cyl", V(1, 1, 1) * 0.01, skin, M.SmoothPlastic), x.bit("cyl", V(1, 1, 1) * 0.01, skin:Lerp(WHITE, 0.6), M.SmoothPlastic) }
		end
		local eyes = {}
		for i = 1, 2 do
			eyes[i] = { x.bit("ball", V(0.34, 0.34, 0.2) * u, WHITE, M.SmoothPlastic), x.bit("ball", V(0.15, 0.15, 0.1) * u, Color3.fromHex("#17181b"), M.SmoothPlastic) }
		end
		Puppet.play(a.P, "stun", { hold = true, fade = 0.05 })
		return function(t: number, _: number, dt: number)
			if cuts < 5 and t > 0.05 + cuts * 0.1 then
				cuts += 1
				Duel.sound(d, "swing", 1.1 + cuts * 0.12, 0.8)
				Fx.star(spot(d, who, 0, a.h * cuts / 6, a.r + 0.3).Position, WHITE, 1.1 * u, 4)
			end
			if t < 0.6 then
				hold(d, who, spot(d, who, 0, a.h * 0.5, 0), 1, dt)
				return
			elseif not cut then
				cut = true
				FinishKit.away(a.P, dt)
				smoke(d, spot(d, who, 0, a.h * 0.5, 0).Position, 8, "#fbf3e4")
				Duel.sound(d, "pop", 0.9, 1)
			end
			for n = 1, N do
				local e = math.clamp((t - 1.15 - (N - n) * 0.1) / 0.4, 0, 1) -- верхние едут первыми
				local s = e * e * (3 - 2 * e)
				local slip = (if n % 2 == 0 then 0.1 else -0.1) * math.min(1, (t - 0.6) * 5)
				local stand = spot(d, who, slip, (n - 0.5) / N * h, 0)
				local lie = spot(d, who, (n - (N + 1) / 2) * 0.72, 0.34 + n * 0.05, 0.7) * turn(1.05, 0, 0)
				local at = stand:Lerp(lie, s) + V(0, math.sin(e * math.pi) * 0.6 * u, 0)
				local k = r * (0.86 + 0.14 * math.sin(n / N * math.pi)) * 2 * u
				local thick = h / N * 0.9 * u
				Acts.size(list[n][1], V(thick, k, k))
				Acts.size(list[n][2], V(thick * 1.04, k * 0.84, k * 0.84))
				for _, b in list[n] do
					Acts.move(b, at * turn(0, 0, math.pi / 2))
				end
				if n == N then
					local open = if t % 0.7 > 0.6 then 0.15 else 1
					for i, eye in eyes do
						local c = at * cf((i * 2 - 3) * r * 0.36 * u, s * thick * 0.7, k * 0.46 * (1 - s)) * turn(-s * math.pi / 2, 0, 0) -- лёг — глаза на срезе
						Acts.size(eye[1], V(0.34, 0.34 * open, 0.2) * u)
						Acts.move(eye[1], c)
						Acts.move(eye[2], if open < 1 then Pool.AWAY else c * cf(0, 0, 0.09 * u))
					end
				end
			end
			d.fx.focus = { spot(d, who, 0, h * 0.4, 0).Position }
		end
	end },
}
return SCENES
