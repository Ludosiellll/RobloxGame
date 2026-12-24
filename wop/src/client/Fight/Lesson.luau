--!strict
-- Чему учит экран боя: первые бои светится верный ответ, дальше по одному появляются воля, шкала и множители. Только расчёт, без экрана.
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers")

export type Look = { light: boolean, will: boolean, meter: boolean, mult: boolean, news: string? }
local Lesson = {}
local LIGHT = 5 -- сколько боёв светится ответ
local NEW = { { key = "will", at = 9 }, { key = "meter", at = 11 }, { key = "mult", at = 13 } } -- сколько боёв уже сыграно

-- fights — сколько боёв сыграл игрок; nil — ещё не знаем, показываем всё
function Lesson.at(fights: number?): Look
	local n = fights or math.huge
	local out: any = { light = n < LIGHT, news = nil }
	for _, x in NEW do
		out[x.key] = n >= x.at
		if n == x.at then
			out.news = x.key
		end
	end
	return out
end
-- чем ответить на замах врага; замах скрыт — подсказать нечего
function Lesson.answer(tell: string?): string?
	return if tell then Numbers.counter[tell] else nil
end

return Lesson
