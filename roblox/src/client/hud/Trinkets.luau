--!strict
-- Рисунки мелочи, которой нет на полке трофеев, и вещей из просьб хозяина. Поле то же: 100 × 100.

local Ink = require("./Ink")

type Picture = Ink.Picture

local Trinkets = {}

Trinkets.extra = {
	compass = {
		{ d = "M42 12 C42 2 58 2 58 12", ink = 5 },
		{ round = { 50, 55, 41 }, fill = "gold", shade = "goldDark", cut = { 12, 9 }, ink = 5 },
		{ round = { 50, 55, 29 }, fill = "cream", ink = 3.4 },
		{ d = "M66 38 L56 61 L50 55 L44 49 Z", fill = "ember", ink = 2.6 },
		{ d = "M34 72 L44 49 L56 61 Z", fill = "slateDark", ink = 2.6 },
		{ d = "M50 28 L50 33 M50 77 L50 82 M23 55 L28 55 M72 55 L77 55", ink = 2.6 },
	},
	duck = {
		{ d = "M12 54 C6 46 4 40 6 36 C16 42 26 46 36 46 C30 40 28 30 32 22 C38 8 60 6 68 20 C73 30 70 40 64 46 C80 50 92 62 88 76 C84 90 66 95 48 95 C24 95 10 80 12 54 Z", fill = "gold", shade = "goldDark", cut = { 9, 9 }, ink = 5 },
		{ d = "M69 24 C78 22 88 25 95 30 C89 37 78 39 69 37 Z", fill = "ember", shade = "rust", cut = { 2, 5 }, ink = 4 },
		{ round = { 55, 24, 4.4 }, fill = "ink" },
		{ d = "M34 62 C44 56 60 58 66 66 C60 78 42 80 34 70", ink = 3.4 },
	},
	mug = {
		{ d = "M70 36 C94 32 96 72 70 72", bar = 15 },
		{ d = "M70 37 C90 35 91 69 70 71", bar = 7, color = "silver" },
		{ d = "M14 22 L74 22 L72 90 C56 95 32 95 16 90 Z", fill = "silver", shade = "silverDark", cut = { 14, 5 }, ink = 5 },
		{ d = "M12 18 C30 14 58 14 76 18 L75 29 C58 32 30 32 13 29 Z", fill = "teal", shade = "tealDark", cut = { 8, 4 }, ink = 4 },
		{ d = "M15 76 C32 80 56 80 73 76", ink = 3 },
		{ d = "M26 40 L27 64", color = "cream", ink = 5 },
	},
	candle = {
		{ d = "M50 0 C62 12 65 22 58 31 C54 36 46 36 42 31 C35 22 42 12 50 0 Z", fill = "gold", shade = "ember", cut = { 6, 4 }, ink = 4 },
		{ d = "M50 30 L50 40", ink = 4 },
		{ d = "M36 40 C44 36 56 36 64 40 L63 52 C60 58 58 50 55 56 L55 78 L36 78 Z M36 40 L36 78 L63 78 L63 48", fill = "cream", shade = "creamDark", cut = { 7, 3 }, ink = 4.4 },
		{ d = "M8 78 C24 74 76 74 92 78 C90 92 72 97 50 97 C28 97 10 92 8 78 Z", fill = "bronze", shade = "bronzeDark", cut = { 9, 7 }, ink = 5 },
		{ d = "M88 80 C100 74 102 92 86 90", ink = 4.4 },
	},
	jam = {
		{ d = "M20 38 C14 44 13 54 14 66 C15 82 18 92 26 94 C42 97 58 97 74 94 C82 92 85 82 86 66 C87 54 86 44 80 38 Z", fill = "rust", shade = "rustDark", cut = { 13, 7 }, ink = 5 },
		{ d = "M12 20 C36 12 64 12 88 20 L94 36 C84 32 80 42 70 36 C62 42 56 36 50 40 C42 36 36 42 30 36 C20 42 16 32 6 36 Z", fill = "cream", shade = "creamDark", cut = { 6, 6 }, ink = 4.6 },
		{ d = "M20 28 C40 33 60 33 80 28", color = "ember", bar = 6 },
		{ d = "M32 56 L68 56 L67 80 L33 80 Z", fill = "cream", ink = 3.4 },
		{ round = { 46, 69, 6 }, fill = "ember", ink = 2.6 },
		{ round = { 56, 66, 6 }, fill = "ember", ink = 2.6 },
	},
	herring = {
		{ d = "M66 46 L96 22 C92 36 92 60 98 76 L66 58 Z", fill = "slate", shade = "slateDark", cut = { 3, 8 }, ink = 5 },
		{ d = "M4 52 C14 32 38 28 72 46 C76 50 76 54 72 58 C40 76 16 74 4 52 Z", fill = "silver", shade = "silverDark", cut = { 4, 9 }, ink = 5 },
		{ d = "M26 38 C32 46 32 58 26 66", ink = 3.4 },
		{ round = { 16, 49, 3.8 }, fill = "ink" },
		{ d = "M40 44 C44 48 44 54 40 58 M52 45 C56 49 56 54 52 58", ink = 2.8 },
		{ d = "M38 32 C46 22 54 24 58 36", fill = "slate", ink = 4 },
	},
	boot = {
		{ d = "M30 6 L74 8 L70 54 C78 62 92 64 96 76 C97 84 95 90 92 92 L28 92 C26 70 30 34 30 6 Z", fill = "leather", shade = "leatherDark", cut = { 11, 6 }, ink = 5 },
		{ d = "M26 84 L95 84 L94 96 L56 96 L54 90 L46 90 L45 97 L25 97 Z", fill = "slateDark", ink = 4 },
		{ d = "M26 4 L78 5 L76 22 L27 20 Z", fill = "ochre", shade = "mustard", cut = { 7, 5 }, ink = 4.4 },
		{ d = "M52 56 C58 54 64 56 68 60 M50 44 C56 42 62 43 67 46", ink = 3 },
	},
	lantern = {
		{ d = "M28 22 C26 -4 74 -4 72 22", ink = 5 },
		{ d = "M34 20 L66 20 L76 34 L24 34 Z", fill = "bronze", shade = "bronzeDark", cut = { 9, 3 }, ink = 4.6 },
		{ d = "M26 34 L74 34 C80 48 80 64 74 80 L26 80 C20 64 20 48 26 34 Z", fill = "glow", shade = "ochre", cut = { 9, 5 }, ink = 5 },
		{ d = "M50 44 C58 52 60 60 55 68 C52 72 48 72 45 68 C40 60 44 52 50 44 Z", fill = "ember", ink = 3 },
		{ d = "M37 35 C34 50 34 64 37 79 M63 35 C66 50 66 64 63 79", ink = 3 },
		{ d = "M18 80 L82 80 L86 96 L14 96 Z", fill = "bronze", shade = "bronzeDark", cut = { 10, 5 }, ink = 5 },
	},
	-- Дедушка: усы, бивни, котелок. Рама овальная.
	portrait = {
		{ round = { 50, 50, 42, 48 }, fill = "gold", shade = "goldDark", cut = { 9, 8 }, ink = 5 },
		{ round = { 50, 50, 31, 37 }, fill = "tealDark", ink = 3.4 },
		{ d = "M27 78 C28 62 36 60 50 60 C64 60 72 62 73 78 C66 84 58 87 50 87 C42 87 34 84 27 78 Z", fill = "ochre", ink = 3 },
		{ d = "M34 44 C34 30 66 30 66 44 C70 58 62 68 50 68 C38 68 30 58 34 44 Z", fill = "slate", shade = "slateDark", cut = { 5, 4 }, ink = 3.4 },
		{ d = "M42 56 L46 56 L45 70 Z M54 56 L58 56 L55 70 Z", fill = "cream", ink = 2.2 },
		{ d = "M50 50 C40 48 34 52 33 58 C40 62 48 60 50 54 C52 60 60 62 67 58 C66 52 60 48 50 50 Z", fill = "cream", ink = 2.6 },
		{ d = "M30 34 L70 34 L64 31 C64 20 36 20 36 31 Z", fill = "leather", ink = 3 },
	},
	globe = {
		{ d = "M22 12 C-6 38 6 80 42 84", bar = 11 },
		{ d = "M23 13 C-4 39 7 79 42 83", bar = 5, color = "gold" },
		{ round = { 54, 42, 34 }, fill = "teal", shade = "tealDark", cut = { 11, 8 }, ink = 5 },
		{ d = "M42 14 C54 12 60 20 54 28 C50 34 40 30 36 38 C30 40 27 32 30 26 Z", fill = "plank", ink = 2.6 },
		{ d = "M58 40 C70 36 80 42 78 54 C72 66 62 66 60 56 C56 52 54 44 58 40 Z", fill = "plank", ink = 2.6 },
		{ d = "M50 76 L50 86", bar = 10 },
		{ d = "M24 86 C36 82 66 82 78 86 L80 97 L22 97 Z", fill = "leather", shade = "leatherDark", cut = { 8, 4 }, ink = 4.6 },
	},
} :: { [string]: Picture }

