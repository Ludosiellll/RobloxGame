--!strict
-- Люди и вещи: взять, выронить, перенести, наказать пуговицей. Общие действия для всех частей захода.
local Config = require("./Config")
local Geo = require("./Geo")
local Hold = require("./Hold")
local Layout = require("./Layout")
local Score = require("./Score")
local Types = require("./Types")
local Water = require("./Water")

type World = Types.World
type Player = Types.Player
type Item = Types.Item

local Crew = {}

local PI = math.pi

function Crew.emit(w: World, k: string, fields: { [string]: any }?)
	local e: any = fields or {}
	e.k = k
	e.at = w.now
	table.insert(w.events, e)
end

function Crew.newPlayer(info: Types.PlayerInfo, slot: number): Player
	local p = Layout.spawn[slot]
	return {
		id = info.id,
		name = info.name,
		slot = slot,
		x = p[1],
		y = Water.slip(p[2]),
		z = p[2],
		ping = 0,
		goodX = p[1],
		goodY = 0,
		goodZ = p[2],
		state = "house",
		activeAt = 0,
		stillX = p[1],
		stillZ = p[2],
		newcomer = info.newcomer,
		unlocked = info.unlocked or 1,
		taught = false,
		tookAt = 0,
		paid = 0,
		leads = false,
		bluffs = 0,
		seen = 0,
		platform = 1,
		turning = false,
		stats = {
			dives = 0,
			swallowed = 0,
			alarms = 0,
			polite = 0,
			caught = 0,
			gong = 0,
			taken = 0,
			put = 0,
			pearls = 0,
			bell = 0,
			pepper = 0,
			wheel = 0,
			rows = 0,
			served = 0,
			coins = 0,
		},
	} :: Player
end

-- Вещи дома для count человек: лишней мелочи в маленькой команде нет.
function Crew.newItems(count: number): ({ [string]: Item }, { Item })
	local byId: { [string]: Item }, order: { Item } = {}, {}
	local list: { Layout.Item | Layout.Extra } = table.clone(Layout.items) :: any
	for _, it in Layout.extras do
		if it.from <= count then
			table.insert(list, it)
		end
	end
	for _, it in list do
		local item: Item = {
			id = it.id,
			size = it.size,
			price = Score.price(it.id),
			open = it.open,
			home = { x = it.x, y = it.y, z = it.z },
			state = if it.open == 0 then "shelf" else "locked",
			x = it.x,
			y = it.y,
			z = it.z,
			noticed = 0,
		}
		byId[it.id] = item
		table.insert(order, item)
	end
	local c = Hold.chest
	local heart: Item = {
		id = "heart",
		size = "heart",
		price = Config.prices.heart,
		open = 0,
		home = { x = c.x, y = c.y + 2, z = c.z },
		state = "chest",
		x = c.x,
		y = c.y + 2,
		z = c.z,
		noticed = 0,
	}
	byId.heart = heart
	table.insert(order, heart)
	return byId, order
end

-- Кто сейчас участвует: ждущий следующего захода не считается.
function Crew.active(w: World): number
	local n = 0
	for _, p in w.list do
		if p.state ~= "wait" then
			n += 1
		end
	end
	return n
end

-- Замер и не жмёт. В ванне и у штурвала стоят на месте по делу.
local function frozen(w: World, p: Player): boolean
	return w.now - p.activeAt >= Config.idle.time and not p.turning and p.state ~= "tub"
end

-- Кто играет прямо сейчас. По ним считаем гонг, штурвал, ожидание ванны и тяжёлую ношу: отошедший не держит остальных.
function Crew.engaged(w: World): number
	local n = 0
	for _, p in w.list do
		if p.state ~= "wait" and not frozen(w, p) then
			n += 1
		end
	end
	return n
end

