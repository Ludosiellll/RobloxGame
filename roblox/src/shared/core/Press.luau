--!strict
-- Нажатия людей. Каждое проверяет само: часть захода, состояние, расстояние и вид аргумента.
-- Клиенту верить нельзя: arg бывает чем угодно.
local Config = require("./Config")
local Crew = require("./Crew")
local Favour = require("./Favour")
local Geo = require("./Geo")
local Hold = require("./Hold")
local Host = require("./Host")
local Layout = require("./Layout")
local Reach = require("./Reach")
local Storm = require("./Storm")
local Tub = require("./Tub")
local Types = require("./Types")
local Water = require("./Water")

type World = Types.World
type Player = Types.Player
type Item = Types.Item

local Press = {}

local LEAN = 1 -- запас сервера на расстояние сверх задержки связи

local function slack(p: Player): number
	return LEAN + Config.carry.empty * math.clamp(p.ping, 0, 0.25)
end

local function whole(arg: any, max: number): number?
	return if type(arg) == "number" and arg >= 1 and arg <= max and arg % 1 == 0 then arg else nil
end

-- Свободен ли человек действовать: не лежит, не улыбается, не ждёт расправы, не на канате.
local function able(w: World, p: Player): boolean
	return w.now >= (p.down or 0) and w.now >= (p.smile or 0) and p.rope == nil and not Press.frozen(w, p)
end

-- Пойманный стоит, пока морж не заберёт вещь.
function Press.frozen(w: World, p: Player): boolean
	local h = w.host
	if h.act ~= "take" or h.target == nil then
		return false
	end
	return h.target == p.id or p.partner == h.target
end

local function playing(w: World): boolean
	return w.phase == "quiet" or Crew.isLoud(w)
end

local function ashore(w: World, p: Player): boolean
	return playing(w) and p.state == "house" and able(w, p)
end

local actions: { [string]: (w: World, p: Player, arg: any) -> boolean } = {}

local function help(w: World, p: Player, item: Item): boolean
	local by = item.by
	local lead = if by ~= nil then w.players[by] else nil
	if lead == nil or lead == p or item.size ~= "large" or lead.partner ~= nil or not able(w, lead) then
		return false
	end
	if lead.alarm ~= nil or not Reach.near(p.x, p.y, p.z, lead.x, lead.y, lead.z, Config.carry.helperJoin + slack(p), 6) then
		return false
	end
	Crew.join2(w, p, lead)
	Crew.emit(w, "take", { id = p.id, item = item.id, x = p.x, z = p.z })
	return true
end

local function lesson(w: World, p: Player)
	if p.newcomer and not p.taught and w.phase == "quiet" then
		p.taught = true
		p.teachAt = w.now + Config.host.teachDelay
	end
end

function actions.take(w: World, p: Player, arg: any): boolean
	if p.holds ~= nil or type(arg) ~= "string" then
		return false
	end
	local afloat = p.state == "tub" and able(w, p) and Crew.isLoud(w)
	if not ashore(w, p) and not afloat then
		return false
	end
	local item = w.items[arg]
	if item == nil then
		return false
	end
	if item.state == "held" then
		return not afloat and help(w, p, item)
	end
	local h = w.host
	local played = item.state == "host" and h.act == "chore" and h.chore == item.id
	if item.state ~= "shelf" and item.state ~= "floor" and item.state ~= "float" and not played then
		return false
	end
	local y = if item.state == "float" then math.max(item.y, Water.at(w.water, w.now, item.x, item.z)) else item.y
	if not Reach.item(p.x, p.y, p.z, item.x, y, item.z, slack(p)) then
		return false
	end
	Crew.takeItem(w, p, item)
	Crew.emit(w, "take", { id = p.id, item = item.id, x = item.x, z = item.z })
	if item.size == "large" and w.count > 1 then
		Crew.emit(w, "sign", { id = p.id, sign = "help" })
	elseif item.id == "heart" then
		Crew.emit(w, "sign", { id = p.id, sign = "heart" })
	end
	if afloat then
		Crew.putInTub(w, p)
	end
	lesson(w, p)
	return true
