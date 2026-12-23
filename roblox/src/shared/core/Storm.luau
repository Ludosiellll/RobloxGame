--!strict
-- Морж в громкой части: на кого плывёт, чем бьёт, кого задел. На слипе идёт за ванной по её линии.
local Config = require("./Config")
local Crew = require("./Crew")
local Geo = require("./Geo")
local Hold = require("./Hold")
local Host = require("./Host")
local Layout = require("./Layout")
local Nav = require("./Nav")
local Rng = require("./Rng")
local Score = require("./Score")
local Tub = require("./Tub")
local Types = require("./Types")
local Walk = require("./Walk")
local Water = require("./Water")

type World = Types.World
type Player = Types.Player
type Host = Types.Host
type Attack = Types.Attack

local Storm = {}

local A = Config.attack
local C = Config.host
local T = Config.tub
local PI = math.pi
local WARN: { [string]: number } = { slam = A.slam.warn, rope = A.rope.warn, ram = A.ram.warn }
local GALLERY = Layout.gallery.bottom
local FLOAT = 4 -- на столько его тело ниже поверхности
local LEAVE_ROOMS = 6.5 -- выше этой воды он не заходит в боковые комнаты: в двери уже не пройти
local STEP_BACK = 0.5 -- шагом такой длины ищем, где остановиться
local MOUTH = { x = 0, z = 5 } -- отсюда он выходит на линию ванны
local RAIL_START = MOUTH.z - Layout.rail[1][2]

local function gap(w: World): number
	local range = Score.rule(w.level, "gap", A.gap)
	return Rng.range(w.rng, range[1], range[2]) * A.gapScale[w.count]
end

local function rest(w: World, act: string, seconds: number, target: number?)
	local h = w.host
	h.attack = nil
	h.prey = nil
	h.pathAt = 0
	Walk.stop(h)
	Host.setAct(w, act, seconds, target)
	if not h.onRail then
		h.nextAttack = w.now + gap(w)
	end
end

-- Промах он признаёт вслух, попадание — нет.
local function after(w: World)
	rest(w, if w.host.landed then "idle" else "miss", A.recover)
end

function Storm.start(w: World)
	local h = w.host
	h.stillFrom = w.now
	for _, id in h.carry do
		local item = w.items[id]
		Crew.place(w, item, "shelf", item.home.x, item.home.y, item.home.z)
	end
	h.carry = {}
	h.drink = false
	h.grab = nil
	h.hiccupAt = nil
	h.raged = false
	Walk.stop(h)
	if h.act ~= "inhale" and h.act ~= "sneeze" and not Nav.bars(h.x, h.z) then
		Storm.rage(w)
	end
end

function Storm.rage(w: World)
	local h = w.host
	h.raged = true
	rest(w, "rage", C.rage)
	h.nextAttack = w.now + C.rage + gap(w) / 2
end

-- ── Цель ────────────────────────────────────────────────

local function onGallery(p: Player): boolean
	return p.y >= GALLERY
end

local function isPrey(w: World, p: Player): boolean
	return (p.state == "house" or p.state == "tub") and (p.safe == nil or w.now >= p.safe)
end

local function pick(w: World, list: { Player }): Player?
	return if #list > 0 then list[Rng.int(w.rng, #list)] else nil
end

local function choosePrey(w: World, level: number): Player?
	local high: { Player }, low: { Player }, far: { Player } = {}, {}, {}
	for _, p in w.list do
		if not isPrey(w, p) then
			continue
		end
		if onGallery(p) then
			if p.campFrom ~= nil and w.now - p.campFrom >= A.campTime then
				return p
			end
			table.insert(high, p)
		elseif Layout.roomAt(p.x, p.z) == "hall" then
			table.insert(low, p)
		elseif p.z <= Layout.door.z then
			table.insert(far, p)
		end
	end
	if #high > 0 and (#low == 0 or Rng.next(w.rng) < A.galleryShare) then
		return pick(w, high)
	end
	return pick(w, low) or (if level < LEAVE_ROOMS then pick(w, far) else nil)
