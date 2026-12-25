--!strict
-- Привычка соперника: когда он врёт чаще и двойным обманом (core/Habit). У каждого своя и одна на весь матч (core/Habit). hint — его реплики по раундам: намёк, а не подсказка.
-- Имя привычки игроку не показывать: её узнают по поведению.
export type Habit = { hint: { { string } } } -- пары: по-русски, по-английски
return {
	list = { "sore", "full", "turn", "twice" },
	own = { ["Дядя Витя Лишняя Деталь"] = "turn", ["Тётя Света Попкорн"] = "turn" } :: { [string]: string }, -- кому привычка назначена, а не выпала
	by = {
		-- врёт иначе сразу после проигранной стычки
		sore = { hint = {
			{ "Ненавижу проигрывать. Сразу хочется схитрить.", "I hate losing. It makes me want to cheat." },
			{ "Попадёшь по мне — пожалеешь, что поверил.", "Hit me once and you will regret trusting me." },
			{ "Больно? Мне больно — я хитрю.", "When it hurts, I get sneaky." },
		} },
		-- врёт иначе, когда шкала почти полна
		full = { hint = {
			{ "Как полоска заполнится, я такое выкину.", "Wait till my bar fills up. I get creative." },
			{ "Чем полнее шкала, тем хитрее рожа.", "Fuller bar, sneakier face." },
			{ "Почти накопил. Дальше начнётся интересное.", "Almost charged. That is when it gets fun." },
		} },
		-- врёт иначе в первой стычке после сбоя и дописки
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
