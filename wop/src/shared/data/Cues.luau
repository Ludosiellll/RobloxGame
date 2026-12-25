--!strict
-- По чему видно, что замах ложный: нрав бойца → что он делает перед обманом. Ключ приходит в tells[i].cue. Подписи по-русски и по-английски.
-- Правило для игрока одно: выдал себя — жми ту же кнопку, что он показывает.
return {
	angry = { "Рычит слишком громко", "Growls way too loud" },
	shout = { "Кричит, а сам отступает", "Shouts while backing off" },
	sly = { "Подмигнул кому-то сбоку", "Winked at someone" },
	proud = { "Задрал нос и косится вниз", "Nose up, eyes down" },
	calm = { "Отвёл глаза", "Looked away" },
	kind = { "Улыбается виновато", "Guilty smile" },
	happy = { "Хихикает в кулак", "Giggles into a fist" },
	goofy = { "Высунул язык", "Stuck the tongue out" },
	mad = { "Замер и не моргает", "Frozen, not blinking" },
	scared = { "Перестал дрожать", "Stopped shaking" },
	sleepy = { "Открыл один глаз", "Opened one eye" },
	hurt = { "Забыл, что ему грустно", "Forgot to be sad" },
	dizzy = { "Перестал шататься", "Stopped wobbling" },
}
