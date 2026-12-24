--!strict
-- 400 промптов, какие пишут дети и подростки. Составлены до правки словаря; под словарь не подгонять, новые слова — в data/Aliases.
local text = [[
big fire dragon
cat
cat with a sword
giant duck
angry potato
ice wizard
skibidi toilet
sigma cat
sigma male
ohio rizzler
grimace shake
spiderman
batman with a gun
sonic the hedgehog
shadow ninja
fire dragon with laser eyes
a giant robot that shoots lasers
giant robot dinosaur
trex with a rocket launcher
flying shark
shark with legs
cat riding a unicorn
zombie army
100 ducks
the strongest man in the world
god of thunder
king kong
godzilla
minecraft steve
creeper
enderman
herobrine
ender dragon
noob with a sword
roblox noob
bacon hair
pro gamer
angry grandma with a slipper
my little brother
my mom
my dad angry
math teacher
evil teacher
homework monster
school bus
principal of the school
taco
giant taco with legs
spicy taco
chicken nugget
evil chicken nugget
mcdonalds burger
french fries
ice cream monster
cotton candy cloud
gummy bear
giant gummy worm
donut police
pizza ninja
pineapple pizza
banana with a gun
peanut butter jelly
hot dog
sushi samurai
spaghetti monster
bread
toaster
flying toaster
microwave
vacuum cleaner
fridge
toilet paper mummy
evil clown
killer clown
it clown
scary ghost
slenderman
siren head
huggy wuggy
five nights freddy
freddy fazbear
animatronic bear
foxy pirate
sans
undertale skeleton
among us impostor
red impostor
sus crewmate
pikachu
charizard
fire pokemon
naruto
goku super saiyan
luffy
saitama one punch
gojo
sukuna
anime girl with katana
iron man
hulk
green hulk
captain america
thor with hammer
wonder woman
superman
deadpool
venom
joker
thanos
thanos with infinity gauntlet
optimus prime
transformer car
lightning mcqueen
monster truck
race car
lamborghini
tesla car
ferrari on fire
helicopter
attack helicopter
tank
tank with wings
fighter jet
nuclear bomb
black hole
the sun
moon monster
galaxy dragon
space cat
alien with a laser gun
ufo
astronaut dog
rainbow unicorn
pink fluffy unicorn
cute puppy
golden retriever
pug
husky
german shepherd
chihuahua
siamese cat
black cat
white tiger
lion king
gorilla
100 men
1 gorilla
monkey with a banana
capybara
capybara with sunglasses
sloth
red panda
koala with a knife
kangaroo boxer
penguin with a bazooka
t rex
velociraptor
triceratops
megalodon
giant squid
kraken
octopus with 8 swords
jellyfish
lobster
crab with knives
whale
blobfish
axolotl
frog wizard
poison frog
snake
giant snake
cobra
medusa
spider
giant spider with lasers
scorpion king
bee swarm
angry wasp
mosquito
cockroach
butterfly
ladybug
snail with a gun
wolf
werewolf
vampire
vampire bat
zombie
skeleton with a bow
skeleton king
mummy
demon
demon king
devil
angel
fallen angel
god
zeus
poseidon
hades
kratos
anubis
phoenix
griffin
pegasus
minotaur
cyclops
yeti
bigfoot
loch ness monster
mermaid
fairy
elf archer
dwarf with an axe
goblin
orc
troll
wizard with a magic staff
witch
necromancer
paladin
knight in shining armor
dark knight
viking
pirate with a cannon
samurai
ninja
ninja turtle
cowboy
sheriff
police officer
swat
army soldier
sniper
firefighter
doctor
crazy scientist
chef with a knife
plumber
lawyer
president
king
queen
princess
prince
baby
giant baby
crying baby
old man
karen
karen wants to speak to the manager
baldi
bald guy
fat guy
chad
gigachad
drake
messi
ronaldo
basketball player
football player
wrestler
sumo wrestler
boxer
skater
dancer
dj
rapper
rockstar with electric guitar
youtuber
mrbeast
streamer
hacker
discord mod
reddit mod
ai robot
chatgpt
computer virus
gaming pc
phone
iphone
tv man
cameraman
speakerman
titan tv man
laser gun
diamond sword
netherite armor
shield
bow and arrow
nunchucks
chainsaw
chainsaw man
hammer
brick
rock
the rock
dwayne johnson
stone golem
iron golem
lava golem
lava monster
magma dragon
water dragon
ice dragon
electric eel
lightning wolf
thunder god
tornado
tsunami
earthquake
volcano
slime
king slime
rainbow slime
tree
evil tree
cactus
sunflower
rose with thorns
mushroom
pumpkin
scarecrow
snowman
santa
evil santa
elf on the shelf
gingerbread man
reindeer
christmas tree
present
easter bunny
tooth fairy
teddy bear
evil doll
barbie
lego man
rubber duck
soccer ball
bowling ball
basketball
skateboard
car
train
airplane
boat
submarine
rocket
satellite
death star
stick
stickman
paper airplane
pencil
eraser
book
backpack
desk
chair
lamp
invisible man
shadow monster
nightmare
the void
time traveler
cyborg ninja
cyber dragon
mecha
mech suit
drone
turret
buff cheems
doge
nyan cat
grumpy cat
happy cat
big chungus
shrek
donkey
tralalero tralala
bombardiro crocodilo
tung tung tung sahur
john pork
кот с мечом
злой кот
большой дракон
огненный дракон с крыльями
ледяной дракон
скибиди туалет
сигма
злая бабушка с тапком
моя мама
училка по математике
директор школы
физрук со свистком
пельмень убийца
борщ
шаурма с лазером
сырок
доширак
чебурек
картошка фри
голубь с пистолетом
медведь на велосипеде
медведь с балалайкой
гигантская утка
армия уток
робот пылесос
робот трансформер
человек паук
бэтмен
железный человек
халк
танк т34
самолёт
вертолёт апач
ракета
ниндзя
рыцарь с мечом и щитом
самурай с катаной
пират
зомби
скелет с луком
вампир
баба яга
кощей бессмертный
змей горыныч
леший
водяной
домовой
дед мороз
снеговик
снегурочка
ёлка
колобок
чебурашка
крокодил гена
винни пух
лунтик
смешарики
крош
хагги вагги
фредди
амогус
нубик
крипер
стив
эндермен
папич
качок
гопник с семечками
бабка с авоськой
сантехник
таксист
электрик с током
охранник
полицейский
гаишник
космонавт на луне
инопланетянин
акула с ногами
капибара
хомяк в танке
ёжик в тумане
кактус с глазами
грустный огурец
взрывной арбуз
кирпич
холодильник с руками
чёрная дыра
тень
торнадо из ножей
]]
local out = {}
for line in text:gmatch("[^\n]+") do
	table.insert(out, line)
end
return out
