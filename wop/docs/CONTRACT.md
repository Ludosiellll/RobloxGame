# War of Prompts: устройство кода и договор между частями

Папка `wop/` — новая игра. `promptfight/` — прошлая версия, из неё берём готовое, потом удалим.

## Правила для всех

1. Каждый пишет только в свои файлы (раздел «Кто чем владеет»). Нужна правка в чужом — скажи в отчёте, не правь сам.
2. `--!strict`, табы, русские комментарии, маленькие файлы (до ~350 строк), без лишних обёрток. Сначала тест, потом код, где есть логика.
3. Сервер решает всё: деньги, время, итог боя. Клиент присылает намерения.
4. Любая строка для игрока — по-русски в коде через `State.tr("…")` / `Say.to`, её перевод — в `shared/data/en/<часть>.luau` (своя таблица у каждой части, `Say` собирает все файлы папки).
5. Телефон: кнопки от 60 точек, важное снизу и по бокам, экран 844×390 и 1280×720. Не больше 1 подсказки разом.
6. Вес: на экране не больше ~400 тысяч треугольников и ~1500 деталей; ничего не создаём каждый кадр; `BulkMoveTo` для движений.
7. Имена ИИ (chatGPD, Clawde, DeepSik, Gemeni, Grokk) только из `shared/data/Factions.luau`. Никаких чужих логотипов.
8. Никаких ключей, паролей и имён людей в файлах. Никаких пометок о том, какой моделью написано.
9. Команды дольше минуты дробить. Процессор общий на всех (4 ядра): Blender запускать по одному процессу на человека.

## Мир

Крыша, вечер. 1 м = 3,6 стада. Ось вверх Y. Центр площадки (0, 0, 0), пол крыши Y = 0.
- 8 участков: по 4 вдоль X по обе стороны. `Places.plot(i)` даёт CFrame участка: начало — середина пола первого этажа, -Z смотрит на центр крыши (наружу из базы к игрокам).
- База: открытые спереди контейнеры друг на друге, этаж 26 × 16 × 11 стадов (ширина X, глубина Z, высота), лестница справа снаружи.
- Перед базой своё кольцо для боёв 24 × 14 (`Places.ring(i)`), в центре крыши — вертолётная площадка, `Places.ring(0)`, радиус 26, вокруг места зрителей и большие экраны.
- Места под железо: `Places.slot(floor, kind, n)` — CFrame относительно участка. kind: `compute` (1 этаж: 4, выше по 6), `cool` (1 на этаж), `power` (1 на этаж), `decor` (3 на этаж). На первом этаже слева верстак с главным компьютером: `Places.desk()`.

## Модели

`shared/data/Kit.luau` — детали бойцов, создаёт `models/publish.py`: `[имя] = { id = "rbxassetid://…" (сетка), size = Vector3, at = Vector3 }`; at — смещение середины сетки от сустава. Цвет слова умножается на цвет вершин, материал — `Enum.Material`.
`shared/data/Props.luau` — предметы мира с запечёнными текстурами: `[имя] = { id = число (asset модели), size = Vector3, at = Vector3 }`; at — середина от нижней точки опоры. Сервер при старте грузит их через `InsertService:LoadAsset` в `ReplicatedStorage.Props`, клиент клонирует.
Вперёд у всех моделей +Z в игре (в Blender вперёд -Y; `export` поворачивает сам).

## Кто чем владеет

| Часть | Файлы |
| --- | --- |
| Сборка целиком | `shared/Types, Net, Config, Say, data/Factions`, `default.project.json`, `docs/CONTRACT.md` |
| Бойцы | `shared/Rig, Materials, data/Kit`, `client/Puppet, Anim, Shapes`, `models/bodies.py…` |
| Снаряжение | `shared/data/Kits, Things`, `models/gear.py, things.py` |
| Мир | `shared/Places, data/Props, data/Hardware`, `server/World`, `client/Sky`, `models/world.py` |
| Правила | `shared/core/*`, `shared/Recipe`, `shared/data/Nouns, Traits, Numbers, Glitches, Jails, Conds, Links, Aliases` |
| Сервер: игрок | `server/Main, Store, Seat, Base, Train, Shop, Filter, Daily, Goals`, `shared/core/Economy`, `shared/data/Lessons, Goods` |
| Сервер: бои и двор | `server/Match, Queue, Yard, Boss, Tour, Night, Capture, Ghosts`, `shared/core/Cycle`, `shared/data/Bosses, Tours` |
| Экран | `client/Main.client, State, Ui, Hud, Guide, Pages/*`, `client/Base` (своя база: покупка, коробки, комната) |
| Бой на экране | `client/Arena, Fx, Sound, FightUi, Camera, Crowd, Raid` |
| Тексты | `shared/data/Story, Lines, Puzzles, en/*` |

