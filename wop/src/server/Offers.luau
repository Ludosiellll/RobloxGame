--!strict
-- Предложения к месту: после поражения, после сбоя, когда копилка полна. Одно правило на все, набор новичка тоже идёт через него:
-- не чаще раза в пять минут (перезаход не обнуляет), никогда в первые три боя, один и тот же товар не чаще раза в сутки («Ещё попытка» — без этого предела).
-- Письмо: Tell ("offer", { kind = "good", key, price, why }). Кнопки на страницах, которые человек открыл сам, предложением не считаются.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Glitches = require("@game/ReplicatedStorage/Shared/data/Glitches") :: any

local Base = require("./Base")
local Log = require("./Log")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

type Profile = Store.Profile
local Offers = {}
Offers.EARLY, Offers.GAP, Offers.CALM = 3, 300, 60 -- боёв без предложений; секунд между ними; секунд после входа и боя до «копилка полна»
local quiet: { [Player]: number } = {} -- раньше этого времени про копилку молчим

local function now(): number
	return workspace:GetServerTimeNow()
end
local function state(p: Profile): any
	local x, today = p.more.offers, Economy.day(now())
	if type(x) ~= "table" or type(x.at) ~= "number" or type(x.keys) ~= "table" then
		x = { at = 0, day = today, keys = {} }
	elseif x.day ~= today then
		x = { at = x.at, day = today, keys = {} }
	end
	p.more.offers = x
	return x
end
-- Можно ли сейчас что-нибудь предложить.
function Offers.can(p: Profile): boolean
	local gone = now() - state(p).at
	return p.fights > Offers.EARLY and (gone >= Offers.GAP or gone < 0)
end
-- Предложение ушло: пять минут тишины.
function Offers.mark(p: Profile, key: string)
	local x = state(p)
	x.at, x.keys[key] = now(), true
end

function Offers.send(player: Player, p: Profile, key: string, why: string, again: boolean?): boolean
	local price = Shop.price(player, p, key)
	local owned = Goods.by[key].kind ~= "product" and (Shop.has(player, key) or not Shop.knows(player, key)) -- Roblox ещё не ответил — тоже молчим
	if not price or owned or not Offers.can(p) or (p.credits[key] or 0) > 0 or not again and state(p).keys[key] then
		return false
	end
	Offers.mark(p, key)
	Seat.tell(player, "offer", { kind = "good", key = key, price = price, why = why })
	Log.event(player, `offer_{key}`)
	return true
end

-- Был ли в последнем раунде сбой против игрока.
local function glitched(d: any, i: number): boolean
	for _, x in if d.F then d.F.draws or {} else {} do
		local g = Glitches.by[x.key]
		if g and g.side ~= "good" and (x.who == 0 or x.who == i) then
			return true
		end
	end
	return false
end
-- Матч кончился, награда уже на экране. Зовёт Prize.give.
function Offers.fought(player: Player, d: any, i: number, won: boolean)
	local p = Store.get(player)
	quiet[player] = now() + Offers.CALM
	if p and not (not won and d.kind == "story" and Offers.send(player, p, "retry", "lose", true)) and glitched(d, i) then
		Offers.send(player, p, "birthglitch", "glitch")
	end
end

function Offers.join(player: Player)
	quiet[player] = now() + Offers.CALM
end
function Offers.leave(player: Player)
	quiet[player] = nil
end
function Offers.step(t: number)
	for _, seat in Seat.list() do
		local player, p = seat.player, Store.get(seat.player)
		if p and seat.plot > 0 and not seat.busy and t >= (quiet[player] or math.huge) and Offers.can(p) then
			local s = Base.sum(player)
			if p.bank + s.rate * (t - p.bankAt) / 60 >= s.cap then -- датацентр стоит: копить некуда
				Offers.send(player, p, "nightshift", "idle")
			end
		end
	end
end
function Offers.start()
	for _, key in { "bossback", "bossword" } do -- кнопки посреди боя с боссом новичку тоже не показываем
		Shop.gate(key, function(player)
			local p = Store.get(player)
			return p ~= nil and p.fights > Offers.EARLY
		end)
	end
end

return Offers
