--!strict
-- Таблицы рекордов в упорядоченном хранилище. Хранилище молчит — очки ждут в памяти.
local Players = game:GetService("Players")

local Seat = require("./Seat")

export type Row = { user: number, nick: string, points: number }
local Board = {}
local names: { [number]: string } = {}

function Board.read(store: OrderedDataStore?, most: number): { { key: string, value: number } }?
	if not store then
		return nil
	end
	local ok, page = pcall(function(): any
		return store:GetSortedAsync(false, most):GetCurrentPage()
	end)
	return if ok then page else nil
end

local function name(id: number): string
	local here = Players:GetPlayerByUserId(id)
	if here then
		names[id] = Seat.nick(here)
	elseif not names[id] then
		local ok, nick = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "?"
		end
		names[id] = nick
	end
	return names[id]
end
-- лучшие игроки с именами; nil — хранилище не ответило
function Board.top(store: OrderedDataStore?, most: number): { Row }?
	local rows = Board.read(store, most)
	if not rows then
		return nil
	end
	local out: { Row } = {}
	for _, x in rows do
		local id = tonumber(x.key) or 0
		table.insert(out, { user = id, nick = name(id), points = x.value })
	end
	return out
end

-- Записать лучшие очки игроков; что не записалось, вернётся в changed к следующему разу.
function Board.put(store: OrderedDataStore?, changed: { [number]: number })
	if not store then
		return
	end
	local send = table.clone(changed)
	table.clear(changed)
	for id, points in send do
		local ok = pcall(function()
			store:SetAsync(tostring(id), points)
		end)
		if not ok then
			changed[id] = math.max(changed[id] or 0, points)
		end
	end
end

return Board
