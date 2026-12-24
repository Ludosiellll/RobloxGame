--!strict
-- Что оставляет удар стихией и что даёт вещь в руках. Силы — data/Numbers (effect, gift), считает core/Effect. Слова идут на экран через State.tr.
type Text = { ru: string, en: string }
type Element = { say: Text, breath: { string }, ray: { string }, with: { string }, adj: { string } }
local function row(say: string, sayEn: string, breath: string, breathEn: string, ray: string, rayEn: string, with: string, adj: string, adjEn: string): Element
	return { say = { ru = say, en = sayEn }, breath = { breath, breathEn }, ray = { ray, rayEn }, with = { with, adjEn }, adj = { adj, adjEn } }
end

-- say — подпись над тем, на кого подействовало; breath — чем дышит живой; ray — чем бьёт издалека предмет; with — «когти со льдом»
local el: { [string]: Element } = {
	fire = row("Горит!", "Burning!", "огненное дыхание", "fire breath", "струя огня", "fire jet", "с огнём", "огненный", "fiery"),
	water = row("Смыло шкалу!", "Meter washed out!", "водяная струя", "water spit", "водяной напор", "water jet", "с водой", "водяной", "wet"),
	ice = row("Заморожен!", "Frozen!", "ледяное дыхание", "ice breath", "ледяной луч", "ice ray", "со льдом", "ледяной", "icy"),
	electric = row("Ударило током!", "Shocked!", "разряд молнии", "lightning bolt", "разряд тока", "electric arc", "с током", "громовой", "shock"),
	nature = row("Опутан корнями!", "Tangled in roots!", "облако пыльцы", "pollen cloud", "град шипов", "thorn volley", "с шипами", "колючий", "thorny"),
	metal = row("Оброс бронёй!", "Armored up!", "стальной лязг", "steel screech", "град гвоздей", "nail storm", "со сталью", "стальной", "steel"),
	dark = row("Тьма украла силы!", "Darkness stole health!", "дыхание тьмы", "dark breath", "луч тьмы", "dark ray", "из тьмы", "тёмный", "dark"),
	light = row("Свет лечит!", "Light heals!", "сияющее дыхание", "light breath", "луч света", "light ray", "со светом", "сияющий", "shining"),
	poison = row("Отравлен!", "Poisoned!", "ядовитое дыхание", "poison breath", "ядовитое облако", "poison cloud", "с ядом", "ядовитый", "toxic"),
	wind = row("Попутный ветер!", "Tailwind!", "ураганное дыхание", "gale breath", "порыв ветра", "wind gust", "с ветром", "вихревой", "windy"),
}

-- вещь: volley стреляет и в ничьей, edge больнее бьёт в первой победе, cover встречает бой со щитом, lift даёт разгон шкале
local gift: { [string]: Text } = {
	volley = { ru = "Выстрел и в ничьей!", en = "Fires even on a tie!" },
	edge = { ru = "Удар вещью!", en = "Weapon strike!" },
	cover = { ru = "Прикрыт вещью!", en = "Covered!" },
	lift = { ru = "Взлёт!", en = "Lift-off!" },
}

return { el = el, gift = gift }
