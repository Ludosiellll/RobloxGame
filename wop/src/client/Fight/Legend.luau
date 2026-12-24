--!strict
-- Легендарный приём: 2,5 секунды своей сцены. Свет гаснет, камера у лица. Первый приём показывает, кто дерётся (Bodies),
-- повторный короче, и в нём вокруг бойца собирается стихия.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Bodies = require("./Bodies")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Play = require("./Play")
local Puppet = require("../Puppet") :: any
local Sound = require("../Sound")

type D = Duel.Duel
type Scene = (a: Acts.Act, at: CFrame, u: number, dur: number, color: Color3) -> (t: number, k: number, dt: number) -> ()
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn = CFrame.new, CFrame.Angles
local function hex(s: string): Color3
	return Color3.fromHex(s)
end
-- at: место бойца, +Z к камере; высота считается от настила
local function around(n: number, r: number, i: number, more: number?): (number, number)
	local a = i / n * math.pi * 2 + (more or 0)
	return math.cos(a) * r, math.sin(a) * r
end

local SCENE: { [string]: Scene } = {
	fire = function(a, at, u, dur, color) -- языки пламени: тёмный край, рыжая середина, светлая сердцевина
		local tones = { hex("#d8321c"), color, hex("#fff0a8") }
		local list = {}
		for i = 1, 9 do
			local tongue = {}
			for k, tone in tones do
				tongue[k] = { a.bit("wedge", V(1, 1, 1), tone, M.Neon), a.bit("wedge", V(1, 1, 1), tone, M.Neon) }
			end
			list[i] = tongue
		end
		return function(t: number)
			for i, tongue in list do
				local x, z = around(9, 2.3 * u, i, 0.35)
				local grow = Acts.env(t - i * 0.05, dur - 0.05, 0.3) * (if z > 0.3 * u then 0.34 else 1) * u
				local lick = math.sin(t * 13 + i * 2.1)
				local base = at * cf(x, 0, z) * turn(0, 0, -x / u * 0.07 + lick * 0.13 + (i % 3 - 1) * 0.16)
				for k, pair in tongue do
					local h = (2.9 + (i * 5 % 4) * 0.5 + math.sin(t * 19 + i + k) * 0.35) * (1.18 - k * 0.27) * grow
					local w = (1.15 - k * 0.26) * grow
					for n, b in pair do -- две половины разной ширины: язык острый и кривой
						local side = n * 2 - 3
						local wide = w * (if n == 1 then 0.42 else 0.75)
						Acts.size(b, V(math.max(0.05, (0.36 + k * 0.05) * grow), math.max(0.05, h), math.max(0.05, wide)))
						Acts.move(b, base * cf(side * wide / 2, h / 2, 0) * turn(0, side * -math.pi / 2, 0))
					end
				end
			end
		end
	end,
	water = function(a, at, u, dur, color) -- за спиной поднимается волна
		local drops = {}
		for i = 1, 15 do
			drops[i] = a.bit("ball", V(1, 1, 1), if i % 3 == 0 then hex("#eaf8ff") else color, if i % 3 == 0 then M.SmoothPlastic else M.Glass, if i % 3 == 0 then 0 else 0.15)
		end
		return function(t: number)
			for i, b in drops do
				local x = ((i - 1) / 14 - 0.5) * 9 * u
				local h = Acts.env(t - math.abs(i - 8) * 0.03, dur, 0.5) * (3.6 + math.sin(t * 5 + i * 0.8) * 0.5) * u
				local w = (1.5 + (i % 3) * 0.3) * u
				Acts.size(b, V(w, w, w))
				Acts.move(b, at * cf(x, h - w * 0.5 + (if i % 3 == 0 then 0.7 * u else 0), -2.4 * u + math.sin(t * 4 + i) * 0.2 * u))
			end
		end
	end,
	ice = function(a, at, u, dur, color) -- ледяная корона растёт из пола
		local list = {}
		for i = 1, 11 do
			list[i] = a.bit("wedge", V(1, 1, 1), if i % 2 == 0 then color else hex("#eefbff"), M.Ice, 0.1)
		end
		return function(t: number)
			for i, b in list do
				local x, z = around(11, 2.5 * u, i)
				local k = math.clamp((t - i * 0.06) / 0.14, 0, 1) * Acts.env(t, dur, 0.2)
				local h = (2 + (i * 7 % 5) * 0.5) * (if z > 0.4 * u then 0.36 else 1.25) * u * k -- спереди низкие: бойца видно
				Acts.size(b, V(0.5 * u, math.max(0.05, h), 0.8 * u))
				Acts.move(b, at * cf(x, h * 0.42, z) * turn(0, -i / 11 * math.pi * 2 - math.pi / 2, 0) * turn(-0.35, 0, 0))
			end
		end
	end,
	electric = function(a, at, u, dur, color) -- туча и молнии в бойца
		local cloud, next = {}, 0.3
		for i = 1, 7 do
			cloud[i] = a.bit("ball", V(1, 1, 1), hex(if i % 2 == 0 then "#4a505c" else "#5d6472"))
		end
		return function(t: number)
			for i, b in cloud do
				local w = (1.5 + (i % 3) * 0.5) * u * Acts.env(t, dur, 0.3)
				Acts.size(b, V(w, w, w))
				Acts.move(b, at * cf((i - 4) * 0.8 * u, (4.7 + (i % 2) * 0.3 + math.sin(t * 2 + i) * 0.1) * u, 0))
			end
			if t > next and t < dur - 0.2 then
				next = t + 0.24
				local p = at.Position + V(0, 2.4 * u, 0)
				Fx.bolt((at * cf(math.sin(t * 40) * 2 * u, 4.6 * u, 0)).Position, p, color, 0.16 * u, 0.16)
				Fx.light(p, color, 3, 12 * u, 0.12)
				Duel.sound(a.d, "electric", 1 + math.sin(t * 9) * 0.1, 0.6)
			end
		end
	end,
	nature = function(a, at, u, dur, color) -- стебли и цветы
		local list = {}
		for i = 1, 6 do
			list[i] = { a.bit("cyl", V(1, 1, 1), hex("#3f7d34")), a.bit("ball", V(1, 1, 1), hex(if i % 2 == 0 then "#ff8fc0" else "#ffd23c")), a.bit("wedge", V(1, 1, 1), color) }
		end
		return function(t: number)
			for i, c in list do
				local x, z = around(6, 2.4 * u, i, 0.4)
				local h = math.max(0.06, Acts.env(t - i * 0.07, dur, 0.4) * (2.6 + (i % 3) * 0.7) * (if z > 0.4 * u then 0.4 else 1.2) * u)
				local lean = turn(0, 0, math.sin(t * 3 + i) * 0.12)
				local base = at * cf(x, 0, z - 0.4 * u) * lean
				Acts.size(c[1], V(h, 0.26 * u, 0.26 * u))
				Acts.move(c[1], base * cf(0, h / 2, 0) * turn(0, 0, math.pi / 2))
				local w = math.min(1, h / (2 * u)) * u
				Acts.size(c[2], V(w, w, w))
				Acts.move(c[2], base * cf(0, h + w * 0.2, 0))
				Acts.size(c[3], V(w * 1.1, 0.08 * u, w * 0.5))
				Acts.move(c[3], base * cf(0.4 * u, h * 0.55, 0) * turn(0, t, 0.4))
			end
		end
	end,
	metal = function(a, at, u, dur) -- клинки висят веером и целятся
		local list = {}
		for i = 1, 9 do
			list[i] = { a.bit("box", V(0.22, 1.7, 0.08) * u, hex("#cfd8df"), M.Metal), a.bit("wedge", V(0.08, 0.4, 0.22) * u, hex("#cfd8df"), M.Metal), a.bit("box", V(0.42, 0.14, 0.16) * u, hex("#ffb02e"), M.Metal) }
		end
		return function(t: number)
			local k = Acts.env(t, dur, 0.3)
			for i, c in list do
				local s = (i - 5) / 4
				local base = at * cf(0, (1.2 + k * 0.9) * u, -1.5 * u) * turn(0, 0, -s * 1.25 * k) * cf(0, 1.9 * u * k, 0) * turn(0, (1 - k) * 8, 0)
				Acts.move(c[1], base)
				Acts.move(c[2], base * cf(0, 1.05 * u, 0) * turn(0, math.pi / 2, 0))
				Acts.move(c[3], base * cf(0, -0.85 * u, 0))
			end
		end
	end,
	dark = function(a, at, u, dur) -- затмение
		local sun, rim = a.bit("ball", V(1, 1, 1), hex("#0d0818")), a.bit("ring", V(1, 1, 1), hex("#c58bff"), M.Neon)
		local arms = {}
		for i = 1, 8 do
			arms[i] = a.bit("wedge", V(1, 1, 1), hex(if i % 2 == 0 then "#1e1430" else "#5a3a8c"))
		end
		return function(t: number)
			local k = Acts.env(t, dur, 0.5)
			local w = 3.4 * u * k
			Acts.size(sun, V(w, w, w))
			Acts.move(sun, at * cf(0, 3.6 * u, -2.6 * u))
			Acts.size(rim, V(w * 1.16, w * 1.16, 0.3 * u))
			Acts.move(rim, at * cf(0, 3.6 * u, -2.5 * u) * turn(0, 0, t))
			for i, b in arms do
				local x, z = around(8, 2.3 * u, i, -t)
				local h = (0.5 + math.abs(math.sin(t * 4 + i)) * (if z > 0 then 0.5 else 1.8)) * u * k + 0.05
				Acts.size(b, V(0.35 * u, h, 0.6 * u))
				Acts.move(b, at * cf(x, h / 2, z) * turn(0, -i / 8 * math.pi * 2 + t, math.sin(t * 5 + i) * 0.2))
			end
		end
	end,
	light = function(a, at, u, dur, color) -- лучи сходятся сверху
		local list = {}
		for i = 1, 6 do
			list[i] = a.bit("cyl", V(1, 1, 1), if i % 2 == 0 then WHITE else color, M.Neon, 0.35)
		end
		local ring = a.bit("ring", V(1, 1, 1), color, M.Neon)
		return function(t: number)
			local k = Acts.env(t, dur, 0.35)
			for i, b in list do
				local x, z = around(6, (3.4 - 2.6 * math.min(1, t / dur)) * u, i, t * 0.7)
				Acts.size(b, V(9 * u, 0.4 * u * k + 0.05, 0.4 * u * k + 0.05))
				Acts.move(b, at * cf(x, 4.5 * u, z) * turn(0, 0, math.pi / 2))
			end
			Acts.size(ring, V(2.4 * u * k, 2.4 * u * k, 0.4 * u))
			Acts.move(ring, at * cf(0, 4.2 * u, 0) * turn(math.pi / 2, 0, t * 2))
		end
	end,
	poison = function(a, at, u, dur, color) -- котёл пузырей
		local list = {}
		for i = 1, 16 do
			list[i] = a.bit("ball", V(1, 1, 1), if i % 4 == 0 then hex("#5b3f86") else color, M.Glass, 0.15)
		end
		return function(t: number)
			for i, b in list do
				local q = (t * 0.8 + i * 0.37) % 1
				local x, z = around(16, (1 + i % 3 * 0.8) * u, i * 5)
				local w = (0.3 + (i % 4) * 0.24) * u * math.sin(q * math.pi) * Acts.env(t, dur) + 0.05
				Acts.size(b, V(w, w, w))
				Acts.move(b, at * cf(x + math.sin(t * 6 + i) * 0.15 * u, q * 4.4 * u, z))
			end
		end
	end,
	wind = function(a, at, u, dur, color) -- смерч вокруг бойца
		local list = {}
		for i = 1, 18 do
			list[i] = a.bit("wedge", V(1, 1, 1), if i % 3 == 0 then WHITE else color)
		end
		return function(t: number)
			for i, b in list do
				local h = i / 18
				local x, z = around(18, (0.9 + h * 2.5) * u, i * 7, -t * (9 - h * 4))
				local long = (0.8 + h * 1.5) * u * Acts.env(t, dur, 0.3) + 0.05
				local p = at * V(x, h * 5 * u, z)
				local mid = at * V(0, h * 5 * u, 0)
				Acts.size(b, V(0.14 * u, 0.36 * u, long)) -- острый хвост тянется за полётом
				Acts.move(b, CFrame.lookAt(p, mid) * turn(0, math.pi / 2, 0))
			end
		end
	end,
	normal = function(a, at, u, dur) -- звёзды славы и прожекторы
		local stars, lamps = {}, {}
		for i = 1, 6 do
			stars[i] = a.thing("star", 0.9)
		end
		for i = 1, 2 do
			lamps[i] = a.bit("cyl", V(1, 1, 1), hex("#fff3c4"), M.Neon, 0.72)
		end
		return function(t: number)
			local k = Acts.env(t, dur, 0.3)
			for i, s in stars do
				local x, z = around(6, 2.5 * u, i, t * 2.4)
				Acts.put(s, at * cf(x, (2.6 + math.sin(t * 5 + i) * 0.4) * u, z) * turn(0, 0, t * 4), k)
			end
			for i, b in lamps do
				Acts.size(b, V(10 * u, 1.1 * u * k + 0.05, 1.1 * u * k + 0.05))
				Acts.move(b, at * cf(0, 1 * u, -0.6 * u) * turn(0, 0, (i * 2 - 3) * (0.55 + math.sin(t * 3) * 0.12)) * cf(0, 4.6 * u, 0) * turn(0, 0, math.pi / 2))
			end
		end
	end,
}

