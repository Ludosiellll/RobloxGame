--!strict
-- Кто это и что при нём: разбирает фразу игрока на части — главный предмет, свойства, одежда, вещи, на чём едет, что делает. Ничего видимого не выбрасывает.
-- Перевод слов — core/Lang, известные имена — core/Heroes. Описание для лепки из этих частей собирает core/Passport.
local Swap = require("../data/LangSwap") :: any
local Heroes = require("./Heroes")
local Lang = require("./Lang")
local Meaning = require("./Meaning")
local Text = require("./Text")
local Words = require("./Words") :: any

local Scene = {}
type Act = Meaning.Act
type Bit = Meaning.Bit
local POWERS = Text.set("power powers ability abilities skill skills energy superpower superpowers force")
local CANS: { [string]: string } = { trash = "bin", garbage = "bin", soda = "canister", beer = "canister", tin = "canister", spray = "canister" }
local VIEW = Text.set("виде форме образе роли стиле")
local ALIVE = Text.set("person beast winged fish bug")
-- mode: head — сам боец, and — второй такой же, with — при нём, wear — на нём, ride — под ним, made — из чего, on, inside, like, act — предмет действия
export type Part = { mode: string, en: string, head: string, looks: { string }, act: Act?, family: string?, hero: Heroes.Hero? }
export type Scene = { hero: Heroes.Hero?, job: string?, head: Part?, parts: { Part }, acts: { Act }, unknown: number, known: number, lead: string? }

local MODE: { [string]: string } = {}
for mode, list in {
	with = "с со with having has have had plus имеет имеющий имея", wear = "wearing wears dressed одет одета одетый одетая носит носящий наряжен наряжена", hold = "holding holds carrying carries держит держащий", inside = "в во in inside", on = "на on atop", ride = "верхом riding rides driving",
	made = "из made сделан сделана сделанный сделанная слеплен слеплена построен состоит", of = "of", cover = "покрыт покрытый покрытая покрыто покрыта обмотан обмотана обмотанный covered wrapped", full = "полный полная полон набит набитый набитая full filled stuffed", without = "без without no", by = "по", under = "под under", like = "как like похожий похожая похожее похож похожа resembling словно будто",
	instead = "вместо", drop = "от к о об за у через при против перед над для ради из-за at by for to from into against vs versus behind near around during after before versus про",
	clause = "каторый катоый которй каторая каторое который которая которое которые кто что that who which whose а но или but or когда если чтобы when if because while then потом and-then где",
} :: { [string]: string } do
	for w in list:gmatch("%S+") do
		MODE[w] = mode
	end
end
local ME = Text.set("я сам сама me myself i это")
local JOIN = Text.set("и and n да")
local NOT = Text.set("не not dont doesnt cant never никогда")
local SKIP = Text.set("downhill uphill sus курва блин капец ваще вообще nobody somebody someone everyone everything anybody свете nothing none anything idk lol lmao xd пупер ребята a an the my your his her its our their this that these those some any very really super so too quite im i am is are was were be been being it he she they we you me him them мой моя мое мои моего моей твой твоя твое его ее их наш наша свой своя свое свои своим своей своего этот эта это эти тот та то такой такая такое очень самый самая самое самые самого самой один одна одно я ты он она оно они мы вы мне меня тебя себя всё все весь вся всем всех всегда просто ну типа короче вот прям прямо как-бы бы же ли еще ещё уже пусть будет хочу сделай сделайте нарисуй создай придумай слепи дай мне будь есть был была было было бы жил want make create draw give please pls lets one someone something just only also can could will would should do does did get gets got all every каждый каждую любой там тут здесь мире world в-мире own named called name по-имени имени зовут named s t re ll ve d много раз время больше most more much many most ever of-all один-раз")
local COUNT: { [string]: string } = { one = "one", ["одним"] = "one", ["одной"] = "one", ["два"] = "two", ["две"] = "two", ["двумя"] = "two", ["три"] = "three", ["тремя"] = "three", ["четыре"] = "four", ["четырьмя"] = "four", ["пять"] = "five", ["пятью"] = "five", ["шесть"] = "six", ["восемь"] = "eight", ["восемью"] = "eight", ["семь"] = "seven", ["семью"] = "seven", ["шестью"] = "six", ["девять"] = "nine", ["девятью"] = "nine", ["десятью"] = "ten", ["трех"] = "three", ["двух"] = "two", seven = "seven", nine = "nine", ["7"] = "seven", ["9"] = "nine", ["десять"] = "ten", ["сто"] = "many", two = "two", three = "three", four = "four", five = "five", six = "six", eight = "eight", ten = "ten", ["2"] = "two", ["3"] = "three", ["4"] = "four", ["5"] = "five", ["6"] = "six", ["8"] = "eight", ["10"] = "ten", ["100"] = "many" }
local SIZE = Text.set("размером ростом величиной размера size sized")
-- места: сами не лепятся, но дают вид
local PLACES: { [string]: string } = { space = "space", hell = "hellish", heaven = "heavenly", ocean = "sea", sea = "sea", jungle = "jungle", desert = "desert", forest = "forest", swamp = "swamp", future = "futuristic", planet = "alien", underground = "cave", cave = "cave", galaxy = "galactic", graveyard = "graveyard", north = "arctic" }
local VOID = Text.set("game movie film cartoon series anime internet school city village world universe river lake street country shop store life night day morning evening past childhood life-size time year moment place side part kind type sort way lot bit look style image form shape version mode level name world")

