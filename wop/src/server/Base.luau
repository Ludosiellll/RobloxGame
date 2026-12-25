--!strict
-- База: этажи, железо, свет, жар, копилка. И все деньги игрока: приходят через pay, уходят через spend.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Friends = require("./Friends")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Actions = require("./Actions")
local Avatar = require("./Avatar")
local Dream = require("./Dream")
local Log = require("./Log")
local Poster = require("./Poster")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")
local Words = require("./Words")

type Profile = Store.Profile
local Base = {}
local entry: { [Player]: { bank: number, away: number, got: number } } = {} -- копилка на входе: если «Ночная смена» найдётся позже
local sums: { [Player]: Economy.Sum } = {}
Base.boost = 0 -- до какого времени у всего Двора двойные токены
-- Вычисления изменились: (игрок, было, стало). Обучение подстраивает срок.
Base.onCompute = {} :: { (Player, Profile, number, number) -> () }

local function now(): number
	return workspace:GetServerTimeNow()
end
function Base.perk(p: Profile, key: string): boolean
	return table.find(p.perks, key) ~= nil
end

------------------------------------------------------------------------------ деньги

function Base.mult(player: Player, p: Profile): number
	return (if Shop.has(player, "double") then 2 else 1) * (if Base.boost > now() then 2 else 1) * (if Shop.has(player, "plus") then 1.25 else 1) * (1 + p.models * Economy.modelBonus) * Friends.mult(player)
end
-- ровно столько, без множителей: куплено, код, возврат за железо
function Base.give(player: Player, tokens: number, reason: string): number
	local p = Store.get(player)
	tokens = math.floor(tokens)
	if not p or not (tokens > 0) then
		return 0
	end
	p.tokens = math.min(1e12, p.tokens + tokens)
	Log.money(player, tokens, p.tokens, reason)
	Seat.me(player)
	return tokens
end
-- заработано: с множителями
function Base.pay(player: Player, tokens: number, reason: string): number
	local p = Store.get(player)
	return if p then Base.give(player, tokens * Base.mult(player, p), reason) else 0
end
-- Сколько токенов в пакете для этого игрока прямо сейчас: столько и написано в лавке.
function Base.pack(player: Player, item: Goods.Item): number
	local p = Store.get(player)
	return Economy.pack(item.tokens or 0, item.hours, if p then Economy.nominal(p.slots, Base.perk(p, "miner"), p.rooms) else 0)
end
function Base.spend(player: Player, tokens: number, reason: string): boolean
	local p = Store.get(player)
	tokens = math.ceil(tokens)
	if not p or not (tokens >= 0) or p.tokens < tokens then
		return false
	end
	if tokens > 0 then
		p.tokens -= tokens
		Log.money(player, -tokens, p.tokens, reason)
		Seat.me(player)
	end
	return true
end

------------------------------------------------------------------------------ копилка

local function measure(player: Player, p: Profile): Economy.Sum
	local t = now()
	return Economy.base(p.slots, {
		miner = Base.perk(p, "miner"), wide = Base.perk(p, "wide"), night = Shop.has(player, "nightshift"),
		prisoner = p.prisoner ~= nil and p.prisoner.till > t, cooled = p.cooled > t, rooms = p.rooms,
	})
end

-- Доложить накопленное с прошлого раза и посчитать базу заново. Звать до и после любой перемены.
function Base.sum(player: Player): Economy.Sum
	local p = Store.get(player)
	if not p then
		return Economy.base({})
	end
	local fresh = measure(player, p)
	local old = sums[player] or fresh
	local t = now()
	p.bank = math.max(p.bank, math.min(old.cap, p.bank + old.rate * math.max(0, t - p.bankAt) / 60))
	p.bankAt = t
	sums[player] = fresh
	if old.compute ~= fresh.compute then
		for _, fn in Base.onCompute do
			fn(player, p, old.compute, fresh.compute)
		end
	end
	return fresh
end

------------------------------------------------------------------------------ железо

-- Железо из набора не продаётся: сколько такого стоит сверх подаренного, столько и своё.
local function placed(p: Profile, id: string): number
	local n = 0
	for _, x in p.slots do
		n += if x == id then 1 else 0
	end
	return n
end
local function refund(p: Profile, id: string): number
	return if placed(p, id) <= (p.free[id] or 0) then 0 else math.floor(Hardware.byId[id].price * Economy.sell)