end

local function chooseKind(w: World, p: Player): "slam" | "rope" | "ram"
	local h = w.host
	if onGallery(p) or (h.dry >= A.dry and p.state ~= "tub") then
		return "rope"
	end
	local r = Rng.next(w.rng)
	local kind: "slam" | "rope" | "ram"
	if p.state == "tub" then
		kind = if r < 0.6 then "slam" else "ram"
	else
		kind = if r < A.share.slam then "slam" elseif r < A.share.slam + A.share.ram then "ram" else "rope"
	end
	-- три раза подряд одно и то же не бьёт
	if kind == h.lastKind and h.repeats >= 2 then
		kind = if kind == "slam" then "ram" else "slam"
	end
	return kind
end

local function wallBetween(ax: number, az: number, bx: number, bz: number): boolean
	for _, b in Layout.walls do
		if b.y0 < 1 and Geo.segmentHits(ax, az, bx, bz, b, 0) then
			return true
		end
	end
	return false
end

-- Докуда он прыгнет или пролетит по прямой, чтобы не остаться в проёме. В глубокой воде — не дальше зала:
-- под притолоку он уже не проходит. Второе значение — остановит ли его стена.
local function stretch(w: World, dx: number, dz: number, max: number): (number, boolean)
	local h = w.host
	local free = Nav.reach(h.x, h.z, dx, dz, max)
	local go = free
	local hall = Water.level(w.water, w.now) >= LEAVE_ROOMS and Layout.roomAt(h.x, h.z) == "hall"
	while go > 0 do
		local x, z = h.x + dx * go, h.z + dz * go
		if not Nav.bars(x, z) and (not hall or Layout.roomAt(x, z) == "hall") then
			break
		end
		go = math.max(0, go - STEP_BACK)
	end
	return go, go == free and free < max - 0.1
end

-- Достанет ли отсюда. Заодно длина чистого пути по прямой.
local function canHit(w: World, kind: string, p: Player): (boolean, number)
	local h = w.host
	local dx, dz = p.x - h.x, p.z - h.z
	local d = math.sqrt(dx * dx + dz * dz)
	if kind == "rope" then
		return d <= A.rope.length - 6 and not wallBetween(h.x, h.z, p.x, p.z), d
	end
	if d < 0.5 then
		return true, 0
	end
	local slack = if p.state == "tub" then T.length / 2 + C.radius + 1 else 5
	if kind == "slam" then
		if d > 26 then
			return false, 0
		end
		local free = stretch(w, dx / d, dz / d, d)
		return free >= d - math.max(slack, 7), free
	end
	if d > A.ram.length - 6 then
		return false, 0
	end
	local free = stretch(w, dx / d, dz / d, A.ram.length)
	return free >= d - slack, free
end

-- ── Удар ────────────────────────────────────────────────

local function begin(w: World, kind: "slam" | "rope" | "ram", x: number, z: number, yaw: number, len: number, target: number?)
	local h = w.host
	local warn = WARN[kind]
	h.repeats = if kind == h.lastKind then h.repeats + 1 else 1
	h.lastKind = kind
	h.seq += 1
	h.done = {}
	h.struck = false
	h.landed = false
	h.dry = if kind == "rope" then 0 else h.dry + 1
	local a: Attack = {
		kind = kind,
		x = x,
		z = z,
		yaw = yaw,
		start = w.now,
		hit = w.now + warn,
		seq = h.seq,
		len = len,
	}
	h.attack = a
	h.from = { x = h.x, z = h.z }
	Walk.stop(h)
	Host.setAct(w, kind, warn, target)
	Crew.emit(w, "attack", { attack = table.clone(a) })
end

local function farFromSpot(h: Host): boolean
	return h.spot.hits == 0 or Geo.distance(h.x, h.z, h.spot.x, h.spot.z) >= A.moveAway
end

-- С этого места ещё можно бить: не проём, не третий удар подряд отсюда и он не застоялся.
local function settled(w: World): boolean
	local h = w.host
	return (h.spot.hits < h.spot.most or farFromSpot(h)) and w.now - h.stillFrom <= A.still and not Nav.bars(h.x, h.z)
