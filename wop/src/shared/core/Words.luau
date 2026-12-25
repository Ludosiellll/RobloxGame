--!strict
-- Поиск слова в словаре: точно, по началу, по списку других имён, с опечаткой и слитно. Что слово значит в промпте, решает Lexicon.
local Aliases = require("../data/Aliases")
local Nouns = require("../data/Nouns")
local Shots = require("../data/Shots")
local Text = require("./Text")
local Traits = require("../data/Traits")

export type Found = { noun: any?, trait: any?, item: any?, nv: number, tv: number, iv: number, more: { string }?, fixed: string?, unsure: boolean?, own: string? } -- v: насколько слово похоже; own — какая запись словаря дала тело; more — что ещё значит это имя; fixed — исправленное слово, unsure — догадка слабая, стоит переспросить
type Entry = { w: string, n: number, latin: boolean, slot: string, e: any, more: { string }?, code: { number }? }
local Words = {}

local latin, len = Text.latin, Text.len
local dict: { [string]: { Entry } } = {} -- слово или начало слова
local pairsOf: { [string]: { Entry } } = {} -- «ice-cream»
local heads: { [string]: boolean } = {}
local near: { [string]: { Entry } } = {} -- первая буква и длина: для опечаток
local byId: { [string]: any } = {}
local END: { [string]: boolean } = {}
Words.byId = byId

local function first(w: string): string
	return Text.cut(w, 1)
end
local function add(w: string, slot: string, e: any, more: { string }?)
	local isLatin = latin((w:gsub("%-", "")))
	local x: Entry = { w = w, n = len(w), latin = isLatin, slot = slot, e = e, more = more }
	local into = if w:find("-", 1, true) then pairsOf else dict
	into[w] = into[w] or {}
	table.insert(into[w], x)
	if into == pairsOf then
		heads[(w:match("^[^-]+")) :: string] = true
	elseif x.n >= 4 then
		local key = first(w) .. x.n
		near[key] = near[key] or {}
		table.insert(near[key], x)
	end
end

for _, e in Traits.ends do
	END[e] = true
end
local FLY = Text.set("throw shot swarm")
local function arm(a: any?, id: string) -- чем летит приём
	if a and FLY[a.kind] then
		a.thing = a.thing or Shots.by[`{id} {a.name}`] or Shots.by[a.name]
	end
end
for _, e in Nouns do
	for _, a in e.attacks do
		arm(a, e.id)
	end
	byId[e.id] = e
	add(e.id:gsub("ё", "е"), "noun", e)
	for _, s in e.stems do
		add(s, "noun", e)
	end
end
for _, t in Traits.all do
	arm(t.move, t.id)
	for _, s in t.stems do
		if s ~= "" then
			add(s, if t.slot == "item" then "item" else "trait", t)
		end
	end
end

-- окончания, которые можно снять: «драконами» → «дракон», «cats» → «cat»
local function forms(w: string): { string }
	local out = { w }
	if latin(w) then
		for k = 1, 3 do
			local s = w:sub(1, -k - 1)
			if #s >= (if k == 1 and w:sub(-1) == "s" then 2 else 3) and END[w:sub(-k)] then
				table.insert(out, s)
			end
		end
	else
		local n = len(w)
		for k = 1, math.min(5, n - 2) do
			local at = utf8.offset(w, n - k + 1) :: number
			if END[w:sub(at)] then
				table.insert(out, w:sub(1, at - 1))
			end
		end
	end
	return out
end
Words.forms = forms

local function put(f: Found, x: Entry, v: number)
	if x.slot == "noun" then
		if v > f.nv then
			f.noun, f.nv, f.more, f.own = x.e, v, x.more, x.w
		end
	elseif x.slot == "item" then
		if v > f.iv then
			f.item, f.iv = x.e, v
			if v > f.nv then
				f.more = x.more
			end
		end
	elseif v > f.tv then
		f.trait, f.tv = x.e, v
	end
end

local function empty(): Found
	return { nv = 0, tv = 0, iv = 0 }
end
local function found(f: Found): boolean
	return f.nv > 0 or f.tv > 0 or f.iv > 0
end

function Words.look(w: string, strict: boolean?): Found?
	local f = empty()
	for k, s in forms(w) do
		for _, x in dict[s] or {} do
			put(f, x, (if k == 1 then 100 else 50) + x.n)
		end
	end
	if not latin(w) and not strict then -- длинное русское начало подходит с любым концом
		local n = len(w)
		for k = 5, n - 1 do
			for _, x in dict[Text.cut(w, k)] or {} do
				put(f, x, k)
			end
		end
	end
	return if found(f) then f else nil
end

