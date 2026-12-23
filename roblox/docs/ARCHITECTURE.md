# Устройство кода «Rob the Monster»

Правила игры — в `docs/superpowers/specs/2026-12-23-rob-the-monster-design.md`. Числа — в `Config.luau`, план дома — в `Layout.luau`. Здесь описано, кто за что отвечает и чем обмениваются части.

```
roblox/
  src/shared/core/   чистая логика: никаких game, workspace, Instance, task, os.clock. Работает в Lune.
  src/shared/        Net.luau (каналы), Build.luau (невидимые тела столкновений по Layout), Look.luau (цвета и свет)
  src/server/        Main.server.luau и модули сервера
  src/client/        Main.client.luau, модули клиента, hud/. Свой README
  tests/             *.spec.luau, engine/ (поддельный движок), bots/
  docs/              этот файл
  local/             модель и клипы автора, в репозиторий не попадает
  tools/             test.luau, sim.luau, smoke.luau, check.sh
```

Подключение только строками: `require("./X")`, `require("../core/X")`; из сервера и клиента `require("@game/ReplicatedStorage/Shared/core/Config")`. Так одни и те же файлы работают и в Studio, и в Lune. Все файлы начинаются с `--!strict`. Комментарии на русском, короткие, про «зачем». Имена в коде на английском.

## Время

Всюду одни часы: `workspace:GetServerTimeNow()`. Логика их не читает, а получает аргументом `now`. Все моменты в снимке и событиях — на этих часах, клиент рисует ровно к ним.

## Логика: `core/Run.luau`

```lua
export type PlayerInfo = { id: number, name: string, newcomer: boolean }
export type Input = { x: number, y: number, z: number, ping: number }   -- ступни игрока; в трюме координаты мира
Run.new(o: { now: number, seed: number, level: number, players: { PlayerInfo }, again: boolean, test: boolean? }): Run
run:step(now: number, inputs: { [number]: Input })      -- вызывается 20 раз в секунду
run:press(now: number, id: number, action: string, arg: any?): boolean   -- true, если действие сработало
run:join(now: number, info: PlayerInfo)
run:leave(now: number, id: number)
run:fell(now: number, id: number)        -- упал с карты или нажал сброс
run:snapshot(): Snapshot                 -- таблица только из простых значений, ключи-игроки строками
run:drain(): { Event }                   -- события с прошлого вызова
run:pose(): { x: number, z: number, y: number, yaw: number, s: number }  -- морж и путь ванны для частой рассылки. y — посадка в кресло или глубина в воде, не высота ступней
run:stats(id): Types.Stats?              -- счётчики для проверки: dives, polite, gong, swallowed, coins...
```

`press` сам проверяет расстояние, часть захода и состояние. Клиенту верить нельзя: любой `arg` может быть любого типа.

### Снимок

```lua
type Phase = "door" | "quiet" | "loud" | "finale" | "result"
type Snapshot = {
  run: { id: number, phase: Phase, start: number, finish: number?, level: number, next: number, count: number,   -- next: уровень следующего захода
         buttons: number, buttonsMax: number, gong: { have: number, need: number, finish: number }?, bonus: boolean, stage: number },
  host: { act: string, start: number, finish: number?, chore: string?, gaze: boolean, range: number,
          belly: boolean, target: number?, attack: Attack? },
  players: { [string]: {
      state: "house" | "hold" | "moving" | "tub" | "wait", seat: number?, holds: string?, helper: number?, leads: boolean?,
      alarm: { start: number, finish: number, trust: boolean }?,                       -- trust = false: «Вежливо» уже не поможет, кнопки нет
      smile: number?, seen: number?,                                                    -- seen: 0..1, глаз над головой
      down: number?, safe: number?, holdFinish: number?, bellAt: number?, voluntary: boolean?,
      rope: { finish: number, need: number, have: number }?,
      turning: boolean?, cutting: boolean?,                                             -- крутит штурвал; уже режет чужой канат
      newcomer: boolean } },
  items: { [string]: { state: "locked" | "shelf" | "held" | "floor" | "host" | "float" | "tub" | "lost",
      x: number, y: number, z: number, by: number?, finish: number? } },                -- и "heart": состояния "chest" | "held" | "float" | "tub"
  pearls: { boolean },                                                                   -- true — уже взята
  tea: { state: "brewing" | "ready" | "held" | "drinking", at: number?, by: number? },
  wheel: { freeAt: number?, progress: number, turning: { number }, openAt: number? },
  water: { start: number?, scale: number, drainFrom: number?, drainLevel: number? },
  tub: { state: "parked" | "waiting" | "sailing" | "arrived", s: number, v: number, seats: { [string]: number }, sum: number },
  result: { win: boolean, sum: number, items: { string }, stars: { boolean }, coins: { [string]: number }, again: { string }, finish: number }?,
}
type Attack = { kind: "slam" | "rope" | "ram", x: number, z: number, yaw: number, start: number, hit: number, seq: number, len: number }   -- len: длина полосы до стены, у slam 0
```

