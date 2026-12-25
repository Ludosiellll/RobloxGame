--!strict
-- Слова, которые меняют бойца: цвет, размер, число, материал, характер, приём, место рождения, вещь и прочее. Слова — начала через пробел, «a-b» — два слова подряд.
-- Силы слово не добавляет: вещь, материал и приём усиливают один приказ ценой здоровья (Numbers.plus), остальное меняет вид, замах и метки.
export type Trait = {
	id: string, slot: string, stems: { string }, tags: string, -- slot: color size count mat char move place item misc
	color: string?, color2: string?, scale: number?, wide: number?, fly: boolean?, element: string?, kit: { string }, order: string?, move: any?,
	mat: string?, stuff: string?, mood: string?, lean: { hit: number, guard: number, dodge: number }?, place: string?, count: number?, verb: boolean?, heads: number?, eyes: number?, clear: number?, -- clear: насколько тело прозрачно, 0…1
}
local all: { Trait } = {}
local function row(slot: string, id: string, words: string, tags: string, more: any?): Trait
	local x: any = more or {}
	x.slot, x.id, x.stems, x.tags = slot, id, words:split(" "), tags
	x.kit = x.kit or {}
	table.insert(all, x)
	return x
end

-- Цвета
for _, c in {
	{ "red", "красн алый алая алое бордов багров red crimson scarlet maroon reddish", "#d9342b" },
	{ "blue", "синий синяя синее синие синего синих blue navy bluish indigo", "#2f62d1" },
	{ "cyan", "голубой голубая голубое голубого голубые бирюзов лазурн cyan turquoise teal", "#5fc0ee" },
	{ "green", "зелен салатов изумрудн green lime greenish olive", "#4fae3f" },
	{ "yellow", "желт лимонн yellow", "#ffcf33" },
	{ "orange", "оранжев рыж orange ginger", "#ff8a24" },
	{ "pink", "розов малинов pink magenta", "#ff8fc0" },
	{ "purple", "фиолетов сиренев лилов пурпурн purple violet lavender", "#8a4fd1" },
	{ "black", "черн black", "#2b2b33" },
	{ "white", "белый белая белое белые белого белых белоснежн white", "#f7f4ee" },
	{ "gray", "серый серая серое серые серого gray grey", "#8d9296" },
	{ "brown", "коричнев бурый бурая brown tan beige бежев", "#8a5a34" },
} do
	row("color", c[1], c[2], "", { color = c[3] })
end
row("color", "rainbow", "радужн разноцветн цветн пестр rainbow colorful colourful multicolored multicolor tiedye rgb", "shiny", { color = "#ff5b7f", color2 = "#62e0ff", element = "light" })
row("color", "invisible", "невидим незаметн невидимк invisible invisable invisibl unseen", "ghost", { clear = 0.75 })
row("color", "transparent", "прозрачн полупрозрачн transparent translucent see-through", "ghost", { clear = 0.5 })
row("color", "neon", "неонов светящ сияющ neon glowing glow shiny shining sparkly sparkling sparkle glitter glittery блестящ сверкающ блестк", "shiny", { mat = "neon", stuff = "electric" })

-- Размер и число
row("size", "giant", "гигантск огромн больш громадн громад здоровенн здоров мега супер гига великанск исполинск giant gigantic huge big bigger biggest large mega giga massive enormous humongous ginormous colossal supersized super ultra jumbo titanic", "giant", { scale = 1.4 })
row("size", "tiny", "маленьк мини крошечн крохотн мелк карликов микро малюсеньк карманн tiny small little mini micro miniature teeny itty bitty smol smaller pocket short lil nano", "small", { scale = 0.72 })
row("size", "fat", "толст жирн пухл пузат откормлен fat chubby chonky chonk thick obese plump overweight round chungus", "heavy", { wide = 1.28 })
row("size", "thin", "худой худая тощ тонк стройн thin skinny slim", "", { wide = 0.8 })
row("size", "long", "длинн высок long longest tall taller", "tall", { scale = 1.12, wide = 0.85 })
row("count", "two", "два две двумя двух двое двух двойн 2 two double twin twins dual pair both", "many", { count = 2 })
row("count", "three", "три трое трех тремя тройн 3 three triple", "many", { count = 3 })
row("count", "many", "много стая рой толпа толп орда арми куча десять сто тысяч миллион миллиард легион 4 5 6 7 8 9 10 20 50 69 99 100 200 500 1000 9000 10000 many lots bunch army horde swarm pack legion crowd gang squad team hundred hundreds thousand thousands million millions billion infinite infinity bazillion several multiple four five six seven eight nine ten bunch flock group", "many", { count = 5 })

-- Несколько голов у одного бойца: рисует rig/Heads
for n, words in { [2] = "двуглав двухголов двухглав две-голов двумя-голов 2-голов two-heads two-head 2-heads two-headed 2-headed double-headed", [3] = "трехглав трехголов три-голов тремя-голов 3-голов three-heads three-head 3-heads three-headed 3-headed triple-headed", [4] = "четырехглав четырехголов четыр-голов 4-голов four-heads four-headed 4-heads 4-headed", [5] = "пятиглав пятиголов пять-голов 5-голов многоголов многоглав много-голов five-heads five-headed 5-heads 5-headed many-heads many-headed multi-headed" } do
	row("misc", "heads" .. n, words, "", { heads = n })
end

row("misc", "циклоп", "циклоп одноглаз одним-глаз cyclops one-eyed one-eye single-eyed", "", { eyes = 1 })
row("misc", "трёхглаз", "трехглаз трехглазый трехглазая трехглазое three-eyed three-eyes", "", { eyes = 3 })

-- Характер: веса замаха hit, guard, dodge и лицо
local function char(id: string, words: string, h: number, g: number, d: number, mood: string, tags: string?, more: any?)
	local x: any = more or {}
	x.lean, x.mood = { hit = h, guard = g, dodge = d }, mood
	row("char", id, words, tags or "", x)
