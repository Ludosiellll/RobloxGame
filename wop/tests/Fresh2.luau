--!strict
-- Второй контрольный список: 100 промптов, написанных после первого. Честная доля до правок словаря: 97,9 % слов, 100 % тел. Дальше для мерки нужен новый список.
local text = [[
squirrel with a crossbow
bubble tea monster
hedgehog in space
giant rubber duck army
wizard hamster
flaming skull
robot dog
blue slime with a hat
crazy raccoon
ghost cat
angry bird
lava monster
pickle man
golden dragon
tiny elephant
ninja panda
shark in a suit
cowboy skeleton
frozen chicken
super banana
moon rabbit
stone giant
magic mirror
angry microwave
ice cream dragon
lightning horse
broccoli warrior
pirate parrot
cursed doll
electric snake
bee queen
mecha godzilla
cactus boxer
baby dragon
sock puppet
fire truck
invisible spider
evil pencil
jumping frog
dancing skeleton
sushi cat
space whale
rock star
sad onion
corn on the cob
laser chicken
zombie teacher
two headed dragon
giant hand
flying carpet
crab with a sword
toilet monster
hot sauce
iron bear
rainbow sheep
spicy noodle
vampire penguin
killer whale
mad scientist
wooden knight
snow leopard
bomb with legs
cheeseburger king
haunted tree
trash can
саблезубый тигр
пьяный гном
кот космонавт
радиоактивный таракан
огромная муха
бабушка с пулемётом
волк в тапочках
летающая тарелка
картошка ниндзя
злой холодильник
железный дровосек
робот собака
дракон с двумя головами
призрак кота
чайник
говорящий попугай
бешеный хомяк
ледяной великан
медуза с током
кирпич убийца
батон
гигантский комар
супер бабка
рыцарь на коне
сова волшебник
каменный медведь
резиновый гусь
огненный петух
крыса с ножом
толстый кролик
черепаха с пушкой
злой учитель математики
бутылка воды
вонючий сыр
лев король
]]
local out = {}
for line in text:gmatch("[^\n]+") do
	table.insert(out, line)
end
return out
