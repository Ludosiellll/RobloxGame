--!strict
-- Подходит ли промпт под условие: «две еды», «без огня», «все слова на одну букву». Одни и те же проверки у задания дня, турнира и слабостей босса.
local Lexicon = require("./Lexicon") :: any
local Rules = require("./Rules") :: any
local Text = require("./Text")

export type Ask = {
	most: number?, least: number?, exact: number?, -- слов без предлогов
	group: string?, both: string?, -- есть слово из группы; из второй группы тоже
	any: { string }?, -- хотя бы одно слово из любой группы или стихии
	none: { string }?, -- ни одного слова из этих групп и стихий
	el: string?, plain: boolean?, -- нужная стихия; никаких стихий
	short: number?, long: number?, -- все слова не длиннее; хотя бы одно не короче
	same: boolean?, -- все слова на одну букву
	without: string?, -- без этой буквы (кириллица и латиница разом)
	giant: boolean?, tiny: boolean?,
}

local Ask = {}

-- основы слов; короткая основа не ловит длинное чужое слово: «кот» не «котлета»
local GROUPS: { [string]: { string } } = {}
local function group(name: string, list: string)
	local out = {}
	for w in list:gmatch("%S+") do
		table.insert(out, w)
	end
	GROUPS[name] = out
end
group("food", "пицц бургер шаурм блин борщ суп каш пельмен вареник котлет сосиск колбас сыр хлеб батон булк булочк пирог пирож торт кекс печень конфет шоколад морожен пончик зефир вафл сахар мед яблок груш банан апельсин мандарин лимон арбуз дын клубник вишн виноград ананас персик огур помидор томат картош картоф пюре морков капуст лук чеснок тыкв кабач свекл редис гриб перец кукуруз рис оливье салат селедк икр яйц яиц омлет яичниц молок кефир йогурт творог сметан масл чай кофе кола компот суши ролл лапш макарон спагет чипс попкорн орех семечк майонез кетчуп горчиц соус хот наггетс шашлык мясо мясн бекон ветчин бутерброд сэндвич жвачк варень холодец шпрот pizza burger taco soup borscht dumpling sausage cheese bread bun pie cake cupcake cookie candy chocolate donut doughnut waffle sugar honey apple pear banana orange lemon melon watermelon strawberry cherry grape pineapple peach cucumber tomato potato carrot cabbage onion garlic pumpkin mushroom pepper corn rice salad egg omelet milk yogurt butter tea coffee cola sushi noodle pasta spaghetti chip popcorn nut mayo ketchup mustard sauce hotdog nugget kebab meat steak bacon ham sandwich toast gum jam pickle pancake muffin icecream")
group("kitchen", "холодильник тостер чайник кружк микроволнов сковород кастрюл тарелк вилк ложк половник плит печк блендер миксер терк скалк мясорубк самовар духовк стакан чашк открывашк fridge refrigerator toaster kettle mug microwave pan pot plate fork spoon ladle stove oven blender mixer grater rolling cup glass samovar")
group("animal", "кот котик кошк котен котят киск собак собач пес псин щен такс корги волк волч лис медвед медвеж мишк панд заяц зайц заюш кролик мыш крыс хомяк белк еж ежик лев льв тигр пантер конь кон лошад корова коров бык свин поросен овц баран коз козел слон жираф бегемот носорог обезьян горилл кенгур енот барсук бобр выдр крот олен лос верблюд утк уточк гус кур курин петух пингвин сов ворон голуб попуга чайк орел акул кит дельфин осьминог краб рыб карп щук крокодил ящериц черепах змея змей лягушк жаб улитк паук пчел мух муравь жук бабочк комар динозавр капибар хорек рысь ламa лама cat kitten kitty dog puppy corgi wolf fox bear panda rabbit bunny mouse rat hamster squirrel hedgehog lion tiger horse cow bull pig sheep goat elephant giraffe hippo rhino monkey gorilla kangaroo raccoon badger beaver otter mole deer moose camel duck goose chicken rooster penguin owl raven crow pigeon parrot seagull eagle shark whale dolphin octopus crab fish crocodile lizard turtle snake frog toad snail spider bee fly ant beetle butterfly mosquito dinosaur capybara ferret llama")
group("small", "мыш хомяк белк ежик муравь мух пчел комар бабочк улитк жук гном гоблин малыш младен микроб атом горошин пуговиц скрепк булавк ключик монет семечк крошк блох таракан mouse hamster squirrel hedgehog ant fly bee mosquito butterfly snail beetle gnome goblin baby germ atom pea button paperclip pin key coin seed crumb flea cockroach tiny mini")
group("sea", "акул кит китен дельфин осьминог кракен краб рыб карп щук медуз креветк русалк пират корабл лодк катер подлодк субмарин якор море морск океан водолаз устриц кальмар морж тюлен селедк shark whale dolphin octopus kraken crab fish jellyfish shrimp mermaid pirate ship boat submarine anchor sea ocean diver oyster squid walrus seal herring")
group("music", "гитар скрипк барабан труб пианин роял балалайк аккордеон баян гармон флейт дудк колокол оркестр микрофон певец певиц певц диджей музык песн песен рэп рэпер рок рокер хор опер волынк саксофон колонк плеер свист дирижер guitar violin drum trumpet piano balalaika accordion flute bell orchestra microphone singer dj music song rap rapper rock rocker choir opera bagpipe saxophone speaker whistle conductor banjo tuba")
group("tool", "молоток молотк отвертк пил пила бензопил дрел гаечн ключ топор лопат грабл ведро ведр швабр метл пылесос веник рулетк гвозд шуруп болт паяльник плоскогуб лом кувалд степлер скотч изолент стремянк hammer screwdriver saw chainsaw drill wrench axe shovel rake bucket mop broom vacuum nail screw bolt solder pliers crowbar stapler tape ladder plunger вантуз")
group("school", "учител школ школьник ученик директор завуч тетрад учебник дневник ручк карандаш линейк циркул глобус доск мел ластик рюкзак портфел звонок двойк контрольн экзамен студент профессор физрук калькулятор teacher school student pupil principal notebook textbook pen pencil ruler compass globe blackboard chalk eraser backpack bell homework exam professor calculator math gym")
group("wheels", "машин автобус трамвай троллейбус поезд электричк велосипед самокат мотоцикл мопед трактор танк грузовик такси тележк скейт ролик коляск экскаватор каток комбайн car bus tram train bike bicycle scooter motorcycle moped tractor tank truck taxi cart skateboard roller stroller excavator bulldozer van")
group("bird", "утк уточк гус кур курин петух пингвин сов ворон голуб попуга чайк орел воробей воробь аист страус павлин индюк фламинго сорок дят фазан duck goose chicken rooster penguin owl raven crow pigeon parrot seagull eagle sparrow stork ostrich peacock turkey flamingo woodpecker bird птиц")
group("job", "повар учител врач доктор пожарн полицейск космонавт строител сантехник электрик водител продавец охранник уборщик дворник фермер почтальон курьер программист бухгалтер парикмахер стоматолог библиотекар судь клоун chef cook teacher doctor firefighter police astronaut builder plumber electrician driver cashier guard janitor farmer postman courier programmer accountant barber dentist librarian judge clown")
group("family", "бабушк бабул дедушк дед мама мам папа пап брат сестр тет дяд внук теща тещ свекров племянник grandma grandmother grandfather granny grandpa mom mother dad father brother sister aunt uncle grandson nephew")
group("home", "диван кроват подушк одеял шкаф стул табурет кресл стол ламп торшер ковер ковр зеркал часы будильник унитаз ванн душ телевизор пылесос утюг стирал тапок тапк носок носк дверь дверн окно батаре обогреват вентилятор sofa couch bed pillow blanket closet wardrobe chair stool armchair table lamp carpet rug mirror clock alarm toilet bath shower tv television vacuum iron washing slipper sock door window radiator heater fan")
group("cloth", "шапк шляп носок носк тапок тапк ботин сапог валенк кроссов туфл куртк шуб пальт плащ штан джинс юбк плать рубашк футболк свитер шарф варежк перчатк галстук трус пижам халат hat cap sock slipper boot shoe sneaker jacket coat cape pants jeans skirt dress shirt sweater scarf mitten glove tie underwear pajama robe")
group("weapon", "меч мечом мечами сабл топор копь лук пушк пистолет автомат ружь винтовк дубин булав молот кинжал нож бомб гранат ракет лазер бластер арбалет танк катан sword saber axe spear bow cannon gun pistol rifle club mace hammer dagger knife bomb grenade rocket laser blaster crossbow tank katana nunchuck")
group("tech", "робот компьютер ноутбук телефон смартфон дрон принтер роутер сервер флешк клавиатур монитор джойстик киборг дискет антивирус робопылесос robot computer laptop phone smartphone drone printer router server keyboard monitor joystick cyborg floppy antivirus console android")
group("plant", "кактус дерев дерево куст цвет роза роз ромашк подсолнух елк ель дуб берез трав одуванч лопух крапив фикус пальм бамбук мох капуст тыкв cactus tree bush flower rose daisy sunflower fir oak birch grass dandelion nettle palm bamboo moss fern")
group("giant", "гигант огромн больш громадн мега гига великан исполин титан giant huge big mega giga enormous titan colossal")
group("tiny", "маленьк крошечн крохотн мини микро мелк карман карлик малюсеньк tiny small little mini micro pocket dwarf")
group("sleepy", "сонн спящ сон ленив устал подушк одеял кроват колыбельн пижам sleepy sleeping lazy tired pillow blanket bed lullaby pajama dream nap")
group("soft", "подушк одеял плюшев мягк пушист ват зефир котен облак пух тапк диван pillow blanket plush soft fluffy cotton marshmallow kitten cloud slipper couch teddy")
group("polite", "вежлив добр милый мил спасиб пожалуйст извин влюблен ласков polite kind nice sweet thanks thank please sorry gentle love lovely")
group("cold", "снег снеж снегов лед ледян мороз морожен холод зим айсберг сосульк пингвин морж snow snowman ice icy frost frozen cold winter iceberg icicle penguin walrus")

