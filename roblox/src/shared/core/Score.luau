--!strict
-- Итог захода: сумма, звёзды, монеты, полка трофеев и открытые уровни.
local Config = require("./Config")
local Layout = require("./Layout")

export type Shelf = { [string]: number }
export type Finish = {
	win: boolean,
	items: { string }, -- что в ванне, вместе с "heart"
	heartFull: boolean, -- за Сердцем ныряли сами
	pearls: number,
	aboard: number,
	count: number,
	bonus: boolean,
	level: number,
}

local Score = {}

local PRICES = Config.prices :: { [string]: number }
local prices: { [string]: number } = { heart = PRICES.heart }
for _, it in Layout.items do
	prices[it.id] = PRICES[it.size]
end

function Score.price(item: string): number
	return prices[item] or 0
end

-- Цена добычи без надбавок.
function Score.sum(items: { string }, heartFull: boolean, pearls: number): number
	local sum = pearls * Config.hold.pearlValue
	for _, id in items do
		sum += if id == "heart" and not heartFull then PRICES.heartLoud else Score.price(id)
	end
	return sum
end

-- sum — добыча, coins — сколько получает каждый.
function Score.finish(f: Finish): { sum: number, stars: { boolean }, coins: number }
	local sum = Score.sum(f.items, f.heartFull, f.pearls)
	local count, heart = 0, false
	for _, id in f.items do
		if id == "heart" then
			heart = f.heartFull
		else
			count += 1
		end
	end
	local k = Config.levels[f.level].coins * (if f.bonus then Config.gong.bonus else 1)
	k *= if f.win then 1 + Config.score.perAboard * f.aboard else Config.score.lossShare
	local need = Config.score.starItems[math.clamp(f.count, 1, Config.maxPlayers)]
	return {
		sum = sum,
		stars = { f.win, f.win and heart, f.win and count >= need },
		coins = math.max(Config.score.minimum, math.floor(sum * k + 1e-6)),
	}
end

-- Полка после захода. Растёт только при побеге.
function Score.addShelf(shelf: Shelf, items: { string }): Shelf
	local out = table.clone(shelf)
	for _, id in items do
		out[id] = (out[id] or 0) + 1
	end
	return out
end

-- 0 — ещё нет, 1 — простая, 2 — бронза, 3 — серебро, 4 — золото.
function Score.metal(carried: number): number
	if carried < 1 then
		return 0
	end
	local m = 1
	for i, n in Config.shelfMetals do
		if carried >= n then
			m = i + 1
		end
	end
	return m
end

-- Самый высокий открытый уровень после захода.
function Score.unlocked(before: number, level: number, stars: { boolean }): number
	if stars[1] and stars[2] and stars[3] then
		return math.clamp(math.max(before, level + 1), 1, #Config.levels)
	end
	return math.max(1, before)
end

-- Число для уровня с учётом того, что каждый уровень добавляет своё к прошлым.
function Score.rule(level: number, key: string, default: any): any
	local value = default
	for i = 1, math.min(level, #Config.levels) do
		local v = (Config.levels[i] :: { [string]: any })[key]
		if v ~= nil then
			value = v
		end
	end
	return value
end

return Score
