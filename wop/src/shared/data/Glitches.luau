--!strict
-- 36 сбоев. Выпадают после второй стычки, действуют в третьей и четвёртой. Правила — docs/FIGHT.md, поля эффекта читают core/Fight и core/Clash.
-- side: bad, good, all (общий). say — подпись на экране: что плохо и что хорошо. look — как меняется вид бойца (поля Rig) или имя сценки.
-- Эффект: chip — обычный урон свой, chipIn — по себе; mul — множитель приказа; add — прибавка к победному приказу; own — урон себе за приказ;
-- at — множитель по стычкам; only — разрешён один приказ; ban — приказ закрыт; keep — бот нажмёт «Пусть!».
type Orders = { hit: number?, guard: number?, dodge: number? }
export type Glitch = {
	key: string, side: string, ru: string, en: string, say: string, sayEn: string, look: any,
	chip: number?, chipIn: number?, mul: Orders?, add: Orders?, own: Orders?, at: { [number]: number }?, only: { [number]: string }?, ban: string?,
	hp: number?, meter: number?, heal: number?, drain: number?, swap: boolean?, hide: boolean?, quiet: number?, noPlus: boolean?, half: number?, taken: number?,
	wall: boolean?, eye: number?, green: number?, stars: boolean?, rewind: boolean?, blind: boolean?, lava: number?, trade: boolean?, all: number?, call: number?, keep: boolean?,
}
local list: { Glitch } = {
	{ key = "toaster", side = "bad", ru = "Голова-тостер", en = "Toaster head", say = "Обычные удары слабее, победный «Бей» +6", sayEn = "Weaker jabs, winning Hit +6", look = { headless = "toaster" }, chip = 0.75, add = { hit = 6 }, keep = true },
	{ key = "baguette", side = "bad", ru = "Меч-батон", en = "Baguette sword", say = "«Бей» слабее, «Закройся» лечит 6", sayEn = "Hit is weaker, Guard heals 6", look = { hand = "baguette" }, mul = { hit = 0.7 }, heal = 6, keep = true },
	{ key = "hug", side = "bad", ru = "Обнимашки", en = "Free hugs", say = "«Бей» не ранит, но снимает врагу 20 шкалы", sayEn = "Hit does no damage but drains 20 meter", look = { clip = "hug" }, mul = { hit = 0 }, drain = 20 },
	{ key = "turncoat", side = "bad", ru = "За кого я?", en = "Whose side am I on?", say = "«Бей» и «Обойди» ранят себя, «Закройся» +6", sayEn = "Hit and Dodge hurt yourself, Guard +6", look = { clip = "taunt" }, own = { hit = 4, dodge = 4 }, add = { guard = 6 } },
	{ key = "borscht", side = "bad", ru = "Рецепт борща", en = "Soup recipe", say = "Одну стычку без обычных ударов, +6 здоровья, +20 шкалы", sayEn = "No jabs for one clash, +6 health, +20 meter", look = { fx = "beets" }, quiet = 3, hp = 6, meter = 20, keep = true },
	{ key = "reroute", side = "bad", ru = "Маршрут перестроен", en = "Rerouting", say = "«Бей» и «Обойди» поменялись местами", sayEn = "Hit and Dodge swapped places", look = { back = true }, swap = true, keep = true },
	{ key = "refuse", side = "bad", ru = "Как языковая модель…", en = "As a language model…", say = "«Бей» закрыт, «Закройся» +30 %", sayEn = "Hit is locked, Guard +30%", look = { sign = "refuse" }, ban = "hit", mul = { guard = 1.3 } },
	{ key = "afteryou", side = "bad", ru = "После вас", en = "After you", say = "−6 здоровья, победный приказ +6", sayEn = "−6 health, winning order +6", look = { clip = "taunt" }, hp = -6, add = { hit = 6, guard = 6, dodge = 6 }, keep = true },
	{ key = "legs", side = "bad", ru = "Разные ноги", en = "Odd legs", say = "«Обойди» слабее, «Бей» +15 %", sayEn = "Dodge is weaker, Hit +15%", look = { limp = true }, mul = { dodge = 0.6, hit = 1.15 }, keep = true },
	{ key = "lag", side = "bad", ru = "Лаг", en = "Lag", say = "Сейчас слабее, потом в полтора раза сильнее", sayEn = "Weaker now, much stronger next", look = { fx = "lag" }, at = { [3] = 0.7, [4] = 1.4 }, keep = true },
	{ key = "hiccup", side = "bad", ru = "Икота", en = "Hiccups", say = "Обычные удары слабее, замах скрыт", sayEn = "Weaker jabs, your tell is hidden", look = { fx = "hiccup" }, chip = 0.75, hide = true, keep = true },
	{ key = "zip", side = "bad", ru = "Сжатие файла", en = "Zipped", say = "Урон слабее, «Обойди» +30 %", sayEn = "Less damage, Dodge +30%", look = { scale = 0.5 }, all = 0.85, mul = { dodge = 1.3 } },
	{ key = "thinking", side = "bad", ru = "Думаю…", en = "Thinking…", say = "Сейчас только «Закройся», потом × 1,5", sayEn = "Only Guard now, then ×1.5", look = { fx = "loading" }, only = { [3] = "guard" }, at = { [4] = 1.5 } },
	{ key = "ateprompt", side = "bad", ru = "Съел промпт", en = "Ate the prompt", say = "Вещь не помогает, +6 здоровья", sayEn = "Gear stops helping, +6 health", look = { fx = "chew" }, noPlus = true, hp = 6, keep = true },

	{ key = "thirdhand", side = "good", ru = "Третья рука", en = "Third arm", say = "«Бей» +30 %", sayEn = "Hit +30%", look = { back = "hammer" }, mul = { hit = 1.3 } },
	{ key = "double", side = "good", ru = "Двойник", en = "Double", say = "Один проигрыш смягчён", sayEn = "One loss is softened", look = { fx = "twin" }, half = 0.6 },
	{ key = "giant", side = "good", ru = "Великан", en = "Giant", say = "Урон +20 %, получает +10 %", sayEn = "Damage +20%, takes +10%", look = { scale = 1.6 }, all = 1.2, chip = 1.1, taken = 1.1 },
	{ key = "ghosting", side = "good", ru = "Сквозь стену", en = "No clip", say = "Первый «Бей» врага пройдёт мимо", sayEn = "The first enemy Hit misses", look = { fx = "ghost" }, wall = true },
	{ key = "bossmode", side = "good", ru = "Проснулся босс", en = "Boss mode", say = "+30 шкалы", sayEn = "+30 meter", look = { mood = "angry", eyes = "red" }, meter = 30 },
	{ key = "goldskin", side = "good", ru = "Золотая кожа", en = "Gold skin", say = "Обычные удары по нему слабее", sayEn = "Jabs barely hurt", look = { mat = "gold" }, chipIn = 0.7 },
	{ key = "thirdeye", side = "good", ru = "Третий глаз", en = "Third eye", say = "Враг против замаха ещё слабее", sayEn = "Enemy bluffs are weaker", look = { eyes = 3 }, eye = 0.7 },
	{ key = "turbo", side = "good", ru = "Турбо", en = "Turbo", say = "«Обойди» +30 %", sayEn = "Dodge +30%", look = { fx = "heels" }, mul = { dodge = 1.3 } },
	{ key = "ducks", side = "good", ru = "Уточки", en = "Rubber ducks", say = "Обычные удары немного сильнее", sayEn = "Jabs hit a bit harder", look = { fx = "ducks" }, chip = 1.2 },
	{ key = "minusminus", side = "good", ru = "Минус на минус", en = "Double negative", say = "После первого проигрыша лечится на 6", sayEn = "The first loss heals back 6", look = { fx = "green" }, green = 6 },
	{ key = "copies", side = "good", ru = "Спам-копии", en = "Spam copies", say = "Враг не видит замаха", sayEn = "Your tell is hidden", look = { fx = "copies" }, hide = true },
	{ key = "memory", side = "good", ru = "Воспоминание", en = "Flashback", say = "Звезда на всех приказах", sayEn = "A star on every order", look = { fx = "echo" }, stars = true },

	{ key = "notexture", side = "all", ru = "Нет текстуры", en = "Missing texture", say = "Замахи скрыты у обоих", sayEn = "Both tells are hidden", look = { fx = "checker" }, hide = true },
	{ key = "upside", side = "all", ru = "Вверх ногами", en = "Upside down", say = "«Обойди» +30 % у обоих", sayEn = "Dodge +30% for both", look = { fx = "flip" }, mul = { dodge = 1.3 } },
	{ key = "rewind", side = "all", ru = "Время назад", en = "Rewind", say = "Вторая стычка отменена", sayEn = "Clash two never happened", look = { fx = "rewind" }, rewind = true },
	{ key = "zerog", side = "all", ru = "Нет тяжести", en = "Zero gravity", say = "«Бей» слабее у обоих", sayEn = "Hit is weaker for both", look = { fx = "float" }, mul = { hit = 0.7 } },
	{ key = "loading", side = "all", ru = "Загрузка 99 %", en = "Loading 99%", say = "Стычка без приказов, обоим +10 шкалы", sayEn = "One clash with no orders, +10 meter each", look = { fx = "bar" }, meter = 10 },
	{ key = "ad", side = "all", ru = "Реклама", en = "Ad break", say = "Здоровье не видно, обычных ударов нет", sayEn = "Health is hidden, no jabs", look = { fx = "ad" }, blind = true, chip = 0 },
	{ key = "lava", side = "all", ru = "Пол — лава", en = "The floor is lava", say = "Проиграл стычку — ещё −5", sayEn = "Lose a clash, lose 5 more", look = { fx = "lava" }, lava = 5 },
	{ key = "trade", side = "all", ru = "Обмен стихиями", en = "Element swap", say = "Стихии поменялись местами", sayEn = "Elements traded places", look = { fx = "swap" }, trade = true },
	{ key = "physics", side = "all", ru = "Двойная физика", en = "Double physics", say = "Весь урон +25 %", sayEn = "All damage +25%", look = { fx = "ragdoll" }, all = 1.25, chip = 1.2 },
	{ key = "crowd", side = "all", ru = "Толпа зациклилась", en = "Crowd on loop", say = "Приказ, который кричит толпа, +30 %", sayEn = "The order the crowd chants gets +30%", look = { fx = "chant" }, call = 1.3 },
}
local by: { [string]: Glitch } = {}
for _, g in list do
	by[g.key] = g
end
return { list = list, by = by }
