--!strict
-- Паспорт бойца: что лепить генератору, как боец ходит, какое у него лицо и чем бьёт. Договор — docs/DREAM.md.
-- Разбор слов — core/Scene. Одинаковые слова дают один и тот же паспорт на сервере и у игрока.
local Cues = require("../data/LangCues") :: any
local Lang = require("./Lang")
local Looks = require("../data/LangLooks") :: any
local Rng = require("./Rng")
local Scene = require("./Scene")
local Text = require("./Text")

export type Passport = { key: string, kind: string, form: string, way: string, face: string, power: string, size: string, hero: string?, sure: boolean }
local Passport = {}

Passport.WAYS = { "brute", "acrobat", "ninja", "boxer", "rubber", "machine", "guard", "royal", "spooky", "mage", "cute", "goof", "coward", "prowl", "flyer" }
Passport.FACES = { "hero", "sly", "coward", "cowl", "mask", "visor", "rage", "cheeky", "beast", "cute", "grim", "spooky", "own" }
Passport.POWERS = { "web", "stretch", "lightning", "fire", "ice", "smash", "shadow", "beam", "magic", "claws", "sound", "poison", "food", "wind", "tech", "clones" }
Passport.SIZES = { "small", "normal", "big", "huge" }
Passport.LIMIT = 400

local set = Text.set
local BLANK = ", blank face without eyes and mouth"
local FLAT = ", big flat facets, clean flat painted colors"
local TAIL: { [string]: string } = {
	person = `{BLANK}, standing upright in T-pose, low poly cartoon game character{FLAT}`,
	beast = `, standing on four legs{BLANK}, low poly cartoon game creature{FLAT}`,
	fish = `{BLANK}, low poly cartoon game creature{FLAT}`,
	-- рыбе, жуку и тому, кто верхом, глаза генератор рисует, как ни проси (3 из 3): не спорим, лицо у них своё
	whole = `, low poly cartoon game creature{FLAT}`,
	winged = `, big spread wings{BLANK}, low poly cartoon game creature{FLAT}`,
	car = `, four big wheels, low poly cartoon game vehicle{FLAT}`,
	thing = `, low poly cartoon game prop{FLAT}`,
}
-- Прокачка только добавляет: слова игрока на любом поколении те же
local DETAIL: { [string]: { string } } = {
	person = { "neat layered outfit", "detailed outfit with seams, belts and pockets", "detailed armor plates and glowing trim", "ornate armor plates, glowing trim and crystals" },
	beast = { "neat fur and scale shapes", "detailed fur and scale shapes, chest armor", "detailed armor plates and glowing trim", "ornate armor plates, glowing trim and crystals" },
	winged = { "neat feather and scale shapes", "detailed layered wings, chest armor", "detailed armor plates and glowing trim", "ornate armor plates, glowing trim and crystals" },
	car = { "neat panels and lamps", "detailed panels, bumpers and pipes", "detailed armor plates and glowing trim", "ornate armor plates, glowing trim and crystals" },
	thing = { "neat extra details", "detailed surface with metal bands", "detailed surface and glowing trim", "ornate surface, glowing trim and crystals" },
}
local function detail(kind: string, level: number): string
	local step = if level >= 8 then 4 elseif level >= 5 then 3 elseif level >= 3 then 2 elseif level >= 2 then 1 else 0
	return if step == 0 then "" else `, {DETAIL[kind][step]}`
end

local ways: { [string]: string }, faces: { [string]: string }, powers: { [string]: string } = {}, {}, {}
for from, to in { [Cues.way] = ways, [Cues.face] = faces, [Cues.power] = powers } do
	for id, words in from :: any do
		for w in (words :: string):gmatch("%S+") do
			local key = (w:gsub("_", " "))
			to[key] = to[key] or id
		end
	end
end
local facial, legs, heroic = set(Cues.facial), set(Cues.legs), set(Cues.heroic)
local sizes: { [string]: string } = {}
for _, s in { "small", "big", "huge" } do
	for w in Cues[s]:gmatch("%S+") do
		sizes[(w:gsub("_", " "))] = s
	end
end

