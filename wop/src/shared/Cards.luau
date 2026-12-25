--!strict
-- Пять карточек-слов под полем промпта. Чистые функции: по тому, что уже написано, решают, каких слов не хватает.
local Rng = require("./core/Rng")
local Text = require("./core/Text")

export type Card = { text: string, sub: string, front: boolean } -- sub: что это за слово; front: встаёт перед существом

local Cards = {}

-- слово, род (м ж с), по-английски
local NOUNS: { { string } } = {
	{ "кот", "м", "cat" }, { "дракон", "м", "dragon" }, { "робот", "м", "robot" }, { "рыцарь", "м", "knight" }, { "акула", "ж", "shark" }, { "пицца", "ж", "pizza" },
	{ "холодильник", "м", "fridge" }, { "утка", "ж", "duck" }, { "тостер", "м", "toaster" }, { "кактус", "м", "cactus" }, { "зомби", "м", "zombie" }, { "ниндзя", "м", "ninja" },
	{ "бабушка", "ж", "grandma" }, { "призрак", "м", "ghost" }, { "медведь", "м", "bear" }, { "слизень", "м", "slime" }, { "пират", "м", "pirate" }, { "улитка", "ж", "snail" },
	{ "динозавр", "м", "dinosaur" }, { "банан", "м", "banana" }, { "змея", "ж", "snake" }, { "осьминог", "м", "octopus" }, { "голем", "м", "golem" }, { "торнадо", "с", "tornado" },
}
local ADJ: { { string } } = {
	{ "огненн", "ый", "fire" }, { "ледян", "ой", "ice" }, { "золот", "ой", "golden" }, { "железн", "ый", "iron" }, { "ядовит", "ый", "toxic" }, { "электрическ", "ий", "electric" },
	{ "каменн", "ый", "stone" }, { "шоколадн", "ый", "chocolate" }, { "деревянн", "ый", "wooden" }, { "радужн", "ый", "rainbow" },
}
local MOOD: { { string } } = {
	{ "гигантск", "ий", "giant" }, { "зл", "ой", "angry" }, { "ленив", "ый", "lazy" }, { "быстр", "ый", "fast" }, { "маленьк", "ий", "tiny" }, { "сильн", "ый", "strong" }, { "толст", "ый", "fat" },
}
-- без оружия: бойцы дерутся телом и приёмами, карточки подсказывают внешность
local GEAR: { { string } } = {
	{ "в шляпе", "with hat" }, { "с крыльями", "with wings" }, { "в короне", "with crown" }, { "в броне", "with armor" }, { "с усами", "with mustache" }, { "в плаще", "with cape" },
	{ "с рогами", "with horns" }, { "в очках", "with glasses" }, { "с бородой", "with beard" }, { "в ластах", "with flippers" }, { "на роликах", "on roller skates" }, { "с щупальцами", "with tentacles" },
}
local PATCH: { { string } } = {
	{ "щит", "shield", "держит удар" }, { "лечение", "heal", "чинит бойца" }, { "быстрее", "faster", "чаще бьёт" }, { "больше", "bigger", "крупнее и сильнее" }, { "лазер", "laser", "бьёт сразу" },
	{ "армия", "army", "зовёт подмогу" }, { "броня", "armor", "держит удар" },
}

local function agree(a: { string }, gender: string, lang: string): string
	if lang ~= "ru" then
		return a[3]
	end
	return a[1] .. (if gender == "ж" then "ая" elseif gender == "с" then "ое" else a[2])
end

-- Род существа, которое уже есть в тексте; nil — существа нет.
local function creature(ws: { string }): (string?, number?)
	for i, w in ws do
		for _, n in NOUNS do
			if w == n[1] or w == n[3] then
				return n[2], i
			end
		end
	end
	return nil, nil
