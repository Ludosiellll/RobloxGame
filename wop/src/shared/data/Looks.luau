--!strict
-- Чем показан каждый герой словаря: тело, голова, хвост, что уже слеплено (has — вещи, которые второй раз не вешаем).
-- c — краски: a, b, c — цвета слова, s кожа, k тёмный из второго цвета, w как слеплено, y r g t o p — жёлтый, красный, зелёный, голубой, оранжевый, розовый.
local People = require("./LooksPeople") :: { [string]: any }
local Beasts = require("./LooksBeasts") :: { [string]: any }
local Things = require("./LooksThings") :: { [string]: any }

local Looks = {}
Looks.all = { dream = {} } :: { [string]: any } -- dream: тело — модель от Roblox (rig/Fit), своего вида нет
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
local function byWord(lists: { [string]: string }): { [string]: string }
	local out = {}
	for key, ids in lists do
		for id in ids:gmatch("%S+") do
			out[id] = key
		end
	end
	return out
end
local REST = byWord({
	sly = "лис кот енот ниндз ведьм гоблин бабушк пират змея ворон крыс шпион дьявол угор чайк эльф телефон глаз-летун",
	smug = "блогер королев рэпер павлин ковбо лам верблюд курьер школьник гоночн страус попуга фотоаппарат видеокарт алмаз акул-кроссовк заяц-качок",
	proud = "рыцар корол супергеро лев орёл бог качок единорог лошад виверн феникс пожарн танк олен полиц ракет монет король-слиз кофе-балерин фламинго",
	brave = "мам утк такс мальчик нло яйц дрон рыб ёж пельмен",
	joy = "клоун санта спанчбоб снеговик смайл собак дельфин солнц торт мяч футболист шут подар попкорн пончик корги скейтер-скелет длиннорук",
	kind = "врач повар ангел пап девушк капибар панд коал бабочк пчел дедушк слон кит облак коров учител чайник такси мороженое морожен сердц аксолотл пухляк",
	stern = "самура солдат голем викинг боксёр строител шахтёр медвед бык носорог волк сов бегемот минотавр грузовик поезд краб холодильник камен сейф крокодил",
	glum = "скелет муми пингвин осёл рыбак туч черв медуз кактус унитаз планет огур лук жираф взрывун унитаз-голов",
	bored = "черепах улитк фермер пришелец робот гус автобус шкаф нейросет компьютер хлеб носок скунс голуб дом книг робот-пылесос тв-человек",
	goofy = "слиз тролл сумоист гном кур кенгуру сосиск кракен банан зебр ламп фри блин коз свин огон обезьян лягуш картошк",
	sleepy = "кроват подушк лун ленивец программист зомби будильник диван одеял хомяк",
	scared = "мыш кролик овц малыш призрак пузыр космонавт космонавт-подозрительн нуб пугал свеч стекл",
	mad = "вирус муха белк бомб энергетик крокодил-самолёт бензопил-человек зубастик торнадо заводн-зверь поезд-паук цветок-зубаст рупорник",
	angry = "орк цербер акул дракон кайдзю динозавр монстр горилл вампир оса метеорит гидр тигр скорпион вулкан экскаватор демон домашк мимик дракон-трёхголов",
})
local OTHER = { "smug", "mad", "goofy", "stern", "kind", "sleepy", "joy", "sly", "scared", "proud", "brave", "glum", "bored", "angry" }
-- как стоит: сначала слово, потом нрав, потом имя
local STAND = byWord({
	box = "боксёр кенгуру солдат викинг орк минотавр горилл медвед тигр самура супергеро",
	boast = "качок рэпер блогер павлин корол заяц-качок супермен гоночн акул-кроссовк демон",
	slouch = "зомби программист школьник пугал длиннорук обезьян тролл рупорник ленивец рыбак",
	stately = "рыцар королев бог полиц учител робот сов пингвин дедушк лев ангел тв-человек камер-человек король-слиз",
	bounce = "клоун футболист мальчик гном лягуш белк мяч снеговик зубастик пружин малыш",
	sneak = "ниндз шпион ведьм гоблин вампир бабушк кот лис пират эльф космонавт-подозрительн",
	ballet = "кофе-балерин балерин", skate = "скейтер-скелет", flail = "бензопил-человек", hang = "муми призрак",
})
local BY_MOOD: { [string]: { string } } = {
	angry = { "box", "flail" }, shout = { "flail", "box" }, sly = { "sneak", "boast" }, smug = { "boast", "sneak" }, proud = { "stately", "boast" }, stern = { "box", "stately" }, calm = { "box", "stately" },
	glum = { "slouch", "hang" }, bored = { "slouch", "stately" }, sleepy = { "slouch", "hang" }, joy = { "bounce", "boast" }, happy = { "bounce", "boast" }, kind = { "stately", "bounce" }, brave = { "box", "bounce" },
	goofy = { "bounce", "flail" }, mad = { "flail", "bounce" }, scared = { "shrink", "sneak" }, hurt = { "slouch", "shrink" }, dizzy = { "flail", "slouch" },
}
local STANCES = { "box", "boast", "slouch", "stately", "bounce", "sneak", "flail", "shrink" }
Looks.stances = STANCES
-- лицо на каждый нрав: глаза и их размер, левый глаз отдельно, брови, рот
Looks.faces = {
	mad = { eyes = "eye_small", k = 1.2, l = 0.74, brow = 1.25, mouth = "mad" }, scared = { eyes = "eye_small", k = 1.2, brow = 1.05, mouth = "wave" }, kind = { eyes = "eye_wide", k = 1.1, brow = 1, mouth = "sweet", cheek = true },
	joy = { eyes = "eye_wide", k = 1.06, brow = 1.15, mouth = "smile", cheek = true }, happy = { eyes = "eye_wide", k = 1.06, brow = 1.15, mouth = "smile" }, sly = { brow = 1.3, mouth = "smirk" }, smug = { brow = 1.3, mouth = "smirk" },
	proud = { k = 0.96, brow = 1.35, mouth = "firm" }, stern = { k = 0.94, brow = 1.5, mouth = "firm" }, goofy = { k = 1.12, l = 1.2, brow = 1.1, mouth = "tongue" }, sleepy = { k = 1.08, brow = 1.1, mouth = "yawn" },
	angry = { brow = 1.55, mouth = "grit", mk = 1.12 }, brave = { brow = 1.3, mouth = "firm" }, glum = { brow = 1.2, mouth = "flat", mk = 1.2 }, bored = { brow = 1.2, mouth = "flat", mk = 1.2 },
} :: { [string]: any }

