--!strict
-- Показывает бой: сам считает его по рецепту и зерну с сервера и превращает события в картинку.
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Fx = require("./Fx")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Puppet = require("./Puppet")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Rules = require("@game/ReplicatedStorage/Shared/core/Rules")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local State = require("./State")
local Ui = require("./Ui")
local View = require("./View")

type Actor = { pup: Puppet.Puppet?, f: Rules.Fighter, x: number, z: number, yaw: number, windT: number, actT: number, hurtT: number, vy: number, air: boolean, landed: boolean, hat: boolean? }
export type Show = {
	m: Recipe.Match, F: Fight.Fight, who: { Actor }, place: Places.Place, shots: { [number]: { part: BasePart?, pup: Puppet.Puppet? } }, beams: { { part: BasePart, who: number, left: number } },
	seen: boolean, mine: number?, ko: number?, said: boolean, t: number, loud: number,
}

local Arena = {}
local shows: { [number]: Show } = {}
Arena.shows = shows
Arena.onEvent = function(_s: Show, _e: any) end

local function color(el: string): Color3
	return Color3.fromHex(Numbers.elements[el][2])
end
local function point(s: Show, x: number, y: number, z: number): Vector3
	return Places.point(s.place, x, y, z)
end
local function top(s: Show, i: number): Vector3
	local a = s.who[i]
	return point(s, a.x, 0, a.z) + Vector3.new(0, (if a.pup then a.pup.height else 2.4 * s.place.unit) + 0.4 * s.place.unit, 0)
end

local function actor(f: Rules.Fighter, i: number): Actor
	return { pup = nil, f = f, x = if i == 1 then -4.6 else 4.6, z = 0, yaw = if i == 1 then math.pi / 2 else -math.pi / 2, windT = 0, actT = 0, hurtT = 0, vy = 0, air = false, landed = false }
end

function Arena.start(m: Recipe.Match)
	for id, s in shows do
		if s.m.place == m.place then
			Arena.stop(id)
		end
	end
	local F = Recipe.fight(m)
	local mine: number? = if m.a.user == State.user then 1 elseif m.b.user == State.user then 2 else nil
	local s: Show = { m = m, F = F, who = { actor(F.who[1].f, 1), actor(F.who[2].f, 2) }, place = Places.list[m.place], shots = {}, beams = {}, seen = false, mine = mine, ko = nil, said = false, t = 0, loud = 0 }
	shows[m.id] = s
	-- кто вошёл посреди боя, догоняет молча
	Recipe.advance(F, m, math.floor((State.now() - m.start) / Fight.DT))
	return s
end

function Arena.patch(id: number, p: any)
	local s = shows[id]
	if not s then
		return
	end
	table.insert(s.m.patches, p)
	if p.tick < s.F.tick then -- опоздало: пересчитываем бой с начала, это доли кадра
		local tick = s.F.tick
		s.F = Recipe.fight(s.m)
		Recipe.advance(s.F, s.m, tick, function(e)
			if e.t == "patch" and e.text == p.text and s.F.tick >= p.tick then
				Arena.event(s, e)
			end
		end)
	end
end

local function clear(s: Show)
	for _, a in s.who do
		if a.pup then
			Puppet.destroy(a.pup)
			a.pup = nil
		end
	end
	for id, x in s.shots do
		if x.pup then
			Puppet.destroy(x.pup)
		elseif x.part then
			x.part:Destroy()
		end
		s.shots[id] = nil
	end
	for _, b in s.beams do
		b.part:Destroy()
	end
	table.clear(s.beams)
	Fx.say(s.m.place * 10 + 1)
	Fx.say(s.m.place * 10 + 2)
end
function Arena.stop(id: number)
	local s = shows[id]
	if s then
		clear(s)
		shows[id] = nil
	end
end

-- Бой кончился: победитель ещё немного радуется. Свой бой убирает экран, когда игрок пойдёт дальше.
function Arena.over(id: number)
	local s = shows[id]
	if s and not s.mine then
		task.delay(4, Arena.stop, id)
	end
end

-- Бой этого игрока, если он сейчас идёт.
function Arena.own(): Show?
	for _, s in shows do
		if s.mine then
			return s
		end
	end
	return nil
end
function Arena.at(place: number): Show?
	for _, s in shows do
		if s.m.place == place then
			return s
		end
	end
	return nil