Когда заход кончился, сервер добавляет раздел `metrics: { [string]: Metrics.Row }` — счётчики проверки для экрана итога. Логика о нём не знает.

`host.act`: `greet, walk, look, chore, search, stare` (заметил), `take` (идёт забирать), `putback, sip, yawn, hiccup, inhale, sneeze, stun, rage` (превращение), `swim, slam, rope, reel` (тянет), `ram, idle, wave` (провожает).

### События

Таблицы `{ k: string, at: number, ... }`. Нужны для звука, эффектов и действий с персонажами.

| k | поля | что делает получатель |
|---|---|---|
| `alarm`, `polite`, `caught` | id, item, button (для caught) | «!», улыбка, пуговица отлетает |
| `take`, `drop`, `put`, `shelf` | id?, item, x, z | звук и рывок вещи |
| `open` | items | шкафы открылись |
| `chore`, `look` | chore | звук дела, предупреждение |
| `teaReady`, `give`, `yawn` | id?, finish | чайник свистит, пасть открыта |
| `move` | id, place, x, y, z, yaw, how = "dive" / "swallow" / "sneeze" / "hiccup" / "respawn" / "join" | сервер переносит персонажа (`Transfer`) |
| `knock` | id, dx, dz, speed, up, time | клиент игрока двигает себя |
| `pull` | id, finish | канат тянет к моржу |
| `free` | id, by? | канат порван |
| `swing` | id, x, y, z, finish | клиент летит на канате сам, в кадр нажатия; сервер на это время не считает его упавшим |
| `gong`, `bell`, `pepper`, `inhale`, `sneeze` | id?, finish? | звук, свет |
| `loud` | reason | вода, свет, музыка |
| `attack` | attack | рисунок удара на полу, движение моржа |
| `boom` | kind, x, z | удар состоялся. Кого задело, говорит `knock` |
| `wheelFree`, `gate` | id? | ворота |
| `lost` | item | вещь утонула |
| `result` | | итог |
| `sign` | id, sign = "tea" / "dive" / "heart" / "help" / "look" | знак над головой |

### Действия (`press`)

Перед ними клиент один раз шлёт `ready`: части запущены, можно начинать первый заход (сервер ждёт не дольше 5 с).

`take` item · `drop` · `put` · `tea` · `give` · `dive` · `gong` · `polite` · `heart` · `pearl` номер · `bell` · `swing` · `pepper` · `wheel` true/false · `sit` место? · `stand` · `row` · `struggle` · `cut` id · `help` item (взяться вторым) · `ping` · `again` · `level` номер (на итоге и у двери).

### Остальные чистые модули

- `Geo`, `Layout`, `Config` — готовы.
- `Nav.luau` — `Nav.path(fromX, fromZ, toX, toZ): {{x,z}}` по точкам `Layout.nav`; в воде выше 8 стадов морж не выходит из зала и слипа.
- `Water.luau` — `Water.level(water, now): number` по секции снимка. Одинаково на сервере и клиенте. `Water.floorAt(x, z, y)`: пол, лестница, галерея, слип, площадки трюма.
- `Move.luau` — `Move.speed(snapshot, id, depth, now): number`: скорость ходьбы и плавания с учётом ноши, лежания, улыбки (0).
- `Offer.luau` — `Offer.best(snapshot, id, x, y, z, now, near?): { action: string, arg: any?, key: string, urgent: boolean }?` — одно главное действие для большой кнопки. Порядок в доме: вежливо, вырваться, перерезать, нырнуть, отдать чай, перец, сесть, колесо, положить, чай, взять или помочь нести, гонг. В ванне: грести, встать. В трюме: колокол, сердце, жемчужина, канат. `near` — где морж и остальные игроки: снимок мест не знает, а без них нет «отдать чай», «перерезать» и «помочь нести».
- `Guide.luau` — `Guide.step(snapshot, id, now, ...): { x: number, y: number, z: number, key: string }?` — стрелка и строка для новичка и в громкой части.
- `Score.luau` — итог, звёзды, монеты, полка. `Text.luau` — `Text.get(lang, key, args)`, языки en и ru.
- `Codec.luau` — упаковка позы моржа в buffer.
- `Reach.luau` — все расстояния «дотянулся ли», общие для `Press` и `Offer`: что предложила кнопка, сервер примет. `Hold.luau` — площадки, бочки, якоря, канат трюма по часам. `ClipMath.luau` — распаковка и смешивание клипов моржа.
- Внутренние части `Run`: `Press` (действия), `Host` и `Walk` (тихая часть), `Storm` (громкая), `Tub`, `Crew` (люди и вещи), `Types`, `Rng`. Снаружи их не зовут.

