# Экран: что кому и как звать

Файлы интерфейса: `client/Main.client, State, Ui, Home, Hud, Gain, Guide, Things, Spots, Base, Crate, Body, Mess, Pick, Write, Prompt, Portrait, Talk, Boost, Social, Pages/*`. Файлы боя: `client/Arena, FightUi, Camera, Fx, Sound, Crowd, Raid, Sky, Puppet, Anim, Shapes`.

## Как подключается бой

`Main` сам находит модули боя рядом с собой: `Sound, Fx, Sky, Camera, Arena, FightUi, Crowd, Raid` (в этом порядке). Править `Main` не нужно. Из модуля берётся, что есть:

```lua
M.start()          -- один раз, когда пришёл первый Me; здесь подписываемся на Net и State
M.step(dt)         -- каждый кадр, dt не больше 0,05
```

`Puppet.flush()` зовёт `Main` один раз в конце кадра, сами не зовите.

## State

```lua
State.me: Types.Me           -- пусто (nil) до первого ответа сервера
State.plots: { [number]: Types.Plot }   State.mine: number?   -- номер моего участка
State.yard: Types.Yard?
State.stages: { [number]: Types.Stage }  -- все матчи сервера по id
State.own(): (Types.Stage?, number?)     -- мой матч и моя сторона (1|2)
State.screen: string         -- wait, pick, base, page, write, fight
State.user, State.lang ("ru"|"en"), State.mute, State.touch
State.color(ai?): Color3   State.deep(ai?): Color3   -- цвет фракции, без имени — моей
State.tr("Русская строка {n}", { n = 3 }): string
State.now(): number          -- время сервера
State.go("order", "hit")     -- действие на сервер (список в CONTRACT)
State.onChange(fn)           -- что угодно выше поменялось
State.tell(kind, fn)         -- письма канала Tell: toast, reward, offer, line и свои
State.play(name, pitch?, volume?)   -- звук. Модуль Sound ставит State.sound = function(name, pitch, volume)
```

Экраны `write` и `fight` включаются сами по моему матчу: `state == "write"` — пишем промпт, всё остальное, пока матч не закрыт, — `fight`. Пока экран один из этих двух, камерой владеет `Camera`; на остальных — интерфейс (или обычная камера Roblox). Плашки базы на это время спрятаны.

Звуки, которые просит интерфейс: `tap, back, open, no, coins, buy, drone, land, tear, bolt, learn, chime, cloth, spark, broom, card, word`.

## Ui: кирпичи

Всё меряется в своих единицах: телефон 844×390 = 844×390 единиц, на большом экране единица растёт (1280×720 → 948×533). Высота не меньше 380.

```lua
local layer = Ui.layer("Fight", 6)       -- ScreenGui внутри вырезов + рамка на весь экран. Порядок: база 5, бой 6, страницы 10, промпт 11, вызов 14, тосты 20
Ui.size(): (number, number)              -- ширина и высота в единицах
Ui.top(): number                         -- левее этого x сверху лежат кнопки Roblox (высота полосы 44)
Ui.onSize(fn)                            -- экран поменялся: перерисуйся
Ui.C                                     -- plate, plate2, line, text, dim, ink, paper, tape, bad, good, wood
Ui.make(class, parent, { свойства, round = 10 })
Ui.frame(parent, x, y, w, h, color?, round?)
Ui.plate(parent, x, y, w, h)             -- плашка
Ui.text(parent, x, y, w, h, text, size, color?, style?, more?)   -- style: "body" (по умолчанию), "bold", "black", "mono"
Ui.button(parent, x, y, w, h, text, kind, press, { icon, size, sub, name, off })  -- kind: "main" (цвет фракции, одна на экран), "plain", "quiet"
Ui.icon(parent, x, y, size, name, color?)
Ui.bar(parent, x, y, w, h, color): (k: number) -> ()     -- полоса, вызов ставит долю 0…1
Ui.num(n): string                        -- 12 400, 1,2 млн
Ui.clock(seconds): string                -- 0:45, 2 ч 10 мин
Ui.tween(o, seconds, { свойства }, style?)   Ui.pop(o)    -- движение; уважает «меньше движения»
Ui.clear(parent)
```

Крупно и просто (закреплено в `tests/Look.spec.luau`): на телефоне 844×390 основной текст не мельче 20, мельче (16) только пояснения через `Ui.note` — без них экран тоже понятен. На базе и на странице не больше трёх чисел (в лавке и у железа ещё цены). Вместо чисел — полосы и слова. Кошелёк на странице — только где он нужен (`MONEY` в `Hud`).

```lua
Ui.lines(text, size, style?, w): (число строк, ширина)
Ui.story(parent, x, y, w, h, text, size, color?, style?)  -- длинный текст: уменьшает до 20, не влез — листается
Ui.note(parent, x, y, w, text, color?)   -- пояснение 16
Ui.picture(parent, x, y, size, name)     -- картинка товара
```

Правила вида: серо-синяя плашка без обводки и тени, один цвет — цвет фракции игрока, набранное игроком и слова ИИ — моноширинным (`mono`), остальное Montserrat. Без градиентов, свечений, эмодзи и надписей заглавными. Кнопка не меньше 60×44, важная от 60 в высоту. Справа снизу 100×100 единиц на телефоне занято кнопкой прыжка Roblox (в бою персонаж стоит, место свободно).

## Prompt: поле и пять карточек-слов

Одно на всю игру. Поле, пять карточек, счётчик слов; при открытой клавиатуре поднимается над ней само.

