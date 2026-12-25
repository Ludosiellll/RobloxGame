--!strict
-- Договор между сервером, клиентом и правилами. Меняет только тот, кто собирает игру целиком.
export type Order = "hit" | "guard" | "dodge"
export type Side = number -- 1 или 2

-- Из рецепта у всех получается один и тот же боец.
export type Recipe = {
	prompt: string, hint: string?, -- hint: словарное слово, которым заменили незнакомое
	ai: string, nick: string, user: number, bot: boolean, ghost: boolean, -- ghost: запись бойца живого игрока
	fav: Order?, -- выбранная звезда (мастерство 2★)
	stars: { [string]: number }?, -- мастерство слов этого промпта: только вид
	birth: string?, cheer: string?, -- купленные рождение и праздник победы (data/Goods, looks); nil — обычные
	poster: string?, -- слово на плакатах толпы за этого бойца (server/Poster)
	skin: string?, power: number, -- 1 против людей, до 1.2 на лестнице
	accuracy: number, heat: number, patches: number, -- 0…1, 0…1, сколько карточек дописки
	seed: number, fresh: boolean?, -- fresh: собран в этом раунде
	dream: string?, way: string?, face: string?, trick: string?, size: string?, -- вид бойца (docs/DREAM.md): модель ReplicatedStorage.Dreams[dream], повадка, лицо, приём (в паспорте — power), рост. На силу не влияют
}

-- place: 0 площадка, 1…8 кольцо у базы. kind: tutorial, story, daily, duel, friend, tour, revenge
export type Match = {
	id: number, place: number, kind: string, cond: string?, seed: number, round: number, best: number, score: { number },
	a: Recipe, b: Recipe, jail: { { key: string, chance: number } }, teach: { [string]: boolean }?, used: any, pace: string?, -- pace: вид раунда, ключ data/Paces; teach: какие кнопки уже открыты новичку
}

-- Бой идёт тактами. Сервер объявляет такт, ждёт решения сторон, объявляет решение; клиенты по нему сами считают одинаковый итог.
export type Tell = { order: Order?, will: number, star: Order, cue: string?, lied: boolean? } -- order nil: замах скрыт сбоем; cue: примета обмана, ключ data/Cues; lied: в прошлый раз сделал не то, что показал
export type Beat = {
	n: number, kind: string, -- clash, glitch, patch, over
	dur: number, open: number, close: number, -- секунды от начала такта; open…close: можно решать
	tells: { Tell }, bonus: number, -- bonus: множитель урона (1.5 с шестой стычки)
	glitch: { { key: string, who: number } }?, -- who 0: общий
	pace: string?, stake: boolean?, say: { who: number, ru: string, en: string }?, -- вид раунда и намёк врага — в первом такте; stake: двойная ставка в этой стычке
}
export type Input = { order: Order?, late: boolean?, patch: string?, jail: string?, fix: boolean?, luck: number? } -- luck: бросок джейлбрейка, ставит сервер
export type Event = { t: number, k: string, who: number, v: any } -- список k: docs/CONTRACT.md

-- Что видит клиент о своём игроке. Приходит целиком при каждом изменении.
export type Card = { key: string, kind: string, rarity: number, value: number? }
export type Me = {
	ready: boolean, ai: string?, tokens: number, shadow: number, fame: number,
	gen: number, train: { from: number, till: number }?, lessons: { Card }?, -- lessons: выбор 1 из 3 после поколения
	up: { context: number, params: number, accuracy: number, patches: number }, perks: { string },
	night: { word: string, till: number }?, nightPick: { string }?, -- силуэт на верстаке и выбор слова
	base: { floors: number, slots: { [string]: string }, compute: number, power: number, watts: number, heat: number, cool: number, bank: number, rate: number, cap: number, rooms: { [string]: boolean }? },
	album: { { p: string, n: number, w: number, ai: string } }, guard: number?, stars: { [string]: number },
	prisoner: { p: string, ai: string, nick: string, till: number }?, -- чужой у тебя в клетке
	grudge: { p: string, nick: string, foe: string, ai: string, till: number }?, -- твой у другого, можно отбить
	rung: number, story: number, wins: number, fights: number, cups: number, week: number, points: number,
	jails: { [string]: number }, daily: { done: boolean, streak: number, gift: number }, -- gift: время следующего подарка
	looks: { [string]: string }, owns: { [string]: boolean }, boost: number, step: number, -- boost: ×2 до времени; step: шаг обучения
	codes: { string }, lang: string, busy: string?,
}

-- Что все знают о каждом участке и о дворе.
export type Plot = { user: number, nick: string, ai: string?, gen: number, floors: number, slots: { [string]: string }, looks: { [string]: string }, rooms: { [string]: boolean }?, marks: { [string]: boolean }?, guard: string?, guards: { string }?, faces: { [string]: any }?, prisoner: string?, fame: number, busy: string? }
export type Yard = {
	phase: string, till: number, -- calm, boss, tour, night
	boss: { key: string, hp: number, max: number, weak: string, round: number, state: string, till: number, fighters: { Recipe }, name: string?, hits: { any }?, down: { any }?, word: string?, won: boolean?, crew: number?, best: any }?,
	tour: { rule: string, state: string, till: number, round: number, pairs: { { a: string, b: string, win: number?, ka: string?, kb: string? } }, key: string?, name: string?, text: string?, need: any, names: any, champ: any, solo: boolean?, prize: any, kind: string? }?,
	party: any, -- общий раунд: поля в docs/SERVER.md
	n: number?, rain: any,
	dealer: number?, -- номер места торговца
}
-- Матч глазами участника и зрителя: chooses — кто уже сдал промпт
export type Stage = { id: number, place: number, kind: string, cond: string?, state: string, till: number, round: number, score: { number }, sides: { { nick: string, ai: string, user: number, ready: boolean, last: string?, bot: boolean, ghost: boolean, kept: boolean?, again: boolean?, auto: boolean? } }, guess: { number }, max: number, best: number?, rule: string?, rung: number?, win: number? }

return {}
