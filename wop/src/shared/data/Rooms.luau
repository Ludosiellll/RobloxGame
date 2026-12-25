--!strict
-- Пристройки базы: каждая видна с Двора и покупается один раз. Между четвёртым и пятым этажом их шесть, дальше ещё четыре.
-- rate, cool, fight — доля сверху; cap — минуты копилки; train — доля срока обучения долой. С людьми это ничего не даёт.
-- pick: из комнат с одним pick стоит одна; выбрал другую — за прежнюю вернётся половина, как за железо. Как выглядят — server/Annex.
-- look: какой моделью показать на странице.
export type Room = { key: string, look: string, floor: number, price: number, name: string, about: string, rate: number?, cool: number?, cap: number?, train: number?, fight: number?, pick: string? }
local list: { Room } = {
	{ key = "lights", look = "garland", floor = 4, price = 6000, name = "Гирлянды", about = "Датацентр даёт на 5 % больше токенов", rate = 0.05 },
	{ key = "tank", look = "tank", floor = 4, price = 10000, name = "Водяной бак", about = "Охлаждения на 25 % больше", cool = 0.25 },
	{ key = "hangar", look = "drone", floor = 4, price = 15000, name = "Ангар дронов", about = "Копилка собирает на полчаса дольше", cap = 30 },
	{ key = "lab", look = "core_deep", floor = 4, price = 22000, name = "Лаборатория", about = "ИИ учится на 15 % быстрее", train = 0.15, pick = "rare" },
	{ key = "vault", look = "chest", floor = 4, price = 22000, name = "Сокровищница", about = "Копилка собирает на час дольше", cap = 60, pick = "rare" },
	{ key = "gym", look = "ring", floor = 4, price = 22000, name = "Спортзал", about = "За бои на 15 % больше токенов", fight = 0.15, pick = "rare" },
	{ key = "terrace", look = "d_sofa", floor = 4, price = 28000, name = "Терраса на крыше", about = "Датацентр даёт на 6 % больше токенов", rate = 0.06 },
	{ key = "masts", look = "mast", floor = 4, price = 32000, name = "Антенны до неба", about = "Датацентр даёт на 8 % больше токенов", rate = 0.08 },
	{ key = "neon", look = "d_neon", floor = 5, price = 120000, name = "Неоновый фасад", about = "Датацентр даёт на 5 % больше токенов", rate = 0.05 },
	{ key = "club", look = "d_disco", floor = 5, price = 400000, name = "Ночной клуб", about = "Копилка собирает на полчаса дольше", cap = 30 },
	{ key = "pier", look = "crates", floor = 5, price = 1600000, name = "Причал дронов", about = "Датацентр даёт на 6 % больше токенов", rate = 0.06 },
	{ key = "beacon", look = "pole", floor = 5, price = 4000000, name = "Маяк", about = "Датацентр даёт на 10 % больше токенов", rate = 0.1 },
}
local by: { [string]: Room } = {}
for _, r in list do
	by[r.key] = r
end

return { list = list, by = by }
