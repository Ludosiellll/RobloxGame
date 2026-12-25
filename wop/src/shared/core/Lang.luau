--!strict
-- Обычные слова двух языков: есть ли такое слово, начальная форма, перевод на английский, опечатка. Что слово значит для бойца, знает Words.
-- Списки лежат строками по первой букве и разбираются, когда буква понадобилась: на старте игры это ничего не стоит.
local En = require("../data/LangEn") :: any
local Ru = require("../data/LangRu") :: any
local Kind = require("../data/LangKind") :: any
local Rough = require("../data/LangRough") :: any
local Text = require("./Text")

local Lang = {}
export type Word = { en: string, kind: string, thing: boolean?, trait: boolean? } -- kind: thing — предмет, idea — отвлечённое, look — видимое свойство (thing: и предмет тоже, «gold»), other — остальное (trait: прилагательное)

local ready: { [any]: { [string]: { [string]: string } } } = {}
local function shelf(list: any, w: string): { [string]: string }
	local c = Text.cut(w, 1)
	local shelves = ready[list] or {}
	ready[list] = shelves
	local s = shelves[c]
	if not s then
		s = {}
		local line: string = list[c] or ""
		for x in line:gmatch("%S+") do
			local a, b = x:match("^(.-)=(.+)$")
			if a and b then
				s[a] = (b:gsub("_", " "))
			else
				s[x] = x
			end
		end
		shelves[c] = s
	end
	return s
end
local function has(list: any, w: string): string?
	return if w == "" then nil else shelf(list, w)[w]
end

-- ведёт ли запись словаря на похожее тело, а не на своё («saxophone» — барабан)
function Lang.rough(own: string): boolean
	return has(Rough.rough, own) ~= nil
end

local ODD: { [string]: string } = { feet = "foot", teeth = "tooth", mice = "mouse", geese = "goose", men = "man", women = "woman", children = "child", people = "person", knives = "knife", wolves = "wolf", leaves = "leaf", loaves = "loaf", shelves = "shelf", scarves = "scarf", halves = "half", elves = "elf", dwarves = "dwarf", thieves = "thief" }
local function lemmas(w: string): { string }
	local out = { w }
	local function try(s: string)
		if #s >= 2 then
			table.insert(out, s)
		end
	end
	if ODD[w] then
		try(ODD[w])
	end
	if w:match("[^su]s$") then
		if w:match("ies$") then
			try(w:sub(1, -4) .. "y")
		end
		try(w:sub(1, -2))
		if w:match("es$") then
			try(w:sub(1, -3))
		end
	end
	return out