local NOT = Text.set("котел котла котлом котлы коньяк маслина сонет мила медь меди медик дедлайн мамонт папка папки папку рисунок лукав сырой сырая сырое сырые часовой плита плитка трубка трубач конец конус рокот")
local INTO = { ["o"] = "о", ["о"] = "o", ["a"] = "а", ["а"] = "a", ["e"] = "е", ["е"] = "e" }
local ELEMENT = Text.set("fire water ice electric nature metal dark light poison wind")

local function near(w: string, stem: string): boolean
	if w == stem then
		return true
	elseif not Text.starts(w, stem) or NOT[w] then
		return false
	end
	local n = Text.len(stem)
	local rest = Text.len(w) - n
	return if Text.latin(w) then rest <= 2 or n >= 5 and rest <= 4 elseif n <= 3 then rest <= 2 elseif n == 4 then rest <= 4 else rest <= 6
end

function Ask.word(w: string, name: string): boolean
	if ELEMENT[name] then
		return Rules.elementOfWord(w) == name
	end
	for _, stem in GROUPS[name] or error(`нет группы слов {name}`) do
		if near(w, stem) then
			return true
		end
	end
	return false
end
local function has(ws: { string }, name: string): boolean
	for _, w in ws do
		if Ask.word(w, name) then
			return true
		end
	end
	return false
