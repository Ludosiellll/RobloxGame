--!strict
-- Известные имена: аниме. Строка: ключ | имена через пробел («a-b» — слова подряд) | вид обычными словами: без имени, франшизы, эмблем и надписей | повадка лицо сила размер [вид тела] | запасное тело (Nouns).
-- Читает data/Heroes. Живых людей здесь нет: они в HeroesJobs.
return [[
naruto | наруто naruto узумаки uzumaki naruta норуто наруту нарута naruto-uzumaki наруто-узумаки | ninja boy, very spiky yellow hair, orange jacket with dark blue shoulders, orange pants, metal forehead band, blue sandals | ninja cheeky wind normal | ниндз
sasuke | саске sasuke саскэ сасуке учиха uchiha саске-учиха | ninja boy, spiky dark blue hair, high collar grey shirt, purple rope belt, dark pants | ninja grim lightning normal | ниндз
kakashi | какаши kakashi kakasi какаси хатаке | tall ninja, wild silver hair leaning to one side, dark cloth mask over the lower face, green tactical vest, navy suit | ninja mask lightning normal | ниндз
itachi | итачи itachi итачи-учиха | ninja man, long black ponytail, long black cloak with red cloud shapes and high collar | ninja grim fire normal | ниндз
sakura | сакура-харуно sakura-haruno сакура-из-наруто | ninja girl, short pink hair, red sleeveless dress, black shorts, black gloves | boxer hero smash normal | ниндз
gaara | гаара gaara гара-песчаный | pale boy, short red hair, dark red coat, huge clay sand gourd on the back | guard grim wind normal | ниндз
madara | мадара madara учиха-мадара | warrior man, huge wild black hair, dark red plated samurai armor, dark blue robe | royal grim fire big | самура
goku | гоку goku сон-гоку son-goku гоку-супер-сайян какарот kakarot гока сайян saiyan супер-сайян | martial artist, huge spiky black hair, orange red sleeveless training robe, blue belt, blue boots, big muscles | boxer cheeky beam normal | боксёр
vegeta | вегета vegeta веджета вегито | short proud warrior, tall flame shaped black hair, tight blue suit, white chest armor with shoulder pads, white gloves and boots | boxer rage beam normal | боксёр
piccolo | пикколо piccolo пиколо | tall green skinned martial artist, two small antennae, white turban, purple robe, heavy white cape | guard grim beam big | боксёр
frieza | фриза frieza фризер | small white alien tyrant, purple glossy head dome, purple shoulder plates, long white tail | royal sly beam normal | пришелец
luffy | луффи luffy луфи лафи монки-д-луффи monkey-d-luffy | skinny pirate boy, wide straw hat with red band, messy black hair, open red vest, blue shorts, sandals | rubber cheeky stretch normal | резинов-пират
zoro | зоро zoro ророноа roronoa | swordsman, short green hair, open green long coat, red sash belt, three swords on the hip | ninja grim claws normal | самура
sanji | санджи sanji | slim fighter cook, blond hair covering one side of the face, black suit, blue shirt, black tie | acrobat sly fire normal | повар
nami | нами-ван-пис nami | girl navigator, long wavy orange hair, blue striped top, orange skirt | acrobat cheeky lightning normal | девушк
chopper | чоппер tony-chopper | small brown reindeer doctor, big pink hat with antlers, blue nose, purple shorts | cute cute magic small | олен
ace | портгас portgas эйс-ван-пис | pirate man, orange cowboy hat, messy black hair, red bead necklace, bare muscular chest, black shorts | boxer cheeky fire normal | пират
ichigo | ичиго ichigo куросаки kurosaki | swordsman boy, spiky bright orange hair, black kimono robe, huge cleaver sword on the back | ninja grim shadow normal | самура
saitama | сайтама saitama ванпанчмен one-punch-man one-punch ван-панч-мен onepunchman | bald smooth headed hero, plain yellow jumpsuit, red gloves and boots, white cape, slim body | guard hero smash normal | супергеро
genos | генос genos | cyborg young man, messy blond hair, black metal mechanical arms, sleeveless dark shirt | machine grim fire normal | робот
tanjiro | танджиро tanjiro камадо kamado клинок-рассекающий-демонов demon-slayer | swordsman boy, dark red hair, green and black checkered jacket, long earrings, wooden box on the back | ninja hero fire normal | самура
nezuko | незуко nezuko нэзуко | girl with long black hair fading to orange, pink kimono, bamboo tube muzzle, pink hair ribbon | prowl cute fire normal | девушк
zenitsu | зеницу zenitsu | swordsman boy, bright yellow to orange bowl haircut, yellow jacket with white triangles | coward coward lightning normal | самура
inosuke | иноске inosuke | muscular wild boy with a grey boar head mask, bare chest, blue pants, fur belt | prowl own claws normal | свин
gojo | годжо gojo сатору satoru годжо-сатору сатору-годжо годзо | tall slim sorcerer, spiky white hair standing up, black blindfold band, dark navy high collar uniform | mage cowl beam normal | маг
sukuna | сукуна sukuna | sorcerer with spiky pink hair, black tribal markings on face and body, white kimono, dark scarf | royal sly claws normal | маг
itadori | итадори itadori юджи yuji | athletic boy, short pink hair with dark sides, dark uniform with red hood | boxer hero smash normal | боксёр
megumi | мегуми megumi фушигуро | boy with very spiky black hair, dark navy high collar uniform | ninja grim shadow normal | маг
eren | эрен eren йегер yeager эрен-йегер eren-yeager эрен-егерь | young soldier, brown hair, short tan leather jacket, white pants, harness belts, green hooded cape | brute rage smash normal | солдат
levi | леви-аккерман levi капитан-леви levi-ackerman | short soldier, black undercut hair, short tan jacket, white neck cloth, green hooded cape, twin blades on the hips | acrobat grim claws small | солдат
mikasa | микаса mikasa | soldier girl, short black hair, long red scarf, short tan jacket, white pants, harness belts | acrobat grim claws normal | солдат
titan | атака-титанов титан-колоссальный колоссальный-титан colossal-titan attack-titan | enormous giant with exposed red muscles and no skin, bony face, steaming shoulders | brute own smash huge | тролл
deku | деку deku мидория midoriya изуку izuku | hero boy, messy dark green hair, green jumpsuit with hood ears, red boots, white gloves | acrobat hero lightning normal | супергеро
allmight | all-might allmight олмайт олл-майт | gigantic muscular hero, blond hair with two tall tufts, blue red and white suit, long cape | brute hero smash huge | супергеро
bakugo | бакуго bakugo | angry boy, explosive spiky ash blond hair, black tank top, huge green round gauntlets | boxer rage fire normal | боксёр
todoroki | тодороки todoroki | boy with hair half white half red, dark blue suit, half of body covered with ice | mage grim ice normal | маг
killua | киллуа killua килуа | slim boy, fluffy spiky white hair, purple shirt, white shorts | ninja sly lightning small | мальчик
gon | гон-фрикс hunter-x-hunter гон-хантер | boy with tall spiky black green hair, green jacket and shorts, tall green boots | boxer cheeky smash small | мальчик
hisoka | хисока hisoka | jester magician, swept back pink red hair, white and pink harlequin suit | acrobat sly magic normal | клоун
jotaro | джотаро jotaro джоджо jojo джотаро-куджо | big man in a long black coat with gold chain collar, torn black cap, purple shirt | guard grim smash big | качок
dio | дио dio дио-брандо dio-brando | muscular vampire, long blond hair, yellow jacket, green headband, yellow pants | royal sly magic big | вампир
kira | лайт-ягами light-yagami кира-ягами | student, neat brown hair, tan suit, red tie | royal sly shadow normal | школьник
ryuk | рюк ryuk синигами shinigami | tall skinny death spirit, spiky black hair, pale blue skin, ragged black feather clothes | spooky own shadow big | демон
kaneki | канеки kaneki токийский-гуль tokyo-ghoul | pale young man, messy white hair, black leather bodysuit, half mask, red tentacles on the back | spooky mask claws normal | вампир
edward | эдвард-элрик edward-elric стальной-алхимик | short boy, golden braid, long red coat, black clothes, one metal arm | boxer cheeky magic small | маг
rem | рем-ре-зеро рем-из-ре-зеро | maid girl, short sky blue hair over one side, black and white maid dress, white headband | cute cute ice normal | девушк
miku | мику miku хацуне hatsune хатсуне-мику hatsune-miku | singer girl, two extremely long teal pigtails, grey sleeveless top, teal tie, black skirt, tall boots | cute cute sound normal | девушк
sailor | сейлор-мун sailor-moon сэйлормун сейлормун | girl, very long blond pigtails with two buns, white sailor suit, blue skirt, red bow, red boots | acrobat cute magic normal | девушк
totoro | тоторо totoro | huge round fluffy grey forest creature, cream belly with grey marks, pointed ears, leaf on head | cute own wind huge beast | мыш
noface | безликий-из-унесенных no-face каонаси kaonashi | tall black ghost figure, smooth cloak body, white oval mask | spooky own shadow big | призрак
pikachu | пикачу pikachu пикачю пикачуу pikachoo | chubby electric squirrel, lemon yellow fur, two long pointed ears with dark tips, round red cheeks, zigzag lightning tail | cute cute lightning small beast | мыш
charizard | чаризард charizard чарызард | orange dragon, cream belly, wings with teal inside, long neck, flame on the tip of the tail | flyer beast fire big winged | дракон
bulbasaur | бульбазавр bulbasaur бульбозавр | small squat teal lizard, dark green spots, big green plant bulb on the back | cute cute poison small beast | лягуш
squirtle | сквиртл squirtle | small light blue turtle, brown shell, cream belly, curled tail | cute cheeky ice small beast | черепах
mewtwo | мьюту mewtwo мюту | tall pale grey cat alien, long purple tail, smooth body | mage grim beam big | пришелец
eevee | eevee иви-покемон | small fluffy brown fox, big cream fur collar, long ears, bushy tail with cream tip | cute cute wind small beast | лис
jigglypuff | джигглипаф jigglypuff | round pink balloon creature, small pointed ears, curl of hair on the forehead | cute cute sound small | монстр
ash | эш-кетчум ash-ketchum | boy trainer, messy black hair, red and white cap, blue vest, green gloves, jeans | goof cheeky lightning normal | мальчик
doraemon | дораэмон doraemon дораемон | round blue robot cat, white belly, red collar with yellow bell, belly pocket | goof cute tech small | робот
shinchan | син-чан шин-чан shin-chan | small boy, short black hair, thick dark eyebrows, red shirt, yellow shorts | goof cheeky sound small | мальчик
astro | астробой astro-boy | small robot boy, glossy black hair with two points, black shorts, green belt, red boots | flyer hero beam small person | робот
inuyasha | инуяша inuyasha | young man, very long white hair with dog ears, baggy red kimono | prowl cheeky claws normal | самура
spiegel | спайк-шпигель spike-spiegel | slim man, fluffy dark green hair, blue suit, yellow shirt, loose tie | boxer sly smash normal | ковбо
anya | аня-форджер anya-forger | little girl, short pink hair with two black gold cones, black school dress with gold trim | cute cheeky magic small | девушк
denji | денджи denji бензопила-человек человек-бензопила chainsaw-man | man with an orange chainsaw head, white shirt, black tie | brute own claws normal | бензопил-человек
makima | макима makima | woman, long braided red pink hair, white shirt, black tie, black pants | royal sly shadow normal | девушк
guts | гатс guts-berserk берсерк-гатс | huge swordsman, short black spiky hair, black plate armor, ragged black cape, giant slab sword on the back | brute rage smash big | рыцар
asuna | асуна asuna | swordswoman, very long orange brown hair, white and red knight outfit | acrobat hero beam normal | девушк
kirito | кирито kirito | swordsman boy, short black hair, long black leather coat, two swords on the back | ninja grim claws normal | самура
]]