end
char("angry", "злой злых злыми злым злая злое злые злого злоб злющ сердит разъярен яростн гневн angry furious rage raging enraged grumpy cranky triggered salty pissed", 6, 2, 2, "angry", "angry")
char("evil", "зловещ коварн жесток убийц кровожадн смертельн evil wicked cruel vicious villain villainous killer deadly lethal murder murderous sinister ruthless demonic brutal savage", 5, 2, 3, "angry", "scary")
char("coward", "трусл трус испуган пуглив боязлив робк cowardly coward scared afraid frightened shy timid nervous anxious", 2, 6, 2, "scared")
char("sly", "хитр лукав подл ловк скользк sly sneaky tricky cunning stealthy stealth clever devious slick smooth", 2, 2, 6, "sly", "sly")
char("lazy", "ленив сонн спящ сон уставш усталь lazy sleepy sleeping asleep tired bored exhausted slow slowest медленн", 3, 5, 2, "sleepy", "lazy")
char("calm", "спокойн мудр calm wise peaceful chill chilling zen patient relaxed", 2, 5, 3, "calm")
char("brave", "храбр смел отважн геройск brave heroic fearless courageous bold", 5, 4, 1, "angry", "hero")
char("crazy", "сумасшедш безумн бешен бешенств чокнут псих ненормальн долбанут crazy insane mad psycho wild mental unhinged bonkers nuts", 4, 1, 5, "mad")
char("happy", "весел счастлив радостн смеющ улыбчив happy joyful cheerful smiling laughing funny смешн забавн", 4, 3, 3, "happy")
char("sad", "грустн печальн плачущ депрессивн несчастн обижен sad crying depressed lonely unhappy emo miserable heartbroken", 2, 5, 3, "hurt")
char("kind", "добр мил милый милая ласков вежлив любящ нежн kind cute cutest nice adorable sweet friendly gentle lovely wholesome polite kawaii beautiful pretty красив прекрасн няшн gorgeous handsome", 3, 5, 2, "kind", "cute")
char("proud", "горд важн надменн королевск proud royal noble arrogant fancy majestic mighty classy", 5, 3, 2, "proud", "royal")
char("hungry", "голодн прожорлив hungry starving greedy жадн", 6, 1, 3, "angry", "predator")
char("smart", "умн гениальн хитроумн smart genius brainy intelligent nerdy nerd geeky", 3, 4, 3, "calm", "wise", { kit = { "glasses" } })
char("cool", "крут кул стильн четк модн cool epic awesome swag drip stylish based badass sigma rad legendary легендарн эпичн rizz rizzler aura alpha chad gigachad goated dope lit", 4, 3, 3, "sly", "", { kit = { "shades" } })
char("fast", "быстр шустр турбо скоростн реактивн стремительн молниеносн fast faster fastest quick turbo speedy speed rapid swift nitro hyper lightspeed supersonic running бегущ", 2, 2, 6, "sly", "runner")
char("strong", "сильн мощн могуч накачан сильнейш непобедим strong stronger strongest powerful power buff buffed muscular muscle muscles ripped jacked swole overpowered op unstoppable invincible unbeatable tough hard beefy", 6, 3, 1, "angry", "strong")
char("shy", "стеснительн скромн тих молчалив quiet silent secret mysterious таинствен загадочн", 2, 5, 3, "scared")
char("mean", "вредн наглый наглая дерзк токсик mean rude annoying bossy sassy naughty bully", 5, 2, 3, "sly")
char("scary", "страшн жутк ужасн кошмарн криповы кринжов scary creepy spooky terrifying horrifying horror nightmare haunted possessed disturbing freaky ugly weird strange странн", 5, 3, 2, "shout", "scary")
char("serious", "серьезн строг суров serious strict stern grim gritty", 4, 5, 1, "angry", "serious")
char("loud", "громк шумн орущ кричащ loud noisy screaming yelling shouting", 5, 3, 2, "shout", "loud")
char("dizzy", "кружащ одурманен dizzy confused clumsy wobbly broken glitchy glitched glitch bugged buggy глючн сломан багн лагающ laggy", 3, 2, 5, "dizzy")
char("inlove", "влюблен романтичн loving romantic in-love crush", 3, 4, 3, "happy", "love")
char("old", "древн стар старинн ancient old oldest elder elderly prehistoric vintage retro classic rusty", 3, 5, 2, "calm", "old", { kit = { "beard" } })
char("young", "молод юн молодой young new newborn teen teenage teenager подростков", 4, 2, 4, "happy", "kid")
char("lucky", "удачлив везуч lucky", 3, 3, 4, "happy", "lucky")
char("dumb", "глуп туп тупеньк дурацк тупой dumb stupid idiot brainrot brainrotted", 5, 1, 4, "goofy")
char("goofy", "дурашлив придурковат goofy derpy silly", 4, 2, 4, "goofy", "funny")
char("normal", "обычн простой простая нормальн random regular normal ordinary basic average simple plain real realistic fake настоящ common", 1, 1, 1, "calm")
char("best", "лучш самый-лучший великий великая великое топов идеальн best better greatest great good perfect amazing incredible ultimate final main original top elite pro godly mythical mythic rare", 4, 4, 2, "calm")
char("bad", "плох ужасный worst bad horrible terrible useless weak слаб", 2, 4, 4, "hurt")

-- Материалы: какой приказ усиливают и из чего сделан боец для причин
local function mat(id: string, words: string, order: string, stuff: string, tags: string, color: string?, el: string?)
	row("mat", id, words, tags, { mat = id, order = order, stuff = stuff, color = color, element = el })
end
mat("iron", "желез железк металл iron metal metallic", "guard", "metal", "metal", nil, "metal")
mat("steel", "стальн сталь steel stainless chrome chromed титанов titanium хромирован нержаве netherite незеритов tungsten вольфрам", "guard", "metal", "metal", nil, "metal")
mat("gold", "золот golden gold позолочен", "guard", "gold", "rich shiny", "#ffc52e")
mat("silver", "серебр silver platinum платинов", "hit", "metal", "shiny", "#cfd8de")
mat("bronze", "бронзов bronze", "hit", "metal", "old", "#b0763a")
mat("copper", "медный медная медное медн copper", "hit", "metal", "metal", "#c77b4a")
mat("diamond", "алмазн бриллиантов diamond", "hit", "crystal", "rich shiny crystal", "#8fe9f2")
mat("crystal", "хрустальн кристальн crystal crystalline amethyst рубинов ruby sapphire emerald gem аметист обсидиан обсидианов obsidian", "hit", "crystal", "shiny crystal", "#a98cf0")
mat("stone", "камен каменн stone rock rocky granite гранитн", "guard", "stone", "rock", "#8b8f93")
mat("wood", "деревян дерев wood wooden дубов бамбуков bamboo", "hit", "wood", "wood", "#a8743f")
mat("ice", "ледян лед ледов морозн замерзш заморож ice icy frozen frost frosty freezing", "dodge", "ice", "cold frozen", "#a5e8ff", "ice")
mat("glass", "стекл стеклян glass", "dodge", "glass", "fragile", "#cfeef5")
mat("paper", "бумаж бумаг paper origami оригами", "dodge", "paper", "paper", "#f7f4ee")
mat("cardboard", "картонн cardboard", "guard", "paper", "paper", "#c39a68")
mat("rubber", "резинов резин rubber bouncy bouncing latex", "guard", "rubber", "bouncy rubber", "#e58b3a")
mat("plastic", "пластиков пластмассов plastic", "guard", "plastic", "toy")
mat("cloth", "тканев ткан тряпичн cloth fabric cotton silk шелков джинсов ragdoll", "dodge", "cloth", "cloth soft")
mat("wool", "шерстян вязан wool woolen woolly knitted", "guard", "cloth", "soft cloth", "#f1e7d2")
mat("leather", "кожан кож leather", "guard", "cloth", "cloth", "#7a4a2c")
mat("plush", "плюшев мягк пушист плюш plush plushie fluffy fuzzy soft stuffed furry hairy волосат шерстист squishmallow squishy", "guard", "soft", "soft")
mat("lava", "лавов лава пол-лава пол-это-лава lava-floor floor-is-lava floor-lava магмов раскален lava magma molten", "hit", "lava", "hot", "#ff5a1f", "fire")
mat("slime", "слизист желейн slimy gooey goo sticky липк ooze", "guard", "slime", "slimy sticky", "#8bd450")
mat("jelly", "мармеладн желе jelly gummy gummi jello", "guard", "slime", "sweet", "#ff6f91")
mat("chocolate", "шоколадн шоколад chocolate choco", "guard", "food", "sweet", "#6b3f22")
mat("candy", "карамельн карамел конфет леденцов candy sugar sugary caramel сахарн сладк", "dodge", "food", "sweet", "#ff8fc0")
mat("cheese", "сырн сыр cheesy cheese", "guard", "food", "cheese", "#ffcf4a")
mat("bone", "костян кост bone bony boney", "hit", "bone", "bones", "#efe6d0")
mat("brick", "кирпичн кирпич brick", "guard", "stone", "rock", "#b5533c")
mat("concrete", "бетонн бетон concrete cement asphalt", "guard", "stone", "rock heavy", "#9a9a96")
mat("sand", "песочн песчан песк sand sandy", "dodge", "sand", "desert", "#dcc088")
mat("mud", "грязев грязн глин mud muddy dirt dirty filthy глинян", "guard", "sand", "dirty", "#6e4d33")
mat("snow", "снежн снегов снег snow snowy", "dodge", "ice", "cold frozen", "#f4fbff", "ice")
mat("foam", "пенн поролонов foam bubbly мыльн soapy", "dodge", "soft", "soft soap", "#f6fbff")
mat("bubblegum", "жвачн bubblegum bubble-gum gum", "dodge", "slime", "sticky sweet", "#ff8fc0")
mat("clay", "пластилинов clay playdough play-doh", "guard", "slime", "toy", "#cf7a4d")
mat("marble", "мраморн marble", "guard", "stone", "rock shiny", "#ece9e2")
mat("porcelain", "фарфоров porcelain ceramic керамическ", "dodge", "glass", "fragile", "#f7fbff")
mat("pixel", "пиксельн квадратн кубическ pixel pixelated blocky 8bit square boxy voxel", "hit", "plastic", "toy internet")
mat("hologram", "голографическ цифров hologram holographic digital virtual", "dodge", "electric", "tech")
mat("water", "кипяток кипятк водян жидк мокр water liquid wet watery aqua", "dodge", "water", "liquid", "#2f9bff", "water")
mat("fire", "огнен огн пламенн горящ горяч пылающ жарк fire fiery flaming flame burning blazing hot burnt pyro inferno", "hit", "lava", "hot flame", "#ff6a2b", "fire")
mat("cloud", "облачн воздушн cloudy cloud облак", "dodge", "soft", "soft air", "#f7fbff", "wind")
mat("leaf", "травян трав лист листь leaf лиственн растительн цветочн leafy grassy mossy grass floral", "guard", "wood", "plant", "#59b83c", "nature")
mat("electric", "электрическ электро наэлектризован electric electro electrical electrified shocking", "hit", "electric", "tech", "#ffd62e", "electric")
mat("meat", "мясн мяс meaty meat", "hit", "food", "meat", "#c4513f")

