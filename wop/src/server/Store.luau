--!strict
-- Сохранение игрока. Токены тратятся, поэтому с двух серверов сразу писать нельзя: запись держит тот сервер, где игрок.
-- Не загрузилось — играть можно, но старое не трогаем. В Studio без доступа к хранилищу всё живёт до выхода.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware")
local Lessons = require("@game/ReplicatedStorage/Shared/data/Lessons")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Rooms = require("@game/ReplicatedStorage/Shared/data/Rooms")
local Types = require("@game/ReplicatedStorage/Shared/Types")

export type Page = { p: string, n: number, w: number, ai: string }
export type Counts = { [string]: number }
export type Profile = {
	v: number, ai: string?, aiWeek: number, tokens: number, shadow: number, fame: number, models: number,
	gen: number, train: Economy.Train?, rush: number, lessons: { Types.Card }?, up: { context: number, params: number, accuracy: number, patches: number }, perks: { string },
	night: { word: string, till: number, more: string? }?, nights: number, wakes: { string }, -- wakes: утренние бойцы ждут бесплатного боя
	rooms: { [string]: boolean }, -- пристройки: data/Rooms
	floors: number, slots: { [string]: string }, free: Counts, bank: number, bankAt: number, cooled: number, -- free: железо из набора, продать нельзя
	album: { Page }, guards: { string }, words: Counts, wordDay: { day: number, n: Counts },
	prisoner: { p: string, ai: string, nick: string, till: number }?, grudge: { p: string, nick: string, foe: string, ai: string, till: number }?,
	rung: number, story: number, wins: number, fights: number, cups: number, week: number, points: number, warred: number, foes: { day: number, n: Counts },
	jails: Counts, daily: { day: number, streak: number, gift: number },
	looks: { [string]: string }, got: { [string]: boolean }, credits: Counts, goals: Counts, codes: { string }, receipts: { string },
	season: { n: number, points: number, free: number, plus: number, day: number, today: number }, -- free, plus: сколько ступеней дорожки уже выдано
	endless: { n: number, run: number, top: number, best: number }, -- n: сезон; top — рекорд сезона, best — навсегда
	step: number, seen: number, more: { [string]: any },
}
type Slot = { profile: Profile, canSave: boolean, loaded: boolean, saving: boolean, gone: boolean }

local Store = {}
local NAME, VERSION = "WarOfPrompts_v1", 1
local TRIES, STALE, AUTOSAVE = 6, 240, 90
local RECEIPTS = 100

local memory, store = false, nil :: DataStore? -- memory: Studio без хранилища, прогресс живёт до выхода. В настоящей игре такого не бывает: там без записи не продаём
local slots: { [Player]: Slot } = {}
local leaving: { [number]: boolean } = {} -- прошлая запись этого человека ещё идёт
local writing = 0
local here = if game.JobId == "" then "studio" else game.JobId

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

function Store.fresh(): Profile
	return {
		v = VERSION, ai = nil, aiWeek = 0, tokens = 0, shadow = 0, fame = 0, models = 0,
		gen = 1, train = nil, rush = 0, lessons = nil, up = { context = 0, params = 0, accuracy = 0, patches = 0 }, perks = {},
		night = nil, nights = 0, wakes = {}, floors = 1, rooms = {}, slots = {}, free = {}, bank = 0, bankAt = now(), cooled = 0,
		album = {}, guards = {}, words = {}, wordDay = { day = 0, n = {} }, prisoner = nil, grudge = nil,
		rung = 0, story = 0, wins = 0, fights = 0, cups = 0, week = 0, points = 0, warred = 0, foes = { day = 0, n = {} },
		jails = {}, daily = { day = 0, streak = 0, gift = 0 }, looks = {}, got = {}, credits = {}, goals = {}, codes = {}, receipts = {},
		season = { n = 0, points = 0, free = 0, plus = 0, day = 0, today = 0 }, endless = { n = 0, run = 0, top = 0, best = 0 },
		step = 0, seen = now(), more = {},
	}
end

------------------------------------------------------------------ сохранённому верим только по форме

local function count(v: any, d: number?): number
	return if type(v) == "number" and v == v and v > 0 and v < 1e13 then math.floor(v) else d or 0
end
local function text(v: any, most: number): string?
	return if type(v) == "string" and #v > 0 and #v <= most then v else nil
end
local function counts(v: any, most: number): Counts
	local out = {}
	if type(v) == "table" then
		for k, n in v do
			if type(k) == "string" and count(n) > 0 and most > 0 then
				out[k] = count(n)
				most -= 1
			end
		end
	end
	return out
end
local function strings(v: any, most: number, size: number): { string }
	local out = {}
	if type(v) == "table" then
		for _, s in v do
			if text(s, size) and #out < most then
				table.insert(out, s)
			end
		end
	end
	return out
end
local function ai(v: any): string?
	return if type(v) == "string" and table.find(Factions.list, v) then v else nil