end

local function launch(w: World, kind: "slam" | "rope" | "ram", p: Player, free: number)
	local h = w.host
	if farFromSpot(h) then
		h.spot = { x = h.x, z = h.z, hits = 1, most = Rng.int(w.rng, A.sameSpot) }
	else
		h.spot.hits += 1
	end
	local dx, dz = p.x - h.x, p.z - h.z
	local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
	local yaw = if d > 0.5 then Geo.yawTo(dx, dz) else h.yaw
	if kind == "slam" then
		local go = math.min(d, free)
		begin(w, kind, h.x + dx / d * go, h.z + dz / d * go, yaw, 0, p.id)
	elseif kind == "rope" then
		begin(w, kind, h.x, h.z, yaw, A.rope.length, p.id)
	else
		local fx, fz = Geo.forward(yaw)
		local len, crash = stretch(w, fx, fz, A.ram.length)
		h.crash = crash
		begin(w, kind, h.x, h.z, yaw, len, p.id)
	end
end

local function delayOf(p: Player): number
	return math.clamp(p.ping / 2 + 0.05, A.latencyMin, A.latencyMax)
end

local function knock(w: World, p: Player, dx: number, dz: number)
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 0.1 then
		dx, dz, d = 0, 1, 1
	end
	w.host.landed = true
	Crew.release(w, p)
	p.turning = false
	p.cut = nil
	p.down = w.now + A.knockdown
	p.safe = w.now + A.knockdown + 1
	Crew.emit(w, "knock", { id = p.id, dx = dx / d, dz = dz / d, speed = A.knock.speed, up = A.knock.up, time = A.knockdown })
end

-- Высоко ли человек над волной: на мебели выше воды, на галерее или в прыжке.
local function above(w: World, p: Player): boolean
	local surface = Water.at(w.water, w.now, p.x, p.z)
	local floor = Water.floorAt(p.x, p.z, p.y)
	-- пловец стоит ступнями ниже поверхности, поэтому прыжок меряем от его обычной высоты
	local usual = math.max(floor, surface - Config.player.swimDepth)
	return p.y >= math.min(surface, usual) + A.slam.ringJump
end

local function judgeSlam(w: World, a: Attack, p: Player)
	local done = w.host.done
	local d = Geo.distance(p.x, p.z, a.x, a.z)
	local t = w.now - delayOf(p)
	if above(w, p) then
		p.airAt = w.now
	end
	if done[p.id] == nil then
		-- в круге: спасся, если успел выйти хоть на миг до проверки
		if d > A.slam.radius - A.shrink or onGallery(p) or p.y >= Water.at(w.water, w.now, p.x, p.z) + 5 then
			done[p.id] = false
		elseif t >= a.hit then
			done[p.id] = true
			knock(w, p, p.x - a.x, p.z - a.z)
			return
		end
	end
	if done[p.id] == false then
		local ring = A.slam.radius + A.slam.ringSpeed * (t - a.hit)
		if t >= a.hit and ring >= d then
			done[p.id] = true
			if d <= A.slam.ringTo - A.shrink and not (p.airAt ~= nil and w.now - p.airAt <= 0.2) then
				knock(w, p, p.x - a.x, p.z - a.z)
			end
		end
	end
end

local function judgeRam(w: World, a: Attack, p: Player)
	local t = w.now - delayOf(p)
	if t < a.hit or onGallery(p) or p.y >= Water.at(w.water, w.now, p.x, p.z) + 4 then
		return
	end
	local fx, fz = Geo.forward(a.yaw)
	local dx, dz = p.x - a.x, p.z - a.z
	local along, side = dx * fx + dz * fz, dx * fz - dz * fx
	local front = math.min(a.len, A.ram.speed * (t - a.hit)) + C.radius
	if math.abs(side) <= A.ram.width / 2 - A.shrink and along <= front and along >= front - 10 then
		w.host.done[p.id] = true
		local out = if side >= 0 then 1 else -1
		knock(w, p, fx * 0.4 + fz * out, fz * 0.4 - fx * out)
	end
