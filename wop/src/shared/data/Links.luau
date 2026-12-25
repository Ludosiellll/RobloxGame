--!strict
-- Связи по смыслу: метка > метка, почему. Метки стоят у тел (Nouns) и слов (Traits). Берётся одна, самая точная: точные блоки важнее общих.
export type Link = { a: string, b: string, ru: string, en: string, w: number, n: number }

-- Точные: конкретный против конкретного
local exact = [[
cat>mouse|Кот ловит мышь|Cats catch mice
cat>fish|Кот стащил рыбу|Cats steal fish
cat>bird|Кот охотится на птиц|Cats hunt birds
cat>cloth|Кот дерёт ткань|Cats shred cloth
dog>cat|Собака гоняет кота|Dogs chase cats
dog>bones|Собака утащила кость|Dogs steal bones
dog>meat|Собака съела мясо|Dogs eat the meat
dog>thief|Собака лает на вора|Dogs bark at thieves
dog>shoe|Собака сгрызла тапок|Dogs chew shoes
mouse>elephant|Слон боится мыши|Elephants fear mice
mouse>cheese|Мышь съела сыр|Mice eat cheese
mouse>computer|Мышь перегрызла провод|Mice chew the wires
bear>honey|Медведь любит мёд|Bears raid the honey
bear>fish|Медведь ловит рыбу|Bears catch fish
bear>fisher|Медведь отобрал улов|Bears steal the catch
wolf>farm|Волк пришёл на ферму|Wolves raid the farm
wolf>granny|Волк съел бабушку|The wolf ate grandma
hunter>mouse|Хищная птица видит мышь|Raptors spot mice
hunter>snake|Орёл бьёт змею с неба|Eagles strike snakes
snake>mouse|Змея глотает мышь|Snakes swallow mice
snake>frog|Змея глотает лягушку|Snakes swallow frogs
frog>bug|Лягушка ловит жука языком|Frogs snap up bugs
bird>worm|Птица клюёт червяка|Birds eat worms
bird>bug|Птица склевала жука|Birds eat bugs
bird>straw|Птицы растащили солому|Birds pick the straw
straw>farm|Пугало стережёт ферму|Scarecrows guard the farm
spider>bug|Паук плетёт сеть|Spiders web up bugs
bug>flower|Жуки сгрызли цветок|Bugs eat the flower
bug>computer|В компьютере завёлся баг|A bug in the computer
bug>elephant|Слона кусают мухи|Flies pester elephants
worm>fruit|Червяк в яблоке|There's a worm in the fruit
shark>fish|Акула быстрее рыбы|Sharks outswim fish
shark>ship|Акула прокусила лодку|Sharks bite through boats
squid>ship|Щупальца топят корабль|Tentacles sink ships
whale>ship|Кит перевернул корабль|Whales flip ships
whale>fish|Кит проглотил рыбу|Whales swallow fish
fisher>fish|Рыбак поймал рыбу|Fishers catch fish
fisher>shark|Рыбак подсёк акулу|Fishers hook sharks
fisher>frog|Лягушка попалась на крючок|Frogs get hooked
honey>bear|Пчёлы жалят медведя|Bees sting bears
ape>fruit|Обезьяна съела фрукт|Apes eat the fruit
ape>tall|Обезьяна залезла наверх|Apes climb up high
prey>veg|Травоядный съел овощ|Grazers eat veggies
farm>plant|Скотина съела траву|Farm animals eat plants
farm>paper|Коза съела бумагу|Goats eat paper
fish>germ|Рыба чистит воду|Fish clean the water
dino>vehicle|Динозавр наступил на машину|Dinos stomp cars
dino>building|Ящер топчет дома|Giant lizards crush buildings
rock>dino|Метеорит погубил динозавров|A space rock ended the dinos
rock>fragile|Камень бьёт хрупкое|Rocks smash fragile things
rock>screen|Камень разбил экран|Rocks crack screens
rock>round|Круглое укатилось с горы|Round things roll off the rocks
flame>straw|Солома горит|Straw burns
flame>paper|Бумага горит|Paper burns
flame>wood|Дерево горит|Wood burns
flame>tree|Дерево горит|Trees burn
flame>furry|Шерсть подпалило|Fur gets singed
flame>cloth|Ткань горит|Cloth burns
hot>frozen|Горячее топит снег|Heat melts snow
hot>slimy|Слизь высохла|Slime dries out
hot>popcorn|Кукуруза лопнула|The corn popped
hot>egg|Яичница готова|Fried eggs, done
cold>hotfood|Еда остыла|The food went cold
cold>reptile|Ящер замёрз и уснул|Cold makes reptiles sleepy
cold>flower|Цветок замёрз|Flowers freeze
liquid>flame|Вода тушит огонь|Water puts out the fire
liquid>hot|Вода остудила горячее|Water cools it down
liquid>computer|Воду пролили на компьютер|Water spilled on the computer
liquid>paper|Бумага размокла|Paper gets soggy
liquid>cat|Кот не любит воду|Cats hate water
liquid>witch|Ведьма боится воды|Water melts witches
drink>computer|Чай пролили на клавиатуру|A drink spilled on the keys
drink>desert|Напоил всю пустыню|A drink for the desert
fireman>flame|Пожарный тушит огонь|Firefighters put out fires
fireman>hot|Пожарный остудил|Firefighters cool it down
fireman>dragon|Пожарный тушит дракона|Firefighters hose the dragon
fireman>cat|Пожарный снял кота с дерева|Firefighters fetch cats from trees
police>thief|Полиция ловит вора|Police catch thieves
police>vehicle|Штраф за парковку|That's a parking ticket
police>pirate|Полиция закрыла пиратов|Police shut down piracy
police>loud|Соседи вызвали полицию|Noise complaint
thief>rich|Вор украл богатство|Thieves take the riches
thief>police|Вор стащил наручники|Thieves pick the handcuffs
pirate>ship|Пират захватил корабль|Pirates board ships
pirate>rich|Пират нашёл сокровище|Pirates find treasure
teacher>pupil|Учитель усмирил ученика|Teachers calm the class
teacher>internet|Учитель отобрал телефон|The teacher took the phone
teacher>loud|Учитель сказал «тихо»|The teacher said quiet
kid>teacher|Ученик довёл учителя|Kids wear out the teacher
kid>toy|Ребёнок сломал игрушку|Kids break toys
kid>sweet|Ребёнок съел сладкое|Kids eat sweets
kid>parent|Ребёнок не даёт спать|Kids never let parents sleep
baby>furniture|Малыш разрисовал мебель|Babies draw on furniture
parent>pupil|Родители узнали про двойку|Parents saw the grades
parent>internet|Выключили интернет|Parents cut the wifi
parent>toy|Игрушки убраны в шкаф|Toys got put away
granny>human|Бабушка накормила до отвала|Grandma feeds you full
granny>pupil|Бабушка проверила уроки|Grandma checked homework
granny>wolf|Бабушка прогнала волка|Grandma chased the wolf
doctor>germ|Врач вылечил вирус|Doctors cure viruses
doctor>zombie|Врач нашёл лекарство|Doctors found the cure
doctor>undead|Врач оживил мертвеца|Doctors revive the undead
germ>human|Человек заболел|People catch the bug
germ>computer|Вирус в компьютере|A virus in the computer
germ>robot|Вирус взломал робота|A virus hacked the robot
soap>germ|Мыло смывает микробов|Soap washes germs away
soap>dirty|Мыло отмыло грязь|Soap cleans the dirt
soap>smelly|Мыло победило запах|Soap beats the smell
cleaner>dirty|Уборка вынесла грязь|Cleaners remove the dirt
cleaner>slimy|Слизь засосало|Slime got sucked up
cleaner>furry|Шерсть засосало|Fur got sucked up
cat>small|Кот поймал мелочь|Cats catch small things
cleaner>small|Мелочь засосало|Small things get sucked in
cleaner>cloth|Носок пропал в стирке|Laundry ate the sock
toilet>paper|Бумагу смыло|Paper gets flushed
toilet>small|Мелкое смыло|Small things get flushed
toilet>fish|Рыбку смыло|The fish got flushed
cook>meat|Повар приготовил мясо|Cooks fry the meat
cook>veg|Повар нарезал овощи|Cooks chop veggies
cook>fish|Повар сделал уху|Cooks make fish soup
cook>farm|Повар пришёл на ферму|Cooks visit the farm
kitchen>meat|Кухня готовит мясо|The kitchen cooks meat
kitchen>veg|Кухня варит овощи|The kitchen boils veggies
kitchen>egg|Яйцо сварилось|The egg got boiled
tears>human|Лук довёл до слёз|Onions make you cry
tears>blood|Чеснок гонит вампира|Garlic scares vampires
tears>cook|Повар плачет от лука|Onions make cooks cry
holy>vampire|Святое жжёт вампира|Holy light burns vampires
holy>undead|Святое гонит нежить|Holy light banishes undead
holy>demon|Святое гонит демона|Holy light banishes demons
holy>ghost|Призрак ушёл в свет|Ghosts go into the light
demon>holy|Демон искушает святого|Demons tempt the holy
star>vampire|Вампир сгорел на солнце|Sunlight burns vampires
star>snowman|Снеговик растаял|Snowmen melt in the sun
star>ghost|Днём призраков не видно|No ghosts in daylight
vampire>human|Вампир пьёт кровь|Vampires drink blood
zombie>wise|Зомби съел мозги|Zombies eat brains
zombie>coder|Зомби съел мозги программиста|Zombies love coder brains
ghost>human|Призрак напугал человека|Ghosts scare people
ghost>building|В доме завелись призраки|The house is haunted
ghost>warrior|Меч проходит сквозь призрака|Swords pass through ghosts
ghost>gun|Пуля проходит сквозь призрака|Bullets pass through ghosts
bones>human|Скелет выпрыгнул из шкафа|Skeleton in the closet
knight>dragon|Рыцарь идёт на дракона|Knights slay dragons
knight>royal|Рыцарь берёт замок|Knights storm the throne
dragon>royal|Дракон украл принцессу|Dragons kidnap royals
dragon>building|Дракон сжёг деревню|Dragons burn villages
dragon>rich|Дракон спит на золоте|Dragons hoard gold
hero>monster|Герой побеждает чудовище|Heroes beat monsters
hero>thief|Герой ловит злодея|Heroes catch crooks
hero>demon|Герой одолел демона|Heroes beat demons
troll>knight|Тролль живёт под мостом|Trolls hold the bridge
troll>star|Тролль довёл стримера|Trolls bait streamers
clown>kid|Клоун напугал детей|Clowns scare kids
clown>royal|Шут высмеял короля|Jesters mock the king
clown>serious|Клоун рассмешил|Clowns crack you up
ninja>royal|Ниндзя пробрался во дворец|Ninjas sneak into palaces
ninja>police|Ниндзя никто не видел|Nobody saw the ninja
ninja>loud|Ниндзя подкрался на шум|Ninjas follow the noise
sly>strong|Хитрость сильнее мускулов|Brains beat brawn
sly>troll|Хитрый обманул великана|Tricksters fool giants
sly>bird|Лиса пробралась в курятник|Foxes raid the coop
sly>warrior|Шпион украл планы|Spies steal the plans
elf>troll|Эльф меткий, тролль большой|Elves can't miss a troll
miner>rock|Шахтёр дробит камень|Miners break rocks
miner>crystal|Шахтёр добыл кристалл|Miners dig up crystals
miner>golem|Шахтёр разобрал голема|Miners chip golems
builder>building|Строитель снёс дом|Builders demolish houses
builder>rock|Строитель пустил камень в дело|Builders use the rock
farmer>veg|Фермер собрал урожай|Farmers harvest veggies
farmer>farm|Фермер загнал скотину|Farmers herd livestock
farmer>plant|Фермер скосил траву|Farmers mow plants
cowboy>horse|Ковбой объездил коня|Cowboys tame horses
cowboy>horned|Ковбой набросил лассо|Cowboys lasso horns
coder>robot|Программист перепрошил робота|Coders reflash robots
coder>ai|Программист переписал ИИ|Coders rewrite the AI
coder>computer|Программист починил компьютер|Coders fix computers
ai>coder|ИИ заменил программиста|AI replaced the coder
ai>pupil|ИИ сделал уроки|AI did the homework
ai>writer|ИИ написал быстрее|AI writes faster
robot>worker|Робот заменил рабочего|Robots took the job
robot>zombie|У робота нет мозгов|Robots have no brains to eat
alien>farm|Пришельцы похитили корову|Aliens abduct cows
alien>human|Пришельцы похитили человека|Aliens abduct people
alien>space|Пришельцы в космосе дома|Aliens own space
space>alien|Космос отправил пришельца домой|Space sent the alien home
star>space|Звезда притянула планету|Stars pull planets in
wolf>loud|Волк воет громче|Wolves howl louder
music>snake|Змея танцует под дудку|Music charms snakes
music>angry|Музыка успокоила злого|Music calms the angry
music>predator|Музыка усыпила зверя|Music soothes the beast
sleep>baby|Малыш уснул|The baby fell asleep
sleep>angry|Злой уснул на подушке|A pillow calms the rage
sleep>loud|Шумный заснул|The noisy one dozed off
lamp>ghost|Со светом не страшно|The light scares ghosts
lamp>bug|Мошки летят на лампу|Bugs fly into the lamp
umbrella>storm|Зонт спасает от дождя|Umbrellas stop the rain
umbrella>air|Зонт укрыл от тучи|Umbrellas beat clouds
storm>building|Смерч унёс дом|Tornadoes take houses
storm>vehicle|Смерч закружил машину|Tornadoes toss cars
storm>bird|Птицу сдуло|Birds get blown away
storm>small|Мелкое сдуло|Small ones get blown away
sharp>round|Острое проткнуло круглое|Sharp pops round
sharp>soap|Пузырь лопнул|The bubble popped
sharp>soft|Острое порвало мягкое|Sharp rips soft
sharp>tree|Дерево спилили|The tree got cut down
sharp>cloth|Острое режет ткань|Sharp cuts cloth
soft>round|Мягкое поймало мяч|Soft catches the ball
sticky>small|Мелочь прилипла|Small ones get stuck
sticky>runner|Бегун прилип|Runners get stuck
sticky>bug|Муха прилипла|Flies get stuck
slippery>human|Поскользнулся на банане|Slipped on a banana
slippery>heavy|Тяжёлый поскользнулся|Heavy ones slip
slippery>runner|Бегун поскользнулся|Runners slip
smelly>human|Человек зажал нос|People hold their noses
smelly>predator|Хищник не выдержал запаха|Predators can't take the smell
smelly>royal|Королю дурно от запаха|Royals faint from the smell
sweet>baby|Малыш объелся сладким|The baby ate too much candy
sweet>bug|Муравьи увязли в сиропе|Ants get stuck in syrup
fastfood>human|Человек объелся|People can't stop eating
fastfood>strong|Фастфуд испортил диету|Fast food ruins the diet
fastfood>sport|Спортсмен сорвал диету|Athletes break the diet
rich>human|Богатство всех подкупило|Money bribes everyone
rich>police|Дал взятку|Slipped a bribe
rich>pirate|Пират ослеп от золота|Gold blinds pirates
love>angry|Любовь растопила злость|Love melts anger
love>monster|Чудовище влюбилось|The monster fell in love
love>human|Человек влюбился|People fall in love
cute>monster|Чудовище умилилось|Monsters can't resist cute
cute>warrior|На милого рука не поднялась|Nobody hits something so cute
gift>kid|Ребёнок занят подарком|Kids get lost in presents
santa>kid|Санта знает, кто плохо себя вёл|Santa checks the naughty list
santa>elf|Эльфы работают на Санту|Elves work for Santa
shoe>bug|Жука прихлопнули тапком|Slippers squash bugs
shoe>small|Мелкого прихлопнули|Small ones get stepped on
shoe>kid|Тапок летит за двойку|The slipper finds kids
school>kid|Задали уроки|Homework stops kids
time>old|Время берёт своё|Time catches up
time>lazy|Будильник разбудил|The alarm goes off
time>sleep|Будильник не дал спать|The alarm ruins sleep
tool>robot|Робота разобрали|Tools take robots apart
tool>furniture|Мебель разобрали|Tools take furniture apart
tool>home|Прибор разобрали|Tools take gadgets apart
tool>egg|Орешек раскололи|Tools crack shells
gun>round|Попал в мишень|Bullseye
gun>flying|Летящего подстрелили|Flyers get shot down
flying>slow|Медленный не достанет до неба|Slow ones can't reach the sky
flying>wheels|С неба машина как мишень|Cars are easy from the sky
explosive>building|Взрыв снёс здание|Explosions level buildings
explosive>golem|Взрыв разнёс голема|Explosions shatter golems
explosive>shell|Взрыв пробил панцирь|Explosions crack shells
shell>sharp|Панцирь не проколоть|Shells stop blades
shell>small|Мелкий не прокусит панцирь|Small bites can't crack a shell
tree>storm|Дерево устояло в бурю|Trees stand in storms
plant>building|Корни проросли сквозь дом|Roots crack buildings
plant>vehicle|Машина заросла травой|Plants overgrow cars
plant>desert|Пустыня зацвела|The desert blooms
flower>smelly|Цветок перебил запах|Flowers beat the smell
flower>angry|Цветы успокоили|Flowers calm the rage
rubber>loud|Резина заглушила звук|Rubber muffles noise
desert>sea|Морской высох в пустыне|Sea life dries out
desert>frozen|Лёд растаял в пустыне|Ice melts in the desert
runner>slow|Быстрый обежал медленного|Fast ones circle slow ones
jumper>round|Перепрыгнул и покатил|Hopped over and rolled it
jumper>snake|Перепрыгнул змею|Hopped over the snake
fighter>strong|Техника сильнее мускулов|Technique beats muscle
sport>lazy|Спортсмен обогнал ленивого|Athletes outrun the lazy
strong>furniture|Силач поднял шкаф|Strong ones lift furniture
star>internet|Звезда собрала лайки|Stars get all the likes
screen>kid|Мультики заняли ребёнка|Cartoons distract kids
screen>human|Человек залип в экран|People stare at screens
screen>lazy|Ленивый залип в экран|The lazy one is glued to the screen
furniture>lazy|Ленивый сел и не встал|The lazy one sat down for good
furniture>human|Человек ударился мизинцем|Stubbed a toe
toy>parent|Родитель наступил на игрушку|Parents step on toys
party>serious|Праздник развеселил всех|Parties cheer everyone up
halloween>kid|Дети испугались тыквы|Pumpkins spook kids
bread>bird|Птицы объелись хлеба|Birds fill up on bread
milk>cat|Кот занят молоком|Cats get lost in milk
milk>bones|Молоко укрепило кости|Milk is good for bones
milk>tears|Молоко смягчило остроту|Milk cools the burn
trash>human|Мусор завалил дорожку|Trash blocks the way
trash>rich|Богатство выбросили по ошибке|Riches went out with the trash
writer>paper|Бумагу исписали|Paper gets scribbled on
calm>angry|Спокойный переждал злость|Calm outlasts anger
wise>troll|Мудрый загадал загадку|A riddle stops trolls
lucky>strong|Повезло|Luck beats strength
loud>sleep|Шум разбудил соню|Noise wakes the sleeper
loud>fragile|От шума треснуло стекло|Loud sounds crack glass
funny>serious|Серьёзный рассмеялся|The serious one cracked up
funny>angry|Шутка сбила злость|A joke breaks the rage
filter>smelly|Противогаз не пускает запах|The gas mask blocks the smell
filter>germ|Противогаз не пускает микробов|The gas mask stops germs
foil>ai|Фольга глушит ИИ|Tinfoil blocks the AI
foil>alien|Фольга спрятала мысли от пришельца|Tinfoil hides thoughts from aliens
foil>internet|Фольга глушит вайфай|Tinfoil blocks the wifi
wheels>slow|На колёсах быстрее|Wheels beat slow feet
power>computer|Скачок напряжения сжёг плату|A power surge fried the board
liquid>power|Вода замкнула батарейку|Water shorts the battery
power>robot|Робот перезарядился и завис|The robot overcharged
air>paper|Бумагу унесло|Paper blows away
air>flame|Порыв задул огонь|A gust blows out the flame
air>smelly|Запах выветрился|The smell got aired out
signal>vehicle|Красный свет: стой|Red light means stop
signal>runner|На красный бежать нельзя|No running on red
camera>thief|Камера сняла вора|Caught on camera
camera>ghost|Призрак попал на фото|The ghost got photographed
camera>star|Звезда позирует и не дерётся|Stars stop to pose
math>pupil|Калькулятор решил контрольную|The calculator did the test
math>rich|Калькулятор нашёл долги|The calculator found debts
energy>sleep|Энергетик не даёт уснуть|Energy drinks ruin sleep
energy>lazy|Ленивый взбодрился и убежал|The lazy one ran off
parent>energy|Родители отобрали энергетик|Parents took the energy drink
luggage>human|Чемодан проехал по ноге|The suitcase rolled over a toe
police>luggage|Багаж застрял на досмотре|Luggage got held at security
cutlery>hotfood|Вилка добралась до еды|The fork got to the food
rock>cutlery|Вилка погнулась о камень|The fork bent on a rock
liquid>cutlery|Вилкой воду не съешь|You can't eat water with a fork
cutlery>round|Вилка наколола круглое|The fork stabs round things
noodles>coder|Программист ушёл есть лапшу|Coders stop for noodles
noodles>pupil|Ученик ушёл есть лапшу|Students stop for noodles
avocado>rich|Цены на авокадо разорили|Avocado prices hurt
brush>sweet|Щётка смыла сладкое|A brush beats candy
brush>predator|Хищнику почистили зубы|Someone brushed those fangs
plunger>toilet|Вантуз прочистил трубы|The plunger cleared the pipes
plunger>slimy|Вантуз протолкнул слизь|The plunger pushed the slime
boomerang>flying|Бумеранг достал летуна|The boomerang hits flyers
boomerang>runner|Бумеранг догнал бегуна|The boomerang catches runners
homework>pupil|Домашка съела выходные|Homework ate the weekend
homework>lazy|Лень проиграла домашке|Homework beat laziness
dog>homework|Собака съела домашку|The dog ate the homework
teacher>homework|Учитель проверил домашку|The teacher graded it
water>homework|Чернила расплылись|The ink ran
bird>popcorn|Птицы склевали попкорн|Birds pecked the popcorn
]]

