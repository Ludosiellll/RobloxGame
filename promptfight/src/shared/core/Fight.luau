--!strict
-- Бой. Шаг всегда 1/30 секунды, случайности от зерна: сервер и все зрители видят один и тот же бой, по сети идут только промпты.
local Numbers = require("../data/Numbers") :: any
local Rng = require("./Rng")
local Rules = require("./Rules")
local Text = require("./Text")
local Traits = require("../data/Traits") :: any

export type Actor = {
	f: Rules.Fighter, i: number, ai: string, x: number, z: number, y: number, hpMax: number, hp: number, shield: number, el: string, power: number, speed: number, armor: number,
	boost: number, state: string, t: number, cd: { number }, atk: any, side: number, grow: number, patches: number,
}
export type Shot = { id: number, mini: boolean, from: number, x: number, z: number, y: number, vx: number, vz: number, sp: number, el: string, p: number, life: number, hit: boolean? }
export type Fight = { r: () -> number, t: number, tick: number, who: { Actor }, shots: { Shot }, ev: { any }, win: number?, id: number }
export type Options = { seed: number, aiA: string, aiB: string, patchesA: number, patchesB: number }

local Fight = {}
Fight.DT = 1 / 30
local RANGE: { [string]: number } = { melee = 3, slam = 3.4, shot = 7, beam = 6, swarm = 8, shield = 99, heal = 99 }
local CD: { [string]: number } = { melee = 1.5, slam = 4, shot = 2, beam = 3.4, swarm = 5.5, shield = 8, heal = 9 }
local BASE: { [string]: number } = Numbers.base
local MANY = { 1.35, 1, 0.86 }

local function clamp(v: number, a: number, b: number): number
	return math.min(b, math.max(a, v))
end
local function hyp(x: number, y: number): number
	return math.sqrt(x * x + y * y)
end
local function sign1(v: number): number
	return if v < 0 then -1 else 1
end

function Fight.new(a: Rules.Fighter, b: Rules.Fighter, o: Options): Fight
	local r = Rng.new(o.seed)
	local function mk(f: Rules.Fighter, i: number, ai: string, patches: number): Actor
		local hp = 115 + f.stats.hp * 13
		local boost = 1 + (if ai == "gpd" then 0.04 else 0) + f.edge * 0.08 + f.tune + (r() - 0.5) * 0.3
		return {
			f = f, i = i, ai = ai, x = if i == 2 then 4.6 else -4.6, z = 0, y = 0, hpMax = hp, hp = hp, shield = 0, el = f.element, power = f.stats.power, speed = f.stats.speed, armor = f.stats.armor,
			boost = boost, state = "idle", t = if ai == "claw" then 1.3 else 0.9, cd = { 0, 0, 0 }, atk = nil, side = if r() < 0.5 then 1 else -1, grow = 1, patches = patches,
		}
	end
	local first = mk(a, 1, o.aiA, o.patchesA)
	return { r = r, t = 0, tick = 0, who = { first, mk(b, 2, o.aiB, o.patchesB) }, shots = {}, ev = {}, win = nil, id = 0 }
end

local function push(F: Fight, t: string, e: any)
	e.t = t
	table.insert(F.ev, e)
end

local function defends(kind: string): boolean
	return kind == "shield" or kind == "heal"
end