end

local function inRope(a: Attack, p: Player): boolean
	return Geo.inStrip(a.x, a.z, a.yaw, a.len - A.shrink, A.rope.width - A.shrink, p.x, p.z)
end

local function hitsTub(w: World, a: Attack): boolean
	local t = Geo.railAt(Layout.rail, w.tub.s)
	if a.kind == "slam" then
		return Geo.distance(a.x, a.z, t.x, t.z) <= A.slam.radius - A.shrink + (if w.host.onRail then T.length / 2 else T.width / 2)
	end
	local fx, fz = Geo.forward(a.yaw)
	local along = (t.x - a.x) * fx + (t.z - a.z) * fz
	local side = math.abs((t.x - a.x) * fz - (t.z - a.z) * fx)
	if w.host.onRail then
		return along > 0 and along <= A.ram.length and side <= A.ram.width / 2 - A.shrink
	end
	local reach = a.len + C.radius + 1
	return Geo.segmentHits(a.x, a.z, a.x + fx * reach, a.z + fz * reach, { id = "tub", x = t.x, z = t.z, sx = T.width, sz = T.length, y0 = 0, y1 = T.height }, 0)
end

local function strike(w: World, a: Attack)
	w.host.struck = true
	Crew.emit(w, "boom", { kind = a.kind, x = a.x, z = a.z })
	if a.kind ~= "rope" and hitsTub(w, a) then
		w.host.landed = true
		Tub.spill(w)
	end
end

local function judge(w: World, a: Attack)
	local done = w.host.done
	for _, p in w.list do
		if p.state ~= "house" or done[p.id] or (p.safe ~= nil and w.now < p.safe) then
			continue
		end
		if a.kind == "slam" then
			judgeSlam(w, a, p)
		elseif a.kind == "ram" then
			judgeRam(w, a, p)
		elseif w.now <= a.hit + delayOf(p) and not inRope(a, p) then
			done[p.id] = true
		end
	end
end

local function reel(w: World, a: Attack)
	local h = w.host
	local best: Player? = nil
	local bestD = math.huge
	for _, p in w.list do
		if p.state == "house" and not h.done[p.id] and (p.safe == nil or w.now >= p.safe) then
			local d = Geo.distance(p.x, p.z, a.x, a.z)
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	if best == nil then
		after(w)
		return
	end
	local p = best :: Player
	local finish = w.now + A.rope.struggleTime
	p.rope = { finish = finish, need = A.rope.taps, have = 0 }
	p.turning = false
	p.cut = nil
	rest(w, "reel", A.rope.struggleTime, p.id)
	Crew.emit(w, "pull", { id = p.id, finish = finish })
	Crew.emit(w, "sign", { id = p.id, sign = "help" })
end

local function runAttack(w: World, a: Attack, dt: number)
	local h = w.host
	if w.now < a.hit then
		Walk.face(h, a.yaw, C.turnRate, dt)
		if a.kind == "slam" then
			-- приседает, потом прыгает в круг
			local k = math.clamp((w.now - a.start - 0.4) / (a.hit - a.start - 0.4), 0, 1)
			h.x = h.from.x + (a.x - h.from.x) * k
			h.z = h.from.z + (a.z - h.from.z) * k
		end
		return
	end
	if a.kind == "slam" then
		h.x, h.z = a.x, a.z
	elseif a.kind == "ram" then
		local fx, fz = Geo.forward(a.yaw)
		local go = math.min(a.len, A.ram.speed * (w.now - a.hit))
		h.x, h.z = a.x + fx * go, a.z + fz * go
	end
	if not h.struck then
		strike(w, a)
		if a.kind == "ram" then
			h.finish = a.hit + a.len / A.ram.speed
		end
	end
	judge(w, a)
	if a.kind == "rope" and w.now > a.hit + A.latencyMax then
		reel(w, a)
	elseif a.kind == "slam" and w.now >= a.hit + (A.slam.ringTo - A.slam.radius) / A.slam.ringSpeed + A.latencyMax then
		after(w)
	elseif a.kind == "ram" and w.now >= a.hit + a.len / A.ram.speed + A.latencyMax then
		if h.crash then
			rest(w, "stun", A.ram.stunned)
			h.why = "wall"
		else
			after(w)
		end
	end
