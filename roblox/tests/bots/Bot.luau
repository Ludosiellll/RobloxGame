--!strict
-- Голова бота. Знает только то, что видит игрок: снимок с задержкой связи, моржа и людей вокруг,
-- кнопку Offer.best и стрелку Guide.step. На всё новое отвечает не сразу и иногда зевает.
local Config = require("../../src/shared/core/Config")
local Geo = require("../../src/shared/core/Geo")
local Guide = require("../../src/shared/core/Guide")
local Hold = require("../../src/shared/core/Hold")
local Layout = require("../../src/shared/core/Layout")
local Offer = require("../../src/shared/core/Offer")
local Rng = require("../../src/shared/core/Rng")
local Score = require("../../src/shared/core/Score")
local Types = require("../../src/shared/core/Types")
local Water = require("../../src/shared/core/Water")
local Ground = require("./Ground")
local Kinds = require("./Kinds")
local Legs = require("./Legs")

type Snapshot = Types.Snapshot
type PlayerView = Types.PlayerView
type Goal = Legs.Goal
export type Pose = { x: number, y: number, z: number, yaw: number, s: number }
export type Press = { at: number, action: string, arg: any }
-- Что вокруг: общее для всех ботов на этом шаге.
export type Scene = { now: number, pose: Pose, near: Offer.Near, bots: { Bot } }
export type Bot = {
	id: number,
	kind: Kinds.Kind,
	ping: number,
	rng: Rng.Rng,
	legs: Legs.Legs,
	goal: Goal?,
	thinkAt: number,
	busyUntil: number, -- занят своими мыслями или жмёт кнопку
	queue: { Press }, -- нажатия в дороге к серверу
	want: { key: string, at: number }?, -- увидел кнопку, палец ещё не дошёл
	pressed: { key: string, at: number }?,
	target: string?, -- за какой вещью идёт
	stray: boolean,
	hideFrom: number?,
	braveUntil: number,
	attack: number, -- последний удар, на который уже ответил
	dodge: { x: number, z: number, from: number, stop: number }?,
	jumpAt: number?,
	tapAt: number,
	rope: number?,
	lostUntil: number,
	loudSeen: boolean,
	greed: number, -- до какой секунды громкой части ещё тащит добычу
	errand: "gong" | "loot" | nil,
	favour: number?, -- начало просьбы, о которой уже решил
	helps: boolean?, -- решил помочь
	idle: string?, -- почему сейчас нечего делать
}

local Bot = {}

local S = Layout.spots
local A = Config.attack
local HOLD = Layout.hold
local TUB = Layout.rail[1]
local FLOOR, GALLERY = Ground.FLOOR, Ground.GALLERY
local PATIENCE = 2.5 -- дольше у края света не стоят
local LOOK_AHEAD = { 3, 6, 9 }
local WHEEL: Goal = { x = S.wheel.x, z = S.wheel.z, layer = GALLERY }

local info: { [string]: Layout.Item | Layout.Extra } = {}
for _, it in Layout.loot do
	info[it.id] = it
end

function Bot.new(id: number, kind: Kinds.Kind, ping: number, seed: number): Bot
	return {
		id = id,
		kind = kind,
		ping = ping,
		rng = Rng.new(seed),
		legs = Legs.new(),
		thinkAt = 0,
		busyUntil = 0,
		queue = {},
		braveUntil = 0,
		attack = 0,
		tapAt = 0,
		lostUntil = 0,
		loudSeen = false,
		greed = 0,
		stray = false,
	}
end

local function roll(b: Bot, range: { number }): number
	return Rng.range(b.rng, range[1], range[2])
end

local function chance(b: Bot, share: number): boolean
	return Rng.next(b.rng) < share
end

local function go(b: Bot, x: number, z: number, layer: number?)
	local g = b.goal
	local l = layer or FLOOR
	if g == nil or g.x ~= x or g.z ~= z or g.layer ~= l then
		b.goal = { x = x, z = z, layer = l }
		b.legs.aim = nil
	end
