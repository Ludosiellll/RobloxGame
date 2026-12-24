--!strict
-- Имя легендарного приёма из самого бойца: стихия, приём и чей он — «Ледяной залп дракона», «Dragon's Ice Volley».
local Names = {}

-- приёмы одного рода, чтобы прилагательное всегда подходило
Names.move = {
	melee = { "натиск", "Onslaught" }, slash = { "росчерк", "Slash" }, slam = { "обвал", "Crush" }, bite = { "захват", "Bite" }, kick = { "разворот", "Kick" }, charge = { "таран", "Rush" },
	shot = { "залп", "Volley" }, beam = { "луч", "Beam" }, throw = { "бросок", "Throw" }, cast = { "шквал", "Storm" }, swarm = { "налёт", "Swarm" }, summon = { "призыв", "Call" },
	shield = { "заслон", "Bulwark" }, heal = { "прилив", "Surge" }, counter = { "отпор", "Payback" },
} :: { [string]: { string } }
Names.element = {
	normal = { "Коронный", "Grand" }, fire = { "Огненный", "Fire" }, water = { "Водяной", "Water" }, ice = { "Ледяной", "Ice" }, electric = { "Грозовой", "Thunder" }, nature = { "Лесной", "Wild" },
	metal = { "Стальной", "Steel" }, dark = { "Тёмный", "Dark" }, light = { "Сияющий", "Radiant" }, poison = { "Ядовитый", "Toxic" }, wind = { "Вихревой", "Gale" },
} :: { [string]: { string } }

local function set(s: string): { [string]: boolean }
	local out = {}
	for w in s:gmatch("%S+") do
		out[w] = true
	end
	return out
end
local ODD: { [string]: string } = {
	["пёс"] = "пса", ["лев"] = "льва", ["орёл"] = "орла", ["осёл"] = "осла", ["козёл"] = "козла", ["дятел"] = "дятла", ["заяц"] = "зайца", ["огонь"] = "огня", ["пень"] = "пня", ["камень"] = "камня",
	["лёд"] = "льда", ["ветер"] = "ветра", ["ёж"] = "ежа", ["день"] = "дня", ["корень"] = "корня", ["парень"] = "парня", ["уголь"] = "угля", ["церковь"] = "церкви", ["котёл"] = "котла", ["шатёр"] = "шатра",
	["ковёр"] = "ковра", ["костёр"] = "костра", ["угорь"] = "угря", ["ребёнок"] = "ребёнка", ["человек"] = "человека", ["рабочий"] = "рабочего", ["портной"] = "портного", ["часовой"] = "часового", ["постовой"] = "постового",
	["лось"] = "лося", ["карась"] = "карася", ["гусь"] = "гуся", ["лёгкое"] = "лёгкого", ["кофе"] = "кофе", ["повар"] = "повара", ["маляр"] = "маляра", ["узел"] = "узла", ["сон"] = "сна", ["рот"] = "рта", ["лоб"] = "лба",
}
local FIXED = set("торнадо фламинго нло кино метро пальто какао эскимо авокадо кимоно лего марио годо сумо дзюдо пианино радио эмо домино киви йети пони кенгуру какаду зомби такси эму пикачу гуру жюри колибри алоэ каратэ шимпанзе портье карате")
-- женские слова на мягкий знак; остальные мужские: конь, медведь, рыцарь
local SOFT = set("мышь лошадь рысь морковь ночь печь дверь кровать тень сталь смерть кость сеть нефть соль метель площадь тетрадь модель пыль цепь ось гроздь моль форель скатерть медаль карусель плеть ладонь дочь мать помощь речь вещь шерсть жесть месть грязь связь постель сирень осень степь ель роль боль брошь ложь пасть власть грудь кровь любовь жизнь болезнь мелочь водоросль газель вермишель")
local BIRD = { ["муравей"] = true, ["воробей"] = true, ["соловей"] = true, ["ручей"] = true, ["улей"] = true }
local STAY = set("сок рок ток срок урок игрок пророк порок морок знаток кок бок волок шок блок клок поток восток сорок отрок сток") -- «о» не выпадает
local VOWEL = set("а е ё и о у ы э ю я")
local HUSH = set("г к х ж ш щ ч")

local function letters(w: string): { string }
	local out = {}
	for _, c in utf8.codes(w) do
		table.insert(out, utf8.char(c))
	end
	return out
end

-- «дракон» → «дракона». nil — множественное число, латиница или слово, которое не просклонять.
function Names.of(word: string): string?
	local w = word
	if FIXED[w] then
		return w
	elseif ODD[w] then
		return ODD[w]
	end
	local L = letters(w)
	local n = #L
	if n < 2 or w:match("[%w%p]") then
		return nil
	end
	local z, y, x = L[n], L[n - 1], L[n - 2] or ""
	local function cut(k: number, tail: string): string
		return table.concat(L, "", 1, n - k) .. tail
	end
	local two, three = y .. z, x .. y .. z
	if three == "кий" and L[n - 3] ~= nil then
		return cut(2, "ого")
	elseif two == "ый" or two == "ое" or three == "вой" and L[n - 3] == "о" then
		return cut(2, "ого")
	elseif three == "чий" or three == "щий" or two == "ее" then
		return cut(2, "его")
	elseif two == "ая" then
		return cut(2, "ой")
	elseif two == "мя" and n > 3 then
		return cut(1, "ени")
	elseif z == "а" then
		return cut(1, if HUSH[y] then "и" else "ы")
	elseif z == "я" then
		return cut(1, "и")
	elseif z == "о" then
		return cut(1, "а")
	elseif z == "е" then
		return cut(1, if y == "ц" or y == "щ" or y == "ж" then "а" else "я")
	elseif z == "ь" then
		return cut(1, if SOFT[w] or w:match("ость$") or w:match("знь$") then "и" else "я")
	elseif z == "й" then
		return if BIRD[w] then cut(2, "ья") else cut(1, "я")
	elseif VOWEL[z] then
		return nil
	elseif two == "ец" then
		if VOWEL[x] then
			return cut(2, "йца")
		elseif not VOWEL[L[n - 3] or "а"] then -- кузнец, мудрец: «е» не выпадает
			return w .. "а"
		end
		return cut(2, if x == "л" then "ьца" else "ца")
	elseif two == "ок" and n > 3 and not STAY[w] then
		return cut(2, "ка")
	elseif two == "ёк" then
		return cut(2, "ька")
	end
	return w .. "а"
end

local function big(s: string): string
	return s:sub(1, 1):upper() .. s:sub(2)
end
-- f — боец, word — каким словом игрок назвал тело (nil — слова нет, тело придумал ИИ)
function Names.legend(f: any, word: string?, order: string, el: string, lang: string): string
	local move = Names.move[f.moves[order].kind] or Names.move.melee
	local e = Names.element[el] or Names.element.normal
	if lang == "en" then
		return if word and word:match("^%a+$") then `{big(word)}'s {e[2]} {move[2]}` else `{e[2]} {move[2]}`
	end
	local whose = if word then Names.of(word) else nil
	local head = `{e[1]} {move[1]}`
	return if whose then `{head} {whose}` elseif word then `{head}: {word}` else head
end

return Names