local function hash(f: any): number
	local s, n = f.id or f.name or "", 0
	for i = 1, #s do
		n = (n * 31 + string.byte(s, i)) % 65521
	end
	return n
end
-- Нрав: слово игрока, потом характер тела, потом имя. near — нрав соседа: одинаковых рядом не ставим, пока игрок сам не назвал характер.
-- То, что словарь ставит сам по меткам (usual), словом игрока не считается.
function Looks.rest(f: any, look: any, near: string?): string
	local t = f.tags or {}
	local usual = if t.cute then "happy" elseif t.sly then "sly" elseif t.scary or t.monster or t.predator then "angry" else "calm"
	if f.char and f.mood then
		return f.mood
	end
	local n = hash(f)
	local mood = if f.mood and f.mood ~= usual and f.mood ~= "calm" then f.mood else look.rest or REST[f.id or ""] or OTHER[n % #OTHER + 1]
	if mood == near then
		mood = OTHER[(n // 7) % #OTHER + 1]
		if mood == near then
			mood = OTHER[(n // 7 + 1) % #OTHER + 1]
		end
	end
	return mood
end
-- Стойка по тому же правилу; слово игрока о характере сильнее привычки тела.
function Looks.stance(f: any, look: any, mood: string, near: string?): string
	local own = look.stance or STAND[f.id or ""]
	local usual = look.rest or REST[f.id or ""]
	local by = BY_MOOD[mood]
	local list = { if own and (mood == usual or not by) then own else (by or STANCES)[1], own or "box" }
	for _, x in by or {} do
		table.insert(list, x)
	end
	local n = hash(f)
	table.insert(list, STANCES[n % #STANCES + 1])
	table.insert(list, STANCES[(n + 1) % #STANCES + 1])
	for _, x in list do
		if x ~= near then
			return x
		end
	end
	return "box"
end

return Looks
