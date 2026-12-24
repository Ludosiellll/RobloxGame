--!strict
-- Соперник с другого сервера. Ждущий вывешивает себя в MemoryStore; кому 8 секунд вышли раньше, забирает того, кто встал позже, и переезжает к нему.
-- Любой сбой — просто nil: дальше запись или бот. Выключено в Config.travel, пока переезд не проверен на настоящих серверах Roblox.
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")

local Config = require("@game/ReplicatedStorage/Shared/Config") :: any
local Store = require("./Store")

type Row = { job: string, at: number, by: number?, closed: boolean? }
local Travel = {}
Travel.LIFE, Travel.HOLD, Travel.PATIENCE = 40, 30, 15 -- запись живёт; ждём приезжего; ждём, пока игрок уедет

local function map(): MemoryStoreSortedMap?
	local ok, m = pcall(function()
		return MemoryStoreService:GetSortedMap("prompts_queue")
	end)
	return if ok then m else nil
end
function Travel.on(): boolean
	return Config.travel == true and game.JobId ~= "" and game.PrivateServerId == ""
end

-- Встал в очередь один: другие серверы должны это видеть.
function Travel.post(player: Player, at: number)
	local m = if Travel.on() then map() else nil
	if m then
		pcall(function()
			m:SetAsync(tostring(player.UserId), { job = game.JobId, at = at }, Travel.LIFE, at)
		end)
	end
end
-- Больше не ждёт.
function Travel.drop(id: number)
	local m = if Travel.on() then map() else nil
	if m then
		pcall(function()
			m:RemoveAsync(tostring(id))
		end)
	end
end

local function change(m: MemoryStoreSortedMap, key: string, fn: (row: Row) -> Row?): Row?
	local ok, out = pcall(function()
		return m:UpdateAsync(key, function(old: any, sort: any)
			if type(old) ~= "table" then
				return nil :: any
			end
			local new = fn(old)
			return new, sort
		end, Travel.LIFE)
	end)
	return if ok and type(out) == "table" then out :: any else nil
end

-- true — игрок уехал
local function go(player: Player, job: string, to: number): boolean
	if not Store.save(player) then -- без записи профиля не отпускаем
		return false
	end
	local failed = false
	local link = TeleportService.TeleportInitFailed:Connect(function(who)
		failed = failed or who == player
	end)
	local ok = pcall(function()
		local o = Instance.new("TeleportOptions")
		o.ServerInstanceId = job
		o:SetTeleportData({ duel = to })
		TeleportService:TeleportAsync(game.PlaceId, { player }, o)
	end)
	local till = os.clock() + Travel.PATIENCE
	while ok and not failed and player.Parent and os.clock() < till do
		task.wait(0.2)
	end
	link:Disconnect()
	return player.Parent == nil
end

-- Восемь секунд вышли. "gone" — уехал; "hold" и UserId — к нам едут; nil — никого.
function Travel.seek(player: Player, at: number): (string?, number?)
	local m = if Travel.on() then map() else nil
	if not m then
		return nil, nil
	end
	local by: number? = nil
	change(m, tostring(player.UserId), function(row)
		by = row.by
		if row.by then
			return nil
		end
		row.closed = true
		return row
	end)
	if by then
		return "hold", by
	end
	local ok, rows = pcall(function()
		return m:GetRangeAsync(Enum.SortDirection.Descending, 20)
	end)
	for _, x in if ok then rows else {} do
		local row, id = x.value :: any, tonumber(x.key)
		if type(row) == "table" and id and type(row.at) == "number" and row.at > at and row.job ~= game.JobId and not row.by and not row.closed then
			local mine = false
			change(m, x.key, function(r)
				mine = not r.by and not r.closed and r.job == row.job
				if not mine then
					return nil
				end
				r.by = player.UserId
				return r
			end)
			if mine then
				if go(player, row.job, id) then
					return "gone", nil
				end
				change(m, x.key, function(r) -- не вышло: пусть ищет дальше
					r.by = nil
					return r
				end)
				return nil, nil
			end
		end
	end
	return nil, nil
end

return Travel
