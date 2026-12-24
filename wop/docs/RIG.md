# Бойцы: каркас, клипы, материалы

По этому файлу пишут бой, базу и альбом. Чертёж считает `shared/Rig`, позы — `client/Anim`, на экран ставит `client/Puppet`.

Единица = 1 стад при росте ×1. Перёд +Z, верх +Y, ступни на Y = 0. Сторона `R` — это +X (справа для зрителя, который смотрит бойцу в лицо), там оружие.

## Семейства

`biped` (люди, роботы, скелеты, обезьяны), `beast` (четыре лапы), `bird`, `dragon` (дракон и динозавр, две ноги), `serpent` (змея, червь, улитка), `blob` (слизь, призрак, рыба, осьминог, паук, краб), `machine`, `thing` (предмет с руками, ногами и лицом). Семейство = `f.plan`.

## Что даёт ядро

`Rig.build(f)` читает: `plan, id` (id существительного из `Nouns`, по нему выбираются тело и голова; нет — берётся запасной вид семейства), `colors` (3 цвета), `skin?, scale, wide, neck, fly, nowings, body, eyes, kit` (список вещей), `mat?` (слово-материал или ключ `Materials`), `mood?` (лицо по умолчанию), а также вид сбоев `headless, derp, flip, limp, headScale`.

## Rig

```lua
Rig.build(f): Rig
-- Rig = { f, family, nodes, index, pieces, mounts, height, width, mouths }
-- Node = { name, p, at: CFrame, k }          p — номер родителя, 0 у корня
-- Piece = { node, part, cf, size, color, mat, refl, trans, tag }   part — имя в Kit; cf и size уже для роста ×1
-- mounts[имя] = { node, cf, k }
Rig.rest(rig): { CFrame }                    -- места узлов без движения
Rig.pose(rig, pose, out?): { CFrame }        -- места узлов в позе; ноги из двух костей сами достают до `step*`
```

Узлы, общие имена (у кого есть):

| Узел | Что |
| --- | --- |
| `root` | земля под бойцом: рывок, прыжок, падение целиком |
| `hip` | таз или весь корпус зверя, машины, предмета |
| `torso` | грудь |
| `neck`, `head`, `jaw` | шея, голова, челюсть |
| `eyeL/R/M`, `lidL/R/M`, `browL/R`, `mouth` | лицо |
| `armL/R`, `foreL/R`, `handL/R` | плечо, локоть, кулак |
| `legL/R`, `shinL/R`, `footL/R` | бедро, колено, стопа (две ноги) |
| `legFL/FR/BL/BR`, `shin…`, `foot…` | лапы зверя: F передние, B задние |
| `legL1…L4`, `legR1…R4`, `shin…` | паук, краб, жук: от передних к задним |
| `wingL/R`, `tipL/R` | крыло из двух частей |
| `earL/R` | уши |
| `tail1…tail6` | хвост; у змеи — тело по земле |
| `torso`, `chest`, `neck` | поднятая часть змеи снизу вверх |
| `ten1…8`, `tenb…`, `tenc…` | щупальца: корень, середина, конец |
| `finL/R`, `trunk1…4`, `sting1…5`, `claw` | плавники, хобот, хвост скорпиона, подвижный палец клешни |
| `wheel`, `rotor`, `rotor2`, `turret`, `boom1…3` | колёса и винты (узлов много, имя одно: поза крутит все), башня, стрела экскаватора |

Точки крепления (`rig.mounts`, мерки в `MODELS.md`): `top, face, earL, earR, hand` (правая), `hand2` (левая), `back, chest, body, neck, waist, tail`, у двуногих и предметов ещё `shoulderR/L, footR/L`. Есть у всех семейств; у кого нет рук, при вещи в руке вырастают руки-провода.

## Puppet (клиент)

```lua
local P = Puppet.new(f, unit, parent)        -- unit: во сколько раз крупнее чертежа
Puppet.play(P, "slam", { speed = 1, fade = 0.12, hold = false })  -- возвращает секунды до удара и длину
Puppet.step(P, at, dt)                       -- at: ступни и поворот; ставит детали в очередь
Puppet.flush()                               -- один раз за кадр после всех step: один BulkMoveTo на всех
Puppet.look(P, точка?)                       -- голова и глаза на врага, nil — прямо
Puppet.mood(P, "angry")                      -- calm angry sly happy hurt scared sleepy dizzy dead shout
Puppet.move(P, скорость)                     -- 0 стоит, до 1 шагает, выше 1 бежит: сам смешивает idle, walk, run
Puppet.at(P, "hand"): CFrame                 -- где сейчас точка крепления или узел
Puppet.flash(P, Color3?)  Puppet.shake(P, сила)  Puppet.squash(P, сила)  Puppet.scale(P, k)
Puppet.shatter(P): { BasePart }              -- рассыпать: детали отданы Fx
Puppet.destroy(P)
```

