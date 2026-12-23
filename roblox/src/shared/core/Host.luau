--!strict
-- Морж в тихой части: дела по дому и просьбы, взгляд, «!», возврат вещей, чай и зевок. Здесь же вдох и чих для обеих частей.
local Config = require("./Config")
local Crew = require("./Crew")
local Favour = require("./Favour")
local Geo = require("./Geo")
local Layout = require("./Layout")
local Rng = require("./Rng")
local Score = require("./Score")
local Types = require("./Types")
local Walk = require("./Walk")

type World = Types.World
type Player = Types.Player
type Item = Types.Item
type Host = Types.Host

local Host = {}

local C = Config.host
local G = Config.gaze
local PI = math.pi
local SPOTS = Layout.spots
local GALLERY = Layout.gallery.top - 2 -- выше этого в тихой части никого не видно
local STAND = { x = 13.3, z = -8 } -- перед креслом

local chores: { [string]: Layout.Chore } = {}
local others: { string } = {}
for _, c in Layout.chores do
	chores[c.id] = c
	if c.id ~= C.firstChore then
		table.insert(others, c.id)
	end
end

-- Когда он смотрит. Чай, зевок и чих — не до того; гармонь и поклон — глаза закрыты.
local GAZING = { walk = true, look = true, chore = true, search = true, putback = true, hiccup = true, stare = true }
-- От этих занятий его можно оторвать: чашкой, просимым, «!», брошенной вещью.
local FREE = { walk = true, look = true, chore = true, search = true, putback = true, hiccup = true }

function Host.new(now: number): Host
	return {
		x = SPOTS.greet.x,
		y = 0,
		z = SPOTS.greet.z,
		yaw = SPOTS.greet.yaw,
		speed = 0,
		act = "greet",
		start = now,
		chore = C.firstChore,
		choreLeft = C.firstChoreTime,
		bag = {},
		teaAgain = false,
		path = {},
		at = 1,
		seat = 0,
		seatFrom = { x = STAND.x, z = STAND.z },
		carry = {},
		drink = false,
		lookYaw = 0,
		lookSide = 1,
		quietUntil = 0,
		asked = false,
		seq = 0,
		struck = false,
		done = {},
		kind = "slam" :: "slam",
		raged = false,
		railFrom = 0,
		railTo = 0,
		from = { x = 0, z = 0 },
		nextAttack = 0,
		repeats = 0,
		preyUntil = 0,
		pathAt = 0,
		dry = 0,
		landed = false,
		spot = { x = 0, z = 0, hits = 0, most = 1 },
		roam = 0,
		stillFrom = now,
		stillX = 0,
		stillZ = 0,
		onRail = false,
		s = 0,
	} :: Host
end

function Host.setAct(w: World, act: string, seconds: number?, target: number?)
	local h = w.host
	h.act = act
	h.start = w.now
	h.finish = if seconds ~= nil then w.now + seconds else nil
	h.target = target
	h.why = nil
end

function Host.gazing(w: World): boolean
	local h = w.host
	if w.phase ~= "quiet" or not (GAZING :: { [string]: boolean })[h.act] then
		return false
	end
	return h.act ~= "chore" or chores[h.chore].gaze
end

function Host.range(w: World): number
	return Score.rule(w.level, "range", G.range)
end

local function isFree(h: Host): boolean
	return (FREE :: { [string]: boolean })[h.act] == true
end

-- Украдено ли то, что нужно для дела.
local function missing(w: World, chore: string): boolean
	local need = (Layout.choreNeeds :: { [string]: string })[chore]
	if need == nil then
		return false
	end
	local state = w.items[need].state
	return state ~= "shelf" and state ~= "locked" and state ~= "host"
end

