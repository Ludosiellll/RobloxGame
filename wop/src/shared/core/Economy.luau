--!strict
-- Все деньги и сроки игры. Чистые функции: ими считает сервер, показывает клиент и проверяет прогон в tests/Economy.spec.
local Hardware = require("../data/Hardware")
local Rooms = require("../data/Rooms")

local Economy = {}

-- Этажи: сколько стоит каждый и какую ступень железа пускает.
Economy.floors = { 0, 800, 6500, 12000, 45000, 12000000 }
function Economy.floorPrice(have: number): number?
	return Economy.floors[have + 1]
end
function Economy.tier(kind: string, floors: number): number
	return if kind == "compute" then floors * 2 elseif kind == "decor" then 99 else floors
end
Economy.sell = 0.5 -- доля цены при продаже и замене

-- Главный компьютер на верстаке считает всегда.
Economy.desk = 5
Economy.bankMinutes, Economy.bankNight = 120, 600

export type Extra = { miner: boolean?, wide: boolean?, night: boolean?, prisoner: boolean?, cooled: boolean?, rooms: { [string]: boolean }? }
export type Sum = { compute: number, power: number, watts: number, heat: number, cool: number, hot: number, rate: number, cap: number, fame: number, off: { [string]: boolean } }

-- Сколько дают пристройки вместе: what — rate, cool, cap, train или fight.
function Economy.rooms(have: { [string]: boolean }?, what: string): number
	local n = 0
	for key in have or {} :: { [string]: boolean } do
		local r = Rooms.by[key]
		n += if r then (r :: any)[what] or 0 else 0
	end
	return n
end

-- Сколько стоит пристройка и какую из того же ряда она сменит.
function Economy.roomPrice(have: { [string]: boolean }, key: string): (number, string?)
	local r = Rooms.by[key]
	for _, old in Rooms.list do
		if r.pick and old.pick == r.pick and old.key ~= key and have[old.key] then
			return r.price - math.floor(old.price * Economy.sell), old.key
		end
	end
	return r.price, nil
end

-- Самая дешёвая пристройка, которую уже пускает этаж. Редкая комната есть — остальные из её ряда не зовут.
function Economy.nextRoom(have: { [string]: boolean }, floors: number): Rooms.Room?
	local best: Rooms.Room? = nil
	for _, r in Rooms.list do
		if r.floor <= floors and not have[r.key] and not select(2, Economy.roomPrice(have, r.key)) and (not best or r.price < best.price) then
			best = r
		end
	end
	return best
end

-- Что даёт база с такими местами. Не хватает света — самые слабые вычислители стоят выключенными (off).
function Economy.base(slots: { [string]: string }, extra: Extra?): Sum
	local x: Extra = extra or {}
	local s: Sum = { compute = 0, power = Hardware.free.watts, watts = 0, heat = 0, cool = Hardware.free.cool, hot = 0, rate = 0, cap = 0, fame = 0, off = {} }
	local machines: { { slot: string, it: Hardware.Item } } = {}
	for slot, id in slots do
		local it = Hardware.byId[id]
		if it then
			s.power += it.supply
			s.cool += it.cool
			s.fame += it.fame
			if it.tf > 0 then
				table.insert(machines, { slot = slot, it = it })
			end
		end
	end
	table.sort(machines, function(a: any, b: any): boolean
		return a.it.tf > b.it.tf or (a.it.tf == b.it.tf and a.slot < b.slot)
	end)
	local used, tf = 0, Economy.desk
	for _, m in machines do
		s.watts += m.it.watts
		if used + m.it.watts <= s.power then
			used += m.it.watts
			tf += m.it.tf
			s.heat += m.it.heat
		else
			s.off[m.slot] = true
		end
	end
	s.cool = math.round(s.cool * (1 + Economy.rooms(x.rooms, "cool")))
	if x.cooled then
		s.heat = math.round(s.heat * 0.8)
	end
	s.hot = math.clamp((s.heat - s.cool) / s.cool, 0, 1)
	s.compute = math.max(1, math.round(tf * (1 - 0.5 * s.hot))) -- перегрев съедает до половины
	s.rate = Economy.rate(s.compute) * (if x.miner then 1.1 else 1) * (if x.prisoner then 1.3 else 1) * (1 + Economy.rooms(x.rooms, "rate"))
	s.rate = math.round(s.rate * 10) / 10
	s.cap = math.round(s.rate * ((if x.night then Economy.bankNight else Economy.bankMinutes) + (if x.wide then 60 else 0) + Economy.rooms(x.rooms, "cap")))
	return s
end

-- Токенов в минуту. Растёт медленнее вычислений: иначе через неделю цены теряют смысл.
function Economy.rate(compute: number): number
	return compute ^ 0.7
end

