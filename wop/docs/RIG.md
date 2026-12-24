# Бойцы: каркас, клипы, материалы

По этому файлу пишут бой, базу и альбом. Чертёж считает `shared/Rig`, позы — `client/Anim`, на экран ставит `client/Puppet`.

Единица = 1 стад при росте ×1. Перёд +Z, верх +Y, ступни на Y = 0. Сторона `R` — это +X (справа для зрителя, который смотрит бойцу в лицо), там оружие.

## Семейства

`biped` (люди, роботы, скелеты, обезьяны), `beast` (четыре лапы), `bird`, `dragon` (дракон и динозавр, две ноги), `serpent` (змея, червь, улитка), `blob` (слизь, призрак, рыба, осьминог, паук, краб), `machine`, `thing` (предмет с руками, ногами и лицом). Семейство = `f.plan`.

## Что даёт ядро

`Rig.build(f)` читает: `plan, id` (id существительного из `Nouns`, по нему выбираются тело и голова; нет — берётся запасной вид семейства), `colors` (3 цвета), `skin?, scale, wide, neck, fly, nowings, body, eyes, kit` (список вещей), `mat?` (слово-материал или ключ `Materials`), а также вид сбоев `headless, derp, flip, limp, headScale`.

## Rig

```lua
Rig.build(f): Rig
-- Rig = { f, family, nodes, index, pieces, mounts, height, width, mouths }
-- Node = { name, p, at: CFrame, k }          p — номер родителя, 0 у корня
-- Piece = { node, part, cf, size, color, mat, refl, trans, tag }   part — имя в Kit; cf и size уже для роста ×1
-- mounts[имя] = { node, cf, k }
Rig.rest(rig): ({ CFrame }, { number })      -- места узлов без движения и их масштаб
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
| `leg1…6`, `shin1…6` | паук, краб, жук: нечётные слева, чётные справа |
| `wingL/R`, `tipL/R` | крыло из двух частей |
| `earL/R` | уши |
| `tail1…tail4` | хвост |
| `seg1…seg7` | тело змеи от хвоста к шее |
| `tent1…6` | щупальца |
| `wheel1…6`, `rotor`, `turret` | колёса, винт, башня |

Точки крепления (`rig.mounts`, мерки в `MODELS.md`): `top, face, earL, earR, hand` (правая), `hand2` (левая), `back, chest, waist, tail`. Есть у всех семейств; у кого нет рук, при вещи в руке вырастают руки-провода.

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
