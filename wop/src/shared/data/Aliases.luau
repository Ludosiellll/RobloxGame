--!strict
-- Другие имена, сленг и опечатки. Строка: «на что заменить: слова через пробел». «a-b-c» — до трёх слов подряд. Русские слова — начала, концы подберёт словарь.
-- Первое слово замены — тело или главный признак, остальные — признаки, вещи и вторые тела. Чужие персонажи ведут на общий образ, без имён и точных примет.
local text = [[
кот: kittie kitteh meow meower kat kats feline tabby calico siamese persian mainecoon maine-coon sphynx neko catto gato gata katze chat-noir lolcat maxwell maxwell-the-cat барсик мурзик рыжик котяр котэ кися кисул
кот sad: el-gato crying-cat sad-cat banana-cat
кот angry: grumpy-cat
кот rainbow flying: nyan-cat nyancat
кот funny: huh-cat oiia oiiaoiia oia-cat pop-cat popcat cat-meme smurf-cat
собак: doggo doggy pup pups puppies pupper hound canine retriever golden-retriever labrador lab husky haski poodle beagle dalmatian mutt mastiff doberman rottweiler shepherd german-shepherd greyhound terrier akita shiba shiba-inu samoyed collie border-collie great-dane st-bernard perro perra cachorro chien hund goldendoodle хаски овчарк лабрадор пудел доберман ротвейлер шпиц бобик тузик шарик-пес барбос дворняг двортерьер самоед сиба
собак strong: buff-doge pitbull bulldog pitbul бульдог питбул
собак sad: cheems bonk
собак tiny: chihuahua chiwawa chihuaha pomeranian yorkie shih-tzu maltese чихуахуа йорк мопс pug pugs болонк
кот big: шлеп шлепа больш-шлеп большой-шлепа рысь рыси каракал caracal lynx
крыс bald pink: голый-землекоп гол-землекоп землекоп naked-mole-rat mole-rat naked-mole
баскетболист: lebron lebron-james stephen-curry steph-curry michael-jordan jordan kobe shaq basketball-player nba леброн леброн-джеймс
маг white: gojo satoru gojo-satoru satoru-gojo годжо
призрак invisible: nothing nothingness emptiness ничто ничего пустота the-void void
dark: infinite-void domain-expansion расширен-территор
длиннорук: huggy-wuggy huggy huggywuggy huggie-wuggie poppy-playtime playtime хагги хагги-вагги хаги-ваги вагги кисси-мисси kissy-missy hugging-monster монстр-обнимашк long-armed-monster рука рук кисть-руки ладон кулак палец пальц hand palm fist finger fingers giant-hand
рупорник: siren-head sirenhead сиреноголов сиреноголовый sirens-head speakerman speaker-man спикермен titan-speakerman рупорноголовый megaphone-head
пухляк: grimace grimace-shake гримас гримейс толстяч пухляш колобк колоб purpleguy blobby fatties фиолетов-монстр
зубастик: labubu labubus fuggler furby gizmo gremlin-cute лабубу лабуб ферби toothy-monster зубастики
взрывун: creeper creepers creeeper aw-man крипер криппер крипир
акул-кроссовк: tralalero tralalero-tralala tralala tralalelo tralalero-tralalero тралалело тралалеро тралалеро-тралала акул-в-кед акул-в-ботинк
крокодил-самолёт: bombardiro bombardiro-crocodilo bombardino bombardino-crocodilo bombardilo bombardier-crocodile bombardillo бомбардиро бомбардиро-крокодило крокодил-с-крыл
кофе-балерин: ballerina-cappuccina cappuccina cappuccino-ballerina балерина-капучина капучина ballet-dancer балет танцовщиц ballerinas
домашк: homeworks homework-book тетрадь тетрадк дневники домашнее-задание домашняя-работа
унитаз-голов: skibidi skibidi-toilet skibidi-toilets skibidy skibidi-toliet toilet-monster gman gman-toilet g-man skibity skibiti скибиди скибиди-туалет скибидист
космонавт-подозрительн: among-us among-us-impostor amongus sus sussy sussy-baka amogus crewmate crewmates red-impostor impasta impostors амогус амонг амонг-ас импостер импостор предатели
дракон-трёхголов: ghidorah king-ghidorah hydra-dragon гидр-дракон
бензопил-человек: chainsaw-man chainsawman denji pochita texas-chainsaw бензопила-человек денджи
король-слиз: slimeking слизевой-король king-of-slime king-of-slimes
робот-пылесос: roomba roombas робопылесос robot-hoover
тв-человек: tv-man tvman tv-woman television-man тв-мен твмен тв-мэн тивимен titan-tv-man
камер-человек: cameramen camerawoman камермен оператор titan-cameraman upgraded-titan cameraman-titan
глаз-летун: глазик flying-eyes eyeballs глаз-монстр
мимик: mimics мимики живой-сундук
аксолотл: axolotls axolotle аксалотл
заводн-зверь: freddy fazbear freddy-fazbear fnaf animatronics five-nights golden-freddy фредди фнаф аниматроники заводн-игрушк
поезд-паук: choo-choo-charles charles-train choo-choo паукопоезд
циклоп: cyclop cyclopes cyclops-monster циклопы одноглазый-монстр
goofy: goofy-ahh goofy-ah derp derpy-looking
такс: dachshund wiener-dog weiner-dog sausage-dog weenie-dog
собак ghost: scooby scooby-doo
волк: wolfie direwolf dire-wolf coyote jackal hyena husky-wolf wolfman lycan werwolf warewolf werewolfs lobo шакал гиен койот вервольф серый-волк
лис: foxy kitsune fennec vixen tails лисенок лисич
лис magic: kurama nine-tails nine-tailed ninetails kyubi
медвед: teddy teddybear teddy-bear polar-bear polarbear grizzly grizzlie bears beer-bear oso bearr medved мишутк косолап топтыг белый-медвед умк
медвед sweet: gummy-bear gummybear gummy-bears gummibear haribo
медвед yellow: winnie pooh winnie-the-pooh винни винни-пух винни-пуха
медвед brown: masha-and-the-bear маша-и-медвед мишк-гамми
лис robot pirate: foxy-the-pirate
кролик robot scary: bonnie springtrap glitchtrap бонни спрингтрап
человек: кен ken джейк чимпанзе-человек финн finn
девушк: альтушк альтушка анимешниц анимешница инстасамк краш
человек sleepy: скуф skuf
человек cool: зумер zoomer
рэпер pink: инстасамк
солдат: леон-бравл
кактус: спайк spike-brawl brawl-stars-spike бравл-старс-спайк спайк-бравл
боксёр: эль-примо el-primo боузер-мен
черепах horns: боузер боузера
ковбо: кольт colt
девушк gun: шелли shelly
лис fast: тейлз тейлс
ёж red: наклз наклс
лис robot pirate: фокси
собак funny: доге доги-мем дог чимс doge cheems
дракон fire: чаризард
динозавр ghost: варден
бабушк scary: гренни
монстр: банбан сик дор дорс фигура-из-дорс зло среднее-зло кринж
обезьян: чимпанзини
свин: quandale-dingle quandale
мусор scary: бобрито
кактус slow: лирили-ларила lirili-larila лирили
человек wood: тун-тун-сахур тун-тун тун-тунг-сахур
коров space: la-vaca-saturno-saturnita vaca-saturno saturnita
зверь cute: adopt-me-pet adopt-me adopt
цвет: grow-a-garden garden gardens огород
дом: brookhaven брукхейвен школ
человек cool: gyatt fanum-tax
корол: trump donald-trump трамп путин putin biden байден зеленск zelensky obama обама лукашенк
ламп: люкскей
дедушк: бумер бумеры boomer
медвед: ведмедь ведмед
сталкер: stalker stalkers
резинов-пират: luffy luffie monkey-d-luffy straw-hat луффи луфи
даритель: mrbeast mr-beast мрбист мистер-бист мистербист
попит: симпл-димпл симплдимпл pop-it popit pop-its simple-dimple simpledimple
кур robot scary: chica чика
панд: pandas kungfu-panda кунг-фу-панд кунгфу-панд
енот: racoon racoons red-panda redpanda possum opossum badger raccon raccoons trash-panda барсук опоссум росомах красная-панд rocket-raccoon
лев: simba lioness lions lionking lion-king mufasa aslan симб львиц
тигр: tigger tigress panther leopard jaguar cheetah lynx cougar puma sabertooth saber-tooth panter гепард леопард пантер ягуар рысь пум барс тигрен саблезуб
тигр black: black-panther черная-пантер
коров: cows cattle vaca moo milka буренк телен теленок корова-убийц
бык: ox bison yak ferdinand зубр як
свин: pigs hog boar piglet swine oinker peppa peppa-pig john-pork johnpork pork warthog кабан вепр хряк свинк пепп свинтус пумб
овц: ram ewe sheeps shaun барашик ягнен бараш
коз: goats козлик козлен ram-goat
лошад: stallion mare foal mustang horsie donkey mule neigh pferd caballo ponies осел ослик осл ишак мул жереб скакун лошадк
лошад flying: pegasus pegasis alicorn пегас
лошад cute rainbow: my-little-pony mlp rainbow-dash
единорог: unicorns unicron unikorn unicorm единорожк
зебр: zebras
олен: elk caribou antelope gazelle stag rudolph bambi deers wendigo оленен антилоп бэмби косул марал северный-олен
олен ghost scary: вендиго
кролик: rabbits bunnies buny easter-bunny bugs-bunny judy-hopps hopps jackrabbit bun-bun conejo пасхальный-кролик крольч крош зайчик зайчон банни
кролик fat: big-chungus
мыш: mice mouses mickey mickey-mouse minnie jerry stuart-little ratatouille remy мышонок микки микки-маус джерри мышар
мыш electric yellow: pikachu pikachoo raichu pichu picachu пикачу покемон-пикачу
крыс: rats rat-king splinter крысен крысюк
хомяк: hamsters guinea-pig guineapig gerbil chinchilla hampter hamtaro хомячок морск-свинк шиншилл суслик сурок тушканчик hampster хома
белк: squirrels chipmunk squirell squirel squirril скрат бурундук белочк
ёж fast blue: sonic sonic-the-hedgehog соник
ёж: hedgehogs porcupine echidna knuckles shadow-the-hedgehog дикобраз ехидн ежон
слон: elephants dumbo elefant elaphant elephent слоник слонот
мамонт: mammoths mamont wooly-mammoth woolly-mammoth
носорог: rhinoceros rhinos носорожк
бегемот: hippopotamus hippos moo-deng бегемотик
капибар: capybaras capibara capy kapibara copybara capibarra капибарк
капибар cool: ok-i-pull-up
крокодил: crocodiles alligators gator croc aligator crocs crocodil caiman croco гена крокодил-ген аллигатр кайман
черепах: turtles tortoise sea-turtle squirtle koopa bowser terrapin черепашк тортил
черепах ninja: ninja-turtle ninja-turtles tmnt teenage-mutant-ninja teenage-mutant leonardo donatello raphael michelangelo черепашк-ниндз ниндзя-черепах
жираф: giraffes girafe giraff
верблюд: camels
лам: llamas alpacas pokimane
лягуш: frogs froggy froggo toads tadpole bullfrog pepe pepe-the-frog kermit toadette newt salamander axalotl ribbit пеп лягух квакш головастик тритон саламандр царевна-лягушк
коал: koalas quala quokka wombat коалы вомбат
скунс: skunks
зверь: creature animal animals critter mammal furry-beast hybrid-beast chimera chimaera manticore fursona furry-animal pet pets животн питом тварь существо химер мантикор
зверь lazy: sloth sloths slot-animal ленивец ленивц
зверь fast small: ferret weasel mongoose meerkat otter beaver mink stoat otters beavers platypus armadillo anteater mole groundhog hog-badger выдр бобр бобер хорек ласк норк куниц сурикат утконос муравьед крот броненос
зверь sea fat: walrus seal seals sealion sea-lion manatee dugong морж тюлен ламантин морск-котик
монстр: demogorgon creatures behemoth leviathan abomination beasts monstrosity gremlin gremlins imp-monster bogeyman boogeyman boogieman mothman mothra chupacabra basilisk basilisks xenomorph predator predators horror kaijus critters cryptid cryptids monstre monstro монстрик чупакабр бабайк бабай бука чудо-юдо чуди левиафан бегемот-демон василиск хищник гремлин
монстр purple: catnap
монстр long scary: cartoon-cat long-horse
монстр invisible: the-thing doors rush-doors ambush doors-monster seek figure-doors
монстр tree: huorn groot treant ent грут
монстр pink: kirby jigglypuff кирби
монстр cute: grogu baby-yoda yoda йод
монстр: digimon pokemon pokémon pokemons pokeman покемон покемош
монстр cookie blue: cookie-monster
цербер: hellhound hell-hound three-headed-dog fluffy-the-three
дракон: dragons drake-dragon wyrm drago dragoon dragn draggon dragun dargon drogon smaug toothless spyro draco dragón dragao drachen charizard charzard charizad charmander bahamut alduin змей-горынич дракончик драконч дракоша беззубик drakon ender-dragon enderdragon эндер-дракон
дракон green: rayquaza shenron shenlong
виверн: wyverns
динозавр: dinosaurs dinosour dinasour dinosore dinosaurus dinossauro dinos dynosaur t-rex trexx tyrannosaurus tyrannosaur tyranosaurus velociraptor raptor raptors spinosaurus stegosaurus triceratops brontosaurus brachiosaurus ankylosaurus allosaurus indominus indominus-rex barney dilophosaurus динозаврик динозавер рапторы раптор трицератопс стегозавр велоцираптор диплодок спинозавр барни
динозавр flying: pterodactyl pteranodon pterodactal птеродактил
кайдзю: godzilla годзилла годзилл gojira godzila godzillas mechagodzilla mecha-godzilla gozilla godzlla годзила
ящериц: lizards iguana komodo komodo-dragon chameleon bearded-dragon skink игуан варан
утк: ducks ducky duckie duckk quack quacker mallard donald donald-duck daffy pato duk duckies утк-убийц селезен крякв дональд
утк rubber yellow: rubber-duck rubber-ducky rubberduck резинов-уточк
гус: geese swan swans gander untitled-goose honk лебед гусын
кур: chickens chiken chikin kfc roosters cockerel turkey turkeys poultry chickn cluck gallo pollo chick-fil-a курочк-ряб индюк индейк индюш петушок цыплен кукарек
пингвин: penguins pengu pinguin pingu penguine pengwin pudgy-penguin пингвинен
орёл: eagles bald-eagle hawks falcons vulture condor osprey griffin gryphon griffon hippogriff harpy гриф кондор беркут коршун грифон гиппогриф гарпи
птиц: birds birb birdie sparrow robin finch woodpecker hummingbird stork crane pelican toucan kiwi-bird dodo canary angry-bird angry-birds flappy flappy-bird kookaburra birdy tweety pajaro duolingo-bird воробей воробь воробуш синиц снегир дятел дятл аист цапл журавл пеликан тукан птичк ласточк соловей канарейк
сов: owls duolingo duo hedwig noctowl hoothoot дуолинго совен
попуга: parrots macaw cockatoo budgie parakeet cockatiel polly попугайч какад кеш
голуб: pigeons doves голубь-мир
ворон: crows ravens magpie jackdaw blackbird сорок галк грач
чайк: seagulls gulls albatross чаечк альбатрос
феникс: phenix pheonix phoneix phoenixes fire-bird firebird жар-птиц
фламинго: flamingos
страус: ostriches emu cassowary roadrunner эму
павлин: peacocks peafowl
летуч-мыш: bats batty fruit-bat vampire-bat vampirebat летучк
змея: snakes serpent serpents viper rattlesnake anaconda pythons boa mamba black-mamba nagini orochimaru naga sssnake nake змеюк гадюк анаконд уж ужик полоз питон змейк
змея human scary: medusa gorgon медуза-горгон горгон
черв: worms earthworm maggot larva leech slug slugs centipede millipede sandworm caterpilar glowworm silkworm sluggo слизняк червячок личинк пиявк сороконожк многоножк глист
черв sweet: gummy-worm gummyworm gummy-worms
угор: eels moray electric-eel угр морен
улитк: snails turbo-snail gary escargot улиточк гэри
сосиск: sausages bratwurst weenie wiener frankfurter corndog corn-dog pepperoni salami bacon ham колбас сервелат ветчин бекон сал сосис
гидр: hydras lernaean
слиз: slimes blob blobfish blob-fish goop ooze jello-monster gelatinous slimey flubber шоггот капл-слиз слаймик лизун слизняг каша холодец холодц студень кисель
слиз green: creeper-slime swamp-thing
кракен: krakens octopuses octopi octapus octupus squids giant-squid colossal-squid cthulhu tentacle-monster cuttlefish squidward calamari pulpo squidgame-squid ктулх осьминожк осминог кальмарчик сквидвард
медуз: jellyfishes jelly-fish jellyfishs медузк
призрак: ghosts ghoul ghouls ghast poltergeist phantom phantoms specter spectre spook spooks casper boo wraith wraiths gengar banshee banshees soul souls spirits фантом призраки каспер привидень полтергейст баньши нечисть кикимор
призрак black: shadow-man shadow-monster shadow-figure shadowman dementor nazgul shade shades-monster dark-entity entity тень теневик дементор назгул сущност тьма
призрак old: домовой домов барабашк
облак: air clouds cumulus fog mist smoke smog fart-cloud туман дым тучк
облак sweet: cotton-candy cottoncandy marshmallow marshmellow marshmallows marshmello zefir сахарн-ват сладк-ват зефир маршмеллоу вата
солнц: suns supernova sunshine hot-sun sol soleil solaris звезда-солнц
лун: moons eclipse blood-moon crescent full-moon lunar-moon месяц полнолун
планет: planets jupiter saturn venus uranus neptune pluto world globe globo earth-chan венер меркурий нептун уран плутон глобус мир шар-земн
планет black: black-hole blackhole wormhole singularity черн-дыр червоточин
планет star: galaxy milky-way universe-planet космос-планет
метеорит: meteorite meteors asteroids comets meteoroid shooting-star метеориты
бомб: bombs nuke nuclear-bomb atomic-bomb atom-bomb hydrogen-bomb grenades landmine firecracker firework fireworks missile-bomb kaboom bob-omb bobomb creeper-bomb c4-bomb бомбочк петард фейерверк салют мина ядерк ядерная-бомб атомная-бомб бомбил
мяч: balls football soccer-ball soccerball soccer basketball volleyball tennis-ball tennisball beach-ball baseball bowling-ball golf-ball pokeball poke-ball dodgeball bouncy-ball beachball футбольн-мяч баскетбольн-мяч боулинг шарик-мяч
смайл: emojis smiley smiley-face smileyface skull-emoji troll-face trollface among-us-meme смайлик улыбк
вирус: viruses corona covid covid-19 bacteria microbe pathogen malware trojan flu parasite computer-virus корона-вирус коронавирус ковид троян микробы паразит грипп
рыб: fishes fishy goldfish gold-fish nemo dory pufferfish puffer-fish clownfish swordfish piranha piranhas anglerfish angler catfish salmon tuna carp betta koi magikarp barracuda stingray seahorse sea-horse sardine sardines pez пиранья пиран удильщик лосос тунец тунц карп сом сомик окун селедк шпрот немо скат рыба-меч рыба-фугу фугу морск-конек морск-конь
акул: sharks sharky baby-shark megalodon meg megladon hammerhead great-white sharknado jaws shrk sharkboy left-shark мегалодон акулен акуленок
кит: whales orca orcas killer-whale killerwhale beluga narwhal humpback moby-dick blue-whale касатк косатк белух нарвал моби-дик
дельфин: dolphins dolfin porpoise flipper дельфинч
краб: crabs crabby lobsters shrimp shrimps prawn crawfish crayfish mr-krabs mrkrabs krabs hermit-crab king-crab larry-the-lobster креветк лангуст крабс мистер-крабс крабик
паук: spiders tarantula tarantulas arachnid black-widow spidey spyder spiderz charlotte arachnophobia паукан паучиш
жук: bugs beetles ladybug ladybird roach roaches cockroaches cricket grasshopper locust mantis praying-mantis insect insects termite stinkbug stink-bug firefly flea tick beatle hornedbeetle божья-коров божья-коровк таракан кузнечик саранч богомол сверчок светляч насеком клоп блох клещ термит короед колорадск
мурав: ants antman ant-man fire-ant муравей муравьи
пчел: bees bumblebee bumble-bee honeybee wasps hornets yellowjacket yellow-jacket beehive bee-swarm killer-bee honey honey-bee queen-bee оса осы осиный пчелк шмель шершн улей мед
муха: flies mosquitoes mosquitos fruit-fly gnat dragonfly musquito стрекоз мошк комарик мух-цокотух
бабочк: butterflies moth moths buterfly butterfree caterpie мотыл мотылек
скорпион: scorpions scorpian scorpio skorpion
слон: слонопотам
мотоцикл ice: снегоход snowmobile
картошк: potatoes potatos potatoe patato tater tater-tot tater-tots hash-brown hashbrown mashed-potato mashed-potatoes tato potate картоха картофан пюре
картошк: french-fry chips chip crisps doritos dorito pringles pringle takis taki cheetos cheeto чипс чипсы сухарик читос
пельмен: dumplings ravioli pierogi wonton perogies хинкал мант пельмешк равиоли
пузыр: toothpaste зубн-паст bubbles soap-bubble soap shampoo мыло мыльн-пузыр шампун
рыцар: knights templar crusader crusaders paladin paladins black-knight guardian gladiator gladiators spartan spartans lancelot arthur king-arthur knite kight nite hollow-knight royal-guard armored-knight squire hoplite palladin крестонос паладин гладиатор спартан спартанец витяз богатыр илья-муромец добрын алеша-попович тамплиер ланселот
рыцар dark metal: dark-knight darth-vader vader darth kylo sauron doom doom-slayer doomslayer doomguy boba-fett mandalorian mando stormtrooper stormtroopers дарт дарт-вейдер вейдер саурон мандалор штурмовик
рыцар gold spiky: samus
ниндз: ninjas ninga ninj ninjago shinobi kunoichi assassin assassins hitman scorpion-ninja sub-zero subzero ryu-hayabusa hidden-ninja rogue ассасин наемный-убийц саб-зиро синоби нинздя нинзя ниндзяго
ниндз orange blue: naruto naruto-uzumaki uzumaki sasuke sasuke-uchiha uchiha kakashi itachi madara hokage boruto obito minato наруто саске какаши итачи узумак учих
самура: samurais ronin shogun musashi zoro roronoa sekiro bushido samuri samuria kensei сегун ронин зоро самурайск
самура young red: tanjiro demon-slayer kimetsu zenitsu inosuke nezuko rengoku ichigo bleach танджир незуко ичиго иноске
солдат: soldiers troop trooper troopers commando marine marines veteran army-man army-men green-army-man sergeant captain-soldier general commander mercenary merc swat swat-team special-forces navy-seal seal-team rambo solder soilder solider master-chief masterchief spartan-soldier infantry guard guards bodyguard sniper snipers sharpshooter gunner gunslinger operator fighter fighters fortnite-character солдатик десант десантник морпех снайпер командир генерал сержант капитан полковник майор маршал прапорщик охранник охран стражник страж боевик наемник рэмбо омон омоновец вдв вдвшник часовой партизан
солдат robot: genji raiden halo-guy crysis
маг: wizards mages sorceress warlock warlocks druid druids magician illusionist harry harry-potter potter dumbledore gandalf merlin hogwarts voldemort snape hermione doctor-strange dr-strange strange-wizard alchemist enchanter conjurer shaman shamans wizerd wizzard wizrd witcher geralt spellcaster priest cleric monk monks волшебник волшебниц чародейк гэндальф гендальф мерлин поттер гарри-поттер дамблдор волдеморт снейп хогвартс алхимик шаман друид жрец монах фокусник ведьмак геральт
маг scary red: sukuna ryomen itadori yuji toji jujutsu jjk megumi сукун дзюдзюцу
маг undead: necromancer necromancers lich liches некромант лич
ведьм: witches hag hags hex witch-doctor voodoo maleficent elphaba sorceress-witch wednesday wednesday-addams wanda scarlet-witch ведьмочк баба-яга бабка-ежк бабк-ежк колдунь уэнсдей
робот: robots robo roboto bots bot automaton androids cyborgs terminator t800 t-800 c3po r2d2 r2-d2 bb8 wall-e walle bender baymax megabot humanoid-robot robocop astro-boy megaman mega-man droids robit robbot robort роботы роботик бот боты валли бендер робокоп робокот эва бимо bmo
робот giant: transformers transformer optimus optimus-prime megatron bumblebee-transformer mechs mecha mech-suit gundam evangelion eva-unit voltron power-ranger power-rangers megazord titanfall jaeger iron-giant ironman-suit big-robot трансформеры оптимус оптимус-прайм мегатрон гандам мех меха бамблби
робот red gold flying: iron-man ironman iron-men tony-stark tony war-machine железный-человек железного-человек тони-старк
человек phone: видеокамер
человек loud speaker: спикер саббуфер магнитол
голем: golems iron-golem stone-golem snow-golem gargoyle gargoyles statue statues earth-elemental rock-monster rockman thing-monster ледяной-голем големчик статуя горгуль истукан easter-island moai moyai 🗿
тролл: trolls ogres giants titans gaints colossus colossal-titan attack-titan armored-titan goliath trol исполин голиаф атлант
тролл green: shrek shreck fiona hulk incredible-hulk halk she-hulk шрек шрэк халк фион
тролл purple gold: thanos танос
горилл: gorillas kong king-kong kingkong donkey-kong donkeykong silverback harambe big-gorilla guerilla orangutan кинг-конг кинконг орангутан донки-конг
обезьян: monkeys monke monkee apes chimps chimpanzee chimpanzini baboon macaque mandrill curious-george sun-wukong wukong monkey-king monky mojo-jojo maymun обезьянк обезьян-король шимпанзе бабуин мартышк
обезьян banana: chimpanzini-bananini bananini bored-ape
кенгуру: kangaroos wallaby kangeroo kangaro roo
йети: yetis sasquatch big-foot abominable abominable-snowman big-foots chewbacca wookiee чубакк снежн-человек
зомби: zombies zomby zombi walker walkers undead-human brainless infected-human living-dead frankenstein frankenstien frankensteins-monster zombie-apocalypse zombe zambie zoombie husk drowned зомбак зомбарь франкенштейн ходяч мертвяк утоплен упырь вурдалак
скелет: skeletons skelton skeletor skelet skele skully skull skulls grim-reaper reaper grim death ghost-rider wither wither-skeleton stray bone-man скелетон череп смерть жнец кощей-бессмертн иссушител скелетик
скелет blue lazy: sans sans-undertale undertale papyrus chara frisk ink-sans санс андертейл папирус
вампир: vampires vampir vamp nosferatu edward-cullen alucard vampier vampyre count-dracula носферату вампирш упыр граф-дракул
муми: mummies mumy pharoah pharaohs tutankhamun cleopatra anubis ra osiris horus sphinx egyptian-god tut анубис сфинкс клеопатр тутанхамон фараоны осирис
демон: demons devils satan lucifer beelzebub baal oni hellspawn imp imps incubus demon-king demon-lord evil-spirit balrog daemon diablo demonio pennywise-demon asura djinn genie-demon люцифер дьяволен чертен чертик бесы бесен черти балрог диабло вельзевул демонен леший леш чорт
демон dark red: venom carnage веном карнаж
ангел: angels archangel seraph seraphim cherub cupid valkyrie angle-wings guardian-angel ангелы архангел купидон амур валькири серафим
ангел dark: fallen-angel dark-angel sephiroth падший-ангел
корол: kings kingly emperor caesar sultan tsar lord lords duke baron prince president presidents governor mayor pope napoleon ceo boss-man bossman noble-man dictator charles king-charles царевич принц принцы наполеон цезарь султан барон граф князь президент депутат мэр губернатор начальник босс шеф-директор импер ильич цар-горох
королев: queens princesses princes empress duchess cinderella ariel elsa rapunzel snow-white princess-peach belle jasmine barbie moana mulan bride princesa evil-queen queen-elizabeth lady-king золушк белоснежк рапунцел барби невест эльза царица цариц герцогин
королев ice: elsa-frozen snow-queen ice-queen снежн-королев снегурочк снегурк
королев doll: doll dolls annabelle chucky evil-doll m3gan megan bratz lol-doll voodoo-doll кукл аннабель матрешк чаки
пират: pirates jack-sparrow captain-jack blackbeard captain-hook davy-jones buccaneer captain-pirate pirat pyrate сильвер джек-воробей капитан-джек капитан-крюк черн-бород blox-fruits blox-fruit блокс-фрутс
пират red happy: one-piece shanks ван-пис
ковбо: rider riders jockey всадник наездник cowboys cowgirl outlaw bandit-cowboy arthur-morgan john-wayne woody western gunslinger-man lone-ranger red-dead ковбойск вуди
викинг: vikings barbarian barbarians berserker berserk ragnar leif norse norseman viking-warrior варвар берсерк нордман норд
космонавт: astronauts cosmonaut spacemen space-man neil-armstrong buzz buzz-lightyear lightyear moonman nasa astranaut astronot гагарин юрий-гагарин базз
пришелец: aliens ailen alein extraterrestrial et martian martians area-51 invader invaders space-invader grey-alien ufo-alien marvin zorg xeno roswell инопланетян пришельцы нлошник гуманоид рептилоид чужой
полиц: policeman policewoman officer officers cops detective constable fbi cia sheriff-man trooper-cop police-officer police-man po-po feds sherlock sherlock-holmes prison-guard коп копы детектив шерлок мент менты полицай следовател гаишн гаишник гибдд дпс участков
пожарн: fire-fighter fire-fighters firefighters firemen fire-man fireman-sam пожарник огнеборец
врач: doctors surgeon surgeons medic medics nurses vet dentists physician dr doc paramedic pharmacist doctor-who plague-doctor plaguedoctor therapist psychiatrist врачих лекарь фельдшер санитар ветеринар чумн-доктор айболит аптекар психолог психиатр
врач crazy: mad-scientist crazy-scientist evil-scientist scientist scientists professor-chaos rick rick-and-morty dexter einstein albert-einstein tesla-man chemist walter-white heisenberg physicist учен ученый рик эйнштейн химик физик лаборант
повар: chefs cooks baker bakers gordon gordon-ramsay ramsay cook-man lunch-lady lunchlady butcher barista masterchef-cook пекар кондитер мясник бариста повариха шеф-повар поваренок
клоун: clowns clowny pennywise it-clown killer-clown jester jesters harlequin krusty ronald ronald-mcdonald mcdonald pomni jax jokers harley harley-quinn caine tadc digital-circus mime killerclown клоуны пеннивайз шут скоморох помни харли арлекин мим
учител: teachers teachr techer principal principals headmaster tutor math-teacher coach baldi baldis-basics baldy-teacher professor-x gym-teacher substitute substitute-teacher sensei librarian училк учитель-математик физрук завуч директриса историчк физик-учител математичк трудовик балди библиотекар классрук классн-руководител тренер сенсей воспитател
школьник: students pupils schoolgirl school-boy school-girl schoolkid classmate bully-kid nerd-kid kid-genius ученица одноклассник одноклассниц отличник отличниц двоечник первоклассник семиклассник школот школяр школьниц студентк ботан ботаник задрот
программист: programmers coders hackers devs dev game-dev software-engineer engineer engineers exploiter exploiters cheater scripter scammer it-guy mark-zuckerberg zuck elon elon-musk bill-gates anonymous сисадмин читер инженер разработчик прогер хацкер кодеры илон маск илон-маск мошенник
блогер: streamers youtubers influencer influencers tiktoker tiktokers tik-toker pewdiepie ninja-streamer kai-cenat ishowspeed speed-streamer ksi logan-paul jake-paul markiplier jacksepticeye vlogger celebrity podcaster twitch-streamer dream-smp dreamsmp technoblade preston unspeakable flamingo-youtuber ютубер тиктокер летсплейщик влогер инстаграмщик блоггер папич влад-бумаг влад-а4 а4 мистер-бист знаменит звезда-ютуб
рэпер: rappers rap drake kanye travis-scott travis eminem kendrick snoop snoop-dogg 6ix9ine ice-spice playboi-carti carti rocker punk emo-kid metalhead singer singers pop-star popstar musician-man dj djs michael-jackson mj taylor-swift taylor billie-eilish beyonce elvis freddie-mercury drummer guitarist k-pop kpop bts band marshmello-dj deadmau5 conductor beatboxer рэперш певец певиц певец-рок диджей гитарист барабанщик рокеры моргенштерн баст музыкант панк металлист солист оркестр
бабушк: grandmas grannies grandmother nana nanna old-lady old-woman gran grandmom abuela babushka gramma granma карг старух старушк бабка бабуся баба бабай-бабк бабулечк уборщиц вахтерш консьержк
дедушк: grandpas granpa grandad granddad gramps old-man oldman old-guy abuelo elder-man pensioner uncle-iroh up-guy carl дедуля дедок старичок пенсионер деда ветеран
человек: людей люди людям людьми
мам: moms mama mommy momma mothers mum mummy-mom mamma mami step-mom stepmom madre tung-mama мамк мамочк мачех матушк маман тещ свекров
мам angry: karen karens карен manager soccer-mom
пап: dads daddy papa pop-dad fathers homer homer-simpson peter-griffin peter-griffin-dad padre stepdad step-dad dad-guy uncle папк папочк папаш батек отчим дядя дяд дядьк гомер
малыш: babies toddler toddlers newborn-baby infant boss-baby bossbaby stewie maggie child children kiddo kids bebe babby baby-boy baby-girl детеныш младенец младенц карапуз ребятенок пупс детк дети ребятн босс-молокосос
человек: person people men humans guys bro bros brother dude-man fella mister mr mans individual somebody someone neighbor neighbour roommate john bob steve-man jeff jim mike dave joe-man gentleman peasant villager villagers citizen civilian npc npcs homeless hobo caveman cavemen neanderthal stranger friend friends bestie buddy homie boyfriend husband cousin sibling my-brother tom adam joe myself me-irl люди мужчина мужичок дядьк-степ сосед друг друзья братан брат братишк бро чел челик челов кент персонаж житель прохожий бомж бездомный пещерный неандертал незнаком гражданин крестьянин холоп муж парень-в-кепк вася петя саша дима иван ваня миша егор артем никита максим слендер
человек red blue spider: spider-man spiderman spidermen spider-men spoderman spider-verse miles-morales peter-parker spidr-man человек-паук человека-паук спайдермен спайдер-мен
человек long scary black: slenderman slender slender-man enderman endermen endermans enderdude слендермен слендер-мен эндермен эндермэн
человек purple: aubergine-man william-afton afton
человек bald strong: saitama one-punch-man one-punch onepunchman one-punchman caillou bald-man bald-guy baldie baldy mr-clean kratos-man dwayne dwayne-johnson the-rock dwayne-the-rock vin-diesel jason-statham сайтам ванпанчмен стетхем джейсон-стетхем дуэйн-джонсон лысый-мужик вин-дизел
человек cool: sigma-male sigma-boy sigmaboy ohio-rizzler rizzler chad-man gigachad-man giga-chad patrick-bateman bateman skibidi-rizzler john-wick baby-gronk livvy-dunne fanum сигма сигма-бой гигачад джон-уик мажор
человек blocky blue: steve minecraft-steve alex-minecraft herobrine hero-brine стив херобрин майнкрафт-стив
человек wood tall loud: tung-tung tung-tung-tung tung-sahur tung-tung-sahur tung sahur triple-t tung-tung-tung-sahur тунг тунг-тунг тунг-тунг-тунг сахур
человек leg: matteo bri-bri br-br-patapim patapim brr-brr-patapim brr патапим
человек coffee: cappuccino-assassino assassino капучино-ассасин
человек wood small: pinocchio pinochio буратино пиноккио
человек round small bread: gingerbread gingerbread-man gingerbreadman ginger-bread пряничн-человеч
человек paper: stickman stick-man stick-figure stickfigure henry-stickmin paper-man стикмен стикман палочный-человеч
человек plastic yellow: lego-man legoman lego-guy lego-person minifigure playmobil лего-человеч
человек fat happy: fat-guy fatman fat-man peter-the-fat
человек funny: mr-bean mrbean mister-bean мистер-бин goofball prankster comedian comedian-man комик юморист петросян
человек wolf: furry furries фурри
человек evil: villain villains psychopath criminal criminals crook gangster gangsters mafia mobster thug bandit bandits robber robbers thief thieves burglar prisoner convict jason jason-voorhees michael-myers myers ghostface freddy-krueger leatherface hannibal bad-guy bad-guys outlaw-man злодей преступник бандит бандиты вор воры воришк грабител мафи мафиоз гангстер маньяк псих-убийц зек уголовник джейсон хулиган разбойник гопник гопн гопота пацанчик
человек fire: fireman-torch human-torch matchstick-man match matches спичк
человек: time-traveler time-traveller time-lord путешественник-во-времени
человек invisible: invisible-man invisibleman nobody невидимк никто
человек wood axe: lumberjack woodcutter woodsman logger лесоруб дровосек
человек metal: tin-man cyberman железный-дровосек
человек rich: billionaire-man millionaire-man businessman business-man banker lawyer lawyers judge accountant salesman boss-lady manager-guy landlord entrepreneur butler waiter investor scrooge monopoly-man бизнесмен банкир адвокат юрист судья бухгалтер олигарх продавец кассир официант дворецк риелтор нотариус менеджер
человек sea fish: aquaman merman mermen diver scuba-diver snorkeler водяной водян водолаз ныряльщик аквамен
человек: athletes swimmer runner-man cyclist snowboarder skier gymnast surfer golfer tennis-player hockey-player hockey baseball-player acrobat olympian racer driver jogger спортсменк хоккеист теннисист пловец пловц бегун лыжник сноубордист скейтбордист велосипедист гимнаст гонщик водител шофер таксист байкер дальнобойщик тракторист машинист шахматист
человек flying: pilot pilots parachutist skydiver birdman bird-man пилот летчик парашютист карлсон
человек artist: artist painter sculptor photographer actor actress writer-man author poet художник скульптор фотограф актер актерк писател поэт пушкин
человек tool: mechanic carpenter repairman handyman blacksmith welder plumber plumbers mario super-mario luigi wario electrician plumer janitor custodian сантехник слесар плотник столяр электрик сварщик кузнец механик автомеханик водопроводчик марио луиджи дворник уборщик рабоч работяг грузчик
человек hunter: hunter hunters trapper steve-irwin охотник лесник егерь
человек dance: dancer dancers breakdancer танцор танцовщиц танцоры
девушк: girls women womans ladies girlfriend gf wife sister female-person maiden goddess-girl anime-girl anime-waifu waifu catgirl-girl teenage-girl teen-girl vsco-girl bff aunt aunty hatsune hatsune-miku miku ada-wong lara-croft lara tomboy goth-girl goth egirl e-girl girlboss mean-girl cheerleader stewardess secretary receptionist model supermodel bridesmaid алиса маша даша катя настя аня оля лена вика девк девчонк девчуш девуля тян тянк аниме-девочк аниме-тян жена сестра сестр сестренк подруг тетя тетк тет стюардесс секретарш модель чирлидерш блондинк мику
девушк cat: cat-girl catgirl nekogirl neko-girl catwoman cat-woman кошкодевочк женщина-кошк
мальчик: boys boi little-boy little-brother lil-bro lilbro teenager-boy teen-boy anime-boy ben-10 ben10 ash ash-ketchum morty jimmy jimmy-neutron steven shaggy jonah gregory эш морти мальчишк пацаны подросток юноша сынок сын внук племянник братик братишка-мелк
боксёр: boxers kickboxer mike-tyson tyson rocky rocky-balboa muhammad-ali conor-mcgregor mcgregor mma ufc mma-fighter karate-kid karate-master karateka martial-artist bruce-lee bruce kung-fu-master ryu street-fighter ip-man jackie-chan тайсон боец-мма мма каратист кикбоксер хабиб конор брюс-ли джеки-чан рокки
боксёр orange spiky strong: goku son-goku super-saiyan saiyan kakarot vegeta gohan gogeta vegito broly dragonball dbz piccolo frieza goku-ultra-instinct ultra-instinct deku all-might allmight bakugo jotaro jojo dio giorno killua gon гоку веджет вегет сайян супер-сайян супер-саян саян деку джоджо дио джотаро
сумоист: sumo-wrestler sumo-wrestlers sumos e-honda сумоисты
качок: bodybuilders muscle-man weightlifter powerlifter gym-bro gymbro gymrat gym-rat gym ronnie-coleman arnold schwarzenegger cbum strong-man strongmen heavyweight hercules heracles атлет качки тяжелоатлет штангист геракл геркулес фитнес-тренер шварценеггер ронни-колеман арнольд спортзал
качок mask: wrestler wrestlers wwe john-cena cena undertaker rey-mysterio hulk-hogan luchador roman-reigns stone-cold nacho-libre реслер рестлер борец борцы джон-син
футболист: footballers soccer-player football-player messi ronaldo cristiano cristiano-ronaldo cr7 neymar mbappe goalkeeper goalie quarterback patrick-mahomes mahomes linebacker tom-brady nfl player players referee месси роналду неймар мбаппе футболисты вратар волейболист дзюба арбитр акинфеев
супергеро: супермен superman superheroes superheros super-hero superhuman super-man heroes heros supergirl wonder-woman wonderwoman captain captain-america captian-america cap-america captain-marvel avenger avengers mr-incredible incredibles homelander shazam flash-hero the-flash wolverine logan cyclops-hero robin-hero nightwing marvel dc antihero omni-man omniman invincible-hero kick-ass kal-el супергерой супергерои мстител мистер-исключительн капитан-америк чудо-женщин росомаха-герой хоумлендер флеш марвел
супергеро dark black: batman batmen bat-man bruce-wayne the-batman dark-hero moon-knight бэтмен бетмен бэтман
супергеро red mask: deadpool deadpol dedpool daredevil red-hood дэдпул дедпул
шахтёр: miners minecraft-player minecrafter crafter drillman gold-miner шахтеры копател майнкрафтер
строител: builders construction-worker constructor bob-the-builder engineer-builder bricklayer architect fix-it-felix wreck-it-ralph ralph строители каменщик архитектор ральф боб-строител маляр штукатур прорабы
фермер: farmers gardener gardeners old-macdonald cowhand shepherd-man farm huntsman-farmer фермерш садовник пастух агроном колхозник дачник огородник
рыбак: fishermen fisher-man fisher angler-man рыбаки рыболов
санта: santa-claus santaclaus saint-nick father-christmas st-nick kris-kringle sant santa-clause дед-мороза дедушка-мороз мороз-иванович морозко клаус санта-клаус
санта angry: krampus evil-santa крампус
снеговик: snowmen olaf snow-man frosty-the-snowman snow-men снеговики олаф снежн-баб
эльф: elves elfs high-elf dark-elf legolas link zelda dobby fairy fairies pixie pixies tinkerbell tinker-bell tooth-fairy fairy-godmother nymph sprite sylph эльфы добби фея феи фей зубная-фея пикси нимф леголас линк эльфийк
эльф christmas: elf-on-the-shelf elf-on-a-shelf buddy-the-elf christmas-elf
гном: dwarves dwarfs gnomes garden-gnome gimli dwarven hobbit hobbits frodo bilbo leprechaun leprechauns smurf smurfs papa-smurf minion minions bob-minion oompa-loompa хоббит фродо бильбо гномы лепрекон смурф смурфик миньон миньоны гимли лилипут
гоблин: goblins hobgoblin gollum kobold bokoblin green-goblin dobbin goblen gremlin-goblin голлум кобольд гоблины хобгоблин
орк: orcs uruk-hai uruk ork orks warcraft thrall ogre-warrior орки урук урук-хай гаррош
минотавр: minotaurs bullman bull-man satyr centaur centaurs faun baphomet кентавр сатир фавн
русалк: mermaids siren sirens little-mermaid ariel-mermaid merfolk sea-princess русалочк ариэль ундин наяд
бог: gods goddess deity deities odin loki ares apollo hades athena hera aphrodite hermes artemis cronus kronos zeuss poseiden thor-god ra-god jupiter-god allfather titan-god primordial creator overlord supreme omnipotent боги богиня богин один локи арес аполлон аид афина гера гермес перун велес сварог будда кронос тор-бог громовержец
бог angry red: kratos god-of-war gow кратос
нуб: noobs newbie nooby roblox-noob noob-guy roblox-character robloxian robloxians roblox-player bacon-hair bacon-hairs baconhair roblox-guy guest guest-666 1x1x1x1 builderman john-doe jane-doe нубик нубы нубас нубяра бекон-роблокс роблоксер лох дно крестик-нуб чайник-игр
нуб cool: pro pros gamer gamers pro-gamer pro-player progamer профи прошник геймер геймеры игрок игроки киберспортсмен про
нуб serious: discord-mod reddit-mod moderator mod mods admin admins administrator discord redditor reddit owner модератор модер админ админы дискорд
курьер: delivery-guy delivery-man deliveryman postman mailman mail-man pizza-guy doordash uber-eats dasher почтальон курьеры самокатчик печкин яндекс-курьер разносчик pizza-delivery-guy pizza-delivery-man pizza-delivery pizza-delivery-driver pizza-boy
пугал: scarecrows straw-man strawman chimney-sweep страшила
спанчбоб: spongebob sponge-bob spongbob spunchbob sponge-bob-squarepants spongebob-squarepants губка-боб спанч спанч-боб мочалк
рыб star pink: patrick patrick-star патрик
шпион: spies james-bond bond 007 secret-agent double-agent agent-47 perry secret-service tom-cruise ethan-hunt kim-possible шпионы тайный-агент джеймс-бонд секретный-агент разведчик штирлиц
танк: tanks panzer tiger-tank t34 t-34 abrams sherman leopard-tank war-tank battle-tank tonk apc cannon-tank т34 т-34 танчик танки танк-т34 бтр броневик катюш самоходк
машин: cars truck-car vehicle automobile sedan suv jeep van minivan toyota honda bmw audi mercedes benz tesla tesla-car cybertruck cyber-truck ford mustang-car chevy subaru volkswagen vw prius civic nissan kia hyundai volvo mini-cooper herbie carz limo limousine convertible hatchback go-kart gokart kart golf-cart тачил лада приор девятк семерк бмв мерс мерседес ауди тойот волг запорожец уаз нива джип внедорожник лимузин тесла картинг ведро-с-болтами гелик гелендваген гелентваген порш ламборгини ламба феррари бугатти жигул копейк porsche lamborghini lambo ferrari bugatti g-wagon gwagon
гоночн: race-car racecars racing-car sports-car sportscar supercar super-car lamborghini lambo bugatti porsche mclaren lighting-mcqueen lightning-mcqueen mcqueen ka-chow formula-1 formula-one f1 f1-car hot-wheels hotwheels nascar koenigsegg corvette camaro dodge-charger gtr drift-car ferrarri маккуин молни-маккуин ламборгин ламба феррари порш бугатти спортивн-машин гоночн-машин формул-1
грузовик: trucks lorries semi semi-truck semitruck pickup pickup-truck monster-truck monstertruck monster-trucks dump-truck food-truck big-rig garbage-truck fire-truck firetruck fire-engine tow-truck трак монстр-трак грузовички мусоровоз газель пожарн-машин фура
автобус: buses school-bus schoolbus busses magic-school-bus battle-bus double-decker troll-bus автобусы школьн-автобус пазик газелька
поезд: trains locomotive steam-train thomas thomas-the-tank thomas-the-train subway metro bullet-train monorail поезда метро локомотив тепловоз сапсан трамвай томас паровозик
трактор: tractors combine-harvester harvester lawnmower lawn-mower lawnmover plow белаз трактор-беларус газонокосилк
экскаватор: digger backhoe steamroller steam-roller crane-truck forklift fork-lift cement-mixer construction-vehicle loader wrecking-ball каток погрузчик кран подъемный-кран бетономешалк экскаваторы самосвал асфальтоукладчик асфальтоукладк асфальтоуклад грейдер бетоноукладчик дорожн-каток дорожн-машин дорожн-техник бурильн-установк ямобур road-roller asphalt-paver paver grader jackhammer-truck crane
такси: taxis cab uber lyft taxi-driver яндекс-такси
скор: ambulances скорая-помощ скорую
мотоцикл: motorbike motor-bike dirt-bike dirtbike motorcycles harley-davidson quad-bike atv quad мотик квадроцикл моцик
скейт wood: hoverboard hover-board surfboard snowboard сноуборд гироскутер серф
мотоцикл wood: sled heelys роликов санк сани санях лыж
корабл: ships boats pirate-ship sailboat yacht titanic cruise-ship battleship warship aircraft-carrier canoe kayak raft speedboat ferry galleon viking-ship gondola tugboat flying-dutchman корабли линкор авианосец титаник катер плот байдарк каноэ паром корабль-призрак кораблик пароход баржа
подлодк: submarines u-boat yellow-submarine подводн-лодк подводная-лодк подводн-лодка
самолёт: planes airplanes aeroplane aircraft jets jet-plane fighter-jet fighterjet jetfighter fighter-plane f16 f-16 f22 f-22 f35 f-35 su-57 bomber b2 b-2 stealth-bomber airbus boeing 747 glider jumbo-jet private-jet war-plane ww2-plane истребители бомбардировщик самолеты кукурузник боинг су-57 миг аэробус планер
самолёт paper: paper-plane paper-airplane paper-airplanes paperplane бумажн-самолет бумажный-самолетик самолетик
вертолёт: helicopters helicoptor heli choppers attack-helicopter apache copter gyrocopter rc-helicopter hellicopter апач вертолеты вертушк-воздуш вертолетик ми-8 ми-24 черная-акул
нло: ufos flying-saucer saucer mothership alien-ship тарелк летающ-тарелка звездолет-чуж
дрон: drones quadcopter quad-copter spy-drone predator-drone satellite sputnik hubble satelite спутник спутники дроны мкс
холодильник: fridges refridgerator refrigirator frige freezers ice-box icebox air-conditioner ac mini-fridge vending-machine vending кондиционер холодос морозильник торгов-автомат автомат-с-газировк cooling-fan
тостер: toasters toster toast тост тосты гренк grilled-cheese panini subway-sandwich blt sub бутики
чайник: teapots kettles tea-pot tea boba bubble-tea чай чаек заварк самоварчик кипяток teacup
кружк: mugs cups coffee-cup coffee-mug latte espresso cappuccino frappuccino starbucks hot-chocolate cocoa beaker cofee coffe кофеек капучин латте эспрессо какао стаканчик бокал чашка
кактус: cacti cactuses prickly-pear cactuss saguaro cactus-man кактусы колючк
пицц: pizzas piza pizzza pineapple-pizza pepperoni-pizza calzone dominos pizza-hut pizza-slice slice-of-pizza pissa пиццы пицуля пица додо пеперон
банан: bananas banan bannana banana-peel bananna nanner plantain peely bananaman banana-man bananas-in-pyjamas банановая-кожур бананчик
торнадо: tornados tornadoes tornadow twister cyclone typhoon hurricanes whirlwind vortex waterspout dust-devil tornato ураганы вихр вихрь тайфун циклон смерчи воронк
арбуз: watermelons melon melons watermellon cantaloupe дын дыня арбузик
яблок: apples aple golden-apple pear pears peach peaches plum fruit fruits mango papaya kiwi guava apple-man annoying-orange-apple груш персик слив фрукт киви манго хурма гранат-фрукт нектарин яблочк
апельсин: oranges orang mandarin lemon lemons lime-fruit limes grapefruit citrus annoying-orange clementine лимон лайм грейпфрут цитрус апельсинк
клубник: strawberries strawbery cherries berries blueberry blueberries raspberry raspberries grape grapes blackberry cranberry strawberry-man виноград черник смородин ежевик клюкв ягодк клубничк
ананас: pineapples pinapple pineaple spongebob-house durian ананасик дуриан
тыкв: pumpkins pumkin jack-o-lantern jackolantern jack-o squash halloween-pumpkin pumpkin-man pumpkin-king eggplant aubergine zucchini тыквенн баклажан кабачок кабачк хэллоуин-тыкв свекл редиска
гриб: mushrooms shroom shrooms fungus fungi toad-mario goomba mooshroom truffle mushrom musroom грибок грибочек поганк подберезовик боровик опят шампиньон
бургер: burgers cheeseburger hamburgers cheeseburgers big-mac bigmac mcdonalds whopper burger-king krabby-patty krabbypatty borger buger mcburger patty-burger happy-meal бигмак крабсбургер макдональдс макдак бургеркинг вкусно-и-точк двойной-чизбургер
кур meat: fried-chicken chicken-wing chicken-wings chicken-leg drumstick kfc-chicken roast-chicken wingstop крылыш крылышк окорочок куриная-ножк кфс
шаурм: shawerma kebabs doner gyro burritos taco tacos quesadilla enchilada nachos nacho burito wrap taco-bell fajita steak steaks meatball meatballs meat beef beefsteak ribs rib bbq barbecue meatloaf стейк шашлык мясо котлет котлетк фрикадельк тефтел шаурмечн шавух шаверм тако начос буррито кебаб люля-кебаб
хот-дог: hot-dog hotdogs hot-dogs glizzy glizzys hod-dog хотдоги
суши: sushis sashimi california-roll maki nigiri onigiri rice rice-ball tofu wasabi sushi-roll fish-and-chips суши-рол рис рисов роллы онигири васаби плов ролл
торт: cakes cupcakes birthday-cake wedding-cake cheesecake muffin muffins brownie brownies pie pies apple-pie pastry tart eclair pudding dessert tiramisu creampuff cake-pop cookie cookies oreo oreos chocolate-chip-cookie biscuit croissant churro churros cinnamon-roll cinnamon-rolls macaron тортик пирог пирож пирожок пирожк кексик печень печеньк печенюх вафл эклер брауни маффин чизкейк круассан круасан десерт пудинг ватрушк булочк-с-корицей орео наполеон-торт рулет пряник плюшк
пончик: donuts doughnuts dunkin krispy-kreme bagel bagels pretzel pretzels donut-man бублик баранк бараночк крендел сушк-баранк донат пончики
морожен: ice-creams icecreams ice-cream-cone ice-cream-man popsicle popsicles sundae gelato frozen-yogurt snowcone sorbet milkshake milk-shake smoothie smoothy icecream-cone icee slushie slurpee эскимо рожок мороженка коктейл молочн-коктейл смузи фруктов-лед
яйц: eggs egg-man eggman humpty humpty-dumpty gudetama easter-egg fried-egg scrambled-eggs omelette omelet huevo dr-eggman eggs-benedict яичко омлет глазунь эггман киндер киндер-сюрприз
хлеб: breads breadstick bun buns garlic-bread loaf-of-bread loaves french-toast flatbread naan pita brioche breadman bready pan-de хлебушек булочк буханк хлебец лаваш лепешк сухар батончик-хлеб бурекас чебурек чебурек-жирн беляш самса хачапур сырок-хлеб чиабатт бутерброд бутер sandwich sandwiches sandwhich сэндвич сандвич
сыр: cheeses cheddar mozzarella parmesan swiss-cheese cheez string-cheese gouda feta queso сырок сырк плавленый-сыр моцарелл пармезан творог творож сырник чеддер
морков: carrots carot baby-carrot carrott морковочк морковк
огур: cucumbers pickles pickle-rick zuchini gherkin cuke picle огурчик соленый-огурец соленые-огурц корнишон огурцы
помидор: tomatoes tomatos tomatoe ketchup ketchup-bottle bob-the-tomato помидорк томаты кетчуп помидоры
лук: onions garlics leek scallion shallot onion-ring onion-rings луковиц чеснок лучок чиполлино
кукуруз: corns corn-cob corncob corn-on-the-cob maize cornstalk cornman кукурузк початок
морков green: vegetable vegetables veggie veggies broccoli brocoli lettuce cabbage kale celery radish spinach asparagus peas pea pea-shooter peashooter salad beans bean pepper peppers bell-pepper chili chilli chili-pepper jalapeno artichoke beet turnip cauliflower овощ овощи капуст брокколи салат укроп петрушк перец перц горох горошек фасол репа репк оливье винегрет горохострел
борщ: soups borsch borscht stew broth chowder chili-soup alphabet-soup soup-bowl супы щи солянк уха окрошк рассольник бульон похлебк супчик борщик
борщ hot: pho udon curry mac-and-cheese macaroni macaroni-and-cheese mac-n-cheese pasta spaghetti spagetti lasagna spaghetti-monster flying-spaghetti-monster fettuccine alfredo meatball-spaghetti макарон макарошк макароны паста спагетти лазань вермишел карри болоньез
блин: pancakes waffle waffles crepe crepes flapjack pancake-stack hotcakes syrup maple-syrup блинчик оладуш оладьи блины блинч вафли
шоколад: chocolates chocolate-bar kitkat kit-kat snickers hershey hersheys twix mars-bar nutella reeses reese milky-way-bar choclate choco-bar wonka-bar шоколадка сникерс твикс марс-батончик баунти нутелл милка аленк киткат
шоколад soft: peanut-butter peanutbutter peanut-butter-jelly peanut-butter-and-jelly pbj peanut peanuts pb-and-j nut nuts walnut almond cashew арахис орех орешек орешк арахисов-паст семечк семк миндал фундук
дышит gun: огнемет огнемёт flamethrower flame-thrower
космонавт: скафандр spacesuit space-suit
конфет: candies candy-cane candycane gummy gummies gumball skittles skittle lollipops jelly-bean jellybean jellybeans jawbreaker sour-patch sour-patch-kids sourpatch m-and-m jolly-rancher gum-drop taffy caramel-candy sugar-cube mentos bubble-gum-candy конфетк карамельк чупа-чупс чупачупс мармелад мармеладк ириск жвачк жвачка жевательн-резинк жува скитлс рафаэлк ментос mentos sprinkles
кол: пиво пива пивом пивко beer beers лимонад лимонада лимонадом soda-can sodas coca-cola cocacola coke-can pepsi sprite-soda fanta dr-pepper drpepper mountain-dew mtn-dew mtndew root-beer lemonade juice juice-box juicebox orange-juice apple-juice prime prime-bottle prime-drink gatorade capri-sun koolaid kool-aid kool-aid-man soda-bottle soup-can bottle bottles water-bottle can-of-soda газиров кока-кол кокакол пепси спрайт фанта лимонадик квас сок соки морс компот бутылк банка байкал-лимонад дюшес тархун буратино-лимонад добрый-кол
молок: milk-carton milks yogurt yoghurt yogourt whipped-cream cream butter mayo mayonnaise mayonaise sour-cream-milk mustard-bottle ranch hot-sauce sauce sriracha tabasco молочко йогурт ряженк сметан сливк масло майонез майонезик соус горчиц сгущенк кефирчик айран простокваш
дерев: trees willow maple bonsai redwood sequoia palm-tree palmtree oak-tree whomping-willow ent-tree bamboo-tree log logs stump wood-log bush bushes branch branches stick sticks twig plank planks wooden-stick деревья пальма ива клен осин ясень рябин бревн полено полен пенек пень куст кустик палка палк ветк ветка доска досок дубин-дерев баобаб дровин дров
дерев angry: evil-tree
дерев plant: plant plants vine vines leaf leaves-pile grass seaweed kelp moss fern bamboo-shoot herb algae lily-pad venus-flytrap venus-fly-trap flytrap piranha-plant carnivorous-plant monstera seedling sprout растен растени трава лист листик лиана мох папоротник водоросл венерин-мухоловк мухоловк крапив борщевик лопух сорняк росток фикус бамбук подорожник
ёлк: christmas-trees xmas-tree x-mas-tree xmastree pine-tree pinetree spruce fir fir-tree evergreen елочк елоч новогодн-елк новогодняя-елк шишк ель елка
цвет: flowers roses sunflowers tulip tulips lily lilies orchid daisies lotus dandelion blossom cherry-blossom bouquet-flowers petunia rafflesia corpse-flower rose-with-thorns violet-flower цветы цветочек розы розочк мак маки одуванч лилия лили орхиде пион незабудк букет сирень-цвет гвоздик василек лотос сакур клумб
камен: rocks pebble pebbles boulder boulders bricks stones cobblestone gravel rocky-rock roxy cinder-block concrete-block onix geodude anvil наковальн камешек валун кирпичи булыжники галька щебень шлакоблок бетон плита-камен асфальт бордюр
камен soft: pet-rock
гор: mountains mount hill cliff everest mount-everest icebergs k2 fuji glacier скала-гор холм утес айсберги ледник горы
вулкан: volcanos volcanoes volcanic lava-mountain vulcano magma-chamber geyser earthquake earth-quake землетряс гейзер вулканы извержен
огон лава: lava-lake lava-pool
дом: houses mansion cabin hut shack cottage apartment apartments skyscraper skyscrapers igloo tent treehouse tree-house haunted-house hotel motel garage shed hospital school school-building jail prison wall wall-of-bricks brick-wall bridge store shop mall walmart supermarket tiny-home factory door doors-wood window windows roof garage-door floor fence gate barn windmill lighthouse gas-station restaurant library restroom-building домики избушк избушка-на-курьих школа здание многоэтажк хрущевка панельк подъезд гараж сарай забор дверь двер окно окн стена стен мост тюрьм больниц отел гостиниц магазин пятерочк магнит-магаз ларек палатк шалаш юрта небоскреб завод мельниц маяк крыша балкон лифт elevator
замок: castles towers fort palace kingdom eiffel-tower eiffel big-ben tower-of-pisa leaning-tower pyramid pyramids statue-of-liberty dungeon citadel hogwarts-castle bouncy-castle дворец дворц пирамид кремль эйфелев эйфелева-башн останкин статуя-свобод бастион цитадел башенк подземель
собор: churches cathedrals mosque synagogue shrine monastery altar taj-mahal церковь монастыр часовн мечет алтар
телевизор: tvs televison t-v screen big-screen projector movie cartoon cinema theater movie-theater billboard hologram-tv cctv телек телики экран проектор кинотеатр мультик фильм телевизоры
телевизор toy: gaming-console console xbox ps5 ps4 playstation nintendo switch-console nintendo-switch wii gameboy game-boy arcade arcade-machine атари atari приставк плейстейшн плойк иксбокс игров-автомат денди тамагочи
телефон: telephone telephones phones cellphones mobile-phone samsung galaxy-phone android-phone iphones iphone-15 iphone-16 ipad tablet tablets smart-phone nokia blackberry-phone tiktok tik-tok instagram whatsapp snapchat youtube facebook twitter siri alexa google айпад планшет самсунг нокиа тикток тик-ток ютуб вотсап ватсап телега телеграм алиса-колонк гугл сири алекса мобильник смарт-час айфон-15 айфоны тел
компьютер: computers laptops pcs gaming-pc gamingpc gaming-computer chromebook macbook mac desktop server servers hard-drive usb usb-stick server-rack supercomputer windows-xp linux windows-computer ноут ноутбуки системник сервер флешк процессор геймерск-пк компик сканер макбук датацентр
видеокарт: rtx rtx-4090 rtx-5090 rtx4090 4090 5090 gtx nvidia graphics-cards video-card cpu motherboard processor chip-gpu ртх видюх видяха видик материнк мать-плат нвидиа видеокарты
клавиатур: keyboards mechanical-keyboard keyboard-warrior typewriter mousepad computer-mouse gaming-mouse клава клавы компьютерн-мыш печатн-машинк
утюг: irons ironing-board steam-iron hair-dryer hairdryer blow-dryer curling-iron фен плойка-волос утюжок
стиральн: washing-machine washing-machines dryer dishwasher washer-machine laundry-machine laundry стиралка посудомойк посудомоечн
микроволновк: microwaves microwaved ovens stoves air-fryer airfryer blender mixer grill cooker pressure-cooker crockpot slow-cooker rice-cooker juicer pot pots pan-pot frying-pan cauldron микроволн свч печь духовка блендер миксер мультиварк гриль плита кастрюл сковородка кастрюля казан мангал аэрогрил котел-ведьм мясорубк печка вафельниц
пылесос: vacuums vacuum-cleaner vaccum vaccuum vacum vacuums-cleaner hoover dyson leaf-blower leafblower пылесосы моющ-пылесос
пылесос wood: mop broom brooms broomstick метла швабра веник швабр ершик
унитаз: toilets toilet-bowl toliet porta-potty potty restroom bathroom shower sink urinal bidet сортир толчок туалеты душ раковин горшок биде унитазик вантуз-унитаз
муми paper: toiletpaper paper-towel paper-towels toilet-paper-mummy салфетк
кроват: beds couches sofas throne bench beanbag bean-bag bunk-bed hammock futon table tables desk desks трон скамейк лавочк диваны диванчик кровати раскладушк стол стола столик парт парта тумбочк матрас гамак
шкаф: wardrobes closets dresser bookshelf book-shelf shelf cabinet cupboard drawer drawers bookcase mirror mirrors шкафы полк полка зеркал зеркало тумб сервант комоды стенк-мебел
ламп: lamps lights flashlight flash-light lightbulb light-bulb chandelier lava-lamp lanterns street-light streetlight light-saber-lamp фонарик фонарь лампочка люстр лампы прожектор гирлянд маячок торшеры
час: clocks watch watches grandfather-clock stopwatch timer cuckoo-clock wristwatch rolex часики секундомер таймер метроном ролекс
книг: books textbook textbooks math-book mathbook dictionary encyclopedia spell-book bible comic comics comic-book notebook diary newspaper magazine paper papers sheet-of-paper worksheet test test-paper report-card letter newspaper-man envelope книжк книги учебники комикс комиксы журнал газет газета письмо двойка двойк экзамен контрольн егэ бумага бумаг бумажк лист-бумаг домашка-по-мат энциклопед
карандаш: pencils pens crayon crayons markers highlighter paintbrush paint-brush chalk eraser erasers ruler rulers scissors stapler glue glue-stick gluestick tape duct-tape ducktape protractor paint pencil-case sharpener ручки фломастер мелок мел ластик стирательн линейк циркул клей клеек скотч степлер кисточк кисть краск точилк пенал маркеры карандаши изолент ножниц
сундук: chests treasure-chest treasure coffin casket locker safe vault backpack-monster bag bags lunchbox lunch-box purse-bag trunk-box сундуки клад сокровищ гроб сейф портфель сумка сумк авоськ пакет пакетик мешок
мусор: garbage-man garbageman trash-bag trashbag garbage-bag dumpster-fire litter junk fart farts diaper dung sewage buckets trash-man oscar-the-grouch помойн пук отход ведро ведерк хлам
носок: socks stinky-sock sock-puppet sockpuppet stocking stockings puppet puppets muppet elmo gonzo glove mitten mittens носки носочек варежк перчатка марионетк вонючий-носок чулок
тапок: shoes slippers boots flip-flop flip-flops flipflop flipflops croc-shoe high-heel high-heels heels sandal sandals yeezy yeezys sneakerhead slides rainboots тапки тапочк ботинки туфл валенок валенк сапоги сланцы шлепанц шлепк калош сандал лапоть лапти
штан: trousers shorts underpants undies boxers-shorts hoodie-man shirt shirts t-shirt tshirt jacket coat sweater dress skirt pajamas pyjamas onesie suit-of-clothes jean hoodies cape-cloth socks-and-pants штаны трусы трусишк футболк рубашк куртк пальто шуб кофт свитер плать юбк шорт пижам джинсы колготк одежд толстовк худи лосин треник треники
зонт: umbrellas parasol зонтики парашют parachute
подушк: pillows blankets cushion mattress plushies-pile pillow-pet body-pillow mattresses подушки одеяло плед матрасик ковер ковр carpet rug carpets rugs flying-carpet magic-carpet ковер-самолет ковр-самолет towel towels полотенц curtain curtains шторы занавеск
зверь soft toy: plushie plush stuffed-animal stuffed-animals stuffy stuffie squishmallow squishmallows plushies cuddly-toy плюшев-игрушк мягк-игрушк плюшк-игрушк чебурашк чебурек-чебурашк смешарик смешарики лунтик нюша лосяш бараш-смеш копатыч совунья кар-карыч пин-смеш ждун
гитар: guitars electric-guitar bass-guitar violins ukulele banjo cello harp bass балалайк укулеле бас-гитар виолончел арфа контрабас домр баян аккордеон гармошк accordion
барабан: drums drum-set drumset труба трубу трубой трубы pianos grand-piano keytar synth trumpet trumpets saxophone flute flutes trombone tuba clarinet harmonica xylophone recorder kazoo whistle bell bells gong orchestra-drum пианино фортепиано синтезатор труба трубы саксофон флейта флейт дудк свисток тромбон барабаны ксилофон звонок колокол колокольч бубен
кубик: cubes dices legos lego-brick lego-bricks lego-block toys block blocks minecraft-block dirt-block grass-block jenga domino dominoes tetris tetromino rubik rubiks rubiks-cube rubix rubix-cube d20 yo-yo yoyo fidget fidget-spinner fidgetspinner spinner chess chess-piece pawn checkers monopoly uno uno-card uno-reverse uno-reverse-card card cards playing-card playing-cards deck-of-cards jack-in-the-box slinky nerf-toy puzzle puzzles marbles spinning-top hot-wheel game-piece кубики лего-куб конструктор домино тетрис кубик-рубик рубик спиннер йо-йо поп-ит симплдимпл шахмат пешк ферзь ладья карта-уно уно карты карточк игральн-карт пазл юла неваляшк волчок-игрушк игрушка игрушки машинка-игрушк
звезд: stars superstar starfish star-fish gold-star north-star neutron-star starman mario-star asterisk звездочк морск-звезд сверхновая звезды
сердц: hearts lovers valentine valentines heartbeat human-heart сердечко валентинк
кроват: nap bedtime
сердц: tooth teeth-tooth finger ear nose foot toe leg-bone hand head зуб нос ухо палец рука голова brain brains lungs kidney stomach liver organ organs мозг мозги печень-орган желудок почк
монет: coins golden-coin gold-coin quarter penny dime nickel dollars bills bucks euro euros pound money-bag moneybag cash-money robuxs bitcoins crypto dogecoin nft credit-card gold-bar gold-bars gold-ingot jackpot bank stonks деньги деньга денежк рубль рубли робукс робуксы евро доллары копейк крипт криптовалют слиток золот-слиток золотой-слиток купюр кошелек кошельк банк банкомат стонкс
алмаз: diamonds crystals gems rubies emeralds sapphires jewel jewels jewelry amethysts pearl pearls ring rings diamond-ring infinity-stone infinity-stones diamond-block chaos-emerald алмазы кристаллы бриллианты самоцвет жемчуг жемчужин кольцо кольц украшен изумруды рубины драгоцен
подар: gifts presents boxes cardboard-box cardboard-boxes loot-box lootbox mystery-box package-box amazon-box amazon-package parcel birthday-present christmas-present crate crates коробка коробки посылк картонная-коробк лутбокс ящик яшик подарки подарочек новогодн-подарок
ракет: rockets rocketship rocket-ship space-ship spaceships spacecraft space-shuttle spacex starship falcon-9 missiles icbm torpedoes nuke-rocket millenium-falcon millennium-falcon rocketship-man x-wing tie-fighter jetpack rocket-league ракеты космическ-корабл космолет шаттл звездолет космокорабл торпед
планет metal weapon: death-star deathstar звезда-смерт
свеч: candles birthday-candle wax torches lighter matchstick зажигалк свечи свечка олимпийск-огонь
снежинк: snowflakes snowball snow-ball snowballs blizzard snowstorm snow-storm ice-cube icecube ice-cubes ice icicle icicles snow-pile hail avalanche ice-block ледышк сосулька сосульк снежок снежк метель вьюг пург лавин кубик-льд лед градина сугроб мороз
огон: fires flames bonfire fireball fire-ball fireballs wildfire inferno firestorm ember embers fire-monster fire-elemental campfires calcifer campfire-man огонек пожар костер фаербол огненн-шар пожары уголь угол угольк
огон lava: lava lava-monster magma lava-lamp-monster fire-lava лава магма
вода: waters ocean oceans sea seas river rivers lake lakes waterfall puddle pond rain raindrop raindrops flood tidal-wave tidalwave waves whirlpool splash water-elemental tsunamis h2o water-monster tears pee капля лужа лужиц река реки озер озеро море моря океан дождь дождик водопад водоворот цунами волна потоп наводнен слез ручей фонтан fountain болото
меч: swords long-sword longsword broadsword broad-sword excalibur energy-sword-thing blade-man master-sword buster-sword great-sword greatsword katana-sword katanas-sword knife knives dagger daggers butter-knife kitchen-knife butterfly-knife kunai shuriken axe axes battle-axe spoon spoons sabre arrow arrows machete chef-knife swiss-army-knife pitchforks harpoon мечи кинжалы нож ножик ножи клинок шпага сабля топор топоры секир ложк ложка алебард коса-смерт мачете сюрикен стрела кирка
меч laser light: lightsaber lightsabers light-saber laser-sword световой-меч светов-меч джедайск
рыцар light: jedi jedis luke-skywalker luke obi-wan obiwan anakin anakin-skywalker darth-maul sith джедай джедаи ситх люк-скайуокер энакин оби-ван
молот: hammers mjolnir mjölnir sledgehammer sledge-hammer mallet jackhammer jack-hammer drill drills screwdriver screwdrivers wrench wrenches toolbox tool-box tool tools nail nails saw power-drill sledge club clubs bat baton shovel shovels pickaxe pickaxes pick-axe diamond-pickaxe crowbar pliers молотки молоточек кувалд дрель перфоратор отвертк гаечн-ключ инструмент гвозд гвоздь болт шуруп шурупов лопат лопата лом монтировк дубинк кайло бур стамеск рубанок рулетк
молот sharp loud: chainsaws-man buzzsaw saw-blade sawblade circular-saw пила болгарк циркулярк
танк gun: gun guns pistol pistols rifle rifles shotgun shotguns machine-gun machinegun minigun mini-gun ak47 ak-47 ak glock deagle desert-eagle revolver uzi awp m16 ar15 bazooka rpg rocket-launcher cannon cannons canon turret turrets sentry sentry-gun laser-gun laser-guns raygun ray-gun nerf-gun nerfgun catapult trebuchet weapon weapons blaster blasters laser lasers laser-cannon railgun плазмомет пистолет пистолетик автомат калаш калашников ружь ружье дробовик винтовк пулемет миномет базук гранатомет пушка пушк турель турел катапульт лазер лазерн-пушк бластер оружие гаубиц зенитк нерф
рыцар shield: shield shields captain-america-shield щит щиты
рыцар armor: armor armour diamond-armor netherite-armor gold-armor iron-armor suit-of-armor доспехи доспех брон броня
молот wood: bow bows bow-and-arrow bow-and-arrows crossbow longbow арбалет удочк fishing-rod whip кнут
штан hat: hat hats top-hat cap caps beanie crown crowns helmet helmets wig wigs tie ties шляпа шляпы шапка шапк кепка кепк корона короны корон шлем шлемы парик ушанк каска галстук sunglasses glasses очки mask masks маска маски
нейросет: neural-network ais artificial-intelligence a-i gemini grok copilot deepseek openai chat-gpt chatbot chat-bot gpt-4 gpt4 gpt-5 gpt5 skynet hal-9000 jarvis algorithm robot-ai ai-robot language-model prompt anthropic perplexity нейронк нейронка чат-бот чатбот чат-гпт искусственн-интеллект искусственный-интеллект дипсик гемини джарвис скайнет алгоритм промпт гигачат
монстр dream dark: nightmare nightmares bad-dream night-terror sleep-paralysis sleep-paralysis-demon кошмар кошмары сонный-паралич
монстр dirty: dirt mud sand sandman sand-monster quicksand dust dust-bunny пыль грязь песок зыбуч-песк глина
монстр water old: loch-ness loch-ness-monster nessie lochness lochness-monster лох-несс лох-несск несси
монстр many: army horde legion apocalypse
монстр funny pink: brainrot italian-brainrot brain-rot брейнрот
робот spooky doll: poppy mommy-long-legs mommy-longlegs m3g4n squid-game-doll young-hee кукла-из-игры
человек mask: squid-game squidgame player-456 front-man pink-soldier игра-в-кальмара
angry: fuming irate hangry malicious hostile aggressive grrr mad-as-hell raged vengeful wrathful бешенный агрессивн раздражен
scary: spoopy eerie nightmarish cursed uncanny horrific grotesque жуть стремн
sly: mischievous slippery ninja-like shady плутоват
happy: joy excited hyper hyped laughy delighted jolly merry радост довольн прикольн угарн ржачн
sad: heartbroke crybaby sobby melancholy gloomy-sad depresso плакс уныл тосклив
cute: qt cutie cuteness cutie-pie adorbs lovable precious huggable snuggly fluffly кавайн
cool: sick nasty fire-af bussin poggers pog yolo fly-af cracked gangsta gangster-style thug-life savage-cool skibidi-sigma steezy drippy crazy-cool классн клев офигенн топ имбов имба зачетн нереальн шикарн прокачанн потрясающ
strong: strength stronk strongk forceful tanky hench herculean bulky sturdy mighty-strong strongset силен сильный-пресильн непробиваем неубиваем
fast: faster-than-light sonic-speed zooming zoom zoomy fastly speeding quicker lightning-fast спидран
smart: big-brain bigbrain galaxy-brain iq 200-iq 1000-iq вумн
dumb: smooth-brain smoothbrain dopey dopy дебильн дурачок тупиц
lazy: slowpoke sleepyhead sluggish slo-mo slow-motion napping
giant: gaint gient bigg biggie biger enourmous masssive supermassive planet-sized building-sized skyscraper-sized city-sized 100-foot 10-foot 50-foot 1000-foot ten-foot xxl xl xxxl огроменн большущ большуч здоровущ преогромн гигансткий
tiny: tinyy baby-sized minuscule microscopic minature smallest littlest little-tiny itty-bitty teeny-tiny pint-sized малюсеньк махоньк крохотул мелюзг
fat: fatso fluffy-fat obeese chunky chunk hefty big-belly жиробас жиртрест
rainbow: rainbows rainbowy prism prismatic радуг
gold: goldish 24k 24-karat solid-gold gold-plated
black: jet-black blackish pitch-black
invisible: camouflaged camouflage camo-invisible cloaked
flying: fly-able airborne sky aerial небо
evil: bad-ass-evil corrupted-evil wickid twisted demented diabolical heartless
undead: revived resurrected reanimated
cyber: cybernetics techy high-tech hi-tech hightech ai-powered computerized киборгизир
magic: magick wizarding witchy spellbound voodoo-magic magics
explosive: explosives explody kabooming
fire: firey fyre on-fire flammable toasty fuego фаер
ice: icey icecold ice-cold frosted frostbite frostbitten freezy subzero-cold iced-out
electric: elektric eletric elictric static voltage high-voltage plasma-electric тесла-ток
water: watery-water aquatic hydro moist soggy damp
poison: poisoned poisionous poisonus poisin toxicc biohazard
spiky: spikey spikes-all-over barbed
space: spacey astral cosmos outer-space-y
hell: hells hell-fire hellfire from-hell
heaven: heavens sky-high
boss: bosses mini-boss raid-boss endboss
dance: danceing dancin
]]

