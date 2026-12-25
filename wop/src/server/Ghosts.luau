--!strict
-- Записи бойцов живых игроков: с ними дерутся, когда рядом никого нет. Всегда помечены как запись.
-- Свежие лежат в MemoryStore (все серверы видят), последний боец каждого игрока — в DataStore, для приглашений по ссылке. Нет хранилищ — хватает этого сервера.
local MemoryStoreService = game:GetService("MemoryStoreService")

local Look = require("@game/ReplicatedStorage/Shared/core/Avatar")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")

local Avatar = require("./Avatar")
local Filter = require("./Filter")
local Seat = require("./Seat")
local Store = require("./Store")

type Ghost = { u: number, nick: string, ai: string, ps: { string }, lang: string, avatar: Look.Look? } -- avatar: вид хозяина, если среди промптов есть «я»
export type Who = { nick: string, ai: string, user: number, ghost: boolean, prompts: { string }, skill: number, avatar: Look.Look? }

local Ghosts = {}
Ghosts.KEYS = 150 -- ключей в MemoryStore всегда столько: новый боец пишется поверх старого, и квота не зависит от числа игроков
local MOST, LIFE, REFRESH, SLOW = 80, 3600, 60, 120
local pool: { Ghost } = {}
local last: { [number]: Ghost } = {}
local wrote: { [number]: number } = {} -- когда писали в DataStore
local met: { [Player]: { number } } = {}
local waiting: { [number]: boolean } = {}

local function valid(x: any): Ghost?
	if type(x) ~= "table" or type(x.u) ~= "number" or type(x.nick) ~= "string" or type(x.ai) ~= "string" or type(x.ps) ~= "table" or type(x.ps[1]) ~= "string" then
		return nil
	end
	x.avatar = Look.clean(x.avatar)
	return x
end
local function add(g: Ghost)
	for i, x in pool do
		if x.u == g.u then
			table.remove(pool, i)
			break
		end
	end
	table.insert(pool, 1, g)
	table.remove(pool, MOST + 1)
end

-- Чужие слова перед показом проверяем ещё раз; что не прошло, становится карточкой.
local function clean(player: Player, g: Ghost): Ghost
	local out = table.clone(g)
	out.ps = {}
	for i, text in g.ps do
		out.ps[i] = Look.keep(text, function(s)
			return Filter.stored(player, s)
		end)
	end
	return out
end
local function who(g: Ghost): Who
	return { nick = g.nick, ai = g.ai, user = g.u, ghost = true, prompts = g.ps, skill = 0.35, avatar = g.avatar }
end

-- side — сторона матча: её промпты прошли фильтр
function Ghosts.save(player: Player, side: any)
	local seat = Seat.of(player)
	if not seat or #side.texts == 0 then
		return
	end
	local ps, face = {}, nil :: Look.Look?
	for _, full in side.texts do
		local text = Look.keep(full, Public.text) -- храним только то, что можно показать
		local seen = Look.face(text, Avatar.of(player))
		if (seen or #Public.words(text) > 0) and not table.find(ps, text) and #ps < 3 then
			table.insert(ps, text)
			face = face or seen
		end
	end
	if #ps == 0 then
		return
	end
	local id = player.UserId
	local g: Ghost = { u = id, nick = Seat.nick(player), ai = side.ai, ps = ps, lang = seat.lang, avatar = face }
	add(g)
	last[id] = g
	waiting[id] = true
end

-- Боец живого игрока для соперничества; test — подходит ли промпт (правило турнира). Ждёт фильтр.
function Ghosts.pick(player: Player, test: ((prompt: string) -> boolean)?): Who?
	local seat = Seat.of(player)
	local seen = met[player] or {}
	met[player] = seen
	local list: { { g: Ghost, k: number } } = {}
	for _, g in pool do
		if g.u ~= player.UserId and not table.find(seen, g.u) and (not test or test(g.ps[1])) then
			table.insert(list, { g = g, k = math.random() + (if seat and g.lang == seat.lang then 1 else 0) }) -- сначала те, кто пишет на том же языке
		end
	end
	table.sort(list, function(a: any, b: any)
		return a.k > b.k
	end)
	for i = 1, math.min(3, #list) do
		local g = clean(player, list[i].g)
		if not test or test(g.ps[1]) then
			table.insert(seen, 1, g.u)
			table.remove(seen, 6)
			return who(g)
		end
	end
	return nil
end

-- Последний боец этого человека: приглашение по ссылке. Ждёт хранилище.
function Ghosts.of(player: Player, id: number): Who?
	local g = last[id]
	if not g then
		local store = Store.open("prompts_ghosts")
		local ok, raw = pcall(function()
			return if store then (store:GetAsync(`u{id}`)) else nil
		end)
		g = if ok then valid(raw) :: any else nil
	end
	return if g then who(clean(player, g)) else nil
end

local function map(): MemoryStoreSortedMap?
	local ok, m = pcall(function()
		return MemoryStoreService:GetSortedMap("prompts_ghosts")
	end)
	return if ok then m else nil
end

local nextRead = 0
function Ghosts.step(now: number)
	local m = map()
	for id in waiting do
		local g = last[id]
		if m then
			pcall(function()
				(m :: MemoryStoreSortedMap):SetAsync(`g{id % Ghosts.KEYS}`, g, LIFE, now)
			end)
		end
		waiting[id] = nil
		if now - (wrote[id] or 0) > SLOW then
			wrote[id] = now
			local store = Store.open("prompts_ghosts")
			if store then
				pcall(function()
					store:SetAsync(`u{id}`, g)
				end)
			end
		end
	end
	if m and now >= nextRead then
		nextRead = now + REFRESH
		local ok, rows = pcall(function()
			return (m :: MemoryStoreSortedMap):GetRangeAsync(Enum.SortDirection.Descending, MOST)
		end)
		for i = if ok then #rows else 0, 1, -1 do
			local g = valid(rows[i].value)
			if g then
				add(g)
			end
		end
	end
end
function Ghosts.leave(player: Player)
	met[player] = nil
end

return Ghosts