end

local function halt(b: Bot)
	b.goal = nil
	b.legs.aim = nil
end

local function press(b: Bot, now: number, action: string, arg: any?)
	table.insert(b.queue, { at = now + b.ping / 2, action = action, arg = arg })
end

-- ── Взгляд ──────────────────────────────────────────────

local function lit(s: Snapshot, pose: Pose, x: number, y: number, z: number): boolean
	return s.host.gaze and y < Layout.gallery.bottom and z <= Layout.door.z and Geo.sees(pose, x, y, z, s.host.range, Config.gaze.angle, Layout.occluders, 0)
end

-- Осторожный не несёт добычу в свет: стоит у края, пока хватает терпения.
local function dangerAhead(b: Bot, s: Snapshot, scene: Scene): boolean
	local l = b.legs
	local aim = l.aim or b.goal
	if aim == nil or lit(s, scene.pose, l.x, l.y, l.z) then
		return false
	end
	local dx, dz = aim.x - l.x, aim.z - l.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	for _, step in LOOK_AHEAD do
		if step <= d + 3 and lit(s, scene.pose, l.x + dx / d * step, l.y, l.z + dz / d * step) then
			return true
		end
	end
	return false
end

-- Клин вот-вот накроет: он идёт сюда или оглядывается.
local function sweeping(s: Snapshot): boolean
	local act = s.host.act
	return s.host.gaze and (act == "look" or act == "hiccup" or act == "search")
end

local function threat(s: Snapshot, pose: Pose, l: Legs.Legs): boolean
	if not s.host.gaze or l.z > Layout.door.z then
		return false
	end
	if s.host.act == "chore" then
		return lit(s, pose, l.x, l.y, l.z)
	end
	local wide = if sweeping(s) then math.pi * 2 else Config.gaze.angle + 0.4
	return Geo.sees(pose, l.x, l.y, l.z, s.host.range + 4, wide, Layout.occluders, 0)
end

local function wait(b: Bot, now: number): boolean
	if now < b.braveUntil then
		return false
	end
	b.hideFrom = b.hideFrom or now
	if now - (b.hideFrom :: number) > PATIENCE then
		b.hideFrom = nil
		b.braveUntil = now + 4
		return false
	end
	return true
end

-- Ближайшее место, откуда моржа не видно.
local function cover(b: Bot, pose: Pose): (number?, number?)
	local l = b.legs
	for r = 3, 9, 3 do
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local x, z = l.x + math.cos(a) * r, l.z + math.sin(a) * r
			if Ground.free(0, x, z, FLOOR) and Geo.hidden(pose.x, pose.z, x, 0, z, Layout.occluders) then
				return x, z
			end
		end
	end
	return nil, nil
end

-- ── Выбор вещи ──────────────────────────────────────────

local function carrySpeed(s: Snapshot, id: string): number
	local size = if id == "heart" then "small" else info[id].size
	if size == "large" then
		return if s.run.count == 1 then Config.carry.largeSolo else Config.carry.largeAloneInTeam
	end
	return if size == "medium" then Config.carry.medium else Config.carry.small
end

local function there(item: Types.ItemView): boolean
	return item.state == "shelf" or item.state == "floor" or item.state == "float"
end

-- Вещи, которые катаются по полу и плавают, ходят по сетке в четыре стада: так хватает немногих путей.
local function spot(id: string, item: Types.ItemView): (number, number)
	if item.state == "shelf" then
		return item.x, item.z
	end
	return math.round(item.x / 4) * 4, math.round(item.z / 4) * 4
end

local function layerOf(item: Types.ItemView): number
	return if item.state == "shelf" and item.y >= Layout.gallery.bottom then GALLERY else FLOOR
end

