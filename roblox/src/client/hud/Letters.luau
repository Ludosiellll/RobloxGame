--!strict
-- Сколько места займёт строка. Настоящий размер Roblox узнаёт, только когда скачает шрифт, а бирку под словами рисуем сразу.
-- Ширины измерены по файлу M PLUS Rounded 1c ExtraBold, в долях TextSize. Без обращений к Roblox.

local Letters = {}

local USUAL = 0.45
local GROUPS: { { any } } = {
	{ 0.24, " .,!:'il|" },
	{ 0.36, "-зсcrjI" },
	{ 0.4, "агэвтхьяеёкуГofstxevyzaJ" },
	{ 0.44, "ийнпчорFSЕЁLghnpqukbd" },
	{ 0.5, "МНПУЧДЛИЙОБВРСХТЭЯКАZXPYCBEVTRKDGHNOQUмдцл0123456789?+" },
	{ 0.58, "ФЪЦЫшюыфъwMm%М" },
	{ 0.7, "ЖШЩЮщжW" },
}
local wide: { [number]: number } = {}
for _, group in GROUPS do
	for _, code in utf8.codes(group[2]) do
		wide[code] = group[1]
	end
end

function Letters.width(text: string, size: number): number
	local sum = 0
	for _, code in utf8.codes(text) do
		sum += wide[code] or USUAL
	end
	return sum * size
end

function Letters.words(text: string): { string }
	local out = {}
	for word in text:gmatch("%S+") do
		table.insert(out, word)
	end
	return out
end

-- Длинная строка ломается на две как можно ровнее, короткая остаётся одной.
function Letters.split(text: string, size: number, most: number): { string }
	local words = Letters.words(text)
	if Letters.width(text, size) <= most or #words < 2 then
		return { text }
	end
	local best, bestWidth = 1, math.huge
	for i = 1, #words - 1 do
		local a = Letters.width(table.concat(words, " ", 1, i), size)
		local b = Letters.width(table.concat(words, " ", i + 1), size)
		-- при равных верхняя длиннее: точка и запятая остаются у своих слов
		if math.max(a, b) < bestWidth then
			best, bestWidth = i, math.max(a, b)
		end
	end
	return { table.concat(words, " ", 1, best), table.concat(words, " ", best + 1) }
end

return Letters
