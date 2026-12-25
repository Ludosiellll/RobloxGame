--!strict
-- Вести с других серверов и за время отсутствия: кто забрал бойца в клетку и кто своего отбил. На игрока — не больше трёх последних.
-- Хранилище не ответило — вести нет, игра идёт дальше.
local Seat = require("./Seat")
local Store = require("./Store")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

export type Item = { kind: string, by: number, nick: string, p: string, foe: string?, ai: string?, till: number } -- kind: "caged" забрал бойца p бойцом foe; "freed" отбил своего

local Inbox = {}
Inbox.MOST = 3
local NAME = "prompts_inbox"
local box: { { id: number, item: Item } } = {} -- ждут записи
local readers: { (player: Player, list: { Item }) -> () } = {}

-- Читают модули: Inbox.read(function(player, list))
function Inbox.read(fn: (player: Player, list: { Item }) -> ())
	table.insert(readers, fn)
end
-- Кто-то отсутствующий получит весть: Push может позвать его раньше.
local ears: { (id: number, item: Item) -> () } = {}
function Inbox.heard(fn: (id: number, item: Item) -> ())
	table.insert(ears, fn)
end
function Inbox.send(id: number, item: Item)
	for _, fn in ears do
		fn(id, item)
	end
	if #box < 100 then
		table.insert(box, { id = id, item = item })
	end
end

local function valid(x: any): Item?
	if type(x) ~= "table" or type(x.kind) ~= "string" or type(x.by) ~= "number" or type(x.nick) ~= "string" or type(x.p) ~= "string" or type(x.till) ~= "number" then
		return nil
	end
	return { kind = x.kind, by = x.by, nick = Text.cut(x.nick, 24), p = Text.cut(x.p, 90), foe = if type(x.foe) == "string" then Text.cut(x.foe, 90) else nil, ai = if type(x.ai) == "string" then x.ai else nil, till = x.till }
end
-- Новая весть вытесняет прежнюю от того же человека, потом самую старую. Чистая функция.
function Inbox.push(old: any, item: Item): { Item }
	local out: { Item } = {}
	for _, raw in if type(old) == "table" then old else {} do
		local x = valid(raw)
		if x and x.till > item.till - 86400 and not (x.by == item.by and x.kind == item.kind) then
			table.insert(out, x)
		end
	end
	table.insert(out, item)
	while #out > Inbox.MOST do
		table.remove(out, 1)
	end
	return out
end

function Inbox.step()
	for _ = 1, math.min(5, #box) do
		local x = table.remove(box, 1) :: any
		local store = Store.open(NAME)
		if store then
			pcall(function()
				store:UpdateAsync(`u{x.id}`, function(old: any)
					return Inbox.push(old, x.item)
				end)
			end)
		end
	end
end

function Inbox.join(player: Player, seat: Seat.Seat)
	task.spawn(function()
		local store = Store.open(NAME)
		local ok, list = pcall(function()
			return if store then (store:RemoveAsync(`u{player.UserId}`)) else nil
		end)
		if not ok or type(list) ~= "table" then
			return
		end
		while not seat.ready and Seat.of(player) == seat do
			task.wait(0.2)
		end
		local good: { Item } = {}
		for _, raw in list do
			local x = valid(raw)
			if x and #good < Inbox.MOST then
				table.insert(good, x)
			end
		end
		if Seat.of(player) == seat then
			for _, fn in readers do
				fn(player, good)
			end
		end
	end)
end

return Inbox
