--!strict
-- Правила турнира Двора и просьбы Бабушки Нулевого Дня. prompts — чем дерутся боты на свободных местах; пары — по-русски и по-английски.
local Ask = require("../core/Ask")
export type Rule = { key: string, name: string, text: string, ask: Ask.Ask, prompts: { { string } } }
export type Wish = { text: string, ask: Ask.Ask, sample: { string } }
local rules: { Rule } = {
	{ key = "food", name = "Только еда", ask = { group = "food" },
		text = "Боец должен быть съедобным. Хотя бы на вид.",
		prompts = { { "злой борщ", "angry pizza" }, { "огненная пицца", "fire burger" }, { "пельмень ниндзя", "donut ninja" }, { "железный батон", "iron cucumber" }, { "ледяной арбуз", "ice watermelon" }, { "торт с пушкой", "cake with a cannon" }, { "огурец король", "taco king" }, { "блин с мечом", "banana with a sword" } } },
	{ key = "three", name = "Ровно три слова", ask = { exact = 3 },
		text = "Не два и не четыре. Предлоги не считаем.",
		prompts = { { "огромный злой хомяк", "huge angry hamster" }, { "ледяной рыцарь король", "ice knight king" }, { "робот кот ниндзя", "robot cat ninja" }, { "медведь с огненным мечом", "bear with fire sword" }, { "золотой дракон пират", "golden dragon pirate" }, { "маленький злой гном", "tiny angry gnome" }, { "каменный голем с молотом", "stone golem with a hammer" }, { "кактус в железной шляпе", "cactus with iron hat" } } },
	{ key = "unarmed", name = "Без оружия", ask = { none = {"weapon"} },
		text = "Мечи, пушки и бомбы сдаём на входе.",
		prompts = { { "злой медведь", "angry bear" }, { "бык в очках", "bull with glasses" }, { "ледяной голем", "ice golem" }, { "кенгуру в шляпе", "kangaroo with a hat" }, { "огненный кот", "fire cat" }, { "гигантская утка", "giant duck" }, { "робот с кулаками", "robot with fists" }, { "осьминог в короне", "octopus with a crown" } } },
	{ key = "kitchen", name = "Битва на кухне", ask = { group = "kitchen" },
		text = "Дерутся вещи с кухни: чайники, ложки, холодильники.",
		prompts = { { "злой чайник", "angry kettle" }, { "тостер с крыльями", "toaster with wings" }, { "железная сковорода", "iron pan" }, { "холодильник ниндзя", "fridge ninja" }, { "огромная ложка", "giant spoon" }, { "кружка с молнией", "mug with lightning" }, { "огненная печка", "fire stove" }, { "блендер король", "blender king" } } },
	{ key = "same", name = "На одну букву", ask = { same = true },
		text = "Все слова начинаются одинаково, слов хотя бы два.",
		prompts = { { "красный кот", "crazy cat" }, { "добрый дракон", "dark dragon" }, { "грозный голем", "golden golem" }, { "рыжий робот", "big bear" }, { "боевой бык", "battle bull" }, { "пыльный пират", "purple pirate" }, { "странный слон", "silver snake" }, { "толстый тигр", "tiny tiger" } } },
	{ key = "plain", name = "Без стихий", ask = { plain = true },
		text = "Никакого огня, льда, молний и прочей погоды.",
		prompts = { { "злой рыцарь", "angry knight" }, { "кот в шляпе", "cat with a hat" }, { "бабушка с топором", "grandma with an axe" }, { "пират на лошади", "pirate on a horse" }, { "огромный хомяк", "huge hamster" }, { "медведь с молотом", "bear with a hammer" }, { "ниндзя с мечом", "ninja with a sword" }, { "пицца в очках", "pizza with glasses" } } },
	{ key = "tiny", name = "Мелочь пузатая", ask = { tiny = true },
		text = "В промпте должно быть слово «маленький», «мини» или вроде того.",
		prompts = { { "маленький дракон", "tiny dragon" }, { "крошечный злой кот", "tiny angry cat" }, { "мини робот с лазером", "mini robot with a laser" }, { "карманный медведь", "pocket bear" }, { "маленький огненный голем", "little fire golem" }, { "крохотный рыцарь", "small knight" }, { "мини акула", "mini shark" }, { "маленькая бабушка с топором", "tiny grandma with an axe" } } },
	{ key = "family", name = "Семейный ужин", ask = { group = "family" },
		text = "Дерётся родня: бабушки, дяди, братья.",
		prompts = { { "бабушка с топором", "grandma with an axe" }, { "дедушка на танке", "grandpa on a tank" }, { "злая тётя", "angry aunt" }, { "огненный папа", "fire dad" }, { "мама ниндзя", "mom ninja" }, { "брат робот", "robot brother" }, { "ледяной дядя", "ice uncle" }, { "дед с молотом", "grandfather with a hammer" } } },
	{ key = "short", name = "Коротко и ясно", ask = { short = 5 },
		text = "Каждое слово не длиннее пяти букв.",
		prompts = { { "злой кот", "fire cat" }, { "огонь и лёд", "ice bear" }, { "тигр в шапке", "angry duck" }, { "танк", "tank" }, { "робот", "robot" }, { "акула", "shark" }, { "голем", "stone golem" }, { "бык в броне", "iron bull" } } },
	{ key = "zoo", name = "Зверинец", ask = { group = "animal" },
		text = "Только звери. Люди смотрят из-за забора.",
		prompts = { { "злой волк", "angry wolf" }, { "ледяной медведь", "ice bear" }, { "огненный петух", "fire rooster" }, { "слон в броне", "elephant with armor" }, { "жираф ниндзя", "giraffe ninja" }, { "краб с мечом", "crab with a sword" }, { "кот король", "cat king" }, { "кенгуру в очках", "kangaroo with glasses" } } },
}

local wishes: { Wish } = {
	{ text = "Принеси мне злой суп", ask = { group = "food" }, sample = { "злой суп", "angry soup" } },
	{ text = "Нужен кто-нибудь сонный, самой не спится", ask = { group = "sleepy" }, sample = { "сонный кот", "sleepy cat" } },
	{ text = "Покажи внучка с профессией", ask = { group = "job" }, sample = { "повар с ножом", "chef with a knife" } },
	{ text = "Хочу послушать музыку, да погромче", ask = { group = "music" }, sample = { "громкий барабан", "loud drum" } },
	{ text = "Приведи птичку, хлеб сохнет", ask = { group = "bird" }, sample = { "злая утка", "angry duck" } },
	{ text = "Мне бы чайник, но с характером", ask = { group = "kitchen" }, sample = { "злой чайник", "angry kettle" } },
	{ text = "Найди кого-нибудь вежливого. Не верю, что остались", ask = { group = "polite" }, sample = { "вежливый медведь", "polite bear" } },
	{ text = "Свяжи мне что-нибудь тёплое. Или поймай", ask = { group = "cloth" }, sample = { "злой носок", "angry sock" } },
}

return { rules = rules, wishes = wishes }