## Сеть

`Do` (клиент → сервер): `pick(ai)`, `word(text)` сдать промпт (любой режим), `swap(old, new)`, `order(hit|guard|dodge)`, `patch(text)`, `jail(key)`, `fix(bool)`, `story()`, `daily()`, `queue(bool)`, `challenge(userId)`, `accept(userId)`, `revenge()`, `join(boss|tour)`, `guess(1|2)`, `again()`, `leave()`, `buy(slotId, itemId)`, `sell(slotId)`, `floor()`, `collect()`, `train()`, `lesson(1…3)`, `night(word)`, `wake()`, `guard(albumIndex)`, `cage(bool)`, `deal(jailKey)`, `chores(id)`, `gift()`, `code(text)`, `look(kind, key)`, `shop(key)`, `step(n)`.
`Me`: `Types.Me` целиком. `World`: `("plot", i, Plot?)`, `("yard", Yard)`. `Tell`: `("toast", text, args)`, `("reward", {kind, …})`, `("offer", …)`, `("line", key)`.
`Match` (сервер → все, кто на сервере): `("stage", Stage)`, `("open", Match, at)` — оба промпта сданы, оживление с времени `at`; `("beat", id, Beat, at)`; `("go", id, n, {Input, Input}, at)` — решения такта `n`, развязка играется с времени `at`; `("over", id, {win, why})`; `("close", id)`.
Время везде `workspace:GetServerTimeNow()`.

## Бой

`core/Fight` не знает о времени и сети:
```
Fight.new(m: Match): F            -- F.who[1..2]: { f: Fighter, hp, max, meter, will, star, mood, … }, F.why: причины {text, args, who, v}
Fight.beat(F): Beat               -- следующий такт
Fight.go(F, {Input, Input}): {Event}  -- применить решения; события с временем t внутри развязки
Fight.bot(F, who, skill): Input   -- решение бота
F.win: 0|1|2|nil
```
Сервер: `beat` → ждёт до `close` + 0,15 с → `go`. Клиент держит свой такой же F и по `go` получает те же события. Пришло поздно — бойцы кружат, потом развязка.

События (`k`): `move` (сошлись), `strike {order, power, el, move}` (move — вид приёма: melee, slam, shot, beam, swarm, kick, bite, charge, throw…), `hurt {d, big, el, why}`, `block`, `miss`, `counter`, `draw`, `heal {d}`, `meter {v}`, `will {v}`, `glitch {key, good}`, `fixed`, `patch {kind, text, kit?, grow?}`, `jail {key, ok}`, `cage`, `legend {el, body}`, `status {key, on}`, `rewind`, `ko`, `win`. Кто владеет правилами, дописывает сюда список в `docs/EVENTS.md`.

## Экономика (числа — `core/Economy`, меняются только там)

- Токены: победа над человеком 60, проигрыш 25, лестница 50 + 12 за ступень, угадал 15, мелкие дела 8–20, база `rate` в минуту в копилку до `cap` (2 часа; с «Ночной сменой» 10 часов).
- Поколение: нужны вычисления W(g); время = W(g) / compute, от 1 минуты до 8 часов, идёт и без игрока. Готово — выбор одного урока из трёх.
- Ночь: одно слово из трёх, силуэт под тканью, 8 часов; утром боец с этим словом, бесплатный бой и +1★ слову.
- Клетка: победил человека — его боец у тебя 12 часов, +30 % к `rate`; проигравшему видно, у кого он, «Отбить» даёт бой с записью и двойную награду.
- Против людей у всех 8 слов и равная сила. База и поколения дают токены, облик, карточки, уроки для лестницы и боссов.

## Двор: цикл 12 минут от времени сервера, одинаков для всех

0:00–3:00 босс, 3:20 общий раунд (кто хочет, до 2,5 мин), 6:00–9:30 турнир (набор до 40 с; пустые места — записи и боты; один живой — сетка на 4 и меньший приз), 9:30–12:00 ночь с торговцем. Остальное спокойно.

## Что открывается когда (одно новое за раз)

Бой 1: слово и Бей. Бой 2: Закройся и карточка дописки. Бой 3: Обойди. Поколение 2: обучение и терминал. Поколение 3: дуэли. Поколение 4: ночь, клетка, турнир. Поколение 5: босс двора, задание дня. Первая ночь после этого: торговец и джейлбрейки. Поколение 7: лига недели.
