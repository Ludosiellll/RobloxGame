--!strict
-- Время и пределы. Деньги — core/Economy, товары — data/Goods.
return {
	spareNames = false, -- запасные имена ИИ (data/Factions, spare) вместо обычных везде сразу: на случай жалобы на имена
	plots = 8,
	prompt = 90, words = 8, patch = 40, freeWords = 30, -- знаков и слов; freeWords — свой сервер подписчика
	queue = 8, -- секунд ждём живого, потом запись
	travel = false, -- соперник с другого сервера (server/Travel). На настоящих серверах не проверено, поэтому выключено
	write = 18, writeNext = 15, hurry = 8, -- на промпт; остаток, когда соперник уже сдал
	cond = 3, born = 3, after = 5, grace = 0.15, lead = 0.25, press = 0.5, -- press: через столько после нажатия развязка; lead: на столько сервер ставит начало вперёд, чтобы все успели получить
	album = 20, albumPlus = 60,
	cycle = 720,
	rate = 10, burst = 24, -- просьб в секунду
}
