--!strict
-- Слова недели: восемь на неделю, меняются в понедельник в полночь по UTC, расписаны на двенадцать недель и дальше идут по кругу.
-- Все слова уже есть в словаре, key — имя слова там (Words.keys): за него звёзды. Повторов нет, проверяет tests/Marks.spec.
export type Word = { key: string, ru: string, en: string }
export type Week = { name: string, words: { Word } }
local FIRST = 2974 -- Economy.week недели с 28 декабря 2026 года: с неё начинается список
local text = [[
Неделя кухни: пельмень=пельмен dumpling, борщ=борщ soup, банан banana, пицца=пицц pizza, арбуз watermelon, сыр cheese, пончик donut, торт cake
Неделя моря: акула=акул shark, осьминог=кракен octopus, краб crab, кит whale, пират pirate, дельфин dolphin, медуза=медуз jellyfish, русалка=русалк mermaid
Деревенская неделя: гусь=гус goose, корова=коров cow, петух=кур rooster, свинья=свин pig, коза=коз goat, лошадь=лошад horse, утка=утк duck, трактор tractor
Домашняя неделя: пылесос vacuum, холодильник fridge, тостер toaster, унитаз toilet, подушка=подушк pillow, чайник teapot, телевизор tv, носок sock
Сказочная неделя: дракон dragon, единорог unicorn, ведьма=ведьм witch, рыцарь=рыцар knight, принцесса=королев princess, тролль=тролл troll, волшебник=маг wizard, гном gnome
Школьная неделя: учитель=учител teacher, рюкзак backpack, карандаш pencil, книга=книг book, сова=сов owl, ученик=школьник student, автобус bus, хомяк hamster
Лесная неделя: медведь=медвед bear, волк wolf, лиса=лис fox, ёж hedgehog, заяц=кролик rabbit, белка=белк squirrel, олень=олен deer, енот raccoon
Неделя мелочи: муха fly, паук spider, пчела=пчел bee, мышь=мыш mouse, улитка=улитк snail, таракан=жук cockroach, муравей=мурав ant, лягушка=лягуш frog
Космическая неделя: робот robot, космонавт astronaut, ракета=ракет rocket, луна=лун moon, инопланетянин=пришелец alien, планета=планет planet, метеорит meteor, звезда=звезд star
Рабочая неделя: повар chef, клоун clown, ниндзя=ниндз ninja, пожарный=пожарн firefighter, доктор=врач doctor, полицейский=полиц policeman, строитель=строител builder, ковбой=ковбо cowboy
Неделя джунглей: лев lion, тигр tiger, обезьяна=обезьян monkey, слон elephant, жираф giraffe, крокодил crocodile, попугай=попуга parrot, змея snake
Страшная неделя: зомби zombie, вампир vampire, призрак ghost, скелет skeleton, мумия=муми mummy, монстр monster, тыква=тыкв pumpkin, демон demon
]]

local list: { Week } = {}
for name: any, rest: any in text:gmatch("([^\n]+): ([^\n]+)") do
	local words: { Word } = {}
	for ru: any, en: any in rest:gmatch("(%S+) (%a+)") do
		local parts = ru:split("=")
		table.insert(words, { key = parts[2] or parts[1], ru = parts[1], en = en })
	end
	table.insert(list, { name = name, words = words })
end

-- Слова недели номер week (Economy.week). Чистая функция.
local function at(week: number): Week
	return list[(week - FIRST) % #list + 1]
end

return { list = list, at = at, first = FIRST }
