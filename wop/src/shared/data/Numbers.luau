--!strict
-- Числа боя. Откуда они — docs/FIGHT.md; подобраны прогоном tools/balance.luau, после правки прогнать его снова.
type Table = { [string]: number }
type Win = { [string]: { d: number, me: number, foe: number } }
return {
	hp = 100,
	build = { 90, 110 },
	jab = 8, spread = 0.05, -- обычные удары за стычку
	win = { hit = { d = 18, me = 30, foe = 20 }, guard = { d = 13, me = 45, foe = 20 }, dodge = { d = 13, me = 30, foe = 5 } } :: Win, -- d урон, me и foe — шкала
	draw = { hit = 8, guard = 0, dodge = 4 } :: Table, drawMeter = 20,
	beats = { hit = "dodge", guard = "hit", dodge = "guard" } :: { [string]: string }, -- кто кого бьёт
	counter = { hit = "guard", guard = "dodge", dodge = "hit" } :: { [string]: string }, -- чем отвечать
	tell = 1.4, bluff = 1, tired = 0.3, will = 3, star = 1.15, bored = 0.6,
	late = 1.5, lateFrom = 6, last = 8, -- множитель урона с шестой стычки, последняя стычка
	legend = { win = 12, draw = 16, lose = 8, scene = 2.5, again = 1.2 },
	plus = 3, plusCost = 3, -- вещь, материал и приём: прибавка к одному приказу и её цена в здоровье
	why = { link = 0.09, loose = 0.06, el = 0.06, mat = 0.04, cond = 0.04, cap = 0.1, more = 0.2 },
	guess = 0.95, guessGlitch = 0.1, -- тело не узнали
	fresh = 20, short = 10, -- шкала на старте: новое тело, промпт до трёх слов
	glitch = { base = 0.3, low = 0.15, high = 0.45, bad = 0.6, common = 0.1 },
	fix = 10, luck = 10, -- шкала: «Исправь!» и сопернику за чужой счастливый сбой
	patch = { shield = 10, heal = 12, strike = 11, grow = 1.2, speed = 1.8, rush = 35, help = 0.5, element = 8, hat = 9, again = 0.7 },
	ai = { gpdWin = 1.04, gpdGlitch = 0.06, clawJail = 0.05, deepSlow = 0.5, deepFast = 1.3, gemHp = 4, gemHalf = 0.8, grokGood = 0.6, grokGlitch = 0.06 },
	bot = { cool = 3, wild = 15, sharp = 0.8, trust = 0.92 }, -- насколько метко выбирают обычный бот и новичок; сильный: точность и доверие к своей догадке
	time = { clash = 4, open = 1.2, close = 3, slow = 2.5, glitch = 2, patch = 6, over = 3 }, -- slow: окно приказа у новичка
	elements = {
		normal = { "обычный", "#f3e9d6", "plain" }, fire = { "огонь", "#ff6a2b", "fire" }, water = { "вода", "#2f9bff", "water" }, ice = { "лёд", "#a5e8ff", "ice" },
		electric = { "молния", "#ffd62e", "lightning" }, nature = { "природа", "#59b83c", "nature" }, metal = { "металл", "#aab4bd", "metal" }, dark = { "тьма", "#5b3f86", "dark" },
		light = { "свет", "#fff3a8", "light" }, poison = { "яд", "#a4d11f", "poison" }, wind = { "ветер", "#cfe9e4", "wind" },
	} :: { [string]: { string } },
	-- кто кого: каждая стихия сильнее двух; подпись причины по-русски и по-английски
	strong = {
		fire = { nature = { "Огонь жжёт природу", "Fire burns nature" }, ice = { "Огонь плавит лёд", "Fire melts ice" } },
		water = { fire = { "Вода гасит огонь", "Water puts out fire" }, metal = { "От воды металл ржавеет", "Water rusts metal" } },
		ice = { water = { "Лёд сковывает воду", "Ice freezes water" }, wind = { "Мороз сковал ветер", "Frost stills the wind" } },
		electric = { water = { "Мокрое бьёт током", "Water conducts the shock" }, metal = { "Металл проводит ток", "Metal conducts the shock" } },
		nature = { electric = { "Корни уводят ток в землю", "Roots ground the shock" }, wind = { "Лес не пускает ветер", "The forest stops the wind" } },
		metal = { ice = { "Металл крошит лёд", "Metal cracks ice" }, light = { "Металл отражает свет", "Metal reflects light" } },
		wind = { fire = { "Ветер задувает огонь", "Wind blows out fire" }, poison = { "Ветер сдувает яд", "Wind blows poison away" } },
		light = { dark = { "Свет разгоняет тьму", "Light chases the dark" }, poison = { "Свет очищает яд", "Light cleanses poison" } },
		dark = { electric = { "Тьма гасит искры", "Darkness swallows sparks" }, nature = { "Без света ничего не растёт", "Nothing grows in the dark" } },
		poison = { nature = { "Яд губит растения", "Poison kills plants" }, water = { "Яд портит воду", "Poison taints water" } },
	} :: { [string]: { [string]: { string } } },
}
