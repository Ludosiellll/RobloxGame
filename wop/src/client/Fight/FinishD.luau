--!strict
-- Концы боя, часть 4: по приёму бойца (r.trick) — кокон, рогатка, рентген, дымящие тапки, рассыпался от крика, лужа, торт, загрузка, толпа двойников.
local Duel = require("./Duel")
local FinishKit = require("./FinishKit")
local Fx = require("../Fx")
local Kit = require("./PowerKit")
local Lite = require("./Lite")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local Things = require("./Things")

local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, hex = CFrame.new, CFrame.Angles, Color3.fromHex
local spot, smoke, hold, wink, gone = FinishKit.spot, FinishKit.smoke, FinishKit.hold, FinishKit.wink, FinishKit.away
local rope, put, pop, smooth, out = Kit.rope, Kit.put, Kit.pop, Kit.smooth, Kit.out
local sin, cos, pi = math.sin, math.cos, math.pi
local HALF = pi / 2

local SCENES: { [string]: FinishKit.Scene } = {
	cocoon = { dur = 2.5, stay = true, text = "Замотан и подвешен", make = function(x, d, who) -- обмотало витками, вздёрнуло вверх ногами, качается
		local a, u, up = d.A[who], d.u, false
		local wraps, n = {}, Kit.n(9)
		for i = 1, n do
			wraps[i] = x.bit("cyl", V(1, 1, 1), if i % 2 == 0 then hex("#dfe7ee") else hex("#f7f9fb"))
		end
		local line = x.bit("cyl", V(1, 1, 1), WHITE)
		Puppet.play(a.P, "idle", { hold = true, speed = 0.5 })
		Puppet.mood(a.P, "scared")
		Duel.sound(d, "slide", 1.6, 0.8) -- стоя ровно: в наклоне он выпал бы из витков
		return function(t: number, _: number, dt: number)
			local q = smooth((t - 0.7) / 0.5)
			local swing = sin((t - 1.1) * 2.6) * 0.34 * q
			local top = spot(d, who, 0.6, 7.5, 0.6).Position
			local c = spot(d, who, 0.6 * q + swing * 2.4, a.h * 0.5 + 0.6 * q + sin(q * pi) * 0.8, 0.6 * q) * turn(0, t * 2.2 * (1 - q) * 4 + sin(t * 1.3) * 0.4, pi * q + swing * 0.4)
			hold(d, who, c, 1, dt)
			d.fx.focus = { c.Position - V(0, a.h * 0.2 * u, 0) }
			for i, b in wraps do
				local k = pop((t - i * 0.06) / 0.1)
				local y = ((i - 0.5) / n * 0.62 - 0.44) * a.h -- лицо остаётся снаружи
				local w = (a.r * 1.75 + 0.35 - math.abs(y + a.h * 0.13) * 0.2) * k * u
				put(b, c * cf(0, y * u, 0) * turn(0.18 * (i % 2 * 2 - 1), 0, HALF + 0.12 * (i % 3 - 1)), V(a.h / n * 0.8 * u, w, w))
			end
			rope(line, (c * cf(0, -a.h * 0.42 * u * q, 0)).Position, top, if t > 0.7 then 0.13 * u else 0)
			if t > 0.7 and not up then
				up = true
				Duel.sound(d, "boot", 1.4, 1)
				Duel.punch(d, V(0, 0.8, 0), 0.7)
			end
		end
	end },
	sling = { dur = 2.5, text = "Выстрелили, как из рогатки", make = function(x, d, who) -- рука обхватила, оттянула назад, отпустила — улетел за трибуны
		local a, u, shot, done = d.A[who], d.u, false, false
		local skin = Kit.skin(d.A[3 - who])
		local one, two = x.bit("cyl", V(1, 1, 1), skin), x.bit("cyl", V(1, 1, 1), skin)
		local band = x.bit("ring", V(1, 1, 1), skin)
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.25 })
		Puppet.mood(a.P, "scared")
		return function(t: number, _: number, dt: number)
			local back = smooth(t / 0.75)
			local fly = math.clamp((t - 0.85) / 0.75, 0, 1)
			local shake = if t < 0.85 then sin(t * 70) * 0.05 * back else 0
			local c = if fly == 0 then spot(d, who, -2.6 * back + shake, a.h * 0.5, 0.4) * turn(0, 0, a.side * 0.35 * back) else spot(d, who, -2.6 + 11 * fly, a.h * 0.5 + 6.5 * sin(fly * 1.5), -15 * fly * fly) * turn(0, 0, -a.side * fly * 16)
			if fly < 1 then
				hold(d, who, c, 1 - fly * 0.8, dt)
			elseif not done then
				done = true
				gone(a.P, dt)
				wink(d, c.Position)
			elseif t > 1.95 then
				d.fx.focus = nil
			end
			if fly > 0 and not shot then
				shot = true
				Duel.sound(d, "hit_rubber", 1.4, 1)
				Duel.punch(d, d.cf:VectorToWorldSpace(V(a.side, 0.3, 0)), 1.2)
				Fx.star(c.Position, WHITE, 2.4 * u, 10)
			end
			-- резинка натянута между столбами воздуха по краям
			local slack = math.max(0, t - 0.85)
			local mid = if fly == 0 then c.Position else spot(d, who, 1.6 * math.exp(-slack * 7) * sin(slack * 44), a.h * 0.5, 0.4).Position
			local e = out(t, 1.5, 0.25)
			rope(one, spot(d, who, 1.7, a.h * 0.62, -1.9).Position, mid, 0.26 * u * e)
			rope(two, spot(d, who, 1.7, a.h * 0.62, 2.1).Position, mid, 0.26 * u * e)
			local r = (a.r * 2.2 + 0.4) * u
			put(band, c * turn(0, HALF, 0), if fly == 0 then V(r, r, 0.5 * u) else Vector3.zero)
		end
	end },
	zap = { dur = 2.4, stay = true, text = "Тряхнуло током", make = function(_, d, who) -- мигает чёрным и белым, дёргается и дымится на полу
		local a, u, last, down = d.A[who], d.u, -1, false
		Puppet.play(a.P, "stun", { hold = true, speed = 3 })
		Puppet.mood(a.P, "dizzy")
		return function(t: number, _: number, dt: number)
			local c = spot(d, who, 0, a.h * 0.5, 0)
			if t < 1.15 then
				if t - last > 0.075 then
					last = t
					local n = math.floor(t / 0.075)
					Puppet.flash(a.P, if n % 2 == 0 then hex("#0b0a14") else hex("#fff6b0"))
					Puppet.shake(a.P, 2.4)
					local p = c.Position
					Fx.bolt(p + V(cos(n * 2.3), 4, sin(n * 1.7)) * 1.6 * u, p + V(0, a.h * 0.3 * (n % 3 - 1), 0) * u, hex("#ffe45c"), 0.15 * u, 0.09)
					Fx.light(p, hex("#ffe45c"), 4, 14 * u, 0.08)
					if n % 2 == 0 then
						Duel.sound(d, "electric", 0.9 + n * 0.03, 0.6)
					end
				end
				hold(d, who, c * cf(sin(t * 83) * 0.12 * u, (0.35 + math.abs(sin(t * 47)) * 0.2) * u, 0), 1, dt)
			else
				if not down then
					down = true
					Puppet.play(a.P, "ko", { fade = 0.08, hold = true })
					Duel.sound(d, "thud", 0.8, 0.9)
					Duel.punch(d, V(0, -0.5, 0), 0.5)
				end
				hold(d, who, c, 1, dt)
				if t < 3.5 and t - last > 0.14 then
					last = t
					smoke(d, spot(d, who, sin(t * 9) * 0.7, 0.5, 0.2).Position, 2, "#4a4541")
				end
			end
		end
	end },
	boots = { dur = 2.4, stay = true, text = "Остались одни тапки", make = function(x, d, who, last) -- столб света, а на его месте два дымящих тапка
		local a, u, left, puff = d.A[who], d.u, false, 0
		local color = Fx.color(last.el)
		local core, shell, mark = x.bit("cyl", V(1, 1, 1), WHITE, M.Neon), x.bit("cyl", V(1, 1, 1), color, M.Neon, 0.4), x.bit("cyl", V(1, 1, 1), hex("#17120f"))
		local shoe = { x.thing(FinishKit.shoe(), 0.95), x.thing(FinishKit.shoe(), 0.95) }
		Puppet.play(a.P, "stun", { hold = true, speed = 0.4 })
		Duel.sound(d, "charge", 1.3, 0.9)
		return function(t: number, _: number, dt: number)
			local w = (0.4 + 2.6 * smooth((t - 0.2) / 0.3)) * out(t, 1, 0.3) * u * (a.r + 0.5)
			local foot = spot(d, who, 0, 0, 0).Position
			rope(core, foot, foot + V(0, 13 * u, 0), w * 0.6)
			rope(shell, foot, foot + V(0, 13 * u, 0), w)
			if t < 0.55 then
				hold(d, who, spot(d, who, 0, a.h * 0.5 + t * 0.5, 0), 1, dt)
				return
			end
			if not left then
				left = true
				gone(a.P, dt)
				Fx.light(foot, color, 7, 20 * u, 0.4)
				Duel.punch(d, V(0, -1, 0), 1.1)
				Duel.sound(d, "boom", 1.2, 1)
			end
			d.fx.focus = { foot + V(0, 0.6 * u, 0) }
			put(mark, cf(foot + V(0, 0.04 * u, 0)) * turn(0, 0, HALF), V(0.05, 2.7, 2.7) * u * pop((t - 0.55) / 0.15))
			for i, s in shoe do
				Things.put(s, spot(d, who, (i - 1.5) * 1, 0.35 + math.max(0, sin(math.min(1, (t - 0.9) / 0.3) * pi)) * 0.5, 0.1) * turn(0, (i - 1.5) * 0.5, 0), if t > 0.8 then 1 else 0.02)
			end
			if t - puff > 0.2 and t < 4 then
				puff = t
				smoke(d, spot(d, who, (t * 5 % 2 - 1) * 0.6, 0.8, 0.1).Position, 1, "#6b625c")
			end
		end
	end },
	rattle = { dur = 2.5, stay = true, text = "Рассыпался от звука", make = function(x, d, who) -- дрожит всё мельче, замер — и осыпался на детали
		local a, u, q, vel, last = d.A[who], d.u, nil :: FinishKit.Pile?, {} :: { Vector3 }, -1
		local rings = {}
		for i = 1, 4 do
			rings[i] = x.bit("ring", V(1, 1, 1), if i % 2 == 0 then WHITE else hex("#ff5fa8"), M.Neon)
		end
		Puppet.mood(a.P, "scared")
		Puppet.play(a.P, "stun", { hold = true, speed = 1 })
		return function(t: number, _: number, dt: number)
			local mid = spot(d, who, 0, a.h * 0.5, 0)
			for i, b in rings do
				local s = (t * 2.4 + i * 0.25) % 1
				local r = (6.5 - 5 * s) * u
				put(b, mid, if t < 0.95 then V(r, r, 0.45 * u) else Vector3.zero)
			end
			if t < 1.15 then
				Puppet.shake(a.P, 1 + t * 3)
				hold(d, who, mid * (if t < 0.95 then cf(sin(t * 97) * 0.1 * t * u, 0, 0) else cf()), 1, dt)
				if t - last > 0.12 and t < 0.95 then
					last = t
					Duel.sound(d, "tick", 1 + t * 1.4, 0.7)
				end
				return
			end
			local pile = q
			if not pile then
				pile = FinishKit.pile(x, d, who)
				q = pile
				for i in (pile :: FinishKit.Pile).parts do
					vel[i] = V(sin(i * 2.4) * 2.2, 1.4 + (i % 4) * 0.7, cos(i * 2.4) * 1.6) * u
				end
				Duel.sound(d, "crash", 1.3, 1)
				d.fx.focus = { mid.Position }
			end
			local w = pile :: FinishKit.Pile
			local s = t - 1.15
			for i, p in w.parts do
				local from = w.mid * w.off[i]
				local low = d.floor + math.min(w.size[i].X, w.size[i].Y, w.size[i].Z) * 0.5
				local y = from.Position.Y + vel[i].Y * s - 13 * u * s * s
				local land = math.max(low, y)
				local stop = math.min(s, 0.75)
				p.CFrame = cf(from.Position.X + vel[i].X * stop, land, from.Position.Z + vel[i].Z * stop) * turn(stop * (i % 5 - 2) * 1.4, stop * i, 0) * from.Rotation
			end
		end
	end },
	puddle = { dur = 2.5, stay = true, text = "Растёкся лужей", make = function(x, d, who) -- тает снизу, остаётся лужа с глазами
		local a, u, away = d.A[who], d.u, false
		local green = hex("#8be04a")
		local pool, eyes, bits = x.bit("cyl", V(1, 1, 1), green, M.Glass, 0.1), {}, {}
		for i = 1, 4 do
			eyes[i] = x.bit("ball", V(1, 1, 1), if i > 2 then hex("#17181b") else WHITE)
		end
		for i = 1, Kit.n(7) do
			bits[i] = x.bit("ball", V(1, 1, 1), if i % 3 == 0 then hex("#d8ff9a") else green, M.Glass, 0.15)
		end
		Puppet.play(a.P, "stun", { hold = true, speed = 0.5 })
		Puppet.flash(a.P, green)
		Duel.sound(d, "poison", 0.8, 1)
		return function(t: number, _: number, dt: number)
			local q = smooth((t - 0.25) / 1.1)
			local foot = spot(d, who, 0, 0, 0)
			local r = (1 + 3 * q) * u
			put(pool, foot * cf(0, 0.06 * u, 0) * turn(0, 0, HALF), V(0.12 * u, r * (1 + 0.04 * sin(t * 6)), r * 0.9))
			if q < 0.97 then -- уходит в лужу и оплывает
				hold(d, who, spot(d, who, sin(t * 7) * 0.1, a.h * (0.5 - q * 0.95), 0) * turn(0, sin(t * 3) * 0.2, sin(t * 5) * 0.12), 1 - q * 0.35, dt)
				if dt > 0 then
					Puppet.squash(a.P, 0.09)
				end
			elseif not away then
				away = true
				gone(a.P, dt)
				Duel.sound(d, "burp", 1.2, 0.9)
			end
			d.fx.focus = { (foot * cf(0, 0.8 * u, 0)).Position }
			local look = pop((t - 1.45) / 0.2)
			for i, b in eyes do
				local n = (i - 1) % 2
				local shut = if t % 1.7 > 1.6 then 0.15 else 1
				put(b, foot * cf((n - 0.5) * 0.95 * u, (0.42 + 0.06 * sin(t * 5 + n)) * u, (if i > 2 then 0.9 else 0.62) * u), V(1, shut, if i > 2 then 0.5 else 1) * (if i > 2 then 0.3 else 0.62) * look * u)
			end
			for i, b in bits do
				local s = (t * 0.9 + i * 0.31) % 1
				put(b, foot * cf(cos(i * 2.4) * r * 0.34, (0.1 + s * 1.5) * u, sin(i * 2.4) * r * 0.3), Vector3.one * sin(s * pi) * 0.34 * u * (if t < 3 then 1 else 0))
			end
		end
	end },
	pie = { dur = 2.5, stay = true, text = "С вишенкой сверху", make = function(x, d, who) -- накрыло слоями торта, сверху вишенка и свечки, наружу торчит голова
		local a, u, set = d.A[who], d.u, 0
		local r = (a.r * 2 + 1.5) * u
		local layers = {}
		for i = 1, 3 do
			layers[i] = { x.bit("cyl", V(1, 1, 1), if i % 2 == 0 then hex("#ff7fa3") else hex("#c98544")), x.bit("cyl", V(1, 1, 1), hex("#fff3dc")) }
		end
		local cherry = x.bit("ball", V(1, 1, 1), hex("#d9232f"))
		local candles = {}
		for i = 1, 4 do
			candles[i] = { x.bit("cyl", V(1, 1, 1), if i % 2 == 0 then hex("#7be0ff") else hex("#ffd23c")), x.bit("ball", V(1, 1, 1), hex("#ff8a2b"), M.Neon) }
		end
		Puppet.play(a.P, "stun", { hold = true, speed = 0.6 })
		return function(t: number, _: number, dt: number)
			local foot = spot(d, who, 0, 0, 0)
			local h = math.min(a.h * 0.2, 0.75)
			hold(d, who, spot(d, who, 0, a.h * 0.5, 0), 1, dt)
			for i, l in layers do
				local q = math.clamp((t - i * 0.28) / 0.22, 0, 1)
				local y = ((i - 0.5) * h + (1 - q * q) * 9) * u
				local w = r * (1.2 - i * 0.14)
				local sq = if q >= 1 then 1 + 0.18 * math.exp(-(t - i * 0.28 - 0.22) * 9) else 1
				put(l[1], foot * cf(0, y, 0) * turn(0, 0, HALF), if q > 0 then V(h * u, w * sq, w * sq) else Vector3.zero)
				put(l[2], foot * cf(0, y + h * 0.5 * u, 0) * turn(0, 0, HALF), if q > 0 then V(h * 0.3 * u, w * sq * 1.04, w * sq * 1.04) else Vector3.zero)
				if q >= 1 and set < i then
					set = i
					Duel.sound(d, "hit_paper", 0.7 + i * 0.15, 1)
					Duel.punch(d, V(0, -0.5, 0), 0.4)
					smoke(d, (foot * cf(0, i * h * u, 0)).Position, 5, "#fff3dc")
				end
			end
			local top = math.max(a.h + 0.35, 3 * h + 0.3)
			local fall = math.clamp((t - 1.25) / 0.25, 0, 1)
			put(cherry, foot * cf(0, (top + (1 - fall * fall) * 7) * u, 0), if fall > 0 then V(0.8, 0.8, 0.8) * u else Vector3.zero)
			for i, c in candles do
				local g = pop((t - 1.45 - i * 0.05) / 0.15)
				local q = i / 4 * 2 * pi + 0.78
				local at = foot * cf(cos(q) * r * 0.32, (3 * h + 0.35) * u, sin(q) * r * 0.32)
				put(c[1], at * turn(0, 0, HALF), V(0.7, 0.16, 0.16) * g * u)
				put(c[2], at * cf(0, 0.5 * u, 0), V(0.2, 0.34 + 0.08 * sin(t * 23 + i), 0.2) * g * u)
			end
		end
	end },
	upload = { dur = 2.5, text = "Отправлен в облако", make = function(x, d, who) -- сканер прошёл снизу вверх, и он улетел квадратиками; сверху полоска загрузки
		local a, u, last, off = d.A[who], d.u, 0, false
		local color = hex("#59e0ff")
		local plate, bar, fill, cubes = x.bit("box", V(1, 1, 1), color, M.Neon, 0.25), x.bit("box", V(1, 1, 1), hex("#0d1a1c")), x.bit("box", V(1, 1, 1), hex("#8cf07a"), M.Neon), {}
		for i = 1, Kit.n(16) do
			cubes[i] = x.bit("box", V(1, 1, 1), if i % 3 == 0 then WHITE elseif i % 3 == 1 then color else hex("#2f7cff"), M.Neon)
		end
		Puppet.play(a.P, "stun", { hold = true, speed = 0.3 })
		Puppet.mood(a.P, "scared")
		Duel.sound(d, "glitch", 1.2, 0.8)
		return function(t: number, _: number, dt: number)
			local q = math.clamp((t - 0.2) / 1.5, 0, 1)
			local step = math.floor(q * 14) / 14 -- рывками, как настоящая загрузка
			local w = (a.r * 2 + 0.9) * u
			local foot = spot(d, who, 0, 0, 0)
			if q < 1 then
				hold(d, who, spot(d, who, 0, a.h * (0.5 + step * 0.5), 0) * cf(sin(t * 60) * 0.06 * u, 0, 0), math.max(0.05, 1 - step), dt)
			elseif not off then
				off = true
				gone(a.P, dt)
				Duel.sound(d, "chime", 1.5, 1)
				wink(d, (foot * cf(0, (a.h + 2.2) * u, 0)).Position)
			end
			d.fx.focus = { (foot * cf(0, a.h * 0.6 * u, 0)).Position }
			put(plate, foot * cf(0, step * a.h * u, 0), if q < 1 then V(w, 0.09 * u, w) else Vector3.zero)
			local e = pop(t / 0.2) * out(t, 2.4, 0.2)
			local over = foot * cf(0, (a.h + 1.1) * u, 0.4 * u)
			put(bar, over, V(3.2, 0.5, 0.12) * e * u)
			local long = 3 * math.max(0.03, step)
			put(fill, over * cf((long - 3) * 0.5 * u, 0, 0.08 * u), V(long, 0.32, 0.12) * e * u)
			for i, b in cubes do
				local s = (t * 1.1 + i * 0.173) % 1
				local from = (i * 0.37) % 1 - 0.5
				local jump = math.floor(s * 9) / 9
				put(b, foot * cf(from * w, (step * a.h + jump * 5) * u, (i % 3 - 1) * 0.3 * w), if q > 0.02 and t < 2.1 then Vector3.one * (0.42 - 0.3 * jump) * u else Vector3.zero)
			end
			if t - last > 0.16 and q < 1 then
				last = t
				Duel.sound(d, "tick", 1 + step, 0.5)
			end
		end
	end },
	mob = { dur = 2.6, text = "Унесли всей толпой", make = function(x, d, who) -- набежали двойники победителя, подняли над головой и унесли
		local a, u = d.A[who], d.u
		local b = d.A[3 - who]
		local crew = {}
		for i = 1, if Pool.small then 2 else 3 do
			local P = Puppet.new(b.f, u * 0.8, d.folder)
			Lite.cut(P, if Pool.small then 14 else 22)
			crew[i] = P
		end
		x.done = function()
			for _, P in crew do
				Puppet.destroy(P)
			end
		end
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.3 })
		Duel.sound(d, "pop", 0.8, 1)
		return function(t: number, _: number, dt: number)
			local come, lift, go = smooth(t / 0.55), smooth((t - 0.55) / 0.3), math.clamp((t - 0.95) / 1.5, 0, 1)
			local far = 13 * go * go
			local bob = math.abs(sin(t * 13)) * 0.22
			local high = math.min(3.2, b.h * 0.8) * 0.95
			for i, P in crew do
				local n = i - (#crew + 1) / 2
				local dx = n * math.max(1.1, a.h * 0.32)
				local from = -5.5 - i * 1.2
				local at = spot(d, who, from + (dx - from) * come + far, bob, (i % 2 * 0.5 - 0.25) + far * -0.35)
				Puppet.move(P, 2)
				if t > 0.5 and not P.act then
					Puppet.play(P, "born", { hold = true, speed = 0.05, fade = 0.1 })
				end
				Puppet.step(P, at * turn(0, a.side * HALF * (if d.cam > 0 then 1 else -1), 0), dt)
			end
			local c = spot(d, who, far, a.h * 0.5 * (1 - lift) + (high + a.r + bob) * lift, far * -0.35) * turn(0, 0, -a.side * HALF * lift + sin(t * 13) * 0.08 * lift)
			hold(d, who, c, 1, dt)
			if t > 2.2 then
				d.fx.focus = nil
			end
		end
	end },
}
return SCENES