## Обмен: `shared/Net.luau`

Папка `ReplicatedStorage.Net`, создаёт сервер, клиент ждёт.

- `State` (RemoteEvent) — изменившиеся разделы снимка: `{ run = ..., host = ..., players = {...} }`, раздел целиком. `false` вместо раздела — его больше нет (`result`, `metrics` в новом заходе). Не чаще 10 раз в секунду. Вошедшему — всё сразу.
- `Events` (RemoteEvent) — список событий, сразу.
- `Pose` (UnreliableRemoteEvent) — buffer: время, x, y, z, yaw, s ванны. 15 раз в секунду.
- `Press` (RemoteEvent, от клиента) — `action, arg`. Ограничение по частоте из `Config.actionRate`.
- `Profile` (RemoteEvent) — монеты, полка, уровень: при входе и после итога.

## Сервер

- `Main.server.luau` — порядок запуска: свет, Build, Placeholder, Net, Data, Game. Клиент ждёт только `Net`, поэтому дом появляется раньше.
- `Placeholder.luau` — серый дом из простых тел, пока нет `Workspace.WalrusHouse`.
- `Game.luau` — цикл на Heartbeat, накопитель шага, один `Run`, рассылка, новый заход после «Ещё раз».
- `Characters.luau` — появление, R15, закреплённый рост, без столкновений между игроками, проверка скорости.
- `Transfer.luau` — единственное место, где сервер двигает персонажа.
- `RateLimit.luau` — ведро нажатий: обычные и частые (`row`, `struggle`) отдельно.
- `TubBody.luau` — ванна: одно незакреплённое тело с AlignPosition/AlignOrientation, владелец — сервер, четыре `Seat`, отключены до громкой части.
- `Data.luau` — сохранение, при сбое играть можно, поверх не пишем. `Metrics.luau` — счётчики проверки в журнал сервера и на экран итога в тестовой сборке.

## Клиент

`Main.client.luau` ждёт `game.Loaded` и `Net`, собирает `Store` (снимок, поза моржа с задержкой 0,15 с, события) и запускает части. Один цикл кадра (`BindToRenderStep`, сразу после стандартной камеры) и один цикл перед физикой (`PreSimulation`); своих циклов у частей нет. Как писать часть, что есть в `Store` и `ctx`, местные события, порядок и список картинок — в `src/client/README.md`.

- `Body` — свой персонаж: плавание, скорость, отталкивание от моржа, толчки, переноска вдвоём, полёт на канате и из пасти.
- `Input` — одна кнопка: E, X на геймпаде, палец. Зоны нажатия берёт у `hud/Button.hits()`. `drop` — Q, Y, маленькая кнопка.
- `Camera`, `Lens` — предел, луч до стен, тряска, поставленные кадры.
- `Hud` и `hud/` — пуговицы, большая кнопка, строка, стрелка, знаки над головами, итог, полка. Рисунки `Art`, перо `Ink` (`Path2D` и плоские `Frame`), места `Place`, полотна `Stage`. Значок рисуется при первом показе и дальше хранится.
- Полотна снизу вверх: `HudWorld` 8, `Hud` 10, `HudResult` 20, чёрный экран `Fade` 50.
- `WalrusRig`, `WalrusMaw` — проигрыватель клипов для настоящей модели моржа (`local/README.txt`). К `HostView` ещё не подключены: сейчас морж — `HostBody` или, если есть `ReplicatedStorage.Models.Walrus`, `HostModel`.

## Если модель не пришла

`Build` всегда строит невидимые тела столкновений по `Layout`. Видимые заглушки показываются, пока нет `Workspace.WalrusHouse`. Импортированный дом — только картинка: `CanCollide`, `CanQuery`, `CanTouch` выключены. При старте размеры его именованных частей сверяются с `Layout`, расхождение больше 0,5 стада пишется в журнал. Морж из файла: любые имена анимаций приводятся к списку `act`; чего нет, то заменяет движение кодом.

## Проверки

```bash
roblox/tools/check.sh
```

Типы (`luau-lsp`), тесты, прогон ботами, запуск сервера и клиентов на поддельном движке, сборка `build/RobTheMonster.rbxlx`. Инструменты ищутся в `$ROBLOX_TOOLS`.

По отдельности:

```bash
lune run roblox/tools/test.luau View          # один файл проверок по части имени
lune run roblox/tools/sim.luau --full         # баланс: все составы и уровни
lune run roblox/tools/smoke.luau "four 200"   # один прогон целой игры по части имени
```