local function last(en: string): string
	en = (en:gsub(" in an? .*$", ""):gsub(" with .*$", ""):gsub(" of .*$", ""):gsub(" and .*$", ""))
	return en:match("(%S+)$") or en
end
local function swap(en: string): string
	local w = last(en)
	local to = Swap.words[w]
	return if to then en:sub(1, #en - #w) .. to else en
end

function Scene.read(raw: { string }): Scene
	local ws: { string } = {}
	for k, w in raw do
		w = if Swap.slang[w] and not Heroes.at(raw, k) then Swap.slang[w] else w
		if w == "can" and CANS[raw[k - 1] or ""] then -- «trash can»: банка, а не «может»
			w = CANS[raw[k - 1]]
		end
		if Words.emoji[w] then
			for part in Words.emoji[w]:gmatch("[^-]+") do
				table.insert(ws, part)
			end
		else
			for part in w:gmatch("%S+") do
				table.insert(ws, part)
			end
		end
	end
	local out: Scene = { hero = nil, job = nil, head = nil, parts = {}, acts = {}, unknown = 0, known = 0, lead = nil }
	local mode: any, act: any = "head", nil
	local bits: { Bit }, ru, tail = {}, false, ""
	local loose: { string } = {} -- свойства без предмета
	local not_, size, many = false, false, false

	local function flush()
		local looks, nouns, trail = {}, {}, {}
		local own: { string } = {}
		for _, b in bits do
			if b.kind == "noun" and #nouns > 0 and (` {nouns[#nouns]} `):find(` {b.en} `, 1, true) then -- «робот трансформер», «гриб мухомор»: второе уже сказано
				continue
			elseif b.kind == "noun" and #nouns > 0 and #own == 0 and (` {b.en} `):find(` {last(nouns[#nouns])} `, 1, true) then
				nouns[#nouns] = b.en
			elseif b.kind == "noun" then
				table.insert(nouns, if #own > 0 and #nouns > 0 then `{table.concat(own, " ")} {b.en}` else b.en)
				if #nouns == 1 then
					looks = own
				end
				own = {}
			else
				table.insert(own, b.en)
			end
		end
		trail = own
		bits = {}
		local where, by, keep = mode, act, tail
		tail = ""
		if #nouns == 0 then
			if #trail > 0 then
				if size then
					return
				elseif where == "wear" or where == "inside" then -- «в чёрном»
					table.insert(out.parts, { mode = "wear", en = "clothes", head = "clothes", looks = trail, act = nil, family = "wear" })
				elseif where == "head" or where == "clause" or where == "with" or where == "and" or where == "act" then
					local to = if out.head then out.head.looks else loose
					for _, l in trail do
						table.insert(to, l)
					end
				end
			end
			return
		end
		if where == "act" and ru and #nouns > 1 and not out.head and not out.hero then -- «который стреляет лазерами робот»
			local who = table.remove(nouns) :: string
			out.head = { mode = "head", en = who, head = last(who), looks = loose, act = nil, family = Lang.family(last(who)) }
			loose = {}
		end
		for _, l in trail do
			table.insert(looks, l)
		end
		local en = ""
		if ru then
			for k = math.min(#nouns, 3), 1, -1 do
				en ..= (if en == "" then "" else " ") .. nouns[k]
			end
		else
			en = table.concat(nouns, " ", math.max(1, #nouns - 3))
		end
		local head = last(nouns[if ru then 1 else #nouns])
		local family = Lang.family(head)
		if size then
			size = false
			table.insert(if out.head then out.head.looks else loose, if family == "bug" or Text.set("mouse ant flea finger coin pea atom button")[head] then "tiny" else "giant")
			return
		end
		if head == "suit" and #nouns > 1 then -- «костюм банана»
			en, head = (en:gsub("suit$", "costume")), "costume"
		end
		en = swap(en) .. keep
		if POWERS[head] and (where == "with" or where == "act") then
			where = "power"
		elseif where == "made" and out.hero and (family == "tech" or family == "play" or head == "lamp") then -- «крипер из майнкрафта», «джинн из лампы»
			return
		elseif where == "made" then
			local place = PLACES[head]
			if place then
				table.insert(if out.head then out.head.looks else loose, place)
				return
			elseif en:match("%S bar$") then -- «из шоколада»
				en = en:sub(1, -5)
				head = last(en)
			elseif VOID[head] or family == "place" then
				return
			end
		elseif where == "inside" then
			if family == "wear" then
				where = "wear"
			elseif PLACES[head] then
				table.insert(if out.head then out.head.looks else loose, PLACES[head])
				return
			elseif VOID[head] or family == "place" then
				return
			end
		elseif where == "on" then
			if family == "ride" or family == "car" or family == "beast" or family == "winged" or family == "fish" then
				where = "ride"
			elseif family == "play" then
				where = "with"
			elseif head == "fire" then
				where = "cover"
				en = "flames"
			elseif VOID[head] or family == "place" then
				return
			end
		elseif where == "with" or where == "act" then
			if VOID[head] then
				return
			end
		elseif where == "without" then
			local bare: { [string]: string } = { hair = "bald", head = "headless", fur = "hairless", clothes = "bald" }
			if bare[head] then
				table.insert(if out.head then out.head.looks else loose, bare[head])
			end
			return
		elseif where == "instead" then -- «молнии вместо волос»
			local before = out.parts[#out.parts]
			if before and head ~= "eyes" and head ~= "eye" then
				before.en ..= ` instead of {en}`
			end
			return
		elseif where == "drop" and family == "body" and head ~= "body" and #out.parts > 0 and out.parts[#out.parts].mode == "with" and ws[#ws] == head then -- «snakes for hair»
			out.parts[#out.parts].en ..= ` instead of {en}`
			return
		elseif where == "drop" then
			return
		elseif where == "by" then -- «училка по математике»
			if out.head and family ~= "place" then
				out.head.en = `{en} {out.head.en}`
			end
			return
		end
		local part: Part = { mode = where, en = en, head = head, looks = looks, act = by, family = family }
		if where == "head" or where == "clause" then
			if out.head or out.hero then
				part.mode = if out.hero and not out.head and where == "head" then "as" else "with"
				table.insert(out.parts, part)
			else
				for _, l in loose do
					table.insert(part.looks, l)
				end
				loose = {}
				part.mode = "head"
				out.head = part
			end
		elseif where == "and" then
			if out.head then
				table.insert(out.parts, part)
			else
				part.mode = "head"
				out.head = part
			end
		else
			table.insert(out.parts, part)
		end
	end

	if #ws > 0 and #ws <= 2 and ME[ws[#ws]] and (#ws == 1 or ME[ws[1]]) then -- «я», «я сам»
		out.head = { mode = "head", en = "kid", head = "kid", looks = {}, act = nil, family = "person" }
		out.known = 1
		return out
	end
	local i = 1
	while i <= #ws do
		local w = ws[i]
		if (w == "в" or w == "во") and VIEW[ws[i + 1] or ""] then -- «в виде дракона»
			flush()
			mode, act = "like", nil
			i += 2
			continue
		end
		local found = Heroes.at(ws, i)
		if found and (found.size == 1 and (MODE[w] or SKIP[w])) then
			found = nil
		end
		if not found and not MODE[w] and not SKIP[w] and Text.len(w) >= 5 and not Lang.word(w) and not Meaning.verb(w) then
			local fixed = Heroes.mend(w)
			if fixed then
				local copy = table.clone(ws)
				copy[i] = fixed
				found = Heroes.at(copy, i)
			end
		end
		if found then
			out.known += 1
			ru = ru or not Text.latin(w)
			local first = not out.hero and not out.head and #bits == 0 or mode == "head" and not out.hero
			if found.hero and first then
				out.hero = found.hero
			elseif found.hero and (mode == "inside" or mode == "wear") then -- «в костюме бэтмена»: берём одежду из описания
				bits = {}
				table.insert(out.parts, { mode = "costume", en = (found.hero.form:gsub("^[^,]+, ", "", 1)), head = "costume", looks = {}, act = nil, family = "wear", hero = found.hero })
			elseif found.hero and out.hero and found.hero ~= out.hero and mode ~= "drop" then -- «халк и наруто»
				table.insert(out.parts, { mode = "mix", en = found.hero.form, head = "", looks = {}, act = nil, family = nil, hero = found.hero })
			elseif found.job then
				if out.head == nil and out.hero == nil and mode == "head" then
					if not (found.name and #bits > 0) then
						table.insert(bits, { kind = "noun", en = found.job })
						out.job = found.job
					end
				end
			end
			i += found.size
			continue
		end
		local a: any, sure = nil, false
		if not MODE[w] and not SKIP[w] and not (ws[i + 1] and Lang.pair(w, ws[i + 1])) then
			a, sure = Meaning.verb(w)
			if not a and not Text.latin(w) and not Lang.word(w) then
				for _, x in Meaning.heard(w) do
					if not a then
						a, sure = Meaning.verb(x)
					end
				end
			end
		end
		local noun = Lang.word(w)
		if a and not sure and Text.latin(w) then -- «dance», «punch»: глагол только после бойца
			local before = ws[i - 1]
			sure = before ~= nil and (MODE[before] == "clause" or before == "can" or before == "to" or JOIN[before] and #out.acts > 0) or w:sub(-1) == "s" and (#bits > 0 or out.hero ~= nil or out.head ~= nil) and mode == "head" and ws[i + 1] ~= nil and not (noun ~= nil and noun.kind == "thing" and Lang.family(w) ~= nil)
		end
		if a and sure and not Text.latin(w) and noun and noun.kind == "thing" and noun.en ~= "" and noun.en ~= w then
			sure = false -- «пила», «полёт»: предмет
		end
		if a and sure then
			local act_ = a :: Act
			out.known += 1
			if not_ then
				not_ = false
				i += 1
				continue
			end
			local next = ws[i + 1]
			if Text.latin(w) and (w:sub(-3) == "ing" or w:sub(-2) == "er") and #bits > 0 and bits[#bits].kind == "noun" and next and not MODE[next] and not SKIP[next] and not JOIN[next] and mode == "head" and not out.head and not ALIVE[Lang.family(bits[#bits].en) or ""] then
				local more = Lang.word(next) -- «fire breathing dragon»: огонь — это чем он дышит
				if more and more.kind == "thing" then
					bits[#bits] = { kind = "look", en = `{bits[#bits].en}-{w}` }
					table.insert(out.acts, act_)
					i += 1
					continue
				end
			end
			local adjective = if Text.latin(w) then (w:sub(-3) == "ing" or w:sub(-2) == "ed") and (#bits == 0 or bits[#bits].kind == "look") and (not out.head and not out.hero or mode ~= "head") and next ~= nil and not MODE[next] and not SKIP[next] else noun ~= nil and noun.kind == "look"
			table.insert(out.acts, act_)
			if adjective then -- «летающая корова», «dancing banana»
				table.insert(bits, { kind = "look", en = if noun and noun.kind == "look" then noun.en else w })
				i += 1
				continue
			end
			flush()
			mode, act = if act_.obj == "ride" then "ride" elseif act_.obj == "with" then "act" else "drop", act_
			i += 1
			continue
		end
		not_ = NOT[w] == true
		if not_ then
			i += 1
			continue
		end
		if SIZE[w] then
			flush()
			size, mode = true, "head"
			i += if ws[i + 1] == "с" or ws[i + 1] == "of" then 2 else 1
			continue
		end
		if w == "самый" or w == "самая" or w == "самое" then
			i += 1
			continue
		end
		local m: any = MODE[w]
		if m == "of" and #bits > 0 and bits[#bits].kind == "noun" then
			local k = i + 1
			while ws[k] and SKIP[ws[k]] do
				k += 1
			end
			local words: { string } = {}
			while ws[k] and #words < 3 and not MODE[ws[k]] and not JOIN[ws[k]] and not SKIP[ws[k]] do
				local b = Meaning.at(ws, k, false, MODE)
				if not b then
					break
				end
				table.insert(words, (b :: Bit).en)
				k += 1
			end
			if #words > 0 and not VOID[words[#words]] then
				if mode == "made" or ws[i - 1] == "made" then
					table.insert(out.parts, { mode = "made", en = table.concat(words, " "), head = words[#words], looks = {}, act = nil, family = nil })
				else
					tail = ` of {table.concat(words, " ")}`
				end
			end
			i = math.max(k, i + 1)
			continue
		elseif m and not (m == "of") then
			local next = ws[i + 1]
			if m == "made" and next and (next == "of" or next == "from" or next == "из") then
				i += 1
			elseif m == "like" and next == "на" then
				i += 1
			elseif (m == "cover" or m == "full") and next and (next == "in" or next == "with" or next == "of" or next == "в" or next == "с") then
				i += 1
			elseif m == "wear" and (next == "в" or next == "in" or next == "as" or next == "на") then
				i += 1
			end
			if (m == "on" or m == "inside") and mode == "act" and act and act.id == "play" and #bits == 0 then -- «играет на гитаре»
				i += 1
				continue
			elseif (m == "on" or m == "inside") and mode == "ride" and #bits == 0 then
				i += 1
				continue
			elseif m == "on" and act and act.obj == "drop" and #bits == 0 and mode == "drop" then
				mode = "on"
				i += 1
				continue
			end
			flush()
			mode, act = if m == "hold" then "with" else m, nil
			i += 1
			continue
		elseif m == "of" then
			i += 1
			continue
		end
		if JOIN[w] then
			flush()
			mode = if mode == "head" and out.head then "and" else mode
			i += 1
			continue
		end
		local n = COUNT[w]
		if SKIP[w] and not (n and mode ~= "head") then
			i += 1
			continue
		end
		if n then
			if mode ~= "head" and mode ~= "drop" or Text.latin(w) and ws[i + 1] ~= nil and ws[i + 1]:match("ed$") ~= nil then
				table.insert(bits, { kind = "look", en = n })
				many = n ~= "one" and not (Text.latin(w) and ws[i + 1] ~= nil and ws[i + 1]:match("ed$") ~= nil)
			end
			i += 1
			continue
		elseif w:match("^%d+$") then
			i += 1
			continue
		end
		local b, step = Meaning.at(ws, i, mode == "by" or #bits > 0 and bits[#bits].en:find("teacher", 1, true) ~= nil, MODE, (mode == "clause" or mode == "and" and ws[i + 1] == nil) and (out.head ~= nil or out.hero ~= nil))
		if b then
			ru = ru or not Text.latin(w)
			out.known += 1
			out.lead = out.lead or b.en
			if many and b.kind == "noun" then
				b.en, many = Meaning.many(b.en), false
			end
			if not (#bits > 0 and bits[#bits].en == b.en) then
				table.insert(bits, b)
			end
		else
			out.unknown += 1
		end
		i += step
	end
	flush()
	if not out.head and not out.hero and ME[ws[1] or ""] and ws[1] ~= "это" and ws[1] ~= "i" then -- «я в детстве»
		out.head = { mode = "head", en = "kid", head = "kid", looks = {}, act = nil, family = "person" }
		out.known += 1
	end
	if #loose > 0 then
		if out.head then
			for _, l in loose do
				table.insert(out.head.looks, l)
			end
		else
			table.insert(out.parts, 1, { mode = "looks", en = "", head = "", looks = loose, act = nil, family = nil })
		end
	end
	return out
end

return Scene