end

-- ── Канат ───────────────────────────────────────────────

function Storm.free(w: World, p: Player, by: number?)
	p.rope = nil
	p.safe = w.now + A.knockdown
	rest(w, "stun", 1)
	w.host.why = "rope"
	Crew.emit(w, "free", { id = p.id, by = by })
end

local function swallow(w: World, p: Player)
	p.stats.swallowed += 1
	Crew.release(w, p)
	Crew.enterHold(w, p, "swallow", Hold.swallowed(p.slot), Config.hold.limit)
	p.bellAt = w.now + Config.hold.bellLockSwallowed
	rest(w, "gulp", A.gulp)
end

local function ropes(w: World)
	for _, q in w.list do
		local cut = q.cut
		if cut and w.now >= cut.finish then
			q.cut = nil
			local p = w.players[cut.id]
			if p and p.rope then
				Storm.free(w, p, q.id)
			end
		end
	end
	for _, p in w.list do
		local rope = p.rope
		if rope and w.now >= rope.finish + math.clamp(p.ping, 0, A.latencyMax) then
			local helped = false
			for _, q in w.list do
				helped = helped or (q.cut ~= nil and q.cut.id == p.id)
			end
			if not helped then
				swallow(w, p)
			end
		end
	end
end

-- ── Охота ───────────────────────────────────────────────

local function swimSpeed(w: World): number
	local h = w.host
	local floor = if h.onRail then Water.slip(h.z) else 0
	return if Water.at(w.water, w.now, h.x, h.z) - floor >= C.swimDepth then C.swim else C.land
end

local function standsIn(room: string?): { Types.Point }
	return if room ~= nil and Nav.stands[room] ~= nil then Nav.stands[room] else Nav.stands.hall
end

local function nearestStand(room: string?, x: number, z: number): Types.Point
	local list = standsIn(room)
	local best, bestD = list[1], math.huge
	for _, s in list do
		local d = Geo.distance(s.x, s.z, x, z)
		if d < bestD then
			best, bestD = s, d
		end
	end
	return best
end

-- К цели. Если она в проёме или у лестницы — встаёт рядом, дорогу не загораживает.
local function approach(w: World, prey: Player, deep: boolean)
	local goal: Types.Point = prey
	if Nav.bars(prey.x, prey.z) then
		goal = nearestStand(if deep then "hall" else Layout.roomAt(prey.x, prey.z), prey.x, prey.z)
	end
	Walk.go(w.host, goal.x, goal.z, deep)
end

