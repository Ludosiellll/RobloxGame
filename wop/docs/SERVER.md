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
-- plot 0 — гость без базы: `Seat.ring(seat)` вернёт nil, бою годится любое свободное кольцо. В Seat.list гости есть, в Seat.at и у «plot» — нет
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
| `plot`, `guest` | номер моего участка; `guest = true` и `plot` nil — базы заняты, играет без своей, `State.mine` пуст. Освободится — придёт `plot` и toast |
| `cues` | сколько раз показали «выдал себя — жми то же», 0…2; показал — `cue()` без значений |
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
| `credits` | купленное и не потраченное: `night2, bossback, bossword, rain, theme` |
| `owns` | пропуска и заслуженное: `war` (корона недели), `starter` |
| `base.rooms` | пристройки: `{ [ключ data/Rooms] = true }`; цена с учётом замены редкой комнаты — `Economy.roomPrice(rooms, key)`, ближайшая — `Economy.nextRoom(rooms, floors)` |
| `push` | true — уведомления настроены, можно просить согласие (client/Reach) |
| `ad` | `{ tokens }` — сколько добавит ролик; кнопку показывать, только если `GetAdAvailabilityNowAsync` сказал «можно» |
| `guards` | места охранников в альбоме, до трёх, с вехой `guard` до четырёх; `guard` — первый |
| `marks` | большие вехи: `{ n, have = { [ключ data/Marks] = true } }`, `n` — сколько обучений закончено за всё время |
| `weekly` | слова недели: `{ n, till, done = { [ключ слова] = true }, paid }`; сами слова — `Weeks.at(n).words` |
| `invites` | приведённые друзья: `{ n, most }` |
| `models` | сколько раз сделана «Новая модель», +10 % к токенам за каждую; действие `model()`, когда `rung` = 48 |
| `avatar` | мой вид для бойца «я»: `{ skin?, shirt?, pants?, style? }`; нет — Roblox ещё не ответил. Своим промптам отдавать в `Portrait.prompt(…, { avatar })` |
| `strict` | случайное за деньги этому игроку нельзя |

Вид «я»: `server/Avatar` при входе спрашивает `Players:GetHumanoidDescriptionFromUserIdAsync` (три попытки, вход и бой не ждут) и держит до выхода. Цвета волос и одежды там нет, только номера моделей: шлём кожу, лысину и цвет тела вместо пустых футболки и штанов. Поле есть только у промптов с «я»: `avatar` в рецепте боя и в записи, `face` у бойцов общего раунда и участка, `fa`, `fb` у пар турнира; пустая таблица — «я», но вид неизвестен.

`stars` — звёзды по ключу словаря: `Lexicon.parse(слово).main.id`. `boost` — до какого времени у Двора двойные токены. `look("fav", "hit" | "guard" | "dodge")` — какой приказ получает звезду. `Plot` несёт промпты `guards` всех охранников, `faces` — вид «я» по номеру охранника строкой, `marks` — открытые вехи.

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

## Пристройки

`data/Rooms` — двенадцать, с четвёртого и пятого этажа; действие `room(key)`, награда `Tell ("reward", { kind = "room", key })`, у всех видно в `Plot.rooms`. Считает `Economy.rooms(rooms, "rate" | "cool" | "cap" | "train" | "fight")`, строит `World` → `Annex`. `lab`, `vault`, `gym` — одна на базу: новая сменяет прежнюю, половина её цены возвращается. Прогон `tests/Economy.spec` следит, чтобы до 20-го дня не было трёх пустых дней подряд.

## Большие вехи, слова недели, друзья