local function pickChore(w: World)
	local h = w.host
	if #h.bag == 0 then
		h.bag = table.clone(others)
		if h.teaAgain then
			table.insert(h.bag, C.firstChore)
		end
		h.teaAgain = true
		Rng.shuffle(w.rng, h.bag)
		if h.bag[#h.bag] == h.chore then
			h.bag[1], h.bag[#h.bag] = h.bag[#h.bag], h.bag[1]
		end
	end
	h.chore = table.remove(h.bag) :: string
	h.choreLeft = chores[h.chore].time
	h.asked = false
end

-- Решает, куда идти теперь: сначала вернуть вещи, потом кресло с чаем, потом дело.
local function nextMove(w: World)
	local h = w.host
	h.grab = nil
	h.lookSide = if Rng.next(w.rng) < 0.5 then 1 else -1
	local first = h.carry[1]
	if first ~= nil then
		local home = w.items[first].home
		Host.setAct(w, "putback")
		Walk.go(h, home.x, home.z)
	elseif h.drink then
		Host.setAct(w, "walk")
		Walk.go(h, STAND.x, STAND.z)
	else
		local c = chores[h.chore]
		Host.setAct(w, "walk")
		Walk.go(h, c.x, c.z)
	end
end

-- Гармонь на время игры у него в руках. Стащить её прямо из-под ласт можно: глаза закрыты.
local function takeToy(w: World)
	local toy = w.items.accordion
	if w.host.chore == "accordion" and toy.state == "shelf" then
		Crew.place(w, toy, "host", SPOTS.hostChair.x, 4, SPOTS.hostChair.z)
	end
end

local function returnToy(w: World)
	local toy = w.items.accordion
	if toy.state == "host" and table.find(w.host.carry, "accordion") == nil then
		Crew.place(w, toy, "shelf", toy.home.x, toy.home.y, toy.home.z)
	end
end

-- Запоминает, сколько осталось до конца дела.
local function interrupt(w: World)
	local h = w.host
	if h.act == "chore" then
		h.choreLeft = math.max(2, (h.finish or w.now) - w.now)
		returnToy(w)
	end
	h.speed = 0
end

local function look(w: World, seconds: number)
	local h = w.host
	Host.setAct(w, "look", seconds)
	h.lookYaw = h.yaw
	Crew.emit(w, "look", { chore = h.chore })
end

function Host.startQuiet(w: World)
	nextMove(w)
end

-- Осмотр: поднимает голову, ведёт взгляд в одну сторону до упора, потом через середину в другую.
-- Угол считаем по времени: ближайшим поворотом он пошёл бы через спину.
local function sweep(w: World, dt: number)
	local h = w.host
	local k = (w.now - h.start) / math.max(0.1, (h.finish or w.now) - h.start)
	local side: number
	if k < 0.4 then
		side = math.max(0, k - 0.1) / 0.3
	else
		side = math.max(-1, 1 - (k - 0.4) / 0.27)
	end
	Walk.face(h, h.lookYaw + h.lookSide * side * C.lookSweep, C.turnRate, dt)
end

-- ── Взгляд ──────────────────────────────────────────────

local function hidden(w: World, p: Player): boolean
	return p.y >= GALLERY or Geo.hidden(w.host.x, w.host.z, p.x, p.y, p.z, Layout.occluders)
end

local function visible(w: World, x: number, y: number, z: number): boolean
	return y < GALLERY and z <= Layout.door.z and Geo.sees(w.host, x, y, z, Host.range(w), G.angle, Layout.occluders, G.edgeForgive)
end

local function group(w: World, p: Player): { Player }
	local other = if p.partner ~= nil then w.players[p.partner] else nil
	return if other then { p, other } else { p }
end

local function alarm(w: World, p: Player)
	local h = w.host
	local pair = group(w, p)
	local bluffs = 0
	for _, q in pair do
		if q.alarmAt == nil or w.now - q.alarmAt > G.bluffReset then
			q.bluffs = 0
		end
		bluffs = math.max(bluffs, q.bluffs)
	end
	local window = G.politeTime[math.min(bluffs + 1, #G.politeTime)]
	for _, q in pair do
		q.alarm = { start = w.now, finish = w.now + window, trust = bluffs < #G.politeTime }
		q.alarmAt = w.now
		q.stats.alarms += 1
		Crew.emit(w, "alarm", { id = q.id, item = p.holds })
	end
	h.alarmAt = w.now
	if h.act ~= "stare" then
		interrupt(w)
		Walk.stop(h)
		Host.setAct(w, "stare", nil, p.id)
	end
end

local function catch(w: World, p: Player)
	local h = w.host
	local button = Crew.charge(w, p)
	p.stats.caught += 1
	Crew.emit(w, "caught", { id = p.id, item = p.holds, button = button })
	for _, q in w.list do
		q.alarm = nil
		q.seen = 0
	end
	h.quietUntil = w.now + G.catchTravelMax + G.afterCatch
	h.grab = p.holds
	Host.setAct(w, "take", nil, p.id)
	Walk.go(h, p.x, p.z)
end

-- «Вежливо». Верит два раза подряд, на третий забирает вещь сразу.
function Host.polite(w: World, p: Player): boolean
	local a = p.alarm
	if a == nil then
		return false
	end
	if not a.trust then
		catch(w, p)
		return false
	end
	for _, q in group(w, p) do
		q.alarm = nil
		q.seen = 0
		q.bluffs += 1
		q.smile = w.now + G.smileTime
		q.safe = w.now + G.smileTime + G.immunity
	end
	p.stats.polite += 1
	Crew.emit(w, "polite", { id = p.id, item = p.holds })
	local h = w.host
	if h.act == "stare" then
		h.target = p.id
		h.finish = w.now + G.smileTime
	end
	return true
end

-- Сбросил персонажа во время «!»: всё равно что попался. Вещь остаётся там, где он стоял, морж идёт за ней.
function Host.flee(w: World, p: Player)
	catch(w, p)
	Crew.release(w, p)
	local h = w.host
	h.target = if h.grab ~= nil then w.items[h.grab].by else nil
end

-- Чашка, перечница и просимое — не добыча, с ними видеть можно.
local function carriesLoot(w: World, p: Player): boolean
	return Crew.loot(w, p) ~= nil
end

local function watch(w: World, dt: number)
	local h = w.host
	local step = dt / G.exposure
	local gazing = Host.gazing(w) and w.now >= h.quietUntil
	for _, p in w.list do
		if p.alarm then
			continue
		end
		local seen = gazing
			and p.state == "house"
			and carriesLoot(w, p)
			and (p.safe == nil or w.now >= p.safe)
			and visible(w, p.x, p.y, p.z)
		p.seen = math.clamp(p.seen + (if seen then step else -step), 0, 1)
		if p.seen >= 1 - 1e-6 and seen then
			alarm(w, p)
		end
	end
	for _, p in w.list do
		local a = p.alarm
		if a == nil then
			continue
		end
		local lost = p.state ~= "house" or not carriesLoot(w, p)
		if not lost then
			lost = true
			for _, q in group(w, p) do
				lost = lost and hidden(w, q)
			end
		end
		if lost then
			p.alarm = nil
			p.seen = 0
			if h.act == "stare" and h.target == p.id then
				h.finish = w.now + C.stareAfter
			end
		elseif w.now >= a.finish + math.clamp(p.ping, 0, G.latencyGrace) then
			catch(w, p)
			return
		end
	end
	-- брошенная вещь на виду
	if not gazing or not isFree(h) or h.seat > 0 then
		return
	end
	for _, item in w.order do
		if item.state ~= "floor" then
			continue
		end
		if visible(w, item.x, item.y, item.z) then
			item.noticed += dt
			if item.noticed >= Config.quiet.droppedNoticeTime then
				interrupt(w)
				h.grab = item.id
				Host.setAct(w, "take")
				Walk.go(h, item.x, item.z)
				return
			end
		else
			item.noticed = 0
		end
	end
end

-- ── Занятия ─────────────────────────────────────────────

-- Берёт вещь: у пойманного из рук или с пола.
local function grab(w: World)
	local h = w.host
	local id = h.grab
	h.grab = nil
	h.quietUntil = w.now + G.afterCatch
	local item = if id ~= nil then w.items[id] else nil
	if item and (item.state == "floor" or item.state == "held") then
		local by = item.by
		local holder = if by ~= nil then w.players[by] else nil
		if holder then
			Crew.release(w, holder, true)
		end
		Crew.place(w, item, "host", item.x, item.y, item.z)
		table.insert(h.carry, item.id)
		Crew.emit(w, "take", { item = item.id, x = item.x, z = item.z })
	end
	nextMove(w)
end

local function putback(w: World)
	local h = w.host
	local item = w.items[table.remove(h.carry, 1) :: string]
	Crew.place(w, item, "shelf", item.home.x, item.home.y, item.home.z)
	Crew.emit(w, "shelf", { item = item.id, x = item.x, z = item.z })
	nextMove(w)
end

local function openMore(w: World)
	w.stage += 1
	local list = {}
	for _, item in w.order do
		if item.state == "locked" and item.open <= w.stage then
			item.state = "shelf"
			table.insert(list, item.id)
		end
	end
	if #list > 0 then
		Crew.emit(w, "open", { items = list })
	end
end

-- Полки пусты, а запертое ещё есть: открывает сам. Иначе компания ждёт, пока он пьёт чай и зевает.
local function restock(w: World)
	local locked = false
	for _, item in w.order do
		if item.id ~= "heart" and (item.state == "shelf" or item.state == "floor") then
			w.bareFrom = nil
			return
		end
		locked = locked or item.state == "locked"
	end
	w.bareFrom = w.bareFrom or w.now
	if locked and w.now - (w.bareFrom :: number) >= Config.quiet.restock then
		w.bareFrom = nil
		openMore(w)
	end
end

local function arrive(w: World, dt: number)
	local h = w.host
	if h.drink then
		Host.setAct(w, "sip", Config.tea.sip)
		return
	end
	local c = chores[h.chore]
	if not Walk.face(h, c.yaw, C.turnRate, dt) then
		return
	end
	if missing(w, h.chore) then
		Host.setAct(w, "search", C.searchTime)
		h.lookYaw = h.yaw
		return
	end
	Host.setAct(w, "chore", h.choreLeft)
	takeToy(w)
	Crew.emit(w, "chore", { chore = h.chore })
end

local function finishChore(w: World)
	returnToy(w)
	openMore(w)
	pickChore(w)
	look(w, Score.rule(w.level, "lookTime", C.lookTime))
end

local function endYawn(w: World)
	w.host.drink = false
	w.divers = 0
	w.tea = { state = "brewing", at = w.now + Config.tea.again }
	nextMove(w)
end

-- Садится и встаёт плавно. Пока не встал, идти не может.
function Host.sit(h: Host, want: number, dt: number)
	if h.seat == want then
		return
	end
	local chair = SPOTS.hostChair
	if h.seat == 0 then
		h.seatFrom.x, h.seatFrom.z = h.x, h.z
	end
	local step = dt / C.hop
	h.seat = if want > h.seat then math.min(want, h.seat + step) else math.max(want, h.seat - step)
	h.x = h.seatFrom.x + (chair.x - h.seatFrom.x) * h.seat
	h.z = h.seatFrom.z + (chair.z - h.seatFrom.z) * h.seat
	h.y = 4 * math.sin(h.seat * PI / 2)
end

local function wantsSeat(h: Host): boolean
	return h.act == "sip" or h.act == "yawn" or (h.act == "chore" and h.chore == "accordion")
end

local function done(w: World): boolean
	local finish = w.host.finish
	return finish ~= nil and w.now >= finish
end

-- Вдох перед чихом. Бросает всё, чем занят.
function Host.inhale(w: World, id: number?)
	local h = w.host
	interrupt(w)
	Walk.stop(h)
	h.attack = nil
	h.grab = nil
	h.sneezeAt = w.now + Config.hold.sneezeWindup
	for _, p in w.list do
		p.alarm = nil
		p.rope = nil
	end
	Host.setAct(w, "inhale", Config.hold.sneezeWindup)
	Crew.emit(w, "inhale", { id = id, finish = h.finish })
end

-- Чих: все, кто внутри, вылетают. С Сердцем в тихой части начинается громкая.
local function sneeze(w: World)
	local h = w.host
	h.sneezeAt = nil
	local heart = Crew.heartInside(w)
	Host.setAct(w, "sneeze", C.sneezeTime)
	Crew.emit(w, "sneeze", { finish = h.finish })
	for _, p in w.list do
		if p.state == "hold" or (p.move ~= nil and p.move.after == "hold") then
			Crew.eject(w, p, "sneeze")
		end
	end
	if heart and w.phase == "quiet" then
		w.loudReason = w.loudReason or "heart"
	end
end

-- Общее для обеих частей. true — он занят чихом.
function Host.stepSneeze(w: World, dt: number): boolean
	local h = w.host
	if h.act == "inhale" then
		if h.sneezeAt ~= nil and w.now >= h.sneezeAt then
			sneeze(w)
		end
		return true
	end
	return h.act == "sneeze" and not done(w)
end

local function hiccups(w: World)
	local h = w.host
	if not Crew.someoneInside(w) then
		h.hiccupAt = nil
	elseif h.hiccupAt == nil then
		h.hiccupAt = w.now + Config.hold.hiccupEvery
	elseif w.now >= (h.hiccupAt :: number) and isFree(h) and h.act ~= "putback" and h.seat == 0 then
		interrupt(w)
		Walk.stop(h)
		Host.setAct(w, "hiccup", Config.hold.hiccupWarn)
		h.hiccupAt = w.now + Config.hold.hiccupEvery
	end
end

-- Новичок взял первую вещь: морж оборачивается к нему, что бы ни делал. Но только когда их ничто не разделяет,
-- иначе урок пропадёт: человек за стеной ничего не заметит.
local function teach(w: World)
	local h = w.host
	if not isFree(h) or h.seat > 0 or (h.act == "look" and h.target ~= nil) then
		return
	end
	for _, p in w.list do
		if p.teachAt == nil or w.now < p.teachAt then
			continue
		end
		if p.stats.alarms > 0 then
			p.teachAt = nil -- попался сам, учить уже нечему
		elseif
			p.state == "house"
			and carriesLoot(w, p)
			and p.z <= Layout.door.z
			and Geo.distance(h.x, h.z, p.x, p.z) <= Host.range(w) - G.edgeForgive
			and not hidden(w, p)
		then
			p.teachAt = nil
			interrupt(w)
			Walk.stop(h)
			Host.setAct(w, "look", C.teachLook, p.id)
			Crew.emit(w, "look", { chore = h.chore })
			return
		end
	end
end

local function faceTarget(w: World, dt: number)
	local h = w.host
	local p = if h.target ~= nil then w.players[h.target] else nil
	if p and p.state == "house" and Geo.distance(h.x, h.z, p.x, p.z) > 0.5 then
		Walk.face(h, Geo.yawTo(p.x - h.x, p.z - h.z), C.turnRate, dt)
	end
end

local acts: { [string]: (w: World, dt: number) -> () } = {}

function acts.walk(w: World, dt: number)
	if Walk.follow(w.host, C.walk, dt) then
		arrive(w, dt)
	end
end

function acts.chore(w: World, dt: number)
	local h = w.host
	if h.chore == "accordion" then
		Walk.face(h, SPOTS.hostChair.yaw, C.turnRate, dt)
	end
	if missing(w, h.chore) then
		interrupt(w)
		Host.setAct(w, "search", C.searchTime)
		h.lookYaw = h.yaw
	elseif done(w) then
		finishChore(w)
	elseif not h.asked then
		h.asked = Favour.ask(w, h.chore)
	end
end

function acts.thanks(w: World, dt: number)
	faceTarget(w, dt)
	if done(w) then
		nextMove(w)
	end
end

function acts.look(w: World, dt: number)
	if w.host.target ~= nil then
		faceTarget(w, dt)
	else
		sweep(w, dt)
	end
	if done(w) then
		nextMove(w)
	end
end

function acts.search(w: World, dt: number)
	sweep(w, dt)
	if done(w) then
		pickChore(w)
		nextMove(w)
	end
end

function acts.hiccup(w: World, dt: number)
	if done(w) then
		look(w, C.hiccupLook)
	end
end

function acts.stare(w: World, dt: number)
	faceTarget(w, dt)
	local h = w.host
	if h.finish == nil then
		-- тот, на кого смотрел, пропал, а «!» горит у другого
		local still = if h.target ~= nil then w.players[h.target] else nil
		if still == nil or still.alarm == nil then
			h.target = nil
			for _, p in w.list do
				if p.alarm then
					h.target = p.id
					break
				end
			end
			if h.target == nil then
				h.finish = w.now + C.stareAfter
			end
		end
	elseif done(w) then
		for _, p in w.list do
			if p.alarm then
				h.target, h.finish = p.id, nil
				return
			end
		end
		nextMove(w)
	end
end

function acts.take(w: World, dt: number)
	local h = w.host
	local there = Walk.follow(h, C.angryWalk, dt)
	local p = if h.target ~= nil then w.players[h.target] else nil
	local item = if h.grab ~= nil then w.items[h.grab] else nil
	if item == nil or (item.state ~= "floor" and item.state ~= "held") or (p == nil and item.state == "held") then
		grab(w)
	elseif p then
		if there or w.now - h.start >= G.catchTravelMax or Geo.distance(h.x, h.z, p.x, p.z) <= C.reach then
			grab(w)
		end
	elseif there or Geo.distance(h.x, h.z, item.x, item.z) <= C.reach then
		grab(w)
	end
end

function acts.putback(w: World, dt: number)
	local h = w.host
	local there = Walk.follow(h, C.walk, dt)
	local home = w.items[h.carry[1]].home
	if there or Geo.distance(h.x, h.z, home.x, home.z) <= C.reach then
		putback(w)
	end
end

function acts.sip(w: World, dt: number)
	Walk.face(w.host, SPOTS.hostChair.yaw, C.turnRate, dt)
	if done(w) then
		Host.setAct(w, "yawn", Config.tea.yawn)
		w.divers = 0
		Crew.emit(w, "yawn", { finish = w.host.finish })
	end
end

function acts.yawn(w: World, dt: number)
	Walk.face(w.host, SPOTS.hostChair.yaw, C.turnRate, dt)
	if w.now >= (w.host.finish or 0) + Config.tea.diveGrace then
		endYawn(w)
	end
end

function acts.sneeze(w: World, dt: number)
	-- чай, который он не допил, остывает: чайник ставят заново
	if w.host.drink then
		endYawn(w)
	else
		nextMove(w)
	end
end

function Host.step(w: World, dt: number)
	local h = w.host
	if w.tea.state == "brewing" and w.now >= (w.tea.at or 0) then
		w.tea = { state = "ready" }
		Crew.emit(w, "teaReady")
	end
	Favour.step(w)
	restock(w)
	if h.act == "greet" or Host.stepSneeze(w, dt) then
		return
	end
	local want = if wantsSeat(h) then 1 else 0
	if h.seat ~= want then
		Host.sit(h, want, dt)
		if want == 0 then
			-- встаёт: занятие начнётся, когда он на ногах
			if h.act == "stare" or h.act == "look" then
				faceTarget(w, dt)
			end
			watch(w, dt)
			return
		end
	end
	teach(w)
	hiccups(w)
	acts[h.act](w, dt)
	watch(w, dt)
end

-- Возьмёт ли чашку прямо сейчас. То же уходит в снимок: кнопка не предлагает лишнего.
function Host.thirsty(w: World): boolean
	local h = w.host
	if w.phase ~= "quiet" or not isFree(h) or #h.carry > 0 or Crew.someoneInside(w) then
		return false
	end
	return h.alarmAt == nil or w.now - h.alarmAt >= Config.tea.blockedAfterAlarm
end

-- Возьмёт ли просимое. Руки при этом могут быть заняты: украденное он донесёт потом.
function Host.free(w: World): boolean
	return w.phase == "quiet" and isFree(w.host)
end

-- Принесли просимое: кланяется, закрыв глаза, открывает следующий шкаф и пришивает пуговицу.
function Host.serve(w: World, p: Player): boolean
	local f = w.favour
	if f == nil or f.by ~= p.id or not Host.free(w) then
		return false
	end
	Favour.close(w)
	interrupt(w)
	Walk.stop(w.host)
	Host.setAct(w, "thanks", Config.favour.thanks, p.id)
	local sewn = w.buttons > 0 and w.buttons < w.buttonsMax
	if sewn then
		w.buttons += 1
	end
	p.stats.served += 1
	Crew.emit(w, "served", { id = p.id, favour = f.id, button = sewn })
	openMore(w)
	return true
end

-- Отдали чашку: бросает дело и идёт в кресло.
function Host.giveTea(w: World): boolean
	local h = w.host
	if not Host.thirsty(w) then
		return false
	end
	interrupt(w)
	h.drink = true
	w.tea = { state = "drinking" }
	nextMove(w)
	return true
end

-- Икота, которой он выгоняет засидевшегося.
function Host.hiccup(w: World)
	local h = w.host
	if isFree(h) and h.seat == 0 and h.act ~= "putback" then
		interrupt(w)
		Walk.stop(h)
		Host.setAct(w, "hiccup", Config.hold.hiccupWarn)
	end
end

return Host
