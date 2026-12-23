# Клиент: как подключаются части

`Main.client.luau` ждёт `ReplicatedStorage.Shared` и `ReplicatedStorage.Net`, собирает `Store` и запускает части. Каждая часть — модуль в этой папке:

```lua
local Store = require("./Store")
type Ctx = Store.Ctx

local Body = {}
function Body.start(ctx: Ctx) end                  -- один раз, снимок может быть ещё пустым
function Body.step(ctx: Ctx, dt: number) end       -- необязательно: каждый кадр, сразу после стандартной камеры
function Body.physics(ctx: Ctx, dt: number) end    -- необязательно: каждый шаг перед физикой (RunService.PreSimulation)
return Body
```

Свои циклы на RunService части не заводят. Ошибка в одной части пишется в журнал один раз и не останавливает остальные.

Порядок в `step`: HostView, TubView, ItemView, Lockers, Gate, Tea, HoldView, GazeView, WaterView, AttackView, Jelly, Mood, Sound, Body, Input, Camera, Hud. Морж и ванна раньше вещей: вещи держатся за его лапы и за её дно.
Порядок в `physics`: HoldView (бочки), Body.
`step` и `physics` не зовутся, пока `store:ready()` ложно. После всех `start` клиент шлёт `Press("ready")`: сервер ждёт его, чтобы начать первый заход.

Новые тела каждый кадр не создаются: всё заведено в `start` или при первом снимке, спрятанное лежит под полом или вынуто из дерева. Двигать тела — через `Batch.move(part, cframe)`: в конце кадра они уходят одним `BulkMoveTo`.

## Ctx

| Поле | Что это |
|---|---|
| `ctx.store` | состояние, см. ниже |
| `ctx.net` | модуль `shared/Net` |
| `ctx.player` | `Players.LocalPlayer` |
| `ctx.press(action, arg?)` | единственный способ нажать: шлёт `Press` на сервер и в этот же кадр зовёт `store:onPress`, чтобы картинка ответила без задержки связи |
| `ctx.view` | папка `Workspace.View`, всё нарисованное на клиенте. Столкновений, лучей и касаний у этих частей нет |

`Config`, `Layout`, `Geo`, `Water` и прочее каждая часть подключает сама.

## Store

```lua
store.snapshot               -- последний снимок (Store.Snapshot). До первой рассылки все разделы nil
store:ready(): boolean       -- пришли ли run, host, players, items, water, tub, wheel, tea
store:changed(section, fn)   -- fn(value, previous) после замены раздела; если раздел уже есть — сразу. Возвращает отписку
store:onEvent(kind, fn)      -- fn(event) на событие сервера; kind "*" — на все. Возвращает отписку
store:onPress(fn)            -- fn(action, arg) в кадр нажатия своего игрока
store:emit(event)            -- местное событие для других частей (см. ниже), на сервер не идёт
store.now(): number          -- часы сервера, workspace:GetServerTimeNow()
store.pose(): Pose           -- где рисуется морж сейчас: { x, y, z, yaw, s, speed, turn, ahead, known }
store.id: string             -- свой ключ в snapshot.players
store:me(): PlayerState?     -- свой раздел players
store:root(id): BasePart?    -- HumanoidRootPart игрока по ключу players
store.offer                  -- что сейчас предлагает большая кнопка (ответ Offer.best). Пишет Input, читают Hud и ItemView (подсветка вещи)
```

`store.pose()` — поза на 0,15 с в прошлом между двумя пришедшими, вперёд не дальше 0,2 с, скачок больше 12 стадов без сглаживания. `s` — путь ванны той же задержкой, `speed` — стадов в секунду, `turn` — рад/с, `ahead` — на сколько радиан сервер уже повернул его дальше нарисованного, `known = false`, пока ни одной позы не пришло. Внутри кадра вызывать сколько угодно раз: считается один раз.

Свой игрок уже видит себя без задержки, поэтому отталкивание от моржа (Body) считать от `store.pose()`: от того, что нарисовано.

