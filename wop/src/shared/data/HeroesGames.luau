--!strict
-- Известные имена: игры. Строка: ключ | имена через пробел («a-b» — слова подряд) | вид обычными словами: без имени, франшизы, эмблем и надписей | повадка лицо сила размер [вид тела] | запасное тело (Nouns).
-- Читает data/Heroes. Живых людей здесь нет: они в HeroesJobs.
return [[
mario | марио mario супер-марио super-mario мариа-брос | chubby plumber, thick black mustache, red cap, red shirt, blue overalls with gold buttons, white gloves, brown boots | acrobat cheeky fire normal | человек
luigi | луиджи luigi луижди | tall thin plumber, black mustache, green cap, green shirt, dark blue overalls, white gloves | coward coward wind normal | человек
wario | варио wario | very fat man, zigzag black mustache, yellow cap and shirt, purple overalls, green boots | brute sly poison normal | человек
peach | принцесса-пич princess-peach | princess, long blond hair, golden crown, long pink ball gown, white gloves | royal cute magic normal | королев
bowser | боузер bowser баузер купа-король | big spiky turtle dragon king, orange skin, green shell with white spikes, red hair, two horns, spiked bracelets | brute rage fire huge person | черепах
yoshi | йоши yoshi ёши | green round nosed baby dinosaur, white belly, small red saddle, orange boots | cute cheeky stretch normal person | динозавр
mushroomkid | тоад-марио toad-mario | small kid with a huge white mushroom hat with red spots, blue vest, white pants | cute cheeky sound small | гриб
donkeykong | донки-конг donkey-kong | big brown gorilla, tan chest, red necktie | brute cheeky smash big | горилл
kirby | кирби kirby | round pink puffball creature, tiny arms, big red shoes | cute cute wind small person | монстр
link | линк-зельда link-zelda зельда-линк линк-из-зельды | elf hero boy, blond hair, long pointed green cap, green tunic, brown boots, blue shield and sword on the back | acrobat hero claws normal | эльф
zelda | зельда zelda | elf princess, long blond hair, golden tiara, white and purple royal dress | royal hero beam normal | королев
sonic | соник sonic сонник сонек соньк соник-еж ёж-соник еж-соник | blue hedgehog runner, long swept back blue spikes, tan belly, white gloves, red shoes with white stripe | ninja cheeky wind normal person | ёж
tails | тейлз tails-sonic тейлс майлз-прауэр | orange yellow fox kid, two bushy tails, white chest fur, white gloves, red shoes | flyer cute tech small person | лис
knuckles | наклз knuckles наклс | red echidna, long red dreadlock spikes, big white boxing gloves with two spikes, green and red shoes | boxer rage smash normal person | ёж
shadow | шэдоу-ёж shadow-hedgehog шедоу-еж шэдоу-еж шедоу-ёж sonic-shadow | black hedgehog, red striped swept back spikes, white chest fur, gold bracelets, black and red shoes | ninja grim shadow normal person | ёж
eggman | эггман eggman доктор-эггман роботник robotnik | egg shaped fat scientist, bald, huge brown mustache, red coat with yellow trim, goggles on the forehead, thin black pants | machine sly tech big | врач
pacman | пакман pacman пэкмен pac-man | round bright yellow ball hero, big open wedge in front, red boots, orange gloves | goof own food normal thing | смайл
steve | стив-майнкрафт minecraft-steve стив steve майнкрафт minecraft майкрафт майнкравт стив-из-майнкрафта | blocky cube man, square brown hair, cyan t-shirt, dark blue pants, square head and arms, diamond pickaxe on the back | guard hero smash normal | шахтёр
creeper | крипер creeper криппер крипир | tall blocky creature, green pixel camouflage skin, square head, rectangular body, tiny block feet | spooky own fire normal | взрывун
enderman | эндермен enderman эндермэн | very tall thin black blocky man, long thin arms, small square head, purple particles | spooky grim shadow big | человек
herobrine | херобрин herobrine хиробрин | blocky cube man, square brown hair, cyan shirt, pale glowing face, dark aura | spooky own shadow normal | человек
kratos | кратос kratos бог-войны god-of-war | muscular pale grey warrior, bald, brown beard, red war paint stripe over face and chest, fur shoulder, leather armor skirt, axe on the back | brute rage ice big | бог
masterchief | мастер-чиф master-chief | futuristic soldier in heavy green power armor, helmet with golden visor | guard visor smash big | солдат
doomguy | думгай doomguy дум-слэйер doom-slayer | heavy soldier, thick dark green armor, green helmet with narrow visor, spiked shoulder | brute visor fire big | солдат
geralt | геральт geralt ведьмак witcher геральт-из-ривии | monster hunter, long white hair in half ponytail, short white beard, dark leather armor with studs, two swords on the back | ninja grim magic normal | маг
laracroft | лара-крофт lara-croft | explorer woman, long brown braid, teal tank top, brown shorts, belt with pouches, boots, small backpack | acrobat hero smash normal | девушк
scorpion | скорпион-мортал-комбат scorpion-mortal-kombat | ninja, yellow and black tunic, yellow half mask, black hood, white glowing gaze, chain with a spike | ninja mask fire normal | ниндз
subzero | саб-зиро sub-zero сабзиро subzero | ninja, icy blue and black armor tunic, blue half mask, hood, frost on hands and shoulders | ninja mask ice normal | ниндз
raiden | райден raiden рейден | thunder god, wide straw cone hat, white and blue robe, blue sparks around hands | mage grim lightning normal | бог
liukang | лю-кан liu-kang | martial artist, long black hair, red headband, bare chest, black and red pants | boxer hero fire normal | боксёр
ryu | рю-стрит-файтер ryu-street-fighter стрит-файтер street-fighter | karate fighter, short brown hair, red headband, white sleeveless karate suit, black belt, red gloves, bare feet | boxer hero beam normal | боксёр
chunli | чунь-ли chun-li чун-ли | martial arts woman, two hair buns with white ribbons, blue short dress with gold trim, spiked bracelets, white boots | acrobat hero claws normal | боксёр
megaman | мегамен mega-man megaman | small robot boy, bright blue helmet, cyan suit, big blue boots, one arm with a round blaster | machine hero beam small | робот
samus | самус samus | space hunter in orange and yellow power armor, huge round shoulders, red helmet with green visor | machine visor beam big | робот
cloud | клауд-страйф cloud-strife клауд-из-финалки | swordsman, very spiky yellow hair, dark blue sleeveless suit, one metal shoulder plate, giant wide sword on the back | acrobat grim claws normal | самура
sephiroth | сефирот sephiroth | tall man, extremely long silver hair, long black leather coat, silver shoulder guards, one black wing | royal sly shadow big person | демон
freddy | фредди-фазбер freddy-fazbear фредди freddy фреди фнаф fnaf фнаф-фредди | brown animatronic bear, black top hat, black bow tie, round ears, jointed metal limbs | machine own sound big | заводн-зверь
bonnie | бонни bonnie бони-фнаф | purple blue animatronic rabbit, long jointed ears, red bow tie | machine own sound big | заводн-зверь
chica | чика-фнаф chica чика | yellow animatronic chicken, orange beak, white bib, small cupcake on shoulder | goof own food big person | заводн-зверь
foxy | фокси foxy | torn red animatronic fox, black patch over one side, hook hand, long snout, ragged brown shorts | prowl own claws big person | заводн-зверь
huggy | хаги-ваги huggy-wuggy хагги-вагги хаги хагги huggy хаги-вагги киси-миси | tall fluffy bright blue furry creature, extremely long arms, yellow hands and feet, wide red smile line | rubber beast stretch huge person | длиннорук
catnap | кэтнап catnap кетнап | big purple cat creature, thin long body, crescent moon pendant, long tail | prowl spooky poison big beast | монстр
sirenhead | сиреноголовый siren-head сиренхед | extremely tall thin rusty creature, two big old sirens instead of a head, very long arms | spooky own sound huge | рупорник
impostor | амогус among-us амонг-ас самозванец impostor импостер imposter амонгус импостор амогусс | short round astronaut, smooth red spacesuit, big light blue visor, square backpack | goof own clones small | космонавт-подозрительн
terraria | террария terraria терария | blocky guide man, brown hair, green shirt, brown pants, wooden pickaxe on the back | goof cheeky smash small | шахтёр
sans | санс sans андертейл-санс undertale-sans андертейл | short chubby skeleton, open blue hoodie with fur hood, black shorts, pink slippers, big round skull | goof own beam small | скелет
papyrus | папирус-скелет papyrus-undertale | tall thin skeleton, long red scarf, white chest armor, red boots and gloves | goof own claws normal | скелет
hornet | хорнет-холлоу-найт hornet-hollow-knight | small bug girl, white mask head with two horns, dark red cloak | acrobat own web small | паук
hollowknight | полый-рыцарь hollow-knight холлоу-найт | small bug knight, white skull mask with two horns, dark grey ragged cloak, nail sword on the back | ninja own shadow small | рыцар
cuphead | капхед cuphead | small man with a white teacup head and red striped straw, black shirt, red shorts, white gloves, brown shoes | goof cheeky beam small | кружк
crash | крэш-бандикут crash-bandicoot креш-бандикут | orange lanky marsupial, spiky red hair tuft, blue shorts, brown gloves, big red sneakers | goof cheeky smash normal person | лис
spyro | спайро spyro | small purple dragon, yellow horns and belly, orange small wings | flyer cheeky fire small winged | дракон
rayman | рэйман rayman | cartoon hero with floating big white gloves and yellow shoes, purple body, red scarf, long yellow hair | rubber cheeky stretch normal | супергеро
agent47 | хитман агент-47 agent-47 hitman | tall bald man in a black suit, white shirt, red tie, black gloves | ninja grim shadow normal | шпион
snake2 | солид-снейк solid-snake | spy soldier, brown hair, long bandana, grey sneaking suit, tactical belts | ninja grim tech normal | шпион
plantzombie | растения-против-зомби plants-vs-zombies горохострел peashooter | green pea shooting plant, round head with a big round tube in front, leaves around the stem | goof own food small thing | цвет
pudge | пудж pudge | gigantic fat stitched zombie butcher, open belly stitches, chain hook, grey skin | brute grim poison huge | зомби
invoker | инвокер invoker | proud blond wizard, long white hair, dark blue and gold robe, three glowing orbs around | mage sly magic normal | маг
jinx | джинкс jinx джингс | crazy girl, two very long light blue braids, purple striped pants, belts | goof cheeky fire normal | девушк
teemo | тимо-лига-легенд teemo | tiny furry scout, green hat, brown fur, purple mushroom on the back | cute cheeky poison small person | хомяк
tracer | трейсер tracer | pilot girl, short spiky brown hair, orange goggles, brown bomber jacket, orange leggings, round light on the chest | acrobat cheeky clones normal | девушк
pyro | поджигатель-тимфортресс pyro-tf2 | person in red fireproof suit, black gas mask, gas canister on the back | goof own fire normal | пожарн
heavy | пулеметчик-тимфортресс хеви-тф2 heavy-tf2 | gigantic bald soldier, red shirt, black vest, belt of bullets across the chest | brute hero smash huge | солдат
noob | нуб-роблокс noob-roblox roblox-noob нубик-роблокс | blocky toy man, yellow head and arms, blue torso, green pants | goof cheeky clones normal | нуб
angrybird | энгри-бердс angry-birds angry-bird злые-птички | round red bird, thick black angry eyebrows, tan belly, short yellow beak | goof rage smash small winged | птиц
pou | поу pou | brown triangle shaped potato alien pet | goof cute food small thing | слиз
doge2 | чимс cheems | small tan dog with fluffy round body, sad pose | coward coward food small beast | собак
]]
