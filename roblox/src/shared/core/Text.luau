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
	["guide.wheel"] = { en = "Turn the wheel", ru = "Крути колесо" },
	["guide.tub"] = { en = "Into the tub", ru = "В ванну" },
	["guide.wait"] = { en = "Wait for the others", ru = "Ждём остальных" },
	["guide.row"] = { en = "Row", ru = "Греби" },

	-- короткие подсказки
	["hint.hide"] = { en = "He doubts you. Hide", ru = "Не верит. Прячься за стену" },
	["hint.wheelLocked"] = { en = "Water holds the wheel", ru = "Колесо держит вода" },
	["hint.wheelFree"] = { en = "The wheel is free", ru = "Колесо свободно" },
	["hint.gate"] = { en = "The gate is open", ru = "Ворота открыты" },
	["hint.open"] = { en = "He opened a cupboard", ru = "Он открыл шкаф" },
	["hint.teaReady"] = { en = "The kettle is singing", ru = "Чайник поёт" },
	["hint.busy"] = { en = "He is busy now", ru = "Ему сейчас некогда" },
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

	-- реплики моржа
	["say.door"] = { en = "Come in. Wipe your feet", ru = "Проходите. Ноги вытирайте" },
	["say.again"] = { en = "Back so soon? Do enter", ru = "Уже соскучились? Проходите" },
	["say.alarm"] = { en = "What is that, dear?", ru = "Что это у вас?" },
	["say.polite"] = { en = "Ah, just admiring. Carry on", ru = "А, любуетесь. Не мешаю" },
	["say.caught"] = { en = "That is mine, my dear", ru = "Это моё, дружок" },
	["say.found"] = { en = "Who put this here?", ru = "Кто же это обронил?" },
	["say.shelf"] = { en = "There. Good as new", ru = "Вот так. Как было" },
	["say.search"] = { en = "I had it right here", ru = "Только что здесь лежало" },
	["say.tea"] = { en = "For me? How kind", ru = "Мне? Как любезно" },
	["say.yawn"] = { en = "Pardon me. So sleepy", ru = "Прошу прощения. Клонит в сон" },
	["say.hiccup"] = { en = "Hic. Do excuse me", ru = "Ик. Простите великодушно" },
	["say.inhale"] = { en = "A... a... a...", ru = "А... а... а..." },
	["say.sneeze"] = { en = "Achoo. Beg your pardon", ru = "Апчхи. Прошу извинить" },
	["say.gong"] = { en = "Thank you for the warning", ru = "Спасибо, что предупредили" },
	["say.rage"] = { en = "Now I must insist", ru = "Теперь вынужден настаивать" },
	["say.swallow"] = { en = "Do stay a while", ru = "Погостите ещё немного" },
	["say.free"] = { en = "Careful with my rope", ru = "Осторожнее с моим канатом" },
	["say.stun"] = { en = "Who moved that wall?", ru = "Кто переставил стену?" },
	["say.win"] = { en = "Do write to me", ru = "Пишите мне, пожалуйста" },
	["say.lose"] = { en = "Visiting hours are over", ru = "Приёмные часы окончены" },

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
	["item.heart"] = { en = "Heart", ru = "Сердце" },
	["item.pearl"] = { en = "Pearl", ru = "Жемчужина" },
	["item.tea"] = { en = "Cup of tea", ru = "Чашка чая" },

	-- уровни дома
	["level.1"] = { en = "First visit", ru = "Первый визит" },
	["level.2"] = { en = "Quick glance", ru = "Быстрый взгляд" },
	["level.3"] = { en = "New spectacles", ru = "Новые очки" },
	["level.4"] = { en = "Old coat", ru = "Старая куртка" },
	["level.5"] = { en = "Bad mood", ru = "Не в духе" },
	["level.locked"] = { en = "Needs three stars", ru = "Нужны три звезды" },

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

-- lang — "ru", "en" или полный код вроде "ru-ru". Незнакомый язык — английский, незнакомый ключ — сам ключ.
function Text.get(lang: string?, key: string, args: { [string]: any }?): string
	local line = lines[key]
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
