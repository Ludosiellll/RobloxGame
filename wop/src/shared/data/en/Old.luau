--!strict
-- Русские строки игры по-английски. Чего здесь нет, ловит tests/Say.spec.luau.
local en: { [string]: string } = {
	-- бой
	["Мой промпт длиннее."] = "My prompt is longer.", ["Я обучался на этом."] = "I was trained on this.", ["Кто это сгенерировал?"] = "Who generated that?", ["Сейчас будет больно."] = "This will hurt.",
	["Отличный вопрос. Держи."] = "Great question. Here.", ["Я уверен на 100 %."] = "I am 100% sure.", ["лечение"] = "heal", ["щит"] = "shield", ["щит держит"] = "blocked", ["в точку"] = "bullseye", ["стихия сильнее"] = "element beats element",
	["быстрее"] = "faster", ["больше"] = "bigger", ["ракета"] = "rocket", ["армия"] = "army", ["бомба"] = "bomb", ["скорость"] = "speed", ["рост"] = "growth", ["подмога"] = "backup", ["удар"] = "strike", ["внезапный удар"] = "surprise hit",
	["галлюцинация: выросла шляпа"] = "hallucination: grew a hat", ["удар с разбега"] = "running punch", ["прыжок"] = "jump", ["Нечто"] = "Something", ["Боец"] = "Fighter",
	["вместо головы дорожный конус"] = "a traffic cone for a head", ["вместо головы тостер"] = "a toaster for a head", ["лишняя нога на спине"] = "an extra leg on the back", ["глаза смотрят в разные стороны"] = "eyes look different ways",
	["голова перевёрнута"] = "upside-down head", ["три глаза"] = "three eyes", ["половина бойца розовая"] = "half of it is pink", ["ноги разной длины"] = "legs of different length", ["крошечная голова"] = "tiny head", ["огромная голова"] = "huge head",
	["обычный"] = "normal", ["огонь"] = "fire", ["вода"] = "water", ["лёд"] = "ice", ["молния"] = "lightning", ["природа"] = "nature", ["металл"] = "metal", ["тьма"] = "dark", ["свет"] = "light", ["яд"] = "poison", ["ветер"] = "wind",
	-- ноутбуки
	["{ai} {v}, кубков: {c}"] = "{ai} {v}, cups: {c}", ["выбирает ИИ"] = "choosing an AI", ["Свободно"] = "Free desk", ["Здесь может сидеть твой друг."] = "A friend of yours could sit here.", ["новая папка (3)"] = "new folder (3)",
	["слов в контексте: {n}"] = "words of context: {n}", ["> жду промпт"] = "> waiting for a prompt", ["> оба пишут промпты"] = "> both are typing", ["раунд {n}"] = "round {n}", ["бой промптов"] = "prompt fight", ["Кто следующий?"] = "Who's next?",
	["Встань на красные ступеньки и нажми кнопку."] = "Stand on the red steps and press the button.", ["До двух побед. У обоих поровну слов."] = "First to two wins. Same number of words for both.",
	["Кем будет твоя ИИ?"] = "Who will your AI be?",
	["Кого создать?"] = "Create what?", ["слов: {n} из {m}"] = "words: {n} of {m}",
	-- выбор и мастерская
	["Плюс: "] = "Good: ", ["Минус: "] = "Bad: ", ["Попугай. Уверен во всём, даже когда выдумывает."] = "A parrot. Sure of everything, even when making it up.", ["бьёт на 4 % сильнее"] = "hits 4% harder", ["чаще галлюцинирует"] = "hallucinates more",
	["Кот с когтями. Очень вежливый, делает точно по промпту."] = "A cat with claws. Very polite, follows the prompt exactly.", ["ещё 2 слова в промпте"] = "2 more words in a prompt", ["в начале боя тратит время на вежливость"] = "wastes time on manners when a fight starts",
	["{n} токенов"] = "{n} tokens", ["Кубков: {n}"] = "Cups: {n}", ["Звук"] = "Sound", ["Без звука"] = "Muted", ["Назад"] = "Back", ["Например: "] = "For example: ", ["Создать"] = "Create",
	["Контекст переполнен, убери слов: {n}"] = "Context overflow, remove words: {n}", ["Слов в контексте: {n} из {m}"] = "Words in context: {n} of {m}",
	["Модель прокачана целиком. Новая версия начнёт прокачку заново, но токенов будет на 10 % больше всегда."] = "The model is maxed out. A new version resets upgrades but earns 10% more tokens forever.", ["Выпустить версию {n}"] = "Release version {n}", ["максимум"] = "maxed",
	["Соперник {n}: {nick}"] = "Rival {n}: {nick}", ["Его промпт: «{p}»"] = "Their prompt: “{p}”", ["Его ИИ {ai}, слов в промпте: {n}, первое «{p}»"] = "Their AI is {ai}, words in the prompt: {n}, the first is “{p}”",
	["Гулять"] = "Walk around", ["Альбом: {n}"] = "Album: {n}", ["Магазин"] = "Shop", ["Не искать"] = "Stop looking", ["Бой с людьми"] = "Fight people", ["Взять заказ"] = "Take an order", ["Задание сделано"] = "Daily done", ["Задание дня"] = "Daily task", ["Ты"] = "You",
	["злой кот"] = "angry cat", ["огненный дракон"] = "fire dragon", ["робот с лазером"] = "robot with laser", ["гигантская пицца"] = "giant pizza", ["ледяной рыцарь"] = "ice knight", ["чайник ниндзя"] = "teapot ninja",
	["Контекст"] = "Context", ["сколько слов влезает в промпт"] = "words that fit in a prompt", ["Параметры"] = "Parameters", ["сколько вещей на бойце и сколько в нём силы"] = "more gear and more power", ["Обучение"] = "Training", ["меньше галлюцинаций"] = "fewer hallucinations",
	["Видеокарты"] = "GPUs", ["сколько раз можно дописать промпт в бою"] = "prompt patches during a fight",
	["Допиши промпт прямо в бою"] = "Add to your prompt mid-fight", ["Дописать ({n})"] = "Add ({n})", ["Видеокарты заняты. Дальше боец сам."] = "GPUs are busy. Your fighter is on its own.", ["Видеокарты заняты"] = "GPUs are busy",
	-- итоги
	["Победа!"] = "You win!", ["В этот раз сильнее {nick}"] = "{nick} was stronger this time", ["Токенов: +{n}"] = "Tokens: +{n}", ["Дней подряд: {n}"] = "Days in a row: {n}", ["Его промпт: «{p}». Теперь можно написать ответ."] = "Their prompt was “{p}”. Now you can write an answer to it.",
	["Галлюцинации: {list}. Их убирает «Обучение»."] = "Hallucinations: {list}. Training removes them.", ["Переписать промпт"] = "Rewrite the prompt", ["К соперникам"] = "To the rivals", ["Следующий соперник"] = "Next rival",
	["Заказ сдан, оценка {n} из 5"] = "Order delivered, rated {n} of 5", ["Заказчик: «{t}»"] = "Client: “{t}”", ["Открыл. Закрыл. Оно моргает."] = "Opened it. Closed it. It blinks.", ["Токенов: +{n}. Багов убито {a}, в код пролезло {b}."] = "Tokens: +{n}. Bugs squashed: {a}, got into the code: {b}.",
	["К бойцам"] = "To the fighters", ["Ещё заказ"] = "Another order", ["Бой с {nick} за тобой"] = "You beat {nick}", ["Бой выиграл {nick}"] = "{nick} won the fight", ["Соперник ушёл."] = "Your rival left.", ["Счёт {a} : {b}. Токенов: +{n}"] = "Score {a} : {b}. Tokens: +{n}", ["кубков: {n}"] = "cups: {n}",
	["Ещё бой"] = "Fight again", ["К ноутбуку"] = "To my laptop",
	-- заказ
	["Бей жуков, пока они не добежали до ИИ."] = "Hit the bugs before they reach your AI.", ["Бей жуков мышкой или клавишей, на которой они сидят."] = "Hit the bugs with the mouse or with the key they are sitting on.", ["убито: {n}"] = "hit: {n}", ["Бросить"] = "Quit",
	["Пишу код. Баги бей тапком."] = "I write code. You slap the bugs.", ["> начинаю"] = "> starting", ["подряд: {n}"] = "in a row: {n}", ["баг в коде"] = "bug in the code", ["ОШИБКА в строке {n}"] = "ERROR in line {n}", ["Ладно, решил сам."] = "Fine, I decided myself.", ["ой"] = "oops", ["баг"] = "bug", ["фича"] = "feature",
	["сделать_красиво()"] = "make_it_pretty()", ["if (не работает) { перезапусти }"] = "if (broken) { restart }", ["const баги = 0 // проверено"] = "const bugs = 0 // checked", ["while (true) { кофе++ }"] = "while (true) { coffee++ }", ["спасибо_за_вопрос()"] = "great_question()",
	["return \"у меня работает\""] = "return \"works on my machine\"", ["delete прошлая_версия"] = "delete previous_version", ["цена = цена * 2"] = "price = price * 2", ["не_трогать() // сломается"] = "do_not_touch() // breaks", ["пароль = \"пароль1\""] = "password = \"password1\"",
	["сайт для пиццерии"] = "a site for a pizza place", ["Почему на сайте есть кнопка «Съесть»?"] = "Why does the site have an “Eat” button?", ["калькулятор"] = "a calculator", ["2 + 2 = «отличный вопрос». Беру."] = "2 + 2 = “great question”. I'll take it.",
	["приложение, чтобы вовремя ложиться спать"] = "an app to go to bed on time", ["Оно разбудило меня в три ночи. Работает."] = "It woke me up at 3 a.m. It works.", ["бот для чата класса"] = "a bot for the class chat", ["Он теперь староста."] = "It is class president now.",
	["сайт кота Бориса"] = "a site for Boris the cat", ["Борис доволен. Борис сидит на клавиатуре."] = "Boris is happy. Boris sits on the keyboard.", ["игра про огурец"] = "a game about a cucumber", ["Огурец победил. Как его пройти?"] = "The cucumber won. How do I beat it?",
	["расписание автобусов"] = "a bus timetable", ["Автобус теперь приходит, когда ему грустно."] = "The bus now comes when it feels sad.", ["магазин носков"] = "a sock shop", ["Продаёт только левые. Заказываю ещё."] = "It only sells left ones. Ordering more.",
	["Я случайно удалил базу данных. Сказать заказчику?"] = "I deleted the database by accident. Tell the client?", ["Сказать честно"] = "Be honest", ["Заказчик тоже её не помнил."] = "The client forgot about it too.", ["Назвать обновлением"] = "Call it an update", ["Заказчик прочитал новости."] = "The client read the news.",
	["Тесты не проходят. Удалить тесты?"] = "The tests fail. Delete the tests?", ["Удалить"] = "Delete", ["Теперь не проходит заказчик."] = "Now the client fails.", ["Починить код"] = "Fix the code", ["Тесты зелёные, ИИ гордится."] = "Tests are green, the AI is proud.",
	["Можно перепишу всё на другой язык?"] = "Can I rewrite it all in another language?", ["Не надо"] = "Please don't", ["Сэкономили неделю."] = "Saved a week.", ["Давай"] = "Go ahead", ["Теперь багов два вида."] = "Now there are two kinds of bugs.",
	["Поставить пароль «пароль»?"] = "Set the password to “password”?", ["Придумай сложнее"] = "Make it harder", ["Теперь его не знает никто. Надёжно."] = "Now nobody knows it. Secure.", ["Ставь"] = "Do it", ["Угадали с первого раза."] = "Guessed on the first try.",
	["Кнопка не нажимается. Сделать её больше?"] = "The button does not work. Make it bigger?", ["Проверь код"] = "Check the code", ["Кнопка была картинкой."] = "The button was a picture.", ["Сделай огромной"] = "Make it huge", ["Не нажимается, зато видно."] = "Still broken, but easy to see.",
	["Заказчик спит. Выложить без проверки?"] = "The client is asleep. Ship without checking?", ["Сначала проверь"] = "Check it first", ["Нашёлся баг размером с кота."] = "Found a bug the size of a cat.", ["Выкладывай"] = "Ship it", ["Заказчик проснулся."] = "The client woke up.",
	["Я закончил! Правда, другой проект. Сойдёт?"] = "Done! It's a different project though. OK?", ["Верни первый"] = "Bring back the first", ["Нашёлся в корзине."] = "Found it in the trash.", ["Сойдёт"] = "Good enough", ["Удивительно, но сошло."] = "Surprisingly, it was.",
	-- задания дня
	["Победи холодильник промптом не длиннее двух слов"] = "Beat the fridge with a prompt of two words or fewer", ["Слов должно быть одно или два"] = "Use one or two words", ["Победи дракона едой"] = "Beat the dragon with food", ["Нужен боец из еды"] = "Your fighter must be food",
	["Победи робота без огня, воды и других стихий"] = "Beat the robot without fire, water or any element", ["В промпте есть стихия"] = "There is an element in the prompt", ["Победи гигантского слизня кем-то маленьким"] = "Beat the giant slime with someone small", ["Нужен кто-то маленький"] = "Your fighter must be small",
	["Победи змея предметом с кухни"] = "Beat the snake with a kitchen thing", ["Нужен предмет с кухни"] = "Your fighter must come from a kitchen", ["Победи торнадо промптом ровно из трёх слов"] = "Beat the tornado with exactly three words", ["Нужно ровно три слова"] = "Use exactly three words",
	["Победи рыцаря тем, что не умеет летать и не держит оружие"] = "Beat the knight with something that can't fly and has no weapon", ["Без крыльев и оружия"] = "No wings and no weapons",
	-- промпты соперников
	["гигантский холодильник в броне"] = "giant armored fridge", ["железный робот"] = "iron robot", ["гигантский слизень"] = "giant slime", ["ядовитый змей"] = "poison snake", ["торнадо с молниями"] = "lightning tornado", ["рыцарь с короной"] = "knight with crown",
	["злая гигантская утка"] = "angry giant duck", ["голодный холодильник"] = "hungry fridge", ["рыцарь с мечом"] = "knight with sword", ["тостер стреляет горящим хлебом"] = "toaster shooting burning bread", ["ядовитый слизень король"] = "poison slime king", ["железный кактус в шляпе"] = "iron cactus with hat",
	["торнадо из летающих коров"] = "tornado of flying cows", ["огромный кракен пират"] = "huge kraken pirate", ["огненный дракон в короне с мечом"] = "fire dragon with crown and sword",
	["злой гигантский хомяк"] = "angry giant hamster", ["ледяной рыцарь с мечом"] = "ice knight with sword", ["огненная пицца"] = "fire pizza", ["робот кот"] = "robot cat", ["дракон с пушкой"] = "dragon with cannon", ["торнадо из уток"] = "tornado of ducks", ["единорог ниндзя"] = "unicorn ninja", ["танк с крыльями"] = "tank with wings",
	["ядовитый гриб король"] = "poison mushroom king", ["золотая акула"] = "golden shark", ["бабушка на танке"] = "grandma on tank", ["скелет пират"] = "skeleton pirate", ["молния и туча"] = "lightning cloud", ["кракен в короне"] = "kraken with crown", ["железный медведь"] = "iron bear", ["призрачный поезд"] = "ghost train", ["кот"] = "cat", ["сонный кот"] = "sleepy cat",
	-- бой с людьми
	["Сдать"] = "Submit", ["Сдаться"] = "Give up", ["Промпт сдан. {nick} ещё пишет."] = "Prompt submitted. {nick} is still typing.", ["Раунд {n}. В прошлый раз он написал: «{p}»"] = "Round {n}. Last time they wrote “{p}”", ["Раунд {n}. Чужой промпт увидишь после боя."] = "Round {n}. You will see their prompt after the fight.",
	["Кто выйдет на клавиатуру?"] = "Who steps onto the keyboard?", ["Кто победит? Угадаешь: +{n} токенов"] = "Who will win? A right guess gives +{n} tokens", ["Угадал: +{n} токенов"] = "Right guess: +{n} tokens", ["Ищу соперника"] = "Looking for a rival",
	-- альбом и магазин
	["Альбом бойцов"] = "Fighter album", ["Нажми на бойца, чтобы собрать его заново."] = "Press a fighter to build it again.", ["Пока пусто."] = "Empty so far.", ["побед {w} из {n}"] = "won {w} of {n}", ["Скоро"] = "Soon", ["Купить"] = "Buy", ["Есть"] = "Owned", ["Выбрано"] = "In use", ["Выбрать"] = "Use", ["Закрыто"] = "Locked",
	["Силу в бою с людьми купить нельзя: там у всех поровну слов и уровней."] = "You can't buy power against people: everyone gets the same words and levels.",
	["Плюс"] = "Plus", ["Заказы платят вдвое больше, в альбоме 40 мест вместо 20."] = "Orders pay double, 40 album slots instead of 20.", ["Ультра"] = "Ultra", ["Всё из Плюса, облики ИИ и свой сервер, где у друзей нет предела слов."] = "Everything in Plus, AI skins, and no word limit for everyone on your private server.",
	["Облики ИИ"] = "AI skins", ["Четыре раскраски: золото, ночь, конфета, хром."] = "Four looks: gold, night, candy, chrome.", ["Клавиатуры"] = "Keyboards", ["Четыре набора клавиш для твоего ноутбука."] = "Four sets of keys for your laptop.", ["Победы"] = "Victories", ["Салют, дождь из уточек и окна с ошибками после победы."] = "Fireworks, a rain of ducks or a wave of errors when you win.",
	["500 токенов"] = "500 tokens", ["На один-два уровня прокачки."] = "Enough for one or two upgrades.", ["1800 токенов"] = "1800 tokens", ["На целую линию прокачки."] = "Enough for a whole upgrade line.", ["6000 токенов"] = "6000 tokens", ["На новую версию ИИ целиком."] = "Enough for a whole new AI version.",
	["Свой"] = "Own", ["Золото"] = "Gold", ["Ночь"] = "Night", ["Конфета"] = "Candy", ["Хром"] = "Chrome", ["Обычная"] = "Classic", ["Тёмная"] = "Dark", ["Ягодная"] = "Berry", ["Лесная"] = "Forest", ["Морская"] = "Sea", ["Конфетти"] = "Confetti", ["Салют"] = "Fireworks", ["Уточки"] = "Ducks", ["Ошибки"] = "Errors",
	-- что говорит ИИ
	["Ещё промпт?"] = "Another prompt?", ["Я стал умнее. Проверь."] = "I got smarter. Try me.", ["Напиши, кого создать."] = "Tell me what to create.", ["Напиши любого бойца. Я всё умею."] = "Type any fighter. I can do anything.", ["Отличный выбор. Кого создаём?"] = "Great choice. What do we create?", ["Собираю бойца…"] = "Building a fighter…",
	["Новое задание будет завтра."] = "A new task comes tomorrow.", ["Помню больше слов."] = "I remember more words.", ["Теперь вещей на бойце больше."] = "Fighters get more gear now.", ["Обещаю меньше выдумывать."] = "I promise to make up less.", ["Думаю прямо во время боя."] = "I can think during a fight.",
	["Вышла версия {n}. Токенов теперь всегда больше."] = "Version {n} is out. You earn more tokens from now on.", ["Сесть за ноутбук"] = "Sit at my laptop",
	["Промпт пустой: напиши, кого создать."] = "The prompt is empty: type what to create.", ["Roblox не пропустил этот промпт. Напиши иначе."] = "Roblox did not allow this prompt. Try other words.",
}
for _, el in { "обычный", "огонь", "вода", "лёд", "молния", "природа", "металл", "тьма", "свет", "яд", "ветер" } do
	en["стихия: " .. el] = "element: " .. en[el]
end

return en