```lua
Prompt.open({
	kind = "patch",                 -- "word" | "patch" | "swap": от этого зависят карточки
	title = tr("Что допишем?"),     -- одна строка над полем
	words = 3, limit = 40,          -- предел слов и знаков
	till = время_сервера?,          -- полоска времени
	send = function(text) end,      -- отдал; окно закрывается само
	back = function() end,          -- необязательно: крестик
	button = tr("Дописать"),        -- необязательно
})
Prompt.close()   Prompt.shown: boolean
Prompt.dock(): number               -- доля экрана снизу, занятая окном: подними камеру
```

Промпт боя (`write`) открывает `Main` сам: соперник, его прошлый промпт, счёт и время там же. Бою нужны `patch` и `swap`.

## Что на чьей стороне

| Экран | Чей |
| --- | --- |
| верх боя, приказы, сбой, джейлбрейк, итог раунда, карточка «промпт против промпта» и «Поделиться» | бой |
| награда за бой: `Tell reward`, летящие токены и слово | интерфейс |
| угадать победителя у чужого боя, экраны двора | бой (`Crowd`) |
| клетка на базе, «Отбить» | интерфейс |

Перевод строк боя кладите в `shared/data/en/FightUi.luau`, строк интерфейса — `en/Ui.luau`.

`Portrait.window(parent, recipe, x, y, w, h, opts?)` рисует бойца в рамке — берите для карточки боя.

## Что ещё есть

```lua
State.week, State.night        -- таблица недели; прилавок торговца
State.version                  -- растёт с каждым Me, неделей и сменой фазы: пора перерисовать своё
State.shake: boolean           -- выключатель «Тряска камеры»: в бою уважать обязательно
State.told("say", текст, значок?)   -- тост сверху (текст уже переведён)
Prompt.high: boolean           -- лист поднят клавиатурой к верху экрана: своё сверху спрячь
Gain.reward{ tokens, why? }    -- крупное число и токены в кошелёк (для писем reward зовёт Main)
Spots.set(ключ, { at, text, icon, press, reach, sub }?)  -- плашка у предмета мира, nil — убрать
Body.of(model), Body.put(body, at, k?), Body.drop(body)  -- двигать модель со склада целиком
Talk.about("win"|"lose"|"glitch"|"heat"|"bored"|"part"|"word"|"morning", слово?)  -- повод для реплики ИИ; скажет на базе
```

`Boost` рисует кнопки «Слово боссу» и «Встать снова», дождь из купленного слова (`State.yard.rain`) и табличку со словом босса (`boss.word`). Слои: голос ИИ 4, база 5, бой 6, запас 7, промпт 8, страницы 10, тосты 20.

## Экраны второго круга

- `Pick` — пять карточек (имя, фраза, «Выбрать»), по нажатию подробности. Слова — `client/Minds.luau`, их же берут настройки.
- `Pages/Friends` — «Бой с другом»: игроки сервера из `State.plots`, друзья сверху, одно нажатие шлёт `challenge(userId)`. Кнопка на базе — после первого боя.
- `Offer` — набор новичка по письму `offer {kind="starter", price}`; «Не сейчас» закрывает навсегда. Не успел ответить, начался бой — покажет ещё раз на базе.
- `Pages/Season` — тридцать ступеней по `Season.reward`. Вторая дорожка появится, когда у «Плюса» будет номер в `Ids`.
- `Pages/Endless` — вход, следующий соперник, доска `State.endless`. Условие раунда (`Stage.cond`) видно над полем промпта.
- `Pages/Train` — пока учится, видны три будущих урока (`me.next`), «Доучить» под ними; `arg = "skills"` — что ИИ умеет.
- `Pages/Week` — время субботнего кубка (`yard.cup`) по часам игрока.
- `Cup` + `Bracket` + `Pages/Tour` — турнир. `Cup` помнит все круги (сервер шлёт только нынешний), `Bracket` рисует сетку: слева и справа пары, финал посередине. Боец виден только там, где сервер прислал `pa`/`pb`, иначе значок ИИ. После своего боя страница открывается сама. Плашка записи со временем — в `Home`.

- `Next` + `Plans` — следующая покупка: цена и польза теми же формулами, что на сервере (`Next.gain` → токены в минуту, учёба), силуэты на пустых местах и один ценник. Первый компьютер встаёт сам, без коробки.
- `Round` + `Pages/Round` — общий раунд (`yard.party`). Участнику страница открывается сама на каждом шаге, зрителю — плашка «Кто смешнее?» на базе. На первом поколении раунд не показываем. Поле промпта (`kind = "theme"`) держит `Round.step`.
- `Call` — живой вызов: «Принять / Потом» на базе и поверх страниц, до срока письма; `kind = "live"` шлёт `challenge`.
- `State.named(ai)` — имя ИИ на языке игрока. `Config.spareNames = true` меняет имена везде на `Factions[ai].spare`.

Новую страницу впиши в `PAGES` в `tests/LookKit.luau`: `Wide.spec` откроет её на 3440×1440, 1024×768 и телефоне. Высота тела страницы не больше 390, ширина на широком экране — 1319: пределы для `math.clamp` считай через `math.max`.

Музыка: `Sound.music("calm" | "fight" | "hot" | nil)`. Ночью во Дворе «calm» сам становится ночной темой, «hot» — финальной. Темы по 75 с из пяти частей по 15, один темп: переход попадает в ту же долю. Собирает `models/music.py`, он печатает участки для `CUTS`.

## Снимки без Roblox

`tools/shots/all.sh <папка> [touch] [en] [view=1280x720] [ai=deep]` проигрывает сцены из `tools/shots/scenes.luau` настоящими клиентом и сервером и рисует png. Нужны `ROBLOX_TOOLS, THREE, FONTS, GLB` и `U` — рабочая папка с `icons.png` и `art.png` (их делают `tools/icons.mjs` и `tools/art.mjs`). Не успел за минуту — запусти `draw.mjs` ещё раз, дорисует остаток.
