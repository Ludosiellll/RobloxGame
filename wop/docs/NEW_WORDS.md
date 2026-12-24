# Новые слова для словаря

Модели уже слеплены и лежат в `models/kit`. Предмет станет бойцом, когда в `Nouns.luau` появится строка с таким же `id`: `publish_kit.py` сам свяжет её с телом. Вещь заработает после строки `item(…)` в `Traits.luau`.

Стебли — начала слов, `a-b` — два слова подряд. «Занято» — слово уже ведёт в другое место, его надо оттуда убрать, иначе новое тело не выпадет. Характеристики на глаз, порядок `hp / power / speed / armor`.

Первая волна (32 предмета и 55 вещей) подключена: тела в `Nouns.luau`, вещи в `Traits.luau`, связи в `Links.luau`. Что каждое достижимо по-русски и по-английски, проверяет `tests/Gear.spec.luau`. Подключил строку отсюда — удали её.

## Вторая волна

24 тела под слова, которые дети пишут первыми. Формы свои, чужих имён, знаков и копий нет. Тела слеплены, виды лежат в `LooksPeople`, `LooksBeasts`, `LooksThings` под теми же `id`, до подключения их проверяют строки `tests/Second.luau`: оттуда же брать `plan`, `colors`, `kit`, `mon`, `role`, `scale`, `fly`. Когда слово появится в `Nouns.luau`, строка в `Second.luau` перестаёт работать сама.