end

function actions.help(w: World, p: Player, arg: any): boolean
	if p.holds ~= nil or type(arg) ~= "string" or not ashore(w, p) then
		return false
	end
	local item = w.items[arg]
	return item ~= nil and item.state == "held" and help(w, p, item)
end

function actions.drop(w: World, p: Player): boolean
	-- бросить вещь, чтобы погасить «!», нельзя: спасает только улыбка или стена
	if p.holds == nil or p.alarm ~= nil or not ashore(w, p) then
		return false
	end
	Crew.release(w, p)
	return true
end

function actions.put(w: World, p: Player): boolean
	if p.alarm ~= nil or not ashore(w, p) or Crew.loot(w, p) == nil then
		return false
	end
	if not Reach.tub(p.x, p.z, w.tub.s, Config.quiet.depositRange, slack(p)) then
		return false
	end
	Crew.putInTub(w, p)
	return true
end

function actions.tea(w: World, p: Player): boolean
	if w.phase ~= "quiet" or p.holds ~= nil or w.tea.state ~= "ready" or not ashore(w, p) then
		return false
	end
	if not Reach.kettle(p.x, p.y, p.z, slack(p)) then
		return false
	end
	p.holds = "tea"
	p.tookAt = w.now
	w.tea = { state = "held", by = p.id }
	Crew.emit(w, "sign", { id = p.id, sign = "tea" })
	return true
end

function actions.give(w: World, p: Player): boolean
	if w.phase ~= "quiet" or p.holds ~= "tea" or not ashore(w, p) then
		return false
	end
	if not Reach.host(p.x, p.z, w.host.x, w.host.z, Config.tea.giveRange, slack(p)) or not Host.giveTea(w) then
		return false
	end
	p.holds = nil
	Crew.emit(w, "give", { id = p.id })
	return true
end

function actions.dive(w: World, p: Player): boolean
	local h = w.host
	if w.phase ~= "quiet" or h.act ~= "yawn" or w.divers >= Config.tea.seats or p.holds ~= nil or not ashore(w, p) then
		return false
	end
	if not Reach.mouth(p.x, p.y, p.z, slack(p)) then
		return false
	end
	w.divers += 1
	p.stats.dives += 1
	Crew.emit(w, "sign", { id = p.id, sign = "dive" })
	Crew.enterHold(w, p, "dive", Hold.start(p.slot), Config.hold.limit)
	return true
end

function actions.gong(w: World, p: Player): boolean
	if w.phase ~= "quiet" or not ashore(w, p) or w.now - w.start < Config.gong.minTime then
		return false
	end
	if not Reach.gong(p.x, p.y, p.z, slack(p)) then
		return false
	end
	local g = w.gong or { from = w.now, votes = {} }
	if g.votes[p.id] then
		return false
	end
	g.votes[p.id] = true
	w.gong = g
	p.stats.gong += 1
	Crew.emit(w, "gong", { id = p.id, finish = g.from + Config.gong.voteWindow })
	if Press.votes(w) >= Press.votesNeeded(w) then
		w.loudReason = w.loudReason or "gong"
	end
	return true
end

function Press.votes(w: World): number
	local n = 0
	if w.gong then
		for _ in w.gong.votes do
			n += 1
		end
	end
	return n
end

-- Одному хватает своего удара, в команде — половина, но не меньше двух. Отошедшие не в счёт.
function Press.votesNeeded(w: World): number
	local n = Crew.engaged(w)
	return if n <= 1 then 1 else math.max(2, math.ceil(n / 2))
end

function actions.polite(w: World, p: Player): boolean
	return w.phase == "quiet" and p.state == "house" and Host.polite(w, p)
end

