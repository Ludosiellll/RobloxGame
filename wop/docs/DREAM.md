# Боец по словам игрока: договор между частями

Решение Дениса: боец должен быть таким, как написал игрок, узнаваемым, без отказов, у каждого свои лицо, движения и приёмы; оружия в руках нет, дерутся телом и смешными приёмами. Любая беда — на ринг выходит запасной боец из набора (`Kit`), игрок ошибки не видит.

## Путь

1. Игрок сдал промпт → `core/Passport.make(text, level)` (чистая функция, одинакова на сервере и клиенте) → паспорт.
2. Сервер (`server/Dream`) заказывает тело `GenerationService:GenerateModelAsync` по `form` и частям вида, называет части по-нашему, кладёт в `ReplicatedStorage.Dreams[key]`.
3. Экран собирает куклу (`rig/Doll`), двигает по повадке `way`, лицо `face`, приёмы `power`. Моделей нет — запасное тело с теми же `way`, `face`, `power`.

Лепится каждый промпт, не только незнакомые слова: словарное тело — запасное.

## Паспорт (`shared/core/Passport.luau`)

```lua
export type Passport = {
	key: string,      -- "d" .. хеш form; слов игрока в нём нет
	kind: string,     -- person | beast | winged | car | thing
	form: string,     -- что лепить, по-английски, до 400 знаков, без чужих имён. Клиенту не посылать
	way: string, face: string, power: string,
	size: string,     -- small | normal | big | huge
	hero: string?,    -- ключ из data/Heroes, если названо известное имя
	sure: boolean,    -- false: слова не поняты, сервер может уточнить через TextGenerator
}
Passport.make(text, level): Passport      -- level — поколение ИИ игрока, 1…10
Passport.look(p): { dream, way, face, power, size }   -- что видно всем; в рецепте r приём лежит в r.trick
```

В рецепте `r`: `dream` (ключ), `way`, `face`, `size`, `trick` (это `power` паспорта: поле `r.power` занято силой бойца, число). В атрибутах модели приём называется `power`. На силу, здоровье и итог боя не влияют.

Прокачка не выбрасывает слова игрока. Она добавляет: треугольников 2500 → 6000, проработку («detailed armor plates…»), отделку, с 5-го поколения сияние.

## Списки (только эти значения)

| | |
| --- | --- |
| `kind` → части | `person`: head, body, armL, foreL, armR, foreR, legL, legR. `beast`: head, body, legFL, legFR, legBL, legBR, tail. `winged`: head, body, wingL, wingR, legL, legR, tail. `car`: body, wheelFL, wheelFR, wheelBL, wheelBR. `thing`: body |
| `way` | `brute` громила: топает, раскачивается, бьёт двумя. `acrobat` приседает, прыгает, сальто. `ninja` бежит, руки назад, исчезает и бьёт. `boxer` боевая стойка, серии, взлёт. `rubber` растягивается, раскачивает руку. `machine` чёткий, парит на реактивной струе. `guard` стоит глыбой, один точный удар. `royal` важный, жест вместо удара. `spooky` шаркает, дёргается, голова набок. `mage` парит, руки ткут воздух. `cute` подпрыгивает, катится, надувается. `goof` спотыкается, бьёт случайно. `coward` пятится, бьёт с закрытыми глазами. `prowl` крадётся на четырёх, бросок. `flyer` висит на крыльях, пикирует |
| `face` | `hero, sly, coward, cowl, mask, visor, rage, cheeky, beast, cute, grim, spooky`; `own` — лицо уже на модели, наше не ставить |
| `power` | `web, stretch, lightning, fire, ice, smash, shadow, beam, magic, claws, sound, poison, food, wind, tech, clones` |

## Модель в `ReplicatedStorage.Dreams[key]`

`Model`, внутри `MeshPart` с именами из таблицы, `PrimaryPart` = `body`. Закреплены, без столкновений и лучей. Поворотов нет: +Y вверх, лицо смотрит в **-Z**, левая рука героя (`armL`) — на **-X**. Размер любой, части стоят на своих местах относительно друг друга. Атрибуты модели: `kind, way, face, power, size, level`. Какой-то части может не быть: кукла обязана собраться и без неё (нет `body` или больше двух частей — это сбой, запасное тело).

Генератор берёт не больше 8 частей; ответ 20–35 с, повтор той же фразы 2–5 с; `EditableMesh` в игре закрыт, сетку не править.

## Рождение

Письма `("dream", …)` — описаны в `docs/SERVER.md`, «Лепка бойцов». Срок ожидания на ринге — до 30 с, и это не пауза, а показ: боец сидит в картонной коробке, туда летят слова игрока, коробка прыгает, из неё лезут кулаки, ноги и глаза, игрок стучит по экрану и копит первый заряд; коробку рвёт, детали собираются в воздухе, поза по `way`, имя крупно. Готова раньше — показ сворачивается за 3 с. Обе стороны лепятся одновременно.

## Жалоба

`Do("report", r.dream)` → в ответ `Tell("hide", ключ)`: экран сразу меняет этого бойца на запасное тело и дальше модель этого ключа не показывает.

## Образцы

`$S/gen/d*/` (`S` — рабочая папка сессии): части настоящих моделей с сервера, `r.json` — их места. Читает `tools/gen/dec.py`. Проба в Blender — `models/set/whole.py`, лица — `models/set/faces.py`.

## Кто что делает

| Часть | Файлы |
| --- | --- |
| Кукла и лица | `rig/Doll`, `rig/Fit`, `rig/Build`, `shared/Rig`, `models/set/*`, `data/Kit`, `client/Puppet`, `client/Face` |
| Движения, приёмы, показ | `client/Anim`, `client/clips/*`, `client/Fight/*`, `client/Fx`, `client/Arena` |
| Слова | `core/Passport`, `core/Sculpt`, `core/Lang`, `core/Lexicon`, `core/Words`, `data/Heroes*`, `data/Lang*`, `tools/lang` |
| Сервер | `server/*`, `shared/Net`, `shared/Types` |
| Интерфейс | `client/Ui, Hud, Home, Prompt, Write, Pages/*, FightUi, Icons`, `client/Fight/{Bars,Panels,Orders,Ending,Caption,Shout,Frame}` |
