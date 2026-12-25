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
	-- след победного приёма стихии: v — сила, cost — на сколько процентов слабее урон за каждый такой приём бойца. Порядок действия — core/Effect
	effect = {
		fire = { v = 3, cost = 2.1 }, ice = { v = 0.5, cost = 2.4 }, water = { v = 14, cost = 0.8 }, electric = { v = 0.8, cost = 1.2 }, nature = { v = 0.5, cost = 1.2 },
		metal = { v = 3, cost = 1.8 }, dark = { v = 2, cost = 1.8 }, light = { v = 4, cost = 1.5 }, poison = { v = 2, cost = 1.9 }, wind = { v = 14, cost = 1.1 },
	} :: { [string]: { v: number, cost: number } },
	gift = { volley = 3, edge = 4, cover = 4, lift = 12 }, giftCost = { volley = 4.5, edge = 4.5, cover = 4.5, lift = 3 } :: Table, -- польза вещи в руках и её цена: проценты урона
	why = { link = 0.09, loose = 0.06, el = 0.06, mat = 0.04, cond = 0.04, cap = 0.1, more = 0.2 },
	guess = 0.95, guessGlitch = 0.1, -- тело не узнали
	fresh = 20, short = 10, -- шкала на старте: новое тело, промпт до трёх слов
	glitch = { base = 0.3, low = 0.15, high = 0.45, bad = 0.6, common = 0.1 },
	fix = 10, luck = 10, -- шкала: «Исправь!» и сопернику за чужой счастливый сбой
	patch = { shield = 10, heal = 12, strike = 10, grow = 1.2, speed = 2, rush = 45, help = 0.5, element = 8, hat = 8, again = 0.7, grade = { good = 1.9, ok = 0.9, bad = 0.45, joke = 0.5 } },
	ai = { gpdWin = 1.04, gpdGlitch = 0.06, clawJail = 0.05, deepSlow = 0.5, deepFast = 1.3, gemHp = 4, gemHalf = 0.8, grokGood = 0.6, grokGlitch = 0.06 },
	bot = { cool = 3, wild = 15, sharp = 0.8, trust = 0.92, trick = 0.24, notice = 1, learn = 3 }, -- trick: как часто обычный бот нарочно обманывает замахом; насколько метко выбирают обычный бот и новичок; сильный: точность и доверие к своей догадке
	-- Обман на лестнице. from — с какого lie у врага есть привычка, skill — ум четырнадцатой ступени; full — с какой шкалы час привычки full; whole, hint — как крепнет привычка на ступенях 14–18.
	-- rate — как часто врёт вне привычки, own — в её час (на 14-й и на 48-й ступени); kind — как часто вид обмана тот, какой положен по привычке (на 14-й и с 38-й)
	-- cue — как часто примета выдаёт обман, slip — как часто она бывает у честного замаха (на 8-й и с 38-й); wit — как часто бьёт замеченную манеру (на 8-й и на 48-й)
	lie = {
		from = 0.6, skill = 0.25, whole = 0.119, hint = 0.4, full = 70, rate = 0.27, own = { 0.75, 0.65 }, kind = { 0.8, 0.58 }, cue = 0.93, slip = { 0.05, 0.38 }, wit = { 0.2, 0.5 },
	},
	manner = { free = 1, miss = 0.1, start = { [0] = 0.02, 0.04, 0.15, 0.12, 0.05, 0.12, [16] = 0.1 } :: { [number]: number } }, -- free — вес «жмёт как попало»; start — вес правил до боя: свой замах, ответ, та же, третья, та же пока есть воля; [0] — остальные
	special = 8, -- урон редкого приёма (core/Special)
	time = { clash = 4, open = 1.2, close = 3, slow = 2.5, glitch = 2, patch = 6, over = 3, led = 6 }, -- slow: окно приказа у новичка, led: в стычках, где ждём верную кнопку
	led = 3, -- столько стычек первого боя сервер принимает только верную кнопку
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
