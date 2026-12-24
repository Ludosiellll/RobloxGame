--!strict
-- Сезон: 28 дней от времени UTC, у всех серверов один. 30 ступеней по 100 очков, две дорожки наград. Чистые функции.
local Economy = require("./Economy")
local Jails = require("../data/Jails")
local Sets = require("../data/Season")

export type Now = { n: number, no: number, from: number, till: number, key: string, name: string } -- n — для хранилища, no — для показа
export type Reward = { kind: string, value: number?, key: string?, look: string? } -- tokens; shadow {value}; jail {key}; look {look = вид облика, key}

local Season = {}
Season.WEEKS, Season.STEPS, Season.NEED = 4, 30, 100
Season.DAY = 250 -- очков в сутки: за выходные сезон не пройти, пропустить день не страшно
-- Очки: бой с человеком и с ботом (победа, поражение), задание дня, босс, призовое место турнира
Season.human, Season.bot = { 12, 6 }, { 8, 3 }
Season.deeds = { puzzle = 40, boss = 25, tour = 40 } :: { [string]: number }
Season.AGAIN = 10 -- теней вместо облика, который уже есть
local FIRST = 742 -- номер сезона перед первым

function Season.at(t: number): Now
	local n = Economy.week(t) // Season.WEEKS
	local from = (n * Season.WEEKS * 7 - 3) * 86400 -- неделя и сезон начинаются в понедельник
	local set = Sets[n % #Sets + 1]
	return { n = n, no = n - FIRST, from = from, till = from + Season.WEEKS * 7 * 86400, key = set.key, name = set.name }
end
function Season.step(points: number): number
	return math.min(Season.STEPS, points // Season.NEED)
end

local FREE, PLUS = { [5] = 1, [15] = 2, [30] = 3 }, { [1] = 1, [10] = 2, [20] = 3, [30] = 4 }
local RARE = { [4] = 1, [9] = 1, [14] = 2, [19] = 2, [24] = 3, [29] = 4 } -- джейлбрейк: ступень → редкость; только на бесплатной дорожке
function Season.reward(n: number, step: number, plus: boolean): Reward
	local set = Sets[n % #Sets + 1]
	local at = (if plus then PLUS else FREE)[step]
	if at then
		local look = (if plus then set.plus else set.free)[at]:split(":")
		return { kind = "look", look = look[1], key = look[2] }
	elseif not plus and RARE[step] then
		local list: { Jails.Jail } = {}
		for _, j in Jails.list do
			if j.rarity == RARE[step] then
				table.insert(list, j)
			end
		end
		return { kind = "jail", key = list[(n + step) % #list + 1].key }
	elseif step % 3 == 0 then
		return { kind = "shadow", value = if plus then 3 else 2 }
	end
	return { kind = "tokens" }
end
-- Токены ступени: своя сумма и двадцать минут работы базы. rate — Economy.nominal, дальше обычные множители игрока.
function Season.tokens(step: number, rate: number): number
	return math.round(100 + 10 * step + rate * 20)
end

return Season
