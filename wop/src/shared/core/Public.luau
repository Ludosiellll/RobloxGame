--!strict
-- Что можно показать другим игрокам. Свободный текст Roblox разрешает показывать с 16 лет, поэтому чужим видны только слова словаря, предлоги,
-- артикли и союзы, остальное — «…». Ни цифр, ни букв по одной, ни местоимений, число — одно на строку: телефон так не передать.
-- Бой тоже считают по показанному (Recipe.build): и у автора, и у зрителя боец один.
local Avatar = require("./Avatar")
local Lexicon = require("./Lexicon")
local Rng = require("./Rng")
local Text = require("./Text")
local Traits = require("../data/Traits") :: any
local Types = require("../Types")
local Words = require("./Words") :: any

local Public = {}
Public.GAP = "…"
local GAP = Public.GAP

-- Слова без образа, которые видны. Остальные такие же (местоимения, «просто», «очень») молча убираем.
local SHOWN = Text.set("с со в во на из от под к для о у за над with in on of from to wearing holding riding has have having using who that which whose carrying inside made un una con de который которая которое которые about by at без without no не not and but or as than like then if because an the a la el le los и а но или как так что чтобы over into onto through around behind between against")

-- что может стоять после начала русского слова: «дракон-чик», «слон-овий». Чужое слово, прилипшее к знакомому, сюда не попадёт
local TAILS: { [string]: boolean } = {}
do
	local ends = table.clone(Traits.ends) :: { string }
	table.insert(ends, "")
	for suffix in ("ик ок ек чик щик ник к ушк юшк очк ечк ищ онок енок онк енк ск еск овск ов ев н ин ян ист оват ат ит ниц иц онн енн остн ость ост изм ч ш"):gmatch("%S+") do
		for _, e in ends do
			TAILS[suffix .. e] = true
		end
	end
	for _, e in ends do
		TAILS[e] = true
	end
	for _, w in { "ий", "ья", "ье", "ьи", "ьего", "овий", "овья", "ьями", "ьях" } do
		TAILS[w] = true
	end
end

