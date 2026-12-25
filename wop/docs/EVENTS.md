# Бой: что приходит на экран

Ядро — `shared/core/Fight` (порядок тактов), `Clash` (стычка), `Twist` (сбой, дописка, джейлбрейк), `Bot`, `Why` (причины). Правила — `FIGHT.md`, числа — `data/Numbers`.

## Как вести бой

```lua
local F = Fight.new(match)                 -- match: Types.Match. Раунд = новый F
local beat, near = Fight.beat(F)           -- такт и события сближения; их t — от начала такта
-- ждём решений до beat.close
local events = Fight.go(F, { inputA, inputB })   -- развязка; t — от её начала (at из сообщения "go")
-- повторять, пока beat.kind ~= "over"
```

Клиент по сообщению `beat` сам зовёт `Fight.beat(F)`, по `go` — `Fight.go` с теми же решениями. Итог, здоровье и причины совпадут. Опоздал к матчу — прогони все прошлые `go` подряд. `F` и `f` на экране только читать.

Для каждого такта `beat` и `go` зовутся ровно по разу, даже если решений нет: `Fight.go(F, { {}, {} })`. После `over` звать `go` не нужно.

| `beat.kind` | `dur` | Решать с `open` до `close` | Что прислать в `Input` |
| --- | --- | --- | --- |
| `clash` | 4 с, у новичка (`match.teach`) 4,7, в первых трёх стычках первого боя 8,2; полная шкала добавляет 2,5 или 1,2 с сцены | 1,2–3,0 (у новичка до 3,7, в первых трёх стычках первого боя до 7,2) | `order`. Нет приказа — боец делает замах |
| `glitch` | 2 с, только если сбой выпал | 0–2 | `fix = true` — «Исправь!», иначе «Пусть!». Нужен стороне, у которой сбой `side = "bad"` |
| `patch` | 6 с | 0–4,8 | `patch = "текст"` или `jail = ключ` и `luck` (0…1, ставит сервер) |
| `over` | 3 с | — | — |

`open == close` — стычка без приказов («Загрузка 99 %»). `beat.bonus` 1,5 с шестой стычки.

## Состояние `F`

`F.win` (0 не бывает: ничья решается; nil — бой идёт), `F.n` номер такта, `F.clash` номер стычки 1…8, `F.kind`, `F.t` секунды тактов с начала раунда, `F.blind` — здоровье спрятать («Реклама»), `F.call` — приказ, который кричит толпа.

`F.who[1..2]`: `f` боец, `hp, max, meter (0…100), will (0…3), star, mood, el` стихия сейчас, `adv` перевес (−0,1…0,1; вместе с ним растёт урон одного и падает урон другого), `shield`, `glitch` ключ действующего сбоя, `stars` (три звезды), `at` и другие служебные поля.

**Подсказка новичку:** `Fight.answer(F, who)` — какая кнопка бьёт видимый замах врага (`hit guard dodge`). nil: не стычка, замах скрыт, кнопка закрыта обучением, клетка или сбой не даёт так ответить. Учитывает «Маршрут перестроен», где кнопки поменялись. Чистая функция: звать сколько угодно после `Fight.beat`.

**Ведём за руку:** при `match.teach.led` (первый бой) в первых `N.led` = 3 стычках сервер принимает одну кнопку — `Fight.must(F, who)`; nil — годится любая открытая. Окно в этих стычках 6 с: `beat.open` 1,2, `beat.close` 7,2. Нажал не ту — приказ не засчитан, и только этому игроку приходит

`Match`: `("no", id, n, order, must)` — бой, номер такта, что нажал, что нужно нажать.

Окно остаётся открытым: кнопки снова нажимаются, верная (`must`) светится. Нажал верную — `go` приходит сразу, не дожидаясь `beat.close`. До `beat.open` − 0,4 с нажатия не считаются, ответа на них нет.

`beat.tells[i]`: `{ order, will, star, cue?, lied }`. `cue` — примета обмана, ключ `data/Cues` (по-русски и по-английски): показать до окна, правило в `FIGHT.md`. `lied` — в прошлый раз сделал не то, что показал. `order == nil` — замах скрыт. Своему игроку свой замах показывать всегда: он в `F.tell[i]`.

