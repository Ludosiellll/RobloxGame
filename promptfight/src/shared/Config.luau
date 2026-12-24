--!strict
-- Деньги, товары и время. Номера товаров появятся, когда их создадут в Creator Hub: пока ноль, в магазине стоит «скоро».
local Config = {}

export type Item = { key: string, kind: string, id: any, name: string, about: string, tokens: number? }

-- Подписки покупаются за настоящие деньги, пропуска и токены — за Robux.
Config.shop = {
	{ key = "plus", kind = "sub", id = "", name = "Плюс", about = "Заказы платят вдвое больше, в альбоме 40 мест вместо 20." },
	{ key = "ultra", kind = "sub", id = "", name = "Ультра", about = "Всё из Плюса, облики ИИ и свой сервер, где у друзей нет предела слов." },
	{ key = "skins", kind = "pass", id = 0, name = "Облики ИИ", about = "Четыре раскраски: золото, ночь, конфета, хром." },
	{ key = "boards", kind = "pass", id = 0, name = "Клавиатуры", about = "Четыре набора клавиш для твоего ноутбука." },
	{ key = "cheers", kind = "pass", id = 0, name = "Победы", about = "Салют, дождь из уточек и окна с ошибками после победы." },
	{ key = "tokens1", kind = "product", id = 0, name = "500 токенов", about = "На один-два уровня прокачки.", tokens = 500 },
	{ key = "tokens2", kind = "product", id = 0, name = "1800 токенов", about = "На целую линию прокачки.", tokens = 1800 },
	{ key = "tokens3", kind = "product", id = 0, name = "6000 токенов", about = "На новую версию ИИ целиком.", tokens = 6000 },
} :: { Item }

-- Облики не дают силы в бою.
Config.skins = {
	{ key = "own", name = "Свой" },
	{ key = "gold", name = "Золото", colors = { "#f2b632", "#fff2c2", "#7a4a12" } },
	{ key = "night", name = "Ночь", colors = { "#3b3f73", "#ffcf5a", "#16182e" } },
	{ key = "candy", name = "Конфета", colors = { "#ff8fc0", "#fff3f8", "#c2427f" } },
	{ key = "chrome", name = "Хром", colors = { "#c8d2d8", "#5e7079", "#28323a" } },
} :: { any }
Config.boards = {
	{ key = "own", name = "Обычная", plain = "#fffaf0", soft = "#7fbfae", hot = "#ef5b3a" },
	{ key = "dark", name = "Тёмная", plain = "#3a3f4b", soft = "#565d6e", hot = "#ffd23c" },
	{ key = "berry", name = "Ягодная", plain = "#ffe3ec", soft = "#e0668f", hot = "#6a2f6d" },
	{ key = "forest", name = "Лесная", plain = "#eef0d6", soft = "#6e9a4d", hot = "#c9702c" },
	{ key = "sea", name = "Морская", plain = "#e6f4f7", soft = "#3f8fb0", hot = "#f2a33a" },
} :: { any }
Config.cheers = {
	{ key = "own", name = "Конфетти" },
	{ key = "rockets", name = "Салют" },
	{ key = "ducks", name = "Уточки" },
	{ key = "errors", name = "Ошибки" },
} :: { any }

Config.album = 20
Config.albumPlus = 40
Config.promptLimit = 160 -- знаков
Config.patchLimit = 60
Config.freeWords = 40 -- предел слов на своём сервере подписчика «Ультра»

Config.countdown = 3.6 -- бойцы собираются и здороваются
Config.after = 2.6 -- после победы до итогов
Config.lead = 0.4 -- на столько вперёд сервер ставит дополнение к промпту, чтобы оно дошло до всех вовремя

Config.duel = { write = 25, wait = 9, look = 5, wins = 2, words = 8, level = 2, patches = 2 }

function Config.fightPay(win: boolean, level: number): number
	return if win then 60 + level * 25 else 30 + level * 8
end
Config.duelPay = { win = 120, lose = 50, botWin = 70, botLose = 30, guess = 15 }
Config.cups = { win = 10, lose = -4, bot = 3 }

function Config.dailyPay(streak: number): number
	return 150 + math.min(6, streak - 1) * 25
end

-- Каждая новая версия ИИ навсегда прибавляет десятую часть к токенам.
function Config.bonus(version: number): number
	return 1 + (version - 1) * 0.1
end

return Config
