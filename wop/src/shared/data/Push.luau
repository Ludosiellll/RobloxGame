--!strict
-- Уведомления Roblox. Строки создаёт владелец в Creator Dashboard (Engagement → Notifications) и вписывает сюда их id; пока id пуст, код молчит.
-- До 99 знаков, в фигурных скобках — параметры, их подставляет server/Push. Правила: create.roblox.com/docs/production/promotion/experience-notifications
export type Note = { id: string, text: string, en: string }
return {
	-- ночное слово готово: боец ждёт бесплатного боя
	word = { id = "", text = "Твоя ИИ выучила слово «{word}». Сними ткань и проверь бойца!", en = "Your AI learned the word “{word}”. Pull off the cloth and test the fighter!" },
	-- бойца забрали, пока хозяина не было
	caged = { id = "", text = "Твоего бойца забрали в чужую клетку. Отбей его одним боем!", en = "Your fighter was locked in someone's cage. Win it back in one fight!" },
	-- за тридцать часов до конца сезона, только тем, кто в нём играл
	season = { id = "", text = "Сезон кончается завтра. Ты на ступени {step} из 30, до следующей очков: {left}.", en = "The season ends tomorrow. You are on step {step} of 30, points to the next: {left}." },
} :: { [string]: Note }
