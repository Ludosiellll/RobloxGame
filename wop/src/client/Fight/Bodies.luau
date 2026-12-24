--!strict
-- Первый легендарный приём показывает не только стихию, но и кто дерётся: у летуна раскрываются крылья, у гиганта трескается ринг.
-- Стихия красит детали и даёт им материал, поэтому восемь сцен у одиннадцати стихий выглядят по-разному.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Fx = require("../Fx")

type D = Duel.Duel
type A = Actor.Actor
-- at: место бойца, +Z к камере; toward: +1 — враг справа от зрителя
type Stand = { d: D, a: A, at: CFrame, u: number, dur: number, main: Color3, pale: Color3, mat: Enum.Material, toward: number }
type Scene = (x: Acts.Act, s: Stand) -> (t: number, k: number, dt: number) -> ()
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, HALF = CFrame.new, CFrame.Angles, math.pi / 2

local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local MAT: { [string]: Enum.Material } = {
	fire = M.Neon, electric = M.Neon, light = M.Neon, ice = M.Ice, water = M.Glass, poison = M.Glass, metal = M.Metal, nature = M.Grass, dark = M.Slate, wind = M.SmoothPlastic, normal = M.SmoothPlastic,
}
-- всплеск, когда деталь вырастает: чуть больше и назад
local function grow(k: number): number
	k = math.clamp(k, 0, 1)
	return 1 + 2.4 * (k - 1) ^ 3 + 1.4 * (k - 1) ^ 2
end
-- раз в заданные секунды сцены: топот, такт, щелчок
local function beats(list: { number }, fn: (n: number) -> ()): (t: number) -> ()
	local n = 0
	return function(t: number)
		while list[n + 1] and t >= list[n + 1] do
			n += 1
			fn(n)
		end
	end
end
local function thump(s: Stand, r: number, power: number)
	Fx.ring((s.at * cf(0, 0.1 * s.u, 0)).Position, s.main, r * s.u, 0.45)
	Duel.punch(s.d, V(0, -1, 0), power)
	Duel.sound(s.d, "boom", 0.9, 0.9)
end

