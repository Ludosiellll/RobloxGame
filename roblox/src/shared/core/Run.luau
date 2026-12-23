--!strict
-- Один заход от двери до итога. Сервер зовёт step 20 раз в секунду, press — на каждое нажатие,
-- и рассылает snapshot и drain. Своих часов нет: время приходит аргументом.
local Config = require("./Config")
local Crew = require("./Crew")
local Favour = require("./Favour")
local Geo = require("./Geo")
local Hold = require("./Hold")
local Host = require("./Host")
local Layout = require("./Layout")
local Press = require("./Press")
local Reach = require("./Reach")
local Rng = require("./Rng")
local Score = require("./Score")
local Storm = require("./Storm")
local Tub = require("./Tub")
local Types = require("./Types")
local Water = require("./Water")

export type PlayerInfo = Types.PlayerInfo
export type Input = Types.Input
export type Snapshot = Types.Snapshot
export type Event = Types.Event
export type Options = {
	now: number,
	seed: number,
	level: number,
	players: { PlayerInfo },
	again: boolean,
	test: boolean?,
	unlocked: number?, -- уровень дома у тех, о ком не сказано отдельно, по умолчанию level
}

type World = Types.World
type Player = Types.Player

local Run = {}
Run.__index = Run

export type Run = typeof(setmetatable({} :: { w: World }, Run))

local MAX_DT = 0.25 -- сервер задумался: движение не прыгает, а сроки всё равно по часам
local LOST = 1.5 -- столько ждём, прежде чем вернуть персонажа туда, где он должен быть
local ARRIVED = 8

local function finite(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) < 1e5
end

local function freeSlot(w: World): number
	for slot = 1, Config.maxPlayers do
		local taken = false
		for _, p in w.list do
			taken = taken or p.slot == slot
		end
		if not taken then
			return slot
		end
	end
	return #w.list % Config.maxPlayers + 1
end

local function add(w: World, info: PlayerInfo): Player
	local p = Crew.newPlayer(info, freeSlot(w))
	p.activeAt = w.now
	table.insert(w.list, p)
	w.players[p.id] = p
	return p
end