-- Самый высокий уровень, открытый хотя бы у половины присутствующих.
function Crew.cap(w: World): number
	local list = {}
	for _, p in w.list do
		table.insert(list, p.unlocked)
	end
	if #list == 0 then
		return w.level
	end
	table.sort(list)
	return list[#list - math.ceil(#list / 2) + 1]
end

function Crew.someoneInside(w: World): boolean
	for _, p in w.list do
		if p.state == "hold" or (p.move ~= nil and p.move.after == "hold") then
			return true
		end
	end
	return false
end

function Crew.heartInside(w: World): boolean
	local heart = w.items.heart
	local by = heart.by
	local p = if by ~= nil then w.players[by] else nil
	return heart.state == "held" and p ~= nil and (p.state == "hold" or (p.move ~= nil and p.move.after == "hold"))
end

function Crew.loot(w: World, p: Player): Item?
	return if p.holds ~= nil then w.items[p.holds] else nil
end

function Crew.isLoud(w: World): boolean
	return w.phase == "loud" or w.phase == "finale"
end

function Crew.place(w: World, item: Item, state: string, x: number, y: number, z: number)
	item.state = state
	item.x, item.y, item.z = x, y, z
	item.by = nil
	item.finish = nil
	item.noticed = 0
end

function Crew.toChest(w: World)
	local heart = w.items.heart
	Crew.place(w, heart, "chest", heart.home.x, heart.home.y, heart.home.z)
	heart.price = Config.prices.heart
	w.heartFull = false
end

-- Вещь падает: в тихой части лежит на полу, в громкой плавает 15 секунд.
function Crew.drop(w: World, item: Item, x: number, y: number, z: number)
	local floor = Water.floorAt(x, z, y)
	if Crew.isLoud(w) then
		Crew.place(w, item, "float", x, floor, z)
		item.finish = w.now + Config.loud.itemFloat
	else
		Crew.place(w, item, "floor", x, floor, z)
	end
end

local function unpair(w: World, p: Player)
	local other = if p.partner ~= nil then w.players[p.partner] else nil
	p.partner = nil
	p.apart = nil
	if other then
		other.partner = nil
		other.apart = nil
		if not other.leads then
			other.holds = nil
			other.alarm = nil
		end
	end
end

-- Отпускает всё, что в руках. Помощник просто отходит, вещь остаётся у ведущего.
function Crew.release(w: World, p: Player, silent: boolean?)
	local id = p.holds
	if id == nil then
		return
	end
	local helping = p.partner ~= nil and not p.leads
	unpair(w, p)
	p.holds = nil
	p.leads = false
	if helping then
		return
	end
	if id == "tea" then
		w.tea = { state = "ready" }
		return
	elseif id == "pepper" then
		w.pepper = { state = "table" }
		return
	elseif id == "favour" then
		local f = w.favour
		if f then
			f.state = "wait"
			f.by = nil
		end
		return
	end
	local item = w.items[id]
	if id == "heart" and Hold.inside(p.goodX) then
		Crew.toChest(w)
	else
		Crew.drop(w, item, p.goodX, p.goodY, p.goodZ)
	end
	if not silent then
		Crew.emit(w, "drop", { id = p.id, item = id, x = item.x, z = item.z })
	end
end

function Crew.takeItem(w: World, p: Player, item: Item)
	item.state = "held"
	item.by = p.id
	item.finish = nil
	item.noticed = 0
	p.holds = item.id
	p.leads = item.size == "large"
	p.stats.taken += 1
end

function Crew.join2(w: World, p: Player, leader: Player)
	p.holds = leader.holds
	p.leads = false
	p.partner = leader.id
	leader.partner = p.id
end

-- Помощника отпускаем без падения вещи: он отстал.
function Crew.detach(w: World, p: Player)
	unpair(w, p)
	if not p.leads then
		p.holds = nil
		p.alarm = nil
	end
end

function Crew.putInTub(w: World, p: Player)
	local item = Crew.loot(w, p)
	if item == nil then
		return
	end
	-- положить может и помощник: руки освобождаются у обоих
	local lead = if item.by ~= nil then w.players[item.by] else nil
	unpair(w, p)
	for _, q in { p, lead or p } do
		q.holds = nil
		q.leads = false
	end
	local t = Geo.railAt(Layout.rail, w.tub.s)
	Crew.place(w, item, "tub", t.x, 0, t.z)
	p.stats.put += 1
	Crew.emit(w, "put", { id = p.id, item = item.id, x = p.x, z = p.z })
end

-- Снимает с человека всё, чем он был занят, кроме вещи в руках.
function Crew.calm(p: Player)
	p.alarm = nil
	p.smile = nil
	p.seen = 0
	p.rope = nil
	p.cut = nil
	p.turning = false
	p.wheelAt = nil
	p.campFrom = nil
	p.swingUntil = nil
	p.down = nil
end

function Crew.unseat(w: World, p: Player)
	p.seat = nil
	p.rowAt = nil
	p.rowBefore = nil
end

function Crew.move(w: World, p: Player, how: string, after: "house" | "hold", at: Hold.Place, yaw: number)
	Crew.calm(p)
	Crew.unseat(w, p)
	p.state = "moving"
	p.respawnAt = nil
	p.lost = nil
	p.move = { after = after, how = how, x = at.x, y = at.y, z = at.z, at = w.now }
	p.goodX, p.goodY, p.goodZ = at.x, at.y, at.z
	if after == "house" then
		p.holdFinish = nil
		p.bellAt = nil
		p.voluntary = nil
	end
	Crew.emit(w, "move", { id = p.id, place = after, x = at.x, y = at.y, z = at.z, yaw = yaw, how = how })
end

-- Точка в доме: в воде — у поверхности, а не на дне.
local function indoors(w: World, spot: { number }): Hold.Place
	return { x = spot[1], y = math.max(0, Water.level(w.water, w.now) - Config.player.swimDepth), z = spot[2] }
end

-- Место у входа. В громкую часть ворота закрыты, поэтому внутри зала.
function Crew.entrance(w: World, p: Player): (Hold.Place, number)
	if Crew.isLoud(w) then
		return indoors(w, Layout.landing.hall[p.slot]), 0
	end
	local s = Layout.spawn[p.slot]
	return { x = s[1], y = Water.slip(s[2]), z = s[2] }, 0
end

function Crew.respawn(w: World, p: Player, how: string)
	local at, yaw = Crew.entrance(w, p)
	Crew.move(w, p, how, "house", at, yaw)
end

-- Вылет из моржа: в комнату, где он стоит.
function Crew.eject(w: World, p: Player, how: string)
	local room = Layout.roomAt(w.host.x, w.host.z) or "hall"
	local spots = (Layout.landing :: { [string]: { { number } } })[room]
	local s = spots[p.slot]
	if how ~= "sneeze" and p.holds == "heart" then
		Crew.release(w, p)
	end
	Crew.move(w, p, how, "house", indoors(w, s), Geo.yawTo(w.host.x - s[1], w.host.z - s[2]))
	p.safe = w.now + Config.attack.protectAfterReturn
end

function Crew.enterHold(w: World, p: Player, how: string, at: Hold.Place, seconds: number)
	Crew.move(w, p, how, "hold", at, PI)
	p.platform = Hold.platformAt(Hold.along(at.z)) or 1
	p.voluntary = how == "dive"
	p.holdFinish = w.now + seconds
	p.bellAt = nil
end

-- Команда теряет пуговицу. false — промах прощён: новичок, платил только что или уже стоил команде всё, что может один.
function Crew.charge(w: World, p: Player): boolean
	if p.newcomer then
		p.newcomer = false
		return false
	end
	if p.lastButton ~= nil and w.now - p.lastButton < Config.gaze.oneButtonPerPlayer then
		return false
	end
	if p.paid >= Config.gaze.buttonsPerPlayer[w.count] then
		return false
	end
	p.lastButton = w.now
	p.paid += 1
	w.buttons = math.max(0, w.buttons - 1)
	if w.buttons == 0 then
		w.loudReason = w.loudReason or "buttons"
	end
	return true
end

return Crew
