--!strict
-- Из слов игрока — описание бойца. Кто главный, что при нём, из чего он, какой по характеру. Незнакомое слово не ломает: тело берётся из похожего.
local N = require("../data/Numbers")
local Lang = require("./Lang")
local Rng = require("./Rng")
local Rules = require("./Rules")
local Sculpt = require("./Sculpt")
local Shot = require("./Shot")
local Text = require("./Text")
local Titles = require("../data/Titles")
local Traits = require("../data/Traits")
local Words = require("./Words")

local latin = Text.latin
local Lexicon = {}
Lexicon.byId = Words.byId

export type Parsed = {
	main: any, second: any, secondWord: string?, secondLead: boolean, items: { any }, traits: { { t: any, prep: boolean } }, el: string?,
	en: boolean, known: number, typo: boolean, unknown: { string }, only: boolean, dual: any?, count: number?, heads: number?, eyes: number?, -- only: тело не названо, взято по признаку
	ammo: { w: string, thing: string?, noun: any?, el: string?, beam: any? }?, doubt: Doubt?, -- чем кидается
	mount: string?, pair: string?, me: boolean?, -- на ком едет; вещь, которых две; промпт про самого игрока
	exact: boolean, phrase: string?, -- понято ли главное слово точно; что лепить нейросети (docs/CONTRACT.md)
}
type Token = { fixed: string?, own: string?, src: string?, from: number?, to: number?, hurl: string?, ammo: string?, on: boolean?, prey: boolean?, pair: number?, more: { string }?, w: string, noun: any?, mod: any?, prep: boolean, lead: boolean, extra: boolean, nv: number, mv: number }

local PREP = Text.set("с со в во на из от под with in on of from wearing holding riding has have having using who that which whose carrying inside made un una con de который которая которое которые у about by at")
local HELD = Text.set("с со with holding wearing carrying has have having using")
local GIVES = Text.set("shoot throw spit rain summon clone cook steal sixseven") -- «стреляет бананами»; у остальных глаголов второе слово — жертва, облика не меняет
local HURLS = Text.set("throw shoot spit") -- «кидает X», «стреляет X»: летит X, сам боец от него не меняется
local ON, RIDES = Text.set("на on riding atop"), Text.set("ride drive")
local ME = Text.set("я me myself i im меня мной мне сам сама")
local LOOKS = Text.set("mat color size")
local STAY = Text.set("планет огон вода дом гор вулкан сердц лун солнц звезд пол собор замок дерев ёлк школ цвет") -- на них не ездят, там стоят
local FEARS = Text.set("боится боюсь боиться боялся боялась испугался испугалась пугается fears fear hates hate afraid scared frightened terrified ненавидит ненавижу избегает avoids") -- «боится мышей»: мышей при нём нет
local DREAD = Text.set("боятся fears fear afraid scared") -- «которого все боятся»
local EVERY = Text.set("все всё everyone everybody people")
local HATE = Text.set("ненавидит ненавижу hates hate избегает avoids")
local OF = Text.set("afraid scared frightened terrified")
local NOT = Text.set("без without no не not")
local FILL = Text.set("превратился превратилась стал стала da wit idk душу души soul souls reach reaches hold holds holding took take takes find finds found lose loses won left near far here where why how what about always never ever still even слишком худший худшая худшее которому которая который которое погоди патрул патруль маквин я меня мной мне сам сама im everyone everybody anyone anything everything всех всем всё всеми любого любую одного одной одним удара удар раза раз по против через при над перед s t my your his her its our their me i you it he she we they him them this these those some is are am was be been being can cant will would could should do does dont did very really so too just also but or as than like then when if not all every each other another only because the an a la el le los и а но да же ли бы вот это этот эта эти тот как так что чтобы мой моя мое мои моего мою твой твоя его ее их наш наша свой своя свою свои своим своими самый самая самое самые очень такой такая весь все всех есть был была будет может просто ну он она оно они где когда потому mr mrs ms dr called named name want wants make makes making made get gets put create draw please pls lets let go goes going type literally kinda named entire whole own up down out off over into onto through around behind between against vs versus thing things stuff kind sort битва битвы бой battle one 1 headed living alive ever literal один одна одно world мире мира most enemy enemies opponent rival foe him враг врага врагов врагу соперник соперника противника стань сделай become")