После клипа без `hold` боец сам возвращается к `idle`/шагу. Новый `play` смешивается с тем, что играет.

## Anim (чистые функции)

```lua
Anim.sample(family, clip, t, out?): Pose     -- Pose = { [узел] = { rx, ry, rz, x, y, z } }, градусы и единицы
Anim.info(family, clip): { len, hit, loop, hold }   -- hit: секунда удара (для звука, вспышки, урона)
Anim.has(family, clip): boolean              -- свой клип или замена
Anim.list(family): { string }
Anim.mix(a, b, k, out?): Pose
Anim.strike(kind): string                    -- melee shot beam slam swarm shield heal → клип
```

Любое имя годится любому семейству: нет своего — играет ближайшее из основных.

| Группа | Клипы |
| --- | --- |
| стоит и ходит | `idle walk run` |
| замах (держится до приказа) | `tell_hit tell_guard tell_dodge` |
| удары | `jab slash slam kick bite charge shoot beam cast throw summon` |
| ответы | `guard dodge` |
| получил | `hurt hurt_big knockdown getup stun dizzy` |
| сбои | `glitch jailbreak hug sleep dance` |
| начало и конец | `born taunt win1 win2 win3 lose ko` |

`tell_*`, `guard`, `stun`, `sleep`, `ko`, `lose` держат последний кадр (или качаются) сами.

## Materials

```lua
Materials.get(слово): Look?   -- { key, mat: имя Enum.Material, refl, trans, color: string?, el: string? }
Materials.keys: { string }    -- железо → iron, шоколадный → chocolate
```

Слово ищется по началу, на русском и английском. `color` — родной цвет материала: берём, если у игрока нет слова-цвета.

Цвет: материал с родным цветом красит бойца, только если `colors[1]` остался словарным. Назвал игрок цвет — берём его, а от материала только фактуру.

Огонь, неон, электричество и космос (`Neon`) не заливают тело: у него свои цвета с лёгким оттенком, светятся третий цвет и глаза, а если третьего цвета на теле нет — кулаки, ступни, колёса, хвост. Всё это в `rig/Paint`.

`rig.mood` — лицо покоя. У каждого слова свой нрав (`REST` в `data/Looks`): `sly smug proud brave joy kind stern glum bored goofy angry`. Настроение из слова игрока сильнее; злость приходит вместе с замахом.

## Откуда берётся вид

`data/Looks` ищет вид по `f.id`: `LooksPeople` (двуногие), `LooksBeasts` (звери, птицы, драконы), `LooksThings` (змеи, шары, рыбы, насекомые, машины). Предмет-тело находит свою модель сам: в `things.py` над ней стоит `@t('id')`, `publish_kit.py` пишет в набор `noun`. Нет модели — коробка с лицом `th_box`. Нет всего набора — та же фигура из простых форм.

Строка вида: `body` — пропорции, `head` — голова, `eyes`, `eyec` — глаза и их цвет, `c` — краска частей, `ears`, `tail`, `onhead`, `onback`, `onbody` — что добавить, `has` — вещи из `kit`, которые уже слеплены и второй раз не вешаются. Краски: `a b c` — цвета слова, `s` кожа, `w` как слеплено, `k` тёмный из второго цвета, `y r g t o p` — жёлтый, красный, зелёный, голубой, оранжевый, розовый.

## Как лепить и смотреть

Из `wop/models` (`$P` — питон с Blender):

- `$P bodies.py имя 'маска*'` — лепит детали из `faces, people, heads, animals, wings, soft, cars` в `kit/`. Глина — `clay.py`.
- `python3 publish_kit.py write` — пересобрать `Kit.luau` без сети; без `write` — загрузить новое и изменённое в Roblox.
- `lune run tools/figure.luau выход.json 'id+вещь|клип|сек|настроение|материал|сбой' …` считает настоящую позу игры, `$P figure.py выход.json кадр.png столбцов поворот шаг ширина` её рисует.
- `python3 tools/kit_model.py --check` — `Kit.luau` → `assets/Kit.rbxmx`, папка `Kit` для `ReplicatedStorage`.
- `tools/tests.sh Rig.spec`, `tools/tests.sh Anim.spec`.