end
-- Чужое слово игрока: род угадываем по концу.
local function guess(w: string): string
	local last = w:sub(utf8.offset(w, -1) or 1)
	return if last == "а" or last == "я" then "ж" elseif last == "о" or last == "е" then "с" else "м"
end
local function isAdj(w: string): string?
	for _, list in { ADJ, MOOD } do
		for _, a in list do
			if w == a[3] then
				return "м"
			elseif Text.starts(w, a[1]) then
				local e = w:sub(#a[1] + 1)
				return if e == "ая" then "ж" elseif e == "ое" then "с" else "м"
			end
		end
	end
	return nil
end

local function deck(list: { { string } }, r: () -> number, used: { [string]: boolean }, test: (({ string }) -> boolean)?): () -> { string }?
	local rest: { { string } } = {}
	for _, x in list do
		if not used[x[1]] and (not test or test(x)) then
			table.insert(rest, x)
		end
	end
	return function()
		return if #rest > 0 then table.remove(rest, math.floor(r() * #rest) + 1) else nil
	end
end

-- Пять слов к тексту. seed меняется кнопкой «другие слова».
function Cards.deal(text: string, lang: string, seed: number, kind: string?): { Card }
	local r = Rng.new(seed * 7919 + 13)
	local ru = lang == "ru"
	local out: { Card } = {}
	if kind == "patch" then
		local take = deck(PATCH, r, {})
		for _ = 1, 5 do
			local x = take() :: { string }
			table.insert(out, { text = if ru then x[1] else x[2], sub = x[3], front = false })
		end
		return out
	end
	local ws = Text.tokens(text)
	local used: { [string]: boolean } = {}
	local gender, adj, gear = creature(ws), nil :: string?, false
	for _, w in ws do
		adj = adj or isAdj(w)
		for _, list in { ADJ, MOOD } do
			for _, a in list do
				used[a[1]] = used[a[1]] or Text.starts(w, a[1]) or w == a[3]
			end
		end
	end
	local low = table.concat(ws, " ")
	for _, g in GEAR do
		if low:find(g[1], 1, true) or low:find(g[2], 1, true) then
			used[g[1]] = true
			gear = true
		end
	end
	if not gender and #ws > 0 and not (adj and #ws == 1) then
		gender = guess(ws[#ws])
	end
	local function push(x: { string }?, how: string)
		if not x then
			return
		elseif how == "noun" then
			table.insert(out, { text = if ru then x[1] else x[3], sub = "кто", front = false })
		elseif how == "gear" then
			table.insert(out, { text = if ru then x[1] else x[2], sub = "с чем", front = false })
		else
			table.insert(out, { text = agree(x, gender or adj or "м", lang), sub = if how == "adj" then "из чего" else "какой", front = true })
		end
	end
	local adjs, moods, gears = deck(ADJ, r, used), deck(MOOD, r, used), deck(GEAR, r, used)
	if gender then
		push(adjs(), "adj")
		push(moods(), "mood")
		push(gears(), "gear")
		push(gears(), "gear")
		push(if gear then adjs() else gears(), if gear then "adj" else "gear")
	else
		-- существо ещё не названо: оно главное
		local nouns = deck(NOUNS, r, used, function(n)
			return not adj or n[2] == adj
		end)
		for _ = 1, if adj then 5 else 3 do
			push(nouns(), "noun")
		end
		if not adj then
			push(adjs(), "adj")
			push(moods(), "mood")
		end
	end
	return out
end

-- Поставить карточку в текст: признаки идут перед существом, вещи — в конец.
function Cards.add(text: string, card: Card): string
	local s = Text.trim(text)
	if s == "" then
		return card.text
	elseif card.front then
		return card.text .. " " .. s
	end
	return s .. " " .. card.text
end

-- Все слова всех карточек: для проверки, что словарь их знает.
Cards.all = { nouns = NOUNS, adj = ADJ, mood = MOOD, gear = GEAR, patch = PATCH }
Cards.agree = agree

return Cards