-- Слова промпта вместе с тем, что они значат
type Doubt = { word: string, fixed: string, what: any, noun: boolean }
local function tokens(text: string): ({ Token }, { string }, boolean, boolean, boolean, Doubt?, { string })
	local raw, ws = Text.tokens(text), {}
	local en = #raw > 0
	for _, w in raw do
		if Words.emoji[w] then
			for part in Words.emoji[w]:gmatch("[^-]+") do
				table.insert(ws, part)
			end
		else
			en = en and latin(w)
			table.insert(ws, w)
		end
	end
	local out: { Token }, unknown, typo = {}, {}, false
	local plain, pos = table.clone(ws), {} -- как написал игрок и где это слово стояло: исправления сдвигают ws
	for k in ws do
		pos[k] = k
	end
	local prep, held, skip, was, object, on, rides, me, prey = false, false, false, false, false, false, false, false, false
	local hurl: string? = nil
	local i, bodies = 1, 0
	local doubt: any = nil
	while i <= #ws do
		local w = ws[i]
		local ammo = if hurl and not prep then Shot.word(w) else nil
		if ammo then -- «ядрами», «камни»: этого среди тел и вещей нет, а кидать можно
			table.insert(out, { w = w, prep = false, lead = true, extra = false, nv = 0, mv = 0, hurl = hurl, ammo = ammo })
			hurl, object = nil, false
			i += 1
			continue
		end
		local f: Words.Found?, size = Words.phrase(ws, i)
		if not f then
			local all = EVERY[ws[i - 1] or ""] or EVERY[ws[i - 2] or ""] and ws[i - 1] == "is"
			if FEARS[w] or DREAD[w] then
				local char = if DREAD[w] and all then "scary" elseif skip then "brave" elseif HATE[w] then "angry" else "coward"
				table.insert(out, { w = w, mod = Traits.by[char], prep = false, lead = false, extra = false, nv = 0, mv = 100 })
				skip = not all and (not OF[w] or ws[i + 1] == "of") -- «scared cat» — кот, «scared of cats» — без котов
				i += 1
				continue
			elseif NOT[w] then
				skip = true
				i += 1
				continue
			elseif PREP[w] then
				local plays = ws[i - 1] ~= nil and (Text.starts(ws[i - 1], "игра") or Text.starts(ws[i - 1], "play")) -- «играет на барабане» — не едет на нём
				prep, was, held, on = true, true, HELD[w] == true or plays, not plays and (ON[w] == true or on and prep)
				i += 1
				continue
			elseif (w == "и" or w == "and" or w == "n") and was then
				prep = true
				i += 1
				continue
			elseif FILL[w] or Text.FREE[w] then
				me = me or ME[w] == true
				i += 1
				continue
			end
			f = Words.look(w)
			if not f then
				if w:match("^%d+$") then
					f = { nv = 0, iv = 0, tv = 100, trait = Traits.by.many } :: Words.Found
				else
					local fixed = if Text.len(w) >= 3 then Words.mend(w) else nil
					if fixed then
						ws[i] = fixed[1]
						if fixed[2] then
							table.insert(ws, i + 1, fixed[2])
							table.insert(pos, i + 1, pos[i])
						end
						continue
					end
					f = Words.typo(w)
					if f and f.fixed then -- «чилавек паук»: исправленное слово может начинать пару
						local typed = ws[i]
						ws[i] = f.fixed :: string
						if Words.phrase(ws, i) then
							typo = true
							continue
						end
						ws[i] = typed
					end
					typo = typo or f ~= nil
					if f and f.unsure and (f.nv > 0 or f.iv > 0) and not doubt then
						doubt = { word = w, fixed = f.fixed :: string, what = if f.nv >= f.iv then f.noun else f.item, noun = f.nv >= f.iv }
					end
				end
			end
		end
		local from = pos[i]
		i += size
		if not f then
			table.insert(unknown, w)
			prep = false
			continue
		end
		local mod, mv = f.trait, f.tv
		if f.item and (f.iv > mv or prep and f.iv >= mv - 60 and not (mod and mod.verb)) then
			mod, mv = f.item, f.iv
		end
		if skip then -- «без головы»: слово упомянуто, но на бойца не влияет
			skip = false
			continue
		end
		local noun, nv = f.noun, f.nv
		if noun and mod then -- точное слово важнее похожего начала
			if nv >= 100 and mv < 100 then
				mod = nil
			elseif mv >= 100 and nv < 100 then
				noun = nil
			elseif prep and held and noun and mod.slot == "color" then
				mod = nil
			end
		end
		local tk: Token = { fixed = f.fixed, own = if noun then f.own else nil, src = plain[from], from = from, to = pos[i - 1], more = if f.nv > 0 and not noun then nil else f.more, w = w, noun = noun, mod = mod, prep = prep, lead = object and bodies > 0 and not prep, extra = false, nv = nv, mv = mv }
		tk.on = prep and on or rides and tk.lead
		tk.prey = tk.lead and prey
		if hurl and not prep and (noun or mod and (not mod.verb or mod.id == "lasereyes") and not (mod.slot == "color" and mod.id ~= "rainbow" or mod.slot == "size" or mod.slot == "char" or mod.slot == "count")) then
			tk.hurl = hurl
			if noun or (mod :: any).slot == "item" then
				hurl = nil
			end
		end
		table.insert(out, tk)
		if noun and not prep and (not mod or mod.slot == "mat") then -- «cloud»: и тело, и материал
			bodies += 1
		end
		was = prep
		-- «with diamond sword»: предлог относится и к вещи после прилагательного
		prep = prep and (held or on) and mod ~= nil and mod.slot ~= "item" and (not noun or mod.slot == "mat" or mod.slot == "color" or mod.slot == "size") and not mod.verb and not mod.heads
		if mod and not noun and mod.verb then
			object, rides, prey = true, RIDES[mod.id] == true, GIVES[mod.id] == nil
			hurl = if HURLS[mod.id] and bodies > 0 then mod.id else nil
		elseif noun and object and bodies > 0 then
			object, rides = false, false
		end
	end
	return out, unknown, en, typo, me, doubt, plain