-- Лучшая вещь по цене за секунду. Ту, к которой кто-то ближе, оставляет ему.
local function bestItem(b: Bot, s: Snapshot, scene: Scene, limit: number): string?
	local l = b.legs
	local level = Water.level(s.water, scene.now)
	local best, bestRate = nil, 0
	for id, item in s.items do
		if not there(item) then
			continue
		end
		local x, z = spot(id, item)
		local walk = Ground.length(level, l.x, l.z, l.layer, x, z, layerOf(item)) / (if level > 3 then Config.carry.swimEmpty else Config.carry.empty)
		local back = Ground.length(level, x, z, layerOf(item), TUB[1], TUB[2], FLOOR) / carrySpeed(s, id)
		local seconds = walk + back + 1
		if seconds > limit or (item.finish ~= nil and scene.now + walk > item.finish) then
			continue
		end
		local rate = (if id == "heart" then Config.prices.heart else Score.price(id)) / seconds
		for _, q in scene.bots do
			local p = s.players[tostring(q.id)]
			if q ~= b and p and p.state == "house" and p.holds == nil and Geo.distance(q.legs.x, q.legs.z, x, z) < Geo.distance(l.x, l.z, x, z) then
				rate *= 0.3
			end
		end
		if id == b.target then
			rate *= 1.3
		end
		if b.kind.wary and s.run.phase == "quiet" and lit(s, scene.pose, item.x, item.y, item.z) then
			rate *= 0.2 -- на свету не берут, найдётся другое
		end
		if rate > bestRate then
			best, bestRate = id, rate
		end
	end
	return best
end

local function headForItem(b: Bot, s: Snapshot, scene: Scene, id: string): boolean
	local item = s.items[id]
	if item == nil or not there(item) then
		return false
	end
	b.target = id
	local x, z = spot(id, item)
	go(b, x, z, layerOf(item))
	return true
end

-- Рядом тащат тяжёлое в одиночку: берётся вторым.
local function headForHelp(b: Bot, s: Snapshot, scene: Scene): boolean
	for _, q in scene.bots do
		local p = s.players[tostring(q.id)]
		if q ~= b and p and p.leads and p.helper == nil and p.state == "house" and p.alarm == nil then
			local d = Geo.distance(b.legs.x, b.legs.z, q.legs.x, q.legs.z)
			if d < 45 and Geo.distance(q.legs.x, q.legs.z, TUB[1], TUB[2]) > 20 then
				b.target = p.holds
				go(b, math.round(q.legs.x / 2) * 2, math.round(q.legs.z / 2) * 2, q.legs.layer)
				return true
			end
		end
	end
	return false
end

local function stealable(s: Snapshot): number
	local n = 0
	for id, item in s.items do
		if id ~= "heart" and (item.state == "shelf" or item.state == "floor") then
			n += 1
		end
	end
	return n
end

local function inTub(s: Snapshot): number
	local n = 0
	for _, item in s.items do
		n += if item.state == "tub" then 1 else 0
	end
	return n
end

-- ── Тихая часть ─────────────────────────────────────────

local function wantsDive(b: Bot, s: Snapshot, now: number): boolean
	local how = b.kind.dive
	if how == "never" or s.items.heart.state ~= "chest" then
		return false
	end
	if how == "first" then
		return true
	end
	-- опытные сначала выносят дом, потом лезут за Сердцем
	local spent = (now - s.run.start) / math.max(1, (s.run.finish or now) - s.run.start)
	return stealable(s) == 0 and s.run.stage >= 4 or spent > 0.6
end

local function closest(b: Bot, s: Snapshot, scene: Scene, x: number, z: number): boolean
	local mine = Geo.distance(b.legs.x, b.legs.z, x, z)
	for _, q in scene.bots do
		local p = s.players[tostring(q.id)]
		if q ~= b and q.kind.dive ~= "never" and p and p.state == "house" and p.holds == nil and Geo.distance(q.legs.x, q.legs.z, x, z) < mine then
			return false
		end
	end
	return true