-- сколько букв надо поправить, чтобы из одного слова вышло другое
local function apart(a: string, b: string): number
	local y = {}
	for _, c in utf8.codes(b) do
		table.insert(y, c)
	end
	local row: { [number]: number } = {}
	row[0] = 0
	for j = 1, #y do
		row[j] = j
	end
	local i = 0
	for _, c in utf8.codes(a) do
		i += 1
		local corner = row[0]
		row[0] = i
		for j, d in y do
			local old = row[j]
			row[j] = math.min(old + 1, row[j - 1] + 1, corner + (if c == d then 0 else 1))
			corner = old
		end
	end
	return row[#y]
end

local function exact(w: string): boolean
	return Words.look(w, true) ~= nil
end
-- знакомое начало русского слова: само слово, если хвост обычный, иначе одно начало
local function head(w: string): string?
	local best: string? = nil
	for k = Text.len(w) - 1, 5, -1 do
		local s = Text.cut(w, k)
		if exact(s) then
			if TAILS[w:sub(#s + 1)] then
				return w
			end
			best = best or s
		end
	end
	return best
end
-- опечатка: ближайшее слово словаря с тем же смыслом
local function nearest(w: string): string?
	local f = Words.typo(w)
	local e = f and (f.noun or f.trait or f.item)
	local best: string?, top = nil, 99
	for _, s in if e then e.stems :: { string } else {} do
		if Text.latin(s) == Text.latin(w) and not s:find("-", 1, true) and not s:find("%d") and exact(s) then
			local d = apart(w, s)
			if d < top then
				best, top = s, d
			end
		end
	end
	return if top <= 1 then best else nil
end
-- слово, которое бойца не меняет
local PRONOUN = Text.set("я ты мы вы меня тебя нас вас мне тебе нам вам мной тобой нами вами им ей ему us thee")
local function idle(w: string): boolean
	if PRONOUN[w] then
		return true
	end
	local p = Lexicon.parse(w)
	return p.known == 0 and #p.unknown == 0 and (not p.main or p.me == true)
end
local function number(w: string): boolean
	local f = Words.look(w, true)
	return f ~= nil and f.trait ~= nil and f.trait.slot == "count"
end

-- Одно слово → чем показать; "" — убрать, nil — словарь его не знает
local function one(w: string, en: boolean, deep: boolean): string?
	if SHOWN[w] then
		return w
	elseif w == "2" or w == "3" then
		return if en then (if w == "2" then "two" else "three") else (if w == "2" then "два" else "три")
	elseif w == "67" then -- мем, а не число
		return if en then "six-seven" else "шесть-семь"
	elseif w:match("^%d+$") then
		return if en then "many" else "много"
	elseif Words.emoji[w] then
		return w
	elseif idle(w) then
		return ""
	elseif Text.len(w) == 1 then
		return nil
	elseif exact(w) and not w:find("%d") then
		return w
	end
	local s = if Text.latin(w) then nil else head(w)
	if s and not s:find("%d") then
		return s
	end
	if deep and Text.len(w) >= 3 then
		local parts = {}
		for _, x in Words.mend(w) or {} do
			table.insert(parts, one(x, en, false) or GAP)
		end
		if #parts > 0 then
			return table.concat(parts, " ")
		end
	end
	return nearest(w)
end

type Piece = { raw: string, w: string, tight: boolean } -- tight: перед словом стоял один дефис
local function split(text: string): { Piece }
	local out: { Piece } = {}
	local raw, word, between = "", "", ""
	local function close()
		if word ~= "" then
			table.insert(out, { raw = raw, w = word, tight = #out > 0 and between == "-" })
			raw, word, between = "", "", ""
		end
	end
	for _, c in utf8.codes(text) do
		local s = utf8.char(c)
		local x = Text.tokens(s)[1]
		if s == GAP then -- уже спрятанное
			close()
			table.insert(out, { raw = GAP, w = GAP, tight = false })
		elseif not x then
			close()
			between ..= s
		elseif c >= 0x2600 then -- значок — отдельное слово
			close()
			raw, word = s, x
			close()
		else
			raw ..= s
			word ..= x
		end
	end
	close()
	return out
end

local function show(text: string, extra: ((string) -> string?)?): string
	if not utf8.len(text) then
		return ""
	end
	local list, ws = split(text), {}
	local en = #list > 0
	for i, x in list do
		ws[i] = x.w
		en = en and (x.w == GAP or Text.latin(x.w))
	end
	local out, last = "", ""
	local counted, letter = false, false -- число уже было; прошлое слово из одной буквы
	local function push(s: string, tight: boolean, free: boolean?)
		for part in s:gmatch("%S+") do
			local w = Text.tokens(part)[1]
			if w and number(w) then
				if counted and not free then
					part = GAP
				end
				counted = true
			end
			local single = w ~= nil and Text.len(w) == 1 and not Words.emoji[w] and not tight
			if single and letter then
				part = GAP
			end
			if w then
				letter = single
			end
			if part ~= GAP or last ~= GAP then
				out ..= (if out == "" then "" elseif tight and part ~= GAP and last ~= GAP then "-" else " ") .. part
				last = part
			end
		end
	end
	local i = 1
	while i <= #list do
		local f, size = Words.phrase(ws, i)
		size = if f then size else 1
		local meme = f and f.trait and f.trait.id == "sixseven" and not counted
		for k = i, i + size - 1 do
			local x = list[k]
			local s = if x.w == GAP or f and not x.w:find("%d") then x.w else extra and extra(x.w) or one(x.w, en, true) or GAP
			push(if s == x.w then x.raw else s, x.tight or f ~= nil and k > i and Text.len(list[k - 1].w) == 1, meme)
		end
		i += size
	end
	return out
end

local cache: { [string]: string }, count = {}, 0
function Public.text(prompt: string): string
	local s = cache[prompt]
	if not s then
		s = show(prompt)
		if count >= 300 then
			cache, count = {}, 0
		end
		cache[prompt], count = s, count + 1
	end
	return s
end

-- дописка: видны и слова, от которых что-то случается
function Public.patch(text: string): string
	return show(text, function(w)
		for _, r in Traits.patches do
			for _, s in r.stems :: { string } do
				if Text.len(s) > 1 and not s:find("%d") and Text.starts(w, s) and (Text.len(s) > 3 or Text.len(w) <= Text.len(s) + 3) then
					return if TAILS[w:sub(#s + 1)] or exact(w) then w else s
				end
			end
		end
		return nil
	end)
end

-- слова с образом: по ним вспоминают бойца, когда целиком его показать нельзя
function Public.words(text: string): { string }
	local out = {}
	for _, w in Text.tokens(Public.text(text)) do
		if not SHOWN[w] then
			table.insert(out, w)
		end
	end
	return out
end
-- всё ли здесь можно показать, и есть ли что
function Public.whole(text: string): boolean
	local s = Public.text(text)
	return s ~= "" and s:lower() == text:lower() and not s:find(GAP, 1, true) and #Public.words(text) > 0
end

-- Незнакомое тело у каждого слова своё: вместо слова по сети идёт число.
function Public.code(prompt: string): number
	return Rng.hash(table.concat(Text.tokens(prompt), " ")) % 10000
end
-- Слова для портрета и вид игрока, если боец — он сам.
function Public.portrait(prompt: string, avatar: Avatar.Look?): (string, Avatar.Look?)
	local s, face = Public.text(prompt), Avatar.face(prompt, avatar)
	return if s == "" and face then GAP else s, face
end
-- рецепт, который можно показать всем
function Public.recipe(r: Types.Recipe): Types.Recipe
	local out: any = table.clone(r)
	out.prompt = Public.text(r.prompt)
	out.me = Lexicon.parse(r.prompt).me -- «я с мечом»: слова «я» никто не увидит, но боец — сам игрок
	out.avatar = Avatar.face(r.prompt, out.avatar)
	if out.prompt == "" then
		out.prompt = GAP
	end
	if out.prompt:find(GAP, 1, true) then
		out.code = out.code or Public.code(r.prompt)
	end
	return out
end

-- Разбор для боя: показанные слова, а вместо «…» — слоги, которых нет в словаре. Латиница, чтобы английский промпт остался английским.
local ODD = { "qx", "zq", "jq", "qz", "xq", "vq", "qv", "jx", "xj", "qj" }
function Public.fighter(prompt: string, code: number?, hint: string?, me: boolean?): any
	local text = Public.text(prompt)
	me = me or Lexicon.parse(prompt).me
	local spell = text
	if me and not Lexicon.parse((text:gsub(GAP, " "))).main then
		spell = Text.trim((text:gsub(GAP, " ")) .. " " .. if Text.latin((prompt:gsub("%A", ""))) and prompt:find("%a") then "man" else "человек")
	end
	local odd = text == "" and spell == "" or text:find(GAP, 1, true) ~= nil and not (me and text == GAP)
	if odd then
		local n = code or Public.code(prompt)
		for _ = 1, 4 do
			spell ..= " " .. ODD[n % 10 + 1]
			n //= 10
		end
	end
	local f = Lexicon.fromWords(spell, hint)
	f.me = me or nil
	f.name = if prompt == "" then f.name else Text.trim(prompt)
	if odd then
		f.unknown = Lexicon.parse(prompt).unknown[1] or GAP
		f.words = #Text.words(text) + 1
	end
	return f
end

return Public