end
local function fighter(v: any): any
	return if type(v) == "table" and text(v.p, 800) and ai(v.ai) and text(v.nick, 200) and count(v.till) > 0 then { p = v.p, ai = v.ai, nick = v.nick, till = count(v.till) } else nil
end

function Store.sanitize(raw: any): Profile
	local out = Store.fresh()
	if type(raw) ~= "table" then
		return out
	end
	out.ai = ai(raw.ai)
	for _, k in { "aiWeek", "tokens", "shadow", "fame", "models", "rush", "nights", "bank", "cooled", "rung", "story", "wins", "fights", "cups", "week", "points", "warred", "step" } do
		(out :: any)[k] = count(raw[k])
	end
	out.gen = math.max(1, count(raw.gen, 1))
	out.floors = math.clamp(count(raw.floors, 1), 1, Places.FLOORS)
	out.bankAt, out.seen = math.min(now(), count(raw.bankAt, now())), math.min(now(), count(raw.seen, now()))
	if type(raw.train) == "table" and count(raw.train.till) > 0 then
		local till = math.min(count(raw.train.till), now() + Economy.trainMax)
		out.train = { from = math.min(count(raw.train.from), till - 1), till = till, at = count(raw.train.at), work = if raw.train.work then count(raw.train.work) else nil }
	end
	for k in out.up :: any do
		(out.up :: any)[k] = if type(raw.up) == "table" then math.min(Lessons.by[k].max, count(raw.up[k])) else 0
	end
	for _, k in strings(raw.perks, 40, 40) do
		if Lessons.by[k] and not table.find(out.perks, k) then
			table.insert(out.perks, k)
		end
	end
	if type(raw.lessons) == "table" then
		local cards = {}
		for _, c in raw.lessons do
			if type(c) == "table" and text(c.key, 80) and text(c.kind, 40) and #cards < 3 then
				table.insert(cards, { key = c.key, kind = c.kind, rarity = math.clamp(count(c.rarity, 1), 1, 4), value = if c.value then count(c.value) else nil })
			end
		end
		out.lessons = if #cards > 0 then cards else nil
	end
	local n = raw.night
	if type(n) == "table" and text(n.word, 80) and count(n.till) > 0 then
		out.night = { word = n.word, till = math.min(count(n.till), now() + Economy.nightTime), more = text(n.more, 80) }
	end
	if type(raw.slots) == "table" then
		for id, item in raw.slots do
			local at, it = if type(id) == "string" then Places.parse(id) else nil, if type(item) == "string" then Hardware.byId[item] else nil
			if at and it and at.floor <= out.floors and at.kind == it.kind then
				out.slots[id] = item
			end
		end
	end
	for _, r in Rooms.list do
		if type(raw.rooms) == "table" and raw.rooms[r.key] == true and r.floor <= out.floors and not select(2, Economy.roomPrice(out.rooms, r.key)) then
			out.rooms[r.key] = true
		end
	end
	if type(raw.album) == "table" then
		for _, a in raw.album do
			if type(a) == "table" and text(a.p, 800) and #out.album < 60 then
				table.insert(out.album, { p = a.p, n = count(a.n), w = count(a.w), ai = ai(a.ai) or out.ai or "gpd" })
			end
		end
	end
	if type(raw.wordDay) == "table" then
		out.wordDay = { day = count(raw.wordDay.day), n = counts(raw.wordDay.n, 200) }
	end
	if type(raw.foes) == "table" then
		out.foes = { day = count(raw.foes.day), n = counts(raw.foes.n, 60) }
	end
	if type(raw.daily) == "table" then
		out.daily = { day = count(raw.daily.day), streak = count(raw.daily.streak), gift = count(raw.daily.gift) }
	end
	out.prisoner = fighter(raw.prisoner)
	local g = fighter(raw.grudge)
	if g and text(raw.grudge.foe, 200) then
		g.foe = raw.grudge.foe
		out.grudge = g
	end
	out.wakes, out.guards, out.codes, out.receipts = strings(raw.wakes, 10, 80), strings(raw.guards, 3, 800), strings(raw.codes, 200, 40), strings(raw.receipts, RECEIPTS, 80)
	out.words, out.jails, out.credits, out.goals, out.free = counts(raw.words, 600), counts(raw.jails, 60), counts(raw.credits, 40), counts(raw.goals, 60), counts(raw.free, 20)
	for _, look in Goods.looks do
		if type(raw.looks) == "table" and raw.looks[look.kind] == look.key then
			out.looks[look.kind] = look.key
		end
	end
	if type(raw.looks) == "table" and (raw.looks.fav == "hit" or raw.looks.fav == "guard" or raw.looks.fav == "dodge") then
		out.looks.fav = raw.looks.fav
	end
	for _, look in Goods.looks do -- заслуженного не больше, чем есть обликов
		if look.earn and type(raw.got) == "table" and raw.got[look.earn] == true then
			out.got[look.earn] = true
		end
	end
	for _, name in { "season", "endless" } do
		local to, from = (out :: any)[name], raw[name]
		for k in if type(from) == "table" then to else {} do
			to[k] = count(from[k])
		end
	end
	out.more = if type(raw.more) == "table" then raw.more else {}
	return out
