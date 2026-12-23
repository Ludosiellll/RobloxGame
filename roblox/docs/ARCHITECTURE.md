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
  tools/             test.luau, sim.luau, smoke.luau, check.sh, playshots/ (снимки захода глазами игрока)
```

Подключение только строками: `require("./X")`, `require("../core/X")`; из сервера и клиента `require("@game/ReplicatedStorage/Shared/core/Config")`. Так одни и те же файлы работают и в Studio, и в Lune. Все файлы начинаются с `--!strict`. Комментарии на русском, короткие, про «зачем». Имена в коде на английском.

## Время

Всюду одни часы: `workspace:GetServerTimeNow()`. Логика их не читает, а получает аргументом `now`. Все моменты в снимке и событиях — на этих часах, клиент рисует ровно к ним.

## Логика: `core/Run.luau`

```lua
export type PlayerInfo = { id: number, name: string, newcomer: boolean, unlocked: number? }   -- unlocked: до какого уровня дом открыт у него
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
  run: { id: number, phase: Phase, start: number, finish: number?, level: number,
         next: number, cap: number,                                                      -- уровень следующего захода и выше какого нельзя
         count: number, active: number,                                                  -- сколько было в начале части и сколько играет сейчас, без замерших
         buttons: number, buttonsMax: number, gong: { have: number, need: number, finish: number, by: { number } }?, bonus: boolean, stage: number },
  host: { act: string, start: number, finish: number?, chore: string?, gaze: boolean, range: number,
          belly: boolean, target: number?, side: number, attack: Attack?,                -- side: куда сперва посмотрит, когда оглядывается, 1 влево, −1 вправо
          why: "wall" | "rope" | nil,                                                    -- отчего stun: врезался или порвали канат
          free: boolean, thirsty: boolean },                                             -- возьмёт просимое; возьмёт чашку
  players: { [string]: {
      state: "house" | "hold" | "moving" | "tub" | "wait", seat: number?, holds: string?, helper: number?, leads: boolean?,
      alarm: { start: number, finish: number, trust: boolean }?,                       -- trust = false: «Вежливо» уже не поможет, кнопки нет
      smile: number?, seen: number?,                                                    -- seen: 0..1, глаз над головой
      down: number?, safe: number?, holdFinish: number?, bellAt: number?, voluntary: boolean?,
      rope: { finish: number, need: number, have: number }?,
      turning: boolean?, cutting: boolean?, swing: number?,                             -- крутит штурвал; уже режет чужой канат; до какого времени летит на канате
      newcomer: boolean } },
  items: { [string]: { state: "locked" | "shelf" | "held" | "floor" | "host" | "float" | "tub" | "lost",
      x: number, y: number, z: number, by: number?, finish: number? } },                -- и "heart": состояния "chest" | "held" | "float" | "tub"
  pearls: { boolean },                                                                   -- true — уже взята
  tea: { state: "brewing" | "ready" | "held" | "drinking", at: number?, by: number?, divers: number },   -- divers: сколько нырнуло на этом зевке
  pepper: { state: "table" | "held", by: number? },
  favour: { id: string, chore: string, state: "wait" | "held", by: number?, x: number, y: number, z: number, start: number, finish: number }?,
  wheel: { freeAt: number?, progress: number, turning: { number }, openAt: number? },
  water: { start: number?, scale: number, drainFrom: number?, drainLevel: number? },
  tub: { state: "parked" | "waiting" | "sailing" | "arrived", s: number, v: number, seats: { [string]: number }, sum: number },
  result: { win: boolean, sum: number, items: { string }, stars: { boolean }, coins: { [string]: number }, again: { string }, finish: number, opened: number? }?,   -- opened: какой уровень открылся
}
type Attack = { kind: "slam" | "rope" | "ram", x: number, z: number, yaw: number, start: number, hit: number, seq: number, len: number }   -- len: длина полосы до стены, у slam 0
```

`players[id].holds` — вещь, `"heart"`, `"tea"`, `"pepper"` или `"favour"`. Добыча из них — только вещи и Сердце.

Когда заход кончился, сервер добавляет раздел `metrics: { [string]: Metrics.Row }` — счётчики проверки для экрана итога. Логика о нём не знает.

`host.act`: `greet, walk, look, chore, search, stare` (заметил), `take` (идёт забирать), `putback, sip, yawn, hiccup, inhale, sneeze`, `thanks` (кланяется, `target` — кто принёс), `rage` (превращение), `swim, slam, rope, reel` (тянет), `ram, stun, gulp` (проглотил, 1,2 с), `miss` (никого не задел, 0,8 с), `idle` (задел, 0,8 с), `grabmiss` (ванна ушла: итог победы), `farewell` (выставил за дверь: итог поражения).

### События

Таблицы `{ k: string, at: number, ... }`. Нужны для звука, эффектов и действий с персонажами.

| k | поля | что делает получатель |
|---|---|---|
| `alarm`, `polite`, `caught` | id, item, button (для caught) | «!», улыбка, пуговица отлетает |
| `take`, `drop`, `put`, `shelf` | id?, item, x, z | звук и рывок вещи |
| `open` | items | шкафы открылись: после дела, после просьбы или потому что полки пусты |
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
| `favour` | favour, chore, finish | просит подать |
| `favourOver` | favour | не дождался |
| `fetch`, `served` | id, favour, button (для served) | взяли просимое; отдали, button — пришил пуговицу |
| `sign` | id, sign = "tea" / "dive" / "heart" / "help" / "look" | знак над головой |

### Действия (`press`)

Перед ними клиент один раз шлёт `ready`: части запущены, можно начинать первый заход (сервер ждёт не дольше 5 с).

`take` item · `drop` · `put` · `tea` · `give` · `dive` · `gong` · `polite` · `heart` · `pearl` номер · `bell` · `swing` · `pot` (взять перечницу) · `pepper` · `fetch` (взять просимое) · `serve` (отдать его) · `wheel` true/false · `sit` место? · `stand` · `row` · `struggle` · `cut` id · `help` item (взяться вторым) · `ping` · `again` · `level` номер (только на итоге, не выше `run.cap`).

### Правила, которые легко сломать

- **Просьбы** (`Favour`). Дело `soup` → `salt`, `clock` → `key`, `telescope` → `cloth`, `bed` → `pillow`; места в `Layout.favours`. Одна за раз, живёт 25 с, даже если дело кончилось; взяли в последний миг — не меньше 15 с на дорогу. Следующая не раньше чем через 12 с, первая — когда что-то лежит в ванне. Бросил, упал, вышел — вещь на прежнем месте. Нести можно на глазах. Подают, когда `host.free`: он идёт, занят делом, ищет, оглядывается, икает или несёт украденное. Прерванное дело он потом доделывает.
- **Шкафы.** Очередь открывают законченное дело, поданная просьба и шесть секунд пустых полок (`Config.quiet.restock`).
- **Мелочь.** `Layout.items` — двенадцать трофеев, `Layout.extras` — десять вещей для компании, `from` — с какого числа игроков лежит. `Layout.loot` — все вместе. В снимке только те, что есть в доме; у двери состав может поменяться, если кто-то вошёл или вышел.
- **Чашка и перечница** в руках не дольше 20 с, потом сами на столе. Перечницу берут, только пока светится живот.
- **Штурвал.** Одно нажатие `wheel true` — крутит сам, пока не отошёл на 2,5 стада, не сбит, не пойман и не сел. Нажал на бегу — место запоминается через 0,6 с. `wheel false` — перестать.
- **Кто замер.** 15 с без шага и нажатия — и человек не считается в голосах гонга, скорости штурвала, ожидании ванны и переноске крупного. Сидящий в ванне и крутящий штурвал не замерли.
- **Пуговицы.** С одного человека за заход не больше `Config.gaze.buttonsPerPlayer`: 3, 2, 1, 1 по числу игроков. Сброс персонажа во время «!» — всё равно что попался.
- **Уровень.** `run.cap` — самый высокий, открытый хотя бы у половины присутствующих. Открылся новый — `run.next` сразу он.
- **Первый урок** ждёт, пока морж увидит новичка с добычей напрямую; у каждого новичка свой.
- **Морж в громкой части** бьёт с одного места один-два раза, потом отплывает на 10 стадов; застоялся на 3 с — сначала переплывает. Не встаёт в проёмах и у подножия лестниц (`Nav.bars`), останавливается на точках `Nav.stands`. Без каната не больше трёх ударов подряд.

### Остальные чистые модули

- `Geo`, `Layout`, `Config` — готовы.
- `Nav.luau` — `Nav.path(fromX, fromZ, toX, toZ): {{x,z}}` по точкам `Layout.nav`; в воде выше 8 стадов морж не выходит из зала и слипа.
- `Water.luau` — `Water.level(water, now): number` по секции снимка. Одинаково на сервере и клиенте. `Water.floorAt(x, z, y)`: пол, лестница, галерея, слип, площадки трюма.
- `Move.luau` — `Move.speed(snapshot, id, depth, now): number`: скорость ходьбы и плавания с учётом ноши, лежания, улыбки (0).
- `Offer.luau` — `Offer.best(snapshot, id, x, y, z, now, near?): { action: string, arg: any?, key: string, urgent: boolean }?` — одно главное действие для большой кнопки. Порядок в доме: вежливо, вырваться, перерезать, нырнуть, отдать чай, подать просимое, поперчить, взять перечницу, сесть, колесо, положить, чай, взять или помочь нести, взять просимое, гонг. В ванне: грести, встать. В трюме: колокол, сердце, жемчужина, канат. `near` — где морж и остальные игроки: снимок мест не знает, а без них нет «отдать чай», «перерезать» и «помочь нести».
- `Guide.luau` — `Guide.step(snapshot, id, now, ...): { x: number, y: number, z: number, key: string }?` — стрелка и строка. Новичку — всю тихую часть, остальным — внутри моржа, в громкой части, с просимым или перечницей в руках, когда светится живот и когда брать больше нечего. К тому, что на галерее, ведёт по лестнице: подножие (или место, где ступени выходят из воды), площадка, цель.
- `Score.luau` — итог, звёзды, монеты, полка. `Text.luau` — `Text.get(lang, key, args)`, языки en и ru. Реплики моржа — ключи `say.*`; у частых по два-три варианта `say.alarm.1`, `say.alarm.2`…, сколько их, говорит `Text.variants(key)`.
- `Codec.luau` — упаковка позы моржа в buffer.
- `Reach.luau` — все расстояния «дотянулся ли», общие для `Press` и `Offer`: что предложила кнопка, сервер примет. `Hold.luau` — площадки, бочки, якоря, канат трюма по часам. `ClipMath.luau` — распаковка и смешивание клипов моржа.
- Внутренние части `Run`: `Press` (действия), `Host` и `Walk` (тихая часть), `Favour` (просьбы), `Storm` (громкая), `Tub`, `Crew` (люди и вещи), `Types`, `Rng`. Снаружи их не зовут.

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
- `Camera`, `Lens` — предел, луч до стен, тряска, поставленные кадры. Мебель, штурвал, корпус и парус ванны, своя ноша между камерой и игроком просвечивают (`Shapes.clear`) — только у него.
- `Hud` и `hud/` — пуговицы, большая кнопка, строка, стрелка, знаки над головами, итог, полка. Рисунки `Art`, перо `Ink` (`Path2D` и плоские `Frame`), места `Place`, полотна `Stage`. Значок рисуется при первом показе и дальше хранится.
- Полотна снизу вверх: `HudWorld` 8, `Hud` 10, `HudResult` 20, чёрный экран `Fade` 50.
- Морж: `HostView` берёт `ReplicatedStorage.Models.Walrus` и отдаёт его `HostModel` (место, посадка в воде, сцепки). `HostClips` решает, какой клип и с какого мига, `WalrusRig` двигает кости, `WalrusMaw` — пасть, веки и пуговицы, `HostProps` — вещи в лапах. Модели или движений нет — одна строка в журнал и заглушка `HostBody` с `HostPose`. Движения попадают в сборку сами из `roblox/local` (папка `Clips` в `default.project.json`): файл места, собранный с ними, в открытый репозиторий не кладём.
- Реплики моржа: `hud/Voice` решает, что и когда он скажет, `hud/Speech` и `Tag` рисуют бирку. Новая реплика — ключ `say.<имя>.<n>` в `Text` и правило в `Voice`.
- Итог: карточка `hud/Results` и снимок `hud/Photo` строятся один раз, по частям в первой тихой части, и дальше используются снова.
- Просимое подать рисует `ItemView` вместе с добычей, чашку и перечницу — `Tea`.
- Дом из файла: `shared/Import` ищет части по именам из `docs/HOUSE_IMPORT.md`. Чего нет в файле, рисует код.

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