end

local function carry(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local now = scene.now
	local lead = if p.leads ~= true and p.helper ~= nil then scene.near.players else nil
	local at = if lead and p.helper then lead[tostring(p.helper)] else nil
	if at then
		go(b, math.round(at.x / 2) * 2, math.round(at.z / 2) * 2)
		return
	end
	if b.kind.wary and now >= b.braveUntil then
		local l, pose = b.legs, scene.pose
		if threat(s, pose, l) then
			local x, z = cover(b, pose)
			if x and z and wait(b, now) then
				go(b, x, z)
				return
			end
		elseif sweeping(s) or dangerAhead(b, s, scene) then
			if wait(b, now) then
				halt(b)
				return
			end
		else
			b.hideFrom = nil
		end
	end
	go(b, TUB[1], TUB[2])
end

local function alarmed(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local a = p.alarm :: any
	if a.trust or b.kind.plan == "grief" then
		if b.kind.polite then
			halt(b)
		end
	elseif scene.now - a.start > b.kind.react[1] + b.ping / 2 and b.kind.polite then
		local x, z = cover(b, scene.pose)
		if x and z then
			go(b, x, z)
		end
	end
end

local function drinking(s: Snapshot): boolean
	return s.tea.state == "drinking"
end

local function quietNewcomer(b: Bot, s: Snapshot, scene: Scene): boolean
	if b.stray then
		return false
	end
	local l = b.legs
	local step = Guide.step(s, b.id, scene.now, l.x, l.y, l.z, scene.near, true)
	if step == nil then
		return false
	end
	if step.key == "guide.stairs" then
		-- наверх ведут только за компасом и портретом
		local best, bestD = nil, math.huge
		for id, item in s.items do
			if there(item) and layerOf(item) == GALLERY then
				local d = Geo.distance(l.x, l.z, item.x, item.z)
				if d < bestD then
					best, bestD = id, d
				end
			end
		end
		return best ~= nil and headForItem(b, s, scene, best)
	elseif step.y >= Layout.gallery.top and step.key == "guide.grab" then
		go(b, math.round(step.x), math.round(step.z), GALLERY)
	elseif step.key == "guide.give" or step.key == "guide.serve" or step.key == "guide.pepper" then
		go(b, math.round(step.x / 4) * 4, math.round(step.z / 4) * 4)
	else
		go(b, math.round(step.x), math.round(step.z))
	end
	return true
end

-- Просьба хозяина: каждый решает один раз. Идёт ближайший из согласных; с пустыми полками согласен любой.
local function favour(b: Bot, s: Snapshot, scene: Scene): boolean
	local f = s.favour
	if f == nil or f.state ~= "wait" then
		return false
	end
	if b.favour ~= f.start then
		b.favour, b.helps = f.start, chance(b, b.kind.help)
	end
	if not (b.helps or stealable(s) <= 1) or not closest(b, s, scene, f.x, f.z) then
		return false
	end
	b.target = nil
	go(b, f.x, f.z)
	return true
end

local function quiet(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local now, pose, l = scene.now, scene.pose, b.legs
	if p.alarm then
		alarmed(b, s, p, scene)
		return
	end
	if p.holds == "tea" or p.holds == "favour" or p.holds == "pepper" then
		go(b, math.round(pose.x / 4) * 4, math.round(pose.z / 4) * 4)
		return
	elseif p.holds ~= nil then
		carry(b, s, p, scene)
		return
	end
	if favour(b, s, scene) or (b.kind.newcomer and quietNewcomer(b, s, scene)) then
		return
	end
	if b.kind.gongAfter ~= nil and inTub(s) >= (b.kind.gongAfter :: number) then
		b.errand = "gong"
		go(b, S.gong.x, S.gong.z)
		return
	end
	local dive = wantsDive(b, s, now)
	if dive and drinking(s) and s.tea.divers < Config.tea.seats and closest(b, s, scene, S.chairMouth.x, S.chairMouth.z) then
		go(b, S.chairMouth.x, S.chairMouth.z)
		return
	end
	if dive and s.tea.state == "ready" and closest(b, s, scene, S.kettle.x, S.kettle.z) then
		b.target = nil
		go(b, S.kettle.x, S.kettle.z)
		return
	end
	-- Сердце уже у друга: перец вытащит его раньше
	if s.host.belly and b.kind.dive ~= "never" and stealable(s) == 0 and s.pepper.state == "table" and closest(b, s, scene, S.pepper.x, S.pepper.z) then
		go(b, S.pepper.x, S.pepper.z)
		return
	end
	if headForHelp(b, s, scene) then
		return
	end
	local id = bestItem(b, s, scene, math.huge)
	if id and headForItem(b, s, scene, id) then
		local item = s.items[id]
		-- вещь на свету не берут: ждут рядом
		if b.kind.wary and Geo.distance(l.x, l.z, item.x, item.z) < 12 and (lit(s, pose, item.x, item.y, item.z) or threat(s, pose, l)) and wait(b, now) then
			halt(b)
		end
		return
	end
	b.target = nil
	b.idle = if drinking(s) then "yawn" else "empty"
	go(b, 14, 8)
end

-- Вредный: берёт вещь, встаёт на свет и молчит. Между делом бьёт в гонг и сыплет перец.
local function grief(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local pose = scene.pose
	if p.holds ~= nil then
		go(b, math.round(pose.x / 4) * 4, math.round(pose.z / 4) * 4)
		return
	end
	if b.errand == nil then
		b.errand = if chance(b, 0.4) then "gong" else "loot"
	end
	if b.errand == "gong" then
		go(b, S.gong.x, S.gong.z)
		return
	end
	local id = bestItem(b, s, scene, math.huge)
	if not (id and headForItem(b, s, scene, id)) then
		b.errand = "gong"
	end
end

-- ── Внутри ──────────────────────────────────────────────

local function anchorAhead(b: Bot, goalS: number, now: number): boolean
	local s = Hold.along(b.legs.z)
	local dir = math.sign(goalS - s)
	for i, a in HOLD.anchors do
		local left = (a[1] - s) * dir
		if left > 2.5 and left < 7 then
			local at = Hold.anchor(i, now + left / Config.carry.empty)
			if math.abs(at.x - b.legs.x) < 4.5 and chance(b, b.kind.dodge) then
				return true
			end
		end
	end
	return false
end

local function hold(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local now = scene.now
	local at: { x: number, z: number } = Hold.bell
	local wait = if p.bellAt ~= nil then p.bellAt - now else 0
	if b.kind.newcomer then
		local step = Guide.step(s, b.id, now, b.legs.x, b.legs.y, b.legs.z, scene.near)
		at = step or at
	elseif not s.host.belly and s.items.heart.state == "chest" and (p.voluntary or wait > 8) then
		at = Hold.chest
	end
	local goalS = Hold.along(at.z)
	local here = Hold.along(b.legs.z)
	if not b.kind.newcomer and (p.holdFinish or 0) - now > 20 then
		for i, got in s.pearls do
			local ps = Hold.along(Hold.pearls[i].z)
			if not got and math.abs(ps - here) < 9 and (ps - here) * (goalS - here) >= 0 and b.kind.plan == "play" then
				at, goalS = Hold.pearls[i], ps
				break
			end
		end
	end
	if math.abs(goalS - here) < 2 and at == Hold.bell and wait > 0 then
		b.idle = "bell"
	end
	-- на канат заходят с края
	local rope = HOLD.gapRope
	if here <= rope.from and goalS > rope.from then
		goalS = rope.from - 1.5
		at = { x = HOLD.origin.x, z = HOLD.origin.z + goalS }
	elseif here >= rope.to and goalS < rope.to then
		goalS = rope.to + 1.5
		at = { x = HOLD.origin.x, z = HOLD.origin.z + goalS }
	end
	if anchorAhead(b, goalS, now) then
		halt(b)
		return
	end
	local side = math.clamp(at.x - HOLD.origin.x, -4, 4)
	go(b, HOLD.origin.x + side, HOLD.origin.z + goalS)
end

-- ── Громкая часть ───────────────────────────────────────

local function toWheel(b: Bot, s: Snapshot, now: number): number
	local level = Water.level(s.water, now)
	local l = b.legs
	return Ground.length(level, l.x, l.z, l.layer, WHEEL.x, WHEEL.z, WHEEL.layer) / (if level > 3 then 12 else 16)
end

local function toTub(b: Bot, s: Snapshot)
	local t = Geo.railAt(Layout.rail, s.tub.s)
	go(b, t.x, math.min(48, math.round(t.z)))
end

-- Сколько людей крутит колесо или уже ближе к нему.
local function atWheel(b: Bot, s: Snapshot, scene: Scene): number
	local n = 0
	for _, q in scene.bots do
		local p = s.players[tostring(q.id)]
		if q ~= b and p and p.state == "house" and p.rope == nil then
			local d = Geo.distance(q.legs.x, q.legs.z, WHEEL.x, WHEEL.z)
			if p.turning or (q.legs.layer ~= FLOOR and (q.legs.layer > b.legs.layer or d < Geo.distance(b.legs.x, b.legs.z, WHEEL.x, WHEEL.z))) then
				n += 1
			end
		end
	end
	return n
end

local function loud(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local now, l = scene.now, b.legs
	if not b.loudSeen then
		b.loudSeen = true
		b.target = nil
		b.lostUntil = now + roll(b, b.kind.lost)
		b.stray = chance(b, b.kind.stray)
		b.greed = roll(b, b.kind.greed)
	end
	if p.rope then
		halt(b)
		return
	end
	if p.state == "tub" then
		halt(b)
		b.idle = if s.tub.state == "sailing" then nil else "tub"
		return
	end
	if now < b.lostUntil then
		halt(b)
		return
	end
	if b.kind.plan == "grief" then
		toTub(b, s)
		return
	end
	if p.holds ~= nil then
		toTub(b, s)
		return
	end
	local spent = now - s.run.start
	if s.wheel.openAt ~= nil then
		local id = if spent < b.greed then bestItem(b, s, scene, b.greed - spent) else nil
		if not (id and headForItem(b, s, scene, id)) then
			b.target = nil
			toTub(b, s)
		end
		return
	end
	if b.kind.newcomer then
		-- увидел, как рядом плывёт добыча, и забыл про колесо
		local id = if b.stray then bestItem(b, s, scene, 20) else nil
		if id and headForItem(b, s, scene, id) then
			return
		end
		local step = Guide.step(s, b.id, now, l.x, l.y, l.z, scene.near)
		if step and step.key ~= "guide.wheel" and step.key ~= "guide.stairs" then
			go(b, math.round(step.x / 4) * 4, math.round(step.z / 4) * 4)
			return
		end
	else
		local free = (s.wheel.freeAt or now) - now
		local spare = free - toWheel(b, s, now) - 1
		local enough = atWheel(b, s, scene) >= 2
		local limit = if enough then Config.loud.time - spent - 25 else spare
		local id = if limit > 2 then bestItem(b, s, scene, limit) else nil
		if id and headForItem(b, s, scene, id) then
			return
		end
		b.target = nil
		if enough then
			toTub(b, s)
			b.idle = "gate"
			return
		end
	end
	go(b, WHEEL.x, WHEEL.z, WHEEL.layer)
	if l.layer == GALLERY and Geo.distance(l.x, l.z, WHEEL.x, WHEEL.z) < Config.loud.wheelRange and now < (s.wheel.freeAt or now) then
		b.idle = "wheel"
	end
end

-- ── Удары ───────────────────────────────────────────────

local function notice(b: Bot, a: Types.Attack, now: number)
	b.attack = a.seq
	if not chance(b, b.kind.dodge) then
		return
	end
	local l = b.legs
	local from = now + roll(b, b.kind.react)
	local dx, dz = l.x - a.x, l.z - a.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	if a.kind == "slam" then
		if l.layer == GALLERY then
			return
		end
		if d < A.slam.radius + 2 then
			local far = A.slam.radius + 3
			b.dodge = { x = a.x + dx / d * far, z = a.z + dz / d * far, from = from, stop = a.hit }
		end
		-- кольцо догонит позже: прыгает, когда волна подойдёт
		local at = math.max(d, A.slam.radius + 3)
		if at < A.slam.ringTo + 3 then
			b.jumpAt = a.hit + (at - A.slam.radius) / A.slam.ringSpeed - 0.15 + (Rng.next(b.rng) - 0.5) * 2 * b.kind.aimError
		end
		return
	end
	local fx, fz = Geo.forward(a.yaw)
	local along, side = dx * fx + dz * fz, dx * fz - dz * fx
	local half = (if a.kind == "ram" then A.ram.width else A.rope.width) / 2
	if along < -2 or math.abs(side) > half + 1.5 or (a.kind == "ram" and l.layer == GALLERY) then
		return
	end
	local dir = if side >= 0 then 1 else -1
	-- у стены отступают в другую сторону
	local level = 0
	local step = half + 2.5
	local x, z = l.x + fz * dir * (step - math.abs(side)), l.z - fx * dir * (step - math.abs(side))
	if not Ground.free(level, x, z, l.layer) then
		x, z = l.x - fz * dir * (step + math.abs(side)), l.z + fx * dir * (step + math.abs(side))
	end
	b.dodge = { x = x, z = z, from = from, stop = a.hit + 0.3 }
end

-- ── Кнопка ──────────────────────────────────────────────

local function wants(b: Bot, s: Snapshot, p: PlayerView, o: Offer.Offer): boolean
	local action = o.action
	if action == "polite" then
		return b.kind.polite
	elseif action == "take" then
		if b.kind.plan == "grief" then
			return s.run.phase == "quiet"
		end
		return s.run.phase == "quiet" or p.turning ~= true
	elseif action == "tea" then
		return b.kind.newcomer or (b.goal ~= nil and b.goal.x == S.kettle.x and b.goal.z == S.kettle.z)
	elseif action == "dive" then
		return b.kind.dive ~= "never"
	elseif action == "gong" then
		return b.errand == "gong"
	elseif action == "stand" then
		return b.kind.plan == "grief" and chance(b, 0.02)
	elseif action == "swing" then
		local goal = b.goal
		return goal ~= nil and math.abs(goal.z - b.legs.z) < 3 and math.abs(Hold.along(b.legs.z) - 77) < 8
	elseif action == "row" then
		return b.kind.plan ~= "grief"
	end
	return true
end

-- Канат и гребля: стучит по кнопке, пока видит её.
local function tap(b: Bot, s: Snapshot, p: PlayerView, now: number): boolean
	local action = if p.rope then "struggle" elseif p.state == "tub" and s.tub.state == "sailing" and b.kind.plan ~= "grief" then "row" else nil
	if action == nil then
		b.rope = nil
		return false
	end
	if b.rope == nil then
		b.rope = now
		local slow = if chance(b, b.kind.miss) then 0.8 else 0
		b.tapAt = now + roll(b, b.kind.react) + slow
	end
	while now >= b.tapAt do
		press(b, b.tapAt, action)
		b.tapAt += 1 / roll(b, b.kind.taps)
	end
	return true
end

local function finger(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	local now, l = scene.now, b.legs
	if tap(b, s, p, now) then
		return
	end
	local o = Offer.best(s, b.id, l.x, l.y, l.z, now, scene.near)
	if o == nil or not wants(b, s, p, o) or (now < b.busyUntil and not o.urgent) then
		b.want = nil
		return
	end
	local key = `{o.action} {o.arg} {if p.alarm then p.alarm.start else 0}`
	local last = b.pressed
	if last and last.key == key and now - last.at < 0.6 + b.ping then
		return -- ответ ещё в дороге
	end
	local want = b.want
	if want == nil or want.key ~= key then
		-- прозевал: заметит, но поздно
		local late = if o.urgent and chance(b, b.kind.miss) then Rng.range(b.rng, 0.8, 2) else 0
		b.want = { key = key, at = now + roll(b, b.kind.react) + late }
		return
	end
	if now >= want.at then
		press(b, now, o.action, o.arg)
		b.pressed = { key = key, at = now }
		b.want = nil
		if o.action == "gong" then
			b.errand = nil
		end
		if o.action == "put" or o.action == "take" then
			b.stray = chance(b, b.kind.stray)
			if s.run.phase == "quiet" then
				b.busyUntil = now + 0.1 + roll(b, b.kind.pause)
			end
		end
	end
end

-- ── Шаг ─────────────────────────────────────────────────

local function think(b: Bot, s: Snapshot, p: PlayerView, scene: Scene)
	b.idle = nil
	local phase = s.run.phase
	if b.kind.plan == "idle" or phase == "result" then
		halt(b)
	elseif p.state == "hold" then
		hold(b, s, p, scene)
	elseif phase == "door" then
		go(b, if b.id % 2 == 0 then 12 else -12, 10)
	elseif phase == "quiet" then
		if b.kind.plan == "grief" and not p.alarm then
			grief(b, s, p, scene)
		else
			quiet(b, s, p, scene)
		end
	else
		loud(b, s, p, scene)
	end
end

function Bot.step(b: Bot, s: Snapshot, scene: Scene)
	local now = scene.now
	local p = s.players[tostring(b.id)]
	if p == nil or p.state == "moving" or p.state == "wait" then
		b.idle = nil
		return
	end
	if b.kind.plan ~= "idle" then
		finger(b, s, p, scene)
	end
	local a = s.host.attack
	if a and a.seq ~= b.attack and p.state == "house" and b.kind.plan ~= "idle" then
		notice(b, a, now)
	end
	if b.jumpAt and now >= b.jumpAt then
		b.jumpAt = nil
		if p.state == "house" and p.down == nil and p.rope == nil then
			Legs.jump(b.legs, s, now)
		end
	end
	local d = b.dodge
	if d and now >= d.stop then
		b.dodge = nil
		b.thinkAt = now
	elseif d and now >= d.from then
		go(b, d.x, d.z, if b.legs.layer == GALLERY then GALLERY else FLOOR)
		return
	end
	if now >= b.thinkAt then
		b.thinkAt = now + Rng.range(b.rng, 0.15, 0.35)
		think(b, s, p, scene)
		-- после дела переводит дух, но с добычей в руках не стоит
		if now < b.busyUntil and p.holds == nil and p.state == "house" and s.run.phase == "quiet" and not p.alarm then
			halt(b)
		end
	end
end

Bot.stealable = stealable

function Bot.tubAt(s: Snapshot): { x: number, z: number }
	return Geo.railAt(Layout.rail, s.tub.s)
end

-- Уже у цели: стоять можно.
function Bot.close(b: Bot): boolean
	local g = b.goal
	return g == nil or Geo.distance(b.legs.x, b.legs.z, g.x, g.z) < 4
end

-- Как бот пройдёт разрыв в трюме: сколько ждёт бочку и сорвётся ли.
function Bot.crossing(b: Bot): (number, boolean)
	return Rng.range(b.rng, 0.3, 1.4), chance(b, b.kind.slips)
end

return Bot