end

------------------------------------------------------------------------- хранилище

local told = false
local function memoryOnly(reason: string)
	memory, store = true, nil
	if not told then
		told = true
		print(`[Сохранение] хранилище недоступно, прогресс живёт до выхода. {reason}`)
	end
end

-- Своё хранилище другого модуля; nil — работать без него.
function Store.open(name: string): DataStore?
	if memory then
		return nil
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	return if ok then result else nil
end
function Store.sorted(name: string): OrderedDataStore?
	if memory then
		return nil
	end
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(name)
	end)
	return if ok then result else nil
end

local function key(player: Player): string
	return `p{player.UserId}`
end

function Store.load(player: Player): Profile
	local slot: Slot = { profile = Store.fresh(), canSave = false, loaded = false, saving = false, gone = false }
	slots[player] = slot
	while leaving[player.UserId] do -- вышел и сразу вернулся: ждём, пока допишется прошлое
		task.wait(0.1)
	end
	for attempt = 1, TRIES do
		store = store or Store.open(NAME)
		local s = store
		if not s or slot.gone then
			break
		end
		local busy = false
		local ok, result = pcall(function()
			return s:UpdateAsync(key(player), function(old: any)
				old = if type(old) == "table" then old else {}
				-- чужой свежий замок: ждём, пока тот сервер сохранит. На последней попытке забираем.
				busy = old.lock ~= nil and old.lock ~= here and now() - count(old.at) < STALE and attempt < TRIES
				if busy then
					return nil
				end
				return { lock = here, at = now(), data = old.data } :: any
			end)
		end)
		if ok and not busy then
			local data = if type(result) == "table" then (result :: any).data else nil
			if type(data) == "table" and count(data.v) > VERSION then
				print("[Сохранение] запись новее этого сервера: не трогаем.")
				break
			end
			slot.profile = Store.sanitize(data)
			slot.canSave = true
			break
		end
		if not ok then
			local reason = tostring(result)
			if RunService:IsStudio() and (reason:find("403") or reason:lower():find("studio")) then
				memoryOnly("В Studio закрыт доступ к хранилищу.")
				break
			end
			print(`[Сохранение] загрузка, попытка {attempt}: {reason}`)
		end
		task.wait(if busy then 3 else attempt)
	end
	slot.loaded = true
	return slot.profile
end

function Store.get(player: Player): Profile?
	local slot = slots[player]
	return if slot then slot.profile else nil
end
-- оставлено для ясности чужого кода: пишем всё равно каждые полторы минуты, запись заодно продлевает замок
function Store.touch(_player: Player) end
-- можно ли сейчас писать: покупку без записи не выдаём
function Store.safe(player: Player): boolean
	local slot = slots[player]
	return slot ~= nil and not slot.gone and (slot.canSave or memory)
end

-- true — записано (или писать некуда: Studio)
local function write(player: Player, slot: Slot, release: boolean): boolean
	local s = store
	if not s then
		return memory
	end
	while slot.saving do
		task.wait(0.1)
	end
	if not slot.canSave then
		return false
	end
	slot.saving = true
	writing += 1
	slot.profile.seen = now()
	local done = false
	for attempt = 1, 3 do
		local mine = true
		local ok, err = pcall(function()
			s:UpdateAsync(key(player), function(old: any)
				mine = type(old) ~= "table" or old.lock == nil or old.lock == here
				if not mine then
					return nil
				end
				return { lock = if release then nil else here, at = now(), data = slot.profile } :: any
			end)
		end)
		if ok then
			done = mine
			slot.canSave = mine and not release -- замок забрал другой сервер: больше не пишем
			break
		end
		print(`[Сохранение] запись, попытка {attempt}: {err}`)
		task.wait(attempt)
	end
	writing -= 1
	slot.saving = false
	return done
end
function Store.save(player: Player): boolean
	local slot = slots[player]
	return slot ~= nil and not slot.gone and write(player, slot, false)
end

function Store.leave(player: Player)
	local slot = slots[player]
	if not slot then
		return
	end
	slots[player] = nil
	slot.gone = true
	leaving[player.UserId] = true
	-- ушёл посреди загрузки: замок уже может быть наш, дождёмся и отпустим
	while not slot.loaded do
		task.wait(0.1)
	end
	write(player, slot, true)
	leaving[player.UserId] = nil
end

function Store.start()
	store = if game.GameId ~= 0 then Store.open(NAME) else nil
	if not store and RunService:IsStudio() then
		memoryOnly("Место не опубликовано.")
	end
	game:BindToClose(function()
		for player in table.clone(slots) do
			task.spawn(Store.leave, player)
		end
		local deadline = os.clock() + 25
		while (writing > 0 or next(slots) or next(leaving)) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player, slot in table.clone(slots) do
				if slot.canSave then
					task.spawn(write, player, slot, false)
				end
			end
		end
	end)
end

return Store
