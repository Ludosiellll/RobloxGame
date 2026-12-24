# Новые слова для словаря

Модели уже слеплены и лежат в `models/kit`. Предмет станет бойцом, когда в `Nouns.luau` появится строка с таким же `id`: `publish_kit.py` сам свяжет её с телом. Вещь заработает после строки `item(…)` в `Traits.luau`.

Стебли — начала слов, `a-b` — два слова подряд. «Занято» — слово уже ведёт в другое место, его надо оттуда убрать, иначе новое тело не выпадет. Характеристики на глаз, порядок `hp / power / speed / armor`.

## Предметы-тела

| id | По-русски | По-английски | Сетка | Тип | Цвета | hp/power/speed/armor | Приёмы | Занято |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `фри` | фри картошк-фри картофель-фри | fries french-fries | `th_fries` | предмет | #e4392b #ffd23c #b8860b | 4/6/8/3 | throw горячая соломка; swarm рассыпная порция | фри, картошк-фри, картофель-фри, fries, french-fries → Nouns: фри |
| `самокат` | скутер мопед | moped motor-scooter vespa | `th_scooter` | предмет | #2fc4b2 #ffd23c #2b2d34 | 5/6/9/4 | charge наезд; beam гудок | скутер, мопед, moped, motor-scooter, vespa → Nouns: самокат |
| `бак` | бак мусорн-бак помойк | wheelie-bin dumpster | `th_bin` | предмет | #3f8f5a #2f6b45 #2b2d34 | 8/5/3/7 | slam крышкой; throw объедки | бак, мусорн-бак, помойк, wheelie-bin, dumpster → Nouns: бак |
| `колонк` | колонк динамик сабвуфер | speaker speakers subwoofer boombox | `th_speaker` | предмет | #2b2d34 #ffb02e #5a636b | 7/7/3/6 | beam бас; slam гулкий удар | колонк, динамик, сабвуфер, speaker, speakers, subwoofer, boombox → Nouns: колонк |
| `геймпад` | геймпад джойстик контроллер | gamepad joystick controller | `th_gamepad` | предмет | #f4f6f8 #2f6fd8 #2b2d34 | 4/7/8/4 | shot комбо; cast читерский код | геймпад, джойстик, контроллер, gamepad, joystick, controller → Nouns: геймпад |
| `чемодан` | чемодан багаж | suitcase luggage | `th_suitcase` | предмет | #2f9f9a #c98a4a #ffcf33 | 7/5/4/8 | slam перевес; charge на колёсиках | чемодан, багаж, suitcase, luggage → Nouns: чемодан |
| `будильник` | будильник | alarm-clock sad-clock | `th_sadalarm` | предмет | #7a8fb8 #e9eef6 #2b2d34 | 5/6/6/4 | beam звонок; cast ещё пять минут | будильник, alarm-clock, sad-clock → Nouns: будильник |
| `энергетик` | энергетик энергос | energy-drink energy-can | `th_energy` | предмет | #1fbf6a #101418 #d9ff3c | 4/7/9/3 | beam шипучка; charge без сна | энергетик, энергос, energy-drink, energy-can → Nouns: энергетик |
| `суккулент` | суккулент кактус-в-горшке | succulent potted-cactus cactus-pot | `th_cactuspot` | предмет | #5fa84a #c96a3a #ff7fb0 | 6/7/2/7 | shot иголки; slam горшком | суккулент, кактус-в-горшке, succulent, potted-cactus, cactus-pot → Nouns: суккулент |
| `рюкзак` | рюкзак портфел ранец | backpack rucksack schoolbag | `th_backpack` | предмет | #e4572b #ffcf33 #2b2d34 | 6/5/5/7 | throw учебники; slam лямкой | рюкзак, портфел, ранец, backpack, rucksack, schoolbag → Nouns: рюкзак; рюкзак, портфел, backpack → Traits: backpack; ранец → Traits: jetpack |
| `вилк` | вилк | fork | `th_fork` | предмет | #c9d2d8 #8f9aa2 #5a636b | 4/8/7/4 | slash зубцы; charge укол | вилк, fork → Nouns: вилк; вилк, fork → Traits: trident |
| `пельмен-гигант` | пельмен-гигант пельмен вареник | giant-dumpling dumpling gyoza | `th_dumpling` | предмет | #f2dfc0 #fff6e6 #c9a878 | 8/5/3/5 | slam шлепок; beam кипяток | пельмен-гигант, вареник, giant-dumpling, gyoza → Nouns: пельмен-гигант; пельмен, dumpling → Nouns: пельмен |
| `роутер` | роутер вайфай | router wifi wi-fi | `th_router` | предмет | #22252b #4fe08a #5a636b | 4/6/8/5 | beam сигнал; heal перезагрузка | роутер, вайфай, router, wifi, wi-fi → Nouns: роутер |
| `скейт` | скейт скейтборд | skateboard skate | `th_skateboard` | предмет | #2b2d34 #ff5f9e #ffcf33 | 4/7/9/3 | charge с разгона; kick трюк | скейт, скейтборд, skateboard, skate → Nouns: скейт |
| `стул` | стул табурет | chair stool | `th_chair` | предмет | #c98a4a #d8362c #8f5b30 | 6/7/4/6 | slam ножкой; melee спинкой | стул, табурет, chair, stool → Nouns: стул |
| `ванн` | ванн ванна джакузи | bathtub bath-tub | `th_bathtub` | предмет | #f6f9fb #8fd8f5 #ffc83a | 9/5/2/8 | beam волна; heal пена | ванн, ванна, джакузи, bathtub, bath-tub → Nouns: ванн |
| `попкорн` | попкорн | popcorn | `th_popcorn` | предмет | #e4392b #fff6e6 #ffd98a | 4/6/7/3 | shot зёрна; swarm взрыв ведра | попкорн, popcorn → Nouns: попкорн |
| `доширак` | доширак лапш-быстр роллтон | cup-noodles instant-noodles ramen-cup | `th_noodles` | предмет | #e4392b #ffd98a #5fae3f | 5/6/6/4 | slash лапша-хлыст; beam кипяток | доширак, лапш-быстр, роллтон, cup-noodles, instant-noodles, ramen-cup → Nouns: доширак |
| `авокадо` | авокадо | avocado | `th_avocado` | предмет | #4f7a2a #dbe88a #8a5a2c | 6/6/5/5 | throw косточка; slam кожурой | авокадо, avocado → Nouns: авокадо |
| `диско-шар` | диско-шар дискошар | disco-ball mirror-ball | `th_discoball` | предмет | #dfe6ee #ff5fb0 #5ce0ff | 5/7/6/5 | beam зайчики; cast танцуй | диско-шар, дискошар, disco-ball, mirror-ball → Nouns: диско-шар |
| `шин` | шин покрышк | tire tyre | `th_tire` | предмет | #26282d #c3ccd2 #ffcf33 | 7/6/8/6 | charge накат; slam отскок | шин, покрышк, tire, tyre → Nouns: шин |
| `батарейк` | батарейк аккумулятор | battery batteries | `th_battery` | предмет | #26282d #c98a3a #5fdc6a | 5/8/6/6 | beam разряд; heal зарядка | батарейк, аккумулятор, battery, batteries → Nouns: батарейк |
| `вентилятор` | вентилятор пропеллер-комнатн | electric-fan desk-fan | `th_fan` | предмет | #5fb0e0 #f4f6f8 #2b2d34 | 5/6/8/4 | beam порыв; slash лопасти | вентилятор, пропеллер-комнатн, electric-fan, desk-fan → Nouns: вентилятор |
| `принтер` | принтер | printer | `th_printer` | предмет | #e8edf0 #4fb4ff #3b4148 | 6/6/4/6 | throw листы; shot чернила | принтер, printer → Nouns: принтер |
| `фотоаппарат` | фотоаппарат камер | camera photo-camera | `th_camera` | предмет | #2b2d34 #c9d0d5 #d8362c | 4/7/7/5 | beam вспышка; cast стоп-кадр | фотоаппарат, камер, camera, photo-camera → Nouns: фотоаппарат |
| `светофор` | светофор | traffic-light stoplight | `th_trafficlight` | предмет | #2b2d34 #ffcf33 #5a636b | 7/6/4/7 | beam красный свет; cast стоять | светофор, traffic-light, stoplight → Nouns: светофор |
| `бочк` | бочк бочонок | barrel keg | `th_barrel` | предмет | #a5682f #5d656d #4a2f18 | 9/6/4/7 | charge перекат; slam дном | бочк, бочонок, barrel, keg → Nouns: бочк |
| `калькулятор` | калькулятор | calculator | `th_calculator` | предмет | #f2a03a #fff6e6 #2b2d34 | 4/7/6/5 | cast деление на ноль; shot цифры | калькулятор, calculator → Nouns: калькулятор |
| `туалетн-бумаг` | туалетн-бумаг рулон | toilet-paper paper-roll | `th_paperroll` | предмет | #fdfdfb #c9a878 #dfe6ea | 5/4/7/3 | cast замотать; throw рулон | туалетн-бумаг, рулон, toilet-paper, paper-roll → Nouns: туалетн-бумаг |
| `зубн-щетк` | зубн-щетк | toothbrush | `th_toothbrush` | предмет | #3fb8d8 #ffffff #ff5f9e | 4/6/8/4 | slash щетина; beam паста | зубн-щетк, toothbrush → Nouns: зубн-щетк |
| `песочн-час` | песочн-час | hourglass | `th_hourglass` | предмет | #c98a4a #ffd98a #8f5b30 | 5/6/6/5 | cast время вышло; beam песок | песочн-час, hourglass → Nouns: песочн-час |
| `копилк` | копилк свинь-копилк | piggy-bank piggybank | `th_piggybank` | предмет | #ff9ab8 #ffc83a #c2486e | 6/5/5/6 | throw монеты; charge с разбега | копилк, свинь-копилк, piggy-bank, piggybank → Nouns: копилк |