`F.why`: все причины, самая сильная первой: `{ text, who, v, kind }`. `text` — русская строка для `State.tr`, `v` — доля (0,1 = «+10 %»), `kind` — `link, el, mat, cond`. На оживлении две подписи: `Fight.signs(F)`. Причина для итога: `Fight.reason(F)` или `v.why` у события `win`; nil — причин не было, победили приказами.

Что скажет дописка до отправки: `Lexicon.patch(text)` → `{ kind, el?, mat?, kit?, body? }`.

## События

Поле `who` — чьё событие (`0` — общее). Все поля лежат в `v`.

| `k` | `who` | `v` | Когда |
| --- | --- | --- | --- |
| `move` | кто бьёт | `move = "jab"` | обычный удар на сближении (из `Fight.beat`) |
| `will` | кто | `v` осталось | приказ против замаха |
| `legend` | кто | `el, body` (id тела), `name, order, long` | полная шкала; сцена 2,5 с, повтор (`long = false`) 1,2 с, остальные события сдвинуты за неё |
| `strike` | кто | `order, move` (таблица приёма), `power` (1,4 по замаху, 1, 0,3), `told, star, el, legend`, `why` — ключ `data/Clashes`, у каждого бойца свой | оба бойца начали приказ |
| `block` | кто закрылся | — | «Закройся» погасил «Бей» |
| `counter` | кто ответил | `move` (таблица приёма) | сразу за `block` |
| `miss` | кто промахнулся | `why`: `dodge` обошли, `ghosting` прошёл сквозь | |
| `draw` | 0 | `order` или `mute = true` | одинаковые приказы; стычка без приказов |
| `hurt` | кого | `d, hp` (стало), `el, move` (вид), `big` (проиграл приказ), `jab`, `legend, own` (сам себя), `lava, patch, clone, shatter`, `burn` (догорает, приходит из `Fight.beat`) | урон |
| `heal` | кого | `d` | |
| `meter` | чья | `v` стало, `d` изменение | |
| `status` | чей | `key, on, left?` | `shield`, `help` (подмога), `half` (двойник), `minusminus`, `ghosting` |
| `effect` | на ком | `key`: стихия (`fire ice water electric nature metal dark light poison wind`) или вещь (`volley edge`), `by` чей приём, `el`, `text` подпись для `State.tr` | победный приём стихии оставил след или сработала вещь. Урон, лечение, шкала и щит от него идут своими событиями рядом |
| `glitch` | чей, 0 общий | `key, good, call` или `off = true` | сбой начался или кончился (после четвёртой стычки) |
| `fixed` | чей | `key` | нажали «Исправь!» |
| `rewind` | 0 | `hp, meter, will` — пары новых значений | «Время назад» |
| `patch` | чья | `kind, text, kit?, mat?, el?, body?, grow?, weak` | дописка прижилась |
| `jail` | чей | `key, ok` | |
| `cage` | кого | `on` | провал джейлбрейка, клетка на четвёртую стычку |
| `ko` | кого | — | |
| `win` | чья | `by`: `ko` или `time`, `why` причина или nil | |

`patch.kind`: `shield, heal, strike, grow, speed, help, element, hat` (`hat` — не понял слово: шляпа и +11). `kit` — вещь, которая прирастает; `body` — id тела подмоги.

## Приём (`f.moves.hit | guard | dodge`)

`{ key, kind, el, name, en, item?, thing?, blink? }`: `thing` — чем летит (`FIGHT.md`), `blink` — исчезнуть и появиться у врага. У каждого приказа свой, от тела, вещи (`item`) или слова. Слово-стихия переименовывает приёмы тела и меняет их `el`: «огненный выдох» → «ледяное дыхание», «когти» → «когти со льдом». `name` — по-русски, перевод знает `Say`. `kind` — вид движения:

`melee slash slam kick bite charge shot throw beam cast swarm shield heal counter`

Клипы из `RIG.md`: `melee → jab`, `slash slam kick bite charge throw beam cast` — одноимённые, `shot → shoot`, `swarm → summon`, `shield counter → guard`, `heal → cast`. Издалека: `shot throw beam cast swarm` (`Rules.FAR`).

