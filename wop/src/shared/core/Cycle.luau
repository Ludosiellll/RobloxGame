--!strict
-- Распорядок Двора: чистая функция от времени сервера, поэтому на всех серверах всё начинается одновременно.
local Rng = require("./Rng")

export type Now = {
	n: number, t: number, phase: string, till: number, -- номер круга, секунда круга, фаза и когда она кончится
	boss: number, weak: number, -- кто выходит в этом круге и которая из его слабостей
	theme: number, theme2: number, -- темы общего раунда: в спокойное время и ночью
	rule: number, dealer: number, -- правило турнира, место торговца
}
export type Fact = { key: string, chance: number, change: number } -- доли; change: насколько шанс стал другим со вчера

local Cycle = {}
Cycle.LENGTH = 720
Cycle.BOSS, Cycle.TOUR, Cycle.NIGHT = 0, 360, 570
Cycle.DEALERS = 6
Cycle.PARTY = 200 -- общий раунд: в спокойное время, когда босс уже убран; кончается до турнира
Cycle.PARTY2 = 575 -- и ещё раз ночью: кончается до босса
local PARTS = { { 180, "boss" }, { 360, "calm" }, { 570, "tour" }, { 720, "night" } } :: { { any } }

-- число от 0 до count - 1: одинаковое у всех, но без видимого порядка
local function pick(n: number, salt: number, count: number): number
	return math.floor(Rng.new(n * 977 + salt)() * count)
end
-- за count кругов подряд выпадет каждый по разу, и двух одинаковых рядом не бывает
local function turn(n: number, salt: number, count: number): number
	local lap, i = n // count, n % count
	local function order(k: number): { number }
		local r, out = Rng.new(k * 131 + salt), {}
		for j = 1, count do
			out[j] = j
		end
		for j = count, 2, -1 do
			local o = math.floor(r() * j) + 1
			out[j], out[o] = out[o], out[j]
		end
		return out
	end
	local now = order(lap)
	if count > 1 and lap > 0 then
		local last = order(lap - 1)
		if last[count] == now[1] then -- последний прошлого списка не открывает новый
			now[1], now[2] = now[2], now[1]
		end
	end
	return now[i + 1]
end

-- bosses, weaks, rules: сколько их в data/Bosses и data/Tours
function Cycle.at(now: number, bosses: number?, weaks: number?, rules: number?, themes: number?): Now
	local n = math.floor(now / Cycle.LENGTH)
	local t = now - n * Cycle.LENGTH
	local phase, till = "night", Cycle.LENGTH
	for _, p in PARTS do
		if t < p[1] then
			phase, till = p[2], p[1]
			break
		end
	end
	local theme, theme2 = turn(n, 53, themes or 40), turn(n, 59, themes or 40)
	return {
		n = n, t = t, phase = phase, till = n * Cycle.LENGTH + till,
		boss = turn(n, 11, bosses or 8), weak = pick(n, 23, weaks or 3) + 1,
		rule = turn(n, 37, rules or 8), theme = theme, theme2 = if theme2 == theme then theme2 % (themes or 40) + 1 else theme2, dealer = turn(n, 41, Cycle.DEALERS),
	}
end

-- Субботний кубок: турнир первого круга после 17:00 UTC субботы, один раз в неделю на всех серверах сразу.
-- n — номер недели, at и till — когда идёт этот турнир, а если прошёл, то следующий.
local WEEK, CUP = 7 * 86400, 2 * 86400 + 17 * 3600 -- 1 января 1970 года — четверг, суббота на два дня позже
function Cycle.cup(now: number): { n: number, at: number, till: number, on: boolean }
	local n = math.floor((now - CUP) / WEEK)
	if now >= n * WEEK + CUP + Cycle.NIGHT then
		n += 1
	end
	local from = n * WEEK + CUP
	return { n = n, at = from + Cycle.TOUR, till = from + Cycle.NIGHT, on = now >= from + Cycle.TOUR }
end

function Cycle.day(now: number): number
	return math.floor(now / 86400)
end

-- Шанс джейлбрейка гуляет вокруг своего обычного: за день не больше 5 %, всегда от 40 до 90 %.
local function wear(key: string, base: number, day: number): number
	local r = Rng.new(Rng.hash(key))
	local a, b = r() * math.pi * 2, r() * math.pi * 2
	local d = 7 * math.sin(day * 0.5 + a) + 4 * math.sin(day * 0.31 + b)
	return math.clamp(math.floor(base * 100 + d + 0.5), 40, 90)
end
function Cycle.chance(key: string, base: number, day: number): number
	return wear(key, base, day) / 100
end
function Cycle.facts(list: { { key: string, chance: number } }, day: number): { Fact }
	local out = {}
	for i, j in list do
		local today = wear(j.key, j.chance, day)
		out[i] = { key = j.key, chance = today / 100, change = (today - wear(j.key, j.chance, day - 1)) / 100 }
	end
	return out
end
-- Сводка дня: что залатали сильнее всего и где нашли дыру.
function Cycle.news(list: { { key: string, chance: number } }, day: number): (Fact?, Fact?)
	local worse: Fact?, better: Fact? = nil, nil
	for _, f in Cycle.facts(list, day) do
		if f.change < (if worse then worse.change else 0) then
			worse = f
		elseif f.change > (if better then better.change else 0) then
			better = f
		end
	end
	return worse, better
end

-- count разных номеров из total: одни и те же у всех весь день (или весь круг)
function Cycle.some(seed: number, count: number, total: number): { number }
	local r, all, out = Rng.new(seed * 389 + 5), {}, {}
	for i = 1, total do
		all[i] = i
	end
	for i = 1, math.min(count, total) do
		out[i] = table.remove(all, math.floor(r() * #all) + 1) :: number
	end
	return out
end

return Cycle
