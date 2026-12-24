--!strict
-- Контрольный список: 160 промптов, написанных после словаря, чтобы увидеть долю узнанных честно. Новые слова из него в словарь не добавлять — писать новый список.
local text = [[
a dragon but its made of cheese
cheese dragon
my dog max
fat raccoon eating pizza
ghost pirate captain
the biggest shark ever
electric guitar monster
zombie chicken army
sleepy sloth with a pillow
ninja cat with two swords
crocodile in a suit
hamster ball
exploding kitten
robot grandma
sad clown with balloons
bee with a machine gun
lizard king
a haunted doll
penguin mafia boss
muscular banana
baby shark
fire breathing chicken
three headed wolf
owl with a sniper
giant meatball
wizard frog with a staff
alien cow
flying pig
chicken jockey
potato with arms and legs
evil snowman with an axe
living sandwich
burnt toast
vampire bunny
mutant rat
steel tiger
crystal spider
dinosaur wearing sneakers
samurai pizza cat
angry teacher throwing books
laser shark
invisible ninja
a really big hammer
toxic waste monster
killer tomato
gorilla with boxing gloves
mushroom king
cursed emoji
moldy bread
karate kangaroo
a tank driven by a cat
squid with a jetpack
stapler
office chair
broken printer
wifi router
washing machine
haunted house
possessed teddy bear
mega knight
hog rider
ice golem
lava hound
bandit
barbarian king
giant skeleton
p.e.k.k.a
inferno tower
valkyrie
fat cat with a crown
cowboy frog
rubber chicken
a wall
door
a literal rock
moai
your mom
nothing
air
dad with belt
sleep paralysis demon
backrooms entity
smiler
cool guy
fire
ice
trash panda
opossum
goose with a knife
honk
rat king
toothpaste
broccoli
stinky cheese man
seagull stealing fries
flying spaghetti
dragon ball
electric mouse
water turtle
rainbow narwhal
ice cream truck
gnome with a chainsaw
tooth
eyeball monster
clockwork knight
glass cannon
golden toilet
diamond skeleton
marshmallow man
butter knife
cat god
soggy waffle
beaver builder
llama with drip
turtle with rocket launcher on its shell
swarm of angry bees
eagle with laser eyes
wolf pack
three bears
mammoth
venus fly trap
thunder bird
storm giant
chocolate rain
злой пингвин с гранатомётом
кот в сапогах
кот программист
лягушка с катаной
динозавр в кедах
огромный кулак
робот учитель
бешеная белка
пицца с ананасом
медведь в ушанке
рыба меч
электрический скат
старый телевизор
сломанный принтер
кирпичная стена
гусь с ножом
мега хомяк
ледяная бабушка
огненная утка
шоколадный заяц
тараканы
золотая рыбка
кровожадный кролик
мышь с сыром
единорог с автоматом
бутерброд с колбасой
кофе
невидимая собака
железная собака с лазером
король крыс
ядовитая лягушка ниндзя
стиральная машина
бешеный трактор
носок вонючий
летающий слон
сырный монстр
призрак учителя
дракон из бумаги
армия муравьёв
волшебный гриб
капитан корабля
]]
local out = {}
for line in text:gmatch("[^\n]+") do
	table.insert(out, line)
end
return out