-- Переплывает туда, где можно остановиться и откуда видно цель: каждый раз в новое место.
local function wander(w: World, prey: Player?, deep: boolean)
	local h = w.host
	local room = if prey and not deep and not onGallery(prey) then Layout.roomAt(prey.x, prey.z) else nil
	local list = standsIn(room)
	local best: Types.Point? = nil
	local bestCost = math.huge
	for _ = 1, 8 do
		local s = list[Rng.int(w.rng, #list)]
		local cost = math.max(0, A.moveAway + 1 - Geo.distance(s.x, s.z, h.spot.x, h.spot.z)) * 4
		cost += math.max(0, A.moveAway - Geo.distance(s.x, s.z, h.x, h.z)) + math.max(0, Geo.distance(s.x, s.z, h.x, h.z) - 24)
		if prey then
			cost += math.max(0, Geo.distance(s.x, s.z, prey.x, prey.z) - 28)
		end
		if cost < bestCost then
			best, bestCost = s, cost
		end
	end
	if best then
		Walk.go(h, best.x, best.z, deep)
	end
end

local function hunt(w: World, dt: number, level: number)
	local h = w.host
	if h.act ~= "swim" then
		Host.setAct(w, "swim")
	end
	local deep = level >= LEAVE_ROOMS and Layout.roomAt(h.x, h.z) == "hall"
	local prey = if h.prey ~= nil then w.players[h.prey] else nil
	local gone = prey ~= nil and level >= LEAVE_ROOMS and Layout.roomAt(prey.x, prey.z) ~= "hall"
	if prey == nil or gone or not isPrey(w, prey) or w.now >= h.preyUntil then
		prey = choosePrey(w, level)
		h.prey = if prey then prey.id else nil
		h.preyUntil = w.now + 8
		h.pathAt = 0
		if prey then
			h.kind = chooseKind(w, prey)
		end
	end
	h.target = h.prey
	local ready = false
	if prey then
		local free: number
		ready, free = canHit(w, h.kind, prey)
		if w.now >= h.nextAttack and settled(w) then
			if not ready and w.now >= h.nextAttack + 2 then
				-- долго не может подобраться: бьёт тем, что достаёт
				for _, kind in if h.dry >= A.dry then { "rope", "slam", "ram" } else { "slam", "ram", "rope" } do
					ready, free = canHit(w, kind, prey)
					if ready and not (onGallery(prey) and kind ~= "rope") and not (prey.state == "tub" and kind == "rope") then
						h.kind = kind :: any
						break
					end
					ready = false
				end
			end
			if ready then
				launch(w, h.kind, prey, free)
				return
			end
		end
	end
	-- к цели подбирается, пока не достаёт; достаёт, засиделся или бил отсюда дважды — плывёт на новое место
	if w.now - h.stillFrom > A.still and w.now >= h.roam then
		h.roam = w.now + 3
		h.pathAt = 0
	end
	local closer = prey ~= nil and not ready and w.now >= h.roam and (h.spot.hits < h.spot.most or farFromSpot(h))
	-- передумать посреди проёма нельзя: разворачивался бы в нём
	if (w.now >= h.pathAt and (closer or not Nav.bars(h.x, h.z))) or (h.path[h.at] == nil and not closer) then
		h.pathAt = w.now + (if closer then 0.6 else 3)
		if prey and closer then
			approach(w, prey, deep)
		else
			wander(w, prey, deep)
		end
	end
	-- пора бить, а место не то — спешит
	local late = prey ~= nil and w.now >= h.nextAttack
	local speed = swimSpeed(w)
	Walk.follow(h, if closer or late then speed else speed * 0.55, dt)
end

-- Громкая часть застала его в проёме: сначала освобождает дорогу, потом ворчит.
local function clearWay(w: World, dt: number): boolean
	local h = w.host
	if h.seat > 0 or not Nav.bars(h.x, h.z) or w.now - w.start > 3 then
		return false
	end
	if h.act ~= "swim" then
		Host.setAct(w, "swim")
		local stand = nearestStand(Layout.roomAt(h.x, h.z), h.x, h.z)
		Walk.go(h, stand.x, stand.z)
	end
	Walk.follow(h, C.angryWalk, dt)
	return true
end

-- ── Слип ────────────────────────────────────────────────

local function railPose(s: number): (number, number, number)
	if s < 0 then
		return Layout.rail[1][1], Layout.rail[1][2] + s, PI
	end
	local p = Geo.railAt(Layout.rail, s)
	return p.x, p.z, p.yaw
end

local function slipAttack(w: World)
	local h = w.host
	local tub = w.tub
	if Rng.next(w.rng) < 0.6 then
		-- круг ложится сразу за ванной: кто гребёт сильнее, тот уходит из-под него
		local to = tub.s + tub.v * A.slam.warn - Rng.range(w.rng, T.hostGapMin, T.hostGapMin + 4)
		local x, z, yaw = railPose(math.max(h.s, to))
		h.railFrom, h.railTo = h.s, math.max(h.s, to)
		begin(w, "slam", x, z, yaw, 0)
	else
		local t = Geo.railAt(Layout.rail, tub.s)
		h.railFrom, h.railTo = h.s, h.s
		begin(w, "ram", h.x, h.z, Geo.yawTo(t.x - h.x, t.z - h.z), A.ram.length)
	end
	h.nextAttack = w.now + A.slipGap
end

local function chase(w: World, dt: number)
	local h = w.host
	local tub = w.tub
	if not h.onRail then
		if h.act ~= "swim" then
			Host.setAct(w, "swim")
		end
		-- путь мог остаться от охоты: дошёл по нему — ещё не значит, что он у ворот
		local last = h.path[#h.path]
		if last == nil or last.x ~= MOUTH.x or last.z ~= MOUTH.z then
			Walk.go(h, MOUTH.x, MOUTH.z, false)
		end
		if Walk.follow(h, math.max(swimSpeed(w), C.swim) * 1.2, dt) and Geo.distance(h.x, h.z, MOUTH.x, MOUTH.z) < 0.1 then
			h.onRail = true
			h.s = RAIL_START
			h.nextAttack = w.now + 1
		end
		return
	end
	local space = tub.s - h.s
	local a = h.attack
	if a and a.kind == "slam" and w.now < a.hit then
		local k = math.clamp((w.now - a.start) / (a.hit - a.start), 0, 1)
		h.s = math.max(h.s, h.railFrom + (h.railTo - h.railFrom) * k)
	else
		local want = if a and a.kind == "ram" then T.hostGapMin else (T.hostGapMin + T.hostGapMax) / 2
		local v = tub.v + math.clamp((space - want) * 0.8, -4, 6)
		if space > T.hostGapMax then
			v = math.max(v, C.swim * 1.2)
		end
		h.s += math.max(0, v) * dt
	end
	h.s = math.max(RAIL_START, math.min(h.s, tub.s - T.hostGapMin))
	local yaw: number
	h.x, h.z, yaw = railPose(h.s)
	Walk.face(h, yaw, C.turnRate, dt)
	if a then
		if w.now >= a.hit then
			if not h.struck then
				strike(w, a)
				Host.setAct(w, "swim")
			end
			judge(w, a)
			if w.now >= a.hit + 1.2 then
				h.attack = nil
			end
		end
	elseif h.act ~= "swim" then
		Host.setAct(w, "swim")
	elseif w.now >= h.nextAttack and space <= T.hostGapMax and tub.s > Tub.gateAt and tub.v > 1 then
		slipAttack(w)
	end
end

-- ── Шаг ─────────────────────────────────────────────────

local function floatBody(w: World, dt: number)
	local h = w.host
	if h.seat > 0 then
		return
	end
	local floor = if h.z > Layout.door.z then Water.slip(h.z) else 0
	local want = math.max(floor, Water.at(w.water, w.now, h.x, h.z) - FLOAT)
	h.y += math.clamp(want - h.y, -12 * dt, 12 * dt)
end

local function resting(w: World): boolean
	local h = w.host
	if h.act == "swim" or h.finish == nil then
		return false
	end
	return w.now < (h.finish :: number)
end

function Storm.step(w: World, dt: number)
	local h = w.host
	local level = Water.level(w.water, w.now)
	floatBody(w, dt)
	ropes(w)
	if Host.stepSneeze(w, dt) then
		return
	end
	if Geo.distance(h.x, h.z, h.stillX, h.stillZ) > 3 then
		h.stillX, h.stillZ, h.stillFrom = h.x, h.z, w.now
	end
	if not h.raged then
		if clearWay(w, dt) then
			return
		end
		Storm.rage(w)
	end
	if h.seat > 0 then
		Host.sit(h, 0, dt)
		return
	end
	local sailing = w.tub.state == "sailing" and w.tub.s > 0
	if h.onRail or (sailing and h.attack == nil and not resting(w)) then
		chase(w, dt)
	elseif h.attack then
		runAttack(w, h.attack, dt)
	elseif h.act == "reel" then
		local p = if h.target ~= nil then w.players[h.target] else nil
		if p == nil or p.rope == nil then
			rest(w, "idle", A.recover)
		end
	elseif not resting(w) then
		hunt(w, dt, level)
	end
end

return Storm