-- Общие: виды против видов
local broad = [[
predator>prey|Хищник догнал добычу|Predators catch prey
predator>meat|Хищник съел мясо|Predators eat meat
predator>farm|Хищник пробрался на ферму|Predators raid the farm
animal>fruit|Зверь съел фрукт|Animals eat fruit
animal>veg|Зверь съел овощ|Animals eat veggies
animal>sweet|Зверь стащил сладкое|Animals steal sweets
monster>human|Чудовище пугает людей|Monsters scare people
giant>building|Великан наступил на дом|Giants step on houses
giant>vehicle|Великан раздавил машину|Giants crush cars
small>giant|Маленький забежал в ухо великану|Small ones climb inside giants
human>food|Человек всё съел|People eat the food
human>pet|Человек приручил зверя|People tame pets
human>furniture|Человек сел сверху|People sit on it
food>lazy|Ленивый объелся|The lazy one overate
vehicle>small|Машина переехала мелкого|Cars run over small ones
vehicle>animal|Зверь застыл в свете фар|Deer in the headlights
sea>desert|Море затопило пустыню|The sea floods the desert
sea>flame|Море гасит огонь|The sea drowns the fire
food>predator|Хищник наелся и уснул|A full predator falls asleep
food>tech|Крошки забили технику|Crumbs clog the machine
food>warrior|Воин ушёл обедать|Warriors break for lunch
food>monster|Чудовище накормили|A fed monster is a calm one
sweet>human|Сладкое склеило зубы|Candy glues teeth shut
hotfood>human|Человек обжёг язык|Hot food burns tongues
hotfood>cold|Горячее растопило холод|Hot food melts the cold
toy>animal|Зверь заигрался|Animals can't stop playing
toy>tech|Детальки застряли в шестерёнках|Toy bricks jam the gears
cloth>light|Ткань закрыла свет|Cloth covers the light
cloth>horned|Рога запутались в ткани|Horns tangle in cloth
cloth>bird|Птицу накрыли тканью|A blanket stops birds
flying>heavy|Тяжёлому не достать летуна|Heavy ones can't reach flyers
runner>heavy|Быстрый обежал тяжёлого|Fast ones circle heavy ones
bug>heavy|Тяжёлому не поймать муху|Heavy ones can't swat bugs
human>gift|Подарок открыли|The present got opened
furry>gift|Зверь залез в коробку|Boxes belong to pets
furry>cold|Мех греет в холод|Fur keeps the cold out
bear>human|Медведь сильнее человека|Bears are stronger than people
space>animal|В космосе нечем дышать|There is no air in space
bouncy>heavy|От резины всё отскочило|It all bounced off
heavy>fragile|Тяжёлое раздавило хрупкое|Heavy crushes fragile
heavy>small|Тяжёлый наступил на мелкого|Heavy ones step on small ones
heavy>round|Круглое раздавили|Heavy squashes round
magic>tech|Магия сломала технику|Magic breaks machines
magic>monster|Волшебство сковало чудовище|Magic binds monsters
magic>warrior|Меч против магии не помог|Steel can't stop magic
tech>magic|Техника раскрыла фокус|Tech explains the trick
undead>human|Нежить не чувствует боли|The undead feel no pain
undead>warrior|Мёртвого не убить|You can't kill the dead
gun>predator|Охотник не промахнулся|Hunters don't miss
gun>warrior|Пуля быстрее меча|Bullets beat blades
armed>ape|С оружием против лап|Weapons beat paws
warrior>monster|Воин одолел чудовище|Warriors slay monsters
warrior>horned|Воин увернулся от рогов|Warriors dodge the horns
thief>home|Вор вынес всё из дома|Thieves empty the house
old>kid|Опыт сильнее молодости|Experience beats youth
hot>food|Еда подгорела|The food got burnt
hot>plant|Растение засохло|Plants wither in heat
cold>plant|Растение замёрзло|Plants freeze
cold>vehicle|Мотор не завёлся|The engine won't start
paper>computer|Бумаге не нужна розетка|Paper needs no power
internet>human|Человек завис в интернете|People get stuck online
scary>kid|Ребёнок испугался|Kids get scared
scary>prey|Добыча убежала от страха|Prey runs in fear
tool>tech|Технику разобрали отвёрткой|Tools dismantle machines
plane>vehicle|С воздуха виднее|Air beats ground
home>dirty|Дома навели порядок|Home is clean again
]]

