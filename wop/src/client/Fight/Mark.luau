--!strict
-- След удара стихией и польза вещи (событие effect): видно по самому бойцу, подпись только называет.
-- Лёд, ток, корни, огонь и яд держатся на бойце, пока действуют по ядру; остальное — короткая сценка.
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Puppet = require("../Puppet") :: any
local State = require("../State")
local Strikes = require("./Strikes")

type D = Duel.Duel
type Look = (x: Acts.Act, d: D, who: number, by: number, el: string) -> (t: number, k: number) -> ()
local Mark = {}
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, at, HALF = CFrame.new, CFrame.Angles, Extras.at, math.pi / 2
local GOLD = Color3.fromHex("#ffd23c")
local FULL, THIN = 0.1, 0.55 -- прозрачность вспышки удара и нашей окраски
local LEAST = 2.2 -- столько секунд след виден в любом случае

-- Окрасить бойца целиком. Белую вспышку удара не перебиваем: у Puppet одна подсветка на всё.
local function tint(d: D, who: number, color: Color3, thin: number?)
	local P = d.A[who].P
	local glow = P.glow
	if d.A[who].gone or glow and glow.Enabled and glow.FillTransparency == FULL then
		return
	end
	Puppet.flash(P, color)
	P.glow.FillTransparency = thin or THIN
end
-- действует ли ещё след: огонь и яд догорают, остальные держатся до конца следующей стычки
local function lasts(d: D, who: number, key: string): boolean
	local me = d.F.who[who]
	if key == "fire" or key == "poison" then
		return me.burn ~= nil and me.burn.el == key
	end
	return (me.at[key] or 0) >= d.F.clash
end
-- точка на теле: a — угол вокруг, y — доля роста, out — на сколько снаружи
local function skin(d: D, who: number, a: number, y: number, out: number): CFrame
	local r = (d.A[who].r * 0.85 + out)
	return at(d, who, math.cos(a) * r, d.A[who].h * y, math.sin(a) * r * 0.8) * turn(0, -a, 0)
end

