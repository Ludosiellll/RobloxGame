# Устройство кода «Rob the Monster»

Правила игры — в `docs/superpowers/specs/2026-12-23-rob-the-monster-design.md`. Числа — в `Config.luau`, план дома — в `Layout.luau`. Здесь описано, кто за что отвечает и чем обмениваются части.

```
roblox/
  src/shared/core/   чистая логика: никаких game, workspace, Instance, task, os.clock. Работает в Lune.
  src/shared/        Net.luau (каналы), Build.luau (стены и заглушки по Layout), Look.luau (цвета)
  src/server/        Main.server.luau и модули сервера
  src/client/        Main.client.luau и модули клиента
  tests/             *.spec.luau, engine/ (поддельный движок), bots/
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
run:pose(): { x: number, z: number, y: number, yaw: number }  -- морж для частой рассылки
run:stats(id): { ... }                   -- счётчики для проверки: dives, polite, gong, swallowed, coins...
```

`press` сам проверяет расстояние, часть захода и состояние. Клиенту верить нельзя: любой `arg` может быть любого типа.

### Снимок

```lua
type Phase = "door" | "quiet" | "loud" | "finale" | "result"
type Snapshot = {
  run: { id: number, phase: Phase, start: number, finish: number?, level: number, count: number,
         buttons: number, buttonsMax: number, gong: { have: number, need: number, finish: number }?, bonus: boolean, stage: number },
  host: { act: string, start: number, finish: number?, chore: string?, gaze: boolean, range: number,
          belly: boolean, target: number?, attack: Attack? },
  players: { [string]: {
      state: "house" | "hold" | "moving" | "tub" | "wait", seat: number?, holds: string?, helper: number?, leads: boolean?,
      alarm: { start: number, finish: number }?, smile: number?, seen: number?,         -- seen: 0..1, глаз над головой
      down: number?, safe: number?, holdFinish: number?, bellAt: number?, voluntary: boolean?,
      rope: { finish: number, need: number, have: number }?, newcomer: boolean } },
  items: { [string]: { state: "locked" | "shelf" | "held" | "floor" | "host" | "float" | "tub" | "lost",
      x: number, y: number, z: number, by: number?, finish: number? } },                -- и "heart": состояния "chest" | "held" | "float" | "tub"
  pearls: { boolean },                                                                   -- true — уже взята
  tea: { state: "brewing" | "ready" | "held" | "drinking", at: number?, by: number? },
  wheel: { freeAt: number?, progress: number, turning: { number }, openAt: number? },
  water: { start: number?, scale: number, drainFrom: number?, drainLevel: number? },
  tub: { state: "parked" | "waiting" | "sailing" | "arrived", s: number, v: number, seats: { [string]: number }, sum: number },
  result: { win: boolean, sum: number, items: { string }, stars: { boolean }, coins: { [string]: number }, again: { string }, finish: number }?,
}
type Attack = { kind: "slam" | "rope" | "ram", x: number, z: number, yaw: number, start: number, hit: number, seq: number }
```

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
| `gong`, `bell`, `pepper`, `inhale`, `sneeze` | id?, finish? | звук, свет |
| `loud` | reason | вода, свет, музыка |
| `attack` | attack | рисунок удара на полу, движение моржа |
| `boom` | kind, x, z, victims | удар состоялся |
| `wheelFree`, `gate` | id? | ворота |
| `lost` | item | вещь утонула |
| `result` | | итог |
| `sign` | id, sign = "tea" / "dive" / "heart" / "help" / "look" | знак над головой |

### Действия (`press`)

`take` item · `drop` · `put` · `tea` · `give` · `dive` · `gong` · `polite` · `heart` · `pearl` номер · `bell` · `swing` · `pepper` · `wheel` true/false · `sit` место? · `stand` · `row` · `struggle` · `cut` id · `help` item (взяться вторым) · `ping` · `again` · `level` номер (на итоге и у двери).

### Остальные чистые модули