-- Материалы против материалов: +4 %
local solid = [[
metal>wood|Железо рубит дерево|Iron chops wood
metal>glass|Железо бьёт стекло|Iron breaks glass
metal>gold|Золото мягче железа|Gold is softer than iron
metal>food|Железо режет еду|Iron slices food
stone>glass|Камень бьёт стекло|Stone breaks glass
stone>bone|Камень ломает кость|Stone cracks bone
stone>plastic|Камень ломает пластик|Stone cracks plastic
wood>water|Дерево не тонет|Wood floats
wood>plastic|Дерево крепче пластика|Wood outlasts plastic
wood>sand|Корни держат песок|Roots hold the sand
ice>slime|Слизь застыла на морозе|Slime freezes solid
ice>water|Лёд сковал воду|Ice locks the water
ice>rubber|Резина на морозе трескается|Rubber cracks in the cold
glass>cloth|Стекло режет ткань|Glass cuts cloth
glass>rubber|Стекло режет резину|Glass cuts rubber
paper>stone|Бумага накрывает камень|Paper covers rock
paper>crystal|Кристалл завернули в бумагу|The crystal got gift-wrapped
rubber>metal|От резины железо отскочило|Iron bounces off rubber
rubber>electric|Резина не проводит ток|Rubber stops the current
rubber>stone|Камень отскочил от резины|Stone bounces off rubber
cloth>glass|Стекло завернули в тряпку|Cloth wraps the glass
cloth>water|Тряпка впитала воду|Cloth soaks up water
cloth>sand|Песок вытряхнули|Shook the sand off
soft>stone|Мягкое погасило удар|Soft absorbs the blow
soft>bone|В мягкой подушке кости не страшны|Padding stops the bones
food>slime|Слизь размазали по хлебу|Slime makes a fine jam
food>soft|Мягкое испачкали|Food stains soft things
lava>metal|Лава плавит железо|Lava melts iron
lava>ice|Лава топит лёд|Lava melts ice
lava>wood|Лава сжигает дерево|Lava burns wood
lava>paper|Лава сжигает бумагу|Lava burns paper
lava>cloth|Лава прожигает ткань|Lava burns cloth
slime>metal|Железо увязло в слизи|Iron gets stuck in slime
slime>wood|Слизь облепила дерево|Slime coats the wood
crystal>metal|Алмаз режет железо|Diamond cuts iron
crystal>glass|Алмаз режет стекло|Diamond cuts glass
crystal>stone|Алмаз режет камень|Diamond cuts stone
sand>metal|Песок забил шестерёнки|Sand jams the gears
sand>electric|Песок гасит искры|Sand smothers sparks
sand>lava|Песок засыпал лаву|Sand buries lava
plastic>water|Пластик не намок|Plastic stays dry
plastic>food|Еду закрыли в контейнер|Food goes in the box
electric>metal|Ток бежит по железу|Current runs through iron
electric>water|Ток бежит по воде|Current runs through water
electric>gold|Золото проводит ток|Gold conducts current
water>lava|Вода остудила лаву|Water cools lava
water>paper|Бумага размокла в воде|Paper gets soggy
water>sand|Песок размыло|Water washes sand away
bone>soft|Кость проткнула мягкое|Bone pokes through
bone>slime|Кость не липнет|Bone won't stick
gold>paper|Золото дороже бумаги|Gold beats paper
gold>crystal|Кристалл вставили в золото|Gold sets the crystal
]]

local list: { Link } = {}
local function each(text: string, fn: (a: string, b: string, ru: string, en: string) -> ())
	for line in text:gmatch("[^\n]+") do
		local a, b, ru, en = line:match("^(%w+)>(%w+)|([^|]+)|([^|]+)$")
		assert(a and b and ru and en, line)
		fn(a, b, ru, en)
	end
end
local function read(text: string, w: number)
	each(text, function(a, b, ru, en)
		table.insert(list, { a = a, b = b, ru = ru, en = en, w = w, n = #list })
	end)
end
read(exact, 2)
read(broad, 1)

local mats: { [string]: { [string]: { string } } } = {}
each(solid, function(a, b, ru, en)
	mats[a] = mats[a] or {}
	mats[a][b] = { ru, en }
end)
return { list = list, mats = mats }