-- Плата за бой: своя сумма и две минуты работы базы, чтобы бой не обесценился, когда база вырастет.
local FIGHT: { [string]: { number } } = {
	-- первый бой: и после проигрыша хватает на первый компьютер (150); победа даёт столько же вместе с целью «Выиграй первый бой»
	tutorial = { 100, 160 }, duel = { 60, 25 }, friend = { 30, 15 }, tour = { 80, 30 }, revenge = { 120, 40 }, daily = { 150, 25 }, boss = { 100, 50 },
}
Economy.guess = 15
function Economy.fight(kind: string, win: boolean, rung: number?, rate: number?): number
	local base: number
	if kind == "story" then
		base = (50 + 12 * math.clamp(rung or 0, 0, 48)) * (if win then 1 else 0.4)
	else
		base = (FIGHT[kind] or FIGHT.duel)[if win then 1 else 2]
	end
	return math.round(base + (rate or 0) * (if win then 2 else 0.8) * (if kind == "friend" then 0.5 else 1))
end
Economy.samePay, Economy.sameLimit = 0.25, 5 -- с одним и тем же человеком после пятого боя за сутки

-- Мелкие дела: 8–20 токенов и чуть-чуть от базы. min — секунд: быстрее руками не сделать.
Economy.chores = {
	power = { pay = 12, min = 2 }, rat = { pay = 16, min = 2 }, bug = { pay = 8, min = 1.5 }, dust = { pay = 20, min = 3 },
} :: { [string]: { pay: number, min: number } }
Economy.choreEvery = { 120, 240 }
Economy.choreLife = 75
Economy.cooled = 600 -- сбил пыль — десять минут прохладнее
function Economy.chore(kind: string, rate: number): number
	return math.round(Economy.chores[kind].pay + rate * 0.5)
end

-- Поколение g → g+1: нужная работа в вычислениях на секунду. Первые два — не дольше минуты.
Economy.trainMin, Economy.trainMax = 20, 8 * 3600
function Economy.work(gen: number): number
	return if gen <= 1 then 300 else 420 * 2.05 ^ (gen - 2) * (1 + gen * 0.1)
end
local function most(gen: number): number
	return if gen <= 2 then 60 elseif gen == 3 then 240 elseif gen == 4 then 600 else Economy.trainMax
end
function Economy.trainTime(gen: number, compute: number, k: number?): number
	return math.round(math.clamp(Economy.work(gen) / math.max(1, compute) * (k or 1), Economy.trainMin, most(gen)))
end
-- Идущее обучение хранит оставшуюся работу на время at, срок till — только следствие. Иначе срок, обрезанный сверху, при продаже и обратной покупке железа превращался бы в секунды.
export type Train = { from: number, till: number, at: number?, work: number? }
-- посчитать до мига t: was — вычислений было, is — стало
function Economy.retrain(x: Train, gen: number, was: number, is: number, t: number)
	x.work = math.max(0, (x.work or math.max(0, x.till - t) * was) - (if x.work then was * math.max(0, t - (x.at or t)) else 0))
	x.at = t
	x.till = math.max(math.min(t, x.till), math.clamp(t + (x.work :: number) / math.max(1, is), x.from + Economy.trainMin, x.from + most(gen)))
end
-- пропустить секунды: при нынешних вычислениях срок ближе ровно на столько
function Economy.hurry(x: Train, compute: number, seconds: number)
	x.from -= seconds
	x.till -= seconds
	x.work = if x.work then math.max(0, x.work - seconds * compute) else nil
end

Economy.nightTime = 8 * 3600
Economy.gift2 = 30 * 60 -- подарок Двору
Economy.modelBonus = 0.1 -- каждая «Новая модель» навсегда

-- Подарок дня: раз в 20 часов, серия рвётся через двое суток.
Economy.giftEvery, Economy.giftLost = 20 * 3600, 48 * 3600
function Economy.gift(streak: number, rate: number): number
	local s = math.clamp(streak, 1, 7)
	return math.round(80 + 40 * s + rate * (10 + 5 * s))
end

-- Все слова недели собраны: только теневые монеты. Даже час работы базы в неделю сдвигал пятый этаж на два дня.
Economy.weekly = { shadow = 8 }

-- Пакет токенов: не меньше tokens и не меньше hours часов работы базы. rate — Economy.nominal, она же пишется в лавке.
function Economy.pack(tokens: number, hours: number?, rate: number): number
	return math.max(tokens, math.floor(rate * 60 * (hours or 0)))
end
-- Ставка базы без всего временного: без пленника, прохлады после уборки и подарка Двору.
function Economy.nominal(slots: { [string]: string }, miner: boolean?, rooms: { [string]: boolean }?): number
	return Economy.base(slots, { miner = miner, rooms = rooms }).rate
end

-- Мастерство слова: очки → звёзды.
Economy.starPoints = { 1, 5, 15, 40, 100 }
Economy.wordDay = 5 -- очков на слово за сутки
function Economy.stars(points: number): number
	local n = 0
	for i, need in Economy.starPoints do
		n = if points >= need then i else n
	end
	return n
end

function Economy.day(t: number): number
	return t // 86400
end
-- неделя начинается в понедельник в полночь по Гринвичу
function Economy.week(t: number): number
	return (t // 86400 + 3) // 7
end
function Economy.weekEnd(t: number): number
	return ((Economy.week(t) + 1) * 7 - 3) * 86400
end

return Economy
