--!strict
-- Кто играет: характеры ботов. Доли — от 0 до 1, время — в секундах.
-- Реакции и промахи взяты с запасом под детей на телефоне, это допущения, а не замеры.

export type Kind = {
	newcomer: boolean, -- первый заход: идёт по стрелкам, первый промах прощается
	plan: "play" | "grief" | "idle",
	react: { number }, -- от того, как увидел, до нажатия
	miss: number, -- доля срочных кнопок, которые прозевал
	taps: { number }, -- нажатий в секунду, когда рвёт канат и гребёт
	dodge: number, -- доля ударов, от которых пробует уйти
	aimError: number, -- разброс прыжка через кольцо
	slips: number, -- доля срывов на каждом разрыве трюма
	pause: { number }, -- передышка между делами
	pace: number, -- доля полной скорости: петляет, вертит камеру, цепляет углы
	lost: { number }, -- сколько приходит в себя в начале громкой части
	stray: number, -- доля дел, где отвлёкся от стрелки
	wary: boolean, -- обходит свет и ждёт, пока морж отвернётся
	polite: boolean, -- нажимает ли «Вежливо» вообще
	dive: "first" | "late" | "never",
	help: number, -- доля просьб хозяина, ради которых бросает своё дело; от безделья помогает всегда
	gongAfter: number?, -- ударит в гонг, когда столько вещей в ванне
	greed: { number }, -- до какой секунды громкой части ещё тащит плавающее при открытых воротах
}

local Kinds: { [string]: Kind } = {}

Kinds.newcomer = {
	newcomer = true,
	plan = "play",
	react = { 0.35, 0.6 },
	miss = 0.2,
	taps = { 4, 6.5 },
	dodge = 0.5,
	aimError = 0.25,
	slips = 0.25,
	pause = { 0.3, 1.8 },
	pace = 0.8,
	lost = { 2, 6 },
	stray = 0.25,
	wary = false,
	polite = true,
	dive = "first",
	help = 0.35,
	greed = { 0, 0 },
}

Kinds.careful = {
	newcomer = false,
	plan = "play",
	react = { 0.28, 0.5 },
	miss = 0.1,
	taps = { 4.5, 7 },
	dodge = 0.6,
	aimError = 0.12,
	slips = 0.08,
	pause = { 0.1, 0.6 },
	pace = 0.92,
	lost = { 0.5, 1.5 },
	stray = 0,
	wary = true,
	polite = true,
	dive = "late",
	help = 0.5,
	greed = { 35, 56 },
}

local function like(base: Kind, changes: { [string]: any }): Kind
	local out: any = table.clone(base)
	for k, v in changes do
		out[k] = v
	end
	return out
end

-- Ныряет на первом же зевке, не дожидаясь, пока вынесут дом.
Kinds.diver = like(Kinds.careful, { dive = "first" })
-- Внутрь не идёт никогда.
Kinds.skipper = like(Kinds.careful, { dive = "never" })
-- На свет не смотрит, но кнопку жмёт.
Kinds.greedy = like(Kinds.careful, { wary = false })
-- Ни на свет, ни на «!» не отвечает.
Kinds.blind = like(Kinds.careful, { wary = false, polite = false })
-- Четыре вещи — и в гонг, остальное ловит в воде.
Kinds.gonger = like(Kinds.careful, { gongAfter = 4, dive = "never" })
-- В гонг сразу.
Kinds.rusher = like(Kinds.careful, { gongAfter = 0, dive = "never" })
-- Портит всем: попадается нарочно, бьёт в гонг, сыплет перец, сидит в ванне и не гребёт.
Kinds.griefer = like(Kinds.careful, { plan = "grief", wary = false, polite = false, dive = "never" })
Kinds.idle = like(Kinds.careful, { plan = "idle", polite = false, dive = "never" })

return Kinds
