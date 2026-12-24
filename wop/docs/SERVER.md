# Сервер: общие двери

Часть «игрок» (Main, Store, Seat, Base, Train, Shop, Filter, Daily, Goals, Actions). Остальные серверные модули пользуются только тем, что ниже.

## Как подключить свой модуль

Main сам находит все ModuleScript в `src/server`, кроме этих, и зовёт у таблицы, если функции есть:

```
M.start()                          -- до первого игрока, по очереди имён (World первым)
M.join(player, seat, p)            -- сохранение загружено, Me ещё не ушёл
M.leave(player)                    -- до записи сохранения: здесь ещё можно менять p. Не ждать (yield)!
M.step(now)                        -- раз в секунду, now = workspace:GetServerTimeNow()
M.frame(now, dt)                   -- каждый кадр, только если без этого никак (бой)
```

Править Main не нужно. Ошибка в одном модуле не роняет остальные: пишется в журнал. Модуль, который ждёт в `step`, держит только сам себя: следующий `step` придёт, когда закончится прошлый.

## Actions: просьбы клиента (`Do`)

```
local Actions = require("./Actions")
Actions.on("queue", function(c, on)   -- c: { player, seat, p }, дальше сырые значения клиента: проверяй тип сам
end)
```

Зовётся, только когда сохранение загружено и игрок не превысил частоту (Config.rate, Config.burst). После любого ожидания проверяй `Seat.of(c.player) == c.seat`: игрок мог выйти. Имя, занятое дважды, — ошибка при старте. Мои имена: pick, buy, sell, floor, collect, train, lesson, night, wake, chores, gift, code, look, shop, step, guard (альбом и охрана). Твои: всё про бой, двор, `story, daily, revenge, jail, deal, cage`.

## Seat: кто за каким участком

```
type Seat = { player: Player, plot: number, lang: "ru"|"en", ready: boolean, busy: string? }
Seat.of(player): Seat?      Seat.at(plot): Seat?      Seat.user(userId): Seat?      Seat.list(): { Seat }  -- только ready
Seat.nick(player): string
Seat.me(player)             -- «разослать Me и участок»: можно звать сколько угодно, уйдёт один раз в конце кадра
Seat.busy(player, what?)    -- чем занят (nil — свободен) + me. Читать: seat.busy. "duel", "story", "boss", "tour", "queue", "write"…
Seat.tell(player, kind, …)  -- канал Tell
Seat.toast(player, text, args?)   -- Tell "toast"; text по-русски, перевод в своём data/en/*.luau
Seat.shout(text, args?)     -- toast всем
```

## Store: сохранение

```
Store.get(player): Profile?   -- живая таблица: меняй прямо в ней
Store.touch(player)           -- «изменилось»; без неё запишется всё равно при автосохранении
Store.save(player): boolean   -- записать сейчас (ждёт). Нужно только для покупок
Store.safe(player): boolean   -- можно ли писать
Store.open(имя): DataStore?   -- своё хранилище (записи бойцов и т. п.); nil в Studio без доступа. Все вызовы в pcall
```

Поля Profile, которые меняет часть «бои и двор»: `rung, story, cups, shadow, fame, jails{[key]=n}, prisoner?, grudge?, daily.day` (сутки последнего решённого задания, `Economy.day(os.time())`). Остальное меняет часть «игрок» — через функции ниже. Нужно новое поле — `p.more[имя]` (сохраняется как есть: таблицы из чисел, строк и булевых), Me его не показывает.

## Деньги и итог боя

```
Base.pay(player, tokens, причина): number   -- сам умножит (пропуск, подарок Двору, «Новая модель»), пошлёт me и аналитику; вернёт, сколько дал
Base.spend(player, tokens, причина): boolean -- false и ничего не взял, если не хватает
Economy.<числа>                              -- shared/core/Economy: fight(kind, win, rung), guess, …

Goals.fought(player, { kind = "duel", win = true, prompt = "злой кот", ai?, human = true, foe = userId?, rung? }): number
```