-- что говорят слова: сперва фраза целиком, потом по словам с конца
local function cue(map: { [string]: string }, en: string): string?
	if map[en] then
		return map[en]
	end
	local ws = en:split(" ")
	for k = #ws, 1, -1 do
		for _, w in Lang.lemmas(ws[k]) do
			if map[w] then
				return map[w]
			end
		end
	end
	return nil
end

-- существа, чья порода уточняет зверя, а не ставит его на ноги: «зомби корова», «робот собака»
local RAW = set("robot cyborg android zombie vampire ghost skeleton mutant monster alien demon devil angel spirit mech droid golem mummy imp beast creature baby kid giant king queen boss toy doll statue mom dad mother father titan")
local PEOPLE = set("clothes suit tuxedo dress pants jeans shorts skirt boots sneakers shoes hoodie jacket shirt t-shirt sweater uniform overalls costume armor kimono robe coat tracksuit pajamas spacesuit gloves vest bathrobe slippers socks tights leggings blouse underpants heels")

local function pick(list: { any }, seed: number): any
	return list[seed % #list + 1]
end
local function mix(seed: number, n: number): number
	return bit32.rshift(Rng.imul(bit32.bxor(seed, n * 7919), 2654435761), 7)
end

local function join(looks: { string }, en: string): string
	local out, was = {}, {}
	for _, l in looks do
		if not was[l] and not facial[l] and not (" " .. en .. " "):find(` {l} `, 1, true) then
			was[l] = true
			table.insert(out, l)
		end
	end
	table.insert(out, en)
	return table.concat(out, " ")
end

local GUNS = set("rocket launcher gun rifle pistol blaster cannon sword katana saber axe hammer sledgehammer mace club spear trident scythe bow arrow crossbow shield bat staff chainsaw saw shovel rake broom mop guitar umbrella knife dagger flamethrower crossbow whip stick drill fork spoon pan plunger mallet surfboard skateboard balalaika")
local function a(en: string): string
	local w = (en:gsub(" of .*$", ""):gsub(" with .*$", ""))
	return if w:match("[^su]s$") or en:match("^two ") then en elseif en:match("^[aeiou]") then "an " .. en else "a " .. en
end
-- одна часть словами; nil — на лепке это лишнее
local function say(p: Scene.Part, kind: string): string?
	local en, head = p.en, p.head
	if facial[head] and kind ~= "thing" and kind ~= "car" or legs[head] and (kind == "thing" or kind == "car") then
		return nil
	end
	local full = join(p.looks, en)
	if en == "fire" and (p.mode == "with" or p.mode == "wear") then
		return "with big orange flames around it"
	end
	if head == "wings" and kind == "winged" then
		return `with big spread {full}`
	elseif p.mode == "wear" then
		return `wearing {full}`
	elseif p.mode == "costume" then
		return `wearing costume: {en}`
	elseif p.mode == "ride" then
		return `{if p.family == "car" then "driving" else "riding"} {a(full)}`
	elseif p.mode == "power" or p.mode == "mix" then
		return nil
	elseif p.mode == "cover" then
		return `covered with {full}`
	elseif p.mode == "full" then
		return `full of {full}`
	elseif p.mode == "as" then
		return if p.family == "person" then `dressed as {a(full)}` elseif kind == "person" then `wearing {a(full)} costume` else `with {full}`
	elseif p.mode == "made" then
		return `made of {full}`
	elseif p.mode == "inside" then
		return `inside {a(full)}`
	elseif p.mode == "under" then
		return `under {a(full)}`
	elseif p.mode == "on" then
		return `on {a(full)}`
	elseif p.mode == "like" then
		return if kind == "person" then `wearing {full} costume` else `shaped like {full}`
	elseif p.mode == "and" then
		return `together with {full}`
	elseif p.mode == "act" then
		if p.family == "body" then
			return `with {full}`
		elseif p.act and (p.act.id == "throw" or p.act.id == "shoot" or p.act.id == "spit") then
			local what = if en == "ice" then "ice chunks" elseif en == "fire" then "flames" else full
			return `with {what} {if kind == "person" then "on the shoulders" elseif kind == "thing" or kind == "car" then "sticking out of it" else "on the back"}`
		end
		return `with {full}`
	elseif p.family == "wear" then
		return `wearing {full}`
	elseif GUNS[head] and kind ~= "thing" then
		return `with {full} on the back`
	end
	return `with {full}`
end

local limb = set("leg legs foot feet arm arms hand hands paw paws")
local function kindOf(s: Scene.Scene): string
	local h = s.head
	if not h then
		return "person"
	end
	local en = h.en:gsub(" of .*$", "")
	local known = Looks.kinds[en] or Looks.kinds[`{h.looks[#h.looks] or ""} {en}`]
	if known then
		return known
	end
	local limbs, wings = false, false
	for _, p in s.parts do
		limbs = limbs or limb[p.head] == true
		wings = wings or p.head == "wings"
	end
	local family = Lang.family(h.head) or (if en:find("bird$") then "winged" else nil)
	local person, animal = false, nil :: string?
	for w in en:gmatch("%S+") do
		local f = Lang.family(w)
		if f == "person" and not RAW[w] then
			person = true
		elseif f == "beast" or f == "winged" or f == "fish" or f == "bug" then
			animal = f
		end
	end
	if family == "person" then
		return if RAW[h.head] and animal and not person then animal else "person"
	elseif family == "beast" or family == "winged" or family == "fish" or family == "bug" then
		if person then
			return "person"
		end
		for _, p in s.parts do
			if PEOPLE[p.head] and (p.mode == "wear" or p.mode == "with" or p.mode == "costume") then
				return "person"
			end
		end
		for _, l in h.looks do
			wings = wings or l == "winged" or l == "flying"
		end
		return if wings and family == "beast" then "winged" elseif limbs and (family == "fish" or family == "bug") then "person" else family
	elseif limbs then -- «холодильник с лапками»: ходит сам
		return "person"
	elseif family == "car" then
		return "car"
	end
	return "thing"
end

local POOL: { [string]: { string } } = {
	person = { "acrobat", "boxer", "ninja", "guard", "goof", "brute", "royal", "mage" }, beast = { "prowl", "brute", "goof", "acrobat", "cute", "boxer" }, winged = { "flyer", "flyer", "prowl", "mage" },
	fish = { "rubber", "prowl", "acrobat", "goof" }, bug = { "prowl", "spooky", "ninja", "goof" }, car = { "machine", "brute", "ninja", "goof" }, thing = { "goof", "guard", "cute", "rubber", "brute", "spooky", "boxer", "acrobat", "mage", "coward", "royal" },
}
local FACE: { [string]: { string } } = {
	person = { "hero", "cheeky", "sly", "grim", "rage" }, beast = { "beast", "cute", "sly", "cheeky", "rage" }, winged = { "beast", "rage", "sly", "grim" }, fish = { "beast", "cheeky", "grim", "cute" }, bug = { "beast", "spooky", "rage", "sly" },
	car = { "rage", "hero", "cheeky", "grim" }, thing = { "cheeky", "rage", "cute", "grim", "sly", "coward", "hero", "spooky" },
}
local FORCE: { [string]: { string } } = {
	person = { "smash", "wind", "clones", "sound", "beam", "lightning", "shadow", "magic" }, beast = { "claws", "sound", "smash", "wind" }, winged = { "wind", "fire", "claws", "sound" }, fish = { "ice", "stretch", "sound", "smash" }, bug = { "poison", "web", "clones", "claws" },
	car = { "wind", "smash", "fire", "tech" }, thing = { "smash", "clones", "sound", "stretch", "wind", "magic", "beam", "lightning", "shadow" },
}

-- одежда по занятию: «teacher lady» раньше, чем «lady»
local function dress(en: string): { string }?
	return Looks.outfits[en:match("(%S+ %S+)$") or ""] or Looks.outfits[en:match("(%S+)$") or ""]
end
-- «человек акула», «банан мен»: сам по себе вид, пиджак и причёска ни к чему
local function strange(en: string): boolean
	for w in en:gmatch("%S+") do
		local f = Lang.family(w)
		if f and f ~= "person" and f ~= "place" and f ~= "tech" then
			return true
		end
	end
	return false
end

function Passport.make(text: string, level: number?): Passport
	local lvl = math.clamp(level or 1, 1, 10)
	local ws = Text.tokens(text)
	local s = Scene.read(ws)
	local seed = Rng.hash(table.concat(ws, " "))
	local hero = s.hero
	local head: Scene.Part? = s.head
	local looks: { string } = {} -- свойства бойца
	for _, p in s.parts do
		if p.mode == "looks" then
			for _, l in p.looks do
				table.insert(looks, l)
			end
		end
	end
	local sure = hero ~= nil or head ~= nil or #looks > 0 or #s.acts > 0 or #s.parts > 0
	local family: string
	local body: string
	if hero then
		family = hero.kind
		local form = hero.form
		local all = table.clone(looks)
		if head then -- «наруто повар»
			table.insert(s.parts, 1, { mode = "as", en = head.en, head = head.head, looks = head.looks, act = nil, family = head.family })
		end
		local words: { string } = {}
		for _, l in all do
			if Looks.colors[l] then -- «красный пикачу»: главный цвет героя становится новым
				form = Passport.paint(form, l)
			else
				if l == "fat" or l == "chubby" or l == "muscular" or l == "wide" then -- «толстый паук»: худым он уже не будет
					form = (form:gsub("%f[%a]slim ", ""):gsub("%f[%a]thin ", ""):gsub("%f[%a]skinny ", ""))
				end
				table.insert(words, l)
			end
		end
		body = join(words, form)
	else
		if not head then
			local bold = false
			for _, l in looks do
				bold = bold or heroic[l] == true or facial[l] == true
			end
			local hidden = false
			for _, p in s.parts do
				hidden = hidden or p.mode ~= "looks"
			end
			local en = if bold or #s.acts > 0 then "superhero" elseif sure and (hidden or #looks > 0) then "creature" else pick(Looks.strangers, seed)
			local made: Scene.Part = { mode = "head", en = en, head = if sure then en else "creature", looks = looks, act = nil, family = "person" }
			head, s.head = made, made
		end
		family = kindOf(s)
		body = join((head :: Scene.Part).looks, (head :: Scene.Part).en)
	end
	for _, p in s.parts do
		if hero and family == "beast" and p.head == "wings" then -- «пикачу с крыльями»
			family = "winged"
		end
	end
	local kind = if family == "fish" or family == "bug" then "thing" else family
	local h: any = head
	local tail = TAIL[if family == "bug" or family == "fish" then "whole" else family]
	if hero and family == "beast" then
		tail = TAIL.fish
	end
	for _, p in s.parts do
		if family == "winged" and p.head == "wings" then
			tail = (tail:gsub(", big spread wings", ""))
		end
	end

	local said: { string } = {}
	local rides = false
	for _, p in s.parts do
		if p.mode ~= "looks" then
			local line = say(p, kind)
			local place = if p.mode == "on" and p.family == "body" then p.head else nil
			if place and #said > 0 then -- «с ведром на голове»
				said[#said] = (said[#said]:gsub(" on the %a+$", "")) .. ` on the {place}`
			elseif hero and p.mode ~= "ride" and #p.looks == 0 and (" " .. hero.form):find(` {p.head}[ ,]`) then -- «кентавр с луком»: лук уже в описании
				continue
			elseif line and not (p.mode == "with" and (" " .. body):find(" " .. p.head .. "ed ", 1, true)) then -- «бородатый с бородой»
				rides = rides or p.mode == "ride"
				table.insert(said, line)
			end
		end
	end
	for _, a in s.acts do
		if a.look and not table.find(said, a.look) then
			table.insert(said, a.look)
		end
	end
	-- «мальчик», «учитель»: вида не назвали — одеваем, чтобы не все были на одно лицо
	if not hero and kind == "person" and h and #said == 0 and not (Looks.plain[h.head] and strange(h.en)) and (Looks.plain[h.head] or dress(h.en)) then
		table.insert(said, if dress(h.en) then pick(dress(h.en) :: any, mix(seed, 1)) else `{pick(Looks.hair, mix(seed, 1))}, {pick(Looks.tops, mix(seed, 2))}, {pick(Looks.bottoms, mix(seed, 3))}`)
	end
	if kind == "thing" and rides then
		tail = if family == "thing" then `{BLANK}{TAIL.thing}` else TAIL.whole
	elseif rides and kind ~= "car" then
		kind = "thing" -- вместе с тем, на чём сидит, это одно тело
		tail = TAIL.whole
	end
	local more = detail(if tail == TAIL.whole then "beast" else kind, lvl)
	local room = Passport.LIMIT - #tail - #more
	local form = body
	if #form > room then
		form = (form:sub(1, room):gsub("%s*%S*$", ""))
	end
	for _, line in said do
		if #form + #line + 2 <= room then
			form ..= ", " .. line
		end
	end
	form ..= more .. tail

	local function part(map: { [string]: string }, p: Scene.Part): string?
		local got: string? = map[p.en] or map[p.head] or (if p.mode == "power" then cue(map, p.en) else nil)
		for _, l in p.looks do
			got = got or map[l]
		end
		return got or (if p.head:match("s$") then map[p.head:sub(1, -2)] else nil)
	end
	-- повадка, лицо, сила: действие, потом свойства, вещи, сам боец; не сказано — от слов, у каждого своё
	local function find(map: { [string]: string }, field: string, things: boolean): string?
		if things then
			for _, p in s.parts do
				if p.mode == "act" or p.mode == "power" or p.mode == "with" and p.family ~= "wear" then
					local got = part(map, p)
					if got then
						return got
					end
				end
			end
		end
		for _, a in s.acts do
			local got = (a :: any)[field]
			if got then
				return got
			end
		end
		for _, l in if h and not hero then h.looks else looks do
			local got = cue(map, l)
			if got then
				return got
			end
		end
		if hero then
			return (hero :: any)[field]
		end
		for _, p in s.parts do
			if p.mode ~= "ride" and p.mode ~= "looks" and p.mode ~= "on" and (things or not Looks.guests[p.family or ""]) then
				local got = if p.hero then (p.hero :: any)[field] else part(map, p)
				if got then
					return got
				end
			end
		end
		if not h then
			return nil
		elseif RAW[h.head] then -- «пицца-монстр»: у монстров всё решает первое слово, иначе они одинаковы
			return cue(map, (h.en:gsub("%s*%S+$", ""))) or (if mix(seed, #field) % 2 == 0 then map[h.head] else nil)
		end
		return map[h.head] or cue(map, h.en)
	end
	local base = if POOL[family] then family else "thing"
	local way = find(ways, "way", false) or pick(POOL[base], mix(seed, 4))
	local face = find(faces, "face", false) or pick(FACE[base], mix(seed, 5))
	local power = find(powers, "power", true) or pick(FORCE[base], mix(seed, 6))
	for _, p in s.parts do
		if (kind == "thing" or kind == "car") and not rides and not hero and (p.head == "eyes" or p.head == "eye" or p.head == "face") then
			face = "own" -- лицо попросил сам игрок: оно уже на лепке
		end
	end
	if tail == TAIL.whole then
		face = "own"
	end
	if way == "flyer" and kind == "car" then
		way = "machine"
	end
	local size: string? = nil
	for _, l in if h and not hero then h.looks else looks do
		size = size or cue(sizes, l)
	end
	size = size or (if hero then hero.size elseif h then cue(sizes, h.head) else nil) or "normal"

	return {
		key = string.format("d%08x%02x", Rng.hash(form), #form % 256), kind = kind, form = form, way = way, face = face, power = power, size = size :: string,
		hero = if hero then hero.id else nil, sure = sure and (s.unknown == 0 or hero ~= nil or s.known > s.unknown),
	}
end

-- первый названный цвет героя → другой, везде, где он встречается
function Passport.paint(form: string, color: string): string
	local old: string? = nil
	for w in form:gmatch("%a+") do
		if Looks.colors[w] and not old and w ~= "white" and w ~= "black" then
			old = w
		end
	end
	if not old then
		return `{color} {form}`
	end
	for _, w in { "lemon", "dark", "light", "lime", "sky", "bright", "pale", "deep", "navy" } do
		form = (form:gsub(`{w} {old}%f[%A]`, old :: string))
	end
	return (form:gsub(`%f[%a]{old}%f[%A]`, color))
end

-- то, что видно всем: слов игрока здесь нет
function Passport.look(p: Passport): { dream: string, way: string, face: string, power: string, size: string }
	return { dream = p.key, way = p.way, face = p.face, power = p.power, size = p.size }
end

return Passport