end
-- Сколько стоит поставить вещь: торг, замена старой, подаренное даром.
function Base.price(p: Profile, slot: string, id: string): number
	local it = Hardware.byId[id]
	local price = if placed(p, id) < (p.free[id] or 0) then 0 elseif Base.perk(p, "haggle") then math.ceil(it.price * 0.95) else it.price
	local old = p.slots[slot]
	return price - (if old then refund(p, old) else 0)
end

local function buy(c: Actions.Ctx, slot: any, id: any)
	local player, p = c.player, c.p
	local at = if type(slot) == "string" then Places.parse(slot) else nil
	local it = if type(id) == "string" then Hardware.byId[id] else nil
	if not at or not it or it.kind ~= at.kind or at.floor > p.floors or p.slots[slot] == id then
		return
	end
	if it.tier > Economy.tier(it.kind, p.floors) then
		local floor = p.floors
		while floor < Places.FLOORS and it.tier > Economy.tier(it.kind, floor) do
			floor += 1
		end
		Seat.toast(player, "Такое железо привезут, когда будет этаж {n}", { n = floor })
		return
	end
	local price = Base.price(p, slot, id)
	if p.tokens < price then
		Seat.toast(player, "Не хватает токенов: {n}", { n = price - p.tokens })
		return
	end
	Base.sum(player)
	if price >= 0 then
		Base.spend(player, price, "hardware")
	else
		Base.give(player, -price, "hardware back")
	end
	p.slots[slot] = id
	local s = Base.sum(player)
	Seat.tell(player, "reward", { kind = "box", slot = slot, item = id })
	if next(s.off) then
		Seat.toast(player, "Не хватает света: нужно {need} Вт, есть {have}. Поставь питание", { need = s.watts, have = s.power })
	elseif s.hot > 0 and it.heat > 0 then
		Seat.toast(player, "База греется: вычислений меньше на {n} %. Поставь охлаждение", { n = math.ceil(s.hot * 50) })
	end
	Log.funnel(player, 5)
	Seat.did(player, "card")
	Seat.me(player)
end

local function sell(c: Actions.Ctx, slot: any)
	local id = if type(slot) == "string" then c.p.slots[slot] else nil
	if id then
		Base.sum(c.player)
		local back = refund(c.p, id)
		c.p.slots[slot] = nil
		Base.give(c.player, back, "hardware back")
		Base.sum(c.player)
		Seat.me(c.player)
	end
end

local function floor(c: Actions.Ctx)
	local price = Economy.floorPrice(c.p.floors)
	if not price then
		return
	elseif not Base.spend(c.player, price, "floor") then
		Seat.toast(c.player, "Не хватает токенов: {n}", { n = price - c.p.tokens })
		return
	end
	c.p.floors += 1
	Log.funnel(c.player, 9)
	Seat.tell(c.player, "reward", { kind = "floor", floor = c.p.floors })
	Seat.did(c.player, "floor")
	Seat.me(c.player)
end

local function collect(c: Actions.Ctx)
	Base.sum(c.player)
	local n = math.floor(c.p.bank)
	if n >= 1 then
		c.p.bank -= n
		local got = Base.pay(c.player, n, "base")
		Seat.tell(c.player, "reward", { kind = "bank", tokens = got })
		Seat.did(c.player, "collect")
	end
end

------------------------------------------------------------------------------ боец

-- Сколько слов влезает в промпт: с людьми у всех поровну, на лестнице растёт с поколением и уроками.
function Base.words(player: Player, human: boolean): number
	local p = Store.get(player)
	if not p then
		return 0
	elseif human then
		return if Shop.free() then Config.freeWords else Config.words
	end
	return math.max(5 + p.up.context, if Shop.free() then Config.freeWords else 0)
end

-- Слово промпта с пятью звёздами: бойцу с ним полагается своя сцена рождения.
local function scene(stars: { [string]: number }): string?
	local best: string? = nil
	for key, n in stars do
		best = if n >= 5 and (not best or key < best) then key else best
	end
	return best
end
-- Облик, который рисует бой: рождение и праздник победы. Обычный — nil.
local function worn(p: Profile, kind: string): string?
	return if p.looks[kind] ~= "own" then p.looks[kind] else nil
