# Новые слова для словаря

Модели уже слеплены и лежат в `models/kit`. Предмет станет бойцом, когда в `Nouns.luau` появится строка с таким же `id`: `publish_kit.py` сам свяжет её с телом. Вещь заработает после строки `item(…)` в `Traits.luau`.

Стебли — начала слов, `a-b` — два слова подряд. «Занято» — слово уже ведёт в другое место, его надо оттуда убрать, иначе новое тело не выпадет. Характеристики на глаз, порядок `hp / power / speed / armor`.

## Предметы-тела

| id | По-русски | По-английски | Сетка | Тип | Цвета | hp/power/speed/armor | Приёмы | Занято |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `фри` | фри картошк-фри картофель-фри | fries french-fries | `th_fries` | предмет | #e4392b #ffd23c #b8860b | 4/6/8/3 | throw горячая соломка; swarm рассыпная порция | картошк-фри, картофель-фри, fries, french-fries → Aliases: картошк |
| `самокат` | скутер мопед | moped motor-scooter vespa | `th_scooter` | предмет | #2fc4b2 #ffd23c #2b2d34 | 5/6/9/4 | charge наезд; beam гудок | скутер, moped, vespa → Aliases: мотоцикл; мопед → Nouns: мотоцикл |
| `бак` | бак мусорн-бак помойк | wheelie-bin dumpster | `th_bin` | предмет | #3f8f5a #2f6b45 #2b2d34 | 8/5/3/7 | slam крышкой; throw объедки | мусорн-бак, dumpster → Aliases: мусор; помойк → Nouns: мусор |
| `колонк` | колонк динамик сабвуфер | speaker speakers subwoofer boombox | `th_speaker` | предмет | #2b2d34 #ffb02e #5a636b | 7/7/3/6 | beam бас; slam гулкий удар | колонк, динамик, speaker, speakers, subwoofer, boombox → Aliases: человек loud barrel |
| `геймпад` | геймпад джойстик контроллер | gamepad joystick controller | `th_gamepad` | предмет | #f4f6f8 #2f6fd8 #2b2d34 | 4/7/8/4 | shot комбо; cast читерский код | геймпад, джойстик, контроллер, joystick, controller → Aliases: телевизор toy |
| `чемодан` | чемодан багаж | suitcase luggage | `th_suitcase` | предмет | #2f9f9a #c98a4a #ffcf33 | 7/5/4/8 | slam перевес; charge на колёсиках | чемодан, suitcase → Nouns: сундук; luggage → Aliases: сундук |
| `будильник` | будильник | alarm-clock sad-clock | `th_sadalarm` | предмет | #7a8fb8 #e9eef6 #2b2d34 | 5/6/6/4 | beam звонок; cast ещё пять минут | будильник → Nouns: час; alarm-clock → Aliases: час |
| `энергетик` | энергетик энергос | energy-drink energy-can | `th_energy` | предмет | #1fbf6a #101418 #d9ff3c | 4/7/9/3 | beam шипучка; charge без сна | энергетик → Nouns: кол; энергос, energy-drink → Aliases: кол |
| `суккулент` | суккулент кактус-в-горшке | succulent potted-cactus cactus-pot | `th_cactuspot` | предмет | #5fa84a #c96a3a #ff7fb0 | 6/7/2/7 | shot иголки; slam горшком | — |
| `рюкзак` | рюкзак портфел ранец | backpack rucksack schoolbag | `th_backpack` | предмет | #e4572b #ffcf33 #2b2d34 | 6/5/5/7 | throw учебники; slam лямкой | рюкзак, портфел, backpack → Traits: backpack; портфел, backpack → Aliases: сундук; ранец → Traits: jetpack |
| `вилк` | вилк | fork | `th_fork` | предмет | #c9d2d8 #8f9aa2 #5a636b | 4/8/7/4 | slash зубцы; charge укол | вилк, fork → Traits: trident; вилк, fork → Aliases: меч |
| `пельмен-гигант` | пельмен-гигант пельмен вареник | giant-dumpling dumpling gyoza | `th_dumpling` | предмет | #f2dfc0 #fff6e6 #c9a878 | 8/5/3/5 | slam шлепок; beam кипяток | пельмен, вареник, dumpling → Nouns: пельмен; gyoza → Aliases: пельмен |
| `роутер` | роутер вайфай | router wifi wi-fi | `th_router` | предмет | #22252b #4fe08a #5a636b | 4/6/8/5 | beam сигнал; heal перезагрузка | роутер, вайфай, router, wifi, wi-fi → Aliases: компьютер |
| `скейт` | скейт скейтборд | skateboard skate | `th_skateboard` | предмет | #2b2d34 #ff5f9e #ffcf33 | 4/7/9/3 | charge с разгона; kick трюк | скейт, скейтборд, skateboard, skate → Aliases: мотоцикл wood |
| `стул` | стул табурет | chair stool | `th_chair` | предмет | #c98a4a #d8362c #8f5b30 | 6/7/4/6 | slam ножкой; melee спинкой | стул, chair → Nouns: кроват; табурет, stool → Aliases: кроват |
| `ванн` | ванн ванна джакузи | bathtub bath-tub | `th_bathtub` | предмет | #f6f9fb #8fd8f5 #ffc83a | 9/5/2/8 | beam волна; heal пена | ванн, ванна, bathtub, bath-tub → Aliases: унитаз |
| `попкорн` | попкорн | popcorn | `th_popcorn` | предмет | #e4392b #fff6e6 #ffd98a | 4/6/7/3 | shot зёрна; swarm взрыв ведра | попкорн, popcorn → Nouns: кукуруз; попкорн → Aliases: кукуруз |
| `доширак` | доширак лапш-быстр роллтон | cup-noodles instant-noodles ramen-cup | `th_noodles` | предмет | #e4392b #ffd98a #5fae3f | 5/6/6/4 | slash лапша-хлыст; beam кипяток | доширак, роллтон, cup-noodles, instant-noodles → Aliases: борщ hot |
| `авокадо` | авокадо | avocado | `th_avocado` | предмет | #4f7a2a #dbe88a #8a5a2c | 6/6/5/5 | throw косточка; slam кожурой | авокадо, avocado → Aliases: яблок |
| `диско-шар` | диско-шар дискошар | disco-ball mirror-ball | `th_discoball` | предмет | #dfe6ee #ff5fb0 #5ce0ff | 5/7/6/5 | beam зайчики; cast танцуй | диско-шар, disco-ball → Aliases: ламп |
| `шин` | шин покрышк | tire tyre | `th_tire` | предмет | #26282d #c3ccd2 #ffcf33 | 7/6/8/6 | charge накат; slam отскок | — |
| `батарейк` | батарейк аккумулятор | battery batteries | `th_battery` | предмет | #26282d #c98a3a #5fdc6a | 5/8/6/6 | beam разряд; heal зарядка | — |
| `вентилятор` | вентилятор пропеллер-комнатн | electric-fan desk-fan | `th_fan` | предмет | #5fb0e0 #f4f6f8 #2b2d34 | 5/6/8/4 | beam порыв; slash лопасти | вентилятор → Aliases: холодильник |
| `принтер` | принтер | printer | `th_printer` | предмет | #e8edf0 #4fb4ff #3b4148 | 6/6/4/6 | throw листы; shot чернила | принтер, printer → Aliases: компьютер |
| `фотоаппарат` | фотоаппарат камер | camera photo-camera | `th_camera` | предмет | #2b2d34 #c9d0d5 #d8362c | 4/7/7/5 | beam вспышка; cast стоп-кадр | фотоаппарат, камер, camera → Aliases: человек phone |
| `светофор` | светофор | traffic-light stoplight | `th_trafficlight` | предмет | #2b2d34 #ffcf33 #5a636b | 7/6/4/7 | beam красный свет; cast стоять | светофор, traffic-light, stoplight → Aliases: ламп |
| `бочк` | бочк бочонок | barrel keg | `th_barrel` | предмет | #a5682f #5d656d #4a2f18 | 9/6/4/7 | charge перекат; slam дном | бочк, barrel → Nouns: мусор; бочонок → Aliases: мусор |
| `калькулятор` | калькулятор | calculator | `th_calculator` | предмет | #f2a03a #fff6e6 #2b2d34 | 4/7/6/5 | cast деление на ноль; shot цифры | калькулятор, calculator → Aliases: телефон |
| `туалетн-бумаг` | туалетн-бумаг рулон | toilet-paper paper-roll | `th_paperroll` | предмет | #fdfdfb #c9a878 #dfe6ea | 5/4/7/3 | cast замотать; throw рулон | туалетн-бумаг, toilet-paper → Aliases: муми paper |
| `зубн-щетк` | зубн-щетк | toothbrush | `th_toothbrush` | предмет | #3fb8d8 #ffffff #ff5f9e | 4/6/8/4 | slash щетина; beam паста | — |
| `песочн-час` | песочн-час | hourglass | `th_hourglass` | предмет | #c98a4a #ffd98a #8f5b30 | 5/6/6/5 | cast время вышло; beam песок | песочн-час, hourglass → Aliases: час |
| `копилк` | копилк свинь-копилк | piggy-bank piggybank | `th_piggybank` | предмет | #ff9ab8 #ffc83a #c2486e | 6/5/5/6 | throw монеты; charge с разбега | копилк, piggy-bank → Aliases: монет |

