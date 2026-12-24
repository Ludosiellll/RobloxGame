--!strict
-- Уроки после поколения и ночные слова. Против людей уроки силы не дают: лестница, боссы, база.
-- max — сколько раз можно взять; gen — с какого поколения попадается.
export type Lesson = { key: string, kind: string, rarity: number, name: string, about: string, max: number, gen: number, value: number? }
local list: { Lesson } = {
	{ key = "context", kind = "line", rarity = 1, name = "Длинный контекст", about = "Ещё одно слово в промпте на лестнице.", max = 4, gen = 1 },
	{ key = "params", kind = "line", rarity = 1, name = "Больше параметров", about = "На лестнице удары сильнее на 2 %.", max = 10, gen = 1 },
	{ key = "accuracy", kind = "line", rarity = 1, name = "Меньше выдумок", about = "На лестнице плохие сбои реже.", max = 10, gen = 2 },
	{ key = "patches", kind = "line", rarity = 2, name = "Ещё карточка дописки", about = "На лестнице карточек дописки больше на одну.", max = 3, gen = 2 },

	{ key = "miner", kind = "perk", rarity = 2, name = "Фоновые задачи", about = "База приносит на 10 % больше токенов.", max = 1, gen = 3 },
	{ key = "wide", kind = "perk", rarity = 2, name = "Глубокая копилка", about = "Копилка вмещает на час больше.", max = 1, gen = 3 },
	{ key = "haggle", kind = "perk", rarity = 2, name = "Торг", about = "Железо дешевле на 5 %.", max = 1, gen = 3 },
	{ key = "quick", kind = "perk", rarity = 2, name = "Скорочтение", about = "Обучение быстрее на 10 %.", max = 1, gen = 4 },
	{ key = "handy", kind = "perk", rarity = 1, name = "Золотые руки", about = "Мелкие дела платят вдвое.", max = 1, gen = 2 },
	{ key = "calm", kind = "perk", rarity = 2, name = "Холодная голова", about = "Жар базы вдвое меньше мешает в бою.", max = 1, gen = 4 },
	{ key = "climber", kind = "perk", rarity = 3, name = "Альпинист", about = "Бои на лестнице платят на 25 % больше.", max = 1, gen = 5 },
	{ key = "scholar", kind = "perk", rarity = 3, name = "Отличница", about = "Слова растут вдвое быстрее.", max = 1, gen = 5 },
	{ key = "lucky", kind = "perk", rarity = 3, name = "Знакомый курьер", about = "Подарок дня больше на половину.", max = 1, gen = 6 },

	-- эти не кончаются: key — само слово (word) или вид награды; сколько — value в карточке
	{ key = "word", kind = "word", rarity = 1, name = "Новое слово", about = "ИИ выучила слово: сразу +5 к его мастерству.", max = 999, gen = 1, value = 5 },
	{ key = "tokens", kind = "tokens", rarity = 1, name = "Подработка", about = "Токены за полчаса работы базы, сразу.", max = 999, gen = 5, value = 30 },
	{ key = "shadow", kind = "shadow", rarity = 2, name = "Тень торговца", about = "Теневые монеты для ночного торговца.", max = 999, gen = 5, value = 2 },
	{ key = "fame", kind = "fame", rarity = 2, name = "Интервью", about = "Слава базы растёт.", max = 999, gen = 8, value = 10 },
}

-- Ночные слова и слова уроков. Каждое есть в словаре тел (проверяет tests/Player.spec); английские — в en/Server.
local words = {
	"кот", "собака", "дракон", "робот", "пицца", "тостер", "акула", "зомби", "пират", "ниндзя", "рыцарь", "медведь", "паук", "краб", "утка", "пингвин",
	"жираф", "слон", "волк", "лиса", "кактус", "холодильник", "танк", "ракета", "вампир", "призрак", "единорог", "динозавр", "осьминог", "торнадо",
	"вулкан", "чайник", "пылесос", "гриб", "банан", "огурец", "скелет", "ведьма", "повар", "учитель", "лягушка", "змея", "сова", "бык", "горилла", "улитка", "черепаха", "феникс",
}

local by: { [string]: Lesson } = {}
for _, x in list do
	by[x.key] = x
end
return { list = list, by = by, words = words }
