--!strict
-- Какую вещь показывает приём: «тапок» → тапок. Сначала поле thing от словаря, потом вещь бойца, потом название приёма.
local Things = require("./Things")

export type Item = { key: string, color: Color3? }
local Items = {}

-- начало слова в названии приёма → вещь и, если нужно, цвет; что точнее, стоит раньше
local LIST: { { string } } = {
	{ "кулак-ракет", "fist" }, { "летящая коров", "cow" }, { "скелет", "skull" }, { "украсть ключ", "key" }, { "внутри носк", "носок" }, { "бомб", "bomb" }, { "лавовые бомб", "shell" }, { "меч свет", "lightsaber" }, { "лапша", "доширак" }, { "адское плам", "" },
	{ "тапок", "slipper" }, { "тапк", "slipper" }, { "бамбук", "stick" }, { "банан", "банан" }, { "кожур", "банан" }, { "бинт", "туалетн-бумаг" }, { "рулон", "туалетн-бумаг" }, { "замотать", "туалетн-бумаг" }, { "бочк", "бочк" }, { "варень", "jar", "#a3203c" }, { "горчиц", "jar", "#f0b41e" }, { "сметан", "jar", "#fbf7ee" }, { "соев", "jar", "#4a2a1c" },
	{ "витраж", "shard" }, { "осколок", "shard" }, { "осколк", "shard" }, { "вишенк", "cherry" }, { "гиря", "kettlebell" }, { "чугунн", "kettlebell" }, { "гол", "ball" }, { "передач", "ball" }, { "данк", "ball" }, { "мяч", "ball" }, { "солом", "straw" }, { "тост", "toast" }, { "гряз", "blob", "#6d4a2c" }, { "двойк", "book" }, { "учебник", "book" }, { "книг", "book" }, { "закладк", "book" }, { "том втор", "book" }, { "страниц", "book" }, { "умный ответ", "book" },
	{ "дольк", "апельсин" }, { "мандарин", "апельсин" }, { "зель", "potion" }, { "каблук", "туфля" }, { "туфл", "туфля" }, { "кирпич", "brick" }, { "клубок", "yarn" }, { "колбас", "sausage" }, { "сосиск", "sausage" }, { "кольц", "hoop" }, { "кост", "bone" }, { "котлет", "patty" }, { "крышк", "lidshield" }, { "лайк", "сердц" }, { "лист", "leaves" }, { "эвкалипт", "leaves" }, { "масл", "butter" }, { "монет", "монет" }, { "мелочь", "монет" }, { "орёл или", "монет" }, { "деньг", "money" }, { "денег", "money" }, { "морков", "морков" }, { "мусорк", "мусор" }, { "объедк", "мусор" }, { "мяс", "steak" }, { "носок", "носок" },
	{ "орех", "nut" }, { "жёлуд", "nut" }, { "зёрн", "nut" }, { "семеч", "nut" }, { "открывашк", "wrench" }, { "пакет", "paperbag" }, { "подар", "подар" }, { "сюрприз", "подар" }, { "подушк", "pillow" }, { "пульт", "remote" }, { "рыб", "fish" }, { "самолёт", "plane" }, { "снеж", "snowball" }, { "комом", "snowball" }, { "стул", "стул" }, { "спинк", "стул" }, { "ножкой", "стул" }, { "сыр", "сыр" }, { "сюрикен", "shuriken" }, { "таблетк", "pill" }, { "витамин", "pill" }, { "торт", "торт" }, { "тыкв", "тыкв" }, { "фантик", "конфет" }, { "конфет", "конфет" }, { "шарик", "balloon" }, { "шест", "кубик" }, { "яйц", "яйц" }, { "желток", "яйц" }, { "ёршик", "plunger" },
	{ "дротик", "dart" }, { "стрел", "dart" }, { "жал", "dart" }, { "шип", "icicle" }, { "игл", "icicle" }, { "иголк", "icicle" }, { "колючк", "icicle" }, { "сосульк", "icicle" }, { "груз", "crate" }, { "ящик", "crate" }, { "молок", "молок" }, { "перья", "feather" }, { "перо", "feather" }, { "погремуш", "maraca" }, { "пушк", "shell" }, { "ядр", "shell" }, { "ядер", "shell" }, { "рогатк", "stone" }, { "катапульт", "stone" }, { "камн", "stone" }, { "камнепад", "stone" }, { "груда", "stone" }, { "обвал", "stone" }, { "спутник", "satellite" }, { "торпед", "rocket" }, { "ракет", "rocket" }, { "цифр", "numbers" }, { "паутин", "web" },
	{ "чернил", "blob", "#2a2f55" }, { "воск", "blob", "#ffe9b8" }, { "глазурь", "blob", "#ff9ecb" }, { "запах", "blob", "#9ccc4a" }, { "заражен", "blob", "#7ed957" }, { "кариес", "blob", "#5a3a22" }, { "кислот", "blob", "#a6ff3d" }, { "плевок", "blob", "#8fd35c" }, { "ядовит", "blob", "#8fd35c" }, { "прыщик", "blob", "#ffd98a" }, { "слиз", "blob", "#7ed957" }, { "чум", "blob", "#6a8f3a" }, { "щёк", "nut" }, { "брызг", "blob", "#59b8ff" }, { "выстрел", "bullet" }, { "тихий выстрел", "bullet" }, { "очеред", "bullet" }, { "пул", "bullet" }, { "бластер", "bullet" }, { "лазер", "" }, { "ожог", "blob", "#ff7a2b" }, { "ступен", "rocket" },
	{ "батон", "baguette" }, { "багет", "baguette" }, { "ведр", "bucket" }, { "двер", "door" }, { "дубин", "bat" }, { "бит", "bat" }, { "картонк", "box" }, { "клюк", "staff" }, { "указк", "staff" }, { "скипетр", "staff" }, { "ковш", "pickaxe" }, { "лопатк", "pickaxe" }, { "кирк", "pickaxe" }, { "молот", "hammer" }, { "плитк", "шоколад" }, { "початок", "кукуруз" }, { "рюкзак", "рюкзак" }, { "сковород", "pan" }, { "сумк", "чемодан" }, { "шляп", "hat" }, { "бумеранг", "boomerang" }, { "вилы", "trident" }, { "вилк", "вилк" }, { "зубц", "вилк" }, { "катан", "sword" }, { "кинжал", "sword" }, { "меч", "sword" }, { "сабл", "sword" }, { "топор", "axe" }, { "лопаст", "вентилятор" }, { "вентилятор", "вентилятор" }, { "хлыст", "rod" }, { "щетин", "broom" }, { "метл", "broom" }, { "горшк", "pot" }, { "гранат", "bomb" }, { "динамит", "bomb" }, { "взрыв", "bomb" }, { "звонок мам", "телефон" }, { "колес", "шин" }, { "на колёс", "шин" }, { "молоточк", "hammer" }, { "соло", "guitar" }, { "объектив", "фотоаппарат" }, { "штатив", "фотоаппарат" }, { "доск", "скейт" }, { "лямк", "рюкзак" },
	{ "клавиш", "клавиатур" }, { "уведомлен", "телефон" }, { "подписчик", "телефон" }, { "попкорн", "попкорн" }, { "пузыр", "bubble" }, { "пена", "bubble" }, { "утят", "duck" }, { "цыпл", "duck" }, { "кур", "chicken" }, { "фри", "фри" }, { "ягод", "клубник" }, { "крошк", "сыр" }, { "замороженн", "пельмен-гигант" },
}
-- вещи без лепки под своим именем
local ALIAS: { [string]: string } = { ["туфля"] = "sneakers", maraca = "mace", fuse = "bomb", rockets = "rocket", cannon = "shell", bow = "dart", gun = "bullet", blaster = "bullet", slingshot = "stone", watergun = "blob", bazooka = "rocket", tophat = "hat", candle = "" }

local function item(key: string, color: string?): Item?
	key = ALIAS[key] or key
	local real = if key == "" then nil elseif Things.list[key] then key else Things.sculpt(key)
	return if real then { key = real, color = if color then Color3.fromHex(color) else nil } else nil
end
function Items.named(name: string): Item?
	local text = " " .. name
	for _, x in LIST do
		if text:find(" " .. x[1], 1, true) then
			return item(x[2], x[3])
		end
	end
	return nil
end

local FLY = { throw = true, shot = true, swarm = true } -- у этих вещь называет словарь: нет её — летит струя, пули или живая стая
-- nil — у приёма нет вещи: луч, рывок, укус
function Items.of(m: any): Item?
	if not m then
		return nil
	end
	local real = m.thing and Things.sculpt(m.thing)
	return if real then { key = real } elseif FLY[m.kind] then nil else Items.named(m.name)
end
-- бросок без вещи в словаре: сам боец-предмет или камень
function Items.thrown(m: any, f: any): Item?
	return Items.of(m) or if m and m.kind == "throw" then item(f.id or "") or item("stone") else nil
end

Items.list = LIST
return Items