`tests/engine` — поддельный Roblox: настоящие `Main.server` и `Main.client` работают в нём без изменений, со связью, задержкой, владением телами и простой физикой. Незнакомое свойство или метод — ошибка, список взят из API Roblox. `Pilot` играет за человека: видит только то, что пришло клиенту, и жмёт ту же кнопку. Чего движок не проверяет: как это выглядит, настоящую физику людей, анимации, звук, скорость на телефоне.

## Второй проход: договор

Решения после двух проверок и прогона ботами. Кто делает свою часть, опирается на этот раздел; когда всё сойдётся, он расходится по разделам выше.

**Зачем.** В команде полки пустеют и люди ждут по 40–70 с; морж молчит; штурвал крутится, только пока держишь палец; стрелка показывает на колесо сквозь пол; один человек может испортить заход четверым.

### Просьбы хозяина
Морж занят делом и вежливо просит что-нибудь подать. Принёс — он благодарит, сразу открывает следующий шкаф и пришивает одну оторванную пуговицу. Пока он благодарит, глаза закрыты, остальные выносят добро.

- Просят в четырёх делах: `soup` → `salt` (солонка на табурете в зале), `clock` → `key` (ключ от часов на столе в кабинете), `telescope` → `cloth` (тряпочка для линз на камбузе), `bed` → `pillow` (подушка на его кресле). План — `Layout.favours`: `{ id, chore, x, y, z }`.
- `snapshot.favour: { id: string, chore: string, state: "wait" | "held", by: number?, x: number, y: number, z: number, start: number, finish: number }?` — одна за раз, `nil` — просьбы нет. Живёт 25 с и дольше самого дела; следующая не раньше чем через 12 с. Первая — когда что-то уже лежит в ванне.
- Действия: `fetch` (взять просимое, руки пустые, в `holds` появляется `"favour"`), `serve` (отдать рядом с моржом, пока он свободен). Нести можно на глазах: это не добыча. Бросил или вышло время — вещь на прежнем месте.
- `host.act = "thanks"`, 2,5 с, взгляда нет, `target` — кто принёс.
- События: `favour { favour, chore, finish }`, `fetch { id, favour }`, `served { id, favour, button: boolean }`.

### Мелочь для компании
Ещё десять вещей, которых нет на полке трофеев: `compass`, `duck`, `mug`, `candle`, `jam`, `herring`, `boot` — мелкие, `lantern`, `portrait`, `globe` — средние. `Layout.extras`, те же поля, что у `items`, плюс `from: number` — с какого числа игроков лежит в доме. Компас — на галерее у колеса и для одиночки тоже: так люди узнают дорогу наверх до воды. В снимке они среди `items`, лишних там нет.

### Перечница и чашка
- `snapshot.pepper: { state: "table" | "held", by: number? }`. Когда светится живот, кнопка предлагает `pot` (взять со стола, `holds = "pepper"`), рядом с моржом — `pepper`.
- `snapshot.tea.divers: number` — сколько уже нырнуло. Мест нет — `dive` не предлагаем и не ведём.
- Чашка и перечница в руках не дольше 20 с, потом сами возвращаются на стол.

### Штурвал
Одно нажатие `wheel true` — крутит сам, пока не отошёл дальше 2,5 стада от места, не сбили, не поймал канат и не сел в ванну. `wheel false` — перестать. В громкой части стрелка ведёт к подножию ближней лестницы (`guide.stairs`), потом к верхней площадке, потом к колесу.

### Уровень
- `PlayerInfo.unlocked: number` — у каждого свой. `run.cap: number` — выше нельзя: это уровень, открытый хотя бы у половины присутствующих. `level` принимается только на итоге.
- Открылся новый уровень — `run.next` сразу становится им, а в `result.opened: number?` лежит его номер.

### Честность в команде
- Пуговиц за заход с одного человека не больше: `Config.gaze.buttonsPerPlayer = { 3, 2, 1, 1 }` по числу игроков. Дальше у него просто забирают вещь.
- Кто 15 с не двигался и ничего не жал, на время не считается: голоса гонга, скорость штурвала, ожидание ванны, переноска крупного.
- Сброс персонажа во время «!» — всё равно что попался.
- Первый урок («!» новичку) ждёт прямой видимости.
- Морж в громкой части меняет место после одного-двух канатов подряд и не останавливается в проёмах.

### Морж для клиента
`host.act` дополняется: `thanks`, `gulp` (проглотил, 1,2 с), `miss` (промахнулся, 0,8 с, вместо `idle`), `grabmiss` (не догнал ванну на слипе, финал победы), `farewell` (выставил за дверь, финал поражения). `host.why: "wall" | "rope" | nil` — отчего `stun`.
Реплики рисует клиент по событиям и `host.act`: ключи `say.*` в `Text`. Одновременно одна, над головой, 2,5 с; строка подсказки на это время прячется.