-- два или три слова подряд; вторым — сколько слов съедено
function Words.phrase(ws: { string }, i: number): (Found?, number)
	local headsOf = {}
	for _, s in forms(ws[i]) do
		if heads[s] then
			table.insert(headsOf, s)
		end
	end
	if #headsOf == 0 then
		return nil, 1
	end
	for size = 4, 2, -1 do
		if ws[i + size - 1] then
			local mid = ""
			for k = 1, size - 2 do
				mid ..= ws[i + k] .. "-"
			end
			for _, h in headsOf do
				for _, t in forms(ws[i + size - 1]) do
					local list = pairsOf[h .. "-" .. mid .. t]
					if list then
						local f = empty()
						for _, x in list do
							put(f, x, 200 + x.n)
						end
						return f, size
					end
				end
			end
		end
	end
	return nil, 1
end

-- другие имена: «pikachu» → мышь, электрическая, жёлтая
for line in Aliases.text:gmatch("[^\n]+") do
	local to, list = line:match("^(.-): (.+)$")
	local parts = (to :: string):split(" ")
	local head = byId[parts[1]]
	local slot, e = "noun", head
	if not head then
		local f = Words.look((parts[1]:gsub("ё", "е"))) or error(`Aliases: нет слова {parts[1]}`)
		if f.trait and f.tv >= f.nv then
			slot, e = "trait", f.trait
		else
			e = f.noun
		end
	end
	table.remove(parts, 1)
	for w in (list :: string):gmatch("%S+") do
		add(w, slot, e, if #parts > 0 then parts else nil)
	end
end
-- «longsword» — тоже меч: если у тела есть своя вещь, другое имя тела годится и для вещи
for _, list in { dict, pairsOf } do
	for _, group in list do
		local noun: Entry?, item = nil, false
		for _, x in group do
			noun = if x.slot == "noun" then x else noun
			item = item or x.slot == "item"
		end
		local own = if noun and not item then dict[(noun.e.id:gsub("ё", "е"))] else nil
		for _, x in own or {} do
			if x.slot == "item" and noun then
				table.insert(group, { w = noun.w, n = noun.n, latin = noun.latin, slot = "item", e = x.e, more = noun.more })
				break
			end
		end
	end
end
local emoji: { [string]: string } = {}
do
	local was: string? = nil
	for w in Aliases.emoji:gmatch("%S+") do
		if was then
			emoji[was] = w
			was = nil
		else
			was = w
		end
	end
end
Words.emoji = emoji

local function letters(s: string): { number }
	local out = {}
	for _, c in utf8.codes(s) do
		table.insert(out, c)
	end
	return out
end
-- отличаются на одну букву или на перестановку соседних
local function close(a: { number }, b: { number }): boolean
	local an, bn = #a, #b
	local i, j, d = 1, 1, 0
	while i <= an and j <= bn do
		if a[i] == b[j] then
			i += 1
			j += 1
			continue
		end
		d += 1
		if d > 1 then
			return false
		end
		if an > bn then
			i += 1
		elseif an < bn then
			j += 1
		elseif i < an and a[i + 1] == b[j] and a[i] == b[j + 1] then
			i += 2
			j += 2
		else
			i += 1
			j += 1
		end
	end
	return d + (an - i + 1) + (bn - j + 1) <= 1
end

-- Как слово звучит: «диназавр», «рыцырь», «агонь» пишут на слух. Одинаково звучат — одно слово.
local SOUND: { [string]: string } = { ["о"] = "а", ["е"] = "и", ["э"] = "и", ["ы"] = "и", ["й"] = "и", ["ъ"] = "", ["ь"] = "", ["д"] = "т", ["б"] = "п", ["в"] = "ф", ["г"] = "к", ["з"] = "с", ["щ"] = "ш", ["ю"] = "у", ["я"] = "а", c = "k", q = "k", z = "s", y = "i" }
local function sound(w: string): string
	if latin(w) then
		w = w:gsub("ph", "f"):gsub("ck", "k"):gsub("x", "ks"):gsub("ee", "i"):gsub("ea", "i"):gsub("oo", "u")
	end
	local out, was = {}, ""
	for _, c in utf8.codes(w) do
		local x = SOUND[utf8.char(c)] or utf8.char(c)
		if x ~= was and x ~= "" then
			table.insert(out, x)
			was = x
		end
	end
	return table.concat(out)
end
type Heard = { x: Entry, code: { number } }
local heard: { [string]: Heard }, around: { [string]: { Heard } } = {}, {}
for w, list in dict do
	if len(w) >= 4 then
		local s = sound(w)
		local h: Heard = { x = list[1], code = letters(s) }
		if #h.code >= 4 then
			heard[s] = heard[s] or h
			local key = first(s) .. #h.code
			around[key] = around[key] or {}
			table.insert(around[key], h)
		end
	end
end

-- перепутана одна гласная: самая частая ошибка («shrak» — это shrek, а не shark)
local VOWEL: { [number]: boolean } = {}
for _, c in utf8.codes("aeiouyаеиоуыэюяё") do
	VOWEL[c] = true
end
local function vowel(a: { number }, b: { number }): boolean
	if #a ~= #b then
		return false
	end
	for k, c in a do
		if c ~= b[k] and not (VOWEL[c] and VOWEL[b[k]]) then
			return false
		end
	end
	return true
end

function Words.typo(w: string): Found?
	local best: Entry?, top, tail, unsure = nil, 0, "", false
	local rival: Entry?, second = nil, 0 -- другое слово, похожее почти так же: «shrak» — shark или shrek
	local all = forms(w)
	for _, s in all do
		local a = letters(s)
		if #a >= 5 or #a == 4 and s == w then
			for n = #a - 1, #a + 1 do
				for _, x in near[first(s) .. n] or {} do
					-- короткое слово прощаем только за перестановку и двойную букву
					local v = x.n + (if s == w then 0.5 else 0) + (if x.slot == "noun" then 0.2 else 0)
					if v + 1.6 > top and (#a > 4 or x.n == 4 and x.latin) then
						local b = x.code or letters(x.w)
						x.code = b
						if close(a, b) and (#a > 4 or Words.shuffle(a, b)) then
							local soft = vowel(a, b)
							v += if soft then 0.6 else 0
							if best and x.e ~= best.e and math.min(v, top) > second then
								rival, second = if v > top then best else x, math.min(v, top)
							end
							if v > top then
								best, top, tail, unsure = x, v, w:sub(#s + 1), x.n <= 5 and not soft
							end
						end
					end
				end
			end
		end
	end
	unsure = unsure or rival ~= nil and best ~= nil and rival.e ~= best.e and top - second < 1
	for _, s in if best then {} else all do -- на слух
		local h = if len(s) >= 6 then heard[sound(s)] else nil
		if h and latin(s) == h.x.latin and h.x.n > top then
			best, top, tail, unsure = h.x, h.x.n, w:sub(#s + 1), h.x.n <= 5
		end
	end
	for _, s in if best then {} else all do -- на слух и с одной ошибкой: только длинные слова
		local key = sound(s)
		local a = letters(key)
		if #a >= 8 then
			for n = #a - 1, #a + 1 do
				for _, h in around[first(key) .. n] or {} do
					if h.x.n > top and #h.code >= 7 and latin(s) == h.x.latin and close(a, h.code) then
						best, top, tail, unsure = h.x, h.x.n, w:sub(#s + 1), true
					end
				end
			end
		end
	end
	if not best then
		return nil
	end
	local f = empty()
	for _, x in dict[best.w] do
		if x.slot == best.slot then
			put(f, x, 60 + x.n)
		end
	end
	f.fixed, f.unsure = best.w .. tail, unsure
	return f
end

function Words.shuffle(a: { number }, b: { number }): boolean
	local x, y = table.clone(a), table.clone(b)
	table.sort(x)
	table.sort(y)
	return table.concat(x, " ") == table.concat(y, " ")
end

-- «doggooo», «c4t», «firedragon», «котопёс»: другие написания того же слова или два слова слитно
function Words.mend(w: string): { string }?
	local s = w
	if latin(w) and w:find("%d") and w:find("%a") then
		s = w:gsub("%d", { ["0"] = "o", ["1"] = "i", ["3"] = "e", ["4"] = "a", ["5"] = "s", ["7"] = "t", ["8"] = "b" } :: any)
		if Words.look(s) then
			return { s }
		end
	end
	local a = letters(s)
	for keep = 3, 1, -1 do -- повторы букв: сначала до двух, потом только длинные до одной («doggooo» → «doggo»), потом все
		local out, run = {}, 0
		for k, c in a do
			run = if a[k - 1] == c then run + 1 else 1
			local long = run > 2 or a[k + 1] == c and (a[k + 2] == c or run == 2)
			if run <= (if keep == 3 then 2 elseif keep == 2 and not long then 2 else 1) then
				table.insert(out, utf8.char(c))
			end
		end
		local t = table.concat(out)
		if t ~= s and Words.look(t) then
			return { t }
		end
	end
	-- короткая половинка должна быть целым словом
	local function whole(part: string, f: Found?): boolean
		if len(part) == 3 and not latin(part) and END[part:sub((utf8.offset(part, 2)) :: number)] then -- «ментосом» — это не «мент» и «сом»
			return false
		end
		return f ~= nil and (len(part) > 4 or math.max(f.nv, f.tv, f.iv) >= 100)
	end
	local n = #a
	local best, top = nil, 0
	for k = 3, n - 3 do
		local at = utf8.offset(s, k + 1) :: number
		local l, r = s:sub(1, at - 1), s:sub(at)
		local x = Words.look(l, true)
		if x and math.max(x.nv, x.tv, x.iv) >= 100 or not latin(l) and x then
			local head = first(r) -- соединительная гласная: «кот-о-пёс». Наборы [ое] в Luau побайтные, поэтому снимаем целую букву
			for _, rest in { r, if head == "о" or head == "е" then r:sub(#head + 1) else "" } do
				local y = if len(rest) >= 3 then Words.look(rest, true) else nil
				if whole(rest, y) then
					local v = math.min(k, len(rest))
					if v > top then
						best, top = { l, rest }, v
					end
				end
			end
		end
	end
	return best
end

return Words