-- Одно слово на картинке
local emoji = [[
🐱 cat 🐈 cat 😺 cat 😼 cat 🐶 dog 🐕 dog 🐩 dog 🐺 wolf 🦊 fox 🐻 bear 🧸 teddy 🐼 panda 🐨 koala 🦁 lion 🐯 tiger 🐅 tiger 🐮 cow 🐄 cow 🐂 bull 🐷 pig 🐖 pig 🐑 sheep 🐐 goat 🐴 horse 🐎 horse 🦄 unicorn 🦓 zebra 🦌 deer 🐰 rabbit 🐇 rabbit
🐭 mouse 🐁 mouse 🐀 rat 🐹 hamster 🐿 squirrel 🦔 hedgehog 🐘 elephant 🦣 mammoth 🦏 rhino 🦛 hippo 🐊 crocodile 🐢 turtle 🦒 giraffe 🐪 camel 🐫 camel 🦙 llama 🦝 raccoon 🐸 frog 🦨 skunk 🦥 sloth 🦦 otter 🦘 kangaroo 🐉 dragon 🐲 dragon 🦖 dinosaur 🦕 dinosaur 🦎 lizard
🦆 duck 🪿 goose 🐔 chicken 🐓 rooster 🐣 chick 🐤 chick 🐧 penguin 🦅 eagle 🐦 bird 🦉 owl 🦜 parrot 🕊 dove 🦩 flamingo 🦚 peacock 🦇 bat 🐍 snake 🪱 worm 🐛 caterpillar 🐌 snail 🐙 octopus 🦑 squid 🪼 jellyfish 👻 ghost ☁ cloud ☀ sun 🌞 sun 🌙 moon 🌚 moon 🌍 planet 🌎 planet 🌏 planet 🪐 planet ☄ comet 💣 bomb 💥 explosion
⚽ ball 🏀 ball 🏈 ball ⚾ ball 🎾 ball 😀 smile 😂 smile 🤣 smile 😎 cool 😡 angry 😠 angry 🤬 angry 😭 sad 😢 sad 😱 scared 🥶 cold 🥵 hot 🤡 clown 💩 poop 👽 alien 👾 monster 👹 demon 👺 goblin 😈 devil 👿 devil 💀 skeleton ☠ skeleton 🤖 robot 🎃 pumpkin 🧟 zombie 🧛 vampire 🧙 wizard 🧚 fairy 🧜 mermaid 🧝 elf 🦸 superhero 🥷 ninja 🤠 cowboy 👮 police 👷 builder 👨 man 👩 woman 👶 baby 👵 grandma 👴 grandpa 👸 princess 🤴 prince 👑 crown 🎅 santa ⛄ snowman ☃ snowman
🦠 virus 🐟 fish 🐠 fish 🐡 pufferfish 🦈 shark 🐋 whale 🐳 whale 🐬 dolphin 🦀 crab 🦞 lobster 🦐 shrimp 🕷 spider 🪲 beetle 🐞 ladybug 🪳 cockroach 🐜 ant 🐝 bee 🪰 fly 🦟 mosquito 🦋 butterfly 🦂 scorpion 🥔 potato 🍟 fries 🥟 dumpling 🍕 pizza 🍔 burger 🌭 hot-dog 🌮 taco 🌯 burrito 🍣 sushi 🍰 cake 🎂 cake 🧁 cupcake 🍩 donut 🍪 cookie 🍦 ice-cream 🍨 ice-cream 🥚 egg 🍞 bread 🥖 baguette 🧀 cheese 🥕 carrot 🥒 cucumber 🍅 tomato 🧅 onion 🧄 garlic 🌽 corn 🍿 popcorn 🍜 ramen 🍲 soup 🥞 pancake 🍫 chocolate 🍬 candy 🍭 lollipop 🥤 soda 🥛 milk ☕ coffee 🍌 banana 🍉 watermelon 🍎 apple 🍊 orange 🍓 strawberry 🍒 cherry 🍍 pineapple 🍄 mushroom 🥑 avocado 🌶 pepper
🌵 cactus 🌲 christmas-tree 🎄 christmas-tree 🌳 tree 🌴 palm 🌸 flower 🌹 rose 🌻 sunflower 🌷 flower 🪨 rock ⛰ mountain 🗻 mountain 🌋 volcano 🏠 house 🏡 house 🏰 castle ⛪ church 📺 tv 📱 phone 💻 laptop 🖥 computer ⌨ keyboard 🚽 toilet 🛏 bed 🛋 couch 🪑 chair 💡 lamp 🔦 flashlight ⏰ clock ⌚ watch 📚 books 📖 book ✏ pencil 🗑 trash 🧦 socks 👟 shoe 👞 shoe 👖 pants ☂ umbrella ☔ umbrella 🎸 guitar 🎻 violin 🥁 drum 🎹 piano 🎲 dice 🧊 ice-cube ⭐ star 🌟 star ❤ heart 💖 heart 🪙 coin 💰 money 💵 money 💎 diamond 🎁 gift 🚀 rocket 🕯 candle ❄ snowflake 🔥 fire 💧 water 🌊 wave ⚔ sword 🗡 sword 🔪 knife 🔫 gun 🔨 hammer 🪓 axe 🛡 shield 🏹 bow ⚡ lightning 🌪 tornado 🌈 rainbow 🚗 car 🏎 racecar 🚚 truck 🚌 bus 🚂 train 🚜 tractor 🚕 taxi 🚑 ambulance 🚒 firetruck 🏍 motorcycle 🚲 bicycle 🛹 skateboard 🚢 ship ⛵ boat ✈ airplane 🚁 helicopter 🛸 ufo 🛰 satellite 🕶 sunglasses 🎩 tophat 🧠 brain 👁 eye
]]
return { text = text, emoji = emoji }
