--!strict
-- Товары за Robux и облики. Ключи и цены — store/goods.json, номера Roblox — data/Ids. Нет номера — в магазине не показываем.
-- Случайного за Robux нет, победу над человеком не продаём.
local Ids = require("./Ids") :: { [string]: any }

-- tokens (или hours часов работы базы, если это больше: Economy.pack), skip (секунд обучения), credit — «лежит в запасе, пока не потратит» (Shop.take)
export type Item = { key: string, kind: string, price: number, name: string, about: string, tokens: number?, hours: number?, skip: number?, credit: boolean?, once: boolean? }
local list: { Item } = {
	{ key = "double", kind = "pass", price = 249, name = "Двойные токены", about = "Все токены, что ты зарабатываешь, вдвое. Навсегда: бои, мелкие дела и датацентр." },
	{ key = "nightshift", kind = "pass", price = 199, name = "Ночная смена", about = "Датацентр копит токены 10 часов вместо 2, а обучение без тебя идёт вдвое быстрее." },
	{ key = "gold", kind = "pass", price = 399, name = "Золотой контейнер", about = "Вся база в золоте, золотое имя и место на VIP-помосте. Только вид." },
	{ key = "album", kind = "pass", price = 99, name = "Большой альбом", about = "60 бойцов вместо 20 и три охранника у базы." },
	{ key = "skins", kind = "pass", price = 149, name = "Облики ИИ", about = "Четыре отделки ядра твоей ИИ: золото, ночь, конфета и хром. Только вид." },
	{ key = "finishers", kind = "pass", price = 129, name = "Сцены победы", about = "Новые праздники победы, их видит весь Двор. Только вид." },
	-- по одному виду: рождение бойца (looks.birth) и праздник победы (looks.cheer). Рисует бой по Recipe.birth и Recipe.cheer
	{ key = "birthbolt", kind = "pass", price = 69, name = "Рождение: молния", about = "Твой боец рождается из молнии с неба. Видит весь Двор. Только вид." },
	{ key = "birthdrone", kind = "pass", price = 79, name = "Рождение: доставка", about = "Бойца привозит дрон, а коробка разваливается. Видит весь Двор. Только вид." },
	{ key = "birthcake", kind = "pass", price = 69, name = "Рождение: из торта", about = "Боец выпрыгивает из торта. Видит весь Двор. Только вид." },
	{ key = "birthglitch", kind = "pass", price = 49, name = "Рождение: лужа глюков", about = "Боец поднимается из лужи глюков. Видит весь Двор. Только вид." },
	{ key = "winstatue", kind = "pass", price = 59, name = "Победа: памятник", about = "После победы рядом с бойцом вырастает его золотая статуя. Только вид." },
	{ key = "windisco", kind = "pass", price = 59, name = "Победа: дискотека", about = "После победы кольцо становится танцполом с шаром. Только вид." },
	{ key = "winufo", kind = "pass", price = 69, name = "Победа: тарелка", about = "После победы прилетает тарелка и поднимает бойца лучом. Только вид." },
	{ key = "starter", kind = "product", price = 59, name = "Набор новичка", about = "600 токенов, неоновая вывеска и плащ охраннику. Один раз.", tokens = 600, once = true },
	{ key = "tokens1", kind = "product", price = 49, name = "Карман токенов", about = "1 200 токенов. Датацентр уже большой — час его работы.", tokens = 1200, hours = 1 },
	{ key = "tokens2", kind = "product", price = 199, name = "Коробка токенов", about = "6 500 токенов. Датацентр уже большой — пять часов его работы.", tokens = 6500, hours = 5 },
	{ key = "tokens3", kind = "product", price = 699, name = "Поддон токенов", about = "30 000 токенов. Датацентр уже большой — двадцать часов его работы.", tokens = 30000, hours = 20 },
	{ key = "train10", kind = "product", price = 19, name = "Доучить 10 минут", about = "Пропускает до 10 минут обучения.", skip = 600 },
	{ key = "train60", kind = "product", price = 39, name = "Доучить час", about = "Пропускает до часа обучения.", skip = 3600 },
	{ key = "train480", kind = "product", price = 99, name = "Доучить 8 часов", about = "Пропускает до 8 часов обучения.", skip = 28800 },
	{ key = "night2", kind = "product", price = 49, name = "Второй ночной боец", about = "Этой ночью ИИ учит два слова вместо одного.", credit = true },
	-- переиграть решающий раунд ступени (server/Retry); продаётся, только пока есть что переигрывать
	{ key = "retry", kind = "product", price = 29, name = "Ещё попытка", about = "Проиграл на лестнице 1:2? Переиграй решающий раунд с прежним промптом или новым. До трёх раз на ступень в день.", credit = true },
	{ key = "bossback", kind = "product", price = 29, name = "Снова на босса", about = "Встать в этом бою с боссом ещё раз, с новым промптом.", credit = true },
	{ key = "bossword", kind = "product", price = 45, name = "Моё слово боссу", about = "Босс Двора носит твоё слово до конца боя. Слово проходит фильтр Roblox.", credit = true },
	{ key = "rain", kind = "product", price = 99, name = "Дождь из моего слова", about = "Минуту твоё слово падает на весь Двор. Слово проходит фильтр Roblox.", credit = true },
	{ key = "poster", kind = "product", price = 49, name = "Мой плакат", about = "Твоё слово на плакатах толпы в твоих боях целую неделю. Слово проходит фильтр Roblox.", credit = true },
	-- тему выбирают из data/Themes, свободного текста нет; забирает server/Party, когда раунд начался
	{ key = "theme", kind = "product", price = 79, name = "Своя тема раунда", about = "Созови общий раунд и выбери ему тему из всех, что есть в игре.", credit = true },
	{ key = "gift", kind = "product", price = 149, name = "Подарок Двору", about = "Всем на сервере двойные токены на 30 минут. Твоё имя на большом экране." },
	-- награда за рекламу (server/Ads): четверть того, что база накопила без хозяина. Продаётся, только пока есть к чему прибавить
	{ key = "bank2", kind = "product", price = 49, name = "Прибавка к копилке", about = "Ещё +25 % к токенам, что база накопила, пока тебя не было." },
	-- подписка: появится, когда будет номер вида "EXP-…"
	{ key = "plus", kind = "sub", price = 149, name = "Плюс", about = "На четверть больше токенов, подарок дня вдвое, вторая дорожка наград сезона и нет предела слов на твоём частном сервере." },
}
local by: { [string]: Item } = {}
for _, item in list do
	by[item.key] = item
