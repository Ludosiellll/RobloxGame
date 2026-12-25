--!strict
-- Почему дописка сработала так: одна короткая фраза по-русски и по-английски. Когда какая — core/Patch.
type Say = { string }
return {
	good = {
		shield = { "Щит встретил полную шкалу врага", "The shield met a charged-up foe" },
		heal = { "Вовремя: здоровья было мало", "Just in time, health was low" },
		strike = { "Ударил по ослабевшему", "Hit them while they were weak" },
		grow = { "Вырос рано, хватит до конца", "Grew early, it will pay off" },
		speed = { "Разогнал шкалу до полной", "Rushed the bar to full" },
		help = { "Подмога прикрыла отстающего", "Friends covered the one behind" },
	} :: { [string]: Say },
	ok = {
		shield = { "Щит пригодится", "The shield may help" },
		heal = { "Немного подлечился", "Healed a little" },
		strike = { "Попал, но враг ещё крепкий", "It hit, but they are still tough" },
		grow = { "Подрос на остаток боя", "A bit bigger for the rest" },
		speed = { "Шкала поползла быстрее", "The bar moves faster" },
		help = { "Подмога пришла", "Help has arrived" },
		element = { "Сменил стихию", "Switched element" },
		hat = { "Красиво, но пользы мало", "Pretty, not very useful" },
	} :: { [string]: Say },
	bad = {
		heal = { "Лечить почти нечего", "There was not much to heal" },
		strike = { "Удар съел чужой щит", "Their shield ate the hit" },
		grow = { "Поздно расти, бой кончается", "Too late to grow" },
		speed = { "Шкала и так почти полная", "The bar was almost full anyway" },
	} :: { [string]: Say },
	joke = {
		{ "Никто не понял, но все хлопают", "Nobody got it, everybody clapped" },
		{ "Судья полез в словарь", "The judge went for a dictionary" },
		{ "Это заклинание или чихание?", "Was that a spell or a sneeze?" },
		{ "Боец кивнул, будто понял", "Your fighter nodded, pretending to get it" },
		{ "Враг задумался. Ненадолго", "The foe paused to think. Briefly" },
		{ "Звучит опасно. Наверное", "Sounds dangerous. Probably" },
		{ "ИИ сделал вид, что так и надо", "The AI acted like that was the plan" },
	} :: { Say },
}