`Goals.fought` звать один раз на игрока в конце матча. Делает сразу всё: счётчики `fights, wins`, альбом, мастерство слов, цели первого дня, очко войны фракций и недели (только `human`, не больше 5 за сутки с одним соперником), аналитику, плату по `Economy.fight`. Возвращает токены для экрана итогов. Кубки, ступень, клетка, обида — твои. Просроченных пленника и обиду убирает Base.

`Daily.point(player, n)` — ещё очки недели (турнир, босс). `Shop.on` не нужен: «Снова на босса», «Моё слово боссу», «Дождь» после оплаты ложатся в запас, спрашивай `Shop.take(player, "bossback" | "bossword" | "rain")` — true, если был и потрачен (слово проверь Filter до этого). `Shop.has(player, "gold")` — пропуск, `Shop.strict(player)` — этому игроку нельзя случайное за деньги. `Shop.knows(player, key)` — ответил ли Roblox о пропуске: пока нет, ничего за его отсутствие не отнимай; `Shop.late(fn(player, key))` — пропуск нашёлся уже после входа.

`Goals.count(player, key, n?)` — прибавить дело: `jail, boss, tour, guess, friend, cage`.

## Боец игрока

```
Base.recipe(player, prompt, hint?, human: boolean): Types.Recipe   -- power, accuracy, heat, patches, stars, fav, skin, seed уже посчитаны
Base.words(player, human: boolean): number                        -- сколько слов влезает: на лестнице 5 с первого боя и до 9 уроками
Filter(player, text, limit?, words?): string?                     -- ждёт. Чистый текст или nil (toast уже послан). Пустое, длинное, решётки — nil
Filter.stored(player, text): string                               -- ждёт. Сохранённый текст перед показом другим: слова словаря и снова фильтр; не прошёл — карточка «огненный рыцарь»
Filter.peek(player, text): string                                 -- то же сразу: пока фильтр думает — карточка
Public.text(prompt), Public.patch(text), Public.recipe(recipe)    -- shared/core/Public: что видят другие. Наружу — только через них
Inbox.send(userId, item), Inbox.read(fn)                          -- вести игроку, которого здесь нет: до трёх, отдаются при входе
Train.waking(player): string?                                     -- утренний боец ждёт бесплатного боя: его слово; Train.woke(player) — бой сыгран
```

## Что ещё видит клиент в `Me` сверх Types.Me

| Поле | Что |
| --- | --- |
| `plot` | номер моего участка |
| `words` | сколько слов влезает в промпт на лестнице |
| `next` | три карточки, которые дадут после идущего обучения: ровно они и придут. Показывать до оплаты «Доучить»; товары `train10…480` есть в `goods`, только пока идёт обучение |
| `season` | сезон: `{ n, no, key, name, till, points, step, free, plus, has, today }`. `no` — номер для показа, `step` 0…30, `free` и `plus` — сколько ступеней дорожки уже выдано, `has` — есть ли «Плюс», `today` — очков за сутки из `Season.DAY`. Что на ступени: `Season.reward(n, step, plus)` → `{ kind = tokens / shadow {value} / jail {key} / look {look, key} }`, токены — `Season.tokens(step, rate)` |
| `endless` | бесконечная лестница: `{ open, run, top, best }` — открыта ли, сколько уже подряд, рекорд сезона, рекорд навсегда |
| `rush` | секунд ускорения в запасе: снимутся со следующего обучения |
| `night.more` | второе ночное слово; пока его нет, `nightPick` на месте |
| `wake` | слово утреннего бойца, ждущего бесплатного боя |
| `goals` | дела первого дня: `{ key, text, pay, done }`; все сделаны — nil |
| `chore` | `{ id, kind = power / rat / bug / dust, slot?, till }`; сделал — `chores(id)`, не раньше чем через 1,5–3 с |
| `base.at` | время, на которое посчитан `bank`. Сейчас в копилке `min(cap, bank + rate × (now − at) / 60)` |
| `base.off` | `{ [место] = true }` — стоит, но не включено: не хватает света |
| `base.hot` | перегрев 0…1; `base.free` — железо из набора, ставится даром |
| `goods` | что можно купить сейчас: `{ [ключ] = { price, tokens? } }`. `tokens` — живое число: сколько придёт именно этому игроку (у `tokens1…3` растёт с базой: `Economy.pack` от ставки без временных прибавок), его и писать крупно на товаре. Нет ключа — не показывать. Имена и описания — data/Goods. Цену лично для игрока клиент может уточнить сам (`GetProductInfoAsync`) |
| `credits` | купленное и не потраченное: `night2, bossback, bossword, rain` |
| `owns` | пропуска и заслуженное: `war` (корона недели), `starter` |
| `guards` | места охранников в альбоме, до трёх; `guard` — первый |
| `models` | сколько раз сделана «Новая модель», +10 % к токенам за каждую; действие `model()`, когда `rung` = 48 |
| `strict` | случайное за деньги этому игроку нельзя |

