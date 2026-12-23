--!strict
-- Формы данных: снимок для клиента и внутреннее состояние захода.
local Rng = require("./Rng")

export type PlayerInfo = { id: number, name: string, newcomer: boolean }
export type Input = { x: number, y: number, z: number, ping: number }
export type Phase = "door" | "quiet" | "loud" | "finale" | "result"
export type PlayerPlace = "house" | "hold" | "moving" | "tub" | "wait"
export type Event = { k: string, at: number, [string]: any }

export type Attack = {
	kind: "slam" | "rope" | "ram",
	x: number,
	z: number,
	yaw: number,
	start: number,
	hit: number,
	seq: number,
	len: number, -- длина каната и тарана до стены, у удара животом 0
}

export type PlayerView = {
	state: PlayerPlace,
	seat: number?,
	holds: string?,
	helper: number?,
	leads: boolean?,
	alarm: { start: number, finish: number, trust: boolean }?,
	smile: number?,
	seen: number?,
	down: number?,
	safe: number?,
	holdFinish: number?,
	bellAt: number?,
	voluntary: boolean?,
	rope: { finish: number, need: number, have: number }?,
	turning: boolean?,
	cutting: boolean?, -- уже режет чужой канат
	newcomer: boolean,
}
export type ItemView = { state: string, x: number, y: number, z: number, by: number?, finish: number? }
export type Water = { start: number?, scale: number, drainFrom: number?, drainLevel: number? }
export type Result = {
	win: boolean,
	sum: number,
	items: { string },
	stars: { boolean },
	coins: { [string]: number },
	again: { string },
	finish: number,
}

export type Snapshot = {
	run: {
		id: number,
		phase: Phase,
		start: number,
		finish: number?,
		level: number,
		next: number,
		count: number,
		buttons: number,
		buttonsMax: number,
		gong: { have: number, need: number, finish: number }?,
		bonus: boolean,
		stage: number,
	},
	host: {
		act: string,
		start: number,
		finish: number?,
		chore: string?,
		gaze: boolean,
		range: number,
		belly: boolean,
		target: number?,
		attack: Attack?,
	},
	players: { [string]: PlayerView },
	items: { [string]: ItemView },
	pearls: { boolean },
	tea: { state: "brewing" | "ready" | "held" | "drinking", at: number?, by: number? },
	wheel: { freeAt: number?, progress: number, turning: { number }, openAt: number? },
	water: Water,
	tub: { state: "parked" | "waiting" | "sailing" | "arrived", s: number, v: number, seats: { [string]: number }, sum: number },
	result: Result?,
}

export type Stats = {
	dives: number,
	swallowed: number,
	alarms: number,
	polite: number,
	caught: number,
	gong: number,
	taken: number,
	put: number,
	pearls: number,
	bell: number,
	pepper: number,
	wheel: number,
	rows: number,
	coins: number,
}

export type Player = {
	id: number,
	name: string,
	slot: number,
	x: number,
	y: number,
	z: number,
	ping: number,
	-- последнее место, где человек стоял как положено: туда падает вещь, если он провалился
	goodX: number,
	goodY: number,
	goodZ: number,
	state: PlayerPlace,
	move: { after: "house" | "hold", how: string, x: number, y: number, z: number, at: number }?,
	respawnAt: number?,
	lost: number?, -- с какого момента персонаж не там, где должен быть
	newcomer: boolean,
	taught: boolean,
	holds: string?,
	leads: boolean,
	partner: number?,
	apart: number?,
	alarm: { start: number, finish: number, trust: boolean }?,
	alarmAt: number?,
	bluffs: number,
	smile: number?,
	seen: number,
	safe: number?,
	lastButton: number?,
	down: number?,
	holdFinish: number?,
	bellAt: number?,
	voluntary: boolean?,
	platform: number,
	swingUntil: number?,
	anchorSafe: number?,
	rope: { finish: number, need: number, have: number }?,
	cut: { id: number, finish: number }?,
	turning: boolean,
	campFrom: number?, -- с какого момента сидит на галерее без дела
	airAt: number?, -- когда последний раз был выше волны
	seat: number?,
	rowAt: number?,
	rowBefore: number?,
	pinged: number?,
	stats: Stats,
}

export type Item = {
	id: string,
	size: "small" | "medium" | "large" | "heart",
	price: number,
	open: number,
	home: { x: number, y: number, z: number },
	state: string,
	x: number,
	y: number,
	z: number,
	by: number?,
	finish: number?,
	noticed: number,
}

export type Point = { x: number, z: number }

export type Host = {
	x: number,
	y: number,
	z: number,
	yaw: number,
	speed: number,
	act: string,
	start: number,
	finish: number?,
	target: number?,
	chore: string,
	choreLeft: number,
	bag: { string },
	teaAgain: boolean, -- первый круг прошёл, чай снова среди дел
	path: { Point },
	at: number, -- номер точки пути, к которой идёт
	seat: number, -- 0 стоит, 1 сидит в кресле
	seatFrom: Point,
	carry: { string },
	grab: string?, -- за какой брошенной вещью идёт
	drink: boolean,
	lookYaw: number,
	lookSide: number,
	quietUntil: number, -- до этого новых «!» нет
	alarmAt: number?,
	hiccupAt: number?,
	teach: { id: number, at: number }?,
	sneezeAt: number?,
	-- громкая часть
	attack: Attack?,
	seq: number,
	struck: boolean, -- удар уже состоялся
	done: { [number]: boolean }, -- true — этот удар человека уже рассудил, false — вышел из круга, осталось кольцо
	kind: "slam" | "rope" | "ram", -- чем собирается ударить
	raged: boolean,
	railFrom: number,
	railTo: number,
	from: Point,
	nextAttack: number,
	lastKind: string?,
	repeats: number,
	prey: number?,
	preyUntil: number,
	pathAt: number,
	onRail: boolean,
	s: number, -- место на линии ванны, бывает меньше нуля
}

export type World = {
	now: number,
	stepped: number, -- время прошлого шага: нажатия между шагами сдвигают now, но не его
	seed: number,
	rng: Rng.Rng,
	level: number,
	next: number,
	unlocked: number,
	test: boolean,
	opened: number, -- когда открылась дверь
	phase: Phase,
	start: number,
	finish: number?,
	count: number,
	starCount: number,
	buttons: number,
	buttonsMax: number,
	bonus: boolean,
	stage: number,
	gong: { from: number, votes: { [number]: boolean } }?,
	loudReason: string?, -- тихая часть должна кончиться в этом шаге
	list: { Player },
	players: { [number]: Player },
	items: { [string]: Item },
	order: { Item }, -- те же вещи в постоянном порядке, последнее — Сердце
	heartFull: boolean,
	pearls: { boolean },
	tea: { state: "brewing" | "ready" | "held" | "drinking", at: number?, by: number? },
	divers: number,
	wheel: { freeAt: number?, progress: number, openAt: number? },
	water: Water,
	tub: { state: "parked" | "waiting" | "sailing" | "arrived", s: number, v: number, sailAt: number? },
	host: Host,
	events: { Event },
	result: Result?,
}

return {}