local STAY: { [string]: Look } = {
	ice = function(x, d, who) -- глыба льда, потом сосульки и наледь у ног
		local a, u, color = d.A[who], d.u, Fx.color("ice")
		local block, spikes = x.bit("box", V(1, 1, 1), color, M.Glass, 0.45), {}
		for i = 1, 12 do
			spikes[i] = x.bit("wedge", V(1, 1, 1), if i % 3 == 0 then WHITE else color, M.Ice)
		end
		local broke = false
		return function(t: number, k: number)
			local grow = math.clamp(t / 0.16, 0, 1)
			local w = if broke then 0.02 else (a.r * 2 + 0.7) * u * grow
			if t > 1.15 and not broke then
				broke = true
				Fx.throw(Fx.chip("wedge", M.Ice, V(0.35, 0.35, 0.35), { grav = 24, up = 8, speed = 8, life = 0.8 }), Duel.body(d, who, 0.5), V(0, 1, 0), 14, color, u)
				Duel.sound(d, "ice", 1.3, 0.8)
				Puppet.shake(a.P, 0.7)
			end
			Acts.size(block, V(w, (a.h + 0.5) * u * grow, w))
			Acts.move(block, at(d, who, 0, a.h / 2, 0))
			for i, b in spikes do
				local low = i <= 7 -- наледь у ног, остальные висят на плечах
				local s = (if low then 0.75 + i % 3 * 0.25 else 0.6) * u * grow * k
				Acts.size(b, V(0.4 * u * k + 0.02, s + 0.02, 0.4 * u * k + 0.02))
				Acts.move(b, if low then skin(d, who, i * 0.9, 0, 0.25) * cf(0, s * 0.45, 0) else skin(d, who, i * 1.35, 0.74, 0.05) * cf(0, -s * 0.4, 0) * turn(math.pi, 0, 0))
			end
			tint(d, who, color, 0.4)
		end
	end,
	fire = function(x, d, who) -- языки пламени, узкие кверху: рыжий снаружи, жёлтый внутри
		local u, puff = d.u, 0
		local tongues = {}
		for i = 1, 13 do
			local inner = i > 8 -- внутренний язычок стоит в одном из внешних
			local color = Color3.fromHex(if inner then "#ffe066" elseif i % 2 == 0 then "#ff5a1f" else "#ff8a24")
			tongues[i] = { x.bit("wedge", V(1, 1, 1), color, M.Neon), x.bit("wedge", V(1, 1, 1), color, M.Neon), x.bit("ball", V(1, 1, 1), color, M.Neon) }
		end
		return function(t: number, k: number)
			for i, pair in tongues do
				local inner = i > 8
				local n = if inner then i - 8 else i
				local lick = 0.78 + 0.22 * math.sin(t * 12 + n * 2.3)
				local h = (1.2 + n % 3 * 0.45) * lick * (if inner then 0.55 else 1) * u * k * math.min(1, t * 5)
				local w = (if inner then 0.3 else 0.58) * u * k
				-- по кругу: у ног, на поясе, на плечах и на макушке
				local base = skin(d, who, n * 2.4, (n % 4) * 0.27, 0.06).Position
				local root = CFrame.new(base) * at(d, who, 0, 0, 0).Rotation * turn(0, 0, math.sin(t * 7 + n * 1.7) * 0.2) * cf(0, h / 2 + w / 2, if inner then 0.3 * u else 0)
				-- капля: шар снизу, на нём два клина спинами — острый верх
				Acts.size(pair[3], V(w, w, w) + V(0.02, 0.02, 0.02))
				Acts.move(pair[3], root * cf(0, -h / 2, 0))
				for side = 1, 2 do
					local b, s = pair[side], if side == 1 then 1 else -1
					Acts.size(b, V(w * 0.55 + 0.02, h + 0.02, w / 2 + 0.02))
					Acts.move(b, root * cf(s * w / 4, 0, 0) * turn(0, -s * HALF, 0))
				end
			end
			if t - puff > 0.3 then
				puff = t
				Fx.puff(Duel.body(d, who, 1.05), 2, Color3.fromHex("#4a4038"), u, 0.8, 0.7)
				Fx.throw(Fx.chip("box", M.Neon, V(0.1, 0.1, 0.1), { grav = -5, up = 3, speed = 1.5, life = 0.7 }), Duel.body(d, who, 0.6), V(0, 1, 0), 2, Color3.fromHex("#ffb03a"), u)
			end
			tint(d, who, Fx.color("fire"), 0.62 + math.sin(t * 9) * 0.1)
		end
	end,
	poison = function(x, d, who) -- позеленел, пузыри поднимаются, под ногами лужа
		local u, list = d.u, {}
		local pool = x.bit("cyl", V(0.1, 1, 1), Fx.color("poison"), M.SmoothPlastic, 0.15)
		for i = 1, 12 do
			list[i] = x.bit("ball", V(1, 1, 1), if i % 3 == 0 then Color3.fromHex("#d9ff7a") else Fx.color("poison"), M.SmoothPlastic, 0.15)
		end
		return function(t: number, k: number)
			local w = (d.A[who].r * 2 + 1.5) * u * math.min(1, t * 3) * k + 0.02
			Acts.size(pool, V(0.1 * u, w, w))
			Acts.move(pool, at(d, who, 0, 0.05 - d.A[who].y - d.A[who].lift, 0) * turn(0, 0, HALF))
			for i, b in list do
				local q = (t * 0.8 + i * 0.31) % 1
				local s = (0.25 + i % 3 * 0.14) * u * k * math.min(1, q * 5, (1 - q) * 9) + 0.02
				Acts.size(b, V(s, s, s))
				Acts.move(b, skin(d, who, i * 2.4 + math.sin(t * 3 + i) * 0.2, q * 1.25, 0.2))
			end
			tint(d, who, Fx.color("poison"), 0.45)
		end
	end,
	electric = function(x, d, who) -- дёргает рывками, по телу бегут разряды
		local u, n = d.u, 0
		return function(t: number)
			if t < n * 0.24 then
				return
			end
			n += 1
			local a = n * 2.4
			for i = 0, 1 do
				Fx.bolt(skin(d, who, a + i * 2.6, 0.95, 0.35).Position, skin(d, who, a + i * 2.6 + 1.6, 0.1, 0.35).Position, GOLD, 0.17 * u, 0.22)
			end
			if n % 2 == 1 then
				tint(d, who, GOLD, 0.25)
				Puppet.shake(d.A[who].P, 0.9)
				Puppet.squash(d.A[who].P, 0.3)
			end
			if n % 3 == 1 then
				Duel.sound(d, "electric", 1.4, if n < 6 then 0.6 else 0.25)
			end
		end
	end,
	nature = function(x, d, who) -- корни вырастают из пола и обвивают ноги
		local a, u, vines, leaves = d.A[who], d.u, {}, {}
		for i = 1, 24 do
			vines[i] = x.bit("box", V(1, 1, 1), Color3.fromHex(if i % 2 == 0 then "#6fae35" else "#8a5f35"), M.Wood)
		end
		for i = 1, 6 do
			leaves[i] = x.bit("wedge", V(0.5, 0.12, 0.3) * u, Fx.color("nature"))
		end
		local function place(i: number, q: number): CFrame -- два витка вокруг ног и пояса
			return skin(d, who, q * 11 + (i % 2) * math.pi, q * 0.8, 0.3 - q * 0.1)
		end
		return function(t: number, k: number)
			local up = math.clamp(t / 0.45, 0, 1) * k
			for i, b in vines do
				local q = (i - 1) // 2 / 12
				local p, n = place(i, q), place(i, q + 1 / 12)
				local s = if q <= up then 1 else 0
				Acts.size(b, V(0.36 * u * s + 0.02, 0.36 * u * s + 0.02, ((n.Position - p.Position).Magnitude + 0.12 * u) * s + 0.02))
				Acts.move(b, CFrame.lookAt(p.Position:Lerp(n.Position, 0.5), n.Position))
			end
			for i, b in leaves do
				local q = i / 7
				Acts.size(b, V(0.8, 0.2, 0.5) * u * (if q <= up then 1 else 0) + V(0.02, 0.02, 0.02))
				Acts.move(b, place(i, q) * cf(0.25 * u, 0.15 * u, 0) * turn(0, i, 0.5))
			end
			a.busy = math.max(a.busy, if t < 0.6 then 0.1 else 0) -- рванулся и не смог
		end
	end,
}