`stars` — звёзды по ключу словаря: `Lexicon.parse(слово).main.id`. `boost` — до какого времени у Двора двойные токены. `look("fav", "hit" | "guard" | "dodge")` — какой приказ получает звезду. `Plot` тоже несёт `guards`.

`World ("week", { week, till, war = { [ИИ] = очки }, top = { { user, nick, points } }, last = ИИ? })` — война ИИ и таблица недели, раз в 75 с; `last` — победитель прошлой недели, его цвет красит небо.

`World ("endless", { season, till, top = { { user, nick, points } } })` — таблица бесконечной лестницы за сезон, раз в 80 с.

`Tell ("offer", { kind = "starter", key = "starter", price })` — набор новичка: одно предложение за всё время, после второй победы, когда игрок уже на базе. Покупка — `shop("starter")`, закрыл — ничего не слать.

`Tell ("reward", { kind, … })`: `box {slot, item}`, `floor {floor}`, `bank {tokens}`, `away {tokens}` накоплено без тебя, `gen {gen}`, `lesson {key, card}`, `wake {word}`, `star {word, stars}`, `chore {chore, tokens}`, `daily {tokens, shadow, streak}`, `code {tokens, shadow}`, `goal {key, text, tokens}`, `shop {key}`, `gift {from, till}`, `model {models}`, `season {step, plus, tokens? / shadow? / jail? / look?, key?}` (облик — `look(look, key)`; уже есть — придут `shadow`), `fight` бесконечной лестницы несёт ещё `run, best, record`.

## Сезон, лестница, помост

- `core/Season` — 28 дней с понедельника по UTC, 30 ступеней по 100 очков, три набора обликов по кругу. Ступени выдаются сами, забирать нечего; `Seasons.add(player, points)` — ещё очки. Бои считает `Goals.fought`, задание, босса и турнир — `Seat.did("puzzle" | "boss" | "tour")`.
- Новый вид облика `title` (титул): `look("title", key)`, у всех видно в `Plot.looks.title`.
- `core/Climb` — кто на ступени: `Climb.at(me.models, rung)` → `{ n, ch, boss, foe, conds?, skill, power }`, вся лестница — `Climb.order(me.models)`. При `models` = 0 то же, что `data/Story`; дальше страница лестницы должна брать соперников отсюда. Боссы и страницы истории на своих местах.
- `Stage.conds` — условия раундов по порядку (после «Новой модели»), `Stage.cond` меняется каждый раунд. `Stage.endless` — бой бесконечной лестницы, `rung` в нём — номер боя.
- Действие `endless()`: один раунд, проиграл или вышел — назад до вехи (каждые 5). Когда лестница пройдена, `story()` ведёт сюда же.
- Помост у площадки: `Vip` раз в 0,2 с возвращает к ступенькам всех, кто без «Золотого контейнера».
- Пять звёзд слова: `Recipe.scene` = ключ слова (`Lexicon` id). Бойцу с ним — своя сцена рождения, её видят все.

## Проверки

`tests/PlayKit.luau`: `k.server({ with = { "Match", "Queue" } })` поднимает сервер без экрана, `k.enter`, `k.act(c, действие, …)`, `c.me`, `k.told(c, "reward", kind)`, `k.saved`, `k.put`, `k.on(e, function(need) … end)`.

Случайная игра: `tools/tests.sh "^Soak"` — 1, 3 и 8 игроков, все серверные модули вместе, законные и незаконные просьбы, выходы и покупки посреди чего угодно. `SOAK=100 tools/tests.sh "^Soak"` — другая игра; упавшая повторится точь-в-точь с тем же числом.