end

local GREET = { "Мой промпт длиннее.", "Я обучался на этом.", "Кто это сгенерировал?", "Сейчас будет больно.", "Отличный вопрос. Держи.", "Я уверен на 100 %." }

function Arena.event(s: Show, e: any)
	Arena.onEvent(s, e)
	if not s.seen then
		return
	end
	local u, tr = s.place.unit, State.tr
	local i = e.who
	local a, w, foe = s.who[i], s.F.who[i], s.F.who[3 - i]
	local near = s.mine ~= nil
	local function burst(x: number, y: number, z: number, c: Color3, n: number, v: number, size: number?, up: number?)
		Fx.burst(point(s, x, y, z), c, n, v, u, size, up)
	end
	if e.t == "wind" then
		a.windT = 0.5
		Fx.float(top(s, i), tr(e.atk.name), "word", 1)
	elseif e.t == "act" then
		a.actT = 0.32
		local c, kind = color(e.atk.el), e.atk.kind
		if kind == "slam" then
			a.vy, a.air = 7.5, true
		elseif kind == "beam" then
			local b = Shapes.plain("Part", Vector3.one, CFrame.identity, c, Fx.folder);
			(b :: Part).Shape = Enum.PartType.Cylinder
			b.Material = Enum.Material.Neon
			b.CastShadow = false
			table.insert(s.beams, { part = b, who = i, left = 0.42 })
			Sound.play("chime", 1.8, s.loud * 0.6)
		elseif kind == "heal" then
			burst(w.x, 1.4, w.z, Color3.fromHex("#6fe08a"), 18, 3, 0.2, 2)
			Fx.float(top(s, i), tr("лечение"), "word")
			Sound.play("chime", 1.2, s.loud)
		elseif kind == "shield" then
			Fx.float(top(s, i), tr("щит"), "word")
			Sound.play("bell", 0.7, s.loud)
		else
			Sound.play("swing", 1, s.loud)
		end
	elseif e.t == "hit" then
		a.hurtT = 0.3
		if a.pup then
			Puppet.flash(a.pup)
		end
		burst(e.x, 1.3, e.z, color(e.el), if e.d > 18 then 22 else 12, 5)
		Fx.float(top(s, i), if e.d > 0 then tostring(e.d) else tr("щит держит"), if e.d == 0 then "word" elseif e.crit or e.m > 1 then "big" else nil)
		if e.crit and e.d > 0 then
			Fx.float(top(s, i), tr("в точку"), "word")
		elseif e.m > 1 and math.random() < 0.5 then
			Fx.float(top(s, i), tr("стихия сильнее"), "word")
		end
		Fx.press(s.m.place, e.x, e.z, 0.3)
		Sound.play("hit", 1.25 - math.min(0.5, e.d / 60), s.loud)
		if near then
			View.shake(e.d * 0.012 + (if e.crit then 0.15 else 0))
		end
	elseif e.t == "break" then
		burst(w.x, 1.4, w.z, Color3.fromHex("#9ed8ff"), 26, 6)
	elseif e.t == "patch" then
		Fx.float(top(s, i), tr(e.label), "word", 1.7)
		burst(w.x, 1.5, w.z, color(e.el), 26, 5)
		Sound.play("bell", 1.3, s.loud)
		a.hat = a.hat or e.hat
	elseif e.t == "ko" then
		s.ko = s.t
		burst(w.x, 1.4, w.z, Color3.fromHex("#fff3c0"), 44, 9, 0.3)
		Sound.play("crash", 1, s.loud)
		if near then
			View.shake(0.7)
		end
		if a.pup then
			local model = a.pup.model
			Fx.shatter(model, Puppet.shatter(a.pup), u, point(s, 0, 0, 0).Y)
			a.pup = nil
		end
		foe.shield = 0
	end
end

local function near(a: number, b: number, k: number): number
	return a + (b - a) * math.min(1, k)
end

