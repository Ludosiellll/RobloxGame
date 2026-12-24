--!strict
-- Как думает сильный соперник. Видит то же, что игрок: замахи, волю, звёзды, шкалу. Считает маленькую таблицу «мой приказ × приказ врага»,
-- находит в ней равновесие (игру, которую нельзя разгадать) и отходит от него, когда замечает привычку врага.
local Clash = require("./Clash")
local N = require("../data/Numbers")
local State = require("./State")
local Types = require("../Types")

type Order = Types.Order
type Who = State.Who
export type Odds = { number } -- шансы приказов в порядке State.ORDERS
type Plan = { o: Order, d: number, draw: number, lose: number, legend: boolean, will: boolean, dead: boolean }
local Mind = {}
local ORDERS = State.ORDERS

-- что даёт каждый приказ бойца, если он решит задачу: тот же расчёт, что в Clash.go
local function plans(F: State.F, me: Who): { Plan }
	local out = {}
	for k, want in ORDERS do
		local o, mult, spend = Clash.plan(F, me, want)
		local pow, add = Clash.power(F, me, o)
		local legend = me.meter >= 100 and mult > 0
		local x = mult * pow * (if me.ai == "gpd" then N.ai.gpdWin else 1)
		out[k] = {
			o = o, d = (N.win[o].d + add + (if legend then N.legend.win else 0)) * x, draw = (if legend then N.legend.draw else N.draw[o]) * mult * pow,
			lose = if legend then N.legend.lose * pow else 0, legend = legend, will = spend, dead = mult == 0,
		}
	end
	return out
end

-- урон с точки зрения того, кому он нужен: лишний по лежачему не считается, а добить — дорого стоит
local function worth(foe: Who, d: number, lost: boolean): number
	if lost and foe.help > 0 then
		d *= foe.help
	elseif lost and foe.half > 0 then
		d *= foe.half
	end
	d = math.max(0, d - foe.shield) + math.min(d, foe.shield) * 0.9
	return if d >= foe.hp then foe.hp + 30 else d
end

-- таблица 3 × 3: польза для who в единицах здоровья
function Mind.grid(F: State.F, who: number): { { number } }
	local me, foe = F.who[who], F.who[3 - who]
	local A, B = plans(F, me), plans(F, foe)
	local left = math.max(0, math.min(N.last - F.clash, math.min(me.hp, foe.hp) / 18)) -- примерно стычек до конца
	local meter = if left > 1 then 0.09 else 0.05
	local will = math.min(1.5, left * 0.6)
	local out = {}
	for i, a in A do
		out[i] = {}
		for j, b in B do
			local win = if N.beats[a.o] == b.o then 1 elseif N.beats[b.o] == a.o then -1 else 0
			if a.dead ~= b.dead then
				win = if b.dead then 1 else -1
			end
			local v
			if win == 1 then
				v = worth(foe, a.d, true) - worth(me, b.lose, false) + ((if a.legend then 0 else N.win[a.o].me) - (if b.legend then 0 else N.win[a.o].foe)) * meter
				if a.o == "hit" and foe.wall then
					v = 0
				end
			elseif win == -1 then
				v = worth(foe, a.lose, false) - worth(me, b.d, true) - ((if b.legend then 0 else N.win[b.o].me) - (if a.legend then 0 else N.win[b.o].foe)) * meter
				if b.o == "hit" and me.wall then
					v = 0
				end
			else
				v = worth(foe, a.draw, false) - worth(me, b.draw, false)
			end
			out[i][j] = v - (if a.will then will else 0) + (if b.will then will else 0)
		end
	end
	return out
end

-- Равновесие: обе стороны по очереди отвечают на среднее прошлых ответов
function Mind.balance(A: { { number } }): (Odds, Odds)
	local x, y = { 0, 0, 0 }, { 0, 0, 0 }
	local gain, loss = { 0, 0, 0 }, { 0, 0, 0 }
	local rounds = 120
	for _ = 1, rounds do
		local i, j = 1, 1
		for k = 2, 3 do
			i = if gain[k] > gain[i] then k else i
			j = if loss[k] < loss[j] then k else j
		end
		x[i] += 1 / rounds
		y[j] += 1 / rounds
		for k = 1, 3 do
			gain[k] += A[k][j]
			loss[k] += A[i][k]
		end
	end
	return x, y
end

-- таблица, когда замах врага скрыт: среднее по его характеру
local function seen(F: State.F, who: number): { { number } }
	local foe = F.who[3 - who]
	if F.ask[foe.i].order then
		return Mind.grid(F, who)
	end
	local real, lean = F.tell[foe.i], foe.f.lean :: any
	local out = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
	for _, o in ORDERS do
		F.tell[foe.i] = o
		local part = Mind.grid(F, who)
		for i = 1, 3 do
			for j = 1, 3 do
				out[i][j] += part[i][j] * lean[o] / (lean.hit + lean.guard + lean.dodge)
			end
		end
	end
	F.tell[foe.i] = real
	return out
end

local function mostly(o: string?): Odds
	local out = { 0.33, 0.33, 0.34 }
	for k, x in ORDERS do
		if o then
			out[k] = if x == o then 0.84 else 0.08
		end
	end
	return out
end

-- догадки о враге: наугад, хитро, за своим замахом, против моего замаха, снова то же. Числа — насколько каждая вероятна у незнакомца
local PRIOR = { 0.85, 0.04, 0.04, 0.04, 0.03 }

-- Шансы своих приказов на эту стычку
function Mind.odds(F: State.F, who: number): Odds
	local foe = F.who[3 - who]
	local A = seen(F, who)
	local calm, foeCalm = Mind.balance(A)
	-- прошлую стычку сверяем со всеми догадками: какая угадала, той и верим
	local all: any = F.mind
	local old = all[who]
	local w = if old then old.w else table.clone(PRIOR)
	if old and old.clash < F.clash and foe.last[1] then
		local sum = 0
		for k, guess in old.list do
			w[k] = w[k] * guess[table.find(ORDERS, foe.last[1]) :: number] + 0.004
			sum += w[k]
		end
		for k in w do
			w[k] /= sum
		end
	end
	local list = { { 1 / 3, 1 / 3, 1 / 3 }, foeCalm, mostly(F.ask[foe.i].order), mostly(N.counter[F.tell[who]]), mostly(foe.last[1]) }
	all[who] = { w = w, list = list, clash = F.clash }
	local best, top, gain = 1, -math.huge, { 0, 0, 0 }
	for i = 1, 3 do
		for k, guess in list do
			for j = 1, 3 do
				gain[i] += w[k] * guess[j] * A[i][j]
			end
		end
		if gain[i] > top then
			best, top = i, gain[i]
		end
	end
	local sum, out = 0, {}
	for i = 1, 3 do
		out[i] = math.exp((gain[i] - gain[best]) / N.bot.sharp)
		sum += out[i]
	end
	for i = 1, 3 do
		out[i] = out[i] / sum * N.bot.trust + calm[i] * (1 - N.bot.trust)
	end
	return out
end

return Mind
