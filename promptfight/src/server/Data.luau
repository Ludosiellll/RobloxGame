--!strict
-- Сохранение игрока. Токены тратятся, поэтому с двух серверов сразу писать нельзя: запись держит тот сервер, где игрок.
-- Не загрузилось — играть можно, но старое не трогаем. В Studio без доступа к хранилищу всё живёт до выхода.
local DataStoreService = game:GetService("DataStoreService")

local Config = require("@game/ReplicatedStorage/Shared/Config")

export type Page = { p: string, n: number, w: number, h: string? }
export type Profile = {
	ai: string?, coins: number, up: { context: number, size: number, training: number, gpu: number }, version: number, rung: number, seen: number, fights: number, wins: number, cups: number,
	album: { Page }, day: number, streak: number, skin: string, board: string, cheer: string, receipts: { string }, orders: number,
}
type Slot = { profile: Profile, canSave: boolean, dirty: boolean, saving: boolean, gone: boolean }

local Data = {}
local STORE = "PromptFight_v1"
local TRIES, STALE, AUTOSAVE = 6, 240, 90
local LINES = { "context", "size", "training", "gpu" }

local store: DataStore? = nil
local slots: { [Player]: Slot } = {}
local writing = 0
local here = if game.JobId == "" then "studio" else game.JobId

function Data.fresh(): Profile
	return { ai = nil, coins = 0, up = { context = 0, size = 0, training = 0, gpu = 0 }, version = 1, rung = 0, seen = -1, fights = 0, wins = 0, cups = 0, album = {}, day = 0, streak = 0, skin = "own", board = "own", cheer = "own", receipts = {}, orders = 0 }
end

local function count(v: any, d: number?): number
	return if type(v) == "number" and v == v and v > 0 and v < 1e12 then math.floor(v) else d or 0
end
local function known(list: { any }, key: any): string
	for _, x in list do
		if x.key == key then
			return key
		end
	end
	return "own"
end

-- Сохранённому верим только по форме.
function Data.sanitize(raw: any): Profile
	local out = Data.fresh()
	if type(raw) ~= "table" then
		return out
	end
	out.ai = if raw.ai == "gpd" or raw.ai == "claw" then raw.ai else nil
	for _, k in { "coins", "rung", "fights", "wins", "cups", "day", "streak", "orders" } do
		(out :: any)[k] = count(raw[k])
	end
	out.version = math.max(1, count(raw.version, 1))
	out.seen = if type(raw.seen) == "number" then math.floor(raw.seen) else -1
	for _, k in LINES do
		(out.up :: any)[k] = if type(raw.up) == "table" then math.min(4, count(raw.up[k])) else 0
	end
	out.skin, out.board, out.cheer = known(Config.skins, raw.skin), known(Config.boards, raw.board), known(Config.cheers, raw.cheer)
	if type(raw.album) == "table" then
		for _, a in raw.album do
			if type(a) == "table" and type(a.p) == "string" and #out.album < Config.albumPlus then
				table.insert(out.album, { p = a.p, n = count(a.n), w = count(a.w), h = if type(a.h) == "string" then a.h else nil })
			end
		end
	end
	if type(raw.receipts) == "table" then
		for _, id in raw.receipts do
			if type(id) == "string" then
				table.insert(out.receipts, id)
			end
		end
	end
	return out
end

local told = false
local function memoryOnly(reason: string)
	store = nil
	if not told then
		told = true
		print(`[Сохранение] хранилище недоступно, прогресс живёт до выхода. {reason}`)
	end
end

local function key(player: Player): string
	return `p{player.UserId}`
end

function Data.load(player: Player): Profile
	local slot: Slot = { profile = Data.fresh(), canSave = false, dirty = false, saving = false, gone = false }
	slots[player] = slot
	for attempt = 1, TRIES do
		local s = store
		if not s or slot.gone then
			break
		end
		local busy = false
		local ok, result = pcall(function()
			return s:UpdateAsync(key(player), function(old: any)
				old = if type(old) == "table" then old else {}
				-- чужой свежий замок: ждём, пока тот сервер сохранит. На последней попытке забираем.
				busy = old.lock ~= nil and old.lock ~= here and os.time() - count(old.at) < STALE and attempt < TRIES
				if busy then
					return nil
				end
				return { lock = here, at = os.time(), data = old.data } :: any
			end)
		end)
		if ok and not busy then
			slot.profile = Data.sanitize(type(result) == "table" and (result :: any).data or nil)
			slot.canSave = true
			break
		end
		if not ok then
			local reason = tostring(result)
			if reason:find("403") or reason:lower():find("studio") then
				memoryOnly("В Studio закрыт доступ к хранилищу.")
				break
			end
			print(`[Сохранение] загрузка, попытка {attempt}: {reason}`)
		end
		task.wait(if busy then 3 else attempt)
	end
	return slot.profile
end

function Data.get(player: Player): Profile?
	local slot = slots[player]
	return if slot then slot.profile else nil
end
function Data.touch(player: Player)
	local slot = slots[player]
	if slot then
		slot.dirty = true
	end
end
-- можно ли сейчас писать: покупку без записи не выдаём
function Data.safe(player: Player): boolean
	local slot = slots[player]
	return slot ~= nil and (slot.canSave or store == nil)
end

-- true — записано (или писать некуда: Studio)
function Data.save(player: Player, release: boolean?): boolean
	local slot = slots[player]
	local s = store
	if not slot or not s then
		return s == nil
	elseif not slot.canSave then
		return false
	end
	while slot.saving do
		task.wait(0.1)
	end
	slot.saving = true
	writing += 1
	local done = false
	for attempt = 1, 3 do
		slot.dirty = false
		local mine = true
		local ok, err = pcall(function()
			s:UpdateAsync(key(player), function(old: any)
				mine = type(old) ~= "table" or old.lock == nil or old.lock == here
				if not mine then
					return nil
				end
				return { lock = if release then nil else here, at = os.time(), data = slot.profile } :: any
			end)
		end)
		if ok then
			done = mine
			slot.canSave = mine -- замок забрал другой сервер: больше не пишем
			break
		end
		slot.dirty = true
		print(`[Сохранение] запись, попытка {attempt}: {err}`)
		task.wait(attempt)
	end
	writing -= 1
	slot.saving = false
	return done
end

function Data.leave(player: Player)
	local slot = slots[player]
	if slot then
		slot.gone = true
		Data.save(player, true)
		slots[player] = nil
	end
end

function Data.start()
	if game.GameId == 0 then
		memoryOnly("Место не опубликовано.")
	else
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(STORE)
		end)
		if ok then
			store = result
		else
			memoryOnly(tostring(result))
		end
	end
	game:BindToClose(function()
		for player in table.clone(slots) do
			task.spawn(Data.leave, player)
		end
		local deadline = os.clock() + 25
		while (writing > 0 or next(slots)) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player, slot in table.clone(slots) do
				if slot.canSave and not slot.gone then -- и без перемен: запись продлевает замок
					task.spawn(Data.save, player, false)
				end
			end
		end
	end)
end

return Data
