--!strict
-- Почему стычка кончилась так: ключ → фраза по-русски и по-английски. Ключ приходит в событии strike (v.why), у каждого бойца свой: фраза обращена к его хозяину.
return {
	win_hit = { "Он обходил — и попал под удар", "They sidestepped right into your hit" },
	win_guard = { "Закрылся и поймал удар", "You blocked and hit back" },
	win_dodge = { "Он закрылся, а ты обошёл", "They blocked, you went around" },
	lose_hit = { "Ударил, а он закрылся", "You hit, but they blocked" },
	lose_guard = { "Закрылся, а он обошёл", "You blocked, they went around" },
	lose_dodge = { "Обходил и попал под удар", "You sidestepped into their hit" },
	draw_hit = { "Ударили разом", "You both hit" },
	draw_guard = { "Оба закрылись", "You both blocked" },
	draw_dodge = { "Оба пошли в обход", "You both sidestepped" },
	fooled = { "Он поверил твоему замаху", "They fell for your fake" },
	tricked = { "Замах был ложный, а ты поверил", "The wind-up was fake and you fell for it" },
	doubled = { "Ты ждал обмана, а он обманул вдвойне", "You expected a fake, they faked twice" },
	caught = { "Он обманул, а ты не поверил", "They faked, you saw through it" },
	tired = { "Воля кончилась, приказ вышел слабым", "Out of will, so the order was weak" },
	bored = { "Третий раз одно и то же: приказ слабее", "Same order three times, so it got weaker" },
	asleep = { "Боец спал и не ответил", "Your fighter was asleep" },
	sleeping = { "Он спал, удар прошёл сам", "They were asleep, free hit" },
	ghost = { "Удар прошёл сквозь тебя", "The hit went right through you" },
	through = { "Удар прошёл сквозь него", "Your hit went right through them" },
	mute = { "Загрузка: приказы не дошли", "Loading: no orders got through" },
} :: { [string]: { string } }