- **Вехи** (`data/Marks`, `server/Marks`): 27, 37, 49 и 59 законченных обучений. По прогону обычный, осторожный и платящий игрок доходят на 20, 30, 42 и 52-й день (±3, проверяет `tests/Economy.spec`). `body` — ИИ гуляет по балкону роботом в своём облике, `ring` — кольцо у базы со светом, гирляндой и табло (`Annex`), `guard` — ещё один охранник, `holo` — ядро ИИ над крышей. Ни силы, ни токенов: сроки этажей те же. Счёт — `p.more.trained`, «Новая модель» его не обнуляет. Страница — `Pages/Marks`.
- **Слова недели** (`data/Weeks`, `server/Weekly`): двенадцать наборов по восемь, смена в понедельник 00:00 UTC, первый — с 28 декабря 2026, потом по кругу. Выиграл бой со словом — оно сразу получает следующую звезду, раз за неделю каждое. Все восемь — 8 теневых монет. Токенов нет: час работы базы в неделю сдвигал пятый этаж на два дня. Страница — `Pages/Words`.
- **Приглашённый друг** (`server/Invites`): друг сыграл первый бой — обоим облик `duo`, позвавшему за второго и четвёртого по 10 теневых монет, за третьего и пятого титулы `host` и `crowd`. Больше пяти не считаем. Позвавшего не было в игре — получит при входе.
  От накрутки: кто позвал, говорит только `GetJoinData().ReferredByPlayerId` (`LaunchData` можно подделать); друг в игре впервые, аккаунту от трёх дней, он в друзьях у позвавшего; список UserId в `prompts_invites`, один человек засчитан один раз. Правила: [приглашения с наградой](https://create.roblox.com/docs/production/promotion/referral-system).

Новые виды `Tell ("reward", { kind, … })`, показывает `client/Letters`:

| Вид | Поля | Когда |
| --- | --- | --- |
| `mark` | `key` | открылась веха |
| `week` | `n` | началась новая неделя слов |
| `weekword` | `ru, en, stars` | слово недели засчитано, `stars` — сколько у него теперь |
| `weekly` | `shadow` | собраны все восемь |
| `invited` | `nick?` | другу: облик `duo` у него и у позвавшего |
| `invite` | `n, look?, key?, shadow?` | позвавшему: засчитан друг номер `n` |

## Купленный вид в бою

Рецепт несёт `birth` и `cheer`: ключ облика или nil, если обычный. Кладёт `Base.recipe`, рисуют `Fight/Entry` и `Fight/Cheers`. Силы и времени бою не меняют.

| Поле | Ключ | Что | Товар |
| --- | --- | --- | --- |
| `birth` | `bolt` | молния с неба | `birthbolt` |
| | `drone` | дрон привозит коробку | `birthdrone` |
| | `cake` | боец выпрыгивает из торта | `birthcake` |
| | `puddle` | поднимается из лужи глюков | `birthglitch` |
| `cheer` | `rockets`, `ducks`, `errors` | салют, уточки, окна с ошибками | `finishers` |
| | `statue` | золотая статуя победителя | `winstatue` |
| | `disco` | шар и танцпол | `windisco` |
| | `ufo` | тарелка с лучом | `winufo` |

Эти семь товаров и `theme` лежат в `store/goods.json`. Пока номера нет в `data/Ids`, товар и его облик не видны.

## Причины вернуться

Всё молчит, пока владелец не впишет номера: `data/Push` (id строк), `data/Badges` (номера значков), `bank2` в `store/ids.json` (товар за рекламу).

- `Push` — прямые запросы Open Cloud. На выходе ставит «слово выучено» к концу ночи и «сезон кончается завтра» за 30 часов (только тем, кто в нём играл), на входе снимает; «бойца забрали» — сразу, если хозяина нет (`Inbox.heard`), не чаще раза в 12 часов. Перед отправкой спрашивает согласие, чужих имён и слов не пишет. Пять отказов подряд — десять минут тишины. Вход по уведомлению — событие `push_<ключ>`.
  Правила: [уведомления](https://create.roblox.com/docs/production/promotion/experience-notifications), [Open Cloud](https://create.roblox.com/docs/cloud/guides/experience-notifications), [отложенная отправка](https://devforum.roblox.com/t/game-notifications-scheduled-sends-and-new-analytics/5033731).
- `Badges` — десять вех, условия смотрят на сохранение: значок догонит тех, кто дошёл раньше. Правила: [значки](https://create.roblox.com/docs/production/publishing/badges).
- `Ads` — действие `ad()`: ещё +25 % к тому, что база накопила за отлучку от 30 минут, раз в сутки. Доля и частота — от цели «ежедневный зритель быстрее не больше чем на 15 %» (`tests/Economy.spec`): +50 % давали 21–25. Токены выдаёт только чек `bank2`, рекламный или обычный. Правила: [реклама за награду](https://create.roblox.com/docs/production/promotion/rewarded-video-ads), [требования к рекламе](https://en.help.roblox.com/hc/en-us/articles/13722260778260-Advertising-Standards).

Руками владельца:

1. Уведомления: Creator Dashboard → Engagement → Notifications — три строки из `data/Push`; ключ Open Cloud с правами `user.user-notification:read` и `:write`; секрет `API_KEY` для `apis.roblox.com` в Secrets; в Studio разрешить HTTP-запросы. Игре нужно от 100 посещений.
2. Значки: Engagement → Badges — десять из `store/badges.json`: картинки 512 × 512 в `store/img/badge_<ключ>.png` и `python3 tools/store.py badges` (ключу Open Cloud нужны права `legacy-universe.badge:manage-and-spend-robux` и `legacy-badge:manage`). Пять в сутки бесплатно, платных команда не создаёт: повторить на следующий день.
3. Реклама: публичная игра, в среднем от 2 000 разных посетителей в месяц, анкета зрелости; аккаунт 13+ с подтверждённой личностью и двухшаговым входом; Monetization → Ads → Settings, включить показ; товар `bank2` из `store/goods.json`.
4. Приглашения: Engagement → Referral Rewards — плашка с наградой в окне приглашения. Счёт друзей работает и без неё.

## Общий раунд и вызов по ссылке

Дважды за круг сам: через 200 с от начала (спокойное время) и через 575 с (ночь), и ещё по кнопке. Набор до 15 с → 25 с на слово → бои до 70 с → голоса 12 с → итог 10 с; до босса и турнира кончается всегда. Открыто после первого боя.

Созвать: `call("party", alone?, theme?)`. Нельзя при боссе, турнире, другом раунде и если до них меньше 110 с; для сервера раз в 3 минуты. Созвавший сразу записан. Живой один — нужно `alone = true` (согласен на записи и ботов), иначе только toast. `theme` — ключ из `data/Themes`, тратит купленное `me.credits.theme` (товар `theme` в `data/Goods`, `credit = true`; номер — в `data/Ids`) в миг начала раунда.

`State.yard.call` — можно ли созвать: `{ at, till, n }`; `at` — с какого времени (перерыв), `till` — до какого, `n` — сколько на сервере живых после первого боя. Меньше двух — сначала спроси согласие на записи. nil — сейчас нельзя.

Запись из своего боя: `join("party")` в `sign` или `write` — «записан, приду»; передумал — `join("party", false)`. Бой не меняется. Через 2 с после его итога (или по «Дальше» и «Ещё») игрок переходит в `users`, `me.busy = "party"`. Кто дописывает бой, ради того письмо один раз длится ещё 15 с; не успел — выходит с toast, без штрафа.

`State.yard.party` (вне раунда nil):

| Поле | Что |
| --- | --- |
| `state`, `till` | `sign` набор, `write` пишем, `fight` бои, `vote` голоса, `done` итог, `few` никто не зашёл |
| `text`, `n`, `key` | тема (русская строка, перевод через `tr`), её номер в `data/Themes`; что засчитаем — `Themes.hint(Themes.list[n], lang)`, у части тем nil |
| `names`, `users`, `max` | кто записался, сколько мест (8, вместе с `later`); `ready` — UserId сдавших |
| `later` | записаны и доигрывают свой бой: `{ { user, nick } }`. Свой UserId здесь — «записан, жду конца боя»; `more = true` — письмо уже продлили, `till` новый |
| `by`, `own` | кто созвал (nil — раунд по расписанию); true — тему выбрал он сам |
| `pairs` | как у турнира: `{ a, b, ka?, kb?, aa, ab, win?, place?, id? }`; `ka`, `kb` — "ghost" или "bot", `aa`, `ab` — ИИ. Нет `id` — бой без живых, сосчитан сразу |
| `fighters` | с `vote`: все бойцы, лучшие первыми: `{ nick, ai, kind?, user, p, win, score, votes? }`. `p` — показной промпт, `votes` приходят только в `done` |
| `top` | номера трёх лучших в `fighters`: для больших экранов |
| `voted`, `funny` | сколько голосов отдано; номер самого смешного (нет голосов — nil) |

Действия: `join("party")` в `sign` (свободный), `word(text)` в `write` (не по теме — toast с подсказкой, пишет ещё), `vote(номер в fighters)` в `vote`: один голос, не за себя, голосуют и зрители, `leave()`. У записавшегося `me.busy = "party"`, бой — обычный `Match` с `kind = "party"`. Награда: `Tell ("reward", { kind = "party", place = "best" | "funny", tokens })`; за сам бой — обычная `fight`.

Гость по ссылке друга: если друг здесь и свободен, другу приходит `Tell ("offer", { kind = "challenge", user, nick, ai, till, link = true })` на 10 с. Ответ — `accept(user)` или `decline(user)`; `decline` годится и для обычного вызова. Отказ и молчание — бой с записью. Друг был занят — гостю после боя с записью `Tell ("offer", { kind = "live", user, nick, ai, till })`: кнопка «Теперь вживую» шлёт `challenge(user)`.

## Проверки

`tests/PlayKit.luau`: `k.server({ with = { "Match", "Queue" } })` поднимает сервер без экрана, `k.enter`, `k.act(c, действие, …)`, `c.me`, `k.told(c, "reward", kind)`, `k.saved`, `k.put`, `k.on(e, function(need) … end)`.

Случайная игра: `tools/tests.sh "^Soak"` — 1, 3 и 8 игроков, все серверные модули вместе, законные и незаконные просьбы, выходы и покупки посреди чего угодно. `SOAK=100 tools/tests.sh "^Soak"` — другая игра; упавшая повторится точь-в-точь с тем же числом.