function actions.heart(w: World, p: Player): boolean
	local heart = w.items.heart
	if p.state ~= "hold" or not able(w, p) or p.holds ~= nil or heart.state ~= "chest" or not playing(w) then
		return false
	end
	if not Reach.inHold(p.x, p.z, Hold.chest, slack(p)) then
		return false
	end
	Crew.takeItem(w, p, heart)
	w.heartFull = p.voluntary == true
	heart.price = if w.heartFull then Config.prices.heart else Config.prices.heartLoud
	Crew.emit(w, "take", { id = p.id, item = "heart", x = heart.x, z = heart.z })
	Crew.emit(w, "sign", { id = p.id, sign = "heart" })
	return true
end

function actions.pearl(w: World, p: Player, arg: any): boolean
	local i = whole(arg, #w.pearls)
	if i == nil or w.pearls[i] or p.state ~= "hold" or not able(w, p) or not playing(w) then
		return false
	end
	if not Reach.inHold(p.x, p.z, Hold.pearls[i], slack(p)) then
		return false
	end
	w.pearls[i] = true
	p.stats.pearls += 1
	Crew.emit(w, "take", { id = p.id, item = "pearl", x = Hold.pearls[i].x, z = Hold.pearls[i].z })
	return true
end

-- В тихой части колокол звонит, только когда Сердце у кого-то внутри: иначе один выгонит другого с пустыми руками.
function actions.bell(w: World, p: Player): boolean
	if p.state ~= "hold" or not able(w, p) or w.host.sneezeAt ~= nil or not playing(w) then
		return false
	end
	if p.bellAt ~= nil and w.now < p.bellAt or w.phase == "quiet" and not Crew.heartInside(w) then
		return false
	end
	if not Reach.inHold(p.x, p.z, Hold.bell, slack(p)) then
		return false
	end
	p.stats.bell += 1
	Crew.emit(w, "bell", { id = p.id, finish = w.now + Config.hold.sneezeWindup })
	Host.inhale(w, p.id)
	return true
end

function actions.swing(w: World, p: Player): boolean
	if p.state ~= "hold" or not able(w, p) or p.swingUntil ~= nil then
		return false
	end
	local to = Hold.swing(p.x, p.y, p.z)
	if to == nil then
		return false
	end
	local time = Layout.hold.gapRope.time
	p.swingUntil = w.now + time + 0.6
	Crew.emit(w, "swing", { id = p.id, x = to.x, y = to.y, z = to.z, finish = w.now + time })
	return true
end

-- Просимое хозяином: взять и подать. Нести можно у него на глазах, это не добыча.
function actions.fetch(w: World, p: Player): boolean
	local f = w.favour
	if w.phase ~= "quiet" or f == nil or f.state ~= "wait" or p.holds ~= nil or not ashore(w, p) then
		return false
	end
	if not Reach.favour(p.x, p.y, p.z, f.x, f.y, f.z, slack(p)) then
		return false
	end
	Favour.fetch(w, p)
	return true
end

function actions.serve(w: World, p: Player): boolean
	if p.holds ~= "favour" or not ashore(w, p) then
		return false
	end
	return Reach.host(p.x, p.z, w.host.x, w.host.z, Config.favour.range, slack(p)) and Host.serve(w, p)
end

-- Перечница одна и нужна, только пока Сердце внутри.
function actions.pot(w: World, p: Player): boolean
	if p.holds ~= nil or w.pepper.state ~= "table" or w.host.sneezeAt ~= nil or not Crew.heartInside(w) or not ashore(w, p) then
		return false
	end
	if not Reach.pepper(p.x, p.y, p.z, slack(p)) then
		return false
	end
	p.holds = "pepper"
	p.tookAt = w.now
	w.pepper = { state = "held", by = p.id }
	return true
end

function actions.pepper(w: World, p: Player): boolean
	if p.holds ~= "pepper" or not ashore(w, p) or w.host.sneezeAt ~= nil or not Crew.heartInside(w) then
		return false
	end
	if not Reach.host(p.x, p.z, w.host.x, w.host.z, Config.hold.pepperRange, slack(p)) then
		return false
	end
	Crew.release(w, p)
	p.stats.pepper += 1
	Crew.emit(w, "pepper", { id = p.id, finish = w.now + Config.hold.sneezeWindup })
	Host.inhale(w, p.id)
	return true
end

function actions.wheel(w: World, p: Player, arg: any): boolean
	if arg == false then
		local was = p.turning
		p.turning = false
		return was
	end
	if arg ~= true or w.phase ~= "loud" or w.wheel.openAt ~= nil or p.turning or not ashore(w, p) then
		return false
	end
	if not Reach.wheel(p.x, p.y, p.z, slack(p)) then
		return false
	end
	-- дальше крутит сам: место запоминаем, когда добежит (Run.inHouse)
	p.turning = true
	p.wheelAt = { x = p.x, z = p.z, from = w.now }
	return true
end

function actions.sit(w: World, p: Player, arg: any): boolean
	if not Crew.isLoud(w) or w.tub.state == "arrived" or not ashore(w, p) then
		return false
	end
	if not Reach.tub(p.x, p.z, w.tub.s, Config.tub.boardRange, slack(p)) then
		return false
	end
	local seat = Tub.freeSeat(w, whole(arg, Config.tub.seats))
	if seat == nil then
		return false
	end
	-- в ванну садятся с пустыми руками: вещь ложится в неё сама
	if Crew.loot(w, p) then
		Crew.putInTub(w, p)
	end
	p.state = "tub"
	p.seat = seat
	p.turning = false
	p.cut = nil
	return true
end

function actions.stand(w: World, p: Player): boolean
	-- на ходу не встать: на слипе из ванны не выпрыгивают
	if p.state ~= "tub" or w.tub.state == "sailing" then
		return false
	end
	Crew.unseat(w, p)
	p.state = "house"
	return true
end

function actions.row(w: World, p: Player): boolean
	if p.state ~= "tub" or w.tub.state ~= "sailing" then
		return false
	end
	p.rowBefore = p.rowAt
	p.rowAt = w.now
	p.stats.rows += 1
	return true
end

function actions.struggle(w: World, p: Player): boolean
	local rope = p.rope
	if rope == nil then
		return false
	end
	rope.have += 1
	if rope.have >= rope.need then
		Storm.free(w, p)
	end
	return true
end

function actions.cut(w: World, p: Player, arg: any): boolean
	if type(arg) ~= "number" or p.cut ~= nil or not ashore(w, p) then
		return false
	end
	local q = w.players[arg]
	if q == nil or q == p or q.rope == nil then
		return false
	end
	-- резать можно и у самого человека, и в любом месте каната
	local h = w.host
	local dx, dz = h.x - q.x, h.z - q.z
	local k = math.clamp(((p.x - q.x) * dx + (p.z - q.z) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
	if Geo.distance(p.x, p.z, q.x + dx * k, q.z + dz * k) > Config.attack.rope.cutRange + slack(p) then
		return false
	end
	p.cut = { id = q.id, finish = w.now + Config.attack.rope.cutTime }
	return true
end

function actions.ping(w: World, p: Player): boolean
	if p.state == "wait" or p.pinged ~= nil and w.now - p.pinged < 1 then
		return false
	end
	p.pinged = w.now
	Crew.emit(w, "sign", { id = p.id, sign = "look" })
	return true
end

function actions.again(w: World, p: Player): boolean
	local r = w.result
	local key = tostring(p.id)
	if r == nil or table.find(r.again, key) then
		return false
	end
	table.insert(r.again, key)
	return true
end

function actions.level(w: World, p: Player, arg: any): boolean
	local n = whole(arg, math.min(Crew.cap(w), #Config.levels))
	if n == nil or w.phase ~= "result" then
		return false
	end
	w.next = n
	return true
end

function Press.act(w: World, p: Player, action: any, arg: any): boolean
	local fn = if type(action) == "string" then actions[action] else nil
	return fn ~= nil and fn(w, p, arg)
end

return Press