local function poseActor(s: Show, i: number, dt: number)
	local a, w, foe = s.who[i], s.F.who[i], s.F.who[3 - i]
	local pup = a.pup
	if not pup then
		return
	end
	local m, u = pup.mood, s.place.unit
	-- сборка из летящих деталей: полторы секунды до начала
	local lead = s.m.start - State.now()
	pup.form = math.clamp((3.3 - lead - i * 0.25) / 1.5, 0, 1)
	if pup.form >= 1 and not a.landed then
		a.landed = true
		m.squash = 1
		Sound.play("thud", 1, s.loud)
		if s.mine then
			View.shake(0.25)
		end
		for k = 0, 7 do
			Fx.press(s.m.place, a.x + math.cos(k) * 1.1, a.z + math.sin(k) * 1.1, 0.34)
		end
		Fx.burst(point(s, a.x, 0.3, a.z), Ui.C.paper, 18, 6, u, 0.2, 0.4)
	end
	if a.air then
		a.vy -= 30 * dt
		m.y += a.vy * dt
		if m.y <= 0 then
			m.y, a.air = 0, false
			m.squash = 1
			Sound.play("thud", 1.2, s.loud * 0.7)
			for k = 0, 7 do
				Fx.press(s.m.place, a.x + math.cos(k) * 1.1, a.z + math.sin(k) * 1.1, 0.34)
			end
		end
	end
	m.squash = near(m.squash, 0, dt * 7)
	a.windT, a.actT, a.hurtT = math.max(0, a.windT - dt), math.max(0, a.actT - dt), math.max(0, a.hurtT - dt)
	m.wind = near(m.wind, if a.windT > 0 then 1 else 0, dt * 14)
	m.act = near(m.act, if a.actT > 0 then 1 else 0, dt * 22)
	m.hurt = near(m.hurt, if a.hurtT > 0 then 1 else 0, dt * 18)
	local ox, oz = a.x, a.z
	a.x, a.z = near(a.x, w.x, dt * 16), near(a.z, w.z, dt * 16)
	local speed = math.sqrt((a.x - ox) ^ 2 + (a.z - oz) ^ 2) / math.max(dt, 1e-3)
	local won = s.F.win == i
	m.walk = near(m.walk, if won then 0 else math.min(1, speed / 1.6), dt * 10)
	if speed > 0.4 then
		Fx.press(s.m.place, a.x + math.sin(s.t * 11) * 0.3, a.z + 0.4, 0.13)
	end
	local yaw = 0.1
	if not won then -- чуть развёрнут к зрителю, чтобы было видно лицо
		yaw = math.atan2(foe.x - w.x, foe.z - w.z)
		yaw += if yaw > 0 then -0.32 else 0.32
	end
	a.yaw = near(a.yaw, yaw, dt * 7)
	m.win = near(m.win, if won then 1 else 0, dt * 5)
	if won and not a.air and s.t % 0.8 < dt then
		a.vy, a.air = 6, true
	end
	if math.abs(pup.grow - w.grow) > 0.02 then
		Puppet.scale(pup, near(pup.grow, w.grow, dt * 5))
	end
	Puppet.shielded(pup, w.shield > 0, dt)
	if a.hat then
		a.hat = nil
		local black = Color3.fromHex("#2b2b33")
		for _, h in { { 1.2, 0.1, 0, black }, { 0.75, 0.8, 0.4, black }, { 0.78, 0.16, 0.14, Ui.C.red } } :: { { any } } do
			local k = pup.unit
			local bit = Shapes.make("cyl", Vector3.new(h[1], h[2], h[1]) * k, h[4], false, pup.model)[1]
			table.insert(pup.parts, { bit = bit, n = math.max(1, pup.rig.head), cf = CFrame.identity, rest = CFrame.new(0, (0.55 + h[3]) * k, 0) * bit.at, size = Vector3.one, far = Vector3.zero, late = 0, tag = nil })
		end
	end
	Puppet.pose(pup, s.place.at * CFrame.new(a.x * u, 0, a.z * u) * CFrame.Angles(0, a.yaw, 0), s.t + i * 1.7, dt)
	Fx.sayAt(s.m.place * 10 + i, top(s, i))
end

