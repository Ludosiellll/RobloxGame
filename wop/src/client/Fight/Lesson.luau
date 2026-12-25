--!strict
-- Чему учит экран боя: первые бои светится верный ответ, дальше по одному появляются воля, шкала и множители. Сам ответ считает core/Fight.answer.
export type Look = { light: boolean, will: boolean, meter: boolean, mult: boolean, news: string?, busy: boolean }
local Lesson = {}
local LIGHT = 5 -- сколько боёв светится ответ
local NEW = { { key = "will", at = 9 }, { key = "meter", at = 11 }, { key = "mult", at = 13 } } -- сколько боёв уже сыграно
-- busy: экран занят уроком (подсвечен ответ, новая кнопка или новая шкала), баннеры и приглашения ждут

-- fights — сколько боёв сыграл игрок; nil — ещё не знаем, показываем всё
function Lesson.at(fights: number?): Look
	local n = fights or math.huge
	local out: any = { light = n < LIGHT, news = nil, busy = n < LIGHT }
	for _, x in NEW do
		out[x.key] = n >= x.at
		if n == x.at then
			out.news, out.busy = x.key, true
		end
	end
	return out
end
return Lesson
