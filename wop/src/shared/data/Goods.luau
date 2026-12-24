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
	{ key = "starter", kind = "product", price = 59, name = "Набор новичка", about = "600 токенов, неоновая вывеска и плащ охраннику. Один раз.", tokens = 600, once = true },
	{ key = "tokens1", kind = "product", price = 49, name = "Карман токенов", about = "1 200 токенов. Датацентр уже большой — час его работы.", tokens = 1200, hours = 1 },
	{ key = "tokens2", kind = "product", price = 199, name = "Коробка токенов", about = "6 500 токенов. Датацентр уже большой — пять часов его работы.", tokens = 6500, hours = 5 },
	{ key = "tokens3", kind = "product", price = 699, name = "Поддон токенов", about = "30 000 токенов. Датацентр уже большой — двадцать часов его работы.", tokens = 30000, hours = 20 },
	{ key = "train10", kind = "product", price = 19, name = "Доучить 10 минут", about = "Пропускает до 10 минут обучения.", skip = 600 },
	{ key = "train60", kind = "product", price = 39, name = "Доучить час", about = "Пропускает до часа обучения.", skip = 3600 },
	{ key = "train480", kind = "product", price = 99, name = "Доучить 8 часов", about = "Пропускает до 8 часов обучения.", skip = 28800 },
	{ key = "night2", kind = "product", price = 49, name = "Второй ночной боец", about = "Этой ночью ИИ учит два слова вместо одного.", credit = true },
	{ key = "bossback", kind = "product", price = 29, name = "Снова на босса", about = "Встать в этом бою с боссом ещё раз, с новым промптом.", credit = true },
	{ key = "bossword", kind = "product", price = 45, name = "Моё слово боссу", about = "Босс Двора носит твоё слово до конца боя. Слово проходит фильтр Roblox.", credit = true },
	{ key = "rain", kind = "product", price = 99, name = "Дождь из моего слова", about = "Минуту твоё слово падает на весь Двор. Слово проходит фильтр Roblox.", credit = true },
	{ key = "gift", kind = "product", price = 149, name = "Подарок Двору", about = "Всем на сервере двойные токены на 30 минут. Твоё имя на большом экране." },
	-- подписка: появится, когда будет номер вида "EXP-…"
	{ key = "plus", kind = "sub", price = 149, name = "Плюс", about = "На четверть больше токенов, подарок дня вдвое и нет предела слов на твоём частном сервере." },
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
	{ kind = "skin", key = "war", name = "Корона недели", earn = "war", about = "Твоя ИИ выиграла неделю, и ты за неё дрался.", colors = { "#ffd23c", "#ffffff", "#9b2f2f" } },
	{ kind = "cheer", key = "own", name = "Конфетти" },
	{ kind = "cheer", key = "rockets", name = "Салют", need = "finishers" },
	{ kind = "cheer", key = "ducks", name = "Уточки", need = "finishers" },
	{ kind = "cheer", key = "errors", name = "Окна с ошибками", need = "finishers" },
	{ kind = "coat", key = "own", name = "Без плаща" },
	{ kind = "coat", key = "starter", name = "Плащ охранника", earn = "starter", about = "Из набора новичка." },
}

local function id(key: string): any
	local v = Ids[key]
	return if v and v ~= 0 and v ~= "" then v else nil
end

return { list = list, by = by, looks = looks, id = id }
