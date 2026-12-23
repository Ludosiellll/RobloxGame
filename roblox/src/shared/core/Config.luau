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
	limit = { 165, 145, 135, 135 },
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
	-- Живые шаги модели моржа при росте 13: walk 4,5 и run 16,2 стада/с. Быстрее 1,5 и медленнее 0,7 от них ноги скользят
	walk = 6.5,
	angryWalk = 14, -- идёт забирать вещь
	swim = 20,
	land = 11.5,
	swimDepth = 2,
	turnRate = math.rad(200), -- рад/с
	lookTime = 3, -- оглядывается перед сменой дела
	lookSweep = math.rad(110),
	firstChore = "tea",
	firstChoreTime = 8,
	searchTime = 5, -- ищет украденную гармонь или чай
	hop = 0.7, -- садится в кресло и встаёт
	reach = 7.5, -- с такого расстояния берёт вещь и ставит на полку
	stareAfter = 0.8, -- ещё смотрит туда, где пропал человек
	hiccupLook = 2, -- короткий осмотр после икоты
	teachDelay = 1, -- новичок взял первую вещь: морж оборачивается
	teachLook = 4,
	rage = 2.5, -- превращение в начале громкой части
	sneezeTime = 1,
}

Config.gaze = {
	range = 36,
	angle = math.rad(70),
	exposure = 0.45, -- сколько нужно пробыть в клине с добычей
	politeTime = { 1.2, 0.9 }, -- окно кнопки; третий раз подряд не верит
	bluffReset = 45,
	latencyGrace = 0.25,
	smileTime = 2.5,
	immunity = 2, -- после удачного «Вежливо»
	afterCatch = 3, -- новых «!» нет
	catchTravelMax = 3,
	oneButtonPerPlayer = 20,
	eyeHeight = 3, -- мебель закрывает, если её верх выше ступней игрока на столько
	edgeForgive = 1.5,
}

Config.tea = {
	first = 85, -- от открытия двери: раньше заход выходит вдвое короче задуманного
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
	fallY = -3, -- ниже этого в разрыве считаем, что сорвался
	useRange = 7, -- колокол, сундук, жемчужины
	pearlValue = 20,
	anchorKnock = { speed = 26, up = 14, time = 0.6, safe = 1.5 },
}

Config.carry = {
	empty = 16,
	small = 13,
	medium = 10,
	heart = 14,
	largeTogether = 11,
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
	time = 54,
	-- {время, уровень}; между точками линейно, дальше последнее значение
	water = { { 0, 0 }, { 12, 3.5 }, { 26, 6 }, { 50, 9.5 } },
	soloWaterScale = 1.25, -- во столько раз растянуто время
	drainTo = 6,
	drainTime = 5,
	floatLevel = 2, -- с этого уровня плавают ванна и вещи
	wheelFreeAt = 16,
	wheelTime = { solo = 12, one = 24, many = 20 }, -- одиночка быстрее: все удары достаются ему
	wheelRange = 6,
	itemFloat = 15,
	lateJoinUntil = 35,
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
	accel = 6,
	hostGapMin = 12,
	hostGapMax = 20,
	finaleLimit = 25,
}

Config.attack = {
	gap = { 3, 4 },
	soloGapScale = 1.8,
	slipGap = 3,
	galleryShare = 0.8, -- доля атак по тем, кто у колеса и на галерее
	campTime = 12, -- кто сидит на галерее дольше без дела, становится целью каната
	knockdown = 1.5,
	protectAfterReturn = 2,
	knock = { speed = 34, up = 26 },
	recover = 0.8, -- передышка после удара, который ни во что не врезался
	slam = { warn = 1.7, radius = 9, ringTo = 30, ringSpeed = 24, ringJump = 2 },
	rope = { warn = 1.2, length = 40, width = 4, struggleTime = 2, taps = 8, cutRange = 6, cutTime = 0.5 },
	ram = { warn = 1.4, length = 45, width = 8, speed = 40, stunned = 2 },
	shrink = 1, -- фигура удара меньше нарисованной на столько
	latencyMin = 0.05,
	latencyMax = 0.25,
}

Config.prices = { small = 10, medium = 25, large = 60, heart = 250, heartLoud = 100 }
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
	{ coins = 1.5, lookTime = 2, gap = { 2.2, 3.2 } },
	{ coins = 2, range = 44, gap = { 1.6, 2.6 } },
	{ coins = 3, buttons = 2, gap = { 1, 2 } },
	{ coins = 4, gap = { 0.4, 1.2 } },
}
Config.shelfMetals = { 3, 10, 25 }

Config.player = { height = 5, radius = 1, respawn = 3, fallY = -40, moveTimeout = 3, swimDepth = 3.2 }
Config.actionRate = { perSecond = 8, burst = 8, tapPerSecond = 14, tapBurst = 14 }

return Config
