--!strict
-- Известные имена: комиксы. Строка: ключ | имена через пробел («a-b» — слова подряд) | вид обычными словами: без имени, франшизы, эмблем и надписей | повадка лицо сила размер [вид тела] | запасное тело (Nouns).
-- Читает data/Heroes. Живых людей здесь нет: они в HeroesJobs.
return [[
batman | бэтмен batman бэтман бетмен бетман бэтмэн batmen брюс-уэйн bruce-wayne темный-рыцарь dark-knight | bat knight hero, dark navy hood with two tall pointy bat ears and open chin, long wide black cape, muscular grey armor, bronze belt, navy gloves and boots | guard cowl shadow big | супергеро
robin | робин-бэтмен robin-batman бэтмен-и-робин | young acrobat hero, short black hair, small black mask, red vest, green sleeves and pants, yellow cape | acrobat mask smash normal | супергеро
superman | супермен superman супермэн суперман кларк-кент clark-kent | muscular flying hero, neat black hair with a curl, blue suit, long red cape, red boots, yellow belt | flyer hero beam big person | супергеро
supergirl | супергерл supergirl супердевушка | flying hero girl, long blond hair, blue suit, red skirt, red cape, red boots | flyer hero beam normal person | супергеро
wonderwoman | чудо-женщина wonder-woman чудоженщина | warrior woman, long wavy black hair, golden tiara, red and gold armored top, blue armored skirt, silver bracelets, golden rope on belt | boxer hero smash normal | супергеро
aquaman | аквамен aquaman аквамэн | muscular sea king, long hair and beard, orange scale armor, green pants, golden trident on the back | royal hero ice big | бог
flash | флэш flash флеш the-flash барри-аллен | slim runner hero, bright red suit with closed hood, small gold wing shapes on the ears, gold belt and boots | ninja cowl lightning normal | супергеро
greenlantern | зеленый-фонарь green-lantern | hero, short brown hair, green and black suit, green mask, big glowing green ring | flyer mask beam normal person | супергеро
joker | джокер joker джокир джокэр | thin mad clown, slicked bright green hair, white face, purple tailcoat, orange vest, green bow tie | goof own poison normal | клоун
harley | харли-квинн harley-quinn харли harley харли-куин | acrobat clown girl, blond pigtails with pink and blue tips, red and blue jacket, shorts, big wooden mallet on the back | acrobat cheeky smash normal | клоун
penguinman | пингвин-бэтмен освальд-кобблпот | short fat gentleman, long pointy nose, black top hat, tailcoat, white vest | goof sly ice normal | пингвин
bane | бэйн bane бейн | gigantic wrestler, black and white mask, green tubes on the back, black vest, enormous muscles | brute mask poison huge | качок
catwoman | женщина-кошка catwoman кошка-женщина | slim thief woman, black leather suit, hood with cat ears, goggles, long whip tail | prowl cowl claws normal | ниндз
riddler | загадочник riddler | thin man, green suit, green bowler hat, purple mask and gloves | goof mask magic normal | шпион
twoface | двуликий two-face | man in a suit half black half white, half of the hair white | guard own smash normal | человек
poisonivy | ядовитый-плющ poison-ivy | plant woman, long wavy red hair, green leaf dress, vines around the body | mage sly poison normal | ведьм
deathstroke | детстроук deathstroke дефстроук | armored mercenary, mask half orange half black, dark blue and orange plates, sword on the back | ninja own claws normal | ниндз
shazam | шазам shazam | muscular hero, short black hair, red suit, gold belt and boots, short white cape | flyer cheeky lightning big person | супергеро
luthor | лекс-лютор lex-luthor | bald businessman in heavy green and purple power armor | machine sly tech big | робот
darkseid | дарксайд darkseid | gigantic stone grey tyrant, cracked rocky skin, dark blue armor tunic and helmet | royal grim beam huge | голем
spiderman | человек-паук spiderman спайдермен spider-man чилавек-паук человек-пук спайдер-мен спайдермэн питер-паркер peter-parker паук-человек челавек-паук спайди spidey spider-men | slim spider kid acrobat, red hood with white web lines, red and dark blue suit, red gloves and boots | acrobat own web normal | человек
miles | майлз-моралес miles-morales майлс-моралес | slim spider teenager, black hood with red web lines, black suit, unzipped jacket, sneakers | acrobat own web normal | человек
venom | веном venom вэном | huge muscular black slime monster, glossy black skin, white jagged patches on the face, clawed hands | brute beast web huge | монстр
carnage | карнаж carnage | lean red slime monster, red and black swirling skin, sharp tendrils on the back | prowl beast claws big | монстр
ironman | железный-человек iron-man ironman айронмен айрон-мен тони-старк tony-stark жылезный-человек | steam knight robot, dark red and gold metal armor, gold face plate, round glowing light in the chest | machine visor beam normal | робот
hulk | халк hulk hulc халкк зеленый-халк | huge green ogre brute, enormous muscular arms and chest, small head with messy black hair, ripped purple shorts, bare green feet | brute rage smash huge | тролл
shehulk | женщина-халк she-hulk | tall muscular green woman, long wavy dark green hair, purple and white suit | brute cheeky smash big | качок
captain | капитан-америка captain-america стив-роджерс steve-rogers кэп-америка | athletic soldier hero, blue helmet and suit, red and white striped waist, brown belt, big round red and white shield on the back | guard cowl smash normal | супергеро
thor | тор thor тор-бог-грома торр | muscular thunder god, long blond hair and beard, winged silver helmet, dark armor with round plates, long red cape, stone hammer on the belt | royal hero lightning big | бог
loki | локи loki | slim trickster, long black hair, golden helmet with two long curved horns, green and black leather coat, green cape | mage sly clones normal | бог
blackwidow | черная-вдова black-widow наташа-романофф | spy woman, long red hair, tight black suit, bronze belt and bracelets | acrobat sly lightning normal | шпион
hawkeye | соколиный-глаз hawkeye | archer man, short hair, purple and black sleeveless vest, quiver with arrows on the back | acrobat hero smash normal | шпион
strange | доктор-стрэндж doctor-strange стрэндж доктор-стрендж dr-strange доктор-стренж | wizard man, black hair with grey sides, goatee beard, blue tunic, big red cape with high collar, golden amulet | mage hero magic normal | маг
blackpanther | черная-пантера black-panther | sleek black panther warrior, black armor suit with silver lines, small cat ears, necklace of silver claws | prowl own claws normal | супергеро
antman | человек-муравей ant-man antman | hero in red and black suit, silver round helmet with small antennae and red lenses | acrobat visor clones small | мурав
deadpool | дэдпул deadpool дедпул дэтпул дэд-пул | ninja jester, red and black tight suit with full hood, black patches on the face, belts with pouches, two swords on the back | goof own claws normal | ниндз
wolverine | росомаха wolverine логан | stocky hairy man, black hair in two points, big sideburns, yellow and blue suit, long metal claws on both hands | prowl rage claws normal | супергеро
magneto | магнето magneto | proud old man, deep red helmet, dark red and purple armor, long purple cape | royal grim tech normal | супергеро
xvisor | циклоп-люди-икс cyclops-x-men | hero in blue suit with yellow straps, wide gold visor with red glowing line | guard visor beam normal | супергеро
storm | шторм-люди-икс storm-x-men | woman, long flowing white hair, black suit, wide black cape | mage hero lightning normal | маг
thanos | танос thanos таносс | gigantic purple skinned warlord, bald, wide ridged chin, gold and blue armor, big golden glove with colored gems | brute grim smash huge | тролл
babygroot | малыш-грут baby-groot бэби-грут | tiny tree boy, bark skin, thin twig arms, small leaves on the head | cute cute stretch small | дерев
groot | грут groot я-есть-грут i-am-groot | tall tree man, bark skin, twig hair with leaves, mossy shoulders | guard cute stretch big | дерев
rocket | енот-ракета rocket-raccoon реактивный-енот | small raccoon mercenary, orange suit with straps, tech backpack, striped tail | goof cheeky tech small person | енот
starlord | звездный-лорд star-lord | space adventurer, dark red leather coat, metal helmet mask with red lenses | acrobat visor tech normal | космонавт
gamora | гамора gamora | green skinned warrior woman, long black hair with red tips, black leather outfit | ninja grim claws normal | пришелец
drax | дракс drax | muscular grey blue skinned man, bald, red raised markings all over the skin, dark pants | brute grim smash big | качок
ultron | альтрон ultron | menacing silver robot, angular metal face with red glow, segmented steel body | machine own tech big | робот
vision | вижен вижн | android, smooth red face, green and blue suit, yellow gem on the forehead, long yellow cape | flyer grim beam normal person | робот
wanda | ванда wanda алая-ведьма scarlet-witch | sorceress, long red brown hair, red pointed tiara, dark red long coat, red glowing hands | mage grim magic normal | ведьм
ghostrider | призрачный-гонщик ghost-rider | biker with a flaming skull head, black leather jacket with spikes, metal chain | spooky own fire normal | скелет
punisher | каратель-марвел punisher | tough man, short black hair, long black coat, armored vest | brute grim smash normal | солдат
goblinman | зеленый-гоблин green-goblin | green skinned goblin man, purple hood and tunic, bag of pumpkins, purple boots | goof sly fire normal | гоблин
docock | доктор-осьминог doctor-octopus док-ок doc-ock | chubby man, round goggles, bowl haircut, long green coat, four long metal tentacles on the back | machine sly tech big | кракен
surfer | серебряный-серфер silver-surfer | smooth shiny silver man standing on a silver surfboard | flyer grim beam normal person | пришелец
rockman | бен-гримм ben-grimm фантастическая-четверка | huge man made of orange cracked rocks, blue shorts | brute grim smash huge | голем
torchman | человек-факел human-torch | man with whole body covered in orange flames, flame hair | flyer cheeky fire normal person | огон
stretchman | мистер-фантастик mr-fantastic | tall man, brown hair with grey sides, blue suit, very long stretchy arms | rubber hero stretch normal | супергеро
hellboy | хеллбой hellboy | big red skinned demon man, two round cut horns, long tan coat, giant stone right hand | brute grim fire big | демон
spawn | спаун-комикс spawn-comic | dark knight in black suit with white lines, huge ragged red cape, chains, green glow | spooky own shadow big | демон
turtle | черепашки-ниндзя ninja-turtles ninja-turtle черепашка-ниндзя черепаха-ниндзя донателло микеланджело-черепашка | green muscular turtle ninja, brown shell, colored cloth mask band, knee pads, leather belts | ninja mask claws normal | черепах
splinter | сплинтер мастер-сплинтер master-splinter | old brown rat master, dark red robe, wooden walking stick on the back | ninja grim wind small person | крыс
shredder | шреддер shredder | samurai villain, silver spiked armor and blade helmet, purple cape | ninja mask claws big | самура
omniman | омнимен omni-man омни-мен | strong man, short grey hair, thick mustache, white and red suit, red cape | flyer rage smash big person | супергеро
homelander | хоумлендер homelander хоумлэндер | hero, neat blond hair, dark blue suit with golden shoulders, long striped red and white cape | flyer sly beam normal person | супергеро
dredd | судья-дредд judge-dredd | futuristic policeman, dark red and green full helmet, black armor suit, huge golden shoulder pads | guard visor smash big | полиц
asterix | астерикс asterix | tiny warrior, big yellow mustache, winged helmet, black shirt, red pants, green belt | acrobat cheeky smash small | викинг
obelix | обеликс obelix | very fat warrior, red braids, big mustache, blue and white striped huge pants, small helmet, stone block on the back | brute cheeky smash big | викинг
]]