## Снаряжение

Приказ — какому приказу помогает вещь: `hit`, `guard`, `dodge`. У украшений приказа нет.

| id | По-русски | По-английски | Сетка | Тип | Точка | Цвета | Приказ, вид, приём | Занято |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `trashcrown` | корон-из-мусор мусорн-корон | trash-crown garbage-crown | `trashcrown` | снаряжение | top | главный | украшение | — |
| `paperbag` | пакет-на-голов | paper-bag bag-head | `paperbag` | снаряжение | top | #c99a62 | украшение | — |
| `headphones` | наушник | headphones earphones headset | `headphones` | снаряжение | top | второй | украшение | — |
| `conehat` | конус-на-голов | traffic-cone cone-hat | `conehat` | снаряжение | top | #ff7a1f | украшение | — |
| `propcap` | кепк-с-пропеллер | propeller-hat propeller-cap | `propcap` | снаряжение | top | #e4392b #2f7fe0 | украшение | — |
| `pothat` | кастрюл-на-голов | pot-hat pot-on-head | `pothat` | снаряжение | top | #8d979d | guard, shield: звонкая кастрюля | — |
| `foilhat` | шапочк-из-фольг | tinfoil-hat foil-hat | `foilhat` | снаряжение | top | #d9dfe2 | guard, shield: фольга | — |
| `duckhat` | утк-на-голов | duck-hat duck-on-head | `duckhat` | снаряжение | top | #ffd23c | украшение | — |
| `vr` | вр-очк виртуальн | vr vr-headset | `vr` | снаряжение | face | второй | украшение | виртуальн → Traits: hologram |
| `gasmask` | противогаз | gas-mask | `gasmask` | снаряжение | face | #5c6b4a | guard, shield: фильтр | — |
| `monocle` | монокл | monocle | `monocle` | снаряжение | face | #ffc83a | украшение | monocle → Traits: shades |
| `snorkel` | акваланг маск-с-трубк | snorkel diving-mask | `snorkel` | снаряжение | face | #ff8a24 | украшение | — |
| `pixelshades` | пиксельн-очк крут-очк | pixel-shades deal-glasses | `pixelshades` | снаряжение | face | #17181c | украшение | — |
| `grillz` | грилз золот-зуб | grillz gold-teeth | `grillz` | снаряжение | face | #ffc83a | украшение | — |
| `chainsaw` | бензопил | chainsaw | `chainsaw` | снаряжение | hand | #ff7a1f | hit, slash: бензопила | бензопил, chainsaw → Traits: claws; бензопил, chainsaw → Aliases: молот sharp loud |
| `bat` | бит битой | baseball-bat bat-club | `bat` | снаряжение | hand | #d9a05a | hit, melee: бита | бит, baseball-bat → Traits: hammer; baseball-bat → Aliases: молот |
| `spear` | копь копьё копьем | spear lance | `spear` | снаряжение | hand | #c3ccd2 | hit, charge: укол копьём | копь, spear, lance → Traits: trident; spear → Aliases: меч |
| `baguette` | багет | baguette | `baguette` | снаряжение | hand | #e0a04e | hit, melee: чёрствый багет | багет, baguette → Nouns: хлеб |
| `scythe` | кос косой | scythe | `scythe` | снаряжение | hand | #c3ccd2 | hit, slash: взмах косой | косой, scythe → Traits: trident; scythe → Aliases: меч |
| `plunger` | вантуз | plunger | `plunger` | снаряжение | hand | #c23a2f | hit, melee: чпок | вантуз, plunger → Traits: broom; вантуз, plunger → Aliases: пылесос wood |
| `mace` | булав | mace morning-star | `mace` | снаряжение | hand | #5d656d | hit, slam: булава | булав, mace → Traits: hammer; булав, mace → Aliases: молот; morning-star → Aliases: звезд |
| `nunchucks` | нунчак | nunchucks nunchaku | `nunchucks` | снаряжение | hand | #d8362c | hit, melee: нунчаки | нунчак, nunchucks, nunchaku → Traits: rod; нунчак, nunchucks, nunchaku → Aliases: молот wood |
| `slingshot` | рогатк | slingshot | `slingshot` | снаряжение | hand | #8f5b30 | dodge, shot: рогатка | рогатк, slingshot → Aliases: молот wood |
| `watergun` | водян-пистолет | water-gun squirt-gun | `watergun` | снаряжение | hand | #2fc46a | dodge, shot: струя | водян-пистолет, water-gun, squirt-gun → Aliases: танк gun |
| `mic` | микрофон | microphone mic | `mic` | снаряжение | hand | #23242a | guard, beam: куплет | микрофон, microphone, mic → Aliases: барабан |
| `megaphone` | мегафон рупор | megaphone bullhorn | `megaphone` | снаряжение | hand | #ff5b2e | guard, beam: рупор | — |
| `boomerang` | бумеранг | boomerang | `boomerang` | снаряжение | hand | #e08a2e | dodge, throw: бумеранг | бумеранг, boomerang → Aliases: молот wood |
| `katanas` | две-катан двойн-катан катан | katana dual-katanas | `katanas` | снаряжение | hands | #d8362c | hit, slash: две катаны | катан, katana → Traits: sword |
| `bazooka` | базук-с-конфетти хлопушк | confetti-bazooka party-cannon | `bazooka` | снаряжение | hand | #8a4fd1 | dodge, shot: залп конфетти | — |
| `fish` | рыбин рыб-в-рук | fish-slap trout | `fish` | снаряжение | hand | #6fa8c9 | hit, melee: рыбой по лицу | — |
| `chicken` | резинов-куриц | rubber-chicken | `chicken` | снаряжение | hand | #ffd84a | hit, melee: писк | — |
| `kettlebell` | гир гантел | kettlebell dumbbell | `kettlebell` | снаряжение | hand | #3b4148 | hit, slam: гиря | — |
| `torch` | факел | torch | `torch` | снаряжение | hand | #ff7a1f | hit, beam: факел | факел, torch → Traits: candle; факел, torch → Aliases: свеч |
| `slipper` | тапк-в-рук | flip-flop chancla | `slipper` | снаряжение | hand | #ff7fb0 | hit, throw: тапок | flip-flop, chancla → Aliases: тапок |
| `lidshield` | щит-крышк крышк | lid-shield trash-lid | `lidshield` | снаряжение | hand2 | #8f9a9e | guard, shield: крышка | — |
| `angelwings` | ангельск-крыл | angel-wings | `angelwings` | снаряжение | back | #fbf7ee | украшение | — |
| `batwings` | крыл-летуч-мыш | bat-wings | `batwings` | снаряжение | back | #3a2f4a | украшение | — |
| `dragonwings` | крыл-дракон | dragon-wings | `dragonwings` | снаряжение | back | главный второй | украшение | — |
| `butterflywings` | крыл-бабочк | butterfly-wings | `butterflywings` | снаряжение | back | главный второй | украшение | — |
| `beewings` | крыл-пчел | bee-wings fly-wings | `beewings` | снаряжение | back | #dff4ff | украшение | — |
| `keywings` | крыл-из-клавиатур | keyboard-wings | `keywings` | снаряжение | back | второй главный | украшение | — |
| `goldchain` | золот-цеп цепочк | gold-chain bling | `goldchain` | снаряжение | chest | #ffc83a | украшение | — |
| `bowtie` | бабочк-на-ше галстук-бабочк | bow-tie | `bowtie` | снаряжение | chest | #d23b3b | украшение | — |
| `medal` | медал | medal | `medal` | снаряжение | chest | #d8362c | украшение | — |
| `scarf` | шарф | scarf | `scarf` | снаряжение | chest | #d8362c #fff6e6 | украшение | шарф, scarf → Aliases: штан |
| `champbelt` | чемпионск-пояс | champion-belt title-belt | `champbelt` | снаряжение | waist | #ffc83a | украшение | — |
| `tutu` | балетн-пачк | tutu | `tutu` | снаряжение | waist | #ff8fc0 | украшение | — |
| `lifebuoy` | спасательн-круг | lifebuoy pool-ring | `lifebuoy` | снаряжение | waist | #ff7a1f | украшение | — |
| `cattail` | кошач-хвост | cat-tail | `cattail` | снаряжение | tail | главный второй | украшение | — |
| `foxtail` | лисий-хвост лис-хвост | fox-tail | `foxtail` | снаряжение | tail | главный второй | украшение | — |
| `deviltail` | хвост-дьявол чертов-хвост | devil-tail | `deviltail` | снаряжение | tail | #d8362c | украшение | — |
| `dinotail` | хвост-динозавр | dino-tail | `dinotail` | снаряжение | tail | главный третий | украшение | — |
| `flippers` | ласт | flippers fins | `flippers` | снаряжение | feet | #1f9fd8 | hit, kick: ластой | — |
| `rollers` | ролик | roller-skates rollerblades | `rollers` | снаряжение | feet | второй главный | dodge, charge: на роликах | roller-skates, rollerblades → Aliases: мотоцикл wood |
| `sneakers` | кроссовк кед | sneakers | `sneakers` | снаряжение | feet | #d8362c | dodge, kick: с разбега | кроссовк → Nouns: тапок; кед, sneakers → Aliases: тапок |