local function drawShots(s: Show, dt: number)
	local u, seen = s.place.unit, {}
	for _, shot in s.F.shots do
		seen[shot.id] = true
		local x: { part: BasePart?, pup: Puppet.Puppet? }? = s.shots[shot.id]
		if not x then
			if shot.mini then
				local f = table.clone(s.who[shot.from].f)
				f.extra = {}
				f.fly = false
				x = { part = nil, pup = Puppet.new(f, u * 0.32, Fx.folder) }
			else
				x = { part = Shapes.make("ball", Vector3.one * 0.62 * u, color(shot.el), true, Fx.folder)[1].part, pup = nil }
			end
			s.shots[shot.id] = x :: any
		end
		local pup, part = (x :: any).pup :: Puppet.Puppet?, (x :: any).part :: BasePart?
		if pup then
			pup.mood.walk = 1
			Puppet.pose(pup, s.place.at * CFrame.new(shot.x * u, math.abs(math.sin(s.t * 14 + shot.id)) * 0.3 * u, shot.z * u) * CFrame.Angles(0, math.atan2(shot.vx, shot.vz), 0), s.t + shot.id, dt)
		elseif part then
			local p = point(s, shot.x, 1.35 + math.sin(shot.life * 5) * 0.1, shot.z)
			Shapes.move(part, CFrame.new(p))
			if math.random() < 0.5 then
				Fx.burst(p, color(shot.el), 1, 1, u, 0.2)
			end
		end
	end
	for id, x in s.shots do
		if not seen[id] then
			if x.pup then
				Puppet.destroy(x.pup)
			elseif x.part then
				x.part:Destroy()
			end
			s.shots[id] = nil
		end
	end
	for k = #s.beams, 1, -1 do
		local b = s.beams[k]
		b.left -= dt
		local from, to = s.who[b.who], s.who[3 - b.who]
		if b.left <= 0 or not from.pup then
			b.part:Destroy()
			table.remove(s.beams, k)
			continue
		end
		local y = math.min(2.1, from.pup.height / u * 0.65)
		local p, q = point(s, from.x, y, from.z), point(s, to.x, y - 0.3, to.z)
		local thick = math.sin(b.left / 0.42 * math.pi) * (1 + math.sin(s.t * 70) * 0.2) * 0.46 * u
		local d = q - p
		local len = math.max(1, d.Magnitude - 0.8 * u)
		b.part.Size = Vector3.new(len, thick, thick)
		Shapes.move(b.part, CFrame.lookAt(p + d.Unit * (0.8 * u + len / 2), q) * CFrame.Angles(0, math.pi / 2, 0))
		if math.random() < 0.7 then
			Fx.burst(q, b.part.Color, 2, 4, u, 0.2)
		end
	end
end

-- Рисуем свой бой и ближайшие чужие: на телефоне два, на компьютере четыре.
local FAR = 260
Arena.most = 4
function Arena.step(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	local order: { { s: Show, far: number } } = {}
	for _, s in shows do
		local far = (s.place.at.Position - eye).Magnitude
		s.loud = if s.mine then 1 else math.clamp(1 - far / 150, 0, 0.7)
		table.insert(order, { s = s, far = if s.mine then -1 else far })
	end
	table.sort(order, function(a: { s: Show, far: number }, b: { s: Show, far: number })
		return a.far < b.far
	end)
	for n, o in order do
		local s = o.s
		local see = n <= Arena.most and o.far < FAR
		if see and not s.seen then
			s.seen = true
			for i, a in s.who do
				if not s.F.win or s.F.win == i then
					a.pup = Puppet.new(a.f, s.place.unit, Fx.folder)
					a.landed = State.now() > s.m.start
				end
			end
		elseif not see and s.seen then
			clear(s)
			s.seen = false
		end
		-- после решающего удара время на миг замирает
		local slow = if s.ko and s.t - s.ko < 0.2 then 0.22 else 1
		if s.mine then
			Fx.slow = slow
		end
		local step = dt * slow
		s.t += step
		local lead = s.m.start - State.now()
		if s.seen and not s.said and lead < 1.7 then
			s.said = true
			Fx.say(s.m.place * 10 + 1, top(s, 1), State.tr(GREET[s.m.seed % 6 + 1]), 2)
			Fx.say(s.m.place * 10 + 2, top(s, 2), State.tr(GREET[(s.m.seed // 7 + 3) % 6 + 1]), 2)
		end
		Recipe.advance(s.F, s.m, math.floor(-lead / Fight.DT), function(e)
			Arena.event(s, e)
		end)
		if s.seen then
			poseActor(s, 1, step)
			poseActor(s, 2, step)
			drawShots(s, step)
		end
	end
end

return Arena