-- Места рождения
local function place(id: string, words: string, tags: string, kit: string, el: string?, color: string?)
	row("place", id, words, tags, { place = id, kit = kit:split(" "), element = el, color = color })
end
place("hell", "адск ад ада аду преисподн hell infernal underworld nether hellish", "hot scary", "horns", "fire")
place("heaven", "небесн рай рая раю божествен heaven heavenly celestial divine holy sacred свят blessed angelic", "holy", "halo", "light")
place("space", "космическ космос галактическ галактик звездн межгалактическ лунн марсианск space cosmic galactic galaxy interstellar outer-space mars lunar universe stellar nebula", "space", "jetpack")
place("ocean", "морск океан подводн глубоководн океанск ocean underwater deep-sea sea marine nautical atlantis", "sea", "fin", "water")
place("jungle", "джунгл лесн лес лесу диких jungle forest swamp болотн болот rainforest woods woodland", "forest", "leaves", "nature")
place("desert", "пустынн пустын египетск desert egyptian egypt sahara", "desert", "bandage")
place("north", "северн арктическ полярн зимн арктик north arctic polar winter antarctic siberian", "cold", "icicles", "ice")
place("city", "городск уличн подъездн районн city urban street downtown hood ghetto suburban", "city", "cap")
place("school", "школьн из-школы academy classroom schoolyard preschool", "school", "backpack")
place("kitchen", "кухонн кухн kitchen", "kitchen", "chefhat")
place("dump", "помоечн мусорн свалк dump junkyard sewer sewers канализац", "trash dirty", "cap")
place("future", "футуристическ будущ future futuristic", "tech", "visor", "electric")
place("past", "средневеков доисторическ medieval stone-age victorian", "old", "helmet")
place("dream", "сновиден dream dreamy dreamcore backrooms liminal", "magic sleep", "swirl")
place("game", "игров майнкрафт роблокс minecraft roblox fortnite game gaming videogame obby", "toy internet", "visor")
place("brazil", "бразильск brazil brazilian ohio огайо", "city", "shades")
place("japan", "японск japanese japan tokyo anime аниме аниме-стиль korean china chinese", "", "headband")
place("russia", "русск советск russian soviet russia", "cold", "cap")
place("abroad", "американск british america american usa uk english french france italian italy german mexican mexico spanish indian africa african australian texas new-york", "", "tophat")

-- Прочие признаки
local function misc(id: string, words: string, tags: string, more: any?)
	row("misc", id, words, tags, more)
end
misc("armored", "бронирован броня броне брони доспех латы armored armoured armor armour plated", "metal armed", { kit = { "helmet", "shield" }, order = "guard" })
misc("rich", "богат миллионер миллиардер rich wealthy billionaire millionaire expensive дорог", "rich", { kit = { "money", "crown" } })
misc("cyber", "кибер механическ роботизирован киберпанк cyber cybernetic mechanical robotic bionic clockwork cyberpunk mecha techno steampunk стимпанк", "tech robot metal", { kit = { "antenna", "core" }, element = "electric" })
misc("magic", "волшебн магическ чародейск сказочн magic magical enchanted mystical mystic arcane spell wizardly fantasy", "magic", { kit = { "staff" }, element = "light" })
misc("spiky", "колюч шипаст острый острая остр spiky spiked thorny sharp pointy prickly", "sharp", { kit = { "quills" } })
misc("flying", "летающ летуч крылат парящ flying winged floating hovering levitating", "flying", { fly = true })
misc("rocket", "реактивный ракетн rocket-powered jet-powered", "tech", { fly = true, element = "fire", kit = { "jetpack" } })
misc("bald", "лысый лысая лыс bald hairless", "", {})
misc("immortal", "бессмертн вечн immortal eternal undying unkillable deathless", "undead", {})
misc("explosive", "взорвался взорвалась взрывн взрывчат атомн ядерн explosive exploding explosion boom nuclear nuke atomic radioactive радиоактивн", "explosive", { kit = { "fuse" }, element = "fire" })
misc("stinky", "вонюч smelly stinky stinking rotten гнил тухл протухш expired moldy плесне", "smelly", { element = "poison" })
misc("undead", "мертв дохл zombified undead dead", "undead", {})
misc("ghostly", "призрачн ghostly phantom spectral", "ghost", { element = "dark" })
misc("dark", "темн тенев тень мрачн dark darkness shadow shadowy gloomy void пустот corrupted corrupt cursed проклят", "dark", { element = "dark", kit = { "shadow" } })
misc("light", "светл солнечн light bright radiant solar sunny", "", { element = "light" })
misc("poison", "ядовит ядом яду токсичн отравлен poison poisonous toxic venomous venom acid waste acidic кислотн infected заражен", "", { element = "poison", kit = { "ooze" } })
misc("storm", "ветрян ураганн штормов грозов windy stormy storm thunder thunderous lightning молни", "loud", { element = "electric", kit = { "sparks" } })
misc("wind", "ветрен ветряной wind breeze airy", "air", { element = "wind", kit = { "swirl" } })
misc("naked", "человекоподобн голый голая humanoid", "human", {})
misc("military", "боев военн армейск battle war combat military tactical camo", "armed warrior", { kit = { "helmet" } })
misc("christmas", "новогодн рождественск праздничн christmas xmas holiday festive birthday party", "party", { kit = { "partyhat" } })
misc("halloween", "хэллоуинск halloween", "halloween scary", { kit = { "witchhat" } })
misc("mutant", "мутант мутировавш mutant mutated hybrid гибрид fusion fused", "monster", { eyes3 = true })
misc("handmade", "самодельн handmade homemade diy", "tool", {})
misc("female", "женск female girly", "", { kit = { "longhair" } })
misc("male", "мужск male", "", { kit = { "mustache" } })
misc("tasty", "вкусн tasty delicious yummy juicy crunchy crispy хрустящ сочн fresh свеж baked fried жарен cooked grilled raw", "tasty", {})
misc("spicy", "остренький перчен spicy", "hot", { element = "fire" })
misc("cooled", "холодн прохладн cold", "cold", { element = "ice" })
misc("sport", "спортивн sporty athletic sports olympic", "sport", { kit = { "headband" } })
misc("boss", "босс боссов boss giga-boss final-boss miniboss", "giant royal", { scale = 1.3, kit = { "crown" } })
misc("spinning", "вращающ крутящ spinning rolling rotating spin", "", {})
misc("electricity", "ток током заряжен charged powered supercharged energy энергетическ", "tech", { element = "electric", kit = { "core" } })
misc("nature", "природн natural nature vegan organic", "plant", { element = "nature", kit = { "sprouts" } })

