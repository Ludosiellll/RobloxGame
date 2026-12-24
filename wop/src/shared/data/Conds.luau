--!strict
-- 24 условия арены, одно на матч: кому лучше (up) и кому хуже (down), по меткам бойцов. good, bad — подписи причин.
export type Cond = { key: string, ru: string, en: string, up: { string }, down: { string }, good: string, bad: string, goodEn: string, badEn: string }
local list: { Cond } = {
	{ key = "rain", ru = "Дождь", en = "Rain", up = { "water", "electric" }, down = { "fire" }, good = "Дождь помогает воде и молнии", bad = "Дождь заливает огонь", goodEn = "Rain helps water and lightning", badEn = "Rain puts out fire" },
	{ key = "ice", ru = "Лёд", en = "Ice", up = { "ice", "bird" }, down = { "wheels" }, good = "На льду легко льдам и птицам", bad = "Колёса скользят по льду", goodEn = "Ice suits frost and birds", badEn = "Wheels slip on ice" },
	{ key = "heat", ru = "Жара", en = "Heat wave", up = { "fire" }, down = { "ice" }, good = "Жара разжигает огонь", bad = "На жаре лёд тает", goodEn = "Heat feeds fire", badEn = "Ice melts in the heat" },
	{ key = "magnet", ru = "Магнитная буря", en = "Magnetic storm", up = { "electric" }, down = { "metal" }, good = "Буря заряжает молнию", bad = "Буря тянет железо", goodEn = "The storm charges lightning", badEn = "The storm drags metal" },
	{ key = "lowgrav", ru = "Малая тяжесть", en = "Low gravity", up = { "flying" }, down = { "heavy" }, good = "Летать стало легко", bad = "Тяжёлому не за что держаться", goodEn = "Flying is easy here", badEn = "Heavy ones lose their footing" },
	{ key = "wind", ru = "Ветер", en = "Strong wind", up = { "wind" }, down = { "paper" }, good = "Ветер своему помогает", bad = "Бумагу уносит ветром", goodEn = "Wind helps its own", badEn = "Paper blows away" },
	{ key = "darkness", ru = "Темнота", en = "Darkness", up = { "dark" }, down = { "light" }, good = "В темноте тьма как дома", bad = "Темнота глотает свет", goodEn = "Darkness feels at home", badEn = "The dark swallows light" },
	{ key = "noon", ru = "Полдень", en = "High noon", up = { "light" }, down = { "dark" }, good = "В полдень свет сильнее", bad = "В полдень теней нет", goodEn = "Light peaks at noon", badEn = "No shadows at noon" },
	{ key = "swamp", ru = "Болото", en = "Swamp", up = { "poison", "snake" }, down = { "wheels" }, good = "Болото родное для яда и змей", bad = "Колёса вязнут в болоте", goodEn = "Poison and snakes love swamps", badEn = "Wheels sink in the swamp" },
	{ key = "jungle", ru = "Джунгли", en = "Jungle", up = { "nature", "animal" }, down = { "tech" }, good = "В джунглях зверям и растениям лучше", bad = "Техника ржавеет в джунглях", goodEn = "Beasts and plants rule the jungle", badEn = "Machines rust in the jungle" },
	{ key = "kitchen", ru = "Кухня", en = "Kitchen", up = { "food" }, down = { "human" }, good = "На кухне еда хозяйка", bad = "Людей с кухни прогоняют", goodEn = "Food rules the kitchen", badEn = "People get kicked out of the kitchen" },
	{ key = "hungry", ru = "Голодная толпа", en = "Hungry crowd", up = { "animal" }, down = { "food" }, good = "Толпа болеет за зверей", bad = "Толпа откусывает от еды", goodEn = "The crowd roots for beasts", badEn = "The crowd takes bites of food" },
	{ key = "building", ru = "Стройка", en = "Building site", up = { "tool" }, down = { "soft" }, good = "На стройке нужен инструмент", bad = "Мягкому на стройке больно", goodEn = "Tools belong on a building site", badEn = "Soft things get hurt here" },
	{ key = "school", ru = "Школа", en = "School", up = { "human" }, down = { "monster" }, good = "В школе люди свои", bad = "Монстров в школу не пускают", goodEn = "People belong at school", badEn = "Monsters aren't allowed at school" },
	{ key = "library", ru = "Библиотека", en = "Library", up = { "small" }, down = { "loud" }, good = "Маленьких в библиотеке не видно", bad = "На громких шикают", goodEn = "Small ones hide between books", badEn = "Loud ones get shushed" },
	{ key = "disco", ru = "Дискотека", en = "Disco", up = { "music" }, down = { "lazy" }, good = "Музыка качает зал", bad = "Ленивых затоптали", goodEn = "Music rocks the floor", badEn = "Lazy ones get stepped on" },
	{ key = "tight", ru = "Теснота", en = "Tight space", up = { "small" }, down = { "giant" }, good = "Маленькому хватает места", bad = "Великану не развернуться", goodEn = "Small ones fit anywhere", badEn = "Giants can't turn around" },
	{ key = "open", ru = "Простор", en = "Open field", up = { "shooter" }, down = { "close" }, good = "На просторе хорошо стрелять", bad = "Ближнему долго бежать", goodEn = "Open fields favour shooters", badEn = "Brawlers have far to run" },
	{ key = "sand", ru = "Песок", en = "Sand", up = { "snake" }, down = { "wheels" }, good = "Змеи скользят по песку", bad = "Колёса буксуют в песке", goodEn = "Snakes glide over sand", badEn = "Wheels spin in sand" },
	{ key = "flood", ru = "Потоп", en = "Flood", up = { "sea" }, down = { "fire" }, good = "Морским потоп в радость", bad = "Потоп гасит огонь", goodEn = "Sea creatures love a flood", badEn = "The flood puts out fire" },
	{ key = "fog", ru = "Туман", en = "Fog", up = { "ghost" }, down = { "shooter" }, good = "Призраку туман помогает", bad = "Стрелок не видит цель", goodEn = "Fog hides ghosts", badEn = "Shooters can't see" },
	{ key = "junkyard", ru = "Свалка", en = "Junkyard", up = { "metal" }, down = { "food" }, good = "На свалке железа полно", bad = "Еда на свалке портится", goodEn = "Plenty of metal at the junkyard", badEn = "Food spoils at the junkyard" },
	{ key = "space", ru = "Космос", en = "Outer space", up = { "robot" }, down = { "animal" }, good = "Роботам не нужен воздух", bad = "Зверям нечем дышать", goodEn = "Robots don't need air", badEn = "Animals can't breathe here" },
	{ key = "castle", ru = "Замок", en = "Castle", up = { "knight", "dragon" }, down = { "tech" }, good = "Рыцарю и дракону замок родной", bad = "В замке нет розеток", goodEn = "Knights and dragons know castles", badEn = "No sockets in the castle" },
}
local by: { [string]: Cond } = {}
for _, c in list do
	by[c.key] = c
end
return { list = list, by = by }