Trinkets.favour = {
	-- солонка с ложечкой: открытая горка соли
	salt = {
		{ d = "M66 34 L88 4", bar = 11 },
		{ d = "M66 35 L88 5", bar = 5, color = "silver" },
		{ d = "M20 46 C28 26 44 20 54 22 C66 24 76 34 80 46 Z", fill = "cream", shade = "creamDark", cut = { 8, 4 }, ink = 4.6 },
		{ d = "M8 44 L92 44 C92 66 80 78 64 82 L36 82 C20 78 8 66 8 44 Z", fill = "teal", shade = "tealDark", cut = { 12, 7 }, ink = 5 },
		{ d = "M30 82 L70 82 L76 95 L24 95 Z", fill = "teal", ink = 4.4 },
		{ d = "M16 56 C36 62 64 62 84 56", color = "cream", bar = 5 },
		{ round = { 44, 34, 1.8 }, fill = "ink" },
		{ round = { 56, 30, 1.8 }, fill = "ink" },
		{ round = { 62, 39, 1.8 }, fill = "ink" },
	},
	-- часовой ключ: две петли-бабочки
	key = {
		{ d = "M44 44 L56 44 L56 84 L44 84 Z", fill = "gold", shade = "goldDark", cut = { 5, 0 }, ink = 4.6 },
		{ d = "M38 80 L62 80 L62 96 L38 96 Z", fill = "gold", shade = "goldDark", cut = { 7, 5 }, ink = 4.6 },
		{ d = "M50 46 C40 58 6 56 5 30 C4 6 38 6 50 28 C62 6 96 6 95 30 C94 56 60 58 50 46 Z M22 24 C14 28 16 42 28 42 C36 42 40 38 42 35 C38 28 30 20 22 24 Z M78 24 C86 28 84 42 72 42 C64 42 60 38 58 35 C62 28 70 20 78 24 Z", fill = "gold", shade = "goldDark", cut = { 7, 6 }, ink = 4.8 },
	},
	-- клетчатая тряпочка, уголок загнут
	cloth = {
		{ d = "M12 24 C30 14 50 26 70 14 C82 10 92 18 90 32 C84 50 94 66 86 84 C68 92 48 80 30 90 C16 94 6 86 10 70 C16 54 4 40 12 24 Z", fill = "cream", shade = "creamDark", cut = { 8, 8 }, ink = 5 },
		{ d = "M32 22 C30 44 36 64 32 88 M66 17 C64 40 70 60 66 84", color = "teal", bar = 7 },
		{ d = "M11 44 C34 38 60 50 88 40 M12 70 C36 64 62 74 88 66", color = "teal", bar = 7 },
		{ d = "M90 30 C74 30 68 26 70 14 C80 12 90 18 90 30 Z", fill = "creamDark", ink = 4 },
	},
	pillow = {
		{ d = "M8 22 C20 28 34 20 50 22 C66 20 80 28 92 22 C97 24 92 34 90 50 C92 66 97 76 92 80 C80 76 66 84 50 82 C34 84 20 76 8 80 C3 76 8 66 10 50 C8 34 3 24 8 22 Z", fill = "cream", shade = "creamDark", cut = { 9, 9 }, ink = 5 },
		{ d = "M26 24 C24 42 24 62 26 79 M50 22 C49 42 49 62 50 82 M74 24 C76 42 76 62 74 79", color = "slate", bar = 6 },
		{ d = "M12 25 C16 30 19 33 24 35 M88 25 C84 30 81 33 76 35", ink = 3 },
	},
} :: { [string]: Picture }

