--!strict
-- Все числа игры в одном месте. Значения из docs/superpowers/specs/2026-12-23-rob-the-monster-design.md.
-- Секунды, стады, стады в секунду. Массивы по числу игроков: [1] — один, [4] — четверо.

local Config = {}

Config.version = "0.1.0"
Config.maxPlayers = 4
Config.tick = 1 / 20 -- шаг логики на сервере
Config.hostSendRate = 15 -- сколько раз в секунду слать положение моржа

Config.door = { first = 8, again = 4 }

Config.quiet = {
	limit = { 150, 120, 105, 105 },
	openAtStart = 4, -- сколько вещей доступно сразу
	openPerChore = 2, -- сколько открывает каждое законченное дело
	buttons = 3,
	pickupRange = 7,
	depositRange = 10,
	droppedNoticeTime = 0.5, -- брошенную в клине вещь морж замечает и уносит на место
}

Config.host = {
	height = 13,
	radius = 4,
	walk = 9,
	angryWalk = 14, -- идёт забирать вещь
	swim = 20,
	land = 9,
	swimDepth = 2,
	turnRate = math.rad(200), -- рад/с
	lookTime = 3, -- оглядывается перед сменой дела
	lookSweep = math.rad(110),
	firstChore = "tea",
	firstChoreTime = 12,
	searchTime = 5, -- ищет украденную гармонь или чай
}

Config.gaze = {
	range = 36,
	angle = math.rad(70),
	exposure = 0.5, -- сколько нужно пробыть в клине с добычей
	politeTime = { 1.2, 0.9 }, -- окно кнопки; третий раз подряд не верит
	bluffReset = 20,
	latencyGrace = 0.25,
	smileTime = 2,
	immunity = 3, -- после удачного «Вежливо»
	afterCatch = 3, -- новых «!» нет
	catchTravelMax = 3,
	oneButtonPerPlayer = 30,
	eyeHeight = 3, -- мебель закрывает, если её верх выше ступней игрока на столько
	edgeForgive = 1.5,
}

Config.tea = {
	first = 25, -- от открытия двери
	again = 25, -- после конца зевка
	giveRange = 8,
	sip = 3,
	yawn = 6,
	diveRange = 9,
	diveGrace = 0.3,
	seats = 2,
	blockedAfterAlarm = 3, -- нельзя отдать чашку сразу после «!»
}

Config.gong = {
	range = 8,
	voteWindow = 10,
	bonus = 1.25,
	minTime = 0,
}

Config.hold = {
	limit = 45,
	limitWhenLoud = 15,
	hiccupEvery = 8,
	hiccupWarn = 1,
	sneezeWindup = 4,
	bellAt = 60,
	chestAt = 90,
	bellLockSwallowed = 12,
	pepperRange = 8,
	fallPenalty = 1,
	pearlValue = 20,
}

Config.carry = {
	empty = 16,
	small = 16,
	medium = 12,
	heart = 16,
	largeTogether = 13,
	largeAloneInTeam = 4,
	largeSolo = 9,
	swimEmpty = 11,
	swimSmall = 11,
	swimMedium = 9,
	swimLargeTogether = 9,
	swimLargeAlone = 6,
	helperJoin = 7,
	helperPull = 8,
	helperBreak = 10,
	helperBreakTime = 0.5,
}

Config.loud = {
	time = 80,
	-- {время, уровень}; между точками линейно, дальше последнее значение
	water = { { 0, 0 }, { 12, 3.5 }, { 26, 6 }, { 50, 9.5 } },
	soloWaterScale = 1.25, -- во столько раз растянуто время
	drainTo = 6,
	drainTime = 5,
	floatLevel = 2, -- с этого уровня плавают ванна и вещи
	wheelFreeAt = 20,
	wheelTime = { solo = 8, one = 10, many = 6 },
	wheelRange = 6,
	itemFloat = 15,
	lateJoinUntil = 55,
}

Config.tub = {
	length = 12,
	width = 8,
	height = 4,
	seats = 4,
	boardRange = 12,
	waitForOthers = 3,
	speed = 10,
	perRower = 1.5,
	maxSpeed = 16,
	rowTapsPerSecond = 2,
	hostGapMin = 12,
	hostGapMax = 20,
	finaleLimit = 25,
}

Config.attack = {
	gap = { 5, 7 },
	soloGapScale = 1.33,
	slipGap = 3,
	galleryShare = 0.4, -- доля атак по тем, кто у колеса и на галерее
	campTime = 12, -- кто сидит на галерее дольше без дела, становится целью каната
	knockdown = 1.5,
	protectAfterReturn = 2,
	slam = { warn = 1.7, radius = 9, ringTo = 30, ringSpeed = 24, ringJump = 2 },
	rope = { warn = 1.2, length = 40, width = 4, struggleTime = 2, taps = 8, cutRange = 6, cutTime = 0.5 },
	ram = { warn = 1.4, length = 45, width = 8, speed = 40, stunned = 2 },
	shrink = 1, -- фигура удара меньше нарисованной на столько
	latencyMin = 0.05,
	latencyMax = 0.25,
}

Config.prices = { small = 10, medium = 25, large = 60, heart = 150, heartLoud = 75 }
Config.score = {
	lossShare = 1 / 3,
	minimum = 10,
	perAboard = 0.1,
	starItems = { 8, 10, 12, 12 },
}
Config.result = { time = 12, waitInTest = 30 }
Config.autoAgain = false -- в проверке «Ещё раз» нажимают сами

-- Уровни дома: каждый добавляет своё к предыдущим.
Config.levels = {
	{ coins = 1 },
	{ coins = 1.5, lookTime = 2 },
	{ coins = 2, range = 44 },
	{ coins = 3, buttons = 2 },
	{ coins = 4, gap = { 4, 5.5 } },
}
Config.shelfMetals = { 3, 10, 25 }

Config.player = { height = 5, radius = 1, respawn = 3, fallY = -40 }
Config.actionRate = { perSecond = 8, burst = 8, tapPerSecond = 14, tapBurst = 14 }

return Config
