--!strict
-- Слова ведут ко всем слепленным вещам и телам: ни одна модель не лежит без слова, и новое слово меняет бой, а не только вид.
local Kits = require("../src/shared/data/Kits") :: { [string]: any }
local Lexicon = require("../src/shared/core/Lexicon")
local Nouns = require("../src/shared/data/Nouns")
local Public = require("../src/shared/core/Public") :: any
local Recipe = require("../src/shared/Recipe")
local Rigs = require("./Rigs") :: any
local Kit = Rigs.load("src/shared/data/Kit")
local Second = require("./Second") :: { any }
local Things = require("../src/shared/data/Things") :: { [string]: any }
local Traits = require("../src/shared/data/Traits")
local Why = require("../src/shared/core/Why")

type Seen = { ru: { [string]: string }, en: { [string]: string } }

return function(t: any)
	local bodies: Seen, worn: Seen = { ru = {}, en = {} }, { ru = {}, en = {} }
	local function look(stem: string, alone: boolean)
		local lang = if stem:find("[\128-\255]") then "ru" else "en"
		local s = stem:gsub("%-", " ")
		if not alone then
			s = (if lang == "ru" then "кот с " else "cat with ") .. s
		end
		local f = Recipe.build(Recipe.new(s))
		if f.id and alone and not (bodies :: any)[lang][f.id] then
			(bodies :: any)[lang][f.id] = s
		end
		for _, k in f.kit do
			(worn :: any)[lang][k] = (worn :: any)[lang][k] or s
		end
	end
	for _, x in Nouns do
		for _, s in x.stems do
			look(s, true)
		end
	end
	for _, x in Traits.all do
		for _, s in x.stems do
			look(s, false)
		end
	end
	local function build(s: string): any
		return Recipe.build(Recipe.new(s, { ai = "claw" }))
	end

	t.test("каждая вещь и каждое тело достижимы русским и английским словом", function()
		local none = {}
		for lang, seen in worn :: any do
			for k in Kits do
				if not seen[k] then
					table.insert(none, `вещь {k} {lang}`)
				end
			end
		end
		for lang, seen in bodies :: any do
			for k in Things do
				if not seen[k] then
					table.insert(none, `тело {k} {lang}`)
				end
			end
		end
		t.eq(table.concat(none, ", "), "")
	end)

	t.test("каждое существительное собирается из своего слова на обоих языках", function()
		local Rig = Rigs.load("src/shared/Rig")
		for _, x in Nouns do
			for _, seen in { bodies.ru, bodies.en } do
				local s = seen[x.id]
				t.truthy(s, `{x.id}: нет слова`)
				local R = Rig.build(build(s))
				t.truthy(#R.pieces >= 8 and R.index.eyeR, `{x.id} «{s}»`)
			end
		end
	end)

	t.test("новое слово меняет бой: у вещи приказ, приём и нрав, у предмета три своих приёма", function()
		local names: { [string]: string } = {}
		for _, x in Traits.all do
			local kit = x.slot == "item" and x.kit[1]
			if kit and Kits[kit] and Kits[kit].new then
				t.truthy(x.order and x.move and x.lean and x.mood, `вещь {kit}`)
				t.truthy(not names[x.move.name], `приём «{x.move.name}» у {kit} и {names[x.move.name]}`)
				names[x.move.name] = kit
				local a, b = build("кот"), build("кот с " .. x.stems[1]:gsub("%-", " "))
				t.eq((b.moves :: any)[x.order].name, x.move.name)
				t.eq((b.plus :: any)[x.order], (a.plus :: any)[x.order] + 3)
				t.eq(b.lean.hit, x.lean.hit)
			end
		end
		for _, x in Nouns do
			if Things[x.id] and Things[x.id].colors then
				t.truthy(#x.attacks == 3 and x.mood and x.lean, `тело {x.id}`)
			end
		end
	end)

	t.test("вторая волна: каждое тело достижимо на двух языках, со своими приёмами и связями, слова видны всем", function()
		local bad = {}
		local byId: { [string]: any } = {}
		for _, x in Nouns do
			byId[x.id] = x
		end
		local foes = {}
		for id in byId do
			foes[id] = build(((bodies.ru[id] or id):gsub("%-", " ")))
		end
		for _, x in Second do
			local n = byId[x.id]
			t.truthy(n, `{x.id}: нет в словаре`)
			t.eq({ n.plan, n.colors, n.kit, n.scale, n.fly == true, n.mon == true or x.id == "скейтер-скелет" } :: any, { x.plan, x.colors, x.kit, x.scale, x.fly == true, x.mon == true or x.id == "скейтер-скелет" } :: any, x.id)
			t.truthy(#n.attacks == 3 and n.mood and n.lean, x.id)
			local own, theirs = 0, 0
			for _, foe in foes do
				own += if Why.link(foes[x.id].tags, foe.tags) then 1 else 0
				theirs += if Why.link(foe.tags, foes[x.id].tags) then 1 else 0
			end
			if own < 8 or theirs < 8 then
				table.insert(bad, `{x.id}: связи {own}/{theirs}`)
			end
			for lang, seen in bodies :: any do
				if not seen[x.id] then
					table.insert(bad, `{x.id}: нет слова {lang}`)
				end
			end
			for _, s in n.stems do -- каждое слово из списка ведёт сюда и показывается другим целиком
				local text = s:gsub("%-", " ")
				local shown = Public.text(text)
				if build(text).id ~= x.id or shown:find(Public.GAP, 1, true) or build(shown).id ~= x.id then
					table.insert(bad, `{x.id}: «{text}» → {build(text).id}, видно «{shown}»`)
				end
			end
		end
		t.eq(table.concat(bad, "; "), "")
	end)

	t.test("головы и глаза из слов: столько же и на собранном теле, и у зрителя", function()
		local Rig = Rigs.load("src/shared/Rig")
		for s, n in { ["dragon with 3 heads"] = 3, ["three headed dragon"] = 3, ["трёхголовый дракон"] = 3, ["двуглавый орёл"] = 2, ["two headed eagle"] = 2, ["двуглавый цербер"] = 2, ["четырёхголовый кот"] = 4, ["five headed cat"] = 5, ["горыныч"] = 3 } do
			for _, text in { s, Public.text(s) } do
				local f = build(text)
				t.eq(f.heads, n, text)
				t.eq(f.count, 1, text)
			end
			t.truthy(not Public.text(s):find(Public.GAP, 1, true), s)
			t.truthy(#Rig.build(build(s)).pieces >= 8, s)
		end
		for _, s in { "циклоп", "cyclops", "одноглазый кот", "one eyed cat" } do
			t.eq(build(s).eyes, 1, s)
		end
	end)

	t.test("чужих имён в подписях нет: имя ведёт на тело, но не попадает в основы и приёмы", function()
		local NAMES = "huggy хагги grimace гримас labubu лабубу creeper крипер tralalero bombardiro cappuccin skibidi скибиди amogus among-us амогус chainsaw-man denji freddy fnaf ghidorah charles roomba tivimen тивимен speakerman"
		for _, x in Second do
			for _, n in Nouns do
				if n.id == x.id then
					local all = table.clone(n.stems)
					for _, a in n.attacks do
						table.insert(all, a.name)
						table.insert(all, a.en)
					end
					for _, s in all do
						for name in NAMES:gmatch("%S+") do
							t.truthy(not s:find(name, 1, true), `{n.id}: «{s}»`)
						end
					end
				end
			end
		end
	end)

	t.test("характер из слова игрока сильнее нрава вещи и предмета", function()
		t.eq(build("ленивый кот с бензопилой").mood, "sleepy")
		t.eq(build("кот с бензопилой").mood, "angry")
		t.eq(build("ленивый будильник").mood, "sleepy")
	end)

	t.test("у нового слова есть связи: и польза, и слабое место", function()
		local foes = {}
		for _, x in Nouns do
			foes[x.id] = build((x.id:gsub("%-", " ")))
		end
		for _, x in Nouns do
			if Things[x.id] and Things[x.id].colors then
				local own, theirs = 0, 0
				for id, foe in foes do
					own += if Why.link(foes[x.id].tags, foe.tags) then 1 else 0
					theirs += if Why.link(foe.tags, foes[x.id].tags) then 1 else 0
				end
				t.truthy(own >= 8 and theirs >= 8, `{x.id} {own}/{theirs}`)
			end
		end
		-- вещь даёт связь, которой у бойца без неё не было
		for _, x in Traits.all do
			local kit = x.slot == "item" and x.kit[1]
			if kit and Kits[kit] and Kits[kit].new then
				local plain, with = build("человек"), build("человек с " .. x.stems[1]:gsub("%-", " "))
				local more = 0
				for _, foe in foes do
					local a, b = Why.link(plain.tags, foe.tags), Why.link(with.tags, foe.tags)
					more += if b and (not a or a.n ~= b.n) then 1 else 0
				end
				t.truthy(more >= 3, `вещь {kit}: {more}`)
			end
		end
	end)

	t.test("множественное число, опечатки и чужие названия", function()
		local bad = {}
		local function body(s: string): string?
			local m = Lexicon.parse(s).main
			return m and m.id
		end
		for s, id in {
			["скутеры"] = "самокат", ["скутир"] = "самокат", ["scooter"] = "самокат", ["табуретка"] = "стул", ["стулья"] = "стул", ["chairs"] = "стул", ["кресло"] = "стул", ["дошик"] = "доширак", ["ramen"] = "доширак", ["noodles"] = "доширак",
			["вай фай"] = "роутер", ["раутер"] = "роутер", ["modem"] = "роутер", ["шины"] = "шин", ["колесо"] = "шин", ["wheels"] = "шин", ["power bank"] = "батарейк", ["батареи"] = "батарейк", ["fan"] = "вентилятор", ["вентелятор"] = "вентилятор",
			["туалетная бумажка"] = "туалетн-бумаг", ["bath"] = "ванн", ["hot tub"] = "ванн", ["поп корн"] = "попкорн", ["red bull"] = "энергетик", ["alarm"] = "будильник", ["будильники"] = "будильник", ["песочные часы"] = "песочн-час", ["sand clock"] = "песочн-час",
			["зубные щётки"] = "зубн-щетк", ["money box"] = "копилк", ["дискошар"] = "диско-шар", ["калькулятр"] = "калькулятор", ["светафор"] = "светофор", ["фотик"] = "фотоаппарат", ["ранцы"] = "рюкзак", ["back pack"] = "рюкзак", ["spork"] = "вилк",
			["картошка фри"] = "фри", ["game pad"] = "геймпад", ["ксерокс"] = "принтер", ["suit case"] = "чемодан", ["вареники"] = "пельмен-гигант", ["бочки"] = "бочк", ["динамики"] = "колонк", ["мусорный бак"] = "бак", ["кактус в горшке"] = "суккулент", ["авакадо"] = "авокадо",
		} do
			if body(s) ~= id then
				table.insert(bad, `{s}: {body(s)}, а не {id}`)
			end
		end
		for s, kit in {
			["бензопила"] = "chainsaw", ["chainsaws"] = "chainsaw", ["airpods"] = "headphones", ["наушники"] = "headphones", ["копья"] = "spear", ["spears"] = "spear", ["булава"] = "mace", ["нунчаки"] = "nunchucks", ["nunchuks"] = "nunchucks", ["рогатка"] = "slingshot",
			["водяной пистолет"] = "watergun", ["water pistol"] = "watergun", ["вантус"] = "plunger", ["факелы"] = "torch", ["микрафон"] = "mic", ["бумиранг"] = "boomerang", ["штанга"] = "kettlebell", ["кеды"] = "sneakers", ["sneaker"] = "sneakers", ["шарфик"] = "scarf",
			["коса"] = "scythe", ["багет"] = "baguette", ["бита"] = "bat", ["крылья дракона"] = "dragonwings", ["крылья феи"] = "butterflywings", ["angel wing"] = "angelwings", ["лисий хвост"] = "foxtail", ["лестница"] = "ladder", ["противагаз"] = "gasmask", ["vr шлем"] = "vr",
			["roller blades"] = "rollers", ["bowtie"] = "bowtie", ["ласты"] = "flippers", ["катаны"] = "katanas",
		} do
			for _, pre in { "", if s:find("[\128-\255]") then "кот и " else "cat with " } do
				local f = build(pre .. s)
				if not table.find(f.kit, kit) then
					table.insert(bad, `{pre}{s}: {f.id} {table.concat(f.kit, " ")}, а не {kit}`)
				end
			end
		end
		t.eq(table.concat(bad, "; "), "")
	end)

	t.test("предметы арен: стоят на полу, до полутора тысяч треугольников, загружены", function()
		for name, high in { set_reed = 4.89, set_vine = 5.98, set_stove = 4.92, set_throne = 6.45, set_palm = 6.94, set_igloo = 2.43, set_planet = 3.49 } do
			local e = Kit[name]
			t.truthy(e and e.id ~= "" and e.tris <= 1500, name)
			t.truthy(math.abs(e.size.Y - high) < 0.02, `{name}: рост {e.size.Y}`)
			t.truthy(math.abs(e.at.Y - e.size.Y / 2) < 0.01, `{name}: низ не в нуле`)
			t.truthy(math.abs(e.at.X) < 0.8 and math.abs(e.at.Z) < 0.3, `{name}: опора сбоку`)
		end
		t.truthy(Kit.set_glove.id ~= "" and Kit.set_glove.tris <= 1500)
	end)
end
