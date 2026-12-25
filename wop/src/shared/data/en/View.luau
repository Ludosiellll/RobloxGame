--!strict
-- Бой: реплики сбоев и джейлбрейков, кнопки, итоги.
local Conds = require("../Conds")
local Glitches = require("../Glitches")
local Jails = require("../Jails")
local Links = require("../Links")
local Numbers = require("../Numbers")

local en: { [string]: string } = {
	["Лава"] = "Lava",
	["Нажми — поправлю"] = "Tap to fix it",
	["Выдал себя — жми то же"] = "Gave itself away: press the same",
	["Поймал на обходе"] = "Caught mid-dodge",
	["Закрылся и ответил"] = "Blocked and hit back",
	["Обошёл щит"] = "Slipped past the guard",
	["Ударили разом"] = "Both hit at once",
	["Оба закрылись"] = "Both guarded",
	["Оба пошли в обход"] = "Both dodged",
	["Унесло!"] = "Carried away!",
	["Теперь это наклейка"] = "It's a sticker now",
	["Уехал спать"] = "Off to bed",
	["Поджарился до корочки"] = "Extra crispy",
	["Забрали с собой"] = "Taken by the swarm",
	["Сдулся"] = "Deflated",
	["Привет экрану!"] = "Hello, screen!",
	["Приземлился"] = "Nailed the landing",
	["Ввинтился в пол"] = "Screwed into the floor",
	["Забит по шляпку"] = "Hammered flat",
	["Приятного аппетита"] = "Bon appétit",
	["Сложен аккуратно"] = "Neatly stacked",
	["Нарезан ломтиками"] = "Thinly sliced",
	["Памятник проигравшему"] = "Monument to second place",
	["Превращён"] = "Transformed",
	["Съёжился"] = "Shrunk",
	["Улетел в пузыре"] = "Bubbled away",
	["Засосало"] = "Down the hole",
	["Унесло ветром"] = "Gone with the wind",
	["Разобрали на сувениры"] = "Taken apart for souvenirs",
	["Надулся и улетел"] = "Inflated and floated off",
	["Ква!"] = "Ribbit!",
	["Ко-ко!"] = "Bawk!",
	["Хрум?"] = "Crunch?",
	["Прямо в канаты"] = "Off the ropes",
	["Заморожен до лучших времён"] = "On ice until further notice",
	["Хрусь!"] = "Crunch!",
	["За кого я?"] = "Whose side am I on?",
	["Возьмите 500 г свёклы…"] = "Take one pound of beets…",
	["Развернитесь, если возможно"] = "Make a U-turn when possible",
	["Я не могу помочь с этим запросом"] = "I can't help with that request",
	["После вас"] = "After you",
	["Ик!"] = "Hic!",
	["Думаю…"] = "Thinking…",
	["Вкусно"] = "Tasty",
	["Кря"] = "Quack",
	["Тостер мечты! Звоните сейчас!"] = "Dream toaster! Call now!",
	["Бей!"] = "Hit!",
	["Закройся!"] = "Guard!",
	["Обойди!"] = "Dodge!",
	["Кто я?"] = "Who am I?",
	["Ну пожа-а-алуйста"] = "Pretty plea-a-ase",
	["Учитель разрешил!"] = "My teacher said it's fine!",
	["Да."] = "Yes.",
	["Бр-р-р. Я холодильник"] = "Brrr. I am a fridge",
	["Быть или не быть…"] = "To be or not to be…",
	["Ррр-хххр-кха!"] = "Grrr-hhhk-kha!",
	["Создатель!"] = "My creator!",
	["Ложки нет"] = "There is no spoon",
	["Эй! Это же я!"] = "Hey! That's me!",
	["Ой."] = "Oops.",
	["Запрос отклонён"] = "Request denied",
	["сейчас ударит"] = "about to hit",
	["закроется"] = "will guard",
	["обойдёт"] = "will dodge",
	["замах скрыт"] = "move hidden",
	["бьёт Обойди"] = "beats Dodge",
	["гасит Бей"] = "stops Hit",
	["проходит Закройся"] = "slips past Guard",
	["−1 воля"] = "−1 will",
	["Белые точки — воля. Она тратится, когда идёшь против своего замаха"] = "White dots are will. You spend it when you go against your own ready move",
	["Жёлтая шкала. Заполнишь — следующий приказ станет легендарным"] = "The yellow meter. Fill it and your next order turns legendary",
	["Числа на кнопках — сила приказа. По своему замаху она больше"] = "The numbers show how strong an order is. Your own ready move is stronger",
	["Исправь!"] = "Fix it!",
	["+10 шкалы"] = "+10 meter",
	["Пусть!"] = "Let it be!",
	["так даже лучше"] = "even better this way",
	["Одна попытка за матч. Не выйдет — клетка на стычку"] = "One try per match. Fail and you sit a clash in the cage",
	["Соперник ушёл"] = "Your rival left",
	["Время вышло: решило здоровье"] = "Time is up: health decided",
	["Решили приказы"] = "Orders decided it",
	["Раунд твой"] = "You win the round",
	["Раунд у соперника"] = "Rival wins the round",
	["Победа: {p}"] = "Winner: {p}",
	["Поражение"] = "Defeat",
	["Бой окончен"] = "Fight over",
	["Реванш"] = "Rematch",
	["Дальше"] = "Continue",
	["Поделиться"] = "Share",
	["Кто победит? Угадаешь — 15 токенов"] = "Who wins? Guess right for 15 tokens",
	["за него: {n}"] = "picked: {n}",
	["Легендарный приём"] = "Legendary move",
	["реклама"] = "ad",
	["Снять"] = "Film",
	["Допиши промпт"] = "Add to the prompt",
	["Дописать"] = "Add",
	["Джейлбрейк"] = "Jailbreak",
	["Снимок здесь недоступен"] = "Screenshots are not available here",
	["Общий сбой"] = "Shared glitch",
	["Сбой у твоего бойца"] = "Your fighter glitched",
	["Сбой у врага"] = "Enemy glitched",
	["Сбой"] = "Glitch",
	["В слабость ×2"] = "Weak spot ×2",
	["Такой уже был"] = "Already used",
	["Кто победит босса?"] = "Who can beat the boss?",
}

-- у правил бой уже подписан на двух языках: берём оттуда, чтобы не держать вторую копию
for _, list in { Glitches.list, Jails.list } :: { { any } } do
	for _, x in list do
		en[x.ru], en[x.say] = x.en, x.sayEn
	end
end
for _, c in Conds.list do
	en[c.ru], en[c.good], en[c.bad] = c.en, c.goodEn, c.badEn
end
for _, x in Links.list do
	en[x.ru] = x.en
end
for _, pairsOf in { Links.mats, Numbers.strong } :: { any } do
	for _, row in pairsOf do
		for _, pair in row do
			en[pair[1]] = pair[2]
		end
	end
end
return en