local function hurt(F: Fight, from: Actor, to: Actor, base: number, el: string)
	if F.win or to.hp <= 0 then
		return
	end
	local m, late, many = Rules.against(el, to.el), 1 + math.max(0, F.t - 26) * 0.07, 0
	for _, a in from.f.attacks do
		if not defends(a.kind) then
			many += 1
		end
	end
	local d = base * (MANY[many] * (if #from.f.attacks > many then 0.9 else 1)) * (0.62 + from.power * 0.075) * from.boost * m * (1 - to.armor * 0.056) * late * (0.88 + F.r() * 0.24)
		* (if from.hp < from.hpMax * 0.35 and from.hp < to.hp then 1.3 else 1)
	local crit = F.r() < 0.13
	if crit then
		d *= 1.9
	end
	if to.shield > 0 then
		local eat = math.min(to.shield, d)
		to.shield -= eat
		d -= eat
		if to.shield <= 0 then
			push(F, "break", { who = to.i })
		end
	end
	d = Rules.round(d)
	to.hp = math.max(0, to.hp - d)
	push(F, "hit", { who = to.i, d = d, el = el, m = m, crit = crit, x = to.x, z = to.z })
	if to.hp <= 0 then
		F.win = from.i
		push(F, "ko", { who = to.i })
	end
end

local function shoot(F: Fight, s: any)
	F.id += 1
	s.id = F.id
	table.insert(F.shots, s)
end

local function fire(F: Fight, me: Actor, foe: Actor, atk: any)
	local p, kind = BASE[atk.kind], atk.kind
	push(F, "act", { who = me.i, atk = atk })
	if kind == "melee" then
		if hyp(foe.x - me.x, foe.z - me.z) < 4 then
			hurt(F, me, foe, p, atk.el)
			foe.x += sign1(foe.x - me.x) * 0.7
		end
	elseif kind == "slam" then
		if hyp(foe.x - me.x, foe.z - me.z) < 4.6 then
			hurt(F, me, foe, p, atk.el)
			foe.x += sign1(foe.x - me.x) * 1.2
		end
	elseif kind == "beam" then
		if math.abs(foe.z - me.z) < 2.4 then
			hurt(F, me, foe, p, atk.el)
		end
	elseif kind == "shot" then
		shoot(F, { mini = false, from = me.i, x = me.x, z = me.z, y = 1.3, vx = math.sign(foe.x - me.x) * 9, vz = (foe.z - me.z) / math.max(0.3, math.abs(foe.x - me.x) / 9), sp = 0, el = atk.el, p = p, life = 1.6 })
	elseif kind == "swarm" then
		for k = 0, 3 do
			shoot(F, { mini = true, from = me.i, x = me.x, z = me.z + (k - 1.5) * 0.8, y = 0.3, vx = 0, vz = 0, sp = 2.6 + F.r() * 1.4, el = atk.el, p = p, life = 5 })
		end
	elseif kind == "shield" then
		me.shield = math.max(me.shield, 16 + me.power * 1.6)
	elseif kind == "heal" then
		me.hp = math.min(me.hpMax, me.hp + me.hpMax * 0.13)
	end
end

local function think(F: Fight, me: Actor, dt: number)
	local foe = F.who[3 - me.i]
	local dx, dz = foe.x - me.x, foe.z - me.z
	local dist = hyp(dx, dz)
	me.t -= dt
	for i = 1, 3 do
		me.cd[i] -= dt
	end
	if me.state == "wind" then
		if me.t <= 0 then
			fire(F, me, foe, me.atk)
			me.state = "rest"
			me.t = 0.55 - me.speed * 0.025
		end
		return
	end
	if me.t > 0 then
		return
	end
	local ready, beam, close, can = 0, false, false, {}
	for k, a in me.f.attacks do
		if a.kind == "melee" or a.kind == "slam" then
			close = true
		end
		if me.cd[k] <= 0 and not (a.kind == "heal" and me.hp > me.hpMax * 0.75) and not (a.kind == "shield" and me.shield > 0) then
			ready += 1
			beam = beam or a.kind == "beam"
			if dist < RANGE[a.kind] and (a.kind ~= "beam" or math.abs(dz) < 1.6) then
				table.insert(can, k)
			end
		end
	end
	if #can > 0 then
		local k = can[math.floor(F.r() * #can) + 1]
		local a = me.f.attacks[k]
		me.atk = a
		me.state = "wind"
		me.t = 0.5 - me.speed * 0.02
		me.cd[k] = CD[a.kind] * (1.15 - me.speed * 0.04)
		push(F, "wind", { who = me.i, atk = a })
		return
	end
	me.state = "walk"
	local v = (1.5 + me.speed * 0.28) * dt
	local near = if not close then 5 elseif ready > 0 then 2.6 else 4
	local go, by = if dist > near then 1 else -0.7, if dist == 0 then 1 else dist
	me.x += dx / by * v * go
	me.z += (dz / by * go + (if beam then math.sign(dz) * 0.9 else me.side * 0.55)) * v
	if math.abs(me.z) > 1.7 then
		me.side = -math.sign(me.z)
	end
end

function Fight.step(F: Fight): { any }
	local dt = Fight.DT
	if not F.win then
		F.t += dt
		F.tick += 1
		for _, me in F.who do
			if F.win then
				break
			end
			think(F, me, dt)
		end
		local p, q = F.who[1], F.who[2]
		local gap = 1.15 * (p.f.scale * p.grow + q.f.scale * q.grow) - math.abs(p.x - q.x)
		if gap > 0 then -- не стоят друг в друге
			local d = if p.x <= q.x then 1 else -1
			p.x -= d * gap / 2
			q.x += d * gap / 2
		end
		if F.t > 55 then -- затянувшийся бой кончается сам
			for _, m in F.who do
				if not F.win then
					m.hp -= 12 * dt
					if m.hp <= 0 then
						m.hp = 0
						F.win = 3 - m.i
						push(F, "ko", { who = m.i })
					end
				end
			end
		end
		for _, m in F.who do
			m.x = clamp(m.x, -6.2, 6.2)
			m.z = clamp(m.z, -1.9, 1.9)
		end
		local left = {}
		for _, s in F.shots do
			local foe = F.who[3 - s.from]
			s.life -= dt
			if s.mini then
				local dx, dz = foe.x - s.x, foe.z - s.z
				local d = hyp(dx, dz)
				if d == 0 then
					d = 1
				end
				s.vx = dx / d * s.sp
				s.vz = dz / d * s.sp
			else -- снаряд немного доворачивает
				s.vz += clamp((foe.z - s.z) * 9 - s.vz * 2, -14, 14) * dt
			end
			s.x += s.vx * dt
			s.z += s.vz * dt
			if hyp(foe.x - s.x, foe.z - s.z) < (if s.mini then 0.8 else 1.1) then
				s.life = 0
				s.hit = true
				hurt(F, F.who[s.from], foe, s.p, s.el)
			end
			if s.life > 0 then
				table.insert(left, s)
			end
		end
		F.shots = left
	end
	local ev = F.ev
	F.ev = {}
	return ev
end

-- Дописать промпт посреди боя.
local EFFECT: { [string]: (F: Fight, me: Actor, foe: Actor) -> () } = {
	["щит"] = function(_, me)
		me.shield += 45
	end,
	["лечение"] = function(_, me)
		me.hp = math.min(me.hpMax, me.hp + me.hpMax * 0.22)
	end,
	["скорость"] = function(_, me)
		me.speed = math.min(14, me.speed + 4)
	end,
	["рост"] = function(_, me)
		me.grow *= 1.25
		me.power += 1.5
		me.hp = math.min(me.hpMax, me.hp + 14)
	end,
	["подмога"] = function(F, me, foe)
		fire(F, me, foe, { name = "подмога", kind = "swarm", el = me.el })
	end,
	["удар"] = function(F, me, foe)
		push(F, "act", { who = me.i, atk = { name = "внезапный удар", kind = "beam", el = me.el } })
		hurt(F, me, foe, 24, me.el)
	end,
}

-- что случится от такого дополнения: подпись и стихия
function Fight.read(text: string): (string?, string?)
	local ws, label = Text.tokens(text), nil
	for _, row in Traits.patches do
		for _, w in ws do
			for _, s in row.stems do
				if Text.starts(w, s) then
					label = row.label
					break
				end
			end
		end
		if label then
			break
		end
	end
	return label, Rules.elementOf(text)
end

function Fight.patch(F: Fight, i: number, text: string): string?
	local me, foe = F.who[i], F.who[3 - i]
	if F.win or me.patches <= 0 or #Text.words(text) == 0 then
		return nil
	end
	me.patches -= 1
	local label, el = Fight.read(text)
	if label then
		if el then
			me.el = el
		end
		EFFECT[label](F, me, foe)
	elseif el then
		me.el = el
		me.power += 2
		label = "стихия: " .. Numbers.elements[el][1]
	else
		me.hp = math.min(me.hpMax, me.hp + 8)
		label = "галлюцинация: выросла шляпа"
	end
	push(F, "patch", { who = i, text = text, label = label, el = me.el, hat = Text.starts(label :: string, "галл") })
	return label
end

return Fight