end

-- Облики. need: ключ пропуска; earn — достаётся в игре или набором, за что — в about.
export type Look = { kind: string, key: string, name: string, need: string?, earn: string?, about: string?, colors: { string }? }
local looks: { Look } = {
	{ kind = "base", key = "own", name = "Ржавый контейнер" },
	{ kind = "base", key = "gold", name = "Золотой контейнер", need = "gold" },
	{ kind = "name", key = "own", name = "Обычное имя" },
	{ kind = "name", key = "gold", name = "Золотое имя", need = "gold" },
	{ kind = "skin", key = "own", name = "Заводской корпус" },
	{ kind = "skin", key = "gold", name = "Золото", need = "skins", colors = { "#f2b632", "#fff2c2", "#7a4a12" } },
	{ kind = "skin", key = "night", name = "Ночь", need = "skins", colors = { "#3b3f73", "#ffcf5a", "#16182e" } },
	{ kind = "skin", key = "candy", name = "Конфета", need = "skins", colors = { "#ff8fc0", "#fff3f8", "#c2427f" } },
	{ kind = "skin", key = "chrome", name = "Хром", need = "skins", colors = { "#c8d2d8", "#5e7079", "#28323a" } },
	{ kind = "skin", key = "cup", name = "Субботний кубок", earn = "cup", about = "Ты выиграл Субботний кубок Двора.", colors = { "#ffc93c", "#fff4d6", "#7a2e8e" } },
	{ kind = "skin", key = "war", name = "Корона недели", earn = "war", about = "Твоя ИИ выиграла неделю, и ты за неё дрался.", colors = { "#ffd23c", "#ffffff", "#9b2f2f" } },
	{ kind = "cheer", key = "own", name = "Конфетти" },
	{ kind = "cheer", key = "rockets", name = "Салют", need = "finishers" },
	{ kind = "cheer", key = "ducks", name = "Уточки", need = "finishers" },
	{ kind = "cheer", key = "errors", name = "Окна с ошибками", need = "finishers" },
	{ kind = "cheer", key = "statue", name = "Памятник", need = "winstatue" },
	{ kind = "cheer", key = "disco", name = "Дискотека", need = "windisco" },
	{ kind = "cheer", key = "ufo", name = "Тарелка", need = "winufo" },
	{ kind = "birth", key = "own", name = "Со своего экрана" },
	{ kind = "birth", key = "bolt", name = "Молния с неба", need = "birthbolt" },
	{ kind = "birth", key = "drone", name = "Доставка дроном", need = "birthdrone" },
	{ kind = "birth", key = "cake", name = "Из торта", need = "birthcake" },
	{ kind = "birth", key = "puddle", name = "Из лужи глюков", need = "birthglitch" },
	{ kind = "coat", key = "own", name = "Без плаща" },
	{ kind = "coat", key = "starter", name = "Плащ охранника", earn = "starter", about = "Из набора новичка." },
	-- за друзей: server/Invites. «Напарники» достаются обоим
	{ kind = "skin", key = "duo", name = "Напарники", earn = "duo", about = "Позови друга: после его первого боя облик будет у вас обоих.", colors = { "#ffb35c", "#3fd0c9", "#2a3350" } },
	{ kind = "title", key = "host", name = "Душа компании", earn = "host", about = "Приведи трёх друзей в игру." },
	{ kind = "title", key = "crowd", name = "Собрал толпу", earn = "crowd", about = "Приведи пятерых друзей в игру." },
	-- сезоны: data/Season. Титул — строка под именем; корпуса — как у «Обликов ИИ»
	{ kind = "title", key = "own", name = "Без титула" },
	{ kind = "title", key = "fuse", name = "Пробки выбило", earn = "fuse", about = "Награда сезона" },
	{ kind = "title", key = "socket", name = "Гроза розеток", earn = "socket", about = "Награда сезона" },
	{ kind = "skin", key = "spark", name = "Искра", earn = "spark", about = "Награда сезона", colors = { "#ffd84a", "#2b2f3a", "#8a5a10" } },
	{ kind = "skin", key = "storm", name = "Молния", earn = "storm", about = "Награда сезона на дорожке «Плюс»", colors = { "#7fd4ff", "#f4fbff", "#1f3f6e" } },
	{ kind = "title", key = "hands", name = "Не трогать руками", earn = "hands", about = "Награда сезона на дорожке «Плюс»" },
	{ kind = "title", key = "current", name = "Повелитель тока", earn = "current", about = "Награда сезона на дорожке «Плюс»" },
	{ kind = "skin", key = "overheat", name = "Перегрев", earn = "overheat", about = "Награда сезона на дорожке «Плюс»", colors = { "#ff5a36", "#ffcf5a", "#5a1410" } },
	{ kind = "title", key = "frozen", name = "Мёрзлый промпт", earn = "frozen", about = "Награда сезона" },
	{ kind = "title", key = "snowman", name = "Инженер-снеговик", earn = "snowman", about = "Награда сезона" },
	{ kind = "skin", key = "rime", name = "Иней", earn = "rime", about = "Награда сезона", colors = { "#dff3ff", "#8fc7e8", "#4a7490" } },
	{ kind = "skin", key = "polar", name = "Полярная ночь", earn = "polar", about = "Награда сезона на дорожке «Плюс»", colors = { "#1d2b53", "#7df0c8", "#0c1226" } },
	{ kind = "title", key = "coolhead", name = "Холодный расчёт", earn = "coolhead", about = "Награда сезона на дорожке «Плюс»" },
	{ kind = "title", key = "zero", name = "Абсолютный ноль", earn = "zero", about = "Награда сезона на дорожке «Плюс»" },
	{ kind = "skin", key = "icebreaker", name = "Ледокол", earn = "icebreaker", about = "Награда сезона на дорожке «Плюс»", colors = { "#c23b2e", "#f2f6f8", "#23333f" } },
	{ kind = "title", key = "cache", name = "Чистый кэш", earn = "cache", about = "Награда сезона" },
	{ kind = "title", key = "bugs", name = "Гроза багов", earn = "bugs", about = "Награда сезона" },
	{ kind = "skin", key = "mint", name = "Мята", earn = "mint", about = "Награда сезона", colors = { "#9fe8c4", "#ffffff", "#3f8a6a" } },
	{ kind = "skin", key = "melon", name = "Арбуз", earn = "melon", about = "Награда сезона на дорожке «Плюс»", colors = { "#3f9b4a", "#ff6b78", "#1f4a28" } },
	{ kind = "title", key = "broom", name = "Хозяин метлы", earn = "broom", about = "Награда сезона на дорожке «Плюс»" },
	{ kind = "title", key = "dust", name = "Ни одной пылинки", earn = "dust", about = "Награда сезона на дорожке «Плюс»" },
	{ kind = "skin", key = "lavender", name = "Лаванда", earn = "lavender", about = "Награда сезона на дорожке «Плюс»", colors = { "#b79ae8", "#f4ecff", "#5a4390" } },
}

local function id(key: string): any
	local v = Ids[key]
	return if v and v ~= 0 and v ~= "" then v else nil
end

return { list = list, by = by, looks = looks, id = id }