-- короткие сценки: сколько секунд и что происходит
local ONCE: { [string]: { dur: number, look: Look } } = {
	water = { dur = 1.7, look = function(x, d, who) -- волна сверху смывает жёлтую шкалу
		local a, u, drops, gold = d.A[who], d.u, {}, {}
		for i = 1, 16 do
			drops[i] = x.bit("ball", V(1, 1, 1), if i % 4 == 0 then WHITE else Fx.color("water"), M.SmoothPlastic, 0.15)
		end
		for i = 1, 7 do
			gold[i] = x.bit("box", V(0.5, 0.2, 0.2) * u, GOLD, M.Neon)
		end
		return function(t: number)
			for i, b in drops do
				local q = math.clamp(t * 1.5 - i % 4 * 0.12, 0, 1)
				local s = (0.9 + i % 3 * 0.3) * u * math.clamp(t * 6, 0, 1) * math.clamp((1.7 - t) / 0.5, 0, 1) + 0.02
				Acts.size(b, V(s, s, s))
				-- падает с макушки и растекается по полу
				Acts.move(b, skin(d, who, i * 2.4, math.max(0.04, 1.35 - q * 1.6), math.max(0, q - 0.75) * 7))
			end
			for i, b in gold do
				local q = math.clamp(t / 1.5, 0, 1)
				Acts.size(b, V(0.55, 0.22, 0.22) * u * (1 - q) + V(0.02, 0.02, 0.02))
				Acts.move(b, at(d, who, -1 - q * (2 + i * 0.5), a.h * 0.7 + math.sin(q * 3) * 1.4 - q * a.h * 0.6, (i - 4) * 0.35) * turn(t * 6, i, t * 4))
			end
			tint(d, who, Fx.color("water"), 0.55)
		end
	end },
	wind = { dur = 1.8, look = function(x, d, who) -- закрученный вихрь: две ленты винтом, шире кверху, и мусор внутри
		local u, tape, dust = d.u, {}, {}
		for i = 1, 28 do
			tape[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then WHITE else Fx.color("wind"), M.SmoothPlastic, 0.12)
		end
		for i = 1, 8 do
			dust[i] = x.bit(if i % 2 == 0 then "wedge" else "ball", V(1, 1, 1), if i % 3 == 0 then GOLD else Color3.fromHex("#c9b79c"), M.SmoothPlastic)
		end
		return function(t: number, k: number)
			local a = d.A[who]
			for i, b in tape do
				local y = math.floor((i - 1) / 2) / 13
				local out = 0.15 + y * 1.25
				local wide = (a.r + out) * 0.62 * u * k + 0.02
				Acts.size(b, V(0.1 * u * k + 0.02, (0.24 + y * 0.2) * u * k + 0.02, wide))
				Acts.move(b, skin(d, who, y * 7.5 + i % 2 * math.pi - t * 12, y * 1.2, out) * turn(0.2, 0, -0.35))
			end
			for i, b in dust do
				local y = (i / 8 + t * 0.7) % 1
				local s = (0.18 + i % 3 * 0.07) * u * k + 0.02
				Acts.size(b, V(s, s, s))
				Acts.move(b, skin(d, who, i * 2.2 - t * 15, y * 1.2, 0.5 + y * 1.3) * turn(t * 9, i, 0))
			end
		end
	end },
	metal = { dur = 2.4, look = function(x, d, who) -- болты ввинчиваются со всех сторон, осколки стали отлетают
		local a, u, bolts, shards, shut = d.A[who], d.u, {}, {}, false
		for i = 1, 8 do
			shards[i] = x.bit("wedge", V(1, 1, 1), Color3.fromHex(if i % 2 == 0 then "#c3ccd4" else "#7f8b96"), M.Metal)
		end
		for i = 1, 9 do
			local steel = Color3.fromHex(if i % 2 == 0 then "#aab4bd" else "#dfe6ea")
			bolts[i] = { x.bit("cyl", V(1, 1, 1), steel, M.Metal), x.bit("cyl", V(1, 1, 1), Color3.fromHex("#6d7883"), M.Metal), x.bit("box", V(1, 1, 1), Color3.fromHex("#3a4049"), M.Metal) }
		end
		return function(t: number, k: number)
			local q = math.clamp(t / 0.36, 0, 1) ^ 2
			if q >= 1 and not shut then
				shut = true
				Duel.sound(d, "hit_metal", 0.8, 0.9)
				Puppet.squash(a.P, 0.6)
				Fx.star(Duel.body(d, who, 0.55), WHITE, 2 * u, 8)
				Fx.throw(Fx.chip("wedge", M.Metal, V(0.3, 0.5, 0.36), { grav = 24, up = 7, speed = 8, life = 1, spin = 9 }), Duel.body(d, who, 0.6), V(0, 1, 0), 14, Color3.fromHex("#c3ccd4"), u)
			end
			for i, b in shards do -- рваные осколки торчат между болтами
				local s = u * k
				Acts.size(b, V(0.22 * s, (0.9 + i % 3 * 0.3) * s, 0.5 * s) + V(0.02, 0.02, 0.02))
				Acts.move(b, skin(d, who, i * 2.4 + 1.1, 0.16 + (i % 5) * 0.17, 0.1 + (1 - q) * 3) * turn(0, 0, -1.1 - i % 2 * 0.5))
			end
			for i, b in bolts do
				local s = u * k
				-- шляпка наружу, ножка в теле, на шляпке шлиц
				local root = skin(d, who, i * 2.4, 0.22 + (i % 4) * 0.21, 0.02 + (1 - q) * 4) * turn(t * 16 * (1 - q), 0, 0)
				Acts.size(b[1], V(0.22 * s, 0.56 * s, 0.56 * s) + V(0.02, 0.02, 0.02))
				Acts.move(b[1], root * cf(0.12 * u, 0, 0))
				Acts.size(b[2], V(0.7 * s, 0.24 * s, 0.24 * s) + V(0.02, 0.02, 0.02))
				Acts.move(b[2], root * cf(-0.3 * u, 0, 0))
				Acts.size(b[3], V(0.1 * s, 0.44 * s, 0.1 * s) + V(0.02, 0.02, 0.02))
				Acts.move(b[3], root * cf(0.21 * u, 0, 0))
			end
		end
	end },
	light = { dur = 1.9, look = function(x, d, who) -- столб света и нимб
		local a, u = d.A[who], d.u
		local beam, halo = x.bit("cyl", V(1, 1, 1), Fx.color("light"), M.Neon, 0.72), x.bit("ring", V(1, 1, 1), GOLD, M.Neon)
		local list = {}
		for i = 1, 8 do
			list[i] = { x.bit("box", V(1, 1, 1), Fx.color("light"), M.Neon), x.bit("box", V(1, 1, 1), Fx.color("light"), M.Neon) }
		end
		return function(t: number, k: number)
			local w = (a.r * 2 + 1) * u * k + 0.02
			Acts.size(beam, V(9 * u, w, w))
			Acts.move(beam, at(d, who, 0, 4.5 - a.y - a.lift, 0) * turn(0, 0, HALF))
			Acts.size(halo, V(1.7 * u * k + 0.02, 1.7 * u * k + 0.02, 0.35 * u))
			Acts.move(halo, at(d, who, 0, a.h + 0.1 + math.sin(t * 4) * 0.08, 0) * turn(HALF, 0, 0))
			for i, c in list do -- плюсики лечения
				local q = (t * 0.8 + i * 0.29) % 1
				local s, p = 0.55 * u * k * math.min(1, (1 - q) * 4), skin(d, who, i * 2.4, q * 1.1, 0.35)
				p = CFrame.new(p.Position) * at(d, who, 0, 0, 0).Rotation
				Acts.size(c[1], V(s, s * 0.32, s * 0.32) + V(0.02, 0.02, 0.02))
				Acts.size(c[2], V(s * 0.32, s, s * 0.32) + V(0.02, 0.02, 0.02))
				Acts.move(c[1], p)
				Acts.move(c[2], p)
			end
		end
	end },
	dark = { dur = 1.8, look = function(x, d, who, by) -- тьма вытягивает силы и несёт их хозяину
		local u, list = d.u, {}
		for i = 1, 16 do
			list[i] = x.bit("ball", V(1, 1, 1), Color3.fromHex(if i % 3 == 0 then "#ff5f7a" elseif i % 3 == 1 then "#2a1840" else "#7a4fc0"), if i % 3 == 1 then M.SmoothPlastic else M.Neon)
		end
		return function(t: number, k: number)
			local from, to = Duel.body(d, who, 0.55), Duel.body(d, by, 0.6)
			for i, b in list do
				local q = (t * 1.1 + i / 16) % 1
				local s = (0.35 + math.sin(q * math.pi) * 0.55) * u * k + 0.02
				Acts.size(b, V(s, s, s))
				Acts.move(b, cf(from:Lerp(to, q) + V(0, math.sin(q * math.pi) * (1.2 + i % 4 * 0.45) + math.sin(t * 8 + i) * 0.15, 0) * u))
			end
			tint(d, who, Color3.fromHex("#3a1f66"), 0.25)
		end
	end },
	edge = { dur = 0.75, look = function(x, d, who) -- два широких росчерка крест-накрест
		local u, cuts = d.u, {}
		for i = 1, 2 do
			cuts[i] = { x.bit("box", V(1, 1, 1), GOLD, M.Neon), x.bit("box", V(1, 1, 1), WHITE, M.Neon) }
		end
		local n = 0
		return function(t: number)
			for i, c in cuts do
				local k = math.clamp((t - (i - 1) * 0.14) / 0.09, 0, 1) * math.clamp((0.75 - t) / 0.25, 0, 1)
				if k > 0 and n < i then
					n = i
					Duel.sound(d, "tear", 1 + i * 0.2, 0.9)
					Duel.punch(d, V(if i == 1 then 0.6 else -0.6, 0, 0), 0.6)
				end
				local mid = at(d, who, 0, d.A[who].h * 0.55, d.A[who].r + 0.5) * turn(0, 0, if i == 1 then 0.75 else -0.75)
				for j = 1, 2 do
					Acts.move(c[j], mid * cf(0, 0, j * 0.1 * u))
					Acts.size(c[j], V(0.02, 0.02, 0.02) + V(4.6 - j * 0.6, 0.5 - j * 0.14, 0.2) * u * k)
				end
			end
		end
	end },
	volley = { dur = 0.95, look = function(_, d, who, by, el) -- очередь из вещи, враг вздрагивает от каждого
		local n = 0
		return function(t: number)
			if n < 5 and t > n * 0.13 then
				n += 1
				local far = Duel.body(d, by, 0.6)
				Strikes.shot("shot", el, far, function()
					return Duel.body(d, who, 0.35 + n * 0.08)
				end, 0.18, d.u, { seed = n })
				Fx.star(far:Lerp(Duel.body(d, who, 0.6), 0.12), GOLD, 1.3 * d.u, 6)
				Duel.sound(d, "shot", 1 + n * 0.05, 0.7)
				Duel.cue(d, 0.18, function()
					Puppet.shake(d.A[who].P, 0.7)
					Fx.star(Duel.body(d, who, 0.35 + n * 0.08), WHITE, 1.1 * d.u, 6)
				end)
			end
		end
	end },
}
Mark.stay, Mark.once = STAY, ONCE

