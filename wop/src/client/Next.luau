--!strict
-- Следующая покупка железа: что поставить, сколько это стоит и что даст. Считает теми же формулами, что сервер (core/Economy).
local Crate = require("./Crate")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local State = require("./State")

-- rate — токенов в минуту сверх нынешнего; study — во сколько раз быстрее учёба; had и units — сколько компьютеров тянут свет или холод сейчас и потом
export type Gain = { rate: number, study: number, had: number?, units: number? }
export type Buy = { slot: string, it: Hardware.Item, price: number }

local Next = {}
Next.open = function(_name: string, _arg: any?) end -- ставит Main: страница базы

local function count(slots: { [string]: string }, id: string): number
	local n = 0
	for _, x in slots do
		n += if x == id then 1 else 0
	end
	return n
end
-- та же цена, что посчитает сервер: подаренное даром, торг, возврат за прежнее
function Next.cost(slot: string, it: Hardware.Item): number
	local b = State.me.base
	local free = b.free or {}
	local price = if count(b.slots, it.id) < (free[it.id] or 0) then 0 elseif table.find(State.me.perks, "haggle") then math.ceil(it.price * 0.95) else it.price
	local old = b.slots[slot]
	if old then
		price -= if count(b.slots, old) <= (free[old] or 0) then 0 else math.floor(Hardware.byId[old].price * Economy.sell)
	end
	return price
end

local function sum(slots: { [string]: string }): Economy.Sum
	local me = State.me
	return Economy.base(slots, { miner = table.find(me.perks, "miner") ~= nil, prisoner = me.prisoner ~= nil, rooms = me.base.rooms })
end
function Next.gain(slot: string, id: string): Gain
	local me = State.me
	local slots = table.clone(me.base.slots) :: { [string]: string }
	local now = sum(slots)
	slots[slot] = id
	local new = sum(slots)
	local k = (if me.ai == "deep" then 0.85 else 1) * (if table.find(me.perks, "quick") then 0.9 else 1)
	local g: Gain = { rate = new.rate - now.rate, study = Economy.trainTime(me.gen, now.compute, k) / Economy.trainTime(me.gen, new.compute, k) }
	local it = Hardware.byId[id]
	if it.kind == "power" or it.kind == "cool" then
		-- меряем компьютером, который игрок купит следующим
		local unit = Next.item("compute", 1)
		if it.kind == "power" then
			g.had, g.units = now.power // unit.watts, new.power // unit.watts
		else
			g.had, g.units = now.cool // unit.heat, new.cool // unit.heat
		end
	end
	return g
end

-- Что просится на n-е пустое место этого вида: первое — то, что советует записка, дальше по ступени выше, пока пускает этаж.
function Next.item(kind: string, n: number): Hardware.Item
	local floors = State.me.base.floors
	local top = Economy.tier(kind, floors)
	local tier = math.min(top, floors + (if kind == "compute" then n - 1 else 0))
	local best: Hardware.Item? = nil
	for _, it in Hardware.list do
		if it.kind == kind and it.tier <= tier and (not best or it.tier > best.tier) then
			best = it
		end
	end
	return best :: Hardware.Item
end
-- Все пустые места: место → вещь.
function Next.all(): { { slot: string, it: Hardware.Item } }
	local out, seen = {}, {} :: { [string]: number }
	local b = State.me.base
	for _, id in Places.slots(b.floors) do
		local s = Places.parse(id) :: any
		if s.kind ~= "decor" and not b.slots[id] then
			seen[s.kind] = (seen[s.kind] or 0) + 1
			table.insert(out, { slot = id, it = Next.item(s.kind, seen[s.kind]) })
		end
	end
	return out
end
-- Одна главная покупка: чего базе не хватает, а если всего хватает — ещё один компьютер.
function Next.pick(): Buy?
	local b = State.me.base
	local want = if b.watts > b.power then "power" elseif b.heat > b.cool then "cool" else "compute"
	local spare: Buy? = nil
	for _, x in Next.all() do
		local buy = { slot = x.slot, it = x.it, price = Next.cost(x.slot, x.it) }
		if x.it.kind == want then
			return buy
		end
		spare = spare or buy
	end
	return spare
end

function Next.first(): boolean
	return next(State.me.base.slots) == nil
end
-- Первый компьютер новичка встаёт сам, остальное приезжает в коробке.
function Next.buy(slot: string, id: string)
	if Next.first() then
		Crate.auto = State.now() + 6
	end
	State.go("buy", slot, id)
end
-- Нажал на силуэт, ценник или записку. Самый первый компьютер покупается сразу и встаёт сам, дальше — выбор из трёх.
function Next.go(slot: string?)
	local buy = Next.pick()
	if Next.first() and buy and buy.it.kind == "compute" and State.me.tokens >= buy.price then
		Next.buy(buy.slot, buy.it.id)
	elseif slot or buy then
		Next.open("buy", slot or (buy :: Buy).slot)
	end
end

return Next
