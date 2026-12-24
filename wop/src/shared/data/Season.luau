--!strict
-- Сезоны: три набора по кругу, в каждом титулы и корпуса. Силы не дают. Имена и цвета — в data/Goods (earn = ключ отсюда).
export type Set = { key: string, name: string, free: { string }, plus: { string } } -- free: ступени 5, 15, 30; plus: 1, 10, 20, 30
local list: { Set } = {
	{ key = "spark", name = "Короткое замыкание", free = { "title:fuse", "title:socket", "skin:spark" }, plus = { "skin:storm", "title:hands", "title:current", "skin:overheat" } },
	{ key = "frost", name = "Холодный запуск", free = { "title:frozen", "title:snowman", "skin:rime" }, plus = { "skin:polar", "title:coolhead", "title:zero", "skin:icebreaker" } },
	{ key = "clean", name = "Большая уборка", free = { "title:cache", "title:bugs", "skin:mint" }, plus = { "skin:melon", "title:broom", "title:dust", "skin:lavender" } },
}
return list
