--!strict
-- Привычка соперника: когда он обманывает замахом. У каждого своя и одна на весь матч (core/Habit). hint — его реплики по раундам: намёк, а не подсказка.
-- Имя привычки игроку не показывать: её узнают по поведению.
export type Habit = { hint: { { string } } } -- пары: по-русски, по-английски
return {
	list = { "sore", "broke", "turn", "twice" },
	own = { ["Дядя Витя Лишняя Деталь"] = "turn", ["Тётя Света Попкорн"] = "turn" } :: { [string]: string }, -- кому привычка назначена, а не выпала
	by = {
		-- врёт сразу после проигранной стычки
		sore = { hint = {
			{ "Ненавижу проигрывать. Сразу хочется схитрить.", "I hate losing. It makes me want to cheat." },
			{ "Попадёшь по мне — пожалеешь, что поверил.", "Hit me once and you will regret trusting me." },
			{ "Больно? Мне больно — я хитрю.", "When it hurts, I get sneaky." },
		} },
		-- врёт, когда воля кончилась
		broke = { hint = {
			{ "Думаешь, без точек над головой я честный?", "Think I am honest once my dots run out?" },
			{ "Терять уже нечего. Самое время врать.", "Nothing left to lose. Perfect time to lie." },
			{ "Пустой карман, а фокус всё равно покажу.", "Empty pockets, but I still know a trick." },
		} },
		-- врёт в первой стычке после сбоя и дописки
		turn = { hint = {
			{ "Обожаю сюрпризы. После них никто не смотрит на руки.", "I love surprises. Nobody watches my hands after one." },
			{ "Моргнул экран — у меня новый план.", "Screen blinks, I get a new plan." },
			{ "Отвлёкся? Вот тут-то я и начинаю.", "Distracted? That is when I start." },
		} },
		-- каждую вторую стычку делает то же, что в прошлую, что бы ни показывал
		twice = { hint = {
			{ "Хороший приём и повторить не стыдно.", "A good move is worth repeating." },
			{ "Раз, раз. Два, два. Люблю пары.", "One, one. Two, two. I like pairs." },
			{ "Что было, то и будет. Почти всегда.", "What was, will be. Almost always." },
		} },
	} :: { [string]: Habit },
}