end

-- Тело, когда названы только признаки: «огненный», «из космоса», «золотой»
local BY_EL = { fire = "огон", water = "вода", ice = "снежинк", electric = "робот", nature = "дерев", metal = "голем", dark = "призрак", light = "солнц", poison = "слиз", wind = "торнадо" }
local BY_SLOT = { mat = "голем", char = "человек", move = "человек", size = "монстр", count = "человек", misc = "человек", color = "слиз", item = "человек" }
local BY_PLACE = { hell = "демон", heaven = "ангел", space = "пришелец", ocean = "рыб", jungle = "дерев", desert = "муми", north = "йети", school = "школьник", kitchen = "повар", dump = "мусор", future = "робот", past = "рыцар", dream = "облак", game = "нуб", city = "человек" }
local function stand(out: Parsed): any
	local x = out.traits[1] and out.traits[1].t or out.items[1]
	if not x then
		return nil
	end
	local by: any = Words.byId
	return if x.place then by[(BY_PLACE :: any)[x.place] or "человек"] elseif out.el and x.slot ~= "item" then by[(BY_EL :: any)[out.el]] elseif x.eyes or x.id == "angry" or x.id == "evil" or x.id == "scary" then by["монстр"] else by[(BY_SLOT :: any)[x.slot] or "человек"]
end

-- Точно ли слово игрока значит это тело. «saxophone» ведёт на барабан, «taxes» — на такси: не точно.
local function sure(k: Token): boolean
	if k.own and Lang.rough(k.own) then
		return false
	end
	local w = k.src or k.w
	if k.nv >= 100 and w == k.w or k.nv >= 200 then
		return true
	end
	local f = Lang.word(w)
	if not f then -- такого слова в языке нет: имя или опечатка
		return true
	end
	local same = if latin(w) then Lang.lemmas(w) else f.en:split(" ")
	for _, s in same do
		local g = Words.look(s)
		if g and g.noun == k.noun and g.nv >= 100 and not Lang.rough(g.own :: string) then
			return true
		end
	end
	return not latin(w) and w == k.w and not k.fixed and k.nv >= 50 -- «драконами»: снято только окончание
end

