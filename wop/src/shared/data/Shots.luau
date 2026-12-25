--!strict
-- Чем летит приём: русское имя приёма (перед ним бывает id тела) → ключ модели (поле thing). Ключ ищет core/Shot: сначала в extra, потом тело-предмет из data/Things, потом вещь из data/Kits.
-- Нет точной модели — стоит ближайшая по смыслу. Каких моделей не хватает, записано в docs/NEW_WORDS.md. Струи, лучи и живые стаи модели не имеют.
type Table = { [string]: string }
local by: Table = {}
local function row(thing: string, names: string)
	for name in names:gmatch("[^,]+") do
		by[name] = thing
	end
end
row("тапок", "полёт,каблук,туфля")
row("slipper", "тапок")
row("банан", "банан,кожура,объедки")
row("yarn", "клубок")
row("апельсин", "мандарин,долька")
row("bamboo", "бамбук")
row("огур", "прыщики")
row("mud", "грязь")
row("rock", "осколок,камнепад,груда камней,рогатка,катапульта,бросок,залп,осколки")
row("морков", "морковка,дротик")
row("сыр", "сыр,масло")
row("nut", "орех,жёлуди,орехи,щёки")
row("nugget", "наггетс в лоб")
row("needle", "иголки,колючки,шипы")
row("hexnut", "гайка на верёвке")
row("подар", "подарок в лоб")
row("money", "дождь из купюр")
row("карандаш", "закладка")
row("бак", "мусорка")
row("молок", "молоко,сметана")
row("leaf", "эвкалипт")
row("feather", "перья")
row("keys", "украсть ключи")
row("яйц", "яйцо,желток")
row("fish", "рыба")
row("подар", "сюрприз,подарок сверху,подарок,залп конфетти,вешалки")
row("диско-шар", "спутник")
row("ball", "гол,передача,ёлк шарик")
row("сердц", "лайк")
row("shuriken", "сюрикен")
row("potion", "зелье")
row("кол", "открывашка,чернила")
row("ракет", "кулак-ракета,торпеда,ракета,ракеты,ступень")
row("бочк", "бочка")
row("snowball", "снежок")
row("skull", "скелет в шкафу")
row("bone", "кость")
row("туалетн-бумаг", "бинты,рулон")
row("cannonball", "пушка,ядра,лавовые бомбы,точный выстрел")
row("bomb", "бомба,бомбы с хвоста")
row("pill", "таблетки")
row("конфет", "кариес,фантик")
row("торт", "торт в лицо")
row("notebook", "двойка")
row("paper", "листы,ещё три страницы")
row("jet", "самолётик")
row("rattle", "погремушка")
row("стул", "стул")
row("kettlebell", "гиря")
row("brick", "кирпич,кирпичи")
row("тыкв", "тыква")
row("spear", "стрела")
row("box", "пакет,груз")
row("хлеб", "горячий тост,крошки")
row("lidshield", "крышка")
row("пицц", "колбаса")
row("cow", "летящая корова")
row("клубник", "варенье,ягодный дождь")
row("бургер", "котлета,котлеты")
row("шаурм", "мясо")
row("cherry", "вишенка")
row("пончик", "глазурь,посыпка")
row("морожен", "шарик")
row("арбуз", "косточки")
row("яблок", "семечки")
row("лук", "кольца")
row("доширак", "лапша")
row("попкорн", "зёрна,попкорн,взрыв ведра")
row("алмаз", "витраж,алмаз осколки")
row("remote", "пульт")
row("носок", "носок,внутри носки,пара")
row("зубн-щетк", "ёршик")
row("подушк", "подушка")
row("книг", "учебники,тяжёлая книга")
row("авокадо", "косточка")
row("монет", "монеты,мелочь,приманка из монет")
row("кубик", "шесть!,детали")
row("геймпад", "комбо")
row("калькулятор", "цифры")
row("фри", "фри,горячая соломка,рассыпная порция")
row("клавиатур", "клавиши,горячие клавиши")
row("balloon", "шарики")
row("money", "пачка денег")
row("boomerang", "бумеранг")
row("борщ", "горячее блюдо")
row("хот-дог", "горчица")

-- Простые вещи из готовых сеток: сетка, цвет, материал
export type Mesh = { n: string, color: string?, mat: string? }
local extra: { [string]: { Mesh } } = {
	cannonball = { { n = "so_ball", color = "#2f343a", mat = "metal" } },
	rock = { { n = "so_rock", color = "#8b8f93" } }, nut = { { n = "so_spud", color = "#a8743f" } }, skull = { { n = "hd_skull", color = "#efe6d0" } },
	honey = { { n = "so_slime", color = "#f2b020" } }, fireball = { { n = "so_ball", color = "#ff6a2b", mat = "neon" } }, jet = { { n = "pl_jet", color = "#fffdf6" }, { n = "pl_jet_2", color = "#dfe8ee" } }, box = { { n = "th_box", color = "#c39a68" } }, cow = { { n = "hd_cow", color = "#fbf7ef" }, { n = "hd_cow_2", color = "#ffb6b0" } },
	paper = { { n = "cr_homework", color = "#fffdf6" }, { n = "cr_homework_own" } },
}
-- Вещи для броска из models/toss.py: одна сетка до 400 треугольников, цвета уже в ней. Стоят раньше тел-предметов и снаряжения с тем же ключом: те в десять раз тяжелее.
local light: { [string]: string } = { slipper = "slipper", ["тапок"] = "slipper", pie = "pie", ["банан"] = "banana", shuriken = "shuriken", pan = "pan", fish = "fish", ball = "ball", snowball = "snowball", ["торт"] = "cake", ["кактус"] = "cactus", brick = "brick", ["помидор"] = "tomato", bone = "bone", boomerang = "boomerang", ["пончик"] = "donut", notebook = "notebook", ["кружк"] = "cup", ["арбуз"] = "watermelon", bomb = "bomb", ["яйц"] = "egg", feather = "feather", bamboo = "bamboo", keys = "keys", rattle = "rattle", potion = "potion", remote = "remote", cherry = "cherry", yarn = "yarn", needle = "needle", pill = "pill", mud = "mud", nugget = "nugget", hexnut = "hexnut", ["какаш"] = "swirl", money = "cash", ["подар"] = "gift" }
for thing, mesh in light do
	extra[thing] = { { n = "toss_" .. mesh } }
end
-- слова только для броска: начало слова → модель
local words: Table = {}
local function word(thing: string, list: string)
	for w in list:gmatch("%S+") do
		words[w] = thing
	end
end
word("rock", "камн камен булыжн валун rock stone boulder gravel")
word("cannonball", "ядр ядер cannonball iron")
word("hexnut", "гайк гаек гайки hexnut")
word("bone", "кост bone")
word("snowball", "снежк снежок снег snowball snow")
word("mud", "гряз mud dirt")
word("сыр", "сыр cheese")
word("монет", "золот монет gold coin")
word("nut", "орех орешк жёлуд желуд семечк семечек семк nut acorn seed")
word("needle", "иголк иголок иглы иглами шипы шипами колючк needle spike thorn quill")
word("feather", "перья перьями feather")
word("pie", "пирож пирог pie")
word("skull", "череп голов skull head")
word("fireball", "фаербол файербол огненные-шары fireball")
word("yarn", "клубк клубок yarn")
word("shuriken", "сюрикен звёздочк shuriken")
word("конфет", "chocolate candy bubblegum")
word("какаш", "какаш какашк каках poop poo")
word("honey", "мед медом honey")
word("paper", "бумаг paper")
return { by = by, extra = extra, words = words }
