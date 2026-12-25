--!strict
-- Слово-материал → чем одет боец. mat — имя Enum.Material, color — родной цвет: берём, если у игрока нет слова-цвета.
export type Look = { key: string, mat: string, refl: number, trans: number, color: string?, el: string? }

local Materials = {}
-- ключ, материал, отражение, прозрачность, цвет, стихия, основы слов
local LIST: { { any } } = {
	{ "iron", "Metal", 0.12, 0, "#8f9aa3", "metal", { "желез", "металл", "iron", "metal" } },
	{ "steel", "Metal", 0.28, 0, "#c3ccd4", "metal", { "сталь", "стальн", "steel", "хром", "chrome" } },
	{ "gold", "Foil", 0.32, 0, "#ffc22e", "metal", { "золот", "gold" } },
	{ "silver", "Foil", 0.35, 0, "#dfe6ec", "metal", { "серебр", "silver" } },
	{ "bronze", "Metal", 0.15, 0, "#b9783c", "metal", { "бронз", "bronze" } },
	{ "rust", "CorrodedMetal", 0, 0, "#9a5a34", "metal", { "ржав", "rusty", "rust" } },
	{ "foil", "Foil", 0.2, 0, "#cfd6dc", "metal", { "фольг", "foil" } },
	{ "tin", "DiamondPlate", 0.08, 0, "#9ba6ad", "metal", { "бронирован", "жестян", "титан", "armored", "titanium", "tin" } },
	{ "diamond", "Glass", 0.35, 0.18, "#a9f0ff", "light", { "алмаз", "бриллиант", "diamond" } },
	{ "crystal", "Glass", 0.25, 0.25, "#b48cff", "light", { "кристал", "хрустал", "crystal" } },
	{ "ruby", "Glass", 0.25, 0.12, "#e0314f", "light", { "рубин", "ruby" } },
	{ "emerald", "Glass", 0.25, 0.12, "#22b573", "light", { "изумруд", "emerald" } },
	{ "wood", "Wood", 0, 0, "#a5713f", "nature", { "дерев", "wooden", "wood" } },
	{ "oak", "WoodPlanks", 0, 0, "#8a5a32", "nature", { "дубов", "доск", "oak", "plank" } },
	{ "ice", "Ice", 0.12, 0.12, "#a6dcf7", "ice", { "ледян", "лёд", "лед", "замороз", "icy", "ice", "frozen" } },
	{ "snow", "Snow", 0, 0, "#f4f8fc", "ice", { "снеж", "снег", "snow" } },
	{ "stone", "Slate", 0, 0, "#8c8d90", "nature", { "камен", "гранит", "stone", "rock", "granite" } },
	{ "marble", "Marble", 0.08, 0, "#ece8e1", "light", { "мрамор", "marble" } },
	{ "brick", "Brick", 0, 0, "#b4553c", "nature", { "кирпич", "brick" } },
	{ "concrete", "Concrete", 0, 0, "#a5a6a8", "nature", { "бетон", "concrete", "cement" } },
	{ "sand", "Sand", 0, 0, "#e3c78c", "nature", { "песоч", "песок", "песчан", "sand" } },
	{ "mud", "Mud", 0, 0, "#6b4c34", "nature", { "гряз", "глин", "mud" } },
	{ "asphalt", "Asphalt", 0, 0, "#4c4e53", "dark", { "асфальт", "asphalt" } },
	{ "coal", "Basalt", 0, 0, "#2c2c31", "dark", { "уголь", "угольн", "coal" } },
	{ "obsidian", "Glass", 0.3, 0, "#221c30", "dark", { "обсидиан", "obsidian" } },
	{ "lava", "CrackedLava", 0, 0, "#ff6a22", "fire", { "лав", "магм", "вулкан", "lava", "magma" } },
	{ "fire", "Neon", 0, 0, "#ff7a1f", "fire", { "огнен", "огонь", "горящ", "пламен", "fiery", "fire", "burning" } },
	{ "neon", "Neon", 0, 0, false, "electric", { "неон", "светящ", "neon", "glowing" } },
	{ "electric", "Neon", 0, 0, "#ffe14a", "electric", { "электр", "electric" } },
	{ "glass", "Glass", 0.18, 0.35, "#d6f1ff", false, { "стекл", "прозрачн", "glass", "transparent" } },
	{ "ghost", "SmoothPlastic", 0, 0.88, "#bfe3ff", "dark", { "невидим", "призрачн", "invisible", "ghostly" } },
	{ "water", "Glass", 0.1, 0.3, "#4aa8ee", "water", { "водян", "водн", "water" } },
	{ "rubber", "Rubber", 0, 0, false, false, { "резин", "каучук", "rubber" } },
	{ "plastic", "Plastic", 0.03, 0, false, false, { "пластик", "пластмасс", "игрушеч", "plastic", "toy" } },
	{ "cloth", "Fabric", 0, 0, false, false, { "тканев", "тряпич", "джинс", "fabric", "cloth" } },
	{ "plush", "Carpet", 0, 0, false, false, { "плюш", "мехов", "пушист", "мягк", "plush", "fluffy", "furry", "soft" } },
	{ "velvet", "Fabric", 0.04, 0, "#7a2145", false, { "бархат", "шёлк", "шелк", "velvet", "silk" } },
	{ "leather", "Leather", 0, 0, "#7d4c2c", false, { "кожан", "leather" } },
	{ "paper", "Cardboard", 0, 0, "#f3efe4", "wind", { "бумаж", "бумаг", "paper" } },
	{ "cardboard", "Cardboard", 0, 0, "#c79a63", false, { "картон", "cardboard" } },
	{ "slime", "Glass", 0.12, 0.15, "#7be04a", "poison", { "слизист", "слиз", "slimy", "slime" } },
	{ "jelly", "Glass", 0.1, 0.25, "#ff5d8f", false, { "желейн", "желе", "jelly" } },
	{ "chocolate", "SmoothPlastic", 0.1, 0, "#5a3220", false, { "шоколад", "chocolate" } },
	{ "caramel", "Glass", 0.15, 0.08, "#d98324", false, { "карамел", "мёд", "медов", "янтар", "caramel", "honey", "amber" } },
	{ "candy", "SmoothPlastic", 0.15, 0, "#ff7fb6", false, { "конфет", "леденц", "сахар", "candy", "sugar" } },
	{ "butter", "SmoothPlastic", 0.05, 0, "#ffe07a", false, { "маслян", "сливоч", "butter" } },
	{ "bone", "Limestone", 0, 0, "#ece3cd", "dark", { "костян", "bone", "bony" } },
	{ "porcelain", "CeramicTiles", 0.12, 0, "#f5f3ee", false, { "фарфор", "керамич", "porcelain", "ceramic" } },
	{ "moss", "LeafyGrass", 0, 0, "#5f9a3c", "nature", { "мшист", "травян", "трав", "mossy", "moss", "grass" } },
	{ "cork", "Cardboard", 0, 0, "#c08a55", false, { "пробков", "cork" } },
	{ "gravel", "Pebble", 0, 0, "#b9b6ad", "nature", { "галеч", "щебн", "pebble", "gravel" } },
	{ "cosmos", "Neon", 0, 0, "#5a3fd6", "light", { "космич", "галактич", "звёздн", "cosmic", "galactic", "starry" } },
	{ "copper", "Metal", 0.18, 0, "#c77b4a", "metal", { "медн", "медь", "copper" } },
	{ "wool", "Carpet", 0, 0, "#f1e7d2", false, { "шерст", "вязан", "wool", "knitted" } },
	{ "cheese", "SmoothPlastic", 0.03, 0, "#ffcf4a", false, { "сырн", "cheesy" } },
	{ "foam", "Snow", 0, 0, "#f6fbff", false, { "пенн", "поролон", "мыльн", "foam", "soapy" } },
	{ "bubblegum", "SmoothPlastic", 0.12, 0, "#ff8fc0", false, { "жвач", "bubblegum", "gummy" } },
	{ "clay", "SmoothPlastic", 0, 0, "#cf7a4d", "nature", { "пластилин", "playdough", "clay" } },
	{ "pixel", "Plastic", 0, 0, false, "electric", { "пиксел", "кубическ", "pixel", "blocky", "voxel" } },
	{ "hologram", "ForceField", 0, 0, "#62e0ff", "electric", { "голограф", "голограмм", "виртуал", "hologra", "virtual" } },
	{ "cloud", "SmoothPlastic", 0, 0.12, "#f7fbff", "wind", { "облачн", "воздушн", "cloudy" } },
	{ "leaf", "LeafyGrass", 0, 0, "#59b83c", "nature", { "листвен", "растител", "цветочн", "leafy", "floral" } },
	{ "meat", "SmoothPlastic", 0.06, 0, "#c4513f", false, { "мясн", "meaty", "meat" } },
	{ "shadow", "SmoothPlastic", 0, 0.2, "#17131f", "dark", { "тёмн", "темн", "тенев", "shadow", "dark" } },
}
-- одежда тела без слова-материала
local BASE: { [string]: Look } = {
	plastic = { key = "vinyl", mat = "SmoothPlastic", refl = 0.02, trans = 0 }, skin = { key = "skin", mat = "SmoothPlastic", refl = 0, trans = 0 }, cloth = { key = "cloth", mat = "Fabric", refl = 0, trans = 0 },
	fur = { key = "fur", mat = "SmoothPlastic", refl = 0, trans = 0 }, metal = { key = "metal", mat = "Metal", refl = 0.1, trans = 0 }, rubber = { key = "rubber", mat = "Rubber", refl = 0, trans = 0 },
	glass = { key = "glass", mat = "Glass", refl = 0.12, trans = 0.72 }, neon = { key = "neon", mat = "Neon", refl = 0, trans = 0 }, jelly = { key = "jelly", mat = "Glass", refl = 0.1, trans = 0.18 }, ghost = { key = "ghost", mat = "SmoothPlastic", refl = 0, trans = 0.28 },
	wing = { key = "wing", mat = "Glass", refl = 0.1, trans = 0.35 }, gloss = { key = "gloss", mat = "SmoothPlastic", refl = 0.06, trans = 0 }, goo = { key = "goo", mat = "Glass", refl = 0.06, trans = 0.06 }, bubble = { key = "bubble", mat = "Glass", refl = 0.2, trans = 0.45 },
	paint = { key = "paint", mat = "SmoothPlastic", refl = 0.12, trans = 0 }, wood = { key = "wood", mat = "Wood", refl = 0, trans = 0 }, stone = { key = "stone", mat = "Slate", refl = 0, trans = 0 },
}

