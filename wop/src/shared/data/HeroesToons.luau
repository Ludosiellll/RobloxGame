--!strict
-- Известные имена: мультфильмы и кино. Строка: ключ | имена через пробел («a-b» — слова подряд) | вид обычными словами: без имени, франшизы, эмблем и надписей | повадка лицо сила размер [вид тела] | запасное тело (Nouns).
-- Читает data/Heroes. Живых людей здесь нет: они в HeroesJobs.
return [[
shrek | шрек shrek шрэк шрег shrak shreck | big fat green ogre, two trumpet shaped ears, brown vest over dirty white shirt, brown pants | brute cheeky poison big | тролл
fiona | фиона fiona | chubby green ogre princess, long red braid, green velvet dress, small tiara, trumpet ears | brute cheeky smash big | тролл
donkey | осел-из-шрека donkey-shrek ослик-из-шрека | grey donkey, big long ears, short black mane, light belly | goof cheeky sound normal beast | лошад
puss | кот-в-сапогах puss-in-boots котик-в-сапогах | orange cat musketeer, black hat with yellow feather, black boots, small cape, sword on belt | acrobat sly claws small person | кот
spongebob | спанчбоб spongebob губка-боб спанч-боб губка-боб-квадратные-штаны sponge-bob спанжбоб | yellow square sponge with holes, brown square pants, white shirt, red tie, thin limbs, black shoes | goof own food small person | спанчбоб
patrick | патрик patrick патрик-стар patrick-star | chubby pink starfish man, green shorts with purple flowers | goof cheeky smash normal | рыб
squidward | сквидвард squidward сквидворд | tall grey green octopus man, huge drooping nose, brown shirt, tentacle feet | royal grim sound normal | кракен
krabs | мистер-крабс mr-krabs | red crab man, big claws, long stalks on head, light blue shirt, dark blue pants | goof sly claws normal | краб
plankton | планктон plankton | tiny dark green pill shaped creature, single big round spot, two long antennae | mage sly tech small thing | вирус
bikini | сэнди-чикс sandy-cheeks | brown squirrel girl in white astronaut suit, glass bubble helmet with flower | boxer hero smash normal person | белк
mickey | микки-маус mickey-mouse микки mickey | black cartoon mouse, two big round ears, red shorts with white buttons, white gloves, big yellow shoes | goof cheeky magic small person | мыш
donald | дональд-дак donald-duck дональд donald | white duck, blue sailor shirt and cap, red bow tie, orange beak | goof rage smash small person | утк
goofy | гуфи-дисней goofy-disney | tall lanky black dog man, long ears, green hat, orange sweater, blue pants, huge brown shoes | goof cheeky smash normal person | собак
scrooge | скрудж-макдак scrooge-mcduck скрудж | old white duck, black top hat, red coat, small round glasses, walking cane | royal sly smash small person | утк
winnie | винни-пух winnie-the-pooh винипух винни winnie-pooh | chubby golden yellow bear, short red shirt, honey pot | cute cute food normal person | медвед
piglet | пятачок piglet | tiny pink piglet, striped dark pink shirt, long ears | coward coward clones small person | свин
tigger | тигруля tigger | orange tiger with black stripes, cream belly, spring shaped tail | acrobat cheeky stretch normal person | тигр
simba | симба simba король-лев lion-king | young golden lion, reddish mane, cream belly | prowl hero claws normal beast | лев
scar | шрам-король-лев scar-lion-king | thin dark orange lion, black mane, scar on the face | prowl sly shadow normal beast | лев
timon | тимон timon | thin tan meerkat, red hair tuft, long tail | goof cheeky food small person | зверь
pumbaa | пумба pumbaa pumba | fat dark red warthog, long tusks, black mane | goof cheeky poison big beast | свин
elsa | эльза elsa ельза холодное-сердце frozen-elsa | ice queen, long platinum braid, sparkling light blue dress, long transparent cape | royal hero ice normal | королев
anna | анна-холодное-сердце anna-frozen | princess, two orange brown braids, dark blue dress, magenta cape | goof cheeky ice normal | королев
olaf | олаф olaf | small funny snowman, carrot nose, twig arms, three coal buttons, twig hair | goof cheeky ice small | снеговик
ariel | ариэль ariel | mermaid girl, very long flowing red hair, purple shell top, green fish tail | acrobat cute sound normal | русалк
belle | белль princess-belle | princess, brown hair in half bun, long yellow ball gown, yellow gloves | royal hero magic normal | королев
cinderella | золушка cinderella | girl, blond hair bun, sparkling light blue ball gown, glass shoes, black neck ribbon | royal cute magic normal | королев
snowwhite | белоснежка snow-white | girl, short black hair with red ribbon, blue top with puffy sleeves, long yellow skirt, high white collar | cute cute food normal | королев
rapunzel | рапунцель rapunzel | girl with extremely long golden hair reaching the ground, purple dress | acrobat cheeky stretch normal | королев
moana | моана moana | island girl, long curly black hair, red top, beige grass skirt, blue shell necklace | acrobat hero ice normal | девушк
maui | мауи maui | huge islander man, long curly black hair, tattoos all over, leaf skirt, giant fish hook on the back | brute cheeky smash huge | бог
mulan | мулан mulan | warrior girl, black hair in a bun, green and dark armor over a tunic, sword on belt | acrobat hero claws normal | самура
aladdin | аладдин aladdin | young thief, black hair, small red hat, purple vest, white baggy pants | acrobat cheeky wind normal | человек
genie | джинн genie джин-аладдин genie-aladdin | big blue genie, black top knot and curly beard, golden bracelets, red sash, smoke instead of lower body | mage cheeky magic big | бог
jafar | джафар jafar | tall thin sorcerer, black and red robe, huge shoulders, black turban with red feather, twisted beard, snake staff on the back | mage sly shadow normal | маг
maleficent | малефисента maleficent | dark fairy, two long curved black horns, pale green skin, black and purple robe | mage sly poison normal | ведьм
stitch | стич stitch ститч стичь стичч | small blue alien koala, huge ragged ears, light blue belly, dark nose | goof cheeky beam small person | коал
buzz | базз-лайтер buzz-lightyear баз-лайтер | space toy ranger, white suit with green and purple parts, purple hood, clear dome helmet, small wings | machine hero beam normal person | космонавт
woody | вуди woody вуди-ковбой | thin cowboy doll, brown hat, yellow checkered shirt, cow spotted vest, blue jeans, brown boots | goof hero stretch normal | ковбо
nemo | немо nemo | small orange clownfish with white stripes and black edges, one small fin | cute cute ice small beast | рыб
dory | дори dory | blue tang fish with yellow tail | goof cute ice small beast | рыб
mcqueen | молния-маквин lightning-mcqueen маквин mcqueen тачки-маквин молния-маккуин маккуин | shiny red race car, yellow orange lightning stripe on the sides, rear spoiler, black wheels | boxer own wind normal car | гоночн
mater | мэтр-тачки mater-cars | old rusty brown tow truck with hook | goof own smash normal car | грузовик
walle | валл-и wall-e валли walle | small rusty yellow cube robot, tank tracks, binocular head on thin neck | coward own tech small | робот
sully | салли-корпорация-монстров sulley sully | huge fluffy turquoise monster, purple spots, two small horns, long tail | brute cheeky sound huge person | монстр
mike | майк-вазовски mike-wazowski | round lime green ball monster, two tiny horns, thin arms, single big round spot | goof own sound small person | монстр
incredible | мистер-исключительный mr-incredible | very muscular man, tiny waist, blond hair, black mask, red suit with black gloves and boots | brute mask smash big | супергеро
minion | миньон minion минион миньоны minions мини-он | small yellow capsule creature, silver round goggles, blue denim overalls, black gloves | goof own food small person | гном
gru | грю gru | man with huge upper body, thin lower body, bald, long pointy nose, black coat, grey striped scarf | goof sly ice normal | шпион
toothless | беззубик toothless | sleek black dragon, round head with small ear flaps, wide wings, long tail with one red fin | flyer cute lightning normal winged | дракон
po | панда-по кунг-фу-панда kung-fu-panda кунфу-панда | fat panda, patched brown shorts, straw bracelets | boxer cheeky smash normal person | панд
scrat | скрэт scrat белка-из-ледникового-периода | skinny brown saber squirrel, long snout, bushy tail, holding an acorn | goof cheeky food small person | белк
sid | ленивец-сид sid-the-sloth | lanky yellow brown sloth, wide apart head sides, long neck | goof cheeky food normal person | зверь
manny | мамонт-мэнни manny-mammoth | huge brown mammoth, long curved tusks, hair tuft | guard grim ice huge beast | мамонт
homer | гомер-симпсон homer-simpson гомер homer | fat yellow skinned man, bald with two hairs, white shirt, blue pants | goof cheeky food normal | пап
bart | барт-симпсон bart-simpson барт | yellow skinned boy, spiky flat zigzag hair, orange t-shirt, blue shorts, skateboard | acrobat cheeky wind small | мальчик
peterg | питер-гриффин peter-griffin | very fat man, brown hair, small round glasses, white shirt, green pants, double chin | goof cheeky smash normal | пап
stewie | стьюи stewie | baby with a wide football shaped head, yellow shirt, red overalls | royal sly tech small | малыш
rick | рик-санчез rick-sanchez рик-и-морти rick-and-morty рик | thin old scientist, spiky light blue hair, white lab coat, light blue shirt, brown pants | machine grim beam normal | врач
morty | морти morty | short nervous boy, brown round hair, yellow t-shirt, blue pants | coward coward clones normal | мальчик
cartman | картман cartman эрик-картман | round fat boy, teal hat with yellow pom, red jacket, brown pants, yellow mittens | goof rage food small | мальчик
kenny | кенни-саус-парк kenny-south-park кенни kenny | small boy completely wrapped in orange parka hood | coward own clones small | мальчик
finn | финн-адвенчер-тайм finn-adventure-time время-приключений | boy, white hat with two bear ears, light blue shirt, blue shorts, green backpack | acrobat hero claws small | мальчик
jake | джейк-адвенчер-тайм jake-the-dog | chubby orange yellow bulldog, round belly, stretchy arms | rubber cheeky stretch normal person | собак
gumball | гамбол gumball | blue cat boy, big round head, tan sweater, grey pants | goof cheeky smash small person | кот
bender | бендер-футурама bender-futurama бендер-робот | grey cylinder robot, dome head with antenna, round chest door, tube arms | goof own fire normal | робот
aang | аанг aang | young bald monk boy, blue arrow tattoo on the head, yellow and orange robe | acrobat cheeky wind small | маг
tom | том-и-джерри tom-and-jerry кот-том tom-cat | grey blue cat, white belly, thick eyebrows, long tail | goof sly smash normal person | кот
jerry | мышонок-джерри jerry-mouse джерри jerry | small brown mouse, big round ears, tan belly, thin tail | acrobat cheeky clones small person | мыш
bugs | багз-банни bugs-bunny | tall thin grey rabbit, long ears, white belly, white gloves, carrot | goof sly food normal person | кролик
daffy | даффи-дак daffy-duck | thin black duck, white neck ring, orange beak and feet | goof rage fire normal person | утк
scooby | скуби-ду scooby-doo скуби scooby | big brown great dane dog, black spots, blue collar | coward coward food big beast | собак
garfield | гарфилд garfield | fat orange cat, black stripes, yellow muzzle | goof sly food normal beast | кот
smurf | смурф smurf смурфик | small blue skinned gnome, white floppy hat, white pants | cute cheeky clones small | гном
peppa | свинка-пеппа peppa-pig пеппа peppa пепа | small pink pig girl, round head with side snout, red dress, black shoes | cute cute sound small person | свин
chase | щенячий-патруль paw-patrol | german shepherd puppy, blue police cap and vest, small backpack | cute hero tech small beast | собак
vader | дарт-вейдер darth-vader вейдер vader дартвейдер дарт-вэйдер | tall dark lord, shiny black helmet flared at the neck, black mask, black armor with chest panel, long black cape | royal own shadow big | рыцар
yoda | йода yoda мастер-йода | tiny old green alien, very long pointed ears, beige robe, wooden cane | mage grim magic small | гоблин
grogu | грогу grogu малыш-йода baby-yoda | tiny green baby alien, very long ears, big brown coat | cute cute magic small | гоблин
trooper | штурмовик stormtrooper имперский-штурмовик | soldier in shiny white plastic armor, white helmet with black details | goof own beam normal | солдат
mandalorian | мандалорец mandalorian | bounty hunter, silver helmet with T shaped visor, silver chest armor, brown clothes, grey cape, jetpack | guard own fire normal | рыцар
luke | люк-скайуокер luke-skywalker джедай jedi | young knight monk, blond hair, white robe, brown cloak, glowing light blade on the belt | acrobat hero beam normal | рыцар
r2d2 | r2d2 r2-d2 р2д2 | small barrel droid, silver dome head, white body with blue panels | machine own tech small | робот
c3po | c3po c-3po | shiny golden humanoid robot, thin joints, round plates | coward own tech normal | робот
chewbacca | чубакка chewbacca чуи | very tall hairy brown beast man, long shaggy fur, leather belt across the chest | brute rage smash huge | йети
harry | гарри-поттер harry-potter гари-потер гарри-потер гари-поттер поттер potter | wizard schoolboy, messy black hair, round glasses, lightning scar, black robe, red and gold striped scarf | mage hero magic normal | маг
hermione | гермиона hermione | wizard schoolgirl, bushy brown hair, black robe, red and gold striped scarf, stack of books | mage hero magic normal | маг
voldemort | волдеморт voldemort воландеморт волан-де-морт | bald pale wizard, flat snake nose, long flowing dark green robe | mage grim poison normal | маг
dumbledore | дамблдор dumbledore | old wizard, extremely long silver beard and hair, half moon glasses, purple robe with stars, pointed hat | mage hero fire normal | маг
hagrid | хагрид hagrid | giant man, huge messy black beard and hair, long brown fur coat | brute cheeky smash huge | человек
dobby | добби dobby | tiny thin elf, huge bat ears, long pointy nose, dirty pillowcase tunic | coward cute magic small | эльф
gandalf | гэндальф gandalf гендальф гендольф | old wizard, long grey beard, grey robe, tall pointed grey hat, wooden staff on the back | mage hero beam normal | маг
frodo | фродо frodo | small curly haired boy, green cloak with leaf clasp, brown short pants, ring on a chain | coward hero shadow small | гном
gollum | голлум gollum горлум | thin pale grey creature, bald with few hairs, big ears, loincloth, hunched | prowl spooky claws small | гоблин
legolas | леголас legolas | elf archer, long straight blond hair, pointed ears, green leather tunic, quiver on the back | acrobat hero wind normal | эльф
gimli | гимли gimli | short stocky dwarf, long braided red beard, steel helmet, chain armor, axe on the back | brute rage smash small | гном
sauron | саурон sauron | gigantic dark lord in black spiked plate armor, tall crown helmet, ragged cape | royal own shadow huge | рыцар
jacksparrow | джек-воробей jack-sparrow джек-варабей | pirate captain, red bandana, long dreadlocks with beads, braided beard, brown hat, striped sash | goof sly clones normal | пират
terminator | терминатор terminator т800 t800 | silver metal skeleton robot, red glowing dots, black leather jacket | machine own smash big | робот
robocop | робокоп robocop | armored steel robot policeman, silver helmet with black visor line | machine visor beam big | робот
predator | хищник-кино predator-alien | tall alien hunter, long black dreadlocks, metal mask, net suit, shoulder armor | prowl own beam big | пришелец
xenomorph | ксеноморф xenomorph чужой-ксеноморф | black glossy alien, very long smooth curved head, ribbed skeleton body, long bony tail | prowl own poison big | пришелец
neo | нео-матрица neo-matrix | slim man, short black hair, narrow black sunglasses, long black coat | acrobat visor clones normal | человек
bond | джеймс-бонд james-bond агент-007 007 | elegant spy, short dark hair, black tuxedo, black bow tie | acrobat sly tech normal | шпион
indiana | индиана-джонс indiana-jones | adventurer man, brown wide hat, leather jacket, beige shirt, whip on belt | acrobat hero stretch normal | ковбо
ghostface | крик-маска ghostface гостфейс | figure in long black hooded robe, long white screaming ghost mask | spooky own shadow normal | призрак
pennywise | пеннивайз pennywise оно-клоун | scary clown, white forehead, orange hair tufts, silver frilly suit with red pompoms, red balloon | spooky own shadow big | клоун
freddyk | фредди-крюгер freddy-krueger | burnt man, red and green striped sweater, brown hat, glove with metal claws | spooky own claws normal | человек
jason | джейсон-вурхиз jason-voorhees джейсон-маньяк | huge man, white hockey mask with holes, ragged dark jacket | spooky own smash big | человек
chucky | чаки chucky кукла-чаки | small doll, messy orange hair, scars, striped colorful shirt, blue denim overalls | goof sly claws small | королев
annabelle | аннабель annabelle | old porcelain doll girl, two brown braids with red ribbons, white lace dress | spooky own shadow small | королев
beetlejuice | битлджус beetlejuice | ghost man, wild green hair, pale face, black and white striped suit | goof sly magic normal | призрак
wednesday | уэнсдей wednesday венсдей аддамс addams уэнсдэй | pale girl, two long black braids, black dress with white collar | spooky grim shadow normal | ведьм
optimus | оптимус-прайм optimus-prime оптимус оптимус-прам optimus | giant truck robot, red chest with window panels, blue helmet with two antennae, blue lower body, silver parts | machine own beam huge | робот
bumblebee | бамблби bumblebee-transformer бамбалби бамблиби | yellow car robot, black stripes, car doors as wings on the back | machine own sound big | робот
megatron | мегатрон megatron | giant grey spiky robot, huge cannon on one arm, red glow | machine own beam huge | робот
godzilla | годзилла godzilla годзила | gigantic dark grey dinosaur monster, row of jagged plates on the back, long thick tail | brute own beam huge person | кайдзю
kingkong | кинг-конг king-kong кингконг | gigantic dark brown gorilla, scarred chest | brute rage smash huge | горилл
barbie | барби barbie | doll girl, long shiny blond hair, bright pink dress, pink shoes, sparkling necklace | cute cute magic normal | королев
grinch | гринч grinch | green furry man, red santa coat and hat, thin belly | goof sly ice normal | монстр
mask | маска-джим mask-1994 маска-зеленая | man with smooth green face, yellow suit, yellow hat with feather | rubber cheeky stretch normal | клоун
harlequin | мэри-поппинс mary-poppins | lady, black hat with flowers, long blue coat, big umbrella on the back, carpet bag | flyer hero wind normal person | учител
]]
