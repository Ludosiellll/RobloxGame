--!strict
-- Весь вид игры в одном месте: краски, шрифты, картинки, наклон. Сейчас — «Таблички фанатов»: картонки, маркер, болельщики.
-- Другой вид — другой файл с теми же именами; рисует по нему Ui. Картинки — store/img/ui_*.png (листы рисует tools/paper.mjs), номера даёт загрузка (upload в tools/store.py).
local hex = Color3.fromHex
local Style = {}

-- Краски текста и листов. Текст тёмный: всё написано на бумаге.
Style.C = {
	plate = hex("#f7f3e9"), plate2 = hex("#ecdfc4"), shelf = hex("#8fd3ee"), bench = hex("#d9ecf2"), veil = hex("#c79a62"), line = hex("#a98a5e"),
	text = hex("#17151a"), dim = hex("#5b4a36"), ink = hex("#17151a"), soft = hex("#5f584d"), quiet = hex("#3d3830"), light = hex("#fffaf0"),
	paper = hex("#ffe63a"), label = hex("#fbf8f0"), label2 = hex("#d8d2c4"), tape = hex("#efe6bd"),
	bad = hex("#d0202e"), good = hex("#1f8a3b"), wood = hex("#a8713f"), gold = hex("#ffd21f"), blue = hex("#1c4fd8"), red = hex("#e3202f"),
}
-- Цвета плакатного картона. main — главная кнопка, по одной на экран.
Style.paint = {
	main = hex("#ff62a8"), white = hex("#fbf8f0"), yellow = hex("#ffe63a"), green = hex("#a9e93a"), orange = hex("#ffa23a"), blue = hex("#62cdff"), card = hex("#cf9f63"), off = hex("#d9cfb8"), gold = hex("#ffd21f"),
} :: { [string]: Color3 }

-- Шрифты. brush и marker — от руки: в Permanent Marker нет кириллицы, поэтому русские слова пишет Amatic SC, обведённый своим же цветом.
-- k — во сколько раз крупнее названного кегля (буквы узкие), wrap — то же для текста в несколько строк, fat — толщина обводки в долях кегля.
local function family(name: string, weight: Enum.FontWeight): Font
	return Font.new(`rbxasset://fonts/families/{name}.json`, weight)
end
export type Face = { font: Font, width: string, k: number, wrap: number, fat: number }
Style.faces = {
	brush = { font = family("AmaticSC", Enum.FontWeight.Bold), width = "brush", k = 1.48, wrap = 1.26, fat = 0.024 },
	marker = { font = family("PermanentMarker", Enum.FontWeight.Regular), width = "marker", k = 1.16, wrap = 1.1, fat = 0 },
	poster = { font = family("Oswald", Enum.FontWeight.Bold), width = "poster", k = 1.2, wrap = 1.1, fat = 0 },
	print = { font = family("SourceSansPro", Enum.FontWeight.Bold), width = "print", k = 1.06, wrap = 1.02, fat = 0 },
} :: { [string]: Face }
-- чем пишет каждый стиль: hand — рукой (brush или marker по буквам), loud — крупно в мире с белым краем (poster или marker), print — печатный
Style.write = { body = "print", bold = "hand", black = "hand", mono = "hand", loud = "loud" } :: { [string]: string }

-- Картинки: лист и вырезы на нём { x, y, ширина, высота }. slice — поля, которые не тянутся, в точках картинки; картинка вдвое плотнее экрана.
Style.sheet = { paper = "rbxassetid://107529027402439", wall = "rbxassetid://98367424742641", toys = "rbxassetid://84698780217759", fans = "rbxassetid://77346906754027" } :: { [string]: string }
Style.dense = 0.5
Style.cut = {
	board1 = { 4, 4, 406, 207 }, board2 = { 416, 4, 406, 207 }, board3 = { 4, 216, 406, 207 }, board4 = { 416, 216, 406, 207 },
	arrow = { 4, 428, 406, 140 }, strip = { 416, 428, 406, 111 },
	tape = { 836, 8, 182, 46 }, under = { 416, 548, 398, 48 }, cross = { 836, 64, 160, 160 }, down = { 836, 220, 160, 150 }, tick = { 836, 376, 164, 146 }, ring = { 536, 716, 180, 160 },
	scribble = { 4, 596, 1000, 42 }, rim = { 4, 648, 400, 60 }, burst = { 4, 716, 212, 214 }, dot = { 224, 716, 132, 132 }, dash = { 364, 716, 30, 62 }, box = { 404, 716, 112, 112 },
} :: { [string]: { number } }
Style.slice = { board = { 46, 46, 46, 50 }, arrow = { 40, 40, 72, 46 }, strip = { 40, 34, 40, 38 }, rim = { 30, 20, 30, 20 } } :: { [string]: { number } } -- слева, сверху, справа, снизу
Style.boards = 4 -- сколько разных картонок

-- Наклейки: клетки 204 × 204, по пять в ряд. toy — какая наклейка стоит вместо значка на кнопке.
Style.cell = 204
Style.toys = { "glove", "shield", "shoes", "coins", "coin", "gift", "clock", "star", "marker", "friends", "album", "cup", "crown", "cage", "flames", "ladder", "mega", "ghost", "moon", "retry", "box", "gear", "cash", "chest", "hat" }
Style.toy = { fight = "glove", guard = "shield", dodge = "shoes", token = "coins", gift = "gift", clock = "clock", star = "star", pen = "marker", friend = "friends", album = "album", cup = "cup", crown = "crown", bag = "cash", heat = "flames", shadow = "ghost", shop = "chest", moon = "moon", crate = "box", share = "mega", war = "mega", ladder = "ladder", gear = "gear", cage = "cage", day = "retry", retry = "retry" } :: { [string]: string }
-- Болельщики по пояс, руки вверх: держат табличку за нижний край. Клетки 256 × 256, по четыре в ряд.
Style.fans = { "cap", "beard", "sign", "finger", "scarf", "corn" }
Style.fan = 256

-- Наклон табличек, градусы: чем шире лист, тем меньше
Style.tilt = { 1.6, -1.3, 0.9, -1.9, 1.2, -0.7 }

return Style
