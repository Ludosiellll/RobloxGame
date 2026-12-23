--!strict
-- Ванна: ждёт людей, плывёт по линии, теряет вещи от ударов.
local Config = require("./Config")
local Crew = require("./Crew")
local Geo = require("./Geo")
local Layout = require("./Layout")
local Rng = require("./Rng")
local Types = require("./Types")

type World = Types.World
type Player = Types.Player
type Item = Types.Item

local Tub = {}

local C = Config.tub
local BEAT = 1.3 / C.rowTapsPerSecond -- пауза между гребками, при которой человек ещё гребёт

Tub.length = Geo.railLength(Layout.rail)
Tub.gateAt = Layout.door.z - Layout.rail[1][2] -- столько проехать до ворот

function Tub.rowing(w: World, p: Player): boolean
	local last, before = p.rowAt, p.rowBefore
	return p.state == "tub" and last ~= nil and before ~= nil and w.now - last <= BEAT and last - before <= BEAT
end

local function riders(w: World): (number, number)
	local n, rows = 0, 0
	for _, p in w.list do
		if p.state == "tub" then
			n += 1
			if Tub.rowing(w, p) then
				rows += 1
			end
		end
	end
	return n, rows
end

Tub.riders = riders

function Tub.freeSeat(w: World, want: number?): number?
	local taken = {}
	for _, p in w.list do
		if p.seat ~= nil then
			taken[p.seat] = true
		end
	end
	if want ~= nil and want >= 1 and want <= C.seats and not taken[want] then
		return want
	end
	for i = 1, C.seats do
		if not taken[i] then
			return i
		end
	end
	return nil
end

function Tub.step(w: World, dt: number)
	local t = w.tub
	local n, rows = riders(w)
	if t.state == "parked" or t.state == "waiting" then
		if w.wheel.openAt == nil or n == 0 then
			t.state = "parked"
			t.sailAt = nil
			return
		end
		if t.state == "parked" then
			t.state = "waiting"
			t.sailAt = w.now + C.waitForOthers
		end
		if n >= math.min(C.seats, Crew.engaged(w)) or w.now >= (t.sailAt or 0) then
			t.state = "sailing"
			t.sailAt = nil
		end
	elseif t.state == "sailing" then
		local want = if n > 0 then math.min(C.maxSpeed, C.speed + C.perRower * rows) else 0
		t.v = if t.v < want then math.min(want, t.v + C.accel * dt) else math.max(want, t.v - C.accel * dt)
		t.s = math.min(Tub.length, t.s + t.v * dt)
		if t.s >= Tub.length and n > 0 then
			t.state = "arrived"
			t.v = 0
		end
	end
end

-- Самая дешёвая вещь вылетает и плавает рядом. Сердце — никогда.
function Tub.spill(w: World)
	local cheap: Item? = nil
	for _, item in w.order do
		if item.state == "tub" and item.id ~= "heart" and (cheap == nil or item.price < (cheap :: Item).price) then
			cheap = item
		end
	end
	if cheap == nil then
		return
	end
	local x, z
	if w.tub.s < Tub.gateAt then
		local spot = Layout.landing.hall[Rng.int(w.rng, #Layout.landing.hall)]
		x, z = spot[1] + Rng.range(w.rng, -1, 1), spot[2] + Rng.range(w.rng, -1, 1)
	else
		local at = Geo.railAt(Layout.rail, w.tub.s - C.length / 2 - 1)
		x, z = at.x + Rng.range(w.rng, -3, 3), at.z
	end
	Crew.drop(w, cheap, x, 0, z)
	Crew.emit(w, "drop", { item = cheap.id, x = x, z = z })
end

return Tub
