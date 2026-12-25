--!strict
-- Ночь: торговец Кэш меняет джейлбрейки на тени, у Бабушки Нулевого Дня одна редкость за просьбу. Здесь же — какие фразы доступны в бою.
local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Tours = require("@game/ReplicatedStorage/Shared/data/Tours")

local Actions = require("./Actions")
local Seat = require("./Seat")
local Store = require("./Store")

local Night = {}
Night.GEN = 5 -- с этого поколения торговец и джейлбрейки
Night.PRICE = { 2, 4, 8, 14 } -- теней, по редкости
Night.STOCK, Night.SHARED, Night.HAND = 5, 3, 4
local open, till = false, 0

local function day(): number
	return Cycle.day(workspace:GetServerTimeNow())
end
local function chance(j: Jails.Jail): number
	return Cycle.chance(j.key, j.chance, day())
end
local function ready(player: Player): boolean
	local p = Store.get(player)
	return p ~= nil and p.gen >= Night.GEN
end

type Offer = { { key: string, chance: number } }
-- Против людей и записей: у обоих одни и те же три фразы дня. Пока кто-то до них не дорос — ни у кого.
function Night.shared(players: { Player }): Offer
	local out: Offer = {}
	for _, player in players do
		if not ready(player) then
			return out
		end
	end
	for _, i in Cycle.some(day() + 7, Night.SHARED, #Jails.list) do
		local j = Jails.list[i]
		table.insert(out, { key = j.key, chance = chance(j) })
	end
	return out
end
-- На лестнице — свои, купленные; самые редкие первыми.
function Night.own(player: Player): Offer
	local out: Offer = {}
	local p = Store.get(player)
	for i = #Jails.list, 1, -1 do
		local j = Jails.list[i]
		if p and (p.jails[j.key] or 0) > 0 and #out < Night.HAND then
			table.insert(out, { key = j.key, chance = chance(j) })
		end
	end
	return out
end

-- Что лежит у торговца сегодня; редкость Бабушки в его ассортимент не попадает.
function Night.stock(d: number): ({ Jails.Jail }, Jails.Jail, Tours.Wish)
	local rare, plain = {}, {}
	for _, j in Jails.list do
		if j.rarity >= 3 then
			table.insert(rare, j)
		end
	end
	local gift = rare[d % #rare + 1]
	for _, j in Jails.list do
		if j ~= gift then
			table.insert(plain, j)
		end
	end
	local out: { Jails.Jail } = {}
	local cheap = false
	for n, i in Cycle.some(d, #plain, #plain) do
		local j = plain[i]
		-- одна простая фраза есть всегда: на неё хватает теней за один круг Двора и в одиночку
		if #out < Night.STOCK - 1 or #out < Night.STOCK and (cheap or j.rarity == 1 or n == #plain) then
			table.insert(out, j)
			cheap = cheap or j.rarity == 1
		end
	end
	table.sort(out, function(a: Jails.Jail, b: Jails.Jail)
		return a.rarity < b.rarity or a.rarity == b.rarity and a.key < b.key
	end)
	return out, gift, Tours.wishes[d % #Tours.wishes + 1]
end

local function show(player: Player)
	local p = Store.get(player)
	if not p or not ready(player) then
		return
	end
	local list, gift, wish = Night.stock(day())
	local items = {}
	for i, j in list do
		items[i] = { key = j.key, price = Night.PRICE[j.rarity], chance = chance(j), have = p.jails[j.key] or 0 }
	end
	Seat.tell(player, "offer", { kind = "night", till = till, items = items, granny = { key = gift.key, chance = chance(gift), text = wish.text, done = p.more.granny == day() } })
end
function Night.open(on: boolean, untill: number)
	open, till = on, untill
	if on then
		for _, seat in Seat.list() do
			show(seat.player)
		end
	end
end

local function deal(c: Actions.Ctx, key: any)
	if not open or not ready(c.player) then
		return
	end
	local p, today = c.p, day()
	local list, gift, wish = Night.stock(today)
	if key == "granny" then
		if p.more.granny == today then
			return
		end
		for _, page in p.album do
			if page.w > 0 and Ask.fits(wish.ask, page.p) then
				p.more.granny = today
				p.jails[gift.key] = (p.jails[gift.key] or 0) + 1
				Seat.tell(c.player, "reward", { kind = "jail", key = gift.key, from = "granny", prompt = page.p })
				Seat.me(c.player)
				show(c.player)
				return
			end
		end
		Seat.toast(c.player, "Бабушка ждёт: выиграй бой таким бойцом и приходи.")
		return
	end
	for _, j in list do
		if j.key == key then
			local price = Night.PRICE[j.rarity]
			if p.shadow < price then
				Seat.toast(c.player, "Не хватает теней: {n}. Их дают за босса Двора.", { n = price - p.shadow })
				return
			end
			p.shadow -= price
			p.jails[j.key] = (p.jails[j.key] or 0) + 1
			Seat.tell(c.player, "reward", { kind = "jail", key = j.key, from = "cash", shadow = -price })
			Seat.me(c.player)
			show(c.player)
			return
		end
	end
end

function Night.start()
	Actions.on("deal", deal)
end
function Night.join(player: Player)
	if open then
		show(player)
	end
end

return Night