end
Lang.lemmas = lemmas
-- глагольные формы: предмета не дают, но слово в языке есть
local function verbs(w: string): boolean
	for _, e in { "ing", "ed", "er", "es", "s", "ly", "y" } do
		if #w > #e + 2 and w:sub(-#e) == e then
			local s = w:sub(1, -#e - 1)
			for _, x in { s, s .. "e", if s:sub(-1) == s:sub(-2, -2) then s:sub(1, -2) else s } do
				if has(En.thing, x) or has(En.idea, x) or has(En.other, x) or has(En.look, x) then
					return true
				end
			end
		end
	end
	return false
end

local function english(w: string): Word?
	if has(En.look, w) then
		return { en = w, kind = "look", thing = has(En.thing, w) ~= nil }
	end
	if has(En.trait, w) then
		return { en = w, kind = "other", trait = true }
	end
	for _, kind in { "thing", "idea" } do
		for _, s in lemmas(w) do
			if has(En[kind], s) then
				return { en = w, kind = kind }
			end
		end
	end
	return if has(En.other, w) or verbs(w) then { en = w, kind = "other" } else nil
end

-- род предмета по-английски: person, beast, winged, fish, bug, car, ride, wear, body, food, arm, play, tech, place, plant
local KINDS = { "person", "winged", "fish", "bug", "beast", "car", "ride", "wear", "body", "food", "arm", "play", "tech", "place", "plant" }
function Lang.family(en: string): string?
	for _, w in lemmas(en) do
		for _, k in KINDS do
			if has(Kind[k], w) then
				return k
			end
		end
	end
	return nil
end

local ENDS, LOOKS = {}, {}
for w in ("иями ями ами ией иям ием иях ая ое ые ой ей ею ою ем ом ам ям ах ях ов ев ью ия ию ии ие а я ы и о е у ю ь й"):gmatch("%S+") do
	table.insert(ENDS, w)
end
for w in ("ьими ьего ьему ьей ьим ьих ья ье ьи ью ыми ими ого его ому ему ый ий ой ая яя ое ее ые ие ым им ых их ую юю ой ей ом ем"):gmatch("%S+") do
	table.insert(LOOKS, w)
end
-- основы русского слова: само, потом без окончаний
local function stems(w: string, ends: { string }, all: boolean): { string }
	local out = if all then { w } else {}
	for _, e in ends do
		if #w > #e + 3 and w:sub(-#e) == e then
			table.insert(out, w:sub(1, -#e - 1))
		end
	end
	return out
end
Lang.stems = function(w: string): { string }
	return stems(w, ENDS, true)
end

local TAILS = { "", "а", "я", "ь", "о", "е", "й", "ы", "и", "ие", "ия" }
local SMALL = { { "ичек", "ик" }, { "еечк", "ейк" }, { "ьчик", "" }, { "очк", "к" }, { "ечк", "к" }, { "ечк", "" }, { "ичк", "иц" }, { "ечек", "ик" }, { "ечек", "ек" }, { "очек", "ок" }, { "ушк", "" }, { "ышк", "" }, { "чик", "" }, { "ик", "" }, { "ок", "" }, { "ек", "" }, { "к", "" } }
local FRONT: { [string]: string } = { ["электро"] = "electric", ["мини"] = "mini", ["мега"] = "giant", ["кибер"] = "cyber", ["супер"] = "super", ["микро"] = "tiny" }
local russian: (string) -> Word?
function russian(w: string): Word?
	local function word(en: string): Word
		local last = english((en:match("%S+$")) :: string)
		return { en = en, kind = if last and last.kind == "idea" then "idea" else "thing" }
	end
	local direct = has(Ru.noun, w)
	local whole = if Text.len(w) >= 4 then has(Ru.look, w) else nil
	if whole and not direct then -- «бабушкин диван», «мега»
		return { en = whole, kind = "look" }
	end
	for _, e in if direct then { "ый", "ий", "ая", "ое" } else {} do -- «рыжий» — свойство, хотя бывает и предметом
		local en = if w:sub(-#e) == e then has(Ru.look, w:sub(1, -#e - 1)) else nil
		if en then
			return { en = en, kind = "look" }
		end
	end
	if direct then
		return word(direct)
	end
	for _, s in stems(w, LOOKS, false) do
		local en = has(Ru.look, s)
		if en then
			return { en = en, kind = "look" }
		end
	end
	for _, s in stems(w, ENDS, true) do
		for _, t in TAILS do
			local en = has(Ru.noun, s .. t)
			if en then
				return word(en)
			end
		end
	end
	for _, s in stems(w, ENDS, true) do -- беглая гласная: «молотка», «пальца», «лампочек», «сосулек»
		local n = Text.len(s)
		if n >= 3 then
			local head = Text.cut(s, n - 1)
			local last = s:sub(#head + 1)
			local before = Text.cut(s, n - 2)
			local mid = head:sub(#before + 1)
			local soft = if mid == "ь" then before else head
			local tries = { soft .. "о" .. last .. "ь", soft .. "о" .. last, soft .. "е" .. last, soft .. "е" .. last .. "ь" }
			if mid == "о" or mid == "е" then
				table.insert(tries, before .. last .. "а")
				table.insert(tries, before .. "ь" .. last .. "а")
				table.insert(tries, before .. last .. "о")
			end
			for _, x in tries do
				local en = has(Ru.noun, x)
				if en then
					return word(en)
				end
			end
		end
	end
	for _, s in stems(w, ENDS, true) do -- «чайничек», «бутылочка»: маленький предмет
		for _, d in SMALL do
			if #s > #d[1] + 5 and s:sub(-#d[1]) == d[1] then
				for _, t in TAILS do
					local en = has(Ru.noun, s:sub(1, -#d[1] - 1) .. d[2] .. t)
					if en and #en < 30 then
						return word(if en:find("^small ") then en else `small {en}`)
					end
				end
			end
		end
	end
	for a, b in FRONT do -- «электрогитара», «минипушка»
		if #w > #a + 6 and w:sub(1, #a) == a then
			local rest = russian(w:sub(#a + 1))
			if rest and rest.kind == "thing" then
				return word(`{b} {rest.en}`)
			end
		end
	end
	return if has(Ru.other, w) then { en = "", kind = "other" } else nil
end

function Lang.word(w: string): Word?
	return if Text.latin(w) then english(w) else russian(w)
end

-- «стиральная машина», «летучей мыши»: два слова — один предмет
function Lang.pair(a: string, b: string): string?
	if Text.latin(a) or Text.latin(b) then
		return nil
	end
	local first = stems(a, LOOKS, true)
	if a:sub(-2) == "а" then -- «эйфелева башня»
		table.insert(first, a:sub(1, -3))
	end
	for _, x in first do
		for _, y in stems(b, ENDS, true) do
			local en = has(Ru.pair, x .. "_" .. y)
			if en then
				return en
			end
		end
	end
	return nil
end

local EN, RU = {}, {}
for _, c in utf8.codes("abcdefghijklmnopqrstuvwxyz") do
	table.insert(EN, utf8.char(c))
end
for _, c in utf8.codes("абвгдежзийклмнопрстуфхцчшщъыьэюя") do
	table.insert(RU, utf8.char(c))
end
-- Незнакомое слово с одной ошибкой: предмет, до которого одна буква (первая верна), или два слова слитно.
function Lang.mend(w: string, stem: boolean?): Word?
	local a = {}
	for _, c in utf8.codes(w) do
		table.insert(a, utf8.char(c))
	end
	local n = #a
	if n < 5 or w:find("%d") then
		return nil
	end
	local en = Text.latin(w)
	local list = if en then En.thing else Ru.noun
	if not en and not stem then -- «гиганский», «чорный»: ошибка в свойстве
		for _, s in stems(w, LOOKS, false) do
			local got = if Text.len(s) >= 5 then Lang.mend(s, true) else nil
			if got then
				return got
			end
		end
	end
	local function check(s: string): Word?
		if stem then
			local look = has(Ru.look, s)
			return if look then { en = look, kind = "look" } else nil
		end
		local got = has(list, s)
		return if not got then nil elseif en then { en = s, kind = "thing" } else russian(s)
	end
	local squeezed = {}
	for k, c in a do
		if c ~= a[k - 1] then
			table.insert(squeezed, c)
		end
	end
	local out = if #squeezed < n then check(table.concat(squeezed)) else nil
	if out then
		return out
	end
	for k = 2, n do
		local l, r = table.concat(a, "", 1, k - 1), table.concat(a, "", k + 1)
		out = check(l .. r) or (if a[k + 1] then check(l .. a[k + 1] .. a[k] .. table.concat(a, "", k + 2)) else nil)
		if out then
			return out
		end
		for _, c in if en then EN else RU do
			out = check(l .. c .. r) or check(l .. c .. a[k] .. r)
			if out then
				return out
			end
		end
	end
	if en then -- «rollercoaster»: два слова слитно
		for k = 4, n - 4 do
			local l, r = w:sub(1, k), w:sub(k + 1)
			if (has(En.thing, l) or has(En.look, l)) and has(En.thing, r) then
				return { en = `{l} {r}`, kind = "thing" }
			end
		end
	end
	return nil
end

return Lang