end

-- стихия есть и у самого слова: «дракон» — это огонь
local function own(text: string): string?
	local ok, main = pcall(function()
		return Lexicon.parse(text).main
	end)
	local el = if ok and main then main.element else nil
	return if el == "normal" then nil else el
end

function Ask.fits(a: Ask, text: string): boolean
	local ws = Text.words(text)
	if #ws == 0 or a.most and #ws > a.most or a.least and #ws < a.least or a.exact and #ws ~= a.exact then
		return false
	end
	if a.group and not has(ws, a.group) or a.both and not has(ws, a.both) or a.giant and not has(ws, "giant") or a.tiny and not has(ws, "tiny") then
		return false
	end
	if a.any then
		local ok = false
		for _, name in a.any do
			ok = ok or has(ws, name) or ELEMENT[name] and own(text) == name
		end
		if not ok then
			return false
		end
	end
	for _, name in a.none or {} do
		if has(ws, name) or ELEMENT[name] and own(text) == name then
			return false
		end
	end
	if a.el and not has(ws, a.el) and own(text) ~= a.el then
		return false
	end
	if a.plain and Rules.elementOf(text) then
		return false
	end
	local long, first = false, nil
	for _, w in ws do
		local n = Text.len(w)
		if a.short and n > a.short then
			return false
		end
		long = long or n >= (a.long or 0)
		local head = Text.cut(w, 1)
		if a.same and first and first ~= head then
			return false
		end
		first = first or head
		if a.without and (w:find(a.without, 1, true) or INTO[a.without] and w:find(INTO[a.without], 1, true)) then
			return false
		end
	end
	return (not a.long or long) and (not a.same or #ws >= 2)
end

Ask.groups = GROUPS
return Ask
