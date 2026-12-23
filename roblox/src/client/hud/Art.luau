--!strict
-- Рисунки интерфейса. Поле 100 × 100, y вниз. Порядок: сначала то, что дальше.

local Ink = require("./Ink")
local Trinkets = require("./Trinkets")

type Picture = Ink.Picture

local Art = {}

local function join(...: Picture): Picture
	local out: Picture = {}
	for _, part in { ... } do
		table.move(part, 1, #part, #out + 1, out)
	end
	return out
end

-- Ванна: клёпки из досок, канат вместо обруча. Встречается в трёх рисунках.
local tub: Picture = {
	{ d = "M8 50 L92 50 C91 66 86 80 80 88 C64 92 36 92 20 88 C14 80 9 66 8 50 Z", fill = "plank", shade = "plankDark", cut = { 12, 9 }, ink = 4.6 },
	{ d = "M27 62 C28 72 30 82 33 89", ink = 1.8 },
	{ d = "M45 63 C45 73 46 83 47 90", ink = 1.8 },
	{ d = "M64 63 C64 73 63 83 61 90", ink = 1.8 },
	{ d = "M80 62 C79 70 77 78 74 86", ink = 1.6 },
	{ d = "M5 45 C20 41 80 41 95 45 C98 48 98 54 94 57 C78 61 22 61 6 57 C2 54 2 48 5 45 Z", fill = "rope", shade = "ropeDark", cut = { 6, 6 }, ink = 4 },
	{ d = "M20 45 L15 57", ink = 1.8 },
	{ d = "M34 44 L29 59", ink = 1.8 },
	{ d = "M49 43 L44 59", ink = 1.8 },
	{ d = "M64 44 L59 59", ink = 1.8 },
	{ d = "M79 45 L74 58", ink = 1.8 },
}

local heart: Picture = {
	{
		d = "M50 90 C34 78 8 62 8 37 C8 22 19 12 31 12 C41 12 47 18 51 26 C55 17 62 11 72 12 C85 13 93 24 92 38 C90 62 66 78 50 90 Z",
		fill = "gold",
		shade = "goldDark",
		cut = { 13, 9 },
		ink = 5,
	},
	{ d = "M20 38 C20 30 25 24 32 23", color = "cream", ink = 5 },
	{ d = "M64 70 C70 65 76 59 79 53", ink = 2 },
	{ d = "M58 78 C61 76 64 74 66 72", ink = 1.8 },
}

local bell: Picture = {
	{ d = "M42 14 C42 5 58 5 58 14 L55 20 L45 20 Z", fill = "leather", ink = 3.4 },
	{
		d = "M50 17 C66 17 71 29 72 44 C73 58 78 68 87 75 C89 80 86 84 80 84 L20 84 C14 84 11 80 13 75 C22 68 27 58 28 44 C29 29 34 17 50 17 Z",
		fill = "gold",
		shade = "goldDark",
		cut = { 14, 5 },
		ink = 5,
	},
	{ d = "M22 71 C38 76 62 76 78 71", ink = 2.2 },
	{ d = "M37 34 C35 43 35 50 33 57", color = "cream", ink = 4.5 },
	{ d = "M42 85 C42 96 58 96 58 85 Z", fill = "leather", ink = 3.4 },
}

-- Перчатка воришки: ладонь, четыре пальца, кожаная манжета.
local glove: Picture = {
	{
		d = "M30 62 C22 54 14 47 11 40 C9 33 17 29 22 34 L32 44 C31 34 28 24 27 17 C27 9 36 8 38 15 L42 34 C42 26 42 16 43 10 C44 3 53 3 54 10 L54 34 C56 26 58 18 61 13 C64 7 72 10 70 17 L65 40 C69 34 73 28 77 25 C83 22 88 28 84 34 C78 45 75 54 73 63 C71 71 68 75 65 79 L36 79 C33 74 32 68 30 62 Z",
		fill = "cream",
		shade = "creamDark",
		cut = { 10, 6 },
		ink = 4.6,
	},
	{ d = "M41 50 C48 46 56 47 61 52", ink = 2 },
	{ d = "M38 58 C45 55 50 57 54 62", ink = 1.8 },
	{ d = "M31 76 C42 79 58 79 70 76 L73 92 C60 97 42 97 28 92 Z", fill = "leather", shade = "leatherDark", cut = { 12, 4 }, ink = 4.2 },
}

local anchorKnot: Picture = {
	{ d = "M44 47 C40 37 60 37 57 48 C66 46 67 60 56 58 C58 68 42 68 44 58 C33 60 34 45 44 47 Z", fill = "rope", shade = "ropeDark", cut = { 6, 5 }, ink = 3.6 },
	{ d = "M46 49 C50 52 52 55 54 58", ink = 1.8 },
	{ d = "M55 49 C51 52 48 55 46 58", ink = 1.8 },
}

-- Штурвал с восемью спицами. turn — на какую долю угла между спицами повернулся.
local function helm(turn: number): Picture
	local out: Picture = {}
	local function spokes(reach: number, bar: number, color: string?)
		for i = 0, 3 do
			local a = (i + turn) * math.pi / 4
			local x, y = math.sin(a) * reach, math.cos(a) * reach
			table.insert(out, { d = `M{50 - x} {50 - y} L{50 + x} {50 + y}`, bar = bar, color = color })
		end
	end
	spokes(48, 12)
	spokes(49, 6, "ochre")
	table.insert(out, { d = "M50 15 C70 15 85 30 85 50 C85 70 70 85 50 85 C30 85 15 70 15 50 C15 30 30 15 50 15 Z M50 28 C38 28 28 38 28 50 C28 62 38 72 50 72 C62 72 72 62 72 50 C72 38 62 28 50 28 Z", fill = "plank", shade = "hull", cut = { 5, 5 }, ink = 4 })
	table.insert(out, { round = { 50, 50, 11 }, fill = "gold", shade = "goldDark", cut = { 5, 4 }, ink = 3.6 })
	return out
end

-- Действия большой кнопки: имена как в Offer.best.
Art.action = {
	wheel = helm(0),
	wheel2 = helm(0.25),
	wheel3 = helm(0.5),
	wheel4 = helm(0.75),
	take = glove,

	put = join({
		{ d = "M42 4 L58 4 L58 20 L70 20 L50 42 L30 20 L42 20 Z", fill = "ochre", shade = "mustard", cut = { 9, 2 }, ink = 4 },
	}, tub),

	sit = join({
		{ d = "M28 56 C28 38 38 32 50 32 C62 32 72 38 72 56 Z", fill = "teal", shade = "tealDark", cut = { 9, 3 }, ink = 4 },
		{ round = { 50, 20, 14 }, fill = "cream", shade = "creamDark", cut = { 7, 5 }, ink = 4 },
	}, tub),

	-- Из ванны вылезают: стрелка вверх.
	stand = join({
		{ d = "M42 46 L42 24 L28 24 L50 2 L72 24 L58 24 L58 46 Z", fill = "ochre", shade = "mustard", cut = { 9, 2 }, ink = 4 },
	}, tub),

	tea = {
		{ d = "M40 14 C36 9 44 7 40 1", ink = 2.4 },
		{ d = "M53 13 C49 8 57 6 53 0", ink = 2.4 },
		{ d = "M72 45 C88 36 98 50 88 63 C83 70 77 72 72 72", bar = 11 },
		{ d = "M73 46 C86 39 93 51 85 61 C81 66 77 67 73 67", bar = 4.4, color = "teal" },
		{ d = "M27 50 C18 50 14 42 11 32 C9 27 2 30 4 35 C7 52 14 66 27 72 Z", fill = "teal", shade = "tealDark", cut = { 4, 6 }, ink = 4.4 },
		{ d = "M50 30 C70 30 80 43 79 61 C78 76 68 86 50 86 C32 86 22 76 21 61 C20 43 30 30 50 30 Z", fill = "teal", shade = "tealDark", cut = { 14, 9 }, ink = 5 },
		{ d = "M34 32 C36 24 64 24 66 32 C60 36 40 36 34 32 Z", fill = "ochre", ink = 3.6 },
		{ round = { 50, 21, 5 }, fill = "ochre", ink = 3.4 },
		{ d = "M30 57 C30 48 34 43 40 40", color = "stone", ink = 4.5 },
		{ d = "M63 72 C67 68 70 63 71 58", ink = 2 },
	},

	give = {
		{ d = "M38 20 C33 14 43 11 38 3", ink = 2.6 },
		{ d = "M54 20 C49 13 59 10 54 2", ink = 2.6 },
		{ d = "M12 78 C30 70 72 70 88 78 C86 90 66 94 50 94 C34 94 14 90 12 78 Z", fill = "ochre", shade = "mustard", cut = { 6, 6 }, ink = 4.2 },
		{ d = "M70 38 C88 33 93 48 84 57 C79 62 73 64 68 64", bar = 10 },
		{ d = "M71 39 C84 36 87 47 81 54 C77 58 73 59 69 60", bar = 4, color = "cream" },
		{ d = "M18 30 L76 30 C76 54 70 72 60 80 C54 83 40 83 34 80 C24 72 18 54 18 30 Z", fill = "cream", shade = "creamDark", cut = { 14, 4 }, ink = 5 },
		{ d = "M20 44 C38 49 58 49 75 44 L73 53 C56 58 38 58 22 53 Z", fill = "slate", ink = 2.4 },
		{ d = "M22 30 C36 35 60 35 72 30 C62 26 34 26 22 30 Z", fill = "bronze", ink = 2.4 },
	},

	-- Пасть моржа: бивни, язык и огонёк Сердца в глубине.
	dive = {
		{ d = "M12 34 C2 62 16 98 50 98 C84 98 98 62 88 34 C80 14 20 14 12 34 Z", fill = "slate", shade = "slateDark", cut = { 11, 6 }, ink = 5 },
		{ d = "M20 42 C14 66 26 91 50 91 C74 91 86 66 80 42 C66 34 34 34 20 42 Z", fill = "maw", ink = 4 },
		{ d = "M28 80 C34 66 44 70 50 74 C56 70 66 66 72 80 C64 91 36 91 28 80 Z", fill = "rust", ink = 2.6 },
		{ d = "M50 69 C42 63 38 59 38 54 C38 47 47 47 50 53 C53 47 62 47 62 54 C62 59 58 63 50 69 Z", fill = "gold", ink = 2.4 },
		{ d = "M20 38 L36 38 C38 56 34 70 28 80 C22 70 18 56 20 38 Z", fill = "cream", shade = "creamDark", cut = { 6, 0 }, ink = 4 },
		{ d = "M64 38 L80 38 C82 56 78 70 72 80 C66 70 62 56 64 38 Z", fill = "cream", shade = "creamDark", cut = { 6, 0 }, ink = 4 },
		{ d = "M50 14 C36 4 12 8 5 26 C2 38 12 46 26 44 C40 43 49 38 50 30 Z", fill = "rope", shade = "ropeDark", cut = { 4, 9 }, ink = 4.6 },
		{ d = "M50 14 C64 4 88 8 95 26 C98 38 88 46 74 44 C60 43 51 38 50 30 Z", fill = "rope", shade = "ropeDark", cut = { 6, 9 }, ink = 4.6 },
		{ d = "M39 12 C40 1 60 1 61 12 C60 20 54 23 50 23 C46 23 40 20 39 12 Z", fill = "slateDark", ink = 3.6 },
	},

	gong = {
		{ d = "M12 96 L15 6 L85 6 L88 96", bar = 11 },
		{ d = "M12 95 L15 6 L85 6 L88 95", bar = 5, color = "leather" },
		{ d = "M33 8 L36 26", ink = 3 },
		{ d = "M67 8 L64 26", ink = 3 },
		{ round = { 50, 54, 33 }, fill = "gold", shade = "goldDark", cut = { 13, 9 }, ink = 5 },
		{ round = { 50, 54, 22 }, ink = 2.4 },
		{ round = { 50, 54, 8 }, fill = "goldDark", ink = 2.4 },
		{ d = "M30 45 C33 38 38 34 44 33", color = "cream", ink = 4 },
	},

	-- Приподнятая шляпа и улыбка под усами.
	polite = {
		{ d = "M27 33 C26 12 42 3 57 8 C71 12 77 24 73 41 Z", fill = "leather", shade = "leatherDark", cut = { 12, 3 }, ink = 5 },
		{ d = "M27 30 C40 37 58 41 74 39 L73 47 C56 48 40 44 26 38 Z", fill = "ochre", ink = 3 },
		{ d = "M9 27 C24 38 62 54 91 49 C96 48 97 54 92 57 C64 65 20 49 7 34 C3 29 5 24 9 27 Z", fill = "leather", shade = "leatherDark", cut = { 6, 5 }, ink = 4.6 },
		{ d = "M12 70 C24 76 34 78 44 77", ink = 0.1 },
		{ d = "M14 68 C30 78 66 80 82 72 C82 88 68 98 48 97 C28 96 15 84 14 68 Z", fill = "cream", shade = "creamDark", cut = { 7, 5 }, ink = 5 },
		{ d = "M17 80 C36 87 62 88 79 82", ink = 2.2 },
		{ d = "M34 76 L33 94", ink = 1.8 },
		{ d = "M48 78 L48 97", ink = 1.8 },
		{ d = "M63 78 L64 94", ink = 1.8 },
		{ d = "M7 64 C10 65 13 67 15 70", ink = 4 },
		{ d = "M90 66 C87 68 84 70 82 73", ink = 4 },
	},

	heart = heart,

	pearl = {
		{ d = "M50 60 C20 60 4 40 8 26 C14 6 34 6 50 6 C66 6 86 6 92 26 C96 40 80 60 50 60 Z", fill = "slate", shade = "slateDark", cut = { 10, 6 }, ink = 5 },
		{ d = "M50 58 L50 10", ink = 1.8 },
		{ d = "M40 58 C32 40 28 26 27 13", ink = 1.8 },
		{ d = "M60 58 C68 40 72 26 73 13", ink = 1.8 },
		{ d = "M8 62 C22 52 78 52 92 62 C94 82 72 94 50 94 C28 94 6 82 8 62 Z", fill = "teal", shade = "tealDark", cut = { 9, 8 }, ink = 5 },
		{ d = "M16 64 C34 57 66 57 84 64 C70 74 30 74 16 64 Z", fill = "rust", ink = 2.6 },
		{ round = { 50, 52, 16 }, fill = "cream", shade = "creamDark", cut = { 7, 6 }, ink = 4 },
		{ round = { 45, 46, 3.4 }, fill = "cream" },
	},

	bell = bell,

	swing = join({
		{ d = "M50 -2 C54 14 47 30 50 44", bar = 15 },
		{ d = "M50 -4 C54 14 47 30 50 46", bar = 9, color = "rope" },
		{ d = "M45 10 L55 15", ink = 1.8 },
		{ d = "M45 22 L55 27", ink = 1.8 },
		{ d = "M46 34 L55 38", ink = 1.8 },
		{ d = "M50 62 C49 70 51 76 50 82", bar = 15 },
		{ d = "M50 60 C49 70 51 76 50 81", bar = 9, color = "rope" },
	}, anchorKnot, {
		{ d = "M42 80 C40 88 38 92 34 97", ink = 3 },
		{ d = "M50 82 C50 88 50 93 49 98", ink = 3 },
		{ d = "M58 80 C60 88 61 92 65 97", ink = 3 },
		{ d = "M14 70 C4 52 8 34 20 24", ink = 4.4 },
		{ d = "M9 30 C14 28 18 26 21 22 C21 28 23 32 25 36", ink = 4.4 },
	}),

	pepper = {
		{ d = "M34 40 C22 52 20 76 26 92 C38 97 62 97 74 92 C80 76 78 52 66 40 Z", fill = "cream", shade = "creamDark", cut = { 13, 4 }, ink = 5 },
		{ d = "M30 38 C28 18 36 8 50 8 C64 8 72 18 70 38 C58 43 42 43 30 38 Z", fill = "silver", shade = "silverDark", cut = { 12, 4 }, ink = 4.6 },
		{ round = { 41, 22, 2.4 }, fill = "ink" },
		{ round = { 51, 17, 2.4 }, fill = "ink" },
		{ round = { 60, 23, 2.4 }, fill = "ink" },
		{ round = { 50, 28, 2.4 }, fill = "ink" },
		{ d = "M50 52 C58 58 58 78 50 86 C42 78 42 58 50 52 Z", fill = "rust", shade = "rustDark", cut = { 5, 3 }, ink = 2.6 },
		{ d = "M50 53 C51 49 54 48 57 48", ink = 2.4 },
		{ round = { 12, 20, 3 }, fill = "ink" },
		{ round = { 20, 34, 2.4 }, fill = "ink" },
		{ round = { 88, 16, 3 }, fill = "ink" },
		{ round = { 82, 32, 2.4 }, fill = "ink" },
	},

	row = {
		{ d = "M4 82 C16 74 26 90 38 82 C50 74 60 90 72 82 C82 75 90 86 98 80", ink = 4 },
		{ d = "M12 95 C24 89 34 99 46 94", ink = 3 },
		{ d = "M90 6 L46 58", bar = 13 },
		{ d = "M91 5 L44 60", bar = 7, color = "plank" },
		{ d = "M52 48 C58 54 58 60 54 66 L36 86 C28 92 16 88 14 80 C12 74 16 68 22 64 L42 47 C46 44 49 45 52 48 Z", fill = "ochre", shade = "mustard", cut = { 5, 8 }, ink = 4.6 },
		{ d = "M44 56 L24 78", ink = 2 },
		{ d = "M83 14 L77 9", ink = 3 },
	},

	-- Канат рвётся: два конца разошлись.
	struggle = {
		{ d = "M2 34 C14 30 26 40 38 46", bar = 17 },
		{ d = "M0 33 C14 30 26 40 37 45", bar = 11, color = "rope" },
		{ d = "M98 66 C86 70 74 60 62 54", bar = 17 },
		{ d = "M100 67 C86 70 74 60 63 55", bar = 11, color = "rope" },
		{ d = "M8 28 L13 39", ink = 1.8 },
		{ d = "M20 30 L22 43", ink = 1.8 },
		{ d = "M92 72 L87 61", ink = 1.8 },
		{ d = "M80 70 L78 57", ink = 1.8 },
		{ d = "M36 41 C42 40 46 40 50 37", ink = 3 },
		{ d = "M38 46 C44 47 48 48 52 46", ink = 3 },
		{ d = "M35 51 C40 54 43 56 46 58", ink = 3 },
		{ d = "M64 50 C60 48 57 45 55 42", ink = 3 },
		{ d = "M61 55 C57 56 54 57 51 59", ink = 3 },
		{ d = "M64 60 C60 63 57 65 54 66", ink = 3 },
		{ d = "M50 26 L51 6", ink = 5 },
		{ d = "M66 32 L78 16", ink = 5 },
		{ d = "M34 30 L24 14", ink = 5 },
		{ d = "M49 74 L48 94", ink = 5 },
		{ d = "M34 70 L22 85", ink = 5 },
		{ d = "M66 72 L77 88", ink = 5 },
	},

	cut = {
		{ d = "M-2 76 C20 68 34 82 50 76 C66 70 82 82 102 74", bar = 17 },
		{ d = "M-4 76 C20 68 34 82 50 76 C66 70 82 82 104 74", bar = 11, color = "rope" },
		{ d = "M10 69 L15 79", ink = 1.8 },
		{ d = "M26 71 L30 82", ink = 1.8 },
		{ d = "M72 71 L76 82", ink = 1.8 },
		{ d = "M86 71 L91 81", ink = 1.8 },
		{ d = "M94 4 C98 8 96 14 92 18 L70 38 L60 28 L80 6 C84 2 90 0 94 4 Z", fill = "leather", shade = "leatherDark", cut = { 4, 6 }, ink = 4.4 },
		{ d = "M58 26 L73 41 C62 58 48 72 32 80 C34 62 44 42 58 26 Z", fill = "silver", shade = "silverDark", cut = { 5, 10 }, ink = 4.6 },
		{ d = "M55 24 L76 44", ink = 6 },
	},

	-- Двое берутся за одну тяжёлую вещь.
	help = {
		{ d = "M22 34 L78 34 L80 84 L20 84 Z", fill = "slate", shade = "slateDark", cut = { 12, 6 }, ink = 4.8 },
		{ round = { 50, 58, 11 }, fill = "gold", shade = "goldDark", cut = { 5, 4 }, ink = 3.4 },
		{ d = "M50 50 L50 66", ink = 2 },
		{ d = "M42 58 L58 58", ink = 2 },
		{ d = "M2 48 C10 44 22 44 29 48 C34 51 32 56 28 56 C34 58 33 63 28 63 C32 66 30 71 25 71 C18 73 9 72 2 68 Z", fill = "cream", shade = "creamDark", cut = { 3, 6 }, ink = 4 },
		{ d = "M98 48 C90 44 78 44 71 48 C66 51 68 56 72 56 C66 58 67 63 72 63 C68 66 70 71 75 71 C82 73 91 72 98 68 Z", fill = "cream", shade = "creamDark", cut = { 3, 6 }, ink = 4 },
		{ d = "M34 22 L30 10", ink = 4 },
		{ d = "M50 20 L50 6", ink = 4 },
		{ d = "M66 22 L70 10", ink = 4 },
	},

	drop = {
		{ d = "M40 8 L60 8 L60 40 L78 40 L50 74 L22 40 L40 40 Z", fill = "ochre", shade = "mustard", cut = { 11, 3 }, ink = 6 },
		{ d = "M12 90 C36 84 64 95 88 88", ink = 7 },
	},
} :: { [string]: Picture }

-- Добыча. Те же рисунки в счёте и на полке.
Art.item = {
	spoon = {
		{ d = "M58 42 L90 82 C94 88 88 95 82 90 L48 52 Z", fill = "silver", shade = "silverDark", cut = { 2, 8 }, ink = 4.6 },
		{ d = "M10 14 C22 0 46 6 56 22 C64 36 58 52 46 54 C28 56 8 42 6 26 C6 20 7 17 10 14 Z", fill = "silver", shade = "silverDark", cut = { 9, 9 }, ink = 5 },
		{ d = "M18 26 C18 20 24 15 31 16", color = "cream", ink = 5 },
	},
	watch = {
		{ d = "M50 18 C44 8 30 10 20 4", ink = 4 },
		{ d = "M42 22 L42 10 L58 10 L58 22 Z", fill = "gold", ink = 4 },
		{ round = { 50, 58, 36 }, fill = "gold", shade = "goldDark", cut = { 12, 9 }, ink = 5 },
		{ round = { 50, 58, 25 }, fill = "cream", ink = 3 },
		{ d = "M50 58 L50 41", ink = 4.4 },
		{ d = "M50 58 L62 66", ink = 4.4 },
		{ round = { 50, 58, 3.4 }, fill = "ink" },
	},
	sextant = {
		{ d = "M50 10 L88 78 C66 94 34 94 12 78 Z M50 34 L30 70 C42 76 58 76 70 70 Z", fill = "gold", shade = "goldDark", cut = { 8, 7 }, ink = 4.8 },
		{ d = "M50 14 L62 88", ink = 6 },
		{ d = "M22 80 L25 74", ink = 2 },
		{ d = "M36 86 L38 80", ink = 2 },
		{ d = "M76 81 L73 75", ink = 2 },
		{ d = "M60 24 L86 14 L90 26 L64 37 Z", fill = "leather", ink = 4 },
	},
	whistle = {
		{ d = "M44 28 L92 22 L94 42 L68 47 C74 66 60 84 40 84 C20 84 8 70 10 52 C12 38 26 30 44 28 Z", fill = "silver", shade = "silverDark", cut = { 8, 10 }, ink = 5 },
		{ d = "M52 34 L66 32 L62 44 L54 45 Z", fill = "ink" },
		{ round = { 38, 58, 11 }, fill = "ochre", ink = 3.4 },
		{ d = "M12 40 C4 32 8 20 18 18", ink = 4 },
	},
	teatin = {
		{ d = "M16 34 L84 34 L82 92 C62 96 38 96 18 92 Z", fill = "teal", shade = "tealDark", cut = { 14, 4 }, ink = 5 },
		{ d = "M12 22 C36 16 64 16 88 22 L87 37 C64 42 36 42 13 37 Z", fill = "ochre", shade = "mustard", cut = { 10, 5 }, ink = 4.6 },
		{ d = "M42 16 C42 8 58 8 58 16 Z", fill = "ochre", ink = 3.6 },
		{ d = "M50 50 C66 56 66 74 50 84 C34 74 34 56 50 50 Z", fill = "cream", ink = 3 },
		{ d = "M50 54 L50 82", ink = 2 },
	},
	bottleship = {
		{ d = "M4 40 C4 28 14 24 26 24 L64 24 C72 24 74 34 82 34 L96 34 L96 56 L82 56 C74 56 72 78 64 78 L26 78 C10 78 4 64 4 40 Z", fill = "glow", shade = "slate", cut = { 4, 11 }, ink = 5 },
		{ d = "M88 32 L98 32 L98 58 L88 58 Z", fill = "leather", ink = 3.6 },
		{ d = "M16 58 L58 58 L50 70 L24 70 Z", fill = "plank", ink = 3.4 },
		{ d = "M36 58 L36 32", ink = 3 },
		{ d = "M39 33 L54 53 L39 53 Z", fill = "cream", ink = 2.6 },
		{ d = "M33 36 L21 53 L33 53 Z", fill = "cream", ink = 2.6 },
	},
	helmet = {
		{ d = "M16 80 L84 80 L90 94 L10 94 Z", fill = "bronze", shade = "bronzeDark", cut = { 12, 3 }, ink = 4.6 },
		{ round = { 50, 46, 38 }, fill = "bronze", shade = "bronzeDark", cut = { 14, 10 }, ink = 5 },
		{ round = { 50, 48, 21 }, fill = "gold", ink = 3.6 },
		{ round = { 50, 48, 15 }, fill = "teal", shade = "tealDark", cut = { 6, 5 }, ink = 3 },
		{ d = "M42 45 C43 41 46 38 50 38", color = "cream", ink = 3.6 },
		{ round = { 17, 46, 6 }, fill = "gold", ink = 3 },
		{ round = { 83, 46, 6 }, fill = "gold", ink = 3 },
	},
	accordion = {
		{ d = "M26 28 L74 22 L76 82 L24 76 Z", fill = "cream", shade = "creamDark", cut = { 6, 8 }, ink = 4 },
		{ d = "M36 26 L35 78", ink = 3 },
		{ d = "M46 25 L46 79", ink = 3 },
		{ d = "M56 24 L57 80", ink = 3 },
		{ d = "M66 23 L68 81", ink = 3 },
		{ d = "M6 24 L28 20 L28 84 L6 80 Z", fill = "rust", shade = "rustDark", cut = { 6, 8 }, ink = 4.8 },
		{ d = "M72 14 L94 18 L94 86 L72 90 Z", fill = "rust", shade = "rustDark", cut = { 6, 10 }, ink = 4.8 },
		{ round = { 83, 34, 4 }, fill = "cream", ink = 2 },
		{ round = { 83, 50, 4 }, fill = "cream", ink = 2 },
		{ round = { 83, 66, 4 }, fill = "cream", ink = 2 },
	},
	harpoon = {
		{ d = "M8 92 L66 34", bar = 12 },
		{ d = "M6 94 L68 32", bar = 6, color = "plank" },
		{ d = "M94 6 L88 42 L76 32 L64 46 L54 36 L68 24 L58 12 Z", fill = "silver", shade = "silverDark", cut = { 6, 8 }, ink = 4.8 },
		{ d = "M30 60 C24 72 40 70 34 82 C30 90 44 92 52 86", bar = 9 },
		{ d = "M30 60 C24 72 40 70 34 82 C30 90 44 92 52 86", bar = 4.4, color = "rope" },
	},
	bell = bell,
	-- Носовая фигура: русалка с фонарём, один силуэт.
	figurehead = {
		{ d = "M30 96 C22 78 30 66 40 56 C30 50 28 36 36 26 C44 14 62 16 66 28 C70 40 64 50 58 54 C74 60 82 76 74 96 Z", fill = "plank", shade = "plankDark", cut = { 10, 4 }, ink = 5 },
		{ d = "M34 28 C22 34 22 56 28 66 C34 60 32 42 40 32 C48 26 58 26 66 32 C68 18 56 8 46 10 C38 12 34 20 34 28 Z", fill = "ochre", shade = "mustard", cut = { 5, 6 }, ink = 4 },
		{ d = "M44 38 L48 38", ink = 2.6 },
		{ d = "M56 38 L60 38", ink = 2.6 },
		{ d = "M48 46 C51 48 54 48 57 46", ink = 2.2 },
		{ d = "M36 76 C44 70 60 70 70 76", ink = 2.2 },
		{ d = "M34 86 C44 80 62 80 74 86", ink = 2.2 },
	},
	safe = {
		{ d = "M20 88 L20 96 M80 88 L80 96", bar = 9 },
		{ d = "M8 12 L92 10 L94 90 L7 91 Z", fill = "slate", shade = "slateDark", cut = { 12, 9 }, ink = 5.4 },
		{ d = "M20 24 L80 23 L81 78 L19 79 Z", ink = 3 },
		{ round = { 46, 51, 15 }, fill = "gold", shade = "goldDark", cut = { 6, 5 }, ink = 4 },
		{ d = "M46 40 L46 62", ink = 2.6 },
		{ d = "M35 51 L57 51", ink = 2.6 },
		{ d = "M70 42 L70 62", ink = 5 },
	},
	heart = heart,
} :: { [string]: Picture }
for id, picture in Trinkets.extra do
	Art.item[id] = picture
end
Art.favour = Trinkets.favour
Art.pile = Trinkets.pile
Art.tray = Trinkets.tray
Art.action.pot = Art.action.pepper

-- Любая вещь, которую держат или просят, по имени.
function Art.thing(id: string): Picture?
	return Art.item[id] or Art.favour[id] or Art.action[id]
end

Art.tub = tub
Art.heart = heart
Art.mouth = Art.action.dive
Art.cup = Art.action.give

-- Пуговица с куртки: рог, четыре дырки, нитки крест-накрест.
Art.button = {
	{ round = { 50, 50, 42 }, fill = "leather", shade = "leatherDark", cut = { 14, 11 }, ink = 7 },
	{ round = { 50, 50, 28 }, ink = 3 },
	{ d = "M40 40 L60 60", color = "rope", bar = 8 },
	{ d = "M60 40 L40 60", color = "rope", bar = 8 },
} :: Picture

-- Прощённый промах: пуговица повисла на нитке и треснула.
Art.crack = {
	{ d = "M54 10 L46 30 L58 44 L48 62 L56 88", color = "cream", ink = 5 },
} :: Picture

-- На месте оторванной пуговицы: нитки.
Art.threads = {
	{ d = "M38 40 C46 46 52 54 64 58", color = "leather", bar = 6 },
	{ d = "M62 38 C54 48 48 54 36 62", color = "leather", bar = 6 },
	{ d = "M50 50 C54 62 48 70 54 82", color = "leather", bar = 5 },
} :: Picture

Art.star = {
	{
		d = "M50 4 C54 16 59 27 64 34 C74 35 86 35 96 38 C89 46 79 54 73 61 C75 72 79 84 81 94 C70 90 60 83 50 78 C40 83 30 90 19 94 C21 84 25 72 27 61 C21 54 11 46 4 38 C14 35 26 35 36 34 C41 27 46 16 50 4 Z",
		fill = "gold",
		shade = "goldDark",
		cut = { 9, 8 },
		ink = 6,
	},
} :: Picture

Art.coin = {
	{ round = { 50, 50, 42 }, fill = "gold", shade = "goldDark", cut = { 13, 10 }, ink = 7 },
	{ round = { 50, 50, 29 }, ink = 3 },
	{ d = "M42 34 C44 48 42 60 38 72", ink = 6 },
	{ d = "M60 34 C62 48 60 60 56 72", ink = 6 },
} :: Picture

-- Часы со стены моржа: деревянный обод, белое поле, двенадцать рисок.
local clock: Picture = {
	{ d = "M22 24 C16 10 4 14 8 28 Z M78 24 C84 10 96 14 92 28 Z", fill = "gold", ink = 3.6 },
	{ round = { 50, 52, 44 }, fill = "hull", shade = "hullDark", cut = { 9, 8 }, ink = 5 },
	{ round = { 50, 52, 34 }, fill = "cream", ink = 3 },
}
for i = 0, 11 do
	local a = i / 12 * math.pi * 2
	local inner = if i % 3 == 0 then 25 else 28
	table.insert(clock, {
		d = `M{50 + math.sin(a) * inner} {52 - math.cos(a) * inner} L{50 + math.sin(a) * 31} {52 - math.cos(a) * 31}`,
		ink = if i % 3 == 0 then 3.4 else 1.8,
	})
end
Art.clock = clock

-- Знак «!» над тем, кого заметили.
Art.alarm = {
	-- кремовый ободок: знак виден и на тёмном, и на рыжем
	{ d = "M27 2 C42 -8 62 -5 76 4 C74 30 69 50 64 68 C74 78 66 100 50 100 C34 100 26 78 36 68 C31 50 27 30 27 2 Z", fill = "cream", ink = 5 },
	{ d = "M34 6 C44 0 60 2 68 8 C66 28 62 46 58 62 L42 62 C38 46 34 28 34 6 Z", fill = "ember", shade = "rust", cut = { 9, 4 }, ink = 6 },
	{ round = { 50, 82, 12 }, fill = "ember", shade = "rust", cut = { 6, 5 }, ink = 6 },
} :: Picture

-- Глаз открывается, пока тебя видно: пять кадров, от щёлки до круглого.
local function eye(open: number): Picture
	local up, low = 50 - 38 * open, 50 + 30 * open
	local lid = `M4 52 C22 {up} 78 {up} 96 52 C78 {low} 22 {low} 4 52 Z`
	local out: Picture = {
		{ d = lid, fill = "cream", ink = 6 },
	}
	local r = math.min(20, 27 * open)
	if r > 5 then
		table.insert(out, { round = { 50, 50, r }, fill = "ochre", shade = "mustard", cut = { 7, 5 }, ink = 3.4 })
		table.insert(out, { round = { 50, 50, r * 0.45 }, fill = "ink" })
	end
	local brow = up + 6
	table.insert(out, { d = `M14 {brow + 14} C30 {brow - 4} 66 {brow - 6} 84 {brow + 10}`, ink = 6 })
	return out
end
Art.eye = { eye(0.16), eye(0.4), eye(0.62), eye(0.84), eye(1.05) }

-- Иллюминаторы выбора уровня.
Art.port = {
	{ round = { 50, 50, 44 }, fill = "gold", shade = "goldDark", cut = { 12, 9 }, ink = 6 },
	{ round = { 50, 50, 30 }, fill = "slateDark", ink = 4 },
} :: Picture
Art.portShut = {
	{ round = { 50, 50, 44 }, fill = "hull", shade = "hullDark", cut = { 12, 9 }, ink = 6 },
	{ d = "M24 34 L76 34", ink = 3 },
	{ d = "M18 50 L82 50", ink = 3 },
	{ d = "M24 66 L76 66", ink = 3 },
	{ d = "M34 14 L66 86", bar = 9 },
	{ d = "M33 12 L67 88", bar = 4, color = "plank" },
} :: Picture

-- Колотушка: голос за гонг.
Art.mallet = {
	{ d = "M50 50 L50 96", bar = 15 },
	{ d = "M50 50 L50 97", bar = 7, color = "plank" },
	{ round = { 50, 32, 27 }, fill = "rope", shade = "ropeDark", cut = { 10, 8 }, ink = 7 },
	{ d = "M34 22 C44 30 56 30 68 22", ink = 3 },
	{ d = "M30 38 C42 46 58 46 70 38", ink = 3 },
} :: Picture

-- Золотые лучи вокруг того, кто несёт Сердце.
Art.rays = {
	{ d = "M46 12 L54 12 L50 -10 Z", fill = "gold", ink = 3 },
	{ d = "M74 20 L80 26 L96 6 Z", fill = "gold", ink = 3 },
	{ d = "M88 46 L88 54 L112 50 Z", fill = "gold", ink = 3 },
	{ d = "M26 20 L20 26 L4 6 Z", fill = "gold", ink = 3 },
	{ d = "M12 46 L12 54 L-12 50 Z", fill = "gold", ink = 3 },
} :: Picture

return Art