-- Вещи: kit — деталь из data/Kits, order — какому приказу помогает, приём меняет этот приказ
local NO_KIT = { shuriken = true, tail = true, belt = true, limbs = true } :: { [string]: boolean }
local function item(kit: string, words: string, order: string?, tags: string?, name: string?, en: string?, kind: string?, el: string?)
	local x: any = { kit = if NO_KIT[kit] then {} else { kit }, order = order }
	if name then
		x.move = { name = name, en = en, kind = kind, element = el }
	end
	if kit:sub(-5) == "wings" then
		x.fly = true
	elseif kit == "WINGS" then
		x.kit, x.fly = {}, true
	end
	row("item", words:split(" ")[1], words, tags or "", x)
end
item("sword", "меч мечи мечом мечами саблей сабл клинок клинк шпаг мачете sword swords blade blades katanas machete saber sabre rapier excalibur scimitar", "hit", "armed sharp metal", "рубящий удар", "slash", "slash", "metal")
item("claws", "нож ножи ножом ножами ножик кинжал когт когти когтями заточк knife knives dagger daggers claw claws talons scissors ножниц shiv", "hit", "armed sharp", "быстрый порез", "quick cut", "slash")
item("axe", "топор секир axe axes hatchet battleaxe tomahawk", "hit", "armed sharp tool metal", "топор", "axe chop", "slash", "metal")
item("hammer", "молот молотк молоток кувалд дубин дубинк hammer hammers mallet sledgehammer club crowbar лом wrench ключ гаечн", "hit", "armed tool heavy", "удар молотом", "hammer smash", "slam", "metal")
item("shield", "щит щитом shield shields buckler", "guard", "armed metal", "щит", "shield up", "shield")
item("gun", "пистолет автомат ружь ружье винтовк пулемет обрез калаш дробовик снайперк gun guns pistol rifle shotgun ak47 ak revolver minigun machinegun machine-gun uzi glock sniper-rifle firearm turret weapon weapons оружи", "dodge", "armed gun", "выстрел", "shot", "shot", "metal")
item("blaster", "бластер лазер лазером лазеры плазм blaster blasters laser lasers raygun plasma nerf railgun", "dodge", "armed gun tech", "лазер", "laser", "beam", "electric")
item("lightsaber", "световым светов-меч lightsaber lightsabers light-saber laser-sword energy-sword", "hit", "armed", "световой меч", "light blade", "slash", "light")
item("staff", "посох палочк жезл скипетр staff wand scepter sceptre", "dodge", "magic armed", "заклинание", "spell", "cast", "light")
item("trident", "вил вилы вилк трезуб пик алебард trident fork pitchfork harpoon гарпун halberd", "hit", "armed sharp", "укол трезубцем", "trident jab", "slash")
item("bow", "лук луком стрел арбалет bow arrow arrows crossbow longbow", "dodge", "armed", "стрела", "arrow", "shot")
item("guitar", "гитар балалайк скрипк guitar ukulele banjo violin", "hit", "music loud", "рифф", "riff", "beam", "electric")
item("pan", "сковород сковородк половник скалк pan frying-pan spatula ladle", "hit", "cook kitchen armed", "сковородка", "frying pan", "melee", "metal")
item("pickaxe", "кирк лопат мотыг pickaxe pick shovel spade hoe rake грабл", "hit", "tool armed", "кирка", "pickaxe", "slash")
item("broom", "метл швабр веник broom broomstick mop", "hit", "cleaner", "метла", "broom sweep", "melee")
item("claws", "пила пилой цепн saw buzzsaw", "hit", "tool armed sharp loud", "бензопила", "chainsaw", "slash", "metal")
item("phone", "телефон телефоном смартфон phone cellphone iphone", "dodge", "internet", "вспышка", "flash", "beam", "light")
item("money", "деньг деньгами money cash dollars bills robux", "dodge", "rich", "пачка денег", "cash stack", "throw")
item("balloon", "шарик шарики шариками balloon balloons", nil, "party")
item("book", "книг книгой учебник book books spellbook", "dodge", "school wise", "тяжёлая книга", "heavy book", "throw")
item("crown", "корон короне короной crown tiara диадем", "guard", "royal")
item("tophat", "шляп шляпе цилиндр hat hats top-hat tophat fedora sombrero сомбреро beret берет", nil, "")
item("helmet", "шлем шлеме каск каске helmet", "guard", "metal")
item("cap", "кепк кепке шапк шапке ушанк cap beanie hood hoodie капюшон", nil, "")
item("partyhat", "колпак party-hat", nil, "party")
item("shades", "очк очках очки солнечн-очк glasses sunglasses sunglases sunglass sunglasess sun-glasses shades goggles", nil, "")
item("beard", "бород бородой beard", nil, "old")
item("mustache", "ус усы усам усами усат mustache moustache", nil, "")
item("cape", "плащ плаще накидк cape cloak robe мантии мантия мантией", nil, "hero")
item("backpack", "рюкзак портфел сумк авоськ чемоданом backpack bag purse", nil, "school")
item("jetpack", "джетпак ранец jetpack jet-pack rocket-boots", nil, "tech")
item("rockets", "ракет ракетой ракетниц базук гранатомет rocket rockets missile missiles rocket-launcher bazooka rpg launcher launchers torpedo", "hit", "armed explosive gun", "ракета", "missile", "shot", "fire")
item("cannon", "пушк пушкой пушками cannon cannons canon", "dodge", "armed gun heavy", "пушка", "cannon", "shot", "fire")
item("WINGS", "крыл крылья крыльями крылья wings wing feathers", nil, "flying")
item("horns", "рог рога рогами horns horn antlers", "hit", "horned", "рога", "horns", "charge")
item("trunk", "хобот trunk", nil, "")
item("tentacles", "щупальц tentacles tentacle", "hit", "squid", "щупальца", "tentacles", "melee")
item("quills", "шип шипами шипы spikes thorns needles игл иглами", "guard", "sharp")
item("boxgloves", "перчатк кулак кулаками gloves boxing-gloves fist fists gauntlet gauntlets knuckles", "hit", "fighter", "хук", "hook", "melee")
item("antenna", "антенн antenna antennae", nil, "tech")
item("halo", "нимб нимбом halo", nil, "holy")
item("tie", "галстук галстуке костюм костюме пиджак tie suit tuxedo briefcase", nil, "rich")
item("flower", "цветоч цветк цветами цветком flower flowers bouquet", nil, "flower")
item("shield", "зонт зонтик зонтом umbrella", "guard", "umbrella")
item("fuse", "бомб бомбой бомбами гранат гранатой динамит bomb bombs grenade grenades dynamite tnt c4 explosives", "hit", "explosive armed", "бомба", "bomb", "throw", "fire")
item("candle", "свечк свечкой lighter candle candles", "dodge", "hot", "огонь", "torch", "beam", "fire")
item("rod", "удочк кнут хлыст цеп fishing-rod whip chain chains lasso rope nunchuck", "hit", "armed", "хлыст", "whip", "slash")
item("mask", "маск маске mask balaclava", nil, "sly")
item("eyepatch", "повязк повязкой eyepatch eye-patch", nil, "pirate")
item("bigteeth", "зуб зубами зубы клык клыки клыками teeth fangs tusks", "hit", "predator", "укус", "bite", "bite")
item("shuriken", "сюрикен сюрикены сюрикенами сюрикеном shuriken shurikens throwing-star throwing-stars ninja-star ninja-stars", "dodge", "armed ninja sharp", "сюрикен", "shuriken", "throw", "metal")
item("belt", "ремн ремень поясом belt", "hit", "", "ремень", "belt whip", "slash")
item("limbs", "рук руками руки ног ногами ноги лап лапы arms arm hands legs leg feet long-legs", nil, "")
item("tail", "хвост хвостом tail", nil, "")
item("cross", "крест crest cross badge", nil, "")
item("propeller", "пропеллер propeller", nil, "flying")
item("wizhat", "wizard-hat", nil, "magic")
item("chefhat", "chef-hat", nil, "cook")
item("cowboyhat", "cowboy-hat", nil, "cowboy")
item("siren", "сирен-на-голов мигалк siren-hat", "guard", "loud", "вой сирены", "siren wail", "beam")
item("ladder", "лестниц лестница лестнице стремянк ladder stepladder", "hit", "tool tall", "лестницей с размаху", "ladder swing", "slam")
-- Слепленные вещи: у каждой свой приём и нрав: лицо и веса замаха hit, guard, dodge. Характер, который назвал игрок, сильнее нрава вещи
local function gear(kit: string, words: string, order: string, tags: string, name: string, en: string, kind: string, el: string?, nature: string)
	item(kit, words, order, tags, name, en, kind, el)
	local x, n = all[#all], nature:split(" ")
	x.mood, x.lean = n[1], { hit = tonumber(n[2]) :: number, guard = tonumber(n[3]) :: number, dodge = tonumber(n[4]) :: number }
end
gear("trashcrown", "корон-из-мусор мусорн-корон trash-crown garbage-crown", "guard", "royal trash", "мусорный указ", "trash decree", "cast", nil, "calm 3 5 2")
gear("paperbag", "пакет-на-голов пакет-на-голове paper-bag bag-head", "dodge", "paper sly", "кто это был?", "who was that", "cast", nil, "sly 2 2 6")
gear("headphones", "наушник эйрподс эирподс earbuds airpods headphones headphone earphones headset", "guard", "music tech", "бас на полную", "bass drop", "beam", nil, "calm 2 5 3")
gear("conehat", "конус-на-голов traffic-cone cone-hat", "hit", "funny builder", "конусом вперёд", "cone charge", "charge", nil, "dizzy 5 2 3")
gear("propcap", "кепк-с-пропеллер шапк-с-пропеллер propeller-hat propeller-cap propeller-beanie", "dodge", "flying toy", "взлёт", "liftoff", "charge", "wind", "happy 3 2 5")
gear("pothat", "кастрюл-на-голов pot-hat pot-on-head", "guard", "kitchen metal", "звонкая кастрюля", "ringing pot", "shield", nil, "dizzy 3 5 2")
gear("foilhat", "шапочк-из-фольг фольг tinfoil tinfoil-hat foil-hat", "guard", "shiny funny foil", "фольга", "tinfoil", "shield", nil, "scared 2 6 2")
gear("duckhat", "утк-на-голов уточк-на-голов duck-hat duck-on-head", "guard", "funny cute", "громкое кря", "loud quack", "beam", nil, "happy 3 4 3")
gear("vr", "вр-очк vr-очк вр-шлем vr-шлем виар виртуальн vr vr-headset vr-glasses vr-goggles", "dodge", "tech screen", "виртуальный удар", "virtual punch", "cast", "electric", "dizzy 3 2 5")
gear("gasmask", "противогаз gas-mask gasmask", "guard", "tech filter", "фильтр", "filter", "shield", nil, "calm 2 6 2")
gear("monocle", "монокл monocle", "guard", "rich wise", "строгий взгляд", "stern look", "beam", nil, "calm 2 5 3")
gear("snorkel", "акваланг шнорхел маск-с-трубк snorkel diving-mask scuba scuba-mask", "dodge", "sea", "струя из трубки", "snorkel squirt", "shot", "water", "calm 2 3 5")
gear("pixelshades", "пиксельн-очк крут-очк pixel-shades pixel-glasses deal-glasses", "guard", "internet calm", "ну и ладно", "deal with it", "counter", nil, "calm 3 5 2")
gear("grillz", "грилз золот-зуб grillz gold-teeth", "hit", "rich shiny", "золотой укус", "gold bite", "bite", "metal", "sly 5 2 3")
gear("chainsaw", "бензопил мотопил chainsaw chainsaws chain-saw", "hit", "armed sharp loud tool", "бензопила", "chainsaw", "slash", nil, "angry 6 2 2")
gear("bat", "бит битой бейсбольн-бит baseball-bat bat-club", "hit", "armed sport", "бита", "bat swing", "melee", nil, "angry 5 2 3")
gear("spear", "копь копье копья копий копьем копьями spear spears lance javelin", "hit", "armed sharp warrior", "укол копьём", "spear thrust", "charge", "metal", "calm 5 4 1")
gear("baguette", "багет baguette", "hit", "armed food bread", "чёрствый багет", "stale baguette", "melee", nil, "happy 5 3 2")
gear("scythe", "кос косой scythe sickle", "hit", "armed sharp scary", "взмах косой", "scythe swing", "slash", nil, "angry 6 1 3")
gear("plunger", "вантуз вантус plunger toilet-plunger", "hit", "armed toilet plunger", "чпок", "plunge", "melee", nil, "happy 5 3 2")
gear("mace", "булав палиц mace morning-star flail", "hit", "armed heavy metal warrior", "булава", "mace smash", "slam", "metal", "angry 5 4 1")
gear("nunchucks", "нунчак нунчаки nunchucks nunchuck nunchaku nunchuks", "hit", "armed fighter", "нунчаки", "nunchucks", "melee", nil, "angry 4 1 5")
gear("slingshot", "рогатк рогатка slingshot sling-shot", "dodge", "armed gun kid", "рогатка", "slingshot", "shot", nil, "sly 2 2 6")
gear("watergun", "водян-пистолет water-gun watergun water-pistol squirt-gun super-soaker", "dodge", "armed toy liquid", "струя", "water jet", "shot", "water", "happy 3 2 5")
gear("mic", "микрофон microphone micro-phone mic mics", "guard", "music loud star", "куплет", "verse", "beam", nil, "happy 3 5 2")
gear("megaphone", "мегафон рупор матюгальник megaphone bullhorn", "guard", "loud", "рупор", "megaphone blast", "beam", nil, "shout 4 5 1")
gear("boomerang", "бумеранг boomerang", "dodge", "armed boomerang", "бумеранг", "boomerang", "throw", nil, "sly 3 2 5")
gear("katanas", "две-катан двойн-катан катан katana dual-katanas", "hit", "armed sharp metal ninja", "две катаны", "dual katanas", "slash", nil, "calm 6 1 3")
gear("bazooka", "базук-с-конфетти хлопушк конфетти confetti confetti-bazooka confetti-cannon party-cannon", "dodge", "armed gun party", "залп конфетти", "confetti blast", "shot", nil, "happy 4 1 5")
gear("fish", "рыбин рыб-в-рук fish-slap trout", "hit", "armed funny fish", "рыбой по лицу", "fish slap", "melee", nil, "happy 5 2 3")
gear("chicken", "резинов-куриц rubber-chicken", "hit", "armed funny loud", "писк", "rubber squeak", "melee", nil, "happy 5 2 3")
gear("kettlebell", "гир гантел штанг kettlebell dumbbell barbell weights", "hit", "armed heavy sport strong", "гиря", "kettlebell", "slam", nil, "angry 6 3 1")
gear("torch", "факел torch", "hit", "armed hot flame lamp", "факел", "torch swing", "beam", "fire", "angry 5 3 2")
gear("slipper", "тапк-в-рук тапком тапочком шлепанцем flip-flop chancla", "hit", "armed shoe parent", "тапок", "flying slipper", "throw", nil, "angry 6 2 2")
gear("lidshield", "щит-крышк крышк lid-shield trash-lid pot-lid lid", "guard", "armed metal trash", "крышка", "lid block", "shield", nil, "scared 2 6 2")
gear("angelwings", "ангельск-крыл крыл-ангел angel-wings angel-wing", "guard", "flying holy", "заслон из перьев", "feather guard", "shield", "light", "happy 2 5 3")
gear("batwings", "крыл-летуч-мыш bat-wings bat-wing devil-wings demon-wings", "dodge", "flying vampire", "ночное пике", "night dive", "charge", "dark", "sly 3 2 5")
gear("dragonwings", "крыл-дракон драконьи-крыл dragon-wings dragon-wing", "hit", "flying dragon", "удар крылом", "wing smash", "slam", nil, "angry 6 2 2")
gear("butterflywings", "крыл-бабочк крыл-фе butterfly-wings butterfly-wing fairy-wings fairy-wing", "dodge", "flying cute", "облако пыльцы", "pollen puff", "cast", "nature", "happy 2 3 5")
gear("beewings", "крыл-пчел крыл-мух bee-wings bee-wing fly-wings", "dodge", "flying bug", "жужжащий рывок", "buzz dash", "charge", nil, "happy 4 1 5")
gear("keywings", "крыл-из-клавиатур keyboard-wings", "dodge", "flying tech", "горячие клавиши", "hotkeys", "swarm", "electric", "sly 3 2 5")
gear("goldchain", "золот-цеп цепочк gold-chain bling", "hit", "rich shiny", "взмах цепочкой", "chain swing", "slash", "metal", "calm 5 3 2")
gear("bowtie", "бабочк-на-ше галстук-бабочк bow-tie bowtie", "guard", "rich serious", "вежливый поклон", "polite bow", "counter", nil, "calm 2 5 3")
gear("medal", "медал medal", "hit", "sport shiny hero", "победный удар", "winning blow", "melee", nil, "happy 5 2 3")
gear("scarf", "шарф scarf scarves", "guard", "cloth", "закутаться", "bundle up", "shield", nil, "calm 2 5 3")
gear("champbelt", "чемпионск-пояс champion-belt champ-belt title-belt", "hit", "sport strong", "удар чемпиона", "champion punch", "melee", nil, "calm 6 2 2")
gear("tutu", "балетн-пачк tutu ballet-skirt", "dodge", "cute music", "пируэт", "pirouette", "kick", nil, "happy 2 2 6")
gear("lifebuoy", "спасательн-круг надувн-круг lifebuoy lifebelt floatie pool-ring", "guard", "sea rubber", "отскок от круга", "ring bounce", "shield", nil, "calm 2 6 2")
gear("cattail", "кошач-хвост хвост-кошк cat-tail", "dodge", "cat", "взмах хвостом", "tail flick", "slash", nil, "sly 2 2 6")
gear("foxtail", "лисий-хвост лис-хвост хвост-лис fox-tail", "dodge", "sly", "обманный хвост", "tail feint", "counter", nil, "sly 2 2 6")
gear("deviltail", "хвост-дьявол хвост-демон чертов-хвост devil-tail demon-tail", "hit", "demon", "укол хвостом", "tail sting", "slash", "fire", "sly 6 1 3")
gear("dinotail", "хвост-динозавр dino-tail dinosaur-tail", "hit", "dino", "удар хвостом", "tail slam", "slam", nil, "angry 5 3 2")
gear("flippers", "ласт flippers fins swim-fins", "hit", "sea", "ластой", "flipper kick", "kick", nil, "happy 4 2 4")
gear("rollers", "ролик roller-skates rollerskates rollerblades roller-blades", "dodge", "sport wheels runner", "на роликах", "roller dash", "charge", nil, "happy 3 1 6")
gear("sneakers", "кроссовк кроссы кед sneakers sneaker nikes jordans nike adidas найк найки адидас jordan-shoes air-jordans", "dodge", "sport shoe runner", "с разбега", "running kick", "kick", nil, "happy 3 2 5")

-- Приёмы: глагол меняет один приказ
local function move(id: string, words: string, order: string, kind: string, name: string, en: string, el: string?, tags: string?)
	row("move", id, words, tags or "", { order = order, verb = true, move = { name = name, en = en, kind = kind, element = el } })
end
move("shoot", "стреля стреляется пуляет пуляется пуля палит shoot shoots shooting shot fires firing blasts blasting snipes", "dodge", "shot", "залп", "volley", nil, "gun")
move("spit", "плю плюет плюется плюющ spit spits spitting vomits puking puke barf throwing-up", "dodge", "shot", "плевок", "spit", "poison")
move("throw", "кида кидается кидаются бросается бросаются швыряется броса швыря метает throw throws throwing tosses yeets yeet yeeting launching launches", "dodge", "throw", "бросок", "throw")
move("explode", "взрыва explode explodes detonates", "hit", "slam", "взрыв", "explosion", "fire", "explosive")
move("sing", "говорящ болтлив пою поет поющ sing sings singing speak speaks talking talk talks screams scream shouts yells рэпует", "guard", "beam", "песня", "song", nil, "music loud")
move("dance", "танцу танцев танцует танец пляш dance dances dancing breakdance breakdancing griddy dab dabbing floss flossing", "dodge", "kick", "танец", "dance move", nil, "music")
move("bite", "куса кусач грызет грызущ bite bites biting chomping chews chewing", "hit", "bite", "укус", "bite", nil, "predator")
move("eat", "ест поеда жрет пожира жует eat eats eating devours devouring consumes swallows swallowing drinks drinking пьет", "hit", "bite", "сожрать", "devour", nil, "predator")
move("fly", "летит лета летает fly flies soaring", "dodge", "charge", "пике", "dive", "wind", "flying")
all[#all].fly = true
move("jump", "прыга скач jump jumps jumping hopping leaping hops", "dodge", "slam", "прыжок", "jump", nil, "jumper")
move("run", "бежит бега run runs sprinting racing chases chasing гоняет", "dodge", "charge", "рывок", "sprint", nil, "runner")
move("kick", "пинает пина kick kicks kicking karate каратэ карате kungfu kung-fu taekwondo martial", "hit", "kick", "вертушка", "roundhouse kick", nil, "fighter")
move("punch", "бьет дерет драка дерущ punch punches punching hits fighting fights fight fighter slaps slapping slap boxing beats", "hit", "melee", "двойка", "one-two punch", nil, "fighter")
move("slash", "режет рубит slash slashes slashing cuts cutting slices slicing stabs stabbing", "hit", "slash", "порез", "slash", nil, "sharp")
move("smash", "крушит ломает давит топчет smash smashes smashing crush crushing stomp stomps stomping destroys destroying destroyer разруш уничтож wrecking breaks", "hit", "slam", "раздавить", "smash", nil, "heavy")
move("kill", "убива убьет убьют убить убил прикончи побежда победи kill kills killing slays slaying murders defeats defeat wins winning", "hit", "melee", "решающий удар", "finishing blow", nil, "strong")
move("sixseven", "six-seven sixseven 6-7 67 шесть-семь сикс-севен сиксевен сикссевен", "guard", "cast", "ладони вверх-вниз", "hands up and down", nil, "internet funny")
move("spinmove", "крутит кружит вертит spins twirling", "dodge", "slam", "волчок", "spin attack")
move("firebreath", "дышит огнедыш изрыга breathes breathing breath fire-breathing firebreathing", "hit", "beam", "огненное дыхание", "fire breath", "fire", "hot")
move("lasereyes", "лазерн глаз-лазер лазер-из-глаз луч-из-глаз лучами-из-глаз лазер-в-глаз lasers-from-eyes laser-from-eyes lasers-for-eyes laser-eyes laser-eye eye-lasers laser-beam laser-beams beam beams", "dodge", "beam", "лучи из глаз", "laser eyes", "electric")
move("freeze", "замораж freezes freeze", "guard", "beam", "заморозка", "deep freeze", "ice", "cold")
move("burnmove", "сжига поджига burns melts melting плавит", "hit", "beam", "поджог", "burn", "fire", "hot")
move("shock", "бьет-током zaps zap electrocutes", "hit", "beam", "разряд", "zap", "electric")
move("heal", "лечит исцеля heal heals healing healer regenerates regenerating regeneration", "guard", "heal", "лечение", "healing", "light")
move("teleport", "телепорт телепортир teleport teleports teleporting teleportation blinks", "dodge", "charge", "телепорт", "teleport", nil, "magic")
all[#all].move.blink = true -- исчезает и появляется рядом
move("time", "останавливает-время time-stop time-stopping time-travel time-traveling", "guard", "cast", "стоп, время", "time stop", nil, "time")
move("mind", "гипно телекине телепат hypnosis hypnotizing telekinesis telekinetic telepathic psychic mind-control brainwashing psionic", "guard", "cast", "сила мысли", "mind power", nil, "magic")
move("clone", "клонир раздваива clones cloning multiplies multiplying duplicates duplicating splits splitting", "guard", "swarm", "двойники", "clones", nil, "many")
move("summon", "призыва вызыва summon summons summoning commands commanding", "dodge", "swarm", "призыв", "summon", nil, "many")
move("steal", "ворует крадет ворующ steal steals stealing robbing robs", "dodge", "cast", "кража", "steal", nil, "thief")
move("sleepmove", "храпит храп snoring snores snore", "guard", "beam", "храп", "snore", nil, "sleep")
move("hugmove", "обнима hug hugs hugging cuddles cuddling", "guard", "heal", "обнимашки", "hug attack", nil, "cute")
move("fart", "пука пердит farts farting fart burps burping burp", "dodge", "beam", "газовая атака", "gas attack", "poison", "smelly")
move("tickle", "щекоч tickles tickling", "dodge", "melee", "щекотка", "tickle")
move("dig", "копает роет digs digging dig burrowing", "dodge", "slam", "подкоп", "dig in")
move("swim", "плава плывет swims swimming swim surfing", "dodge", "slam", "волна", "wave crash", "water", "sea")
move("skate", "катает катящ skates skating skateboarding skiing snowboarding", "dodge", "charge", "трюк", "kickflip", nil, "sport")
move("drive", "едет водит рулит drives driving drifting drift", "dodge", "charge", "занос", "drift", nil, "runner")
move("ride", "верхом катается ride rides riding", "hit", "charge", "наскок", "ride-by")
move("roar", "рычит ревет roars roaring roar howling growling barking лает мяука meowing", "guard", "beam", "рёв", "roar", nil, "loud")
move("laugh", "хохочет ржет laughs giggling", "guard", "beam", "смех", "evil laugh", nil, "funny")
move("cry", "плачет рыда cries weeping sobbing", "guard", "beam", "потоп слёз", "flood of tears", "water", "tears")
move("cook", "готовит варит cooks cooking baking bakes", "guard", "throw", "горячее блюдо", "hot dish", "fire", "cook")
move("code", "кодит программиру codes coding hacks hacking programming взлам", "dodge", "cast", "взлом", "hack", "electric", "coder")
move("game", "играет играющ plays playing", "dodge", "cast", "комбо", "combo", nil, "toy")
move("grow", "растет растущ grows growing transforms transforming transformation превраща shapeshifting shapeshifter evolves", "guard", "slam", "превращение", "transform", nil, "monster")
move("absorb", "сосет поглоща засасыва всасыва absorbs absorbing sucks sucking suction drains draining", "guard", "beam", "засосать", "absorb")
move("rain", "сыпет льет rains raining dropping drops pouring bombing", "dodge", "swarm", "дождь сверху", "rain from above")
move("lightningmove", "бьет-молни striking strikes", "hit", "beam", "молния", "lightning strike", "electric")
move("poisonmove", "травит отравля poisons infects infecting", "dodge", "cast", "отрава", "poison cloud", "poison")
move("protect", "защища охраня protects protecting guards guarding defends defending blocks blocking", "guard", "shield", "защита", "protection")
move("ram", "таранит бодает rams ramming charges charging headbutts headbutting tackles tackling", "hit", "charge", "таран", "ram")
move("snipe", "целится aiming aims aimbot", "dodge", "shot", "точный выстрел", "headshot", nil, "gun")
move("trap", "ловит связыва traps trapping catches catching grabbing grabs webs", "guard", "melee", "захват", "grab")
move("ink", "рисует пишет draws drawing writes writing paints painting", "dodge", "cast", "живой рисунок", "live drawing", nil, "writer")
move("clean", "моет чистит убирает cleaning cleans washes washing sweeping", "guard", "beam", "генеральная уборка", "deep clean", "water", "cleaner")
move("meme", "троллит дразнит trolling trolls roasting roasts dissing mewing mogging mogs mog looksmaxxing", "guard", "beam", "подкол", "roast", nil, "funny")
move("wait", "ждет стоит сидит лежит standing sitting sits stands lying waiting waits", "guard", "counter", "стойка", "stance")
move("walk", "идет ходит гуляет walking walks marching", "hit", "melee", "напролом", "walk over")
move("shine", "сияет светит shines glows blinding", "guard", "beam", "вспышка", "blinding light", "light", "shiny")
move("magicmove", "колдует заколдов casting casts", "dodge", "cast", "заклинание", "spell", "light", "magic")

local ends: { string } = { "", "а", "я", "о", "е", "ы", "и", "у", "ю", "ь", "й", "ом", "ем", "ой", "ей", "ою", "ею", "ам", "ям", "ах", "ях", "ов", "ев", "ый", "ий", "ая", "яя", "ое", "ее", "ые", "ие", "ого", "его", "ому", "ему", "ым", "им", "ами", "ями", "ыми", "ими", "ых", "их", "ую", "юю", "ик", "ек", "ок", "ка", "ко", "ки", "ку", "кой", "ке", "чик", "чика", "ика", "очка", "очки", "ушка", "ушки", "ица", "ицы", "ицу", "иц", "ицей", "ья", "ье", "ьи", "ью", "ьев", "ьям", "ьями", "ьях", "ьей", "ца", "цы", "цу", "ень", "ня", "ни", "ет", "ит", "ют", "ят", "ут", "ат", "ают", "яют", "ающий", "ающая", "ющий", "ющая", "ящий", "ящая", "ный", "ная", "ное", "ные", "ной", "ским", "ский", "ская", "ское", "ские", "s", "es", "y", "ies", "ed", "er", "ers", "ing", "ish", "ie", "ies", "n", "en" }
local elementStems: { any } = {
	{"fire",{"огн","огнен","огон","пламен","пламя","горя","горящ","горюч","пылающ","жарк","лав","лавов","раскал","магм","fire","fiery","firey","lava","flam","flaming","burn","blaz","magma","molten","infern"}},
	{"ice",{"лед","льдист","ледян","ледов","снег","снеж","заснеж","мороз","морозн","холодн","замерз","замороз","заморож","ice","icy","icey","iced","snow","frozen","frost","freez","frigid","glacial"}},
	{"electric",{"молни","электр","ток","током","гроз","грозов","громов","наэлектр","electr","thunder","lightning","shocking","zapping"}},
	{"water",{"вод","водян","водн","морск","море","океан","дожд","волн","мокр","подводн","жидк","water","sea","wet","aqua","ocean","watery","rainy","liquid"}},
	{"nature",{"трав","травян","дерев","лес","лесн","цвет","раст","растит","природн","лиственн","plant","forest","natur","leafy","grass","woodland"}},
	{"metal",{"металл","желез","сталь","стальн","титан","титанов","чугун","бронирован","metal","iron","steel","titanium","chrome"}},
	{"dark",{"тьм","темн","тень","тенев","мрач","мрак","зомб","призрачн","проклят","сумрач","ночн","dark","shadow","ghost","cursed","gloom","shady"}},
	{"light",{"свет","светл","светящ","солн","солнечн","ангел","свят","радуж","сия","сияющ","лучист","light","sun","sunny","holy","rainbow","glowing","shining","radiant","bright"}},
	{"poison",{"яд","ядов","ядовит","отравл","токс","токсичн","слиз","кисл","кислотн","poison","toxic","acid","venom"}},
	{"wind",{"ветер","ветр","ветрян","ветрен","торнад","ураган","воздуш","буря","бурн","штормов","вихр","wind","windy","tornado","storm","airy","gust","breez"}},
}
local notElements: { string } = {"ледене","леден","мороже","цветн","лесорол","водите","водо","лавк","лавоч","токар","гроз-","растол","icecream","светоф","волне","волну","светск","темпер","лесб","firefight","fireman","firemen","firework","watermelon","lightweight","lighthouse","lightsab","lighter","stormtroop","window","windsur","plantain","burnout","токсик"}
-- Дописка: первое подходящее слово решает, что случится
local patches: { any } = {
	{ kind = "shield", stems = { "щит", "защи", "брон", "стен", "купол", "барьер", "доспех", "неуязв", "shield", "armor", "armour", "wall", "protect", "defen", "barrier", "invincib", "block", "bubble" } },
	{ kind = "heal", stems = { "леч", "лечен", "вылеч", "исцел", "аптеч", "здоров", "жизн", "хил", "бинт", "еда", "зель", "heal", "hp", "health", "life", "medkit", "bandage", "potion", "revive", "regen", "food", "respawn" } },
	{ kind = "speed", stems = { "быстр", "скор", "уско", "турбо", "реактив", "ролик", "крыл", "fast", "speed", "quick", "turbo", "nitro", "wings", "fly", "dash", "teleport", "dodge", "невид", "прозрачн", "invis" } },
	{ kind = "grow", stems = { "больш", "огромн", "гигант", "вырос", "вырас", "раст", "велик", "сил", "мощ", "big", "giant", "huge", "grow", "strong", "power", "muscle", "titan", "mega", "buff", "rage", "evolve", "boss" } },
	{ kind = "help", stems = { "клон", "копи", "арми", "друз", "друг", "толп", "рой", "стая", "стаю", "стаи", "подмог", "брат", "помощ", "army", "clone", "friend", "help", "backup", "team", "minion", "copy", "copies", "summon", "squad", "swarm", "twin" } },
	{ kind = "strike", stems = { "бомб", "ракет", "взрыв", "взорв", "меч", "лазер", "пушк", "пулем", "пистол", "автомат", "молот", "топор", "нож", "метеор", "удар", "динамит", "bomb", "laser", "sword", "gun", "punch", "rocket", "missile", "hammer", "axe", "knife", "meteor", "explo", "nuke", "kick", "cannon", "attack", "kill", "tnt", "blast", "beam", "smash", "bazooka", "spike", "убей", "убить", "убив", "уничтож", "атак", "напад", "бей", "ударь", "победи", "destroy", "hit", "fight" } },
}
local by: { [string]: Trait } = {}
for _, t in all do
	by[t.id] = by[t.id] or t
end
return { all = all, by = by, ends = ends, elementStems = elementStems, notElements = notElements, patches = patches }
