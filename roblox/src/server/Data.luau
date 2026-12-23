--!strict
-- Сохранение: монеты, полка, лучшие звёзды, открытый уровень, число заходов, метка новичка.
-- Не загрузилось — играть можно, но поверх старого не пишем. В Studio без доступа к API всё живёт в памяти.

local DataStoreService = game:GetService("DataStoreService")

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Score = require("@game/ReplicatedStorage/Shared/core/Score")

-- stars: номер уровня строкой → три звезды, взятые хоть раз. level — самый высокий открытый.
export type Profile = {
	coins: number,
	shelf: { [string]: number },
	stars: { [string]: { boolean } },
	level: number,
	runs: number,
	newcomer: boolean,
}
type Slot = { profile: Profile, canSave: boolean, dirty: boolean, saving: boolean }

local Data = {}

local STORE = "RobTheMonster_v1"
local TRIES = 3
local CLOSE_WAIT = 25

-- На полке место только трофеям: мелочь для компании приносит монеты, но в сохранение не попадает.
local TROPHY: { [string]: boolean } = { heart = true }
for _, item in Layout.items do
	TROPHY[item.id] = true
end

local store: DataStore? = nil
local slots: { [Player]: Slot } = {}
local writing = 0

local told = false
local function memoryOnly(reason: string)
	store = nil
	if not told then
		told = true
		print(`[Сохранение] хранилище недоступно, прогресс живёт до выхода. {reason}`)
	end
end

local function fresh(): Profile
	return { coins = 0, shelf = {}, stars = {}, level = 1, runs = 0, newcomer = true }
end

local function count(v: any): number
	return if type(v) == "number" and v == v and v > 0 then math.floor(v) else 0
end

-- Сохранённому верим только по форме: чужие ключи и типы отбрасываем.
function Data.sanitize(raw: any): Profile
	local out = fresh()
	if type(raw) ~= "table" then
		return out
	end
	out.coins = count(raw.coins)
	out.runs = count(raw.runs)
	out.level = math.clamp(count(raw.level), 1, #Config.levels)
	out.newcomer = raw.newcomer ~= false
	if type(raw.shelf) == "table" then
		for id, n in raw.shelf do
			if TROPHY[id] and count(n) > 0 then
				out.shelf[id] = count(n)
			end
		end
	end
	if type(raw.stars) == "table" then
		for i = 1, #Config.levels do
			local s = raw.stars[tostring(i)]
			if type(s) == "table" then
				out.stars[tostring(i)] = { s[1] == true, s[2] == true, s[3] == true }
			end
		end
	end
	return out
end

-- Всё сохранённое только растёт, поэтому две записи складываем по большему: быстрый переход
-- с сервера на сервер ничего не откатит, и замок на запись не нужен.
function Data.merge(a: Profile, b: Profile): Profile
	local out = Data.sanitize(a)
	out.coins = math.max(a.coins, b.coins)
	out.runs = math.max(a.runs, b.runs)
	out.level = math.max(a.level, b.level)
	out.newcomer = a.newcomer and b.newcomer
	for id, n in b.shelf do
		out.shelf[id] = math.max(out.shelf[id] or 0, n)
	end
	for level, s in b.stars do
		local old = out.stars[level] or { false, false, false }
		out.stars[level] = { old[1] or s[1], old[2] or s[2], old[3] or s[3] }
	end
	return out
end

local function key(player: Player): string
	return `player_{player.UserId}`
end

function Data.start()
	if game.GameId == 0 then
		memoryOnly("Место не опубликовано.")
		return
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE)
	end)
	if ok then
		store = result
	else
		memoryOnly(tostring(result))
	end
	game:BindToClose(function()
		for player in slots do
			task.spawn(Data.save, player)
		end
		local deadline = os.clock() + CLOSE_WAIT
		while writing > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

-- Ждёт ответа хранилища. Всегда возвращает профиль, с которым можно играть.
function Data.load(player: Player): Profile
	local slot: Slot = { profile = fresh(), canSave = false, dirty = false, saving = false }
	slots[player] = slot
	for attempt = 1, TRIES do
		local s = store
		if not s then
			break
		end
		local ok, result = pcall(function()
			return s:GetAsync(key(player))
		end)
		if ok then
			slot.profile = Data.sanitize(result)
			slot.canSave = true
			break
		end
		local reason = tostring(result)
		if reason:find("403") or reason:lower():find("studio") then
			memoryOnly("В Studio закрыт доступ к API.")
			break
		end
		print(`[Сохранение] загрузка, попытка {attempt}: {reason}`)
		if attempt < TRIES then
			task.wait(attempt)
		end
	end
	return slot.profile
end

function Data.get(player: Player): Profile?
	local slot = slots[player]
	return if slot then slot.profile else nil
end

function Data.save(player: Player)
	local slot = slots[player]
	local s = store
	if not slot or not s or not slot.canSave or not slot.dirty or slot.saving then
		return
	end
	slot.saving = true
	writing += 1
	-- пока шла запись, данные могли измениться: пишем ещё раз
	while slot.dirty do
		slot.dirty = false
		local done = false
		for attempt = 1, TRIES do
			local ok, err = pcall(function()
				s:UpdateAsync(key(player), function(old)
					return Data.merge(Data.sanitize(old), slot.profile) :: any
				end)
			end)
			if ok then
				done = true
				break
			end
			print(`[Сохранение] запись, попытка {attempt}: {err}`)
			if attempt < TRIES then
				task.wait(attempt)
			end
		end
		if not done then
			slot.dirty = true
			break
		end
	end
	writing -= 1
	slot.saving = false
end

-- Итог захода. items — что вынесли в ванне (при проигрыше полка не растёт).
function Data.finish(player: Player, level: number, win: boolean, items: { string }, stars: { boolean }, coins: number)
	local slot = slots[player]
	if not slot then
		return
	end
	local p = slot.profile
	p.coins += coins
	p.runs += 1
	p.newcomer = false
	if win then
		local trophies: { string } = {}
		for _, id in items do
			if TROPHY[id] then
				table.insert(trophies, id)
			end
		end
		p.shelf = Score.addShelf(p.shelf, trophies)
	end
	p.level = Score.unlocked(p.level, level, stars)
	local old = p.stars[tostring(level)] or { false, false, false }
	p.stars[tostring(level)] = { old[1] or stars[1], old[2] or stars[2], old[3] or stars[3] }
	slot.dirty = true
	task.spawn(Data.save, player)
end

-- Прощённый первый промах тратится один раз в жизни.
function Data.learned(player: Player)
	local slot = slots[player]
	if slot and slot.profile.newcomer then
		slot.profile.newcomer = false
		slot.dirty = true
	end
end

function Data.leave(player: Player)
	task.spawn(Data.save, player)
	slots[player] = nil
end

return Data
