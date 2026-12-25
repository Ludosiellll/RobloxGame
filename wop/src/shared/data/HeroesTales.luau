--!strict
-- Известные имена: сказки и мифы. Строка: ключ | имена через пробел («a-b» — слова подряд) | вид обычными словами: без имени, франшизы, эмблем и надписей | повадка лицо сила размер [вид тела] | запасное тело (Nouns).
-- Читает data/Heroes. Живых людей здесь нет: они в HeroesJobs.
return [[
yaga | баба-яга baba-yaga бабаяга бабка-ежка баба-ега яга бабу-ягу | old hunched witch, long crooked nose with wart, messy grey hair under a red headscarf, patched brown dress, bone necklace, broom on the back | mage sly magic normal | ведьм
koschei | кощей-бессмертный koschei кощей кащей кощей-безсмертный кащей-бессмертный кощея | tall skeleton sorcerer king, spiked iron crown, thin bony body, black armor with bones, ragged dark green cape | spooky own shadow big | скелет
gorynych | змей-горыныч горыныч zmey-gorynych змей-гореныч | fat green dragon with three heads on long necks, yellow belly, small wings, thick tail | flyer beast fire huge winged | дракон-трёхголов
leshy | леший leshy лешего | old forest spirit, body of bark and moss, beard of leaves, branch antlers | spooky grim poison big | дерев
vodyanoy | водяной vodyanoy | fat green water spirit, frog face, long seaweed beard, wet scales, lily pad on head | goof grim ice big | лягуш
domovoy | домовой domovoy домовенок домовёнок-кузя домовенок-кузя | small hairy house spirit, messy straw hair, big beard, red belted shirt, bast shoes | goof cheeky magic small | гном
ilya | илья-муромец ilya-muromets богатырь муромец | huge knight, long brown beard, pointed steel helmet, scale armor, red cape, big shield on the back | brute hero smash big | рыцар
dobrynya | добрыня-никитич алеша-попович три-богатыря | knight, blond beard, pointed steel helmet, chain armor, blue cape, round shield on the back | guard hero smash big | рыцар
nightingale | соловей-разбойник | wild robber man, puffed cheeks, feather cloak, fur hat, brown baggy pants | goof sly wind normal | пират
kolobok | колобок kolobok калабок | round golden bread ball, crusty baked skin, flour spots, red cheeks | cute cheeky food small thing | пухляк
snegurochka | снегурочка snegurochka снегурачка | snow maiden, long blond braid, light blue fur trimmed coat, white crown hat | royal cute ice normal | королев
morozko | дед-мороз ded-moroz дедушка-мороз дет-мороз | tall old man, very long white beard, long blue fur trimmed coat, blue fur hat, big sack on the back | royal hero ice big | санта
santa | санта-клаус santa-claus санта santa сантаклаус | fat old man, big white beard, red suit with white fur, red hat with pom, black belt, sack of gifts | goof cheeky ice big | санта
buratino | буратино buratino пиноккио pinocchio буратина | wooden boy, very long pointed nose, striped cone hat, red jacket, yellow shorts | goof cheeky stretch small | человек
cheburashka | чебурашка cheburashka чебурашку чебурашко | small brown fluffy creature, huge round ears, tan belly | cute cute sound small person | зверь
gena | крокодил-гена gena-crocodile гена-крокодил | green crocodile man, black hat, red coat, white shirt, accordion on the back | goof cute sound normal person | крокодил
shapoklyak | старуха-шапокляк шапокляк | thin old lady, long pointy nose, black hat, grey bun, black dress with white collar, small bag with rat | goof sly clones normal | бабушк
nupogodi | ну-погоди волк-из-ну-погоди | shaggy grey wolf, messy dark hair, open pink shirt, black pants | goof sly smash normal person | волк
karlson | карлсон karlson карлсон-который-живет-на-крыше | chubby man, messy orange hair, blue overalls, striped shirt, propeller on the back | flyer cheeky wind small person | человек
kesha | попугай-кеша кеша | green parrot, yellow belly, red cheeks, messy tuft | goof cheeky sound small winged | попуга
matroskin | кот-матроскин матроскин простоквашино | grey striped cat, white belly, long tail, milk can | goof sly food small person | кот
leopold | кот-леопольд леопольд | orange cat, big purple bow tie, white shirt, brown pants | guard cute sound normal person | кот
barmaley | бармалей barmaley | wild pirate, big black curly beard, red head cloth, wide belt, golden earring | brute rage claws big | пират
aibolit | доктор-айболит айболит | kind old doctor, white beard, white coat and cap with red cross, round glasses, medical bag | goof cute magic normal | врач
neznayka | незнайка | small boy, huge wide blue hat, orange shirt, yellow pants, green tie | goof cheeky clones small | гном
smeshariki | крош-смешарики крош смешарик | round fluffy light blue ball rabbit, long ears | acrobat cheeky clones small thing | кролик
nyusha | нюша-смешарики нюша | round pink ball pig, dark pink braid with bow, heart cheeks | cute cute magic small thing | свин
losyash | лосяш бараш-смешарики копатыч | round orange ball bear, straw hat, small ears | goof cute food small thing | медвед
luntik | лунтик luntik | small purple fluffy alien, four round ears, yellow spots on belly | cute cute magic small person | зверь
frogprincess | царевна-лягушка frog-princess | green frog in a royal red dress, golden crown, arrow | royal cute magic small person | лягуш
redhood | красная-шапочка little-red-riding-hood | little girl, bright red hooded cape, white apron, basket with pies | cute hero food small | девушк
zhar | жар-птица firebird | bird with glowing golden and red feathers, long peacock tail of flames, crest | flyer beast fire normal winged | феникс
dracula | дракула dracula граф-дракула дракулла count-dracula | vampire count, slicked back black hair, pale skin, black cape with high red collar, red vest, white shirt, medallion | royal own shadow normal | вампир
medusa | медуза-горгона medusa горгона gorgon | snake haired woman, green snakes instead of hair, green scaly skin, golden greek dress, bracelets | mage spooky poison normal | змея
zeus | зевс zeus зефс | mighty old sky god, long curly white beard and hair, golden laurel crown, white toga, golden lightning bolt on the back | royal hero lightning huge | бог
poseidon | посейдон poseidon нептун-бог | sea god, long wavy blue green beard, coral crown, fish scale armor, golden trident on the back | royal grim ice huge | бог
hades | аид hades | underworld god, blue flame hair, grey blue skin, black smoky toga, skull clasp | mage sly fire big | бог
ares | арес ares бог-войны-арес | war god, bronze greek helmet with red crest, bronze armor, red cape, round shield on the back | brute rage smash big | бог
athena | афина athena | goddess, golden helmet with crest, white dress with gold armor, small owl on the shoulder, round shield on the back | guard hero beam normal | бог
hercules | геракл hercules геркулес | extremely muscular man, curly brown hair and beard, lion skin on head and shoulders, brown belt, wooden club on the back | brute hero smash big | качок
achilles | ахиллес achilles | greek warrior, golden helmet with tall blue crest, golden armor, blue cape | acrobat hero claws normal | рыцар
minotaur | минотавр minotaur менотавр | huge muscular bull man, brown fur, long horns, golden nose ring, spiked belt | brute beast smash huge | минотавр
cyclopsm | циклоп-мифический полифем polyphemus | huge one spotted giant, single round spot on forehead, fur loincloth, wooden club on the back | brute own smash huge | тролл
cerberus | цербер cerberus | huge black three headed dog, spiked collars, glowing red belly | prowl beast fire big beast | цербер
hydra | гидра hydra лернейская-гидра | green scaly beast with many snake heads on long necks, thick tail | brute beast poison huge beast | гидр
pegasus | пегас pegasus | white winged horse, golden mane and hooves | flyer beast wind normal winged | лошад
phoenix | феникс phoenix фенекс | fire bird, glowing red orange feathers, golden crest, long flame tail | flyer beast fire normal winged | феникс
griffin | грифон griffin | beast with eagle head and wings, golden lion body, sharp claws | flyer beast claws big winged | орёл
krampus | krampus крампус | tall black furry demon with long curled goat horns, red cape, rusty chains, basket on the back | spooky beast claws big | демон
cthulhu | ктулху cthulhu ктулхо | gigantic green ancient monster, octopus head with long beard of tentacles, small bat wings, scaly body, long claws | spooky own shadow huge person | кракен
kraken | кракен kraken | gigantic dark purple sea octopus, long thick tentacles, barnacles on head | rubber beast stretch huge thing | кракен
centaur | кентавр centaur | half man half horse, bare muscular chest, long hair, brown horse body, bow on the back | brute hero wind big beast | лошад
sphinx | сфинкс sphinx | lion with a pharaoh head, golden and blue striped headdress, sand colored fur | guard own magic huge beast | муми
anubis | анубис anubis | egyptian god with black jackal head, tall ears, golden collar, golden and blue striped cloth | guard own shadow big | муми
ra | бог-ра amun-ra амон-ра | egyptian sun god with falcon head, golden sun disk on top, golden collar, white skirt | royal own beam big | муми
horus | гор-бог-египта horus | egyptian god with falcon head, tall red and white crown, golden collar and bracelets | flyer own claws big person | муми
osiris | осирис osiris | green skinned pharaoh, tall white crown, white wrapped robe, golden collar | royal grim magic normal | муми
odin | один-бог odin один-скандинавский | old norse god, long grey beard, black patch on one side, winged golden helmet, dark blue cloak, spear on the back, two ravens | royal grim magic big | бог
valkyrie | валькирия valkyrie | warrior woman, long blond braids, winged helmet, silver armor, white feather wings | flyer hero claws normal winged | викинг
fenrir | фенрир fenrir | gigantic black grey wolf, broken chains on neck, spiky fur | prowl beast ice huge beast | волк
jormungandr | ермунганд jormungandr | gigantic blue green sea serpent, horned head, coiled body | prowl beast poison huge thing | змея
wukong | сунь-укун sun-wukong король-обезьян monkey-king wukong | monkey warrior, golden fur, golden headband, red and gold armor with long scarf, golden staff on the back | acrobat cheeky clones normal | обезьян
shiva | шива shiva | blue skinned god, tall hair bun with crescent, tiger skin cloth, snake around the neck, four arms | mage grim fire big | бог
ganesha | ганеша ganesha | chubby god with pink elephant head, golden crown, red silk pants, flower garland | cute own magic big | слон
kitsune | кицунэ kitsune | white fox spirit with nine fluffy tails, red markings, golden bell collar | prowl beast magic normal beast | лис
oni | они-демон oni-demon | big red skinned demon, two horns, wild white hair, tiger skin shorts, spiked club on the back | brute rage smash big | демон
werewolf | оборотень werewolf вервольф | huge shaggy grey wolf man, torn blue jeans, long claws | prowl beast claws big | волк
frankenstein | франкенштейн frankenstein монстр-франкенштейна франкинштейн | tall green skinned man, flat head with black hair, bolts on the neck, stitches, torn black suit | spooky grim lightning big | зомби
invisibleman | человек-невидимка invisible-man | man wrapped in white bandages, dark goggles, long coat, brown hat | spooky own shadow normal | человек
headless | всадник-без-головы headless-horseman | dark knight with a glowing pumpkin head, black cape | spooky own fire big | тыкв
bigfoot | бигфут bigfoot йети yeti снежный-человек снежного-человека бигфуд | huge shaggy white furry ape man, long arms, big blue feet | brute beast ice huge | йети
nessie | лох-несское-чудовище loch-ness-monster несси nessie | green long necked water dinosaur, flippers, small humps | cute cute ice huge beast | монстр
chupacabra | чупакабра chupacabra | thin hairless grey beast, row of spikes on back, long claws | prowl beast claws small beast | монстр
mothman | человек-мотылек mothman | dark fuzzy moth man, huge wings, long antennae | flyer spooky shadow big winged | бабочк
arthur | король-артур king-arthur | knight king, golden crown over silver helmet, silver armor, blue cape, shining sword on the back | royal hero beam normal | рыцар
merlin | мерлин merlin | old wizard, long white beard, dark blue robe with golden stars, tall pointed hat | mage hero magic normal | маг
robinhood | робин-гуд robin-hood | archer man, green hat with red feather, green tunic, brown boots, bow and quiver on the back | acrobat cheeky wind normal | эльф
peterpan | питер-пен peter-pan питер-пэн | flying boy, green leaf tunic, green hat with red feather, small dagger on belt | flyer cheeky wind small person | мальчик
hook | капитан-крюк captain-hook | pirate captain, long curly black hair, red coat, big hat with feather, iron hook hand | goof sly claws normal | пират
alice | алиса-в-стране-чудес alice-in-wonderland | girl, long blond hair with black bow, light blue dress, white apron | cute cute magic normal | девушк
hatter | безумный-шляпник mad-hatter | man, huge green top hat, wild orange hair, colorful patched coat, big bow tie | goof cheeky magic normal | клоун
cheshire | чеширский-кот cheshire-cat | fat pink and purple striped cat, bushy striped tail | goof sly clones normal beast | кот
humpty | шалтай-болтай humpty-dumpty | big egg man, thin limbs, blue suit, bow tie | goof cheeky smash normal person | яйц
sherlock | шерлок-холмс sherlock-holmes шерлок sherlock шерлок-холм | detective man, checkered hat with ear flaps, long brown coat with short cape, pipe | guard sly magic normal | шпион
genie2 | старик-хоттабыч хоттабыч | old thin wizard, extremely long white beard, straw hat, white linen suit, curled shoes | mage cheeky magic normal | маг
nutcracker | щелкунчик nutcracker | wooden toy soldier, tall black hat, red uniform with gold buttons, white beard, square jaw | guard own smash normal | солдат
thumbelina | дюймовочка thumbelina | tiny girl, long golden hair, flower petal dress, small leaf wings | cute cute wind small person | эльф
tinman | железный-дровосек tin-man | tin man, funnel hat, round barrel body, silver joints, axe on the back | machine own smash normal | робот
snowqueen | снежная-королева snow-queen | tall pale queen, tall spiky ice crown, long white fur cape, ice blue dress | royal grim ice normal | королев
]]
