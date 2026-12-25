--!strict
-- Темы общего раунда: одна на весь сервер. ask — что засчитаем, prompts — чем дерутся записи и боты на свободных местах; пары — по-русски и по-английски.
local Ask = require("../core/Ask")
export type Theme = { key: string, text: string, ask: Ask.Ask, prompts: { { string } } }
local list: { Theme } = {
	{ key = "teacher", text = "То, чего боится учитель", ask = { any = { "school", "family", "animal", "small" } },
		prompts = { { "директор с дневником", "principal with a notebook" }, { "мышь в портфеле", "mouse in a backpack" }, { "злая бабушка", "angry grandma" }, { "звонок с крыльями", "bell with wings" } } },
	{ key = "useless", text = "Самый бесполезный супергерой", ask = { any = { "soft", "sleepy", "food", "home", "tiny", "small" } },
		prompts = { { "сонный диван", "sleepy sofa" }, { "зефир в плаще", "marshmallow in a cape" }, { "маленький огурец", "tiny cucumber" }, { "тапок с крыльями", "slipper with wings" } } },
	{ key = "fridge", text = "Кто живёт в холодильнике ночью", ask = { any = { "food", "cold", "small", "kitchen" } },
		prompts = { { "злой борщ", "angry soup" }, { "ледяной пельмень", "ice dumpling" }, { "сыр ниндзя", "ninja cheese" }, { "таракан в шапке", "cockroach in a hat" } } },
	{ key = "bed", text = "Монстр из-под кровати", ask = { any = { "animal", "home", "soft", "cloth", "dark" } },
		prompts = { { "злой носок", "angry sock" }, { "тёмный кот", "dark cat" }, { "подушка с зубами", "pillow with teeth" }, { "паук в пижаме", "spider in pajamas" } } },
	{ key = "dentist", text = "Кого испугается зубной врач", ask = { any = { "food", "tool", "animal", "sea" } },
		prompts = { { "акула с конфетой", "shark with candy" }, { "огромный шоколад", "huge chocolate" }, { "крокодил", "crocodile" }, { "пила с зубами", "saw with teeth" } } },
	{ key = "bus", text = "Кто не помещается в автобус", ask = { any = { "giant", "animal", "wheels", "home" } },
		prompts = { { "огромный слон", "huge elephant" }, { "диван на колёсах", "sofa on wheels" }, { "жираф в шляпе", "giraffe in a hat" }, { "гигантский трактор", "giant tractor" } } },
	{ key = "grandma", text = "Бабушкин телохранитель", ask = { any = { "family", "animal", "food", "cloth", "kitchen" } },
		prompts = { { "кот с мечом", "cat with a sword" }, { "пирог в броне", "pie with armor" }, { "злая сковорода", "angry pan" }, { "сапог ниндзя", "ninja boot" } } },
	{ key = "lesson", text = "Худший учитель физкультуры", ask = { any = { "sleepy", "job", "animal", "food", "home" } },
		prompts = { { "сонный физрук", "sleepy gym teacher" }, { "ленивая улитка", "lazy snail" }, { "повар с пончиком", "chef with a donut" }, { "диван", "sofa" } } },
	{ key = "gift", text = "Подарок, который хочется вернуть", ask = { any = { "cloth", "home", "kitchen", "animal", "small" } },
		prompts = { { "злой свитер", "angry sweater" }, { "носок с шипами", "sock with spikes" }, { "ядовитая кружка", "toxic mug" }, { "ёжик в коробке", "hedgehog in a box" } } },
	{ key = "alarm", text = "Будильник, от которого точно встанешь", ask = { any = { "music", "animal", "electric", "fire", "bird" } },
		prompts = { { "злой петух", "angry rooster" }, { "барабан с молнией", "drum with lightning" }, { "огненная труба", "fire trumpet" }, { "медведь с колоколом", "bear with a bell" } } },
	{ key = "space", text = "Кого зря взяли в космос", ask = { any = { "animal", "food", "family", "home", "job" } },
		prompts = { { "бабушка в скафандре", "grandma astronaut" }, { "кот космонавт", "cat astronaut" }, { "борщ", "soup" }, { "корова с крыльями", "cow with wings" } } },
	{ key = "queue", text = "Кто лезет без очереди", ask = { any = { "family", "animal", "small", "job" } },
		prompts = { { "злая бабушка", "angry grandma" }, { "быстрая мышь", "fast mouse" }, { "гусь", "goose" }, { "клоун на лошади", "clown on a horse" } } },
	{ key = "lunch", text = "Школьный обед, который ожил", ask = { any = { "food", "kitchen", "school" } },
		prompts = { { "злой суп", "angry soup" }, { "пирог с зубами", "pie with teeth" }, { "суп ниндзя", "ninja soup" }, { "ложка с мечом", "spoon with a sword" } } },
	{ key = "sock", text = "Куда пропадают носки", ask = { any = { "cloth", "home", "animal", "small", "dark" } },
		prompts = { { "пёс в носках", "dog in socks" }, { "стиральная машина с зубами", "washing machine with teeth" }, { "носок призрак", "ghost sock" }, { "тёмный шкаф", "dark closet" } } },
	{ key = "band", text = "Самая громкая группа", ask = { any = { "music", "animal", "bird", "metal" } },
		prompts = { { "медведь с гитарой", "bear with a guitar" }, { "железный барабан", "iron drum" }, { "петух певец", "rooster singer" }, { "кот с трубой", "cat with a trumpet" } } },
	{ key = "king", text = "Король диванов", ask = { any = { "home", "sleepy", "soft", "animal", "food" } },
		prompts = { { "сонный кот в короне", "sleepy cat with a crown" }, { "подушка в короне", "pillow with a crown" }, { "ленивый король", "lazy king" }, { "кресло", "armchair" } } },
	{ key = "beach", text = "Кто испортил пляж", ask = { any = { "sea", "cold", "animal", "water", "food" } },
		prompts = { { "ледяной краб", "ice crab" }, { "акула в шляпе", "shark in a hat" }, { "медуза", "jellyfish" }, { "чайка с пиццей", "seagull with pizza" } } },
	{ key = "chef", text = "Повар, у которого есть нельзя", ask = { any = { "job", "kitchen", "poison", "animal", "fire" } },
		prompts = { { "ядовитый повар", "toxic chef" }, { "крыса с ложкой", "rat with a spoon" }, { "огненная кастрюля", "fire pot" }, { "повар с топором", "chef with an axe" } } },
	{ key = "traffic", text = "Самая медленная гонка", ask = { any = { "wheels", "animal", "sleepy", "small" } },
		prompts = { { "улитка на скейте", "snail on a skateboard" }, { "сонная черепаха", "sleepy turtle" }, { "ленивый трактор", "lazy tractor" }, { "жук на самокате", "beetle on a scooter" } } },
	{ key = "wifi", text = "Кто съел интернет", ask = { any = { "tech", "electric", "animal", "food" } },
		prompts = { { "робот с вилкой", "robot with a fork" }, { "электрическая крыса", "electric rat" }, { "злой роутер", "angry router" }, { "электрический хомяк", "electric hamster" } } },
	{ key = "winter", text = "Кому не холодно зимой", ask = { any = { "cold", "cloth", "ice", "animal", "fire" } },
		prompts = { { "снеговик", "snowman" }, { "пингвин в шубе", "penguin in a coat" }, { "огненный медведь", "fire bear" }, { "ледяной кит", "ice whale" } } },
	{ key = "museum", text = "Экспонат, который сбежал", ask = { any = { "giant", "metal", "animal", "cloth", "weapon" } },
		prompts = { { "гигантский медведь", "giant bear" }, { "железный рыцарь с мечом", "iron knight with a sword" }, { "лев на роликах", "lion on a skateboard" }, { "злая корона в плаще", "angry crown in a cape" } } },
	{ key = "pet", text = "Питомец, которого не разрешили", ask = { any = { "animal", "sea", "bird", "small" } },
		prompts = { { "крокодил", "crocodile" }, { "акула в шляпе", "shark with a hat" }, { "злой гусь", "angry goose" }, { "огромный таракан", "huge cockroach" } } },
	{ key = "homework", text = "Что съело домашнюю работу", ask = { any = { "animal", "school", "fire", "food", "tech" } },
		prompts = { { "огненный пёс", "fire dog" }, { "робот с тетрадью", "robot with a notebook" }, { "злой ластик", "angry eraser" }, { "козёл", "goat" } } },
	{ key = "party", text = "Гость, который всё съел", ask = { any = { "animal", "food", "family", "giant" } },
		prompts = { { "медведь с тортом", "bear with a cake" }, { "огромный хомяк", "huge hamster" }, { "голодный дядя", "hungry uncle" }, { "бегемот", "hippo" } } },
	{ key = "elevator", text = "С кем не хочется ехать в лифте", ask = { any = { "animal", "music", "giant", "poison", "job" } },
		prompts = { { "медведь с баяном", "bear with an accordion" }, { "ядовитая свинья", "toxic pig" }, { "козёл в очках", "goat with glasses" }, { "клоун с трубой", "clown with a trumpet" } } },
	{ key = "garden", text = "Овощ, который устал ждать", ask = { any = { "food", "plant", "nature" } },
		prompts = { { "злая тыква", "angry pumpkin" }, { "кактус с мечом", "cactus with a sword" }, { "морковь ниндзя", "ninja carrot" }, { "огурец в броне", "cucumber with armor" } } },
	{ key = "rain", text = "Кто выйдет гулять в дождь", ask = { any = { "water", "sea", "cloth", "bird", "animal" } },
		prompts = { { "утка в сапогах", "duck in boots" }, { "водяной кот", "water cat" }, { "рыба в плаще", "fish in a raincoat" }, { "злой кит", "angry whale" } } },
	{ key = "night", text = "Кто шумит ночью у соседей", ask = { any = { "music", "tool", "family", "animal", "home" } },
		prompts = { { "дядя с дрелью", "uncle with a drill" }, { "кот с барабаном", "cat with a drum" }, { "злой пылесос", "angry vacuum" }, { "слон на пианино", "elephant with a piano" } } },
	{ key = "hero", text = "Герой, которому пора спать", ask = { any = { "sleepy", "soft", "cloth", "family" } },
		prompts = { { "сонный рыцарь", "sleepy knight" }, { "ниндзя в пижаме", "ninja in pajamas" }, { "сонная бабушка", "sleepy grandma" }, { "воин с подушкой", "warrior with a pillow" } } },
	{ key = "store", text = "Самый странный продавец", ask = { any = { "job", "animal", "bird", "food" } },
		prompts = { { "кот продавец", "cat cashier" }, { "гусь в очках", "goose with glasses" }, { "продавец с топором", "cashier with an axe" }, { "банан в шляпе", "banana in a hat" } } },
	{ key = "train", text = "Кто опоздал на поезд", ask = { any = { "wheels", "animal", "family", "sleepy", "job" } },
		prompts = { { "улитка с рюкзаком", "snail with a backpack" }, { "сонный водитель", "sleepy driver" }, { "бабушка на велосипеде", "grandma on a bike" }, { "черепаха", "turtle" } } },
	{ key = "polite", text = "Самый вежливый злодей", ask = { any = { "polite" } },
		prompts = { { "вежливый дракон", "polite dragon" }, { "добрый пират", "kind pirate" }, { "вежливая акула", "polite shark" }, { "милый вампир", "nice vampire" } } },
	{ key = "tiny", text = "Маленький, но опасный", ask = { any = { "tiny", "small" } },
		prompts = { { "маленький дракон", "tiny dragon" }, { "злая муха", "angry fly" }, { "мини робот с лазером", "mini robot with a laser" }, { "хомяк с мечом", "hamster with a sword" } } },
	{ key = "giant", text = "Слишком большой для этой игры", ask = { any = { "giant" } },
		prompts = { { "огромный кот", "huge cat" }, { "гигантский пельмень", "giant dumpling" }, { "огромная утка", "huge duck" }, { "гигантский робот", "giant robot" } } },
	{ key = "three", text = "Опиши чудака ровно тремя словами", ask = { exact = 3 },
		prompts = { { "злой сонный кот", "angry sleepy cat" }, { "огромный ледяной банан", "huge ice banana" }, { "робот бабушка ниндзя", "robot grandma ninja" }, { "весёлый пират повар", "funny pirate chef" } } },
	{ key = "one", text = "Рассмеши одним словом", ask = { exact = 1 },
		prompts = { { "пельмень", "dumpling" }, { "гусь", "goose" }, { "тапок", "slipper" }, { "бабушка", "grandma" } } },
	{ key = "letter", text = "Все слова на одну букву", ask = { same = true },
		prompts = { { "красный кот", "crazy cat" }, { "добрый дракон", "dark dragon" }, { "рыжий робот", "big bear" }, { "боевой бык", "battle bull" } } },
	{ key = "toilet", text = "Тайный житель ванной", ask = { any = { "water", "home", "sea", "animal" } },
		prompts = { { "водяной паук", "water spider" }, { "акула в ванне", "shark in a bath" }, { "унитаз с зубами", "toilet with teeth" }, { "утка с мечом", "duck with a sword" } } },
	{ key = "tool", text = "Папа сказал: сам починю", ask = { any = { "tool", "family", "electric", "tech" } },
		prompts = { { "папа с молотком", "dad with a hammer" }, { "злая дрель", "angry drill" }, { "электрический дедушка", "electric grandpa" }, { "робот с отвёрткой", "robot with a screwdriver" } } },
	{ key = "picnic", text = "Кто пришёл на пикник без приглашения", ask = { any = { "animal", "small", "food", "bird" } },
		prompts = { { "муха с вилкой", "fly with a fork" }, { "медведь с мёдом", "bear with honey" }, { "злая пчела", "angry bee" }, { "голубь в шляпе", "pigeon in a hat" } } },
	{ key = "class", text = "Кого не хватает в вашем классе", ask = { any = { "school", "tech", "animal", "bird", "job" } },
		prompts = { { "робот ученик", "robot student" }, { "пингвин с рюкзаком", "penguin with a backpack" }, { "кот профессор", "cat professor" }, { "сова с книгой", "owl with a book" } } },
}

