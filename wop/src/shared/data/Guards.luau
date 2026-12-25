--!strict
-- Ответный удар тела, у которого среди приёмов нет защиты: id|по-русски|по-английски. У каждого свой.
local text = [[
какашк|прилипнуть к ноге|stick to the foot
собак|цапнуть в ответ|snap back
такс|нырнуть под лапу|duck under
лис|вильнуть хвостом и цапнуть|tail feint nip
лев|царский шлепок|royal swat
тигр|прижаться и рвануть|crouch and spring
бык|поймать на рога|catch on the horns
овц|мягкий отскок от шерсти|wool bounce
коз|упереться лбом|headstand off
лошад|задним копытом|back kick
зебр|зарябить и лягнуть|stripe dazzle kick
олен|сцепиться рогами|antler lock
хомяк|юркнуть за щёку|cheek dodge and bite
белк|орехом по лбу|nut to the forehead
ёж|свернуться в клубок|curl up spiky
носорог|толстая шкура|thick hide shove
бегемот|захлопнуть пасть|jaw slam shut
крокодил|вцепиться и крутить|death roll
жираф|шеей сверху|neck whip
верблюд|упрямый горб|stubborn hump
лам|обиженный пинок|offended kick
енот|шмыгнуть и стянуть|dart and snatch
лягуш|языком в ответ|tongue lash back
коал|вцепиться и висеть|cling and hang
скунс|поднять хвост|tail up warning
зверь|ощетиниться|bristle up
цербер|кусать по очереди|three bites in turn
виверн|крылом наотмашь|backhand wing
ящериц|оставить хвост|drop the tail
пингвин|скользнуть на пузе|belly slide counter
орёл|перехват когтями|talon catch
сов|бесшумный разворот|silent turn
попуга|передразнить удар|mimic the hit
голуб|взлететь в лицо|flap in the face
ворон|клюнуть в макушку|peck on the crown
фламинго|удар с одной ноги|one leg counter
страус|пинок на бегу|running back kick
павлин|раскрыть хвост|tail fan flash
летуч-мыш|запутать в крыльях|wing wrap
змея|обвить и сжать|coil and squeeze
черв|уйти под землю|burrow under
угор|выскользнуть и ужалить|slip and zap
сосиск|отпружинить|sausage spring
медуз|обжечь щупальцем|sting on touch
призрак|пропустить сквозь себя|phase through and boo
облак|проглотить удар туманом|swallow in fog
солнц|ослепить в упор|point blank glare
лун|повернуться тёмной стороной|dark side turn
планет|закрутить на орбиту|sling into orbit
метеорит|раскалиться докрасна|red hot shell
бомб|зашипеть фитилём|fuse hiss scare
мяч|отскок в нос|bounce to the nose
смайл|улыбнуться сквозь боль|smile through it
вирус|заразить обидчика|infect the attacker
рыб|хвостом по щеке|tail to the cheek
акул|развернуться пастью|turn jaws first
кит|волна от хвоста|fluke wave
дельфин|кувырок с брызгами|splash somersault
краб|клешнёй за палец|pinch the finger
муха|увернуться от мухобойки|swatter dodge
бабочк|глазки на крыльях|wing eye flash
скорпион|ткнуть жалом сверху|overhead sting
картошк|вкатиться под ноги|roll under the feet
пузыр|лопнуть в лицо|pop in the face
ниндз|бревно вместо меня|log swap
самура|отбить и рассечь|parry and cut
солдат|перекат из укрытия|cover roll
голем|каменный лоб|stone forehead
кенгуру|опереться на хвост и дать|tail stand kick
скелет|рассыпаться и собраться|fall apart and rebuild
муми|замотать руку врага|wrap the arm
демон|сделка на твоих условиях|bad deal
ковбо|накинуть лассо|lasso catch
викинг|принять на щит и рявкнуть|roar behind the shield
космонавт|оттолкнуться в невесомости|zero g push
пришелец|притягивающий луч|tractor grab
пожарн|сбить струёй|hose knockback
дедушк|тростью по коленке|cane to the knee
мам|тапок уже в руке|slipper at the ready
пап|раз и на плечо|over the shoulder
малыш|топнуть и зареветь|stomp and wail
человек|перехватить руку|arm catch
мальчик|подножка|leg sweep
боксёр|уклон и встречный|slip and cross
сумоист|вытолкнуть из круга|ring push out
качок|напрячь пресс|flex the abs
футболист|подкат|slide tackle
шахтёр|поставить блок|place a block
строител|каской вперёд|hard hat bump
рыбак|подсечь удочкой|hook and pull
снеговик|морковкой в глаз|carrot poke
эльф|лёгкий пируэт|light pirouette
гном|пролезть между ног|crawl between the legs
орк|рыкнуть и вмазать|grunt and wallop
минотавр|загнать в лабиринт|lost in the maze
русалк|хлестнуть хвостом|tail splash slap
бог|гнев небес|wrath from above
нуб|случайно отбил|accidental parry
курьер|прикрыться коробкой|box block
пугал|взмахнуть рукавами|sleeve flap
спанчбоб|впитать и отжать|soak and squeeze
шпион|дымовая завеса|smoke screen
танк|лобовая броня|front armor
гоночн|занос на ручнике|handbrake spin
грузовик|прицепом поперёк|trailer block
автобус|дверью по носу|door to the nose
поезд|стоп-кран|emergency brake
трактор|отвалить ковшом|bucket shove
экскаватор|поймать ковшом|scoop catch
такси|счётчик включён|meter is running
велосипед|педалью по голени|pedal to the shin
мотоцикл|встать на дыбы|wheelie block
корабл|бортом на волну|broadside swing
подлодк|уйти на глубину|crash dive
самолёт|мёртвая петля|loop the loop
вертолёт|сдуть винтом|rotor blast
нло|мигнуть и исчезнуть|blink out
дрон|облететь сзади|circle behind
кактус|обнять колючками|spiky hug
торнадо|затянуть в воронку|pull into the funnel
яблок|упасть на голову|fall on the head
апельсин|брызнуть в глаз|squirt in the eye
клубник|размазаться и прилипнуть|smear and stick
ананас|хохолком в нос|crown to the nose
тыкв|клацнуть вырезанным ртом|carved chomp
гриб|спружинить шляпкой|cap bounce
хот-дог|выскользнуть из булки|slip out of the bun
суши|шлёп водорослями|seaweed slap
морожен|заморозить мозг|brain freeze
огур|хрустнуть и отскочить|crunch and bounce
помидор|лопнуть соком|juice burst
лук|довести до слёз|make them cry
кукуруз|стрельнуть зерном|kernel pop
конфет|приклеиться к зубам|stick to the teeth
камен|просто не сдвинуться|refuse to budge
гор|встретить склоном|meet the slope
собор|удар колокола|bell toll
утюг|пшикнуть паром|steam burst
микроволновк|дзынь и дверцей|ding and door
пылесос|засосать кулак|suck in the fist
ламп|моргнуть в глаза|flicker in the eyes
носок|пропажа из стирки|lost in the wash
штан|запутать в штанине|trouser tangle
звезд|ослепить блеском|star glint
свеч|капнуть воском|wax drip
снежинк|растаять и вернуться|melt and return
огон|обжечь ладонь|burn the palm
вода|расступиться и накрыть|part and crash
меч|парировать|clean parry
молот|встретить бойком|hammer face block
]]
local by: { [string]: { string } } = {}
for id, ru, en in text:gmatch("([^|\n]+)|([^|\n]+)|([^\n]+)") do
	by[id :: string] = { ru :: string, en :: string }
end
return by