local function exact(out: Parsed, main: Token?, list: { Token }, at: Sculpt.Phrase?): boolean
	if out.only and not at then -- прозвище без своего тела: «gigachad»
		for _, k in list do
			if k.mv >= 100 and k.src and not Lang.word(k.src) and k.mod.slot ~= "count" then
				return true
			end
		end
	end
	if out.only or not out.main then
		return false
	elseif not main then
		return true -- сам игрок или едет верхом
	elseif not sure(main) or main.prep then
		return false
	end
	if at and at.thing then -- «dragon tooth»: дракон понятен, но назван зуб
		for _, k in list do
			if k.from and k.from <= at.at and at.at <= k.to :: number then
				if at.pair and k.from == k.to then -- «американские горки»: «горки» сами по себе — гора
					local en = at.pair:split(" ")
					local g = Words.phrase(en, 1) or Words.look(en[#en])
					return g ~= nil and g.noun == out.main and not Lang.rough(g.own :: string)
				end
				return if k.noun then sure(k) else not (k.mod and k.mod.slot == "item")
			end
		end
		return false
	end
	return true
end

function Lexicon.parse(text: string): Parsed
	local list, unknown, en, typo, me, doubt, typed = tokens(text)
	local out: Parsed = { exact = false, phrase = nil, doubt = doubt, main = nil, second = nil, secondWord = nil, secondLead = false, items = {}, traits = {}, el = nil, en = en, known = 0, typo = typo, unknown = unknown, only = false }
	-- слово с двумя смыслами («меч», «огонь») — тело, только если другого тела нет
	local solid, both = false, nil :: Token?
	for _, k in list do
		if not k.extra and k.noun and not k.prep and not k.lead then
			if not k.mod then
				solid = true
			elseif not both or en then
				both = k
			end
		end
	end
	for at, k in list do -- «с двумя мечами»: двое мечей, а не бойцов
		if k.mod and k.mod.count then
			local x = at + 1
			while list[x] and list[x].mod and not list[x].noun and LOOKS[list[x].mod.slot] do
				x += 1
			end
			local to = list[x]
			if to and to.mod and to.mod.slot == "item" then
				to.pair, k.lead = k.mod.count, true
			end
			k.lead = k.lead or k.prep
		end
	end
	local nouns: { Token } = {}
	local n = #list
	for at, k in list do -- list растёт: другие имена дописывают в конец свои признаки
		local body = k.noun and (not k.mod or not solid and k == both)
		if at <= n and k.more and (body and not (k.on and not STAY[(k.noun :: any).id]) or not k.noun) then
			for _, m in k.more do
				local g = Words.look(m)
				if g then
					local isBody = g.nv > math.max(g.tv, g.iv)
					table.insert(list, { w = m, noun = if isBody then g.noun else nil, mod = if isBody then nil else (g.trait or g.item), prep = isBody, lead = false, extra = true, nv = g.nv, mv = g.tv })
				end
			end
		end
		if k.hurl then -- брошенное: последнее слово точнее («алмазные мечи» — мечи)
			local mod = k.mod
			local ray = mod and (mod.id == "lasereyes" or mod.kit and mod.kit[1] == "blaster")
			if ray then
				out.ammo = { w = k.w, beam = Traits.by.lasereyes.move }
			else
				local thing = k.ammo or Shot.of(k.noun, if mod and mod.slot == "item" then mod else nil) or (if mod and mod.mat then Shot.word(mod.mat) else nil)
				local el = if thing == "fireball" then "fire" elseif thing or not mod then nil elseif mod.id == "rainbow" then "light" else mod.element
				if thing or el or k.noun then
					out.ammo = { w = k.w, thing = thing, noun = k.noun, el = el }
				end
			end
		elseif (body or k.noun and k.on) and k.on and not STAY[(k.noun :: any).id] then
			out.mount = out.mount or (k.noun :: any).id
		elseif body then
			table.insert(nouns, k)
		elseif k.mod then
			if k.mod.slot == "item" and k.on and k.mod.kit[1] == "broom" then
				out.mount = out.mount or "broom"
			elseif k.mod.slot == "item" then
				table.insert(out.items, k.mod)
				out.pair = out.pair or (if k.pair then k.mod.kit[1] else nil)
			elseif not (k.mod.count and k.lead) then
				table.insert(out.traits, { t = k.mod, prep = k.prep })
				if k.mod.element and not k.prep then
					out.el = out.el or k.mod.element
				end
				out.count = out.count or k.mod.count
			end
		end
		if not k.extra then
			out.known += 1
		end
	end
	local pool: { Token } = {}
	for _, k in nouns do
		if not k.prep and not k.lead then
			table.insert(pool, k)
		end
	end
	if #pool == 0 then
		pool = nouns
	end
	-- профессия уступает зверю и предмету; по-английски главное слово последнее, по-русски первое
	local main = pool[if en then #pool else 1]
	for k = 1, #pool do
		local x = pool[if en then #pool + 1 - k else k]
		-- «директор школы»: слово в родительном падеже главным не станет
		if not (x.noun :: any).role and (en or k == 1 or not (x.w:match("ы$") or x.w:match("и$") or x.w:match("ов$") or x.w:match("ев$") or x.w:match("ей$"))) then
			main = x
			break
		end
	end
	local self = me and (not main or (main.noun :: any).role == true)
	out.me = if self then true else nil
	if main then
		out.main, out.dual = main.noun, main.mod
	elseif me or out.mount and #unknown == 0 then
		out.main = Words.byId["человек"]
	elseif #unknown == 0 then
		out.main, out.only = stand(out), true
	end
	for _, x in out.traits do -- «трёхголовый дракон» — один дракон с тремя головами
		out.heads, out.eyes = out.heads or x.t.heads, out.eyes or x.t.eyes
	end
	local body: any = out.main
	if out.heads == 3 and body and body.id == "дракон" then -- «dragon with 3 heads»: тело с тремя шеями
		out.main = Words.byId["дракон-трёхголов"]
	end
	for _, k in nouns do
		if k ~= main and k.noun ~= out.main and not k.prey then
			out.second, out.secondWord, out.secondLead = k.noun, k.w, k.lead
			break
		end
	end
	local names: { [number]: boolean } = {} -- «shrek»: имя, а не опечатка в слове «shred»
	for _, k in list do -- «saxofone»: опечатку уже исправил словарь
		local w = if k.from then typed[k.from] else nil
		if w and not Lang.word(w) then
			local fixed = k.fixed or k.w
			local half = w:find(fixed, 1, true) ~= nil and Text.len(w) > Text.len(fixed) + 2 -- «dreamhouse»: в list только половина слова
			if k.from == k.to and fixed ~= w and not half and Lang.word(fixed) then
				typed[k.from :: number] = fixed
			elseif math.max(k.nv, k.mv) >= 100 then
				names[k.from :: number] = true
			end
		end
	end
	local sculpt = Sculpt.phrase(typed, names)
	out.phrase = if sculpt then sculpt.en else nil
	out.exact = exact(out, main, list, sculpt)
	return out
end

local JET: { [string]: { string } } = {
	fire = { "струя огня", "fire jet" }, water = { "струя воды", "water jet" }, ice = { "ледяная струя", "ice jet" }, electric = { "разряд", "lightning bolt" }, poison = { "струя яда", "poison jet" },
	light = { "луч света", "light beam" }, dark = { "луч тьмы", "dark beam" }, nature = { "зелёный луч", "nature beam" }, metal = { "железный залп", "metal blast" }, wind = { "порыв ветра", "wind blast" },
}
local EL_KIT: { [string]: string } = { fire = "flames", ice = "icicles", electric = "sparks", water = "bubbles", nature = "sprouts", metal = "plates", dark = "shadow", light = "halo", poison = "ooze", wind = "swirl" }
local SKINS, HAIR = { "#f0c9a0", "#e0a878", "#b57a4c", "#8a5636" }, { "#3a2418", "#6b3f1f", "#d9a441", "#2b2b33", "#a8402a" }
local function light(c: string): boolean
	local n = tonumber(c:sub(2), 16) :: number
	return bit32.rshift(n, 16) * 0.3 + bit32.band(bit32.rshift(n, 8), 255) * 0.59 + bit32.band(n, 255) * 0.11 > 150
end

local GLOW = Text.set("fire neon electric cosmos") -- светятся сами: краска на всё тело съела бы светотень

-- слова нет ни в каком словаре: существо, которого ещё не было, но у всех одинаковое
local function stranger(r: () -> number): any
	local function pick(a: { any }): any
		return a[math.floor(r() * #a) + 1]
	end
	local plan = pick({ "blob", "biped", "beast", "serpent", "bird", "dragon" })
	local colors = { pick({ "#d9573f", "#3f9b8e", "#e0a83a", "#7d5bb0", "#4d86d1", "#ff7fb0", "#5fae3f" }), pick({ "#fff1da", "#ffd23c", "#bfe8ff", "#ff9f5a" }), "#2b2b33" }
	local stats = { hp = 3 + r() * 6, power = 3 + r() * 6, speed = 3 + r() * 6, armor = 3 + r() * 6 }
	local attack = pick({ { name = "странный звук", en = "weird noise", kind = "beam" }, { name = "плевок", en = "spit", kind = "shot" }, { name = "прыжок", en = "jump", kind = "slam" }, { name = "малыши", en = "little ones", kind = "swarm" } })
	local top = pick({ "catears", "horns", "antenna", "feelers", "mohawk", "tuft", "roundears", "unihorn", "leaves", "bullhorns", "propeller", "longears" })
	local more = pick({ "quills", "shell", "glasses", "bigteeth", "cape", "fin", "spots", "tusks", "mustache", "shades" })
	return { plan = plan, colors = colors, stats = stats, attacks = { { name = "бодание", en = "headbutt", kind = "melee" }, attack }, kit = { top, more }, eyes = if r() < 0.25 then 3 else 2, tags = "monster" }
end

local function mark(tags: { [string]: boolean }, list: string)
	for t in list:gmatch("%S+") do
		tags[t] = true
	end
end

-- hint: слово словаря, которое подсказала нейросеть вместо незнакомого
function Lexicon.fromWords(text: string, hint: string?): any
	local p = Lexicon.parse(text)
	local ws = Text.tokens(text)
	local h = Rng.hash(table.concat(ws, " "))
	local known = p.main or if hint then Words.byId[hint] else nil
	local m, s = known or stranger(Rng.new(h)), p.second
	local f: any = {
		doubt = p.doubt, name = Text.trim(text), id = m.id, plan = m.plan, fly = m.fly == true, scale = m.scale or 1, wide = 1, neck = m.neck, nowings = m.nowings, body = m.body, eyes = p.eyes or m.eyes or 2, heads = p.heads or m.heads,
		element = m.element, colors = table.clone(m.colors), stats = table.clone(m.stats), attacks = m.attacks, stuff = m.stuff,
		guess = p.main == nil, typo = p.typo, unknown = p.unknown[1], count = p.count, tags = {}, moves = {}, plus = { hit = 0, guard = 0, dodge = 0 }, cost = 0,
	}
	if f.name == "" then
		f.name = "Нечто"
	end
	for _, w in ws do
		f.words = (f.words or 0) + if Text.FREE[w] then 0 else 1
	end
	mark(f.tags, m.tags)
	f.mount, f.pair, f.me = p.mount, p.pair, p.me
	if m.role then
		if m.mon then
			f.skin = m.colors[1]
		elseif light(m.colors[3]) then
			f.skin = if m.colors[3] == "#f0c9a0" then SKINS[bit32.rshift(h, 3) % 4 + 1] else m.colors[3]
			f.colors[3] = HAIR[bit32.rshift(h, 6) % 5 + 1]
		else
			f.skin = SKINS[bit32.rshift(h, 3) % 4 + 1]
		end
	end
	local given = {}
	local slots: { [string]: boolean } = {}
	-- вещь, материал и приём: каждый вид один раз усиливает один приказ
	local function boost(slot: string, order: string?, move: any?)
		if order and not slots[slot] then
			slots[slot] = true
			f.plus[order] += N.plus
			f.cost += N.plusCost
		end
		if order and move and not slots[order] then
			slots[order] = true
			table.insert(f.moves, { order = order, name = move.name, en = move.en, kind = move.kind, element = move.element, item = slot == "item", thing = move.thing, blink = move.blink })
		end
	end
	if f.pair == "sword" then
		f.pair = "katanas" -- пара клинков уже слеплена
	end
	for _, it in p.items do
		f.fly = f.fly or it.fly == true
		table.move(if f.pair == "katanas" and it.kit[1] == "sword" then { "katanas" } else it.kit, 1, #it.kit, #given + 1, given)
		mark(f.tags, it.tags)
		boost("item", it.order, it.move)
		f.gift = f.gift or (if it.move and Rules.FAR[it.move.kind] and it.order ~= "guard" then "volley" elseif it.order == "guard" then "cover" elseif it.move then "edge" elseif it.fly then "lift" else nil)
	end
	local painted, glow = false, false
	for _, x in p.traits do
		local t = x.t
		if t.mat and GLOW[t.mat] then -- «огненный рыцарь»: цвета рыцаря, а огонь — акцентом
			glow = true
			f.colors[3] = t.color or f.colors[3]
		elseif t.color and not x.prep and (not painted or t.slot == "color") then
			painted = true
			f.painted = f.painted or t.slot == "color"
			f.colors[1] = t.color
			if m.mon then
				f.skin = t.color
			end
		end
		f.colors[2] = t.color2 or f.colors[2]
		f.scale *= t.scale or 1
		f.wide *= t.wide or 1
		f.fly = f.fly or t.fly == true
		f.clear = f.clear or (if x.prep and p.items[1] then nil else t.clear)
		if not (x.prep and p.items[1]) then -- «с алмазным мечом»: алмазный меч, а не боец
			f.mat, f.stuff = f.mat or t.mat, if t.stuff and not f.mat then t.stuff else f.stuff
		end
		f.char, f.mood, f.lean = f.char or (t.lean and t.id), f.mood or t.mood, f.lean or t.lean
		f.place = f.place or t.place
		p.el = p.el or t.element
		table.move(t.kit, 1, #t.kit, #given + 1, given)
		mark(f.tags, t.tags)
		if t.slot == "mat" then
			boost("mat", t.order)
		elseif t.slot == "move" then
			local a = if HURLS[t.id] then p.ammo else nil
			if a and a.beam then
				boost("move", t.order, a.beam)
			elseif a and a.el and not a.thing then -- «стреляет огнём»: струя, а не вещь
				boost("move", t.order, { name = JET[a.el][1], en = JET[a.el][2], kind = "beam", element = a.el })
			elseif a then
				local own = a.w:find("ами$") or a.w:find("ями$") or a.w:find("ом$") or a.w:find("ем$") or a.w:find("ой$") or a.w:find("ей$") or a.w:find("ью$") or latin(a.w)
				local living = a.noun and not a.thing -- «кидает котов»: модели нет, летит сам зверёк
				boost("move", t.order, { name = if own then `залп {a.w}` else `кидает {a.w}`, en = `{a.w} volley`, kind = if living then "swarm" else "throw", element = a.el or a.noun and a.noun.element, thing = a.thing })
			elseif p.secondLead and Rules.FAR[t.move.kind] and p.secondWord then -- «готовит пиццу», «призывает котов»
				boost("move", t.order, { name = "залп " .. p.secondWord, en = p.secondWord .. " volley", kind = "throw", element = p.second.element, thing = Shot.of(p.second) })
			else
				boost("move", t.order, t.move)
			end
		elseif t.order then
			boost("item", t.order)
		end
	end
	if p.mount then -- едет верхом: метки для причин и свой приём, облик бойца не меняется
		local on = Words.byId[p.mount]
		if on then
			mark(f.tags, on.tags)
		end
		f.fly = f.fly or p.mount == "broom" or on ~= nil and on.fly == true
		boost("move", "dodge", { name = "наскок верхом", en = "ride-by", kind = "charge" })
	end
	if s then -- второе слово отдаёт вещи, приём и цвет: «кот робот», «торнадо из коров»
		for k, name in s.kit do
			if s.role or k <= 2 then
				table.insert(given, name)
			end
		end
		f.colors[2] = s.colors[1]
		local a = s.attacks[1]
		boost("move", "dodge", { name = a.name, en = a.en, kind = a.kind, element = a.element or s.element, thing = a.thing })
		f.element = f.element or s.element
		for key, v in f.stats do
			f.stats[key] = v * 0.65 + s.stats[key] * 0.35
		end
		f.fly = f.fly or s.fly == true and s.plan ~= "thing"
		mark(f.tags, s.tags)
	end
	if p.el then
		local paint = N.elements[p.el][2]
		if not painted and not glow then
			f.colors[if m.element and m.element ~= p.el then 1 else 2] = paint
		end
		f.element, f.turn = p.el, m.element ~= p.el
		if m.element ~= p.el or #m.kit == 0 then
			table.insert(given, 1, EL_KIT[p.el])
		end
	end
	for _, it in p.items do -- нрав вещи и предмета, если характера игрок не назвал
		f.mood, f.lean = f.mood or it.mood, f.lean or it.lean
	end
	f.mood, f.lean = f.mood or m.mood, f.lean or m.lean
	if not f.mood then
		f.mood = if f.tags.cute then "happy" elseif f.tags.sly then "sly" elseif f.tags.scary or f.tags.monster or f.tags.predator then "angry" else "calm"
	end
	local kit, seen = {}, {}
	local function wear(name: string?)
		if name and name ~= "" and not seen[name] and #kit < 7 then
			seen[name] = true
			table.insert(kit, name)
		end
	end
	wear(m.kit[1])
	for _, name in given do
		wear(name)
	end
	for k = 2, #m.kit do
		wear(m.kit[k])
	end
	f.kit = kit
	return f
end

-- Слово с опечаткой, в котором уверенности мало: спросить до боя. nil — всё ясно.
-- word — как написал игрок, fixed — что поставить вместо него, id — что это в словаре.
export type Ask = { word: string, fixed: string, id: string, ru: string, en: string }
function Lexicon.doubt(text: string): Ask?
	local d = Lexicon.parse(text).doubt
	if not d then
		return nil
	end
	local fixed, own, same = d.fixed, false, nil
	for _, s in d.what.stems do
		own = own or fixed:sub(1, #s) == s
		same = same or if latin(s) == latin(fixed) then s else nil
	end
	if not own then -- другое имя того же тела может быть чужим: называем своё
		local id = d.what.id
		fixed = if d.noun and not latin(fixed) then Titles[id] or id:gsub("%-", " ") else ((same or d.what.stems[1]):gsub("%-", " "))
	end
	return { word = d.word, fixed = fixed, id = d.what.id, ru = `Это {fixed}?`, en = `Is it {if fixed:find("^[aeiou]") then "an" else "a"} {fixed}?` }
end

-- понято ли хоть одно слово
function Lexicon.known(text: string): boolean
	local p = Lexicon.parse(text)
	return p.main ~= nil and not p.only or #p.items > 0 or #p.traits > 0 or p.el ~= nil
end

-- Дописка: что случится от этих слов. Одна и та же функция у поля ввода и у боя.
export type Patch = { kind: string, el: string?, mat: string?, kit: string?, body: string? }
function Lexicon.patch(text: string): Patch
	local p = Lexicon.parse(text)
	local out: Patch = { kind = "hat" }
	for _, w in Text.tokens(text) do
		for _, r in Traits.patches do
			for _, s in r.stems :: { string } do
				if out.kind == "hat" and Text.starts(w, s) and (Text.len(s) > 3 or Text.len(w) <= Text.len(s) + 3) then
					out.kind = r.kind
				end
			end
		end
	end
	out.el = p.el or Rules.elementOf(text)
	-- «меч», «iron»: и тело, и вещь; в дописке это вещь
	local dual = p.dual
	local item = p.items[1] or if dual and dual.slot == "item" then dual else nil
	local t = p.traits[1] and p.traits[1].t or if dual and dual.slot ~= "item" then dual else nil
	out.kit = item and item.kit[1]
	out.mat = t and t.mat
	for _, x in p.traits do
		out.mat = out.mat or x.t.mat
	end
	if out.kind ~= "hat" then
		return out
	end
	if item then
		out.kind = if item.fly then "speed" elseif item.order == "guard" and item.id ~= "корон" then "shield" elseif item.order and item.order ~= "guard" then "strike" else "hat"
	elseif p.main and not p.only and not dual then
		if out.el and p.main.tags:find("hot flame", 1, true) or p.main.id == "вода" then
			out.kind = "element"
		else
			out.kind, out.body = "help", p.main.id
		end
	elseif out.el and not (out.el == "metal" and t and t.slot == "mat") then
		out.kind = "element"
	elseif t then
		out.kind = if t.slot == "count" then "help" elseif t.slot == "mat" then "shield" elseif t.slot == "move" then "strike" elseif t.id == "tiny" or t.id == "fast" then "speed" elseif t.slot == "size" or t.slot == "char" then "grow" else "hat"
	end
	return out
end

return Lexicon
