--!strict
-- Действия из слов игрока: что оно меняет в бойце. Строка: начала русских форм | английские глаголы | сила | повадка | лицо | что делать со вторым словом | что видно.
-- «-» — ничего. Второе слово: with — оно при бойце («кидается льдом»), ride — он на нём сидит, drop — это жертва или обстоятельство, облика не меняет.
-- Как боец двигается и чем бьёт, решают повадка и сила; в описание для лепки идёт только видимое.
return [[
кида швыря мета броса подкидыв закидыв обкидыв | throw hurl toss fling lob | smash goof - with -
стреля стриля стрелиа пуля пальн выстрел палит | shoot fire blast launch snipe | beam guard - with -
плюе плюн плюё харка | spit | poison goof cheeky with -
дышит дышащ выдыха изрыга | breathe exhale | fire brute rage with -
лета лети летя парит парящ порха взлета | fly hover soar float glide levitate | wind flyer - with -
прыга прыгн скач подпрыг прыгуч | jump hop bounce leap | smash acrobat - drop -
бега бежи бежа бегу бегущ мчит несетс носитс удира | run sprint dash race rush | wind ninja - drop -
танцу пляш пляс тверк флекс дрыга | dance twerk breakdance | sound acrobat cheeky with -
поет поёт поющ поют пел спел напева | sing rap hum | sound goof cheeky with -
орет орёт орущ орал крич визж вопит вопящ ревет ревёт | scream yell shout roar shriek | sound brute rage drop -
рычи рыча | growl snarl | claws prowl beast drop -
воет воющ воя | howl | sound prowl beast drop -
играет играющ играл | play | sound goof cheeky with -
ест еду едящ кушает кушал жрет жрёт жрал жует жуёт лопает поедает хавает хомяч | eat munch chew devour gobble | food goof cheeky with -
пьет пьёт пьющ бухает хлебает | drink sip | food goof - with -
готовит жарит варит печет печёт стряпает | cook bake fry grill | food goof - with -
куса грыз | bite gnaw | claws prowl beast drop -
царапа | scratch claw | claws prowl beast drop -
бьет бьёт бьющ бил дерет дерёт дерутс дерущ дерется дерётся дралс избива лупит мочит вмаза | hit punch beat fight box smack slap brawl | smash boxer rage drop -
пина пинающ лягает топч топает топчет | kick stomp trample | smash boxer - drop -
круш лома ломающ разруша разбива уничтож давит раздавл сноси | smash crush destroy break wreck demolish crash | smash brute rage drop -
реж руб кромса рассека | cut slash slice chop | claws ninja grim with -
убива убит победи побежда побежд | kill defeat slay win | smash brute grim drop -
взрыва взорв подрыва бабах | explode detonate | fire brute rage with -
кипи злитс бесит | boil | fire brute rage drop with_puffs_of_steam
горит горящ пыла сжига поджига | burn ignite | fire brute rage drop covered_with_flames
замораж заморож морози | freeze chill | ice mage grim drop covered_with_frost
бьет-током шандар | shock electrocute zap | lightning brute - drop with_electric_sparks
отравля трави | poison | poison spooky sly drop -
воня пука пердит пёрд перд смерд | fart stink burp | poison goof cheeky with with_green_smelly_cloud
колду чару заклин волшебств ворож | cast conjure enchant | magic mage - with -
телепорт исчеза | teleport vanish disappear blink | shadow ninja sly drop -
превраща трансформ | transform morph | magic mage - with -
раздваива клонир размножа | clone multiply duplicate | clones ninja - drop -
призыва вызыва | summon | magic mage grim with -
управля повелева контролир | control command | magic mage grim with -
останавлива замедля | stop slow | magic mage grim drop -
лечит исцеля | heal cure | magic mage hero drop -
спит спящ храпи дремл дрых засыпа | sleep snore nap | sound goof coward drop -
плач рыда ныть ноет хнык | cry weep whine sob | ice coward coward drop -
смеетс смеётс хохоч ржет ржёт угора хихика | laugh giggle chuckle | sound goof cheeky drop -
боитс боялс боящ трусит пугаетс дрожи трясетс трясётс | fear tremble shake shiver | wind coward coward drop -
пуга страща | scare frighten haunt | shadow spooky spooky drop -
ненавид | hate | shadow boxer rage drop -
люби любящ обожа | love adore enjoy | - - - with -
обнима целу | hug cuddle kiss | stretch cute cute drop -
вору воров кра крад украл стащи тырит | steal rob | shadow prowl sly with -
пряч прята скрыва | hide sneak lurk | shadow coward sly drop -
крадетс крадётс ползае ползет ползёт ползущ подкрады | crawl creep stalk | shadow prowl sly drop -
лови поймал ловящ | catch grab | web prowl sly with -
плава плыв ныря | swim dive surf | ice acrobat - with -
катаетс катающ катит едет ехал ездит ездящ гоня мчитс рассека | ride skate skateboard | wind acrobat cheeky ride -
рули водит | drive steer | tech goof cheeky ride -
сидит сидящ сел восседа | sit | - royal - ride -
стоит стоящ | stand | - guard - drop -
лежит лежащ валяетс | lie lay | - goof - drop -
лаз карабка | climb | web acrobat - drop -
крути верти враща вращающ | spin twirl rotate roll | wind acrobat - with -
растягива тянетс | stretch | stretch rubber - drop -
растет растёт увеличива раздува | grow inflate | smash brute - with -
светитс свети сия сверка блест мерца | glow shine sparkle | beam royal - drop glowing
сочин пишет читает читающ | write read study | magic mage grim with -
рису | draw paint | magic goof cheeky with -
учит преподает преподаёт | teach | sound royal grim with -
программ кодит хакает взламыва | code hack program | tech machine sly with -
чинит строит ремонт мастери | build repair fix | tech machine - with -
копа рое роет | dig mine | smash brute - with -
моет убира чисти стирает подмета | clean wash sweep mop | wind goof - with -
защища охраня | protect guard defend | smash guard hero drop -
гипноти | hypnotize mesmerize | magic mage sly drop -
шутит прикалыва троллит | joke troll prank | sound goof cheeky drop -
качаетс качающ отжима тренир | train lift workout flex | smash brute hero with -
сосет сосёт всасыва погло | suck absorb swallow | shadow spooky - drop -
несет несёт держит носит тащит таскает | carry hold bring | - - - with -
вяжет шьет шьёт | knit sew | web cute - with -
правит | rule | magic royal hero drop -
]]