## Снаряжение

Приказ — какому приказу помогает вещь: `hit`, `guard`, `dodge`. У украшений приказа нет.

| id | По-русски | По-английски | Сетка | Тип | Точка | Цвета | Приказ, вид, приём | Занято |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `trashcrown` | корон-из-мусор мусорн-корон | trash-crown garbage-crown | `trashcrown` | снаряжение | top | главный | украшение | корон-из-мусор, мусорн-корон, trash-crown, garbage-crown → Traits: trashcrown |
| `paperbag` | пакет-на-голов | paper-bag bag-head | `paperbag` | снаряжение | top | #c99a62 | украшение | пакет-на-голов, paper-bag, bag-head → Traits: paperbag |
| `headphones` | наушник | headphones earphones headset | `headphones` | снаряжение | top | второй | украшение | наушник, headphones, earphones, headset → Traits: headphones |
| `conehat` | конус-на-голов | traffic-cone cone-hat | `conehat` | снаряжение | top | #ff7a1f | украшение | конус-на-голов, traffic-cone, cone-hat → Traits: conehat |
| `propcap` | кепк-с-пропеллер | propeller-hat propeller-cap | `propcap` | снаряжение | top | #e4392b #2f7fe0 | украшение | кепк-с-пропеллер, propeller-hat, propeller-cap → Traits: propcap |
| `pothat` | кастрюл-на-голов | pot-hat pot-on-head | `pothat` | снаряжение | top | #8d979d | guard, shield: звонкая кастрюля | кастрюл-на-голов, pot-hat, pot-on-head → Traits: pothat |
| `foilhat` | шапочк-из-фольг | tinfoil-hat foil-hat | `foilhat` | снаряжение | top | #d9dfe2 | guard, shield: фольга | шапочк-из-фольг, tinfoil-hat, foil-hat → Traits: foilhat |
| `duckhat` | утк-на-голов | duck-hat duck-on-head | `duckhat` | снаряжение | top | #ffd23c | украшение | утк-на-голов, duck-hat, duck-on-head → Traits: duckhat |
| `vr` | вр-очк виртуальн | vr vr-headset | `vr` | снаряжение | face | второй | украшение | вр-очк, виртуальн, vr, vr-headset → Traits: vr |
| `gasmask` | противогаз | gas-mask | `gasmask` | снаряжение | face | #5c6b4a | guard, shield: фильтр | противогаз, gas-mask → Traits: gasmask |
| `monocle` | монокл | monocle | `monocle` | снаряжение | face | #ffc83a | украшение | монокл, monocle → Traits: monocle |
| `snorkel` | акваланг маск-с-трубк | snorkel diving-mask | `snorkel` | снаряжение | face | #ff8a24 | украшение | акваланг, маск-с-трубк, snorkel, diving-mask → Traits: snorkel |
| `pixelshades` | пиксельн-очк крут-очк | pixel-shades deal-glasses | `pixelshades` | снаряжение | face | #17181c | украшение | пиксельн-очк, крут-очк, pixel-shades, deal-glasses → Traits: pixelshades |
| `grillz` | грилз золот-зуб | grillz gold-teeth | `grillz` | снаряжение | face | #ffc83a | украшение | грилз, золот-зуб, grillz, gold-teeth → Traits: grillz |
| `chainsaw` | бензопил | chainsaw | `chainsaw` | снаряжение | hand | #ff7a1f | hit, slash: бензопила | бензопил, chainsaw → Traits: chainsaw; бензопил, chainsaw → Aliases: молот sharp loud |
| `bat` | бит битой | baseball-bat bat-club | `bat` | снаряжение | hand | #d9a05a | hit, melee: бита | бит, битой, baseball-bat, bat-club → Traits: bat; baseball-bat → Aliases: молот |
| `spear` | копь копьё копьем | spear lance | `spear` | снаряжение | hand | #c3ccd2 | hit, charge: укол копьём | копь, копьем, spear, lance → Traits: spear; spear → Aliases: меч |
| `baguette` | багет | baguette | `baguette` | снаряжение | hand | #e0a04e | hit, melee: чёрствый багет | багет, baguette → Nouns: хлеб; багет, baguette → Traits: baguette |
| `scythe` | кос косой | scythe | `scythe` | снаряжение | hand | #c3ccd2 | hit, slash: взмах косой | кос, косой, scythe → Traits: scythe; scythe → Aliases: меч |
| `plunger` | вантуз | plunger | `plunger` | снаряжение | hand | #c23a2f | hit, melee: чпок | вантуз, plunger → Traits: plunger; вантуз, plunger → Aliases: пылесос wood |
| `mace` | булав | mace morning-star | `mace` | снаряжение | hand | #5d656d | hit, slam: булава | булав, mace, morning-star → Traits: mace; булав, mace → Aliases: молот; morning-star → Aliases: звезд |
| `nunchucks` | нунчак | nunchucks nunchaku | `nunchucks` | снаряжение | hand | #d8362c | hit, melee: нунчаки | нунчак, nunchucks, nunchaku → Traits: nunchucks; нунчак, nunchucks, nunchaku → Aliases: молот wood |
| `slingshot` | рогатк | slingshot | `slingshot` | снаряжение | hand | #8f5b30 | dodge, shot: рогатка | рогатк, slingshot → Traits: slingshot; рогатк, slingshot → Aliases: молот wood |
| `watergun` | водян-пистолет | water-gun squirt-gun | `watergun` | снаряжение | hand | #2fc46a | dodge, shot: струя | водян-пистолет, water-gun, squirt-gun → Traits: watergun; водян-пистолет, water-gun, squirt-gun → Aliases: танк gun |
| `mic` | микрофон | microphone mic | `mic` | снаряжение | hand | #23242a | guard, beam: куплет | микрофон, microphone, mic → Traits: mic; микрофон, microphone, mic → Aliases: барабан |
| `megaphone` | мегафон рупор | megaphone bullhorn | `megaphone` | снаряжение | hand | #ff5b2e | guard, beam: рупор | мегафон, рупор, megaphone, bullhorn → Traits: megaphone |
| `boomerang` | бумеранг | boomerang | `boomerang` | снаряжение | hand | #e08a2e | dodge, throw: бумеранг | бумеранг, boomerang → Traits: boomerang; бумеранг, boomerang → Aliases: молот wood |
| `katanas` | две-катан двойн-катан катан | katana dual-katanas | `katanas` | снаряжение | hands | #d8362c | hit, slash: две катаны | две-катан, двойн-катан, катан, katana, dual-katanas → Traits: katanas |
| `bazooka` | базук-с-конфетти хлопушк | confetti-bazooka party-cannon | `bazooka` | снаряжение | hand | #8a4fd1 | dodge, shot: залп конфетти | базук-с-конфетти, хлопушк, confetti-bazooka, party-cannon → Traits: bazooka |
| `fish` | рыбин рыб-в-рук | fish-slap trout | `fish` | снаряжение | hand | #6fa8c9 | hit, melee: рыбой по лицу | рыбин, рыб-в-рук, fish-slap, trout → Traits: fish |
| `chicken` | резинов-куриц | rubber-chicken | `chicken` | снаряжение | hand | #ffd84a | hit, melee: писк | резинов-куриц, rubber-chicken → Traits: chicken |
| `kettlebell` | гир гантел | kettlebell dumbbell | `kettlebell` | снаряжение | hand | #3b4148 | hit, slam: гиря | гир, гантел, kettlebell, dumbbell → Traits: kettlebell |
| `torch` | факел | torch | `torch` | снаряжение | hand | #ff7a1f | hit, beam: факел | факел, torch → Traits: torch; факел, torch → Aliases: свеч |
| `slipper` | тапк-в-рук | flip-flop chancla | `slipper` | снаряжение | hand | #ff7fb0 | hit, throw: тапок | тапк-в-рук, flip-flop, chancla → Traits: slipper; flip-flop, chancla → Aliases: тапок |
| `lidshield` | щит-крышк крышк | lid-shield trash-lid | `lidshield` | снаряжение | hand2 | #8f9a9e | guard, shield: крышка | щит-крышк, крышк, lid-shield, trash-lid → Traits: lidshield |
| `angelwings` | ангельск-крыл | angel-wings | `angelwings` | снаряжение | back | #fbf7ee | украшение | ангельск-крыл, angel-wings → Traits: angelwings |
| `batwings` | крыл-летуч-мыш | bat-wings | `batwings` | снаряжение | back | #3a2f4a | украшение | крыл-летуч-мыш, bat-wings → Traits: batwings |
| `dragonwings` | крыл-дракон | dragon-wings | `dragonwings` | снаряжение | back | главный второй | украшение | крыл-дракон, dragon-wings → Traits: dragonwings |
| `butterflywings` | крыл-бабочк | butterfly-wings | `butterflywings` | снаряжение | back | главный второй | украшение | крыл-бабочк, butterfly-wings → Traits: butterflywings |
| `beewings` | крыл-пчел | bee-wings fly-wings | `beewings` | снаряжение | back | #dff4ff | украшение | крыл-пчел, bee-wings, fly-wings → Traits: beewings |
| `keywings` | крыл-из-клавиатур | keyboard-wings | `keywings` | снаряжение | back | второй главный | украшение | крыл-из-клавиатур, keyboard-wings → Traits: keywings |
| `goldchain` | золот-цеп цепочк | gold-chain bling | `goldchain` | снаряжение | chest | #ffc83a | украшение | золот-цеп, цепочк, gold-chain, bling → Traits: goldchain |
| `bowtie` | бабочк-на-ше галстук-бабочк | bow-tie | `bowtie` | снаряжение | chest | #d23b3b | украшение | бабочк-на-ше, галстук-бабочк, bow-tie → Traits: bowtie |
| `medal` | медал | medal | `medal` | снаряжение | chest | #d8362c | украшение | медал, medal → Traits: medal |
| `scarf` | шарф | scarf | `scarf` | снаряжение | chest | #d8362c #fff6e6 | украшение | шарф, scarf → Traits: scarf; шарф, scarf → Aliases: штан |
| `champbelt` | чемпионск-пояс | champion-belt title-belt | `champbelt` | снаряжение | waist | #ffc83a | украшение | чемпионск-пояс, champion-belt, title-belt → Traits: champbelt |
| `tutu` | балетн-пачк | tutu | `tutu` | снаряжение | waist | #ff8fc0 | украшение | балетн-пачк, tutu → Traits: tutu |
| `lifebuoy` | спасательн-круг | lifebuoy pool-ring | `lifebuoy` | снаряжение | waist | #ff7a1f | украшение | спасательн-круг, lifebuoy, pool-ring → Traits: lifebuoy |
| `cattail` | кошач-хвост | cat-tail | `cattail` | снаряжение | tail | главный второй | украшение | кошач-хвост, cat-tail → Traits: cattail |
| `foxtail` | лисий-хвост лис-хвост | fox-tail | `foxtail` | снаряжение | tail | главный второй | украшение | лисий-хвост, лис-хвост, fox-tail → Traits: foxtail |
| `deviltail` | хвост-дьявол чертов-хвост | devil-tail | `deviltail` | снаряжение | tail | #d8362c | украшение | хвост-дьявол, чертов-хвост, devil-tail → Traits: deviltail |
| `dinotail` | хвост-динозавр | dino-tail | `dinotail` | снаряжение | tail | главный третий | украшение | хвост-динозавр, dino-tail → Traits: dinotail |
| `flippers` | ласт | flippers fins | `flippers` | снаряжение | feet | #1f9fd8 | hit, kick: ластой | ласт, flippers, fins → Traits: flippers |
| `rollers` | ролик | roller-skates rollerblades | `rollers` | снаряжение | feet | #fbf7ee главный | dodge, charge: на роликах | ролик, roller-skates, rollerblades → Traits: rollers; roller-skates, rollerblades → Aliases: мотоцикл wood |
| `sneakers` | кроссовк кед | sneakers | `sneakers` | снаряжение | feet | #d8362c | dodge, kick: с разбега | кроссовк → Nouns: тапок; кроссовк, кед, sneakers → Traits: sneakers; кед, sneakers → Aliases: тапок |