-- тело показывает характер: клип, звук и что делает само
local BODY: { [string]: { any } } = {
	biped = { "taunt", "charge", 1 }, beast = { "taunt", "roar", 1.05 }, dragon = { "taunt", "roar", 0.7 }, bird = { "taunt", "roar", 1.7 },
	serpent = { "taunt", "slide", 0.6 }, blob = { "cast", "burp", 0.8 }, machine = { "charge", "drone", 0.8 }, thing = { "dance", "boot", 1 },
}

Play.legend = function(d: D, who: number, v: any, dur: number)
	Duel.show(d, { t = 0, k = "legend", who = who, v = v })
	local a = d.A[who]
	if not d.near then
		return
	end
	local el = v.el or "normal"
	local color = Fx.color(el)
	local act = BODY[a.family] or BODY.biped
	Fx.tint(-0.2, 0.2, -0.25, nil, 10)
	Duel.look(d, "legend", who, dur)
	Sound.duck(0.35, dur)
	Sound.sting("rise")
	Duel.sound(d, "charge", nil, 0.8)
	Duel.sound(d, act[2], act[3], 0.9)
	Actor.play(a, act[1], { fade = 0.1 })
	Puppet.mood(a.P, "angry")
	a.busy, d.A[3 - who].busy = dur + 0.1, dur + 0.1
	Puppet.mood(d.A[3 - who].P, "scared")
	local float = a.float
	local at = d.cf * cf(a.x * d.u, 0, a.z * d.u) * (if d.cam > 0 then CFrame.identity else turn(0, math.pi, 0))
	Acts.add(d, dur, function(x)
		local move = if v.long then Bodies.scene(x, d, who, at, dur, el) else (SCENE[el] or SCENE.normal)(x, at, d.u, dur, color)
		local puff = 0
		return function(t: number, k: number, dt: number)
			move(t, k, dt)
			puff -= dt
			if puff <= 0 then
				puff = 0.16
				Puppet.squash(a.P, 0.25)
				Fx.element(el, Duel.body(d, who, 0.4), V(0, 1, 0), 0.4, d.u)
				Fx.light(Duel.body(d, who, 0.35), color, 3 + math.random(), 15 * d.u, 0.3) -- стихия светит на бойца и настил
			end
			-- раздувается к концу замаха
			Puppet.scale(a.P, 1 + math.min(1, t / dur) * (if a.family == "blob" then 0.45 else 0.22))
		end
	end).done = function()
		Fx.tint(0, 0, 0, nil, 5)
		a.float = float
		if not a.gone then
			Puppet.scale(a.P, 1)
		end
		Fx.light(Duel.body(d, who, 0.5), color, 5, 16 * d.u, 0.3)
	end
end

return { scenes = SCENE }