Materials.keys = {} :: { string }
Materials.stems = {} :: { [string]: { string } }
local BY: { [string]: Look }, STEMS: { any } = {}, {}
for _, row in LIST do
	local look: Look = { key = row[1], mat = row[2], refl = row[3], trans = row[4], color = row[5] or nil, el = row[6] or nil }
	BY[look.key] = look
	table.insert(Materials.keys, look.key)
	Materials.stems[look.key] = row[7]
	for _, s in row[7] do
		table.insert(STEMS, { s, look })
	end
end
-- длинная основа важнее: «ледян» раньше, чем «лед»
table.sort(STEMS, function(a: any, b: any)
	return #a[1] > #b[1]
end)

local function lower(s: string): string
	local out = s:lower():gsub("\208([\144-\175])", function(c: string)
		local b = c:byte()
		return if b < 160 then "\208" .. string.char(b + 32) else "\209" .. string.char(b - 32)
	end):gsub("\208\129", "\209\145")
	return out
end

-- word: ключ («iron») или само слово («железный»). Короткие основы не ловят длинные чужие слова.
function Materials.get(word: string): Look?
	if BY[word] then
		return BY[word]
	end
	local w = lower(word)
	for _, row in STEMS do
		local s: string = row[1]
		local n = utf8.len(s) or #s
		if w:sub(1, #s) == s and (n > 3 or (utf8.len(w) or 99) <= n + 4) then
			return row[2]
		end
	end
	return nil
end

function Materials.base(kind: string): Look
	return BASE[kind] or BASE.plastic
end

return Materials