## Боец `f` (`Recipe.build(recipe)`)

Одинаковый у всех, собранный боец общий: не менять, для сбоев брать копию.

| Поле | Что |
| --- | --- |
| `name` | промпт, до 26 знаков |
| `id` | id тела из `Nouns` или nil (не узнали) |
| `plan, body, fly, nowings, scale` (0,65–1,6), `wide, neck, eyes` (1, 2 или 3), `skin?` | форма |
| `colors` | три цвета `#rrggbb`. Слово-краска и материал меняют первый; светящиеся слова (`mat` fire, neon, electric) оставляют свои первый и второй, их цвет — третий |
| `painted` | игрок сам назвал цвет, он в `colors[1]` |
| `kit` | имена вещей, самые важные первыми |
| `mat` | материал из слова игрока или nil: `iron steel gold silver bronze copper diamond crystal stone wood ice glass paper cardboard rubber plastic cloth wool leather plush lava slime chocolate candy cheese jelly bone brick concrete sand mud snow neon foam bubblegum clay marble porcelain pixel hologram water fire cloud leaf` |
| `stuff` | материал для правил: из слова или свой у тела |
| `element` | стихия, ключ `Numbers.elements` |
| `char, mood` | характер (`angry, coward, sly…`) и лицо для `Puppet.mood`: `calm angry sly happy hurt scared sleepy dizzy shout mad goofy proud kind` |
| `place` | место рождения: `hell heaven space ocean jungle desert north city school kitchen dump future past dream game` или nil |
| `heads` | сколько голов назвал игрок (2–5) или nil |
| `mount` | на ком или на чём едет: id тела из `Nouns` или `"broom"`; облик бойца от этого не меняется |
| `clear` | прозрачность тела 0–1: «невидимый» 0,75, «прозрачный» 0,5 |
| `pair` | вещь из `kit`, которую держит в обеих руках: «с двумя пистолетами» |
| `me` | боец — сам игрок («я на драконе»): цвет кожи взять у хозяина |
| `gift` | польза вещи: `volley edge cover lift` или nil, правила — `FIGHT.md` |
| `count` | 1; 2 и больше — «два кота», «армия уток»: рисуй помощников поменьше |
| `unknown` | незнакомое слово: написать на груди. `guess = true` — не узнали само тело |
| `star` | сильный приказ тела. В бою `F.who[i].star`: учитывает выбор за 2★ |
| `lean` | веса замаха `hit, guard, dodge` |
| `plus, cost` | прибавки вещи, материала и приёма к приказам и их цена |
| `even` | поправка силы тела из `data/Even`, на экране не показывать |
| `tags` | метки для причин |

## Сбои и джейлбрейки

`data/Glitches`: `by[key]` — `side` (`bad good all`), `ru, en` название, `say, sayEn` подпись, `look` — чем показать: поля вида `headless derp flip limp` и `scale mat eyes`, `hand`/`back` (вещь), `clip` (клип Anim) или `fx` (имя для `Fx`). `keep = true` — «Пусть!» обычно выгоднее.
`data/Jails`: `by[key]` — `ru, en, say, sayEn, chance, rarity` 1…4. `data/Conds`: `by[key]` — `ru, en, up, down` (метки), `good, bad`.
Все эти строки переведены в `data/en/Fight.luau`, поэтому на экран идут через `State.tr(x.ru)`, `State.tr(x.say)`.

## Чего ядро ждёт от сервера сверх `Types`

- `Recipe.fresh = true` — тела не было в трёх последних матчах игрока: +20 шкалы.
- `Match.used = { {[kind] = true}, {…} }` — виды дописок, которые игрок уже делал в этом матче: повтор на 30 % слабее.
- `Match.teach`: ключи `hit guard dodge glitch patch jail`. Чего нет — закрыто. nil — открыто всё.
- `Match.kind == "tour"` — сбои только общие.
- `Input.luck` ставит сервер и рассылает вместе с решениями.
- Джейлбрейк один на матч: после использования убрать `Match.jail` у следующих раундов и не принимать `jail`.