- `Geo`, `Layout`, `Config` — готовы.
- `Nav.luau` — `Nav.path(fromX, fromZ, toX, toZ): {{x,z}}` по точкам `Layout.nav`; в воде выше 8 стадов морж не выходит из зала и слипа.
- `Water.luau` — `Water.level(water, now): number` по секции снимка. Одинаково на сервере и клиенте. `Water.floorAt(x, z, y)`: пол, лестница, галерея, слип, площадки трюма.
- `Move.luau` — `Move.speed(snapshot, id, depth): number`: скорость ходьбы и плавания с учётом ноши, лежания, улыбки (0).
- `Offer.luau` — `Offer.best(snapshot, id, x, y, z, now): { action: string, arg: any?, key: string, urgent: boolean }?` — одно главное действие для большой кнопки. Порядок: вежливо, вырваться, перерезать, нырнуть, отдать чай, сесть, грести, колесо, положить, колокол, сердце, взять, гонг.
- `Guide.luau` — `Guide.step(snapshot, id, now, ...): { x: number, y: number, z: number, key: string }?` — стрелка и строка для новичка и в громкой части.
- `Score.luau` — итог, звёзды, монеты, полка. `Text.luau` — `Text.get(lang, key, args)`, языки en и ru.
- `Codec.luau` — упаковка позы моржа в buffer.

## Обмен: `shared/Net.luau`

Папка `ReplicatedStorage.Net`, создаёт сервер, клиент ждёт.

- `State` (RemoteEvent) — изменившиеся разделы снимка: `{ run = ..., host = ..., players = {...} }`, раздел целиком. Не чаще 10 раз в секунду. Вошедшему — всё сразу.
- `Events` (RemoteEvent) — список событий, сразу.
- `Pose` (UnreliableRemoteEvent) — buffer: время, x, y, z, yaw, s ванны. 15 раз в секунду.
- `Press` (RemoteEvent, от клиента) — `action, arg`. Ограничение по частоте из `Config.actionRate`.
- `Profile` (RemoteEvent) — монеты, полка, уровень: при входе и после итога.

## Сервер

- `Main.server.luau` — порядок запуска: Net, Build, Data, Game.
- `Game.luau` — цикл на Heartbeat, накопитель шага, один `Run`, рассылка, новый заход после «Ещё раз».
- `Characters.luau` — появление, R15, закреплённый рост, без столкновений между игроками, проверка скорости.
- `Transfer.luau` — единственное место, где сервер двигает персонажа.
- `TubBody.luau` — ванна: одно незакреплённое тело с AlignPosition/AlignOrientation, владелец — сервер, четыре `Seat`, отключены до громкой части.
- `Data.luau` — сохранение, при сбое играть можно, поверх не пишем. `Metrics.luau` — счётчики проверки в журнал сервера и на экран итога в тестовой сборке.

## Клиент

- `Main.client.luau` — ждёт Net и Shared, собирает `Store` (снимок, поза моржа с задержкой 0,15 с, события) и запускает части.
- `HostView` — морж: модель из `ReplicatedStorage.Models.Walrus`, если есть, иначе заглушка из простых тел. Позы и движения по `act` и времени.
- `WorldView` — вещи, ванна, чайник, колесо, ворота, шкафы, пуговицы, трюм с бочками и якорем. `GazeView` — клин на полу. `WaterView` — поверхность воды и пена. `AttackView` — рисунок ударов. `Mood` — свет и цвет по частям захода. `Sound`.
- `Body` — плавание, скорость, отталкивание от моржа, толчки, переноска вдвоём, раскачка на канате. `Camera` — предел, луч до стен, тряска. `Input` — одна кнопка: E, геймпад X, палец.
- `Hud` — пуговицы, большая кнопка, строка-подсказка, стрелка, глаз над головой, итог, полка. Рисунок тушью: `Path2D`, без градиентов, стекла и стандартных плашек.

## Если модель не пришла

`Build` всегда строит невидимые тела столкновений по `Layout`. Видимые заглушки показываются, пока нет `Workspace.WalrusHouse`. Импортированный дом — только картинка: `CanCollide`, `CanQuery`, `CanTouch` выключены. При старте размеры его именованных частей сверяются с `Layout`, расхождение больше 0,5 стада пишется в журнал. Морж из файла: любые имена анимаций приводятся к списку `act`; чего нет, то заменяет движение кодом.

## Проверки

```bash
roblox/tools/check.sh
```

Типы (`luau-lsp`), тесты, прогон ботами, запуск сервера и четырёх клиентов на поддельном движке, сборка `.rbxlx`. Инструменты ищутся в `$ROBLOX_TOOLS`.
