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

-- лицо покоя: у каждого свой нрав, злость остаётся для замаха
local REST: { [string]: string } = {}
for mood, ids in {
	sly = "лис кот енот ниндз ведьм гоблин бабушк пират змея ворон крыс обезьян шпион дьявол демон угор чайк эльф",
	smug = "блогер королев рэпер павлин ковбо лам верблюд курьер школьник гоночн страус фламинго попуга фотоаппарат смартфон видеокарт алмаз",
	proud = "рыцар корол супергеро лев орёл бог качок единорог лошад виверн феникс пожарн танк олен полиц ракет монет",
	brave = "мам малыш мыш хомяк кролик овц ёж утк такс мальчик нуб нло пузыр яйц пельмен будильник дрон рыб лягуш картошк",
	joy = "клоун санта спанчбоб снеговик смайл собак дельфин солнц торт мяч мальчик футболист шут подар попкорн пончик корги",
	kind = "врач повар ангел пап девушк капибар панд коал бабочк пчел дедушк слон кит облак коров учител чайник такси мороженое сердц пчел",
	stern = "самура солдат голем викинг боксёр строител шахтёр медвед бык носорог волк сов бегемот минотавр космонавт грузовик поезд краб холодильник камен сейф крокодил",
	glum = "скелет муми зомби призрак пингвин осёл рыбак программист туч черв медуз кактус унитаз планет лун огурц лук жираф",
	bored = "черепах улитк ленивец фермер пришелец робот гус автобус диван шкаф подушк нейросет компьютер хлеб носок скунс голуб дон книг",
	goofy = "слиз тролл сумоист гном кур курица кенгуру сосиск кракен банан дрон муха зебр ламп фри блин коз свин огон",
	angry = "орк цербер акул дракон годзилл динозавр монстр горилл вампир оса метеорит вирус бомб гидр тигр скорпион вулкан торнадо экскаватор",
} :: { [string]: string } do
	for id in ids:gmatch("%S+") do
		REST[id] = mood
	end
end
local OTHER = { "smug", "brave", "goofy", "stern", "kind", "bored", "joy", "sly", "glum" }
-- нрав из слов игрока сильнее; то, что словарь ставит сам по меткам, не считается
function Looks.rest(f: any, look: any): string
	local t = f.tags or {}
	local usual = if t.cute then "happy" elseif t.sly then "sly" elseif t.scary or t.monster or t.predator then "angry" else "calm"
	if f.mood and f.mood ~= usual and f.mood ~= "calm" then
		return f.mood
	end
	local n = 0
	for i = 1, #(f.id or f.name or "") do
		n += string.byte(f.id or f.name, i)
	end
	return look.rest or REST[f.id or ""] or OTHER[n % #OTHER + 1]
end

return Looks