-- Куча добра: столько вещей нужно вынести ради третьей звезды.
Trinkets.pile = {
	{ d = "M18 70 L30 12 C31 4 42 4 42 12 L40 70 Z", fill = "silver", shade = "silverDark", cut = { 4, 4 }, ink = 4.4 },
	{ round = { 66, 36, 21 }, fill = "gold", shade = "goldDark", cut = { 8, 6 }, ink = 5 },
	{ round = { 66, 36, 12 }, fill = "cream", ink = 3 },
	{ d = "M66 28 L66 37 L72 40", ink = 3.4 },
	{ d = "M36 40 L62 44 L58 76 L32 72 Z", fill = "teal", shade = "tealDark", cut = { 7, 5 }, ink = 4.6 },
	{ d = "M2 92 C6 72 20 62 32 66 C42 56 62 58 68 66 C82 62 94 74 98 92 C70 98 30 98 2 92 Z", fill = "ochre", shade = "mustard", cut = { 8, 8 }, ink = 5 },
	{ round = { 28, 82, 8 }, fill = "gold", ink = 3.4 },
	{ round = { 50, 78, 8 }, fill = "gold", ink = 3.4 },
	{ round = { 72, 83, 8 }, fill = "gold", ink = 3.4 },
} :: Picture

-- Поднос: вещь на нём подают хозяину.
Trinkets.tray = {
	{ d = "M4 74 C26 66 74 66 96 74 C94 88 72 94 50 94 C28 94 6 88 4 74 Z", fill = "silver", shade = "silverDark", cut = { 6, 7 }, ink = 5 },
	{ d = "M16 77 C36 72 64 72 84 77", ink = 2.6 },
} :: Picture

return Trinkets