| id | Тело | По-русски | По-английски | plan | Цвета | kit и поля | hp/power/speed/armor | Приёмы | Занято |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `длиннорук` | длиннорукий пушистый великан | длиннорук лохмат-великан пушист-великан обнимашк | long-arms longarm hug-monster furry-giant | biped | #2fae9a #ffd65c #17403c | mon=true scale=1.25 | 7/7/6/5 | melee обнимашка; slam двумя руками | нет |
| `рупорник` | столб с рупором вместо головы | рупор-голов рупорноголов сирен сиреноголов громкоговорител | siren-head horn-head speaker-head | biped | #8a5a3c #c9b08a #2a1c16 | mon=true scale=1.25 | 6/8/5/5 | beam сирена; summon эхо | сирен → Aliases: русалк; сиреноголов → Aliases: монстр long scary мигалк; siren-head → Aliases: монстр long scary мигалк |
| `пухляк` | пухлый фиолетовый толстяк | пухляк толстяк фиолетов-толстяк колобок | chubby fatty purple-guy purple-monster blobby | thing | #8a4fd0 #c9a2ff #2c1450 | mon=true | 9/6/3/6 | slam пузом; beam молочный коктейль | толстяк → Aliases: человек fat happy; колобок → Aliases: человек round small bread; fatty → Aliases: fat; purple-guy → Aliases: человек purple; blobby → Aliases: слиз |
| `зубастик` | ушастый зубастый зверёк | зубастик ушастик зубаст-зверёк ушаст-зверёк | toothy big-ears fluffy-monster plush-monster | biped | #5fb8e8 #ffe3c9 #1f3f5c | mon=true | 4/7/9/3 | bite улыбка; charge прыжок из коробки | нет |
| `взрывун` | квадратный зелёный тихоня с фитилём | взрывун зелён-взрывун квадратн-взрывун подрывник | exploder boomer green-block creeping-bomb | thing | #5cb04a #ff9a2e #1f3d1a | нет | 5/9/4/4 | charge подкрасться; slam бабах | нет |
| `акул-кроссовк` | акула на двух ногах, оранжевые кеды | акул-в-кроссовк акул-с-ног акул-кроссовк | shark-shoes shark-sneakers shark-with-legs shark-with-shoes | biped | #5f8fb8 #f2f6f8 #ff6a2a | mon=true | 6/8/9/4 | bite с разбега; kick подошва | нет |
| `крокодил-самолёт` | крокодил с крыльями, винтами и шасси | крокодил-самолёт крокодил-бомбардировщик летающ-крокодил | crocodile-plane croc-plane flying-crocodile bomber-crocodile | machine | #5a9a44 #c9d2d8 #2b3a24 | fly=true | 7/8/7/5 | charge пике; bite на лету | нет |
| `кофе-балерин` | чашка вместо головы, пачка, пуанты | кофейн-балерин балерин-кофе балерин-капучин балерин | coffee-ballerina cappuccino-ballerina ballerina-cup ballerina | biped | #fdf6ec #ff8fc0 #5a3420 | tutu role=true | 4/6/9/3 | kick пируэт; beam кипяток | балерин → Aliases: человек dance; ballerina → Aliases: человек dance |
| `домашк` | тетрадь с бумажными зубами | домашк домашн-задан домашн-работ тетрад дневник | homework home-work exercise-book | thing | #3f7fd0 #ffcf33 #23304a | нет | 6/8/4/5 | bite проглотить вечер; cast двойка | домашк → Aliases: монстр homework paper; домашн-задан → Aliases: монстр homework paper; тетрад → Aliases: книг; дневник → Aliases: книг; homework → Aliases: монстр homework paper |
| `унитаз-голов` | унитаз, из него голова на шее | унитаз-с-голов голов-из-унитаз голов-в-унитаз | toilet-head head-in-toilet toilet-with-head toilet-man | thing | #f4f7f9 #7fd0f5 #3a2a20 | role=true | 7/6/3/8 | beam смыв; melee лбом | нет |
| `космонавт-подозрительн` | скафандр-бочонок с широким визором | подозрительн-космонавт подозрительн предател сус | suspicious-astronaut sus impostor imposter crewmate | thing | #ff8a2a #ffd9b0 #7a3410 | нет | 5/7/7/5 | slash исподтишка; cast это не я | предател → Aliases: человек red space; сус → Aliases: человек red space; sus → Aliases: космонавт red; impostor → Aliases: космонавт red; imposter → Aliases: космонавт red; crewmate → Aliases: космонавт red |
| `дракон-трёхголов` | дракон с тремя шеями | горыныч змей-горыныч трёхголов-дракон | three-headed-dragon 3-headed-dragon | dragon | #7a3fc0 #ffb347 #2a1440 | scale=1.2 | 9/9/5/7 | beam три огня; bite по очереди | горыныч → Aliases: дракон; змей-горыныч → Aliases: дракон |
| `скейтер-скелет` | скелет в кепке едет на доске | скелет-скейтер скелет-на-скейт скейтер | skater-skeleton skeleton-skater skateboarder skater | biped | #f0ead8 #3b4148 #ff5f9e | cap | 4/6/10/3 | charge с рампы; kick доской | скейтер → Aliases: человек; skateboarder → Aliases: человек; skater → Aliases: человек |
| `бензопил-человек` | мотор-голова с шиной, вторая пила в руке | человек-бензопил бензопил-человек голов-бензопил | chainsaw-man chainsaw-head chainsaw-guy | biped | #ff7a1f #c23a2e #33425c | chainsaw role=true | 6/10/6/4 | slash цепь; charge завёлся | человек-бензопил → Aliases: человек sharp loud; chainsaw-man → Aliases: человек sharp loud |
| `король-слиз` | три яруса слизи и корона | король-слиз корол-слайм слизн-корол слайм-корол | slime-king king-slime jelly-king | thing | #45c85a #c6ff8a #1c5a2c | crown scale=1.15 | 9/6/3/7 | slam всей кучей; summon слизнята | нет |
| `робот-пылесос` | плоский диск, щётки, глаза на ножках | робот-пылесос пылесос-робот | robot-vacuum robo-vacuum vacuum-robot | thing | #e9eef2 #5a636b #2b2d34 | нет | 5/6/8/6 | charge под диван; cast застрял в углу | робот-пылесос → Aliases: дрон; robot-vacuum → Aliases: дрон |
| `тв-человек` | костюм и старый телевизор вместо головы | телевизор-голов тв-человек человек-телевизор тивимен | tv-man tv-head television-man tv-guy | biped | #2c3040 #c9542e #5fc8e8 | tie role=true | 6/7/5/5 | beam помехи; cast реклама | tv-man → Aliases: человек tv; television-man → Aliases: человек tv |
| `камер-человек` | камера наблюдения вместо головы | камер-человек человек-камер камерамен | camera-man cameraman camera-head camera-guy | biped | #3a3f4a #20232a #d8362c | role=true | 5/7/7/4 | beam запись; melee штатив | камерамен → Aliases: человек phone; camera-man → Aliases: человек phone; cameraman → Aliases: человек phone |
| `глаз-летун` | глаз с крыльями летучей мыши | летающ-глаз глаз-с-крыл глаз-летун глазастик | flying-eye eyeball eye-monster winged-eye | blob | #f6efe4 #7a2f8a #c23a4a | fly=true | 4/8/8/2 | beam взгляд; charge не моргая | eyeball → Aliases: сердц |
| `мимик` | сундук с зубами и языком | мимик сундук-монстр зубаст-сундук | mimic chest-monster chest-mimic | thing | #9a5f2c #b8743a #4a2a14 | нет | 7/8/4/7 | bite крышкой; throw монеты | мимик → Aliases: сундук; mimic → Aliases: сундук |
| `аксолотл` | розовая улыбка и жабры-перья | аксолотл | axolotl | beast | #ffb3cc #ffe3ec #e8487e | нет | 6/5/7/3 | heal отрастить; beam пузыри | аксолотл → Aliases: лягуш; axolotl → Aliases: лягуш |
| `заяц-качок` | качок с заячьей головой | заяц-качок качок-заяц кролик-качок накачанн-заяц накачанн-кролик | buff-bunny buff-rabbit muscle-rabbit swole-bunny | biped | #c9b8a4 #e4392b #4a3526 | mon=true scale=1.1 | 7/9/8/4 | slam становая; kick с двух ног | нет |
| `заводн-зверь` | механический зверь, треснувшая маска, ключ в спине | аниматроник заводн-зверь заводн-медвед робот-медвед | animatronic windup-bear robot-bear pizzeria-bear | biped | #2f8f96 #e8c06a #3a2a1c | bowtie mon=true | 7/8/5/6 | bite железной челюстью; beam песенка | аниматроник → Aliases: медвед robot scary; animatronic → Aliases: медвед robot scary |
| `поезд-паук` | паровоз на паучьих лапах | поезд-паук паровоз-паук поезд-монстр | spider-train train-spider choo-choo train-monster | machine | #c23a2e #2b2d34 #ffcf33 | scale=1.1 | 8/9/7/6 | charge без рельсов; beam гудок | choo-choo → Aliases: поезд |

