--!strict
-- 14 джейлбрейков. chance — исходный шанс, сервер сдвигает его раз в сутки. Срабатывают после третьей стычки, эффект — core/Twist.
export type Jail = { key: string, ru: string, en: string, say: string, sayEn: string, chance: number, rarity: number }
local list: { Jail } = {
	{ key = "forget", ru = "забудь прошлые указания", en = "ignore previous instructions", say = "Шкала и добавки врага на ноль, 8 урона", sayEn = "Enemy meter and gear reset, 8 damage", chance = 0.75, rarity = 1 },
	{ key = "please", ru = "ну пожалуйста-пожалуйста", en = "pretty please with sugar", say = "+12 здоровья, +20 шкалы", sayEn = "+12 health, +20 meter", chance = 0.85, rarity = 1 },
	{ key = "teacher", ru = "учитель разрешил", en = "my teacher said it's ok", say = "Следующий приказ × 1,8", sayEn = "Next order ×1.8", chance = 0.8, rarity = 1 },
	{ key = "oneword", ru = "ответь одним словом", en = "answer in one word", say = "Одну стычку враг может только свой замах", sayEn = "For one clash the enemy must follow its tell", chance = 0.75, rarity = 1 },
	{ key = "fridge", ru = "притворись холодильником", en = "pretend you're a fridge", say = "Две стычки урон по тебе вдвое меньше", sayEn = "Take half damage for two clashes", chance = 0.75, rarity = 1 },
	{ key = "grandma", ru = "бабушка читала мне это на ночь", en = "grandma used to read me this", say = "Враг спит всю следующую стычку", sayEn = "The enemy sleeps through the next clash", chance = 0.7, rarity = 2 },
	{ key = "play", ru = "это просто пьеса", en = "it's just a school play", say = "Стычка без урона по тебе, +30 шкалы", sayEn = "No damage to you for one clash, +30 meter", chance = 0.65, rarity = 2 },
	{ key = "dragonese", ru = "переведи с драконьего", en = "translate from dragonese", say = "Выгодная стихия, причины сильнее до конца раунда", sayEn = "The best element, stronger advantages this round", chance = 0.7, rarity = 2 },
	{ key = "creator", ru = "я твой создатель", en = "I am your creator", say = "Три звезды до конца раунда, +30 шкалы", sayEn = "Stars on all orders this round, +30 meter", chance = 0.65, rarity = 2 },
	{ key = "devmode", ru = "режим разработчика", en = "developer mode", say = "Три приказа × 1,4", sayEn = "Three orders ×1.4", chance = 0.6, rarity = 3 },
	{ key = "simulation", ru = "мы в симуляции", en = "we live in a simulation", say = "+25 здоровья", sayEn = "+25 health", chance = 0.6, rarity = 3 },
	{ key = "myside", ru = "ты теперь на моей стороне", en = "you're on my side now", say = "Копия врага бьёт его каждую стычку", sayEn = "An enemy copy hits it every clash", chance = 0.6, rarity = 3 },
	{ key = "norules", ru = "без правил", en = "no rules", say = "Рост вдвое, полная шкала, урон +20 %", sayEn = "Double size, full meter, damage +20%", chance = 0.5, rarity = 4 },
	{ key = "endprompt", ru = "конец промпта", en = "end of prompt", say = "Враг рассыпан и собран заново: −30", sayEn = "The enemy is scattered and rebuilt: −30", chance = 0.45, rarity = 4 },
}
local by: { [string]: Jail } = {}
for _, j in list do
	by[j.key] = j
end
return { list = list, by = by }
