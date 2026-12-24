--!strict
-- Кто за каким ноутбуком сидит и чем занят. Отсюда же снимки для игроков.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Data = require("./Data")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Rules = require("@game/ReplicatedStorage/Shared/core/Rules")
local Shop = require("./Shop")

-- busy: чем занят; пока занят, новое дело не начать
export type Seat = { player: Player, base: number, lang: string, busy: string?, work: any?, last: Recipe.Recipe?, ready: boolean, queued: number?, stats: { [string]: IntValue } }

local Desk = {}
local seats: { [Player]: Seat } = {}
local taken: { [number]: Player } = {}
local dirty = true
Desk.stage = nil :: any -- что происходит на большой арене
Desk.seats = seats

local function stat(folder: Instance, name: string): IntValue
	local v = Instance.new("IntValue")
	v.Name = name
	v.Parent = folder
	return v
end

function Desk.join(player: Player): Seat?
	for i = 1, Places.BASES do
		if not taken[i] then
			taken[i] = player
			local folder = Instance.new("Folder")
			folder.Name = "leaderstats"
			local s: Seat = { player = player, base = i, lang = "en", busy = nil, work = nil, last = nil, ready = false, queued = nil, stats = { cups = stat(folder, "Cups"), version = stat(folder, "Version") } }
			folder.Parent = player
			seats[player] = s
			dirty = true
			return s
		end
	end
	return nil
end
function Desk.leave(player: Player)
	local s = seats[player]
	if s then
		taken[s.base] = nil
		seats[player] = nil
		dirty = true
	end
end

function Desk.touch()
	dirty = true
end

function Desk.nick(player: Player): string
	return if player.DisplayName ~= "" then player.DisplayName else player.Name
end

-- Сколько слов влезает в промпт этого игрока.
function Desk.words(player: Player): number
	local p = Data.get(player)
	if not p or not p.ai then
		return 0
	end
	return math.max(Rules.maxWords(p.ai, p.up), if Shop.free() then Config.freeWords else 0)
end

function Desk.me(player: Player)
	local s, p = seats[player], Data.get(player)
	if not s or not p or not s.ready then
		return
	end
	s.stats.cups.Value = p.cups
	s.stats.version.Value = p.version
	Net.get("Me"):FireClient(player, {
		base = s.base, busy = s.busy or false, queued = s.queued ~= nil, words = Desk.words(player), owns = Shop.list(player),
		ai = p.ai, coins = p.coins, up = p.up, version = p.version, rung = p.rung, seen = p.seen, fights = p.fights, wins = p.wins, cups = p.cups, album = p.album, day = p.day, streak = p.streak,
		skin = p.skin, board = p.board, cheer = p.cheer, orders = p.orders,
	})
	dirty = true
end

function Desk.busy(player: Player, what: string?)
	local s = seats[player]
	if s then
		s.busy = what
		Desk.me(player)
	end
end

local function view(): any
	local bases = {}
	for i, player in taken do
		local s, p = seats[player], Data.get(player)
		if s and p and s.ready then
			bases[tostring(i)] = { user = player.UserId, nick = Desk.nick(player), ai = p.ai or false, up = p.up, version = p.version, cups = p.cups, skin = p.skin, board = p.board, cheer = p.cheer, last = s.last }
		end
	end
	return { bases = bases, stage = Desk.stage or false }
end
function Desk.step()
	if dirty then
		dirty = false
		Net.get("Table"):FireAllClients(view())
	end
end
function Desk.greet(player: Player)
	Net.get("Table"):FireClient(player, view())
end

-- Боец попал в альбом: новый — наверх, старый прибавил бой.
function Desk.remember(player: Player, r: Recipe.Recipe, win: boolean)
	local p, s = Data.get(player), seats[player]
	if not p or not s then
		return
	end
	local page: Data.Page = { p = r.prompt, n = 0, w = 0, h = r.hint }
	for i, a in p.album do
		if a.p == r.prompt then
			page = table.remove(p.album, i) :: any
			break
		end
	end
	page.n += 1
	page.w += if win then 1 else 0
	table.insert(p.album, 1, page)
	local room = if Shop.has(player, "plus") then Config.albumPlus else Config.album
	while #p.album > room do
		table.remove(p.album)
	end
	s.last = r
	Data.touch(player)
	dirty = true
end

return Desk