## Местные события (`store:emit`)

| k | поля | кто шлёт → кто ловит |
|---|---|---|
| `shake` | power 0..1, time | HostView, AttackView, Gate → Camera |
| `step` | x, y, z, power | HostView (тяжёлый шаг) → Sound |
| `splash` | x, y, z, power | WaterView → Sound |
| `thud` | what `"gateOpen"` или `"gateShut"`, x, y, z | Gate → Sound |
| `warn` | kind, x, z, hit | AttackView (начался замах) → Sound |

Затухание по расстоянию уже учтено в `power` у `shake`.

## Модули картинки

| Модуль | Что рисует |
|---|---|
| `HostView` | морж. Отдаёт `hand()`, `hands()`, `mouth()`, `top()`, `known()` |
| `HostBody`, `HostModel`, `HostPose`, `Mouth` | заглушка из простых тел; модель из файла; углы суставов по `act`; пасть с Сердцем |
| `ItemView`, `Items`, `Hot` | где лежит и как летит вещь; сами вещи; обводка той, что предлагает кнопка |
| `TubView` | ванна, колёса, одеяло-парус, вёсла. `slot(id)` — место вещи в ванне |
| `Lockers`, `Gate`, `Tea`, `Loose` | шкафы с дверцами; ворота, штурвал и цепь; чайник, чашка, перечница; поиск частей дома, которые надо качать |
| `HoldView`, `Jelly` | бочки, якоря, канат, крышка сундука, колокол; медузы |
| `GazeView`, `AttackView`, `WaterView` | клин взгляда; рисунок ударов и канаты; вода |
| `Mood`, `Sound` | свет и тон по частям захода, чёрный экран; звук |
| `Batch`, `Burst`, `Shapes`, `Ease` | перемещения за кадр, летящая мелочь, тела по описанию, кривые |

## Свои модели и звуки

Папка `ReplicatedStorage.Models`. Чего в ней нет, то рисуется из простых тел.

- **`Walrus`** — морж. Рост сам подгоняется под 13 стадов, ступни встают на пол, перёд определяется по костям рук. Если смотрит не туда — атрибут `Yaw` в градусах на модели. Анимации (`Animation` внутри модели) подбираются по словам в имени: `idle`, `walk`, `look`, `stare`, `sip`, `yawn`, `sneeze`, `rage`, `swim`, `slam`, `rope`, `ram`… полный список — `ANIMATIONS` в `HostModel`. Чего нет, то заменяет движение костей кодом. Не обязательно, но узнаётся: `Attachment` `Mouth` в пасти, части `Button1`…`Button3`, части со словом `wave` в имени (светятся в громкой части).
- **Вещи** — по id из `Layout.items`: `spoon`, `whistle`, `teatin`, `watch`, `sextant`, `harpoon`, `helmet`, `bottleship`, `accordion`, `figurehead`, `safe`, `bell`, и ещё `heart`, `pearl`.
- **Звуки** — таблица `SLOTS` в `Sound.luau`: вписать `rbxassetid://…`. Пустая строка — играет замена из файлов, которые есть в самом Roblox, или тишина.

## Кто что рисует

- Переноска: `ItemView` ставит вещь к корпусу несущего (`HumanoidRootPart`), вдвоём — посередине. Руки персонажа — `Body`.
- Чёрный экран на событие `move` (0,25 с туда, 0,35 с обратно) — `Mood`, ScreenGui `Fade`, DisplayOrder 50. Hud, который должен быть виден поверх, ставит больше.
- Глаз над головой, стрелка, строки, знаки `sign` — `Hud`.
- Бочки в трюме: `HoldView` создаёт их с настоящим столкновением и двигает в `physics` вместе с `AssemblyLinearVelocity`, на них можно стоять. Якорь — картинка, удар считает сервер (`knock`).
- Тряску камеры, приближение и поворот к моржу делает `Camera`.