end
-- Рецепт уходит всем, поэтому промпт в нём показной; автору полный возвращают Bout и Boss.
function Base.recipe(player: Player, prompt: string, hint: string?, human: boolean): Types.Recipe
	local p = Store.get(player) or Store.fresh()
	local s = Base.sum(player)
	local stars = Words.stars(p, prompt)
	return Dream.dress(Public.recipe({
		prompt = prompt, hint = hint, ai = p.ai or "gpd", nick = Seat.nick(player), user = player.UserId, bot = false, ghost = false,
		fav = p.looks.fav :: any, stars = stars, scene = scene(stars), skin = p.looks.skin,
		birth = worn(p, "birth"), cheer = worn(p, "cheer"), poster = Poster.text(player),
		power = if human then 1 else math.min(1.2, 1 + p.up.params * 0.02),
		accuracy = if human then 0.5 else math.min(1, 0.3 + p.up.accuracy * 0.07),
		heat = s.hot * (if Base.perk(p, "calm") then 0.5 else 1),
		patches = if human then 3 else 3 + p.up.patches,
		seed = math.random(1, 2 ^ 30), avatar = Avatar.of(player) :: any,
	} :: any), player, prompt)
end

---------------------------------------------------------------------------- жизнь модуля

function Base.start()
	Actions.on("buy", buy)
	Actions.on("sell", sell)
	Actions.on("floor", floor)
	Actions.on("collect", collect)
	for _, key in { "tokens1", "tokens2", "tokens3" } do
		Shop.on(key, function(player, _, item)
			Base.give(player, Base.pack(player, item), "robux")
		end)
	end
	Shop.late(function(player, key)
		local p, was = Store.get(player), entry[player]
		if key == "nightshift" and p and was then
			entry[player] = nil
			local s = Base.sum(player)
			local more = math.min(s.cap - was.bank, s.rate * was.away) - was.got
			p.bank = math.max(p.bank, math.min(s.cap, p.bank + math.max(0, more)))
		end
	end)
	Shop.on("starter", function(player, p, item)
		p.got.starter = true
		p.looks.coat = "starter"
		p.free.d_neon = (p.free.d_neon or 0) + 1
		Base.give(player, item.tokens or 0, "robux")
		for n = 1, Places.count(1, "decor") do -- вывеска сразу на стене, если место есть; нет — поставит сам, бесплатно
			local slot = Places.slotId(1, "decor", n)
			if not p.slots[slot] then
				p.slots[slot] = "d_neon"
				break
			end
		end
	end)
	Shop.on("gift", function(player)
		Base.boost = math.max(Base.boost, now()) + Economy.gift2
		for _, s in Seat.list() do
			Seat.tell(s.player, "reward", { kind = "gift", from = Seat.nick(player), till = Base.boost })
			Seat.me(s.player)
		end
	end)
	Seat.view(function(player, p, me)
		local s = Base.sum(player)
		me.base = {
			floors = p.floors, slots = p.slots, compute = s.compute, power = s.power, watts = s.watts, heat = s.heat, cool = s.cool,
			bank = p.bank, at = p.bankAt, rate = s.rate, cap = s.cap, off = s.off, hot = s.hot, free = p.free, rooms = p.rooms,
		}
		for key, x in me.goods do -- Shop дописывает goods раньше: он стартует первым
			local item = Goods.by[key]
			x.tokens = if item.tokens then Base.pack(player, item) else nil
		end
		me.fame = p.fame + s.fame
		me.boost = Base.boost
		me.words = Base.words(player, false)
	end)
end

-- Сколько база накопила, пока хозяина не было, и за сколько минут.
function Base.away(player: Player): (number, number)
	local was = entry[player]
	return if was then was.got else 0, if was then was.away else 0
end
function Base.join(player: Player, _seat: Seat.Seat, p: Profile)
	local had, at = p.bank, p.bankAt
	Base.sum(player)
	entry[player] = { bank = had, away = math.max(0, p.bankAt - at) / 60, got = p.bank - had }
	if p.bank - had >= 1 and p.fights > 0 then
		Seat.tell(player, "reward", { kind = "away", tokens = math.floor(p.bank) })
	end
end
function Base.leave(player: Player)
	Base.sum(player)
	sums[player], entry[player] = nil, nil
end

-- Сроки вышли: пленник сбежал, обида забыта, пыль снова осела, подарок кончился.
local boosted = false
function Base.step(t: number)
	local over = boosted and Base.boost <= t
	boosted = Base.boost > t
	for _, seat in Seat.list() do
		local p = Store.get(seat.player)
		if p then
			local changed = over
			if p.prisoner and p.prisoner.till <= t then
				p.prisoner, changed = nil, true
			end
			if p.grudge and p.grudge.till <= t then
				p.grudge, changed = nil, true
			end
			if p.cooled > 0 and p.cooled <= t then
				p.cooled, changed = 0, true
			end
			if changed then
				Seat.me(seat.player)
			end
		end
	end
end

return Base
