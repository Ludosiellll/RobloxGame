--!strict
-- Что значит слово игрока для разбора фразы: действие, предмет или свойство. Читает core/Scene.
local ACTS = require("../data/LangActs") :: any
local Lang = require("./Lang")
local Text = require("./Text")
local Words = require("./Words") :: any

local Meaning = {}
export type Act = { id: string, power: string?, way: string?, face: string?, obj: string, look: string? }
export type Bit = { kind: string, en: string } -- kind: look — свойство, noun — предмет

local verbs: { [string]: Act } = {}
type Start = { s: string, act: Act }
local starts: { Start } = {}
for line in ACTS:gmatch("[^\n]+") do
	local p = line:split(" | ")
	if #p == 3 then
		local x = p[3]:split(" ")
		local function some(s: string?): string?
			return if s == "-" or s == nil then nil else (s:gsub("_", " "))
		end
		local en = p[2]:split(" ")
		local act: Act = { id = en[1], power = some(x[1]), way = some(x[2]), face = some(x[3]), obj = x[4], look = some(x[5]) }
		for _, w in en do
			verbs[w] = act
		end
		for s in p[1]:gmatch("%S+") do
			table.insert(starts, { s = (s:gsub("ё", "е")), act = act })
		end
	end
end
table.sort(starts, function(a: Start, b: Start): boolean
	return if #a.s ~= #b.s then #a.s > #b.s else a.s < b.s
end)
-- одна гласная, которую не слышно: «стриляет», «каторый», «сасиска»
local VOWEL: { [string]: { string } } = { ["а"] = { "о" }, ["о"] = { "а", "е" }, ["е"] = { "и", "я" }, ["и"] = { "е", "ы" }, ["я"] = { "е" }, ["э"] = { "е" }, ["ы"] = { "и" } }
local function swaps(w: string): { string }
	local out: { string }, at = {}, 1
	for _, c in utf8.codes(w) do
		local s = utf8.char(c)
		if VOWEL[s] and at > 1 then
			for _, v in VOWEL[s] do
				table.insert(out, w:sub(1, at - 1) .. v .. w:sub(at + #s))
			end
		end
		at += #s
	end
	return out
end
-- сперва с одной ошибкой, потом с двумя: «рабатет», «гиганский»
function Meaning.heard(w: string): { string }
	local out = swaps(w)
	for _, x in table.clone(out) do
		if Text.len(w) >= 6 and #out < 90 then
			for _, y in swaps(x) do
				if y ~= w then
					table.insert(out, y)
				end
			end
		end
	end
	return out
end
local ENDS = { "ет", "ит", "ут", "ют", "ат", "ят", "ст", "тс", "ся", "сь", "ть", "ти", "чь", "ал", "ял", "ил", "ел", "ул", "ол", "ла", "ли", "ло", "щий", "щая", "щее", "щие", "щего", "щей", "щим", "щую", "щих", "ешь", "ишь", "аю", "яю", "ую", "юю", "жу", "чу", "лю", "ай", "уй", "ует", "ах" }

-- глагол: «кидается», «стреляющий», «shoots», «throwing»; sure — форма, которая предметом не бывает
local function verb(w: string): (Act?, boolean)
	if Text.latin(w) then
		if verbs[w] then
			return verbs[w], false
		end
		for _, e in { "ing", "ed", "es", "s" } do
			if #w > #e + 1 and w:sub(-#e) == e then
				local s = w:sub(1, -#e - 1)
				local got = verbs[s] or verbs[s .. "e"] or (if s:sub(-1) == s:sub(-2, -2) then verbs[s:sub(1, -2)] else nil)
				if got then
					return got, e == "ing" or e == "ed"
				end
			end
		end
		return nil, false
	end
	for _, x in starts do
		if #w >= #x.s and w:sub(1, #x.s) == x.s then
			for _, e in ENDS do
				if w:sub(-#e) == e then
					return x.act, true
				end
			end
		end
	end
	return nil, false
end
Meaning.verb = verb

-- «ножей» — много ножей, а «кожей» — одна кожа: на слух не отличить
local EI = Text.set("ножей мечей ключей врачей мышей ушей лучей кирпичей мячей плащей клещей палачей свечей карандашей коней зверей гвоздей камней пней корней когтей ногтей локтей костей дверей сетей цепей плетей детей людей гусей лебедей медведей голубей")
local ODD: { [string]: string } = { tooth = "teeth", foot = "feet", knife = "knives", mouse = "mice", man = "men", leaf = "leaves", wolf = "wolves" }
local MASS = Text.set("ice fire hair fur snow slime mud lightning money gold armor meat cheese water milk cotton wool cream")
-- множественное число: «с ногами» — «with legs»
function Meaning.many(en: string): string
	local w = en:match("(%a+)$")
	if not w or MASS[w] or en:find(" of ") or w:match("s$") then
		return en
	end
	local head = en:sub(1, #en - #w)
	return head .. (ODD[w] or (if w:match("[^aeou]y$") then w:sub(1, -2) .. "ies" elseif w:match("[sxz]$") or w:match("[cs]h$") then w .. "es" else w .. "s"))
end
-- что значит слово: сначала язык, потом слова нашего словаря, потом опечатка
function Meaning.at(ws: { string }, i: number, by: boolean?, stop: { [string]: string }, plain: boolean?): (Bit?, number)
	local w = ws[i]
	if ws[i + 1] then
		local pair = Lang.pair(w, ws[i + 1])
		if pair then
			return { kind = "noun", en = pair }, 2
		end
	end
	local f: Lang.Word? = nil
	if by and not Text.latin(w) then -- «по математике»: предмет, а не «математик»
		local s = (w:gsub("е$", ""):gsub("и$", ""))
		f = Lang.word(s .. "а") or Lang.word(s .. "я")
	end
	f = f or Lang.word(w)
	if f and f.kind == "other" and not f.trait then
		return nil, 1
	end
	if not f and Text.latin(w) and #w >= 6 then
		f = Lang.mend(w)
	end
	if not f then
		local own = (Words.phrase(ws, i) or Words.look(w)) :: any
		local noun = own and own.noun
		if noun and own.nv >= 60 then
			for _, s in noun.stems do
				local got = if Text.latin(s) and #s > 2 then Lang.word(s) else nil
				if got and got.kind == "thing" then
					f = got
					break
				end
			end
		end
	end
	if not f and not Text.latin(w) then -- «сасиска», «лазирами»: пишут, как слышат
		for _, x in Meaning.heard(w) do
			f = f or Lang.word(x)
		end
		f = if f and f.kind == "other" then nil else f
	end
	if not f and w:match("est$") or f and f.kind == "other" and w:match("est$") then -- «fastest», «ugliest»
		local s = w:sub(1, -4)
		for _, x in { s, s .. "e", (s:gsub("i$", "y")), s:sub(1, -2) } do
			local got = Lang.word(x)
			if got and (got.kind == "look" or got.trait) then
				f = { en = x, kind = "look" }
				break
			end
		end
	end
	f = f or Lang.mend(w)
	if not f and not Text.latin(w) then -- «шаурмой» с ошибкой: сперва без окончания
		for _, s in Lang.stems(w) do
			for _, t in { "а", "", "о", "ь" } do
				f = f or (if #s < #w and Text.len(s .. t) >= 5 then Lang.mend(s .. t) else nil)
			end
		end
	end
	if not f or f.en == "" then
		return nil, 1
	elseif f.kind == "look" and f.thing and not plain and Text.latin(w) then
		local next = ws[i + 1]
		local after = if next and Text.latin(next) and not stop[next] then Lang.word(next) else nil
		return { kind = if after and after.kind ~= "other" then "look" else "noun", en = f.en }, 1
	end
	local look = f.kind == "look" or f.trait
	return { kind = if look then "look" else "noun", en = if not look and (w:match("ами$") or w:match("ями$") or w:match("ах$") or w:match("ов$") or EI[w]) then Meaning.many(f.en) else f.en }, 1
end

return Meaning