local SCENE: { [string]: Scene } = {
	flyer = function(x, s) -- взлетает, за спиной раскрываются крылья во весь кадр
		local u = s.u
		local list = {}
		for i = 1, 14 do
			list[i] = x.bit("wedge", V(1, 1, 1), if i % 2 == 0 then s.main else s.pale, s.mat)
		end
		s.a.float = 1.5
		local gust = beats({ 0.05, 0.7, 1.3, 1.9 }, function(n)
			Duel.sound(s.d, "wind", 0.8 + n * 0.1, 0.8)
			Fx.ring((s.at * cf(0, 0.1 * u, 0)).Position, s.pale, 3 * u, 0.5)
		end)
		return function(t: number)
			gust(t)
			local open = grow((t - 0.15) / 0.35) * Acts.env(t, s.dur, 0.2)
			local flap = math.sin(t * 7) * 0.13
			for i, b in list do
				local side, n = i % 2 * 2 - 1, math.ceil(i / 2)
				local long = (1.7 + n * 0.36) * u * open + 0.05
				local lean = (0.35 + n * 0.23 + flap) * open
				Acts.size(b, V(0.12 * u, long, 0.62 * u))
				Acts.move(b, s.at * cf(side * 0.3 * u, (s.a.lift + s.a.h * 0.55) * u, -1 * u) * turn(0, 0, -side * lean) * cf(0, long / 2, -n * 0.03 * u) * turn(0, side * HALF, 0))
			end
		end
	end,
	paws = function(x, s) -- прыжок, и воздух рвут огромные следы когтей
		local u = s.u
		local CLAWS, PARTS = 3, 6 -- след: три когтя, каждый дугой из шести кусков, к концам тоньше
		local bank = {}
		for i = 1, 2 * CLAWS * PARTS do
			bank[i] = x.bit("box", V(1, 1, 1), s.main, M.Neon)
		end
		local WHEN, TILT, X = { 0.3, 0.95, 1.6 }, { 0.55, -0.55, 0.12 }, { -1.5, 1.5, 0 }
		local hop = beats(WHEN, function(n)
			Actor.go(s.a, s.a.x, s.a.z, 0.3, 0.9)
			Duel.sound(s.d, "tear", 0.7 + n * 0.12, 1)
			Duel.punch(s.d, V(if n % 2 == 0 then 0.6 else -0.6, 0.3, 0), 0.8)
		end)
		return function(t: number)
			hop(t)
			for i, b in bank do
				local pair, claw, part = (i - 1) // (CLAWS * PARTS) + 1, (i - 1) // PARTS % CLAWS - 1, (i - 1) % PARTS
				local set = if pair == 1 and t >= WHEN[3] then 3 else pair -- третий след берёт детали первого
				local k = math.clamp((t - WHEN[set]) / 0.05 - part * 0.5, 0, 1) * math.clamp((s.dur - t) / 0.2, 0, 1)
				local q = (part + 0.5) / PARTS * 2 - 1
				local bend = 0.42 * (1 - q * q)
				Acts.size(b, V((0.5 * (1 - q * q) + 0.08) * u * k + 0.02, 0.86 * u * k + 0.02, 0.12 * u))
				Acts.move(b, s.at * cf(X[set] * u, 2.7 * u, (-1.7 - set * 0.12) * u) * turn(0, 0, TILT[set]) * cf((claw * 0.95 + bend) * u, (-q * 2 + claw * -0.25) * u, 0) * turn(0, 0, -q * 0.4))
			end
		end
	end,
	human = function(x, s) -- за спиной вырастает боксёрская перчатка выше ринга и повторяет удар
		local u = s.u
		-- форма, место, размер, светлая ли
		local parts = {
			{ "ball", V(0, 0.35, 0), V(2.9, 2.9, 2.9) }, { "ball", V(0, -0.45, 0), V(2.5, 2.5, 2.5) }, { "ball", V(-1.25, -0.1, 0.75), V(1.35, 1.35, 1.35) }, { "ball", V(-1.05, 0.55, 1), V(1.1, 1.1, 1.1) },
			{ "cyl", V(0, -1.95, 0), V(1.3, 2.1, 2.1), true }, { "cyl", V(0, -2.65, 0), V(0.3, 2.35, 2.35) }, { "box", V(0, -1.95, 1.02), V(1.1, 0.16, 0.14) }, { "box", V(0, -1.6, 1.02), V(1.1, 0.16, 0.14) },
		} :: { { any } }
		local glove = {}
		for i, p in parts do
			glove[i] = x.bit(p[1], V(1, 1, 1), if p[4] then s.pale else s.main, if s.mat == M.Neon then M.SmoothPlastic else s.mat)
		end
		local hits = beats({ 0.12, s.dur - 0.42 }, function(n)
			Duel.sound(s.d, if n == 1 then "charge" else "swing", 0.6, 1)
			if n == 2 then
				Actor.play(s.a, "slam", { fade = 0.08 })
			end
		end)
		return function(t: number)
			hits(t)
			local up = grow((t - 0.1) / 0.4)
			local go = math.clamp((t - (s.dur - 0.42)) / 0.3, 0, 1) ^ 2
			local base = s.at * cf(s.toward * (0.5 + go * 3.4) * u, (-2.6 + up * 5.7 - go * 1.4 + math.sin(t * 22) * 0.05) * u, (-2.4 + go * 1.4) * u) * turn(0, 0, -s.toward * go * 1.35)
			local size = 1.15 * math.clamp((s.dur - t) / 0.12, 0, 1)
			for i, p in parts do
				Acts.size(glove[i], p[3] * u * size + V(0.02, 0.02, 0.02))
				local place = p[2]
				Acts.move(glove[i], base * cf(V(place.X * -s.toward, place.Y, place.Z) * u * size) * (if p[1] == "cyl" then turn(0, 0, HALF) else CFrame.identity))
			end
		end
	end,
	thing = function(x, s) -- вещь на постаменте, вокруг бегут лампочки, как на выставке
		local u = s.u
		local steps, bulbs = {}, {}
		for i = 1, 3 do
			steps[i] = x.bit("cyl", V(1, 1, 1), if i == 2 then s.pale else s.main, s.mat)
		end
		for i = 1, 16 do
			bulbs[i] = x.bit("ball", V(0.34, 0.34, 0.34) * u, WHITE, M.Neon)
		end
		local beam = x.bit("cyl", V(1, 1, 1), hex("#fff3c4"), M.Neon, 0.78)
		s.a.float = 1.5
		local clicks = beats({ 0.1, 0.35, 0.6, 1.2, 1.8 }, function(n)
			Duel.sound(s.d, if n < 4 then "boot" else "chime", 0.8 + n * 0.12, 0.8)
			if n >= 4 then
				s.a.spin = { t = 0, dur = 0.5, turns = 1 }
			end
		end)
		return function(t: number)
			clicks(t)
			local out = math.clamp((s.dur - t) / 0.2, 0, 1)
			local top = 0
			for i, b in steps do
				local h = 0.55 * u * grow((t - i * 0.18) / 0.25) * out + 0.02
				local w = (4.6 - i * 0.95) * u
				Acts.size(b, V(h, w, w))
				Acts.move(b, s.at * cf(0, top + h / 2, 0) * turn(0, 0, HALF))
				top += h
			end
			s.a.float = top / u
			for i, b in bulbs do
				local a = i / 16 * math.pi * 2
				local on = (i + math.floor(t * 9)) % 3 == 0
				Acts.paint(b, if on then WHITE else s.main, M.Neon)
				local w = (if on then 0.42 else 0.28) * u * out + 0.02
				Acts.size(b, V(w, w, w))
				Acts.move(b, s.at * cf(math.cos(a) * 2.7 * u, 2.6 * u + math.sin(a) * 2.7 * u, -1.6 * u))
			end
			Acts.size(beam, V(9 * u, 2.6 * u * out + 0.05, 2.6 * u * out + 0.05))
			Acts.move(beam, s.at * cf(0, 5 * u, -0.4 * u) * turn(0, 0, HALF))
		end
	end,
	giant = function(x, s) -- топает, плиты ринга встают дыбом, камни висят в воздухе
		local u = s.u
		local slabs, rocks = {}, {}
		for i = 1, 14 do
			slabs[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then hex("#4b5563") else hex("#374151"), M.Concrete)
		end
		for i = 1, 8 do
			rocks[i] = x.bit("box", V(1, 1, 1), if i % 2 == 0 then s.main else s.pale, s.mat)
		end
		local count = 0
		local stomp = beats({ 0.35, 0.95, 1.55 }, function(n)
			count = n
			Actor.go(s.a, s.a.x, s.a.z, 0.16, 0.25)
			thump(s, 2.6 + n, 1.4)
		end)
		return function(t: number)
			stomp(t)
			local out = math.clamp((s.dur - t) / 0.2, 0, 1)
			for i, b in slabs do
				local a = i / 14 * math.pi * 2 + 0.2
				local near = math.sin(a) > 0.35
				local lift = math.clamp((t - 0.35 - i % 3 * 0.6) / 0.12, 0, 1) * out
				Acts.size(b, V((1.1 + i % 3 * 0.25) * u, (if near then 0.5 else 1.5 + i % 4 * 0.3) * u * lift + 0.02, 0.4 * u))
				Acts.move(b, s.at * cf(math.cos(a) * 2.9 * u, 0.4 * u * lift, math.sin(a) * 2.3 * u) * turn(0, -a + HALF, 0) * turn(-0.45 * lift, 0, i % 3 * 0.12))
			end
			for i, b in rocks do
				local a = i / 8 * math.pi * 2 + t * 0.7
				local up = math.clamp((t - 0.4) / 0.5, 0, 1) * out
				local w = (0.4 + i % 3 * 0.2) * u * up + 0.02
				Acts.size(b, V(w, w, w))
				Acts.move(b, s.at * cf(math.cos(a) * 3.2 * u, (1 + i % 4 * 0.9 + count * 0.25 + math.sin(t * 4 + i) * 0.15) * u * up, math.sin(a) * 1.4 * u - 1.2 * u) * turn(t + i, t * 1.3, 0))
			end
		end
	end,
	swarm = function(x, s) -- рой кружит и складывается в стрелу на врага
		local u = s.u
		local list, goal = {}, {}
		for i = 1, 26 do
			list[i] = x.bit(if i % 2 == 0 then "ball" else "wedge", V(0.42, 0.42, 0.42) * u, if i % 3 == 0 then s.pale else s.main, s.mat)
			-- древко из 14, остальные — наконечник
			goal[i] = if i <= 14 then V(-2.6 + (i - 1) // 2 * 0.55, (i % 2 - 0.5) * 0.55, 0) else V(2.3 - math.abs(i - 20.5) * 0.36, (i - 20.5) * 0.42, 0)
		end
		local buzz = beats({ 0.05, 0.95, s.dur - 0.35 }, function(n)
			Duel.sound(s.d, if n == 3 then "swing" else "wind", 1.2 + n * 0.2, 0.8)
		end)
		return function(t: number)
			buzz(t)
			local snap = math.clamp((t - 0.85) / 0.25, 0, 1)
			snap = snap * snap * (3 - 2 * snap)
			local go = math.clamp((t - (s.dur - 0.35)) / 0.35, 0, 1) ^ 2
			for i, b in list do
				local q = t * 5 + i * 0.7
				local r = 1.4 + i % 5 * 0.4
				local fly = V(math.cos(q) * r, 0.6 + i / 26 * 3.4 + math.sin(q * 1.7) * 0.3, math.sin(q) * r)
				local g = goal[i]
				local form = V((g.X + go * 5) * s.toward, 3.5 + g.Y + math.sin(t * 16 + i) * 0.06, -1.3)
				Acts.move(b, s.at * cf(fly:Lerp(form, snap) * u) * turn(0, if i % 2 == 0 then 0 else q * (1 - snap) + s.toward * HALF, 0))
			end
		end
	end,
	sea = function(x, s) -- волна встаёт стеной, боец на гребне, вокруг режут воду плавники
		local u = s.u
		local wave, fins = {}, {}
		for i = 1, 18 do
			wave[i] = x.bit("ball", V(1, 1, 1), if i % 3 == 0 then s.pale else s.main, if i % 3 == 0 then M.SmoothPlastic else s.mat)
		end
		for i = 1, 4 do
			fins[i] = x.bit("wedge", V(0.2, 1.1, 1.1) * u, s.pale)
		end
		s.a.float = 1.7
		local splash = beats({ 0.05, 0.8, 1.5 }, function(n)
			Duel.sound(s.d, "water", 0.7 + n * 0.12, 1)
			Fx.element("water", (s.at * cf((n - 2) * 1.6 * u, 1 * u, 0.6 * u)).Position, V(0, 1, 0), 1.2, u)
		end)
		return function(t: number)
			splash(t)
			local k = Acts.env(t, s.dur, 0.35)
			for i, b in wave do
				local row = (i - 1) % 9 - 4
				local back = i > 9
				local h = (if back then 3.3 else 0.9) + math.sin(t * 5 + row * 0.9) * 0.35 - math.abs(row) * 0.16
				local w = (if back then 2 else 1.5) * u * k + 0.05
				Acts.size(b, V(w, w * (if back then 1.5 else 1), w))
				Acts.move(b, s.at * cf(row * 0.95 * u, (h - 0.9) * u * k, (if back then -1.9 else -0.2) * u))
			end
			for i, b in fins do
				local a = t * 2.6 + i * HALF
				Acts.size(b, V(0.2, 1.1 * k + 0.02, 1.1) * u)
				Acts.move(b, s.at * cf(math.cos(a) * 3.1 * u, 0.5 * u, math.sin(a) * 2 * u) * turn(0, -a, 0))
			end
		end
	end,
	machine = function(x, s) -- за спиной крутятся шестерни, три лампы: раз, два, три
		local u = s.u
		local gears, lamps = {}, {}
		for g = 1, 2 do
			local teeth = {}
			for i = 1, 10 do
				teeth[i] = x.bit("box", V(0.62, 0.7, 0.4) * u, if g == 1 then hex("#5c6670") else s.main, M.Metal)
			end
			gears[g] = { hub = x.bit("cyl", V(0.45, 3.1, 3.1) * u, if g == 1 then hex("#5c6670") else s.main, M.Metal), hole = x.bit("cyl", V(0.5, 1.2, 1.2) * u, s.pale, M.Neon), teeth = teeth }
		end
		for i = 1, 3 do
			lamps[i] = x.bit("ball", V(0.8, 0.8, 0.8) * u, hex("#3a3f48"))
		end
		local lit = 0
		local count = beats({ 0.5, 1.05, 1.6 }, function(n)
			lit = n
			Duel.sound(s.d, "tick", 0.7 + n * 0.25, 1)
			Duel.punch(s.d, V(0, 0.4, 0), 0.4)
			Fx.puff((s.at * cf((n - 2) * 1.6 * u, 0.4 * u, 0.4 * u)).Position, 6, WHITE, u, 1)
		end)
		return function(t: number)
			count(t)
			local k = grow(t / 0.35) * math.clamp((s.dur - t) / 0.15, 0, 1)
			for g, gear in gears do
				local side = g * 2 - 3
				local spin = t * (1.5 + lit * 1.4) * side
				local base = s.at * cf(side * 1.85 * u, (if g == 1 then 2.4 else 3.1) * u * k, (-1.9 - g * 0.1) * u) * turn(0, 0, spin)
				Acts.move(gear.hub, base * turn(0, HALF, 0))
				Acts.move(gear.hole, base * turn(0, HALF, 0))
				for i, b in gear.teeth do
					Acts.move(b, base * turn(0, 0, i / 10 * math.pi * 2) * cf(0, 1.75 * u, 0))
				end
			end
			for i, b in lamps do
				Acts.paint(b, if i <= lit then hex(({ "#ff5a4a", "#ffd23c", "#62e07a" })[i]) else hex("#3a3f48"), if i <= lit then M.Neon else M.SmoothPlastic)
				Acts.move(b, s.at * cf((i - 2) * 1.15 * u, (s.a.h + 0.9) * u * k, -0.8 * u))
			end
		end
	end,
}

local Bodies = { scenes = SCENE }
-- к какому семейству отнести бойца; размер и число важнее вида: «огромный робот» — гигант, «армия пчёл» — рой
function Bodies.kind(a: A): string
	local f, t = a.f, a.f.tags or {}
	if (f.count or 1) > 1 then
		return "swarm"
	elseif (f.scale or 1) >= 1.4 then
		return "giant"
	elseif a.family == "machine" then
		return "machine"
	elseif t.sea then
		return "sea"
	elseif f.fly or a.family == "bird" or a.family == "dragon" then
		return "flyer"
	elseif a.family == "beast" or a.family == "serpent" then
		return "paws"
	end
	return if a.family == "biped" then "human" else "thing"
end
function Bodies.scene(x: Acts.Act, d: D, who: number, at: CFrame, dur: number, el: string): (t: number, k: number, dt: number) -> ()
	local a = d.A[who]
	local main = Fx.color(el):Lerp(Color3.new(), 0.12) -- свет сцены и так яркий
	return SCENE[Bodies.kind(a)](x, { d = d, a = a, at = at, u = d.u, dur = dur, main = main, pale = main:Lerp(WHITE, 0.55), mat = MAT[el] or M.SmoothPlastic, toward = -a.side * (if d.cam > 0 then 1 else -1) })
end

return Bodies
