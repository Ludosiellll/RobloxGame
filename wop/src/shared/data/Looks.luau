--!strict
-- Чем показан каждый герой словаря: тело, голова, хвост, что уже слеплено (has — вещи, которые второй раз не вешаем).
-- c — краски: a, b, c — цвета слова, s кожа, k тёмный из второго цвета, w как слеплено, y r g t o p — жёлтый, красный, зелёный, голубой, оранжевый, розовый.
local People = require("./LooksPeople") :: { [string]: any }
local Beasts = require("./LooksBeasts") :: { [string]: any }
local Things = require("./LooksThings") :: { [string]: any }

local Looks = {}
Looks.all = {} :: { [string]: any }
for _, list in { People, Beasts, Things } do
	for id, look in list do
		Looks.all[id] = look
	end
end
-- незнакомое слово: вид по семейству
local ANY: { [string]: { string } } = {
	biped = { "нечто1", "гоблин", "пришелец", "обезьян" }, beast = { "монстр", "волк", "кот" }, bird = { "птиц", "ворон" }, dragon = { "дракон" }, serpent = { "змея", "черв" }, blob = { "нечто2", "нечто3" }, machine = { "машин" }, thing = { "вещь" },
}
function Looks.find(f: any, family: string): any
	if f.id and Looks.all[f.id] then
		return Looks.all[f.id]
	end
	local list, n = ANY[family] or ANY.blob, 0
	for i = 1, #(f.name or "") do
		n += string.byte(f.name, i)
	end
	return Looks.all[list[n % #list + 1]] or {}
end

return Looks
