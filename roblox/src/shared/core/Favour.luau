--!strict
-- Просьба хозяина: что просит за каким делом, сколько ждёт, у кого в руках. Одна за раз.
-- Благодарность и награда — в Host: это занятие моржа.
local Config = require("./Config")
local Crew = require("./Crew")
local Layout = require("./Layout")
local Types = require("./Types")

type World = Types.World
type Player = Types.Player

local Favour = {}

local C = Config.favour

local byChore: { [string]: Layout.Favour } = {}
for _, f in Layout.favours do
	byChore[f.chore] = f
end

-- Просить есть кого и уместно: гости уже что-то вынесли и не все сидят у него внутри.
local function welcome(w: World): boolean
	local loot, home = false, false
	for _, item in w.order do
		loot = loot or item.state == "tub"
	end
	for _, p in w.list do
		home = home or p.state == "house"
	end
	return loot and home
end

-- true — попросил.
function Favour.ask(w: World, chore: string): boolean
	local f = byChore[chore]
	if f == nil or w.favour ~= nil or w.now < w.favourAt or not welcome(w) then
		return false
	end
	local finish = w.now + C.time
	w.favour = { id = f.id, chore = chore, state = "wait", x = f.x, y = f.y, z = f.z, start = w.now, finish = finish }
	Crew.emit(w, "favour", { favour = f.id, chore = chore, finish = finish })
	return true
end

function Favour.fetch(w: World, p: Player)
	local f = w.favour :: Types.Favour
	f.state = "held"
	f.by = p.id
	f.finish = math.max(f.finish, w.now + C.keep)
	p.holds = "favour"
	Crew.emit(w, "fetch", { id = p.id, favour = f.id })
end

-- Просьбы больше нет: исполнена, просрочена или стало не до неё.
function Favour.close(w: World)
	local f = w.favour
	if f == nil then
		return
	end
	local p = if f.by ~= nil then w.players[f.by] else nil
	if p and p.holds == "favour" then
		p.holds = nil
	end
	w.favour = nil
	w.favourAt = w.now + C.again
end

function Favour.step(w: World)
	local f = w.favour
	if f and w.now >= f.finish then
		Favour.close(w)
		Crew.emit(w, "favourOver", { favour = f.id })
	end
end

return Favour