-- Как назвать группу слов игроку
local SAY: { [string]: { string } } = {
	food = { "еда", "food" }, kitchen = { "кухня", "kitchen things" }, animal = { "звери", "animals" }, small = { "мелочь", "tiny things" }, sea = { "море", "the sea" },
	music = { "музыка", "music" }, tool = { "инструменты", "tools" }, school = { "школа", "school" }, wheels = { "всё на колёсах", "anything on wheels" }, bird = { "птицы", "birds" },
	job = { "профессии", "jobs" }, family = { "родня", "family" }, home = { "вещи из дома", "things at home" }, cloth = { "одежда", "clothes" }, weapon = { "оружие", "weapons" },
	tech = { "техника", "gadgets" }, plant = { "растения", "plants" }, giant = { "огромное", "huge things" }, tiny = { "маленькое", "little things" }, sleepy = { "сонное", "sleepy things" },
	soft = { "мягкое", "soft things" }, polite = { "вежливые и добрые", "polite and kind words" }, cold = { "зима", "winter" },
	fire = { "огонь", "fire" }, water = { "вода", "water" }, ice = { "лёд", "ice" }, electric = { "ток", "electricity" }, nature = { "природа", "nature" }, metal = { "железо", "metal" },
	dark = { "тьма", "darkness" }, light = { "свет", "light" }, poison = { "яд", "poison" }, wind = { "ветер", "wind" },
}
-- Что подойдёт под тему: «школа, родня, звери». nil — тема сама говорит, что делать.
local function hint(t: Theme, lang: string): string?
	if not t.ask.any then
		return nil
	end
	local out = {}
	for i, name in t.ask.any do
		out[i] = SAY[name][if lang == "ru" then 1 else 2]
	end
	return table.concat(out, ", ")
end

return { list = list, hint = hint }
