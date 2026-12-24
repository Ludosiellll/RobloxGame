--!strict
-- Решения бота и записи: читает замах, помнит повторы врага, бережёт волю. skill 0 — новичок, 1 — сильный. Случайности боя не трогает.
local Clash = require("./Clash")
local Glitches = require("../data/Glitches")
local Lexicon = require("./Lexicon")
local N = require("../data/Numbers")
local State = require("./State")
local Types = require("../Types")

type Order = Types.Order
local Bot = {}
local ORDERS = State.ORDERS

-- чего ждать от врага: чем меньше у него воли, тем честнее замах
local function guess(F: State.F, foe: State.Who): { [string]: number }
	local told = F.ask[foe.i].order
	local honest = if foe.will == 0 then 0.8 else 0.5
	local q = {}
	for _, o in ORDERS do
		if told then
			q[o] = if o == told then honest else (1 - honest) / 2
		else
			local lean = foe.f.lean :: any
			q[o] = lean[o] / (lean.hit + lean.guard + lean.dodge)
		end
		if foe.last[1] == o and foe.last[2] == o then -- третий раз подряд слабее, вряд ли
			q[o] *= 0.5
		end
	end
	return q
end

-- сколько здоровья принесёт приказ в среднем
local function worth(F: State.F, me: State.Who, foe: State.Who, order: Order, q: { [string]: number }): number
	local pow, add = Clash.power(F, me, order)
	local told = F.tell[me.i]
	local k = if order == told then N.tell elseif me.will > 0 then N.bluff else N.tired
	local sum, all = 0, 0
	for _, o in ORDERS do
		all += q[o]
		if N.beats[order] == o then
			sum += q[o] * ((N.win[order].d + add) * k * pow + N.win[order].me * 0.08)
		elseif N.beats[o] == order then
			local fp, fa = Clash.power(F, foe, o)
			sum -= q[o] * ((N.win[o].d + fa) * fp - N.win[order].foe * 0.02)
		else
			sum += q[o] * N.draw[order] * (k * pow - 1)
		end
	end
	return sum / all - (if order ~= told then 1 else 0)
end

function Bot.order(F: State.F, who: number, skill: number): Order?
	local me, foe = F.who[who], F.who[3 - who]
	local r = State.aside(F, who * 31)
	if F.m.teach or r() > 0.55 + skill * 0.45 then -- новичок просто согласен с замахом
		return if r() < 0.5 then F.tell[who] else nil
	end
	local q = guess(F, foe)
	local cool = 2 + 5 * (1 - skill) -- насколько часто выбирает не лучшее
	local w, all = {}, 0
	for k, o in ORDERS do
		w[k] = math.exp(worth(F, me, foe, o, q) / cool)
		all += w[k]
	end
	local x = r() * all
	for k, o in ORDERS do
		x -= w[k]
		if x < 0 then
			return o
		end
	end
	return F.tell[who]
end

local CARDS = { "shield", "heal", "rocket", "grow", "faster", "friends" }
function Bot.input(F: State.F, who: number, skill: number): Types.Input
	local r = State.aside(F, who * 57)
	if F.kind == "clash" then
		return { order = Bot.order(F, who, skill) }
	elseif F.kind == "glitch" then
		for _, d in F.draws do
			if d.who == who then
				return { fix = if r() < 0.5 + skill * 0.4 then Glitches.by[d.key].keep ~= true else r() < 0.5 }
			end
		end
	elseif F.kind == "patch" then
		return { patch = CARDS[math.floor(r() * #CARDS) + 1] }
	end
	return {}
end

Bot.cards = CARDS
Bot.read = Lexicon.patch
return Bot