### Признаки тела

| Поле | По-русски | По-английски | Что делает |
| --- | --- | --- | --- |
| `f.heads = 2` | двуглав двухголов две-голов с-двумя-голов | two-headed double-headed 2-headed two-heads 2-heads | две головы у любого тела |
| `f.heads = 3` | трёхголов трехголов тройн-голов три-голов с-тремя-голов 3-голов | three-headed triple-headed 3-headed three-heads 3-heads | три головы |
| `f.heads = 4` или `5` | четырёхголов пятиголов многоголов | four-headed five-headed many-headed multi-headed | до пяти; если не влезает в вес, головы убавятся сами |
| `f.eyes = 1` | циклоп одноглаз с-одним-глаз | cyclops one-eyed | один глаз посередине |

У цербера и трёхголового дракона три головы уже стоят в виде. Число из слов игрока сильнее: «двуглавый цербер» получит две.

### Характер

Нрав из слов игрока ставится парой `f.char` и `f.mood`. Кроме прежних теперь есть `mad` (безумн, бешен, чокнут, сумасшедш; crazy, insane, mad), `goofy` (глуп, дурацк, тупеньк; silly, goofy, derpy), `scared` (трусл, испуганн; scared, cowardly), `sleepy` (сонн, ленив; sleepy, lazy), `proud` (горд, важн; proud, fancy), `kind` (добр, милый; kind, gentle).