function Mark.show(d: D, who: number, v: any)
	local slot = `mark{v.key}{who}`
	local stay, once = STAY[v.key], ONCE[v.key]
	if not (stay or once) or d.A[who].gone or d.hud[who].hp <= 0 then
		return
	end
	Duel.caption(d, State.tr(v.text), Fx.color(v.el):Lerp(WHITE, if v.el == "dark" then 0.5 else 0.15)) -- тёмный цвет на арене не читается
	if not d.near then
		return
	end
	Acts.stop(d.fx[slot])
	if once then
		if v.key ~= "edge" and v.key ~= "volley" and v.key ~= "metal" then
			Duel.sound(d, v.key, nil, 0.8)
		end
		d.fx[slot] = Acts.add(d, once.dur, function(x)
			local step = once.look(x, d, who, v.by, v.el)
			return function(t: number)
				if not d.A[who].gone then
					step(t, Acts.env(t, once.dur))
				end
			end
		end)
		return
	end
	Duel.sound(d, v.key, nil, 0.8)
	local act: Acts.Act
	act = Acts.add(d, math.huge, function(x)
		local step, left = stay(x, d, who, v.by, v.el), 0.35
		return function(t: number, _: number, dt: number)
			if d.A[who].gone or d.hud[who].hp <= 0 or t > LEAST and not lasts(d, who, v.key) then
				left -= dt
			end
			step(t, math.clamp(left / 0.35, 0, 1))
			if left <= 0 then
				act.dur = t -- сценка сама уйдёт на следующем шаге
			end
		end
	end)
	d.fx[slot] = act
end

return Mark
