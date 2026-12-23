--!strict
-- Все слова, которые видит игрок. Не больше пяти слов в строке, без восклицаний там, где говорит морж: он вежлив.
-- {n} и другие имена в скобках подставляются из args.
local Text = {}

local lines: { [string]: { en: string, ru: string } } = {
	-- большая кнопка
	["btn.polite"] = { en = "Smile politely", ru = "Вежливо" },
	["btn.struggle"] = { en = "Break free", ru = "Вырваться" },
	["btn.cut"] = { en = "Cut the rope", ru = "Перерезать" },
	["btn.dive"] = { en = "Dive in", ru = "Нырнуть" },
	["btn.give"] = { en = "Offer tea", ru = "Угостить чаем" },
	["btn.tea"] = { en = "Take the cup", ru = "Взять чашку" },
	["btn.pepper"] = { en = "Pepper him", ru = "Поперчить" },
	["btn.pot"] = { en = "Take the pepper", ru = "Взять перечницу" },
	["btn.fetch"] = { en = "Fetch it for him", ru = "Взять для хозяина" },
	["btn.serve"] = { en = "Hand it over", ru = "Подать хозяину" },
	["btn.sit"] = { en = "Climb in", ru = "Сесть" },
	["btn.stand"] = { en = "Climb out", ru = "Вылезти" },
	["btn.row"] = { en = "Row", ru = "Грести" },
	["btn.wheel"] = { en = "Turn the wheel", ru = "Крутить" },
	["btn.put"] = { en = "Put it in", ru = "Положить" },
	["btn.bell"] = { en = "Ring the bell", ru = "Позвонить" },
	["btn.heart"] = { en = "Take the Heart", ru = "Взять Сердце" },
	["btn.pearl"] = { en = "Take the pearl", ru = "Взять жемчужину" },
	["btn.swing"] = { en = "Swing across", ru = "Перелететь" },
	["btn.take"] = { en = "Take", ru = "Взять" },
	["btn.help"] = { en = "Carry together", ru = "Нести вместе" },
	["btn.gong"] = { en = "Ring the gong", ru = "Ударить в гонг" },
	["btn.drop"] = { en = "Put down", ru = "Бросить" },
	["btn.ping"] = { en = "Look here", ru = "Смотри сюда" },
	["btn.again"] = { en = "Visit again", ru = "Ещё раз" },
	["btn.level"] = { en = "House level", ru = "Уровень дома" },

	-- стрелка и строка под ней
	["guide.spoon"] = { en = "Borrow the spoon", ru = "Возьми ложку" },
	["guide.put"] = { en = "Bring it to the tub", ru = "Неси в ванну" },
	["guide.tea"] = { en = "The tea is ready", ru = "Чай готов, возьми чашку" },
	["guide.give"] = { en = "Offer him the tea", ru = "Угости хозяина чаем" },
	["guide.near"] = { en = "Stay close, he will yawn", ru = "Жди рядом, сейчас зевнёт" },
	["guide.dive"] = { en = "Dive into his mouth", ru = "Ныряй ему в рот" },
	["guide.grab"] = { en = "Take what you can", ru = "Бери, что лежит" },
	["guide.heart"] = { en = "The Heart is ahead", ru = "Сердце впереди" },
	["guide.bell"] = { en = "Ring the bell", ru = "Звони в колокол" },
	["guide.waitBell"] = { en = "The bell opens soon", ru = "Колокол скоро откроется" },
	["guide.stairs"] = { en = "Up the stairs", ru = "Наверх по лестнице" },
	["guide.wheel"] = { en = "Turn the wheel", ru = "Крути колесо" },
	["guide.tub"] = { en = "Into the tub", ru = "В ванну" },
	["guide.wait"] = { en = "Wait for the others", ru = "Ждём остальных" },
	["guide.row"] = { en = "Row", ru = "Греби" },
	["guide.favour.salt"] = { en = "He asks for the salt", ru = "Он просит соль" },
	["guide.favour.key"] = { en = "He asks for the key", ru = "Он просит ключ" },
	["guide.favour.cloth"] = { en = "He asks for the cloth", ru = "Он просит тряпочку" },
	["guide.favour.pillow"] = { en = "He asks for the pillow", ru = "Он просит подушку" },
	["guide.serve"] = { en = "Bring it to him", ru = "Неси хозяину" },
	["guide.pot"] = { en = "Take the pepper pot", ru = "Возьми перечницу со стола" },
	["guide.pepper"] = { en = "Pepper him", ru = "Поперчи хозяина" },

	-- короткие подсказки
	["hint.hide"] = { en = "He doubts you. Hide", ru = "Не верит. Прячься за стену" },
	["hint.wheelLocked"] = { en = "Water holds the wheel", ru = "Колесо держит вода" },
	["hint.wheelFree"] = { en = "The wheel is free", ru = "Колесо свободно" },
	["hint.gate"] = { en = "The gate is open", ru = "Ворота открыты" },
	["hint.open"] = { en = "He opened a cupboard", ru = "Он открыл шкаф" },
	["hint.teaReady"] = { en = "The kettle is singing", ru = "Чайник поёт" },
	["hint.busy"] = { en = "He is busy now", ru = "Ему сейчас некогда" },
	["hint.seats"] = { en = "Two are inside already", ru = "Внутри уже двое" },
	["hint.handsFull"] = { en = "Your hands are full", ru = "Руки заняты" },
	["hint.heavy"] = { en = "Too heavy for one", ru = "Одному тяжело" },
	["hint.noHeart"] = { en = "First the Heart", ru = "Сначала Сердце" },
	["hint.belly"] = { en = "His belly glows. Pepper", ru = "Живот светится. Где перец" },
	["hint.lost"] = { en = "{item} has sunk", ru = "Утонуло: {item}" },
	["hint.heartBack"] = { en = "The Heart went back inside", ru = "Сердце вернулось внутрь" },
	["hint.jump"] = { en = "Jump over the wave", ru = "Прыгай через волну" },
	["hint.tap"] = { en = "Tap fast", ru = "Жми быстрее" },
	["hint.late"] = { en = "Next visit starts soon", ru = "Скоро следующий заход" },
	["hint.pardon"] = { en = "First time is forgiven", ru = "Первый раз прощается" },
	["hint.gong"] = { en = "{have} of {need}", ru = "{have} из {need}" },
	["hint.worth"] = { en = "{n} coins", ru = "Монет: {n}" },
	["hint.buttons"] = { en = "Buttons left: {n}", ru = "Пуговиц осталось: {n}" },
	["hint.noSave"] = { en = "Progress is not saved", ru = "Успехи не сохраняются" },

	-- знаки над головой
	["sign.tea"] = { en = "I have the tea", ru = "Чай у меня" },
	["sign.dive"] = { en = "I am diving", ru = "Ныряю" },
	["sign.heart"] = { en = "I have the Heart", ru = "Сердце у меня" },
	["sign.help"] = { en = "Help me", ru = "Помогите" },
	["sign.look"] = { en = "Look here", ru = "Сюда" },

	-- реплики моржа. У частых по два-три варианта: say.alarm.1, say.alarm.2… Сколько их, говорит Text.variants
	["say.door.1"] = { en = "Come in. Wipe your feet", ru = "Проходите. Ноги вытирайте" },
	["say.door.2"] = { en = "Guests. How delightful", ru = "Гости. Какая радость" },
	["say.again.1"] = { en = "Back so soon? Do enter", ru = "Уже соскучились? Проходите" },
	["say.again.2"] = { en = "I kept the kettle warm", ru = "А я вас ждал" },
	["say.alarm.1"] = { en = "What is that, dear?", ru = "Что это у вас?" },
	["say.alarm.2"] = { en = "Pardon, is that mine?", ru = "Простите, это не моё?" },
	["say.alarm.3"] = { en = "May I have a look?", ru = "Позвольте взглянуть поближе?" },
	["say.polite.1"] = { en = "Ah, just admiring. Carry on", ru = "А, любуетесь. Не мешаю" },
	["say.polite.2"] = { en = "Lovely thing, is it not?", ru = "Прелестная вещица, не правда ли?" },
	["say.polite.3"] = { en = "Such charming guests", ru = "Какие воспитанные гости" },
	["say.caught.1"] = { en = "That is mine, my dear", ru = "Это моё, дружок" },
	["say.caught.2"] = { en = "Thank you, allow me", ru = "Благодарю, дальше я сам" },
	["say.caught.3"] = { en = "Allow me to take that", ru = "Позвольте, я уберу" },
	["say.found.1"] = { en = "Who put this here?", ru = "Кто же это обронил?" },
	["say.found.2"] = { en = "Someone lost a thing", ru = "Кто-то потерял вещицу" },
	["say.shelf.1"] = { en = "There. Good as new", ru = "Вот так. Как было" },
	["say.shelf.2"] = { en = "Everything in its place", ru = "Каждой вещи своё место" },
	["say.search.1"] = { en = "I had it right here", ru = "Только что здесь лежало" },
	["say.search.2"] = { en = "Have you seen it, perhaps?", ru = "Вы случайно не видели?" },
	["say.tea"] = { en = "For me? How kind", ru = "Мне? Как любезно" },
	["say.yawn.1"] = { en = "Pardon me. So sleepy", ru = "Прошу прощения. Клонит в сон" },
	["say.yawn.2"] = { en = "Excuse my yawning", ru = "Простите, зеваю" },
	["say.hiccup.1"] = { en = "Hic. Do excuse me", ru = "Ик. Простите великодушно" },
	["say.hiccup.2"] = { en = "Hic. Something I ate", ru = "Ик. Съел что-то" },
	["say.inhale"] = { en = "A... a... a...", ru = "А... а... а..." },
	["say.sneeze"] = { en = "Achoo. Beg your pardon", ru = "Апчхи. Прошу извинить" },
	["say.gong"] = { en = "Thank you for the warning", ru = "Спасибо, что предупредили" },
	["say.rage"] = { en = "Now I must insist", ru = "Теперь вынужден настаивать" },
	["say.rage.heart"] = { en = "Something is missing inside me", ru = "Внутри чего-то не хватает" },
	["say.rage.buttons"] = { en = "There goes my last button", ru = "Вот и последняя пуговица" },
	["say.rage.gong"] = { en = "How honest of you", ru = "Как честно с вашей стороны" },
	["say.rage.time"] = { en = "I believe I noticed everything", ru = "Кажется, я всё заметил" },
	["say.insist"] = { en = "And now I must insist", ru = "А теперь вынужден настаивать" },
	["say.button"] = { en = "Oh dear, my button", ru = "Ах, моя пуговица" },
	["say.swallow.1"] = { en = "Do stay a while", ru = "Погостите ещё немного" },
	["say.swallow.2"] = { en = "Make yourself at home inside", ru = "Располагайтесь внутри, прошу вас" },
	["say.free.1"] = { en = "Careful with my rope", ru = "Осторожнее с моим канатом" },
	["say.free.2"] = { en = "That was a good rope", ru = "Хороший был канат" },
	["say.stun.1"] = { en = "Who moved that wall?", ru = "Кто переставил стену?" },
	["say.stun.2"] = { en = "Do forgive me, dear wall", ru = "Простите, уважаемая стена" },
	["say.miss.1"] = { en = "Oh dear, how clumsy", ru = "Ах, какой я неловкий" },
	["say.miss.2"] = { en = "You are remarkably quick", ru = "Вы удивительно проворны" },
	["say.miss.3"] = { en = "Please do hold still", ru = "Постойте минутку, прошу вас" },
	["say.grabmiss.1"] = { en = "Almost. Have a safe trip", ru = "Почти. Счастливого вам пути" },
	["say.grabmiss.2"] = { en = "How well you row", ru = "Как славно вы гребёте" },
	["say.win"] = { en = "Do write to me", ru = "Пишите мне, пожалуйста" },
	["say.lose"] = { en = "Visiting hours are over", ru = "Приёмные часы окончены" },
	-- просьбы хозяина
	["say.favour.salt.1"] = { en = "Would you pass the salt?", ru = "Не подадите соль?" },
	["say.favour.salt.2"] = { en = "The soup needs salt, please", ru = "Соли бы в уху, пожалуйста" },
	["say.favour.key.1"] = { en = "Could you bring the key?", ru = "Не принесёте ключ от часов?" },
	["say.favour.key.2"] = { en = "The clock has stopped. Key?", ru = "Часы встали. Будьте добры, ключ" },
	["say.favour.cloth.1"] = { en = "The lens is dusty. Cloth?", ru = "Линза пыльная. Не подадите тряпочку?" },
	["say.favour.cloth.2"] = { en = "Might I have the cloth?", ru = "Будьте любезны, тряпочку" },
	["say.favour.pillow.1"] = { en = "Would you bring my pillow?", ru = "Не принесёте мою подушку?" },
	["say.favour.pillow.2"] = { en = "I left my pillow somewhere", ru = "Подушку забыл. Не поможете?" },
	["say.thanks.1"] = { en = "You are too kind", ru = "Вы так любезны" },
	["say.thanks.2"] = { en = "My deepest thanks", ru = "Сердечно вас благодарю" },
	["say.thanks.3"] = { en = "What helpful guests I have", ru = "Какие у меня чудесные гости" },
	["say.sew"] = { en = "I shall sew this back", ru = "Пришью-ка пуговицу обратно" },
	["say.late"] = { en = "Never mind, I managed", ru = "Не беспокойтесь, я уже сам" },

	-- почему кончилась тихая часть
	["reason.heart"] = { en = "He feels lighter inside", ru = "Внутри чего-то не хватает" },
	["reason.buttons"] = { en = "The last button is gone", ru = "Отлетела последняя пуговица" },
	["reason.gong"] = { en = "Fair warning: loot +25%", ru = "Честный гонг: добыча +25%" },
	["reason.time"] = { en = "He has noticed everything", ru = "Он всё заметил" },

	-- итог
	["result.win"] = { en = "You got away", ru = "Вы уплыли" },
	["result.lose"] = { en = "Shown to the door", ru = "Вас вежливо проводили" },
	["result.sum"] = { en = "Loot: {n}", ru = "Добыча: {n}" },
	["result.coins"] = { en = "+{n} coins", ru = "Монеты: +{n}" },
	["result.aboard"] = { en = "Aboard: {n}", ru = "На борту: {n}" },
	["result.waiting"] = { en = "Again: {have} of {need}", ru = "Ещё раз: {have} из {need}" },
	["result.nextLevel"] = { en = "Next level is open", ru = "Открыт следующий уровень" },
	["star.escape"] = { en = "Escaped", ru = "Побег" },
	["star.heart"] = { en = "Heart aboard", ru = "Сердце на борту" },
	["star.items"] = { en = "{n} things taken", ru = "Вещей: {n}" },

	-- вещи
	["item.spoon"] = { en = "Silver spoon", ru = "Серебряная ложка" },
	["item.watch"] = { en = "Pocket watch", ru = "Карманные часы" },
	["item.sextant"] = { en = "Sextant", ru = "Секстант" },
	["item.whistle"] = { en = "Captain's whistle", ru = "Капитанский свисток" },
	["item.teatin"] = { en = "Tea tin", ru = "Банка чая" },
	["item.bottleship"] = { en = "Ship in a bottle", ru = "Корабль в бутылке" },
	["item.accordion"] = { en = "Accordion", ru = "Гармонь" },
	["item.helmet"] = { en = "Diving helmet", ru = "Водолазный шлем" },
	["item.harpoon"] = { en = "Harpoon", ru = "Гарпун" },
	["item.bell"] = { en = "Ship's bell", ru = "Корабельный колокол" },
	["item.figurehead"] = { en = "Figurehead", ru = "Носовая фигура" },
	["item.safe"] = { en = "Captain's safe", ru = "Капитанский сейф" },
	["item.compass"] = { en = "Compass", ru = "Компас" },
	["item.duck"] = { en = "Rubber duck", ru = "Резиновая утка" },
	["item.mug"] = { en = "Tin mug", ru = "Жестяная кружка" },
	["item.candle"] = { en = "Candle", ru = "Свеча" },
	["item.jam"] = { en = "Jar of jam", ru = "Банка варенья" },
	["item.herring"] = { en = "Dried herring", ru = "Вяленая селёдка" },
	["item.boot"] = { en = "Left boot", ru = "Левый сапог" },
	["item.lantern"] = { en = "Ship's lantern", ru = "Корабельный фонарь" },
	["item.portrait"] = { en = "Portrait of grandfather", ru = "Портрет дедушки" },
	["item.globe"] = { en = "Globe", ru = "Глобус" },
	["item.heart"] = { en = "Heart", ru = "Сердце" },
	["item.pearl"] = { en = "Pearl", ru = "Жемчужина" },
	["item.tea"] = { en = "Cup of tea", ru = "Чашка чая" },
	["item.pepper"] = { en = "Pepper pot", ru = "Перечница" },
	["item.salt"] = { en = "Salt cellar", ru = "Солонка" },
	["item.key"] = { en = "Clock key", ru = "Ключ от часов" },
	["item.cloth"] = { en = "Lens cloth", ru = "Тряпочка для линз" },
	["item.pillow"] = { en = "His pillow", ru = "Его подушка" },

	-- уровни дома
	["level.1"] = { en = "First visit", ru = "Первый визит" },
	["level.2"] = { en = "Quick glance", ru = "Быстрый взгляд" },
	["level.3"] = { en = "New spectacles", ru = "Новые очки" },
	["level.4"] = { en = "Old coat", ru = "Старая куртка" },
	["level.5"] = { en = "Bad mood", ru = "Не в духе" },
	["level.locked"] = { en = "Needs three stars", ru = "Нужны три звезды" },
	["level.team"] = { en = "Not open for everyone", ru = "Открыт не у всех" },

	-- полка
	["shelf.title"] = { en = "Trophy shelf", ru = "Полка трофеев" },
	["metal.1"] = { en = "Plain", ru = "Обычная" },
	["metal.2"] = { en = "Bronze", ru = "Бронза" },
	["metal.3"] = { en = "Silver", ru = "Серебро" },
	["metal.4"] = { en = "Gold", ru = "Золото" },
}

Text.languages = { "en", "ru" }

function Text.keys(): { string }
	local out = {}
	for key in lines do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

-- Сколько вариантов у строки: у say.alarm три, у say.tea один, у незнакомой ни одного.
function Text.variants(key: string): number
	local n = 0
	while lines[`{key}.{n + 1}`] do
		n += 1
	end
	return if n == 0 and lines[key] then 1 else n
end

-- Варианты можно спрашивать у любой строки: у одиночной номер отбрасывается, у строки с вариантами без номера берётся первый.
local function find(key: string): { en: string, ru: string }?
	return lines[key] or lines[`{key}.1`] or lines[string.gsub(key, "%.%d+$", "")]
end

-- lang — "ru", "en" или полный код вроде "ru-ru". Незнакомый язык — английский, незнакомый ключ — сам ключ.
function Text.get(lang: string?, key: string, args: { [string]: any }?): string
	local line = find(key)
	if line == nil then
		return key
	end
	local text = if lang ~= nil and string.sub(string.lower(lang), 1, 2) == "ru" then line.ru else line.en
	if args then
		text = (string.gsub(text, "{(%w+)}", function(name: string): string
			local v = args[name]
			return if v ~= nil then tostring(v) else ""
		end))
	end
	return text
end

return Text
