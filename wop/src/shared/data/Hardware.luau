--!strict
-- Каталог железа для базы. Цены в токенах, tf — вычисления, watts — сколько тянет, heat — сколько греет.
-- У питания supply — сколько даёт, у охлаждения cool — сколько жара уносит. fame — слава, mount — как висит (Places.mount).
-- Ступень вычислителя: цена ×2,6, вычисления ×2,2, свет и жар ×1,6. Питание и охлаждение ступени k тянут этаж вычислителей своей ступени.
export type Item = {
	id: string, kind: string, tier: number, model: string, price: number, name: string, about: string,
	tf: number, watts: number, heat: number, supply: number, cool: number, fame: number, mount: string,
}

local list: { Item } = {}
local byId: { [string]: Item } = {}

local function nice(v: number): number
	local p = 10 ^ math.max(0, math.floor(math.log10(v)) - 1)
	return math.round(v / p) * p
end
local function add(id: string, kind: string, tier: number, price: number, name: string, about: string, more: { [string]: any })
	local it = { id = id, kind = kind, tier = tier, model = id, price = price, name = name, about = about, tf = 0, watts = 0, heat = 0, supply = 0, cool = 0, fame = 0, mount = "floor" } :: any
	for k, v in more do
		it[k] = v
	end
	table.insert(list, it)
	byId[id] = it
end

local COMPUTE = {
	{ "c_laptop", "Старый ноутбук", "Гудит, но думает" },
	{ "c_tower", "Системный блок", "Нашли у мусорки. Почти новый" },
	{ "c_gaming", "Игровой ПК", "С подсветкой считает быстрее. Наверное" },
	{ "c_mine", "Ферма из 6 видеокарт", "Раньше искала монеты, теперь смысл" },
	{ "c_consoles", "Полка приставок", "Девять приставок делают вид, что они сервер" },
	{ "c_half", "Малая стойка", "Первая настоящая стойка" },
	{ "c_rack", "Серверная стойка", "Огоньков больше, чем у ёлки" },
	{ "c_blade", "Блейд-шкаф", "Тридцать тонких серверов в одном шкафу" },
	{ "c_liquid", "Стойка с водой", "Вода бежит, градусы нет" },
	{ "c_oil", "Масляный бак", "Видеокарты плавают и счастливы" },
	{ "c_cryo", "Криокапсула", "Холоднее, чем ответ «как языковая модель»" },
	{ "c_monolith", "Кремниевый монолит", "Никто не знает, как он работает. Но работает" },
}
for i, c in COMPUTE do
	add(c[1], "compute", i, nice(150 * 2.6 ^ (i - 1)), c[2], c[3], { tf = nice(5 * 2.2 ^ (i - 1)), watts = nice(60 * 1.6 ^ (i - 1)), heat = nice(40 * 1.6 ^ (i - 1)) })
end

-- до какой ступени вычислителей хватает на целый этаж (6 мест)
local REACH = { 2, 4, 7, 10, 12 }
local COST = { 90, 1200, 9000, 120000, 1600000 }
local POWER = {
	{ "w_strip", "Удлинитель", "В него включён ещё один удлинитель" },
	{ "w_panel", "Щиток", "Третий рубильник не трогать" },
	{ "w_gen", "Генератор", "Рычит на соседей" },
	{ "w_solar", "Солнечные панели", "Работают даже ночью: рядом неон" },
	{ "w_reactor", "Маленький реактор", "Совсем маленький. Честно" },
}
local COOL = {
	{ "k_fan", "Вентилятор", "Гоняет тёплый воздух по кругу" },
	{ "k_ac", "Кондиционер", "Капает соседу на крышу" },
	{ "k_radiator", "Радиатор с помпой", "Булькает по делу" },
	{ "k_chiller", "Чиллер", "Ледяная вода по трубам" },
	{ "k_cryo", "Криобашня", "Не лизать" },
}
for i = 1, 5 do
	local top = REACH[i] - 1
	add(POWER[i][1], "power", i, COST[i], POWER[i][2], POWER[i][3], { supply = nice(60 * 1.6 ^ top * 6.6) })
	add(COOL[i][1], "cool", i, COST[i], COOL[i][2], COOL[i][3], { cool = nice(40 * 1.6 ^ top * 6.6) })
end

for i, d in {
	{ "d_poster", "Плакат турнира", "Суббота, 20:00", 60, "wall" },
	{ "d_plant", "Растение", "Единственное живое на базе", 90 },
	{ "d_lava", "Лава-лампа", "Генератор случайных чисел", 140 },
	{ "d_gnome", "Гном", "Следит за тобой. По-доброму", 220 },
	{ "d_rug", "Ковёр", "Собирает комнату", 340, "rug" },
	{ "d_fridge", "Мини-холодильник", "Энергетики и один огурец", 520 },
	{ "d_sofa", "Диван", "Здесь родился лучший промпт", 800 },
	{ "d_tree", "Ёлка из кабелей", "Наряжена до весны", 1300 },
	{ "d_neon", "Неон", "Видно с соседней крыши", 2100, "wall" },
	{ "d_vending", "Автомат", "Берёт токены, отдаёт хруст", 3600 },
	{ "d_cups", "Полка кубков", "Один кубок свой, остальные скоро", 6500 },
	{ "d_disco", "Диско-шар", "Серверная превращается в клуб", 12000, "ceiling" },
	{ "d_crab", "Аквариум с крабом", "Краб судит твой код", 28000 },
	{ "d_bust", "Золотой бюст ИИ", "Скромно", 90000 },
} :: { { any } } do
	add(d[1], "decor", i, d[4], d[2], d[3], { fame = nice(2 * 1.45 ^ (i - 1)), mount = d[5] or "floor" })
end

return {
	list = list, byId = byId,
	free = { watts = 260, cool = 170 }, -- розетка и открытая стена: первым вычислителям хватает без покупок
}
