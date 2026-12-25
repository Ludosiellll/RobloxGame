--!strict
-- Значки Roblox за вехи: от первого боя до конца сезона. Значки создаёт и вписывает номера `tools/store.py badges` из store/badges.json; 0 — вехи будто нет.
-- Пять значков в сутки бесплатно, картинка 512 × 512, обрежется кругом: create.roblox.com/docs/production/publishing/badges
-- Сделал веху раньше, чем появился номер, — значок придёт при первом же входе. Условия — server/Badges.
export type Badge = { key: string, id: number, name: string, about: string, en: string, enAbout: string }
return {
	{ key = "win", id = 0, name = "Первая победа", about = "Выиграй бой своим промптом.", en = "First Win", enAbout = "Win a fight with your own prompt." },
	{ key = "floor2", id = 0, name = "Второй этаж", about = "Построй второй этаж базы.", en = "Second Floor", enAbout = "Build the second floor of your base." },
	{ key = "gen5", id = 0, name = "Пятое поколение", about = "Доучи ИИ до пятого поколения.", en = "Generation Five", enAbout = "Train your AI to generation 5." },
	{ key = "boss", id = 0, name = "Против босса", about = "Ударь босса Двора вместе со всеми.", en = "Boss Fighter", enAbout = "Hit the Yard boss together with everyone." },
	{ key = "cage", id = 0, name = "Хозяин клетки", about = "Забери побеждённого бойца к себе в клетку.", en = "Cage Keeper", enAbout = "Lock a defeated fighter in your cage." },
	{ key = "floor4", id = 0, name = "Башня", about = "Построй четвёртый этаж.", en = "The Tower", enAbout = "Build the fourth floor." },
	{ key = "star5", id = 0, name = "Мастер слова", about = "Доведи одно слово до пяти звёзд.", en = "Word Master", enAbout = "Take one word to five stars." },
	{ key = "rooms", id = 0, name = "Дом с террасой", about = "Поставь шесть пристроек.", en = "Room to Spare", enAbout = "Build six add-ons." },
	{ key = "season", id = 0, name = "Сезон до конца", about = "Пройди все 30 ступеней сезона.", en = "Season Finisher", enAbout = "Reach all 30 season steps." },
	{ key = "ladder", id = 0, name = "Вся лестница", about = "Победи всех соперников лестницы.", en = "Top of the Ladder", enAbout = "Beat every rival on the ladder." },
} :: { Badge }
