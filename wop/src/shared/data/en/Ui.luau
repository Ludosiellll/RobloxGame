--!strict
-- По-английски: экран, база, страницы. Числа — через «n: 5», чтобы не склонять.
local en: { [string]: string } = {
	-- общее
	["Готово"] = "Done", ["Открыть"] = "Open", ["Забрать"] = "Claim", ["Принять"] = "Accept", ["Пусто"] = "Empty", ["пусто"] = "empty", ["урок"] = "lesson",
	[" млрд"] = "B", [" млн"] = "M", [" тыс."] = "K", ["{h} ч {m} мин"] = "{h}h {m}m", ["{d} дн. {h} ч"] = "{d}d {h}h",

	-- база
	["Поколение {n}"] = "Generation {n}", ["поколение {n}"] = "generation {n}", ["выбери урок"] = "pick a lesson", ["ИИ доучилась"] = "Training done", ["почти"] = "almost", ["начать"] = "start",
	["Босс Двора"] = "Yard boss", ["Турнир"] = "Tournament", ["Торговец"] = "Night dealer",
	["Твой боец в клетке у {n}"] = "{n} caged your fighter", ["Отбить"] = "Win it back",
	["лестница, ступень {n}"] = "ladder, step {n}", ["Написать промпт"] = "Write a prompt", ["Ищу…"] = "Searching…", ["нажми, чтобы не ждать"] = "tap to cancel", ["Ищу, {n} с"] = "Searching, {n}s",
	["В бой"] = "Fight", ["против людей"] = "vs players",
	["{n} зовёт на бой"] = "{n} wants to fight", ["ждёт {n} с"] = "{n}s left",

	-- предметы
	["Поставить компьютер"] = "Add a computer", ["Поставить питание"] = "Add power", ["Поставить охлаждение"] = "Add cooling", ["Украсить"] = "Decorate", ["Улучшить"] = "Upgrade",
	["Забрать токены"] = "Collect tokens", ["Сдёрни ткань"] = "Pull off the cloth", ["Вызвать: {n}"] = "Challenge {n}", ["Бой с человеком"] = "Fight a player",
	["Подними рубильник"] = "Flip the breaker", ["Прогони крысу"] = "Chase the rat away", ["Хлопни баг"] = "Squash the bug", ["Сбей пыль"] = "Dust it off",

	-- обучение
	["Вставь ИИ в компьютер"] = "Plug an AI into the computer", ["Напиши, кого создать"] = "Type who to create", ["Открой коробку"] = "Open the box",
	["Поставь первый компьютер"] = "Place your first computer", ["пустое место у стены"] = "empty spot by the wall", ["Выбери урок"] = "Pick a lesson", ["Начни обучение"] = "Start training", ["у компьютера на верстаке"] = "at the desk computer",
	["Сходи на площадку"] = "Go to the arena", ["ИИ доучится и без тебя"] = "your AI keeps training", ["Выиграй ещё один бой"] = "Win one more fight", ["Сразись с человеком"] = "Fight a real player", ["награда {n}"] = "reward {n}",
	["Проверь «{w}» в бою"] = "Try “{w}” in a fight", ["ИИ выучила его за ночь"] = "learned overnight", ["Учи поколение {n}"] = "Train generation {n}", ["ИИ просит слово на ночь"] = "Your AI wants a word for the night",
	["Накопи на: {name}"] = "Save up for: {name}", ["{a} из {b}"] = "{a} of {b}", ["Поставь: {name}"] = "Place: {name}", ["Победи соперника {n}"] = "Beat rival {n}",

	-- награды и письма
	["из копилки"] = "from the vault", ["за помощь"] = "for helping out", ["подарок дня"] = "daily gift", ["код принят"] = "code accepted",
	["Этаж {n} готов"] = "Floor {n} is ready", ["{n} дарит всем двойные токены"] = "{n} gives everyone double tokens", ["Пока тебя не было, база накопила {n}"] = "Your base saved up {n} while you were away",
	["ИИ доучилась до поколения {n}"] = "Your AI reached generation {n}", ["Новая модель. Токенов теперь на {n} % больше"] = "New model. You now earn {n}% more tokens", ["Спасибо! {name} уже у тебя"] = "Thanks! You've got {name}",
	["Слово «{w}»: звёзд {n} из 5"] = "Word “{w}”: {n} of 5 stars", ["Фраза «{w}» теперь у тебя"] = "You've got the phrase “{w}”",

	-- пять ИИ
	["Выигранный удар на 4 % сильнее"] = "Winning hits are 4% stronger", ["Сбои случаются чаще"] = "Glitches happen more often",
	["Раз за матч можно заменить слово после сдачи"] = "Swap one word after sending, once per match", ["Джейлбрейк удаётся на 5 % реже"] = "Jailbreaks work 5% less often",
	["Обучение на 15 % дешевле, с третьей стычки шкала растёт быстрее"] = "Training is 15% cheaper, meter fills faster from clash 3", ["В первой стычке думает и копит шкалу медленнее"] = "Thinks through clash 1, meter fills slower",
	["Двойник смягчает первый проигрыш"] = "A twin softens the first hit you lose", ["Здоровья на 4 меньше"] = "4 less health",
	["Хорошие сбои чаще плохих"] = "Good glitches come up more often than bad", ["Сбоев больше у обоих"] = "More glitches for both sides",

	-- промпт
	["допиши слово"] = "add a word", ["кто выйдет на ринг?"] = "who enters the ring?", ["Напиши что угодно!"] = "Write anything!", ["убери слов: {n}"] = "words to remove: {n}", ["Оживить"] = "Bring to life",
	["запись"] = "recording", ["тренировка"] = "practice", ["ступень {n}"] = "step {n}", ["в прошлый раз"] = "last time", ["Напиши ответ"] = "Write your answer", ["Кого создаём?"] = "Who do we create?", ["Можно заменить одно слово"] = "You can swap one word",
	["Оживляем…"] = "Bringing to life…", ["{n} ещё пишет"] = "{n} is still typing", ["Оставить"] = "Keep", ["Вместо «{w}»"] = "Instead of “{w}”", ["Заменить"] = "Swap", ["Вставить"] = "Plug in",
	["кто"] = "who", ["какой"] = "what kind", ["из чего"] = "made of", ["с чем"] = "with what",
	["держит удар"] = "takes hits better", ["чинит бойца"] = "heals your fighter", ["чаще бьёт"] = "hits more often", ["крупнее и сильнее"] = "bigger and stronger", ["бьёт сразу"] = "strikes at once", ["зовёт подмогу"] = "calls for backup",

	-- железо и этажи
	["Железо"] = "Hardware", ["Компьютер на это место"] = "Computer for this spot", ["Питание для базы"] = "Power for the base", ["Охлаждение для базы"] = "Cooling for the base", ["Украшение"] = "Decoration",
	["Сейчас: {name}"] = "Now: {name}", ["Продать за {n}"] = "Sell for {n}", ["+{n} вычислений"] = "+{n} compute", ["{n} Вт"] = "{n} W", [", не хватит света"] = ", not enough power", ["жар {n}"] = "heat {n}", [", будет жарко"] = ", too hot",
	["+{n} Вт"] = "+{n} W", ["уносит жара {n}"] = "removes {n} heat", ["слава +{n}"] = "fame +{n}", ["Нужен этаж {n}"] = "Needs floor {n}", ["Бесплатно"] = "Free", ["не хватает {n}"] = "{n} short",
	["Новый этаж"] = "New floor", ["Этаж {n}"] = "Floor {n}", ["Все этажи построены. Выше только облака."] = "Every floor is built. Only clouds above.", ["Мест под компьютеры: +{n}"] = "Computer spots: +{n}", ["Железо до ступени {n} из 12"] = "Hardware up to tier {n} of 12",
	["Ещё одно место под питание и охлаждение"] = "One more spot for power and cooling", ["Украшений можно больше на {n}"] = "Decoration spots: +{n}", ["Построить за {n}"] = "Build for {n}", ["база сама накопит за {t}"] = "your base will save this up in {t}",

	-- учёба
	["Поколение {n}: чему научить?"] = "Generation {n}: what to teach?", ["Слово «{w}»"] = "Word “{w}”", ["Сразу +{n} к мастерству слова"] = "+{n} word mastery right away", ["редкий урок"] = "rare lesson", ["необычный урок"] = "uncommon lesson", ["Научить"] = "Teach",
	["ИИ выучила: {name}"] = "Your AI learned: {name}", ["Чему уже научилась"] = "Learned so far", ["умений: {n}"] = "skills: {n}", ["Учит поколение {n}"] = "Training generation {n}",
	["Учится и без тебя. Поставишь железо сильнее — закончит раньше."] = "It trains without you too. Stronger hardware finishes sooner.", ["Доучить сейчас"] = "Finish now", ["минус {t}"] = "skip {t}",
	["Вся лестница пройдена"] = "You cleared the whole ladder", ["Собрать новую модель"] = "Build a new model",
	["Собери новую модель: поколение, уроки и лестница начнутся заново. База, облики и слова останутся, а токенов навсегда будет на 10 % больше."] = "Build a new model: generation, lessons and ladder start over. Your base, looks and words stay, and you earn 10% more tokens forever.",
	["столько займёт учёба при {n} вычислений"] = "training time with {n} compute", ["Часть железа стоит без света"] = "Some hardware has no power", ["Жарко: вычислений меньше на {n} %"] = "Too hot: {n}% less compute", ["Учить"] = "Train",
	["Ночная учёба"] = "Night school", ["Доучилась"] = "Finished", ["Учится до утра"] = "Studying until morning", ["Пора смотреть"] = "Time to look", ["Сдёрнуть ткань"] = "Pull off the cloth",
	["Кто под тканью, увидишь утром. Он выйдет в бой бесплатно и добавит слову звезду."] = "See who's under the cloth in the morning. The first fight is free and the word gains a star.",
	["ИИ попросит слово с поколения {n}"] = "Opens at generation {n}", ["Какое слово выучить за ночь?"] = "Which word to learn tonight?", ["Восемь часов ИИ сидит над одним словом. Уходить из игры можно."] = "Your AI studies one word for eight hours. You can leave the game.",
	["Второй боец оплачен: выбери ему слово"] = "Second fighter is paid for: pick a word", ["Второй боец на эту ночь: \u{E002}{n}"] = "Second fighter tonight: \u{E002}{n}", ["ИИ села за слово «{w}»"] = "Your AI is studying “{w}”",

	-- альбом, клетка, облики
	["Альбом"] = "Album", ["Альбом: {a} из {b}"] = "Album: {a} of {b}", ["Пусто. Первый боец появится после первого боя."] = "Empty. Your first fighter shows up after your first fight.", ["Снять с охраны"] = "Off guard duty", ["Поставить охранять базу"] = "Put on guard duty", ["боёв {n}, побед {w}"] = "fights {n}, wins {w}",
	["Клетка"] = "Cage", ["Клетка занята. Кого оставить?"] = "The cage is full. Who stays?", ["Оставить бойца {n}"] = "Keep {n}'s fighter", ["Отпустить"] = "Let go", ["Боец игрока {n} работает на тебя"] = "{n}'s fighter works for you", ["+30 % токенов в копилку"] = "+30% tokens to the vault", ["сбежит через {t}"] = "escapes in {t}",
	["Победи живого игрока, и его боец посидит здесь 12 часов. Пока сидит, база приносит на 30 % больше."] = "Beat a real player and their fighter sits here for 12 hours. Meanwhile your base earns 30% more.",
	["Клетка откроется на поколении {n}"] = "The cage opens at generation {n}", ["А твой сидит у {n}"] = "And yours is held by {n}", ["Бой против того, кто его победил. Награда двойная."] = "Fight whoever beat it. Double reward.",
	["Облики"] = "Looks", ["Корпус ИИ"] = "AI case", ["Победа"] = "Victory", ["База"] = "Base", ["Имя"] = "Name", ["Охранник"] = "Guard", ["Любимый приказ"] = "Favourite order", ["Бей"] = "Hit", ["Закройся"] = "Guard", ["Обойди"] = "Dodge",

	-- лестница, задания, неделя
	["Лестница"] = "Ladder", ["Глава {n}. {name}"] = "Chapter {n}. {name}", ["глава {a} из {b}"] = "chapter {a} of {b}", ["Эта глава откроется, когда победишь босса предыдущей."] = "Beat the previous chapter's boss to open this one.", ["Вернуться к своей ступени"] = "Back to my step", ["Босс: {name}"] = "Boss: {name}",
	["Решено. Новое задание в полночь по Гринвичу"] = "Solved. New puzzle at midnight UTC", ["Награда {n}, если уложишься в условие"] = "Reward {n} if you follow the rule",
	["Неделя"] = "Week", ["Неделя войны"] = "Week of war", ["Бой с человеком приносит очки твоей ИИ. До конца недели {t}. Победившей достанется корона."] = "Fights with players score points for your AI. {t} left this week. The winner gets a crown.",
	["На этой неделе ещё никто не дрался с людьми. Будешь первым?"] = "Nobody has fought players this week yet. Be the first?", ["Твои очки"] = "Your points",

	-- меню, лавка, торговец
	["Меню"] = "Menu", ["бойцов: {n}"] = "fighters: {n}", ["решено"] = "solved", ["ты на {n} месте"] = "you are #{n}", ["твои очки: {n}"] = "your points: {n}", ["можно забрать"] = "ready to claim", ["с поколения {n}"] = "from generation {n}", ["ИИ, база, победа"] = "AI, base, victory",
	["Лавка"] = "Shop", ["товаров: {n}"] = "items: {n}", ["пока закрыта"] = "closed for now", ["Лавка пока закрыта"] = "The shop is closed for now", ["каждый месяц"] = "monthly", ["навсегда"] = "forever", ["Написать слово"] = "Type the word", ["Твоё"] = "Yours",
	["Код"] = "Code", ["код"] = "code", ["ввести код"] = "enter a code", ["Ввести код"] = "Enter a code", ["Ввести"] = "Enter", ["Коды мы пишем в описании игры."] = "We post codes in the game description.", ["Уже введены: {list}"] = "Already used: {list}",
	["Позвать друга"] = "Invite a friend", ["играть вместе"] = "play together", ["Позови друга: придумает слова смешнее твоих?"] = "Bring a friend: can they type funnier words than you?", ["Roblox не даёт звать друзей с этого аккаунта"] = "Roblox doesn't let this account invite friends",
	["Настройки"] = "Settings", ["звук, ИИ"] = "sound, AI", ["Тряска камеры"] = "Camera shake", ["Твоя ИИ: {name}"] = "Your AI: {name}", ["Сменить можно раз в неделю. База, токены и альбом останутся."] = "You can switch once a week. Your base, tokens and album stay.",
	["Подарок дня"] = "Daily gift", ["день {n}"] = "day {n}", ["Приходи каждый день: подарок растёт. На седьмой день сверху три теневые монеты."] = "Come back every day: the gift grows. Day seven adds three shadow coins.", ["следующий через {t}"] = "next in {t}",
	["Ночной торговец"] = "Night dealer", ["теней: {n}"] = "shadows: {n}", ["уйдёт через {t}"] = "leaves in {t}", ["Прилавок пуст. Он приходит ночью и каждый раз прячется в новом месте."] = "Nobody here. He comes at night and hides somewhere new every time.",
	["Торговец говорит только с теми, у кого поколение {n}"] = "The dealer only talks to generation {n} and up", ["шанс {n} %"] = "{n}% chance", ["у тебя {n}"] = "you have {n}", ["Бабушка просит"] = "Granny wants", ["и отдаст за это"] = "and gives you", ["Уже отдала"] = "Already traded", ["Отдать бойца"] = "Hand over a fighter",
	["в запасе {n}"] = "in stock: {n}", ["Слово боссу"] = "Word for the boss", ["Встать снова"] = "Get back up", ["Дождь из слова «{w}» от {n}"] = "{n} makes it rain “{w}”", ["Босс теперь носит слово «{w}» от {n}"] = "The boss now wears “{w}” from {n}",

	-- крупный вид: выбор ИИ, база, друзья, сезон
	["Бьёт сильнее всех"] = "Hits the hardest", ["Каждый её удар чуть сильнее"] = "Every hit lands a bit harder", ["Бойцы чаще чудят посреди боя"] = "Its fighters act up more often",
	["Даст передумать одно слово"] = "Lets you swap a word", ["Раз за бой можно заменить слово, когда промпт уже отправлен"] = "Once per fight, change a word after you hit send", ["Уговорить чужого бойца сложнее"] = "Talking rival fighters over is harder",
	["Учится быстрее всех"] = "Learns the fastest", ["Новые поколения раньше, а к концу боя она разгоняется"] = "New generations come sooner, and it speeds up late in a fight", ["В начале боя долго думает"] = "Slow to think when a fight starts",
	["Двойник прикроет один раз"] = "A twin covers you once", ["Первый пропущенный удар ослабит двойник"] = "A twin softens the first hit you take", ["Здоровья у бойцов чуть меньше"] = "Its fighters have a bit less health",
	["Любит, когда всё не по плану"] = "Loves when plans go wrong", ["Странности в бою чаще помогают тебе"] = "Weird moments help you more often", ["Странностей больше у обоих"] = "Both sides get more of them",
	["Выбрать"] = "Pick", ["Все пять"] = "All five", ["Мало света"] = "Low power", ["Жарко"] = "Too hot", ["учится"] = "training", ["С другом"] = "Friends", ["{n} держит твоего бойца"] = "{n} has your fighter",
	["Учи ИИ дальше"] = "Train your AI", ["Победи: {name}"] = "Beat {name}", ["Не сейчас"] = "Not now", ["уже куплено"] = "already paid",
	["Бой с другом"] = "Fight a friend", ["Вызвать"] = "Challenge", ["Позвали"] = "Sent", ["Занят"] = "Busy",
	["Друзей здесь пока нет. Позови: друг попадёт сразу в бой с тобой."] = "No friends here yet. Invite one and they jump right into a fight with you.", ["Здесь пока никого. Позови друга: он попадёт сразу в бой с тобой."] = "Nobody here yet. Invite a friend and they jump right into a fight with you.",
	["Сезон"] = "Season", ["Новый сезон скоро начнётся"] = "A new season starts soon", ["Все награды сезона твои"] = "You've got every season reward", ["Следующая награда"] = "Next reward", ["{d} дн."] = "{d}d", ["Вторая дорожка"] = "Second track",
	["Полоса растёт за бои. До конца сезона {t}"] = "Fight to fill the bar. Season ends in {t}", ["Сегодня хватит, продолжим завтра. Осталось {t}"] = "That's all for today. Season ends in {t}",
	["Титул «{t}»"] = "Title “{t}”", ["Корпус «{t}»"] = "AI case “{t}”", ["Фраза «{w}»"] = "Phrase “{w}”", ["Теневые монеты"] = "Shadow coins", ["Токены"] = "Tokens", ["Титул"] = "Title",
	["Заработай на компьютер"] = "Earn a computer", ["токены дают за бой"] = "fights pay tokens", ["Кубок"] = "Cup", ["Субботний кубок в {t}"] = "Saturday Cup at {t}", ["Субботний кубок: {d}, {t}"] = "Saturday Cup: {d} {t}", ["Субботний кубок идёт сейчас"] = "The Saturday Cup is on", ["Друг рядом: токенов больше на {n} %"] = "Friend nearby: {n}% more tokens",
	["вс"] = "Sun", ["пн"] = "Mon", ["вт"] = "Tue", ["ср"] = "Wed", ["чт"] = "Thu", ["пт"] = "Fri", ["сб"] = "Sat",
	["Побей свой рекорд"] = "Beat your record", ["Новый рекорд: {n} подряд"] = "New record: {n} in a row", ["Условия: {list}"] = "Rounds: {list}", ["До привала"] = "To the next camp", ["Мой рекорд: {n}"] = "My record: {n}",
	["Доска сезона пуста. Стань первым!"] = "The season board is empty. Be the first!", ["Пройди всю лестницу, и она станет бесконечной."] = "Clear the whole ladder and it turns endless.",
	["ступень сезона"] = "season step", ["Ступень сезона: награда уже у тебя"] = "Season step: the reward is yours",

	-- крупный вид: страницы
	["Подарок"] = "Gift", ["Война ИИ"] = "AI war", ["твоя"] = "yours", ["Побеждай людей: первой ИИ достанется корона. Осталось {t}"] = "Beat real players: the top AI wins a crown. {t} left", ["К моей ступени"] = "Back to my step", ["Без конца"] = "Endless", ["лестница"] = "ladder",
	["Сила"] = "Power", ["Свет"] = "Supply", ["Холод"] = "Cooling", ["Не хватит света"] = "Not enough power", ["Станет жарко"] = "Will run hot",
	["Больше мест для компьютеров"] = "More spots for computers", ["Железо мощнее прежнего"] = "Stronger hardware", ["Место под питание и холод"] = "A spot for power and cooling", ["Ещё один этаж"] = "One more floor",
	["В охрану базы"] = "Guard the base", ["побед {w} из {n}"] = "won {w} of {n}", ["Оставить: {n}"] = "Keep {n}'s", ["Копилка полнится быстрее"] = "Your vault fills faster", ["Отбить можно только последнего"] = "You can win back only the latest one",
	["Победи живого игрока, и его боец посидит здесь 12 часов. Копилка будет полниться быстрее."] = "Beat a real player and their fighter sits here for 12 hours. Your vault fills faster.",
	["Решено. Завтра будет новое"] = "Solved. New one tomorrow", ["Награда {n}"] = "Reward {n}", ["Срабатывает часто"] = "Works often", ["Через раз"] = "Every other time", ["Редко, но метко"] = "Rarely, but hard",
	["Приходи каждый день: подарок растёт. На седьмой день будут теневые монеты."] = "Come back every day: the gift grows. Day seven adds shadow coins.", ["Следующий через {t}"] = "Next in {t}",
	["ИИ сядет над ним до утра. Уходить из игры можно."] = "Your AI studies it until morning. You can leave the game.", ["Сменить ИИ можно раз в неделю"] = "You can switch AI once a week", ["Написать"] = "Type it", ["Вся лавка"] = "All items",
	["обычный"] = "common", ["необычный"] = "uncommon", ["редкий"] = "rare", ["Это слово сразу станет сильнее"] = "This word gets stronger right away", ["Чему научить ИИ?"] = "What to teach your AI?", ["Что умеет ИИ"] = "AI skills",
	["Уроки с умениями попадутся на следующих поколениях."] = "Skill lessons show up in later generations.", ["ИИ учится"] = "Your AI is training", ["Доучится, и выберешь одно из трёх"] = "When it's done, you pick one of these", ["Учится и без тебя"] = "It trains without you too", ["Доучить быстрее"] = "Speed up",
	["Поколение {n} будет готово через"] = "Generation {n} will be ready in", ["Жарко: учится медленнее"] = "Too hot: it learns slower",

	-- турнир
	["Условие"] = "The rule", ["кубков"] = "cups", ["теневых монет"] = "shadow coins", ["теневые монеты"] = "shadow coins", ["теневая монета"] = "shadow coin", ["Участвовать"] = "Join", ["Передумал"] = "Leave",
	["Ты записан"] = "You're in", ["Ты записан. Скоро начнём."] = "You're in. Starting soon.", ["Чем дальше пройдёшь, тем больше кубков."] = "The further you get, the more cups you win.",
	["Живой здесь только ты. Соперники: записи и боты, приз меньше."] = "You're the only live player: rivals are recordings and bots, so the prize is smaller.",
	["ты"] = "you", ["бот"] = "bot", ["Финал"] = "Final", ["Турнир выиграл"] = "The winner is", ["Ты выиграл турнир!"] = "You won the tournament!",
	["Это запись боя, а не живой игрок. Приз остался во Дворе."] = "It's a recording, not a live player. The prize stays in the Yard.", ["Это бот. Приз остался во Дворе."] = "It's a bot. The prize stays in the Yard.",
	["Ты дошёл до финала: +{n} к кубкам"] = "You reached the final: +{n} cups", ["Ты дошёл до полуфинала: +{n} к кубкам"] = "You reached the semifinal: +{n} cups", ["Турнир: +{n} к кубкам"] = "Tournament: +{n} cups",
	["Никто не записался. Следующий турнир через круг."] = "Nobody signed up. The next tournament is one round away.",

	-- польза железа и первая покупка
	["+{n} токенов в минуту"] = "+{n} tokens a minute", ["учёба быстрее в {n} раз"] = "training {n}x faster", ["учёба быстрее в {n} раза"] = "training {n}x faster", ["учёба быстрее на {n} %"] = "training {n}% faster",
	["потянет компьютеров: {n}, сейчас {was}"] = "runs {n} computers, now {was}", ["Компьютер уже летит"] = "Your computer is on its way", ["нажми, и он прилетит"] = "tap and it flies in",
	-- общий раунд и живой вызов
	["Общий раунд"] = "Everyone's round", ["Раунд"] = "Round", ["Ты в раунде"] = "You're in", ["Пиши промпт"] = "Write a prompt", ["Кто смешнее?"] = "Who's funnier?", ["Засчитаем: {list}"] = "These count: {list}",
	["Тема одна на всех. Самого смешного выбираем голосами."] = "One theme for everyone. The funniest wins by votes.", ["Ждём остальных"] = "Waiting for the others",
	["Бои ещё идут. Потом выберем самого смешного."] = "Fights are still on. Then we pick the funniest.", ["Итог раунда"] = "Round results", ["Голос принят. Считаем."] = "Vote counted. Tallying up.",
	["Кто самый смешной?"] = "Who's the funniest?", ["Самый смешной"] = "Funniest", ["Лучший боец"] = "Best fighter", ["твой боец"] = "your fighter", ["Твой голос"] = "Your vote", ["Этот смешнее"] = "This one",
	["Посмотри рекламу: +{n} к токенам"] = "Watch an ad: +{n} tokens", ["Рекламы сейчас нет. Загляни позже"] = "No ads right now. Check back later",
	["Пристройки"] = "Add-ons", ["Построй: {name}"] = "Build: {name}", ["Построено: {name}"] = "Built: {name}", ["Уже стоит"] = "Built", ["Вместо комнаты «{name}», одна на базу"] = "Replaces {name}, one per base",
	["{n} голос"] = "{n} vote", ["{n} голоса"] = "{n} votes", ["{n} голосов"] = "{n} votes", ["Никто не зашёл. Следующий раунд через круг."] = "Nobody joined. The next round is one cycle away.",
	["Лучший боец раунда: +{n} токенов"] = "Best fighter of the round: +{n} tokens", ["Самый смешной боец: +{n} токенов"] = "Funniest fighter: +{n} tokens",
	["Потом"] = "Later", ["Вживую"] = "Live", ["освободился: дерёмся?"] = "is free now: fight?", ["пришёл по твоей ссылке"] = "came by your link", ["зовёт на бой"] = "wants to fight",
	["Большие вехи"] = "Milestones", ["Большая веха: {name}"] = "Milestone reached: {name}", ["Ещё обучений: {n}"] = "Trainings to go: {n}", ["Уже на базе"] = "On your base",
	["Слова недели"] = "Weekly words", ["Новые слова недели: {name}"] = "New words of the week: {name}", ["Слово недели «{w}»: звёзд {n} из 5"] = "Word of the week \"{w}\": star {n} of 5",
	["Все слова недели собраны: +{n} теневых монет"] = "All words of the week done: +{n} shadow coins", ["Все слова собраны. Новые через {t}"] = "All words done. New ones in {t}",
	["Победи с таким словом, и оно сразу получит звезду. Осталось {t}"] = "Win with one of these words and it gets a star right away. {t} left",
	["Рождение"] = "Birth", ["Облик «Напарники» теперь у тебя и у {n}"] = "You and {n} both have the Partners look now", ["Облик «Напарники» теперь у тебя и у друга"] = "You and your friend both have the Partners look now",
	["Друг сыграл первый бой: облик «Напарники» у вас обоих"] = "Your friend played their first fight: you both get the Partners look", ["Друзей приведено: {n}. Новый титул в обликах"] = "Friends brought: {n}. New title in Looks", ["Друзей приведено: {n}. Плюс {s} теневых монет"] = "Friends brought: {n}. Plus {s} shadow coins",
	["После первого боя друга облик «Напарники» будет у вас обоих. Засчитано друзей: {n} из {m}"] = "After your friend's first fight you both get the Partners look. Friends counted: {n} of {m}",
	-- созвать раунд, запись из боя, гость без базы
	["Созвать раунд"] = "Start a round", ["Раунд через"] = "Round in", ["Раунд созовёшь после босса"] = "You can start a round after the boss", ["Раунд созовёшь после турнира"] = "You can start a round after the tournament",
	["Следующий раунд можно созвать через"] = "You can start the next round in", ["Созвал: {n}"] = "Started by {n}", ["Созвал и выбрал тему: {n}"] = "Theme picked by {n}", ["Кто-то доигрывает бой, подождём"] = "Someone is finishing a fight, hold on",
	["Тема"] = "Theme", ["Тема выпадет случайно"] = "A random theme", ["В прошлый раз: {t}"] = "Last time: {t}", ["Выбрать тему"] = "Pick a theme", ["Другая тема"] = "Another theme", ["Своя тема"] = "Your own theme", ["Выбери тему"] = "Pick a theme",
	["Сыграть с записями"] = "Play with replays", ["Сейчас здесь только ты. Соперники: записи и боты."] = "You're the only one here. Rivals: replays and bots.",
	["600 токенов, вывеска, плащ"] = "600 tokens, a sign, a coat", ["копит 10 часов вместо 2"] = "saves up 10 hours, not 2", ["Лужа глюков"] = "Glitch puddle", ["новое рождение бойца"] = "a new way to be born",
	["Переиграть"] = "Replay",
	["огненный кот"] = "fire cat", ["Одно или два слова из словаря игры. Имена и выдуманные слова не подойдут."] = "One or two words from the game's dictionary. Names and made-up words won't work.", ["Такого слова в словаре нет. Возьми другое."] = "That word isn't in the dictionary. Try another one.",
	["Сейчас висит «{w}», ещё дней: {n}"] = "Now showing: “{w}”, days left: {n}", ["Висит неделю во всех твоих боях."] = "Stays up for a week in all your fights.", ["Слово на плакат"] = "Poster word", ["Повесить"] = "Put it up", ["слово для плаката"] = "a word for the poster", ["Плакат «{w}» уже у толпы"] = "The crowd now holds “{w}”",
	["Пары"] = "Pairs", ["Все на одном ринге, две команды. 25 секунд на промпт."] = "Everyone in one ring, two teams. 25 seconds to write.", ["Бои один на один. 25 секунд на промпт, потом голоса."] = "One on one fights. 25 seconds to write, then a vote.",
	["Твоя команда"] = "Your team", ["Против вас"] = "Against you", ["Команда {n}"] = "Team {n}", ["свободно"] = "open", ["Твоя команда победила"] = "Your team won", ["Твоя команда проиграла"] = "Your team lost", ["Победа: {name}"] = "Winner: {name}", ["Победила команда {n}"] = "Team {n} won",
	["Следующий раунд"] = "Next round", ["Новый раунд через"] = "New round in", ["Ударил сильнее всех"] = "Dealt the most damage", ["Лучший момент раунда: +{n} токенов"] = "Best moment of the round: +{n} tokens",
	["После боя"] = "After this fight", ["Записан, после боя"] = "Booked for after this", ["Тебя ждут"] = "They're waiting",
	["Свободных баз пока нет"] = "No free base yet", ["нажми: что можно сейчас"] = "tap: what you can do now", ["Пока без базы"] = "No base yet",
	["Твоя база появится сама, как только место освободится. Всё остальное уже работает."] = "Your base shows up as soon as a spot opens. Everything else already works.",
	["Бойцов рисует ИИ"] = "AI draws the fighters", ["Пожаловаться"] = "Report", ["Спрятали. Спасибо"] = "Hidden. Thank you",
	["Тема на всех и голоса"] = "One theme, everyone votes", ["Позови или вызови"] = "Invite or challenge", ["Учи ИИ, как на базе"] = "Train your AI as usual", ["Железо впрок"] = "Hardware ahead", ["Встанет сразу на базу"] = "Goes on your base later",
}
return en