function Run.new(o: Options): Run
	local count = math.clamp(#o.players, 1, Config.maxPlayers)
	local items, order = Crew.newItems(count)
	local level = math.clamp(math.floor(o.level), 1, #Config.levels)
	local buttons = Score.rule(level, "buttons", Config.quiet.buttons)
	local w: World = {
		now = o.now,
		stepped = o.now,
		seed = o.seed,
		rng = Rng.new(o.seed),
		level = level,
		next = level,
		test = o.test == true,
		opened = o.now,
		phase = "door",
		start = o.now,
		finish = o.now + (if o.again then Config.door.again else Config.door.first),
		count = count,
		starCount = count,
		buttons = buttons,
		buttonsMax = buttons,
		bonus = false,
		stage = 0,
		list = {},
		players = {},
		items = items,
		order = order,
		heartFull = false,
		pearls = table.create(#Hold.pearls, false),
		tea = { state = "brewing", at = o.now + Config.tea.first },
		divers = 0,
		pepper = { state = "table" },
		favourAt = 0,
		wheel = { progress = 0 },
		water = { scale = 1 },
		tub = { state = "parked", s = 0, v = 0 },
		host = Host.new(o.now),
		events = {},
	}
	for _, info in o.players do
		local p = add(w, info)
		p.unlocked = info.unlocked or math.max(level, o.unlocked or level)
		Crew.respawn(w, p, "join")
	end
	return setmetatable({ w = w }, Run)
end

-- ── Человек за шаг ──────────────────────────────────────

local function read(p: Player, input: Input?)
	if input == nil then
		return
	end
	if finite(input.x) and finite(input.y) and finite(input.z) then
		p.x, p.y, p.z = input.x, input.y, input.z
	end
	p.ping = if finite(input.ping) then math.clamp(input.ping, 0, 1) else 0
end

local function hiccupOut(w: World, p: Player)
	Crew.eject(w, p, "hiccup")
	if w.phase == "quiet" then
		local button = Crew.charge(w, p)
		Crew.emit(w, "caught", { id = p.id, button = button })
		Host.hiccup(w)
	end
end

local function anchors(w: World, p: Player)
	if p.anchorSafe ~= nil and w.now < p.anchorSafe or p.y > 6 then
		return
	end
	-- якорь там, где человек видел его, когда отправил своё положение
	local seen = w.now - math.clamp(p.ping / 2 + 0.05, Config.attack.latencyMin, Config.attack.latencyMax)
	local k = Config.hold.anchorKnock
	for i in Layout.hold.anchors do
		local a = Hold.anchor(i, seen)
		if Geo.distance(p.x, p.z, a.x, a.z) <= a.r + Config.player.radius - Config.attack.shrink then
			p.anchorSafe = w.now + k.safe
			p.down = w.now + k.time
			Crew.emit(w, "knock", { id = p.id, dx = if a.v >= 0 then 1 else -1, dz = 0, speed = k.speed, up = k.up, time = k.time })
			return
		end
	end
end

local function inHold(w: World, p: Player)
	if w.now >= (p.holdFinish or w.now) and w.host.sneezeAt == nil then
		hiccupOut(w, p)
		return
	end
	local s = Hold.along(p.z)
	local platform = Hold.platformAt(s)
	if platform ~= nil and p.y > -1 then
		p.platform = platform
	elseif p.y < Config.hold.fallY and p.swingUntil == nil then
		Crew.move(w, p, "respawn", "hold", Hold.back(p.platform, s), math.pi)
		p.down = w.now + Config.hold.fallPenalty
		return
	end
	anchors(w, p)
end

local function inHouse(w: World, p: Player)
	if p.y > Config.player.fallY and p.z < 155 then
		p.goodX, p.goodY, p.goodZ = p.x, p.y, p.z
	end
	if p.partner ~= nil and not p.leads then
		local lead = w.players[p.partner]
		if lead == nil or Geo.distance(p.x, p.z, lead.x, lead.z) <= Config.carry.helperBreak then
			p.apart = nil
		elseif p.apart == nil then
			p.apart = w.now
		elseif w.now - (p.apart :: number) >= Config.carry.helperBreakTime then
			Crew.detach(w, p)
		end
	end
	local at = p.wheelAt
	if p.turning and at then
		if w.now - at.from <= Config.loud.wheelSettle + p.ping then
			at.x, at.z = p.x, p.z -- нажал на бегу
		end
		if not Reach.wheel(p.x, p.y, p.z, 2) or Geo.distance(p.x, p.z, at.x, at.z) > Config.loud.wheelStep then
			p.turning = false
		end
	end
	if p.y >= Layout.gallery.bottom and not p.turning then
		p.campFrom = p.campFrom or w.now
	else
		p.campFrom = nil
	end
end

-- Персонаж стоит не в том мире: перенос потерялся в дороге. Повторяем его.
local function misplaced(w: World, p: Player): boolean
	if Hold.inside(p.x) == (p.state == "hold") then
		p.lost = nil
		return false
	end
	if p.lost == nil then
		p.lost = w.now
	elseif w.now - (p.lost :: number) >= LOST then
		local x, y, z = p.goodX, p.goodY, p.goodZ
		if p.state == "hold" then
			local at = Hold.back(p.platform, 0)
			x, y, z = at.x, at.y, at.z
		end
		Crew.move(w, p, "respawn", if p.state == "hold" then "hold" else "house", { x = x, y = y, z = z }, 0)
	end
	return true
end

-- Кто сдвинулся на шаг, тот играет. Перенос и толчок тоже считаем: лишние секунды никому не вредят.
local function stir(w: World, p: Player)
	if w.phase == "door" or p.state == "moving" or Geo.distance(p.x, p.z, p.stillX, p.stillZ) > Config.idle.step then
		p.activeAt = w.now
		p.stillX, p.stillZ = p.x, p.z
	end
end

-- Чашку и перечницу не уносят насовсем: через 20 секунд они сами на столе. Перец без Сердца внутри не нужен сразу.
local function giveBack(w: World, p: Player)
	if p.holds ~= "tea" and p.holds ~= "pepper" then
		return
	end
	if w.now - p.tookAt >= Config.carry.returnTime or (p.holds == "pepper" and not Crew.heartInside(w)) then
		Crew.release(w, p)
	end
end

local function stepPlayer(w: World, p: Player, input: Input?)
	read(p, input)
	stir(w, p)
	giveBack(w, p)
	if p.smile ~= nil and w.now >= p.smile then
		p.smile = nil
	end
	if p.down ~= nil and w.now >= p.down then
		p.down = nil
	end
	if p.safe ~= nil and w.now >= p.safe then
		p.safe = nil
	end
	if p.swingUntil ~= nil and w.now >= p.swingUntil then
		p.swingUntil = nil
	end
	if p.respawnAt ~= nil and w.now >= p.respawnAt then
		Crew.respawn(w, p, "respawn")
	end
	local m = p.move
	if m then
		local near = input ~= nil and Geo.distance(p.x, p.z, m.x, m.z) <= ARRIVED
		if near or w.now - m.at >= Config.player.moveTimeout then
			p.state = m.after
			p.move = nil
		end
	end
	if p.state == "hold" then
		if not misplaced(w, p) then
			inHold(w, p)
		end
	elseif p.state == "house" then
		if not misplaced(w, p) then
			inHouse(w, p)
		end
	end
	if p.cut and (p.state ~= "house" or p.down ~= nil) then
		p.cut = nil
	end
end

-- ── Части захода ────────────────────────────────────────

local function startQuiet(w: World)
	w.phase = "quiet"
	w.level = w.next
	w.count = math.clamp(Crew.active(w), 1, Config.maxPlayers)
	w.starCount = w.count
	-- у двери могли войти и выйти: мелочь раскладываем по числу тех, кто вошёл в дом
	w.items, w.order = Crew.newItems(w.count)
	w.start = w.now
	w.finish = w.now + Config.quiet.limit[w.count]
	w.buttonsMax = Score.rule(w.level, "buttons", Config.quiet.buttons)
	w.buttons = w.buttonsMax
	Host.startQuiet(w)
end

local function startLoud(w: World, reason: string)
	w.phase = "loud"
	w.count = math.clamp(Crew.active(w), 1, Config.maxPlayers)
	w.start = w.now
	w.finish = w.now + Config.loud.time
	w.bonus = reason == "gong"
	w.gong = nil
	Favour.close(w)
	w.water = { start = w.now, scale = if w.count == 1 then Config.loud.soloWaterScale else 1 }
	w.wheel.freeAt = w.now + Config.loud.wheelFreeAt
	Crew.emit(w, "loud", { reason = reason })
	local opened = {}
	for _, item in w.order do
		if item.state == "locked" then
			item.state = "shelf"
			table.insert(opened, item.id)
		end
	end
	if #opened > 0 then
		Crew.emit(w, "open", { items = opened })
	end
	for _, p in w.list do
		p.alarm = nil
		p.smile = nil
		p.seen = 0
		if p.holds == "tea" or p.holds == "pepper" then
			Crew.release(w, p)
		end
		if p.holdFinish ~= nil then
			p.holdFinish = math.min(p.holdFinish, w.now + Config.hold.limitWhenLoud)
		end
		-- ворота закрылись: кто гулял снаружи, оказывается в зале
		local outside = if p.move then p.move.after == "house" and p.move.z > Layout.door.z else p.state == "house" and p.z > Layout.door.z
		if outside then
			Crew.respawn(w, p, "respawn")
		end
	end
	w.tea = { state = "brewing" }
	Storm.start(w)
end

local function finish(w: World, win: boolean)
	local items = {}
	for _, item in w.order do
		if item.state == "tub" then
			table.insert(items, item.id)
		end
	end
	local pearls = 0
	for _, got in w.pearls do
		pearls += if got then 1 else 0
	end
	local score = Score.finish({
		win = win,
		items = items,
		heartFull = w.heartFull,
		pearls = pearls,
		aboard = (Tub.riders(w)),
		count = w.starCount,
		bonus = w.bonus,
		level = w.level,
	})
	local coins = {}
	local opened: number? = nil
	for _, p in w.list do
		if p.state ~= "wait" then
			p.stats.coins = score.coins
			coins[tostring(p.id)] = score.coins
			local n = Score.unlocked(p.unlocked, w.level, score.stars)
			if n > p.unlocked then
				p.unlocked = n
				opened = n
			end
		end
	end
	-- открытый уровень выбирается сам: иначе «Ещё раз» молча повторит старый
	w.next = math.min(opened or w.next, Crew.cap(w))
	w.phase = "result"
	w.start = w.now
	w.finish = nil
	w.result = {
		win = win,
		sum = score.sum,
		items = items,
		stars = score.stars,
		coins = coins,
		again = {},
		finish = w.now + (if w.test then Config.result.waitInTest else Config.result.time),
		opened = opened,
	}
	Crew.emit(w, "result")
	for _, p in w.list do
		if p.state == "wait" then
			continue
		end
		if p.state == "hold" or (p.move ~= nil and p.move.after == "hold") then
			Crew.eject(w, p, "sneeze")
		end
		Crew.release(w, p, true)
		Crew.calm(p)
		if not win then
			-- морж вежливо выставляет за дверь
			Crew.respawn(w, p, "respawn")
		end
	end
	w.host.attack = nil
	w.host.sneezeAt = nil
	Host.setAct(w, if win then "grabmiss" else "farewell")
end

local function stepWheel(w: World, before: number, dt: number)
	local wheel = w.wheel
	local freeAt = wheel.freeAt
	if freeAt == nil or w.now < freeAt or wheel.openAt ~= nil then
		return
	end
	if before < freeAt then
		Crew.emit(w, "wheelFree")
	end
	local n, last = 0, nil
	for _, p in w.list do
		if p.turning and p.down == nil and p.rope == nil then
			n += 1
			last = p
			p.stats.wheel += dt
		end
	end
	if n == 0 then
		return
	end
	-- остался один (второй ушёл или замер) — крутит быстро, как одиночка
	local t = Config.loud.wheelTime
	local alone = w.count == 1 or Crew.engaged(w) <= 1
	local seconds = if alone then t[1] elseif n == 1 then t[w.count] * Config.loud.wheelLone else t[w.count]
	wheel.progress = math.min(1, wheel.progress + dt / seconds)
	if wheel.progress >= 1 - 1e-6 then
		wheel.progress = 1
		wheel.openAt = w.now
		w.water.drainLevel = Water.level(w.water, w.now)
		w.water.drainFrom = w.now
		for _, p in w.list do
			p.turning = false
		end
		Crew.emit(w, "gate", { id = if last then last.id else nil })
	end
end

local function stepItems(w: World)
	local level = Water.level(w.water, w.now)
	for _, item in w.order do
		if (item.state == "shelf" or item.state == "floor") and level >= Config.loud.floatLevel and level > item.y + 0.5 then
			item.state = "float"
		elseif item.state == "float" and item.finish ~= nil and w.now >= item.finish then
			Crew.emit(w, "lost", { item = item.id })
			if item.id == "heart" then
				Crew.toChest(w)
			else
				item.state = "lost"
				item.finish = nil
			end
		end
	end
end

function Run.step(self: Run, now: number, inputs: { [number]: Input })
	local w = self.w
	local before = w.stepped
	if not finite(now - before) or now <= before then
		return
	end
	local dt = math.min(now - before, MAX_DT)
	w.now = now
	w.stepped = now
	for _, p in w.list do
		stepPlayer(w, p, inputs[p.id])
	end
	if w.phase == "door" then
		if now >= (w.finish or now) then
			startQuiet(w)
		end
	elseif w.phase == "quiet" then
		if w.gong and now >= w.gong.from + Config.gong.voteWindow then
			w.gong = nil
		end
		Host.step(w, dt)
		if w.loudReason then
			startLoud(w, w.loudReason)
		elseif now >= (w.finish or now) and not Crew.someoneInside(w) then
			startLoud(w, "time")
		end
	elseif Crew.isLoud(w) then
		stepWheel(w, before, dt)
		stepItems(w)
		Tub.step(w, dt)
		Storm.step(w, dt)
		if w.tub.state == "arrived" then
			finish(w, true)
		elseif w.phase == "loud" and w.tub.s >= Tub.gateAt then
			w.phase = "finale"
			w.start = now
			w.finish = now + Config.tub.finaleLimit
		elseif now >= (w.finish or now) then
			finish(w, false)
		end
	end
end

function Run.press(self: Run, now: number, id: number, action: string, arg: any?): boolean
	local w = self.w
	local p = w.players[id]
	if p == nil then
		return false
	end
	if finite(now - w.stepped) and now > w.now and now - w.stepped < 1 then
		w.now = now
	end
	p.activeAt = w.now
	return Press.act(w, p, action, arg)
end

function Run.join(self: Run, now: number, info: PlayerInfo)
	local w = self.w
	if w.players[info.id] then
		return
	end
	local p = add(w, info)
	if w.phase == "door" or w.phase == "quiet" then
		Crew.respawn(w, p, "join")
	elseif w.phase == "loud" and w.now - w.start < Config.loud.lateJoinUntil then
		local at = Layout.spots.lateJoin
		Crew.move(w, p, "join", "house", { x = at.x, y = at.y, z = at.z }, math.pi / 2)
	else
		Crew.respawn(w, p, "join")
		p.move = nil
		p.state = "wait"
	end
	if w.phase == "result" then
		w.next = math.min(w.next, Crew.cap(w))
	end
end

function Run.leave(self: Run, now: number, id: number)
	local w = self.w
	local p = w.players[id]
	if p == nil then
		return
	end
	Crew.release(w, p)
	w.players[id] = nil
	table.remove(w.list, table.find(w.list, p))
	if w.gong then
		w.gong.votes[id] = nil
	end
	if w.phase == "result" then
		w.next = math.min(w.next, Crew.cap(w))
	end
end

function Run.fell(self: Run, now: number, id: number)
	local w = self.w
	local p = w.players[id]
	if p == nil or p.state == "wait" or p.respawnAt ~= nil then
		return
	end
	if p.state == "hold" then
		hiccupOut(w, p)
		return
	end
	if w.phase == "quiet" and p.alarm ~= nil then
		Host.flee(w, p)
	end
	if p.move ~= nil and p.move.after == "hold" then
		-- упал по дороге внутрь: повторяем перенос
		p.move.at = w.now
		Crew.emit(w, "move", { id = p.id, place = "hold", x = p.move.x, y = p.move.y, z = p.move.z, yaw = math.pi, how = "respawn" })
		return
	end
	Crew.release(w, p)
	Crew.calm(p)
	Crew.unseat(w, p)
	p.state = "moving"
	p.move = nil
	p.respawnAt = w.now + Config.player.respawn
end

-- ── Наружу ──────────────────────────────────────────────

local function round(v: number, k: number): number
	return math.round(v * k) / k
end

local function playerView(p: Player): Types.PlayerView
	local a, r = p.alarm, p.rope
	return {
		state = p.state,
		seat = p.seat,
		holds = p.holds,
		helper = p.partner,
		leads = if p.leads then true else nil,
		alarm = if a then { start = a.start, finish = a.finish, trust = a.trust } else nil,
		smile = p.smile,
		seen = if p.seen > 0.05 then round(p.seen, 10) else nil,
		down = p.down,
		safe = p.safe,
		holdFinish = p.holdFinish,
		bellAt = p.bellAt,
		voluntary = p.voluntary,
		rope = if r then { finish = r.finish, need = r.need, have = r.have } else nil,
		turning = if p.turning then true else nil,
		cutting = if p.cut then true else nil,
		swing = p.swingUntil,
		newcomer = p.newcomer,
	}
end

function Run.snapshot(self: Run): Snapshot
	local w = self.w
	local h = w.host
	local players: { [string]: Types.PlayerView }, seats: { [string]: number }, turning: { number } = {}, {}, {}
	for _, p in w.list do
		local key = tostring(p.id)
		players[key] = playerView(p)
		if p.seat ~= nil then
			seats[key] = p.seat
		end
		if p.turning then
			table.insert(turning, p.id)
		end
	end
	local items: { [string]: Types.ItemView } = {}
	local sum = 0
	for _, item in w.order do
		items[item.id] = {
			state = item.state,
			x = round(item.x, 100),
			y = round(item.y, 100),
			z = round(item.z, 100),
			by = item.by,
			finish = item.finish,
		}
		if item.state == "tub" then
			sum += item.price
		end
	end
	for _, got in w.pearls do
		sum += if got then Config.hold.pearlValue else 0
	end
	local g, r, f = w.gong, w.result, w.favour
	local voted: { number } = {}
	if g then
		for id in g.votes do
			table.insert(voted, id)
		end
		table.sort(voted)
	end
	local tea: any = table.clone(w.tea)
	tea.divers = w.divers
	return {
		run = {
			id = w.seed,
			phase = w.phase,
			start = w.start,
			finish = w.finish,
			level = w.level,
			next = w.next,
			cap = Crew.cap(w),
			count = w.count,
			active = Crew.engaged(w),
			buttons = w.buttons,
			buttonsMax = w.buttonsMax,
			gong = if g then { have = Press.votes(w), need = Press.votesNeeded(w), finish = g.from + Config.gong.voteWindow, by = voted } else nil,
			bonus = w.bonus,
			stage = w.stage,
		},
		host = {
			act = h.act,
			start = h.start,
			finish = h.finish,
			chore = if w.phase == "quiet" then h.chore else nil,
			gaze = Host.gazing(w),
			range = Host.range(w),
			belly = Crew.heartInside(w),
			target = h.target,
			side = h.lookSide,
			attack = if h.attack then table.clone(h.attack) else nil,
			why = h.why,
			free = Host.free(w),
			thirsty = Host.thirsty(w),
		},
		players = players,
		items = items,
		pearls = table.clone(w.pearls),
		tea = tea,
		pepper = table.clone(w.pepper),
		favour = if f then table.clone(f) else nil,
		wheel = { freeAt = w.wheel.freeAt, progress = round(w.wheel.progress, 100), turning = turning, openAt = w.wheel.openAt },
		water = table.clone(w.water),
		tub = { state = w.tub.state, s = round(w.tub.s, 100), v = round(w.tub.v, 100), seats = seats, sum = sum },
		result = if r
			then {
				win = r.win,
				sum = r.sum,
				items = r.items,
				stars = r.stars,
				coins = r.coins,
				again = table.clone(r.again),
				finish = r.finish,
				opened = r.opened,
			}
			else nil,
	}
end

function Run.drain(self: Run): { Event }
	local events = self.w.events
	self.w.events = {}
	return events
end

-- Морж и ванна для частой рассылки.
function Run.pose(self: Run): { x: number, y: number, z: number, yaw: number, s: number }
	local h = self.w.host
	return { x = h.x, y = h.y, z = h.z, yaw = h.yaw, s = self.w.tub.s }
end

function Run.stats(self: Run, id: number): Types.Stats?
	local p = self.w.players[id]
	return if p then table.clone(p.stats) else nil
end

return Run
