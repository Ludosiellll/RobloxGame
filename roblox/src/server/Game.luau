--!strict
-- Цикл игры: один заход логики (core/Run) на сервер, рассылка, нажатия, вход и выход игроков.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Build = require("@game/ReplicatedStorage/Shared/Build")
local Codec = require("@game/ReplicatedStorage/Shared/core/Codec")
local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Run = require("@game/ReplicatedStorage/Shared/core/Run")
local Types = require("@game/ReplicatedStorage/Shared/core/Types")

local Characters = require("./Characters")
local Data = require("./Data")
local Metrics = require("./Metrics")
local RateLimit = require("./RateLimit")
local Transfer = require("./Transfer")
local TubBody = require("./TubBody")

local Game = {}

local STATE_EVERY = 0.1
local POSE_EVERY = 1 / Config.hostSendRate
local CATCH_UP = 10 -- больше шагов за кадр не делаем: после долгой паузы логика просто проскочит
local FIRST_WAIT = 5 -- столько ждём, пока клиент первого игрока загрузится и скажет «ready»
local TAPS: { [string]: boolean } = { row = true, struggle = true }

local current: Run.Run? = nil
local snapshot: Types.Snapshot? = nil
local metrics: { [string]: Metrics.Row }? = nil -- раздел снимка, есть только вместе с итогом
local sent: { [string]: any } = {} -- что из снимка уже знают клиенты
local present: { [number]: Player } = {} -- вошли, персонаж и данные готовы
local inRun: { [number]: boolean } = {}
local ready: { [number]: boolean } = {}
local lost: { [number]: boolean } = {} -- упал или погиб, и возвращение уже назначено
local waiting = false -- первый заход ждёт готовности клиента
local finished = false -- итог этого захода уже записан
local startedAt = 0
local steppedAt = 0
local stateAt = 0
local poseAt = 0

local presses = RateLimit.new(Config.actionRate.perSecond, Config.actionRate.burst)
local taps = RateLimit.new(Config.actionRate.tapPerSecond, Config.actionRate.tapBurst)

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = copy(v)
	end
	return out
end

local function same(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

------------------------------------------------------------------------- Рассылка

local function sendState(snap: Types.Snapshot)
	local now: { [string]: any } = table.clone(snap :: any)
	now.metrics = metrics
	local changes: { [string]: any } = {}
	local any = false
	for section, value in now do
		if not same(value, sent[section]) then
			sent[section] = copy(value)
			changes[section] = value
			any = true
		end
	end
	for section in sent do
		if now[section] == nil then
			sent[section] = nil
			changes[section] = false
			any = true
		end
	end
	if any then
		Net.get("State"):FireAllClients(changes)
	end
end

local function sendProfile(player: Player)
	local profile = Data.get(player)
	if profile then
		Net.get("Profile"):FireClient(player, profile)
	end
end

------------------------------------------------------------------------- События логики

local function apply(event: Types.Event, now: number)
	local id: number? = event.id
	local player = if id then present[id] else nil
	if not id or not player then
		return
	end
	if event.k == "move" then
		lost[id] = nil
		task.spawn(Transfer.go, player, Vector3.new(event.x, event.y, event.z), event.yaw, true)
	elseif event.k == "knock" then
		Characters.allow(player, now, event.time + 1)
	elseif event.k == "pull" then
		Characters.allow(player, now, math.max(0, event.finish - now) + 1)
	end
end

local function drain(run: Run.Run, now: number)
	local events = run:drain()
	if #events == 0 then
		return
	end
	Net.get("Events"):FireAllClients(events)
	for _, event in events do
		apply(event, now)
	end
end

------------------------------------------------------------------------- Заход

local function begin(pressed: { [number]: boolean }, again: boolean)
	local players: { Types.PlayerInfo } = {}
	local ids: { number } = {}
	local unlocked, level = 1, #Config.levels
	table.clear(inRun)
	for id, player in present do
		local profile = Data.get(player)
		if profile and #players < Config.maxPlayers then
			table.insert(players, { id = id, name = player.DisplayName, newcomer = profile.newcomer, unlocked = profile.level })
			table.insert(ids, id)
			inRun[id] = true
			unlocked = math.max(unlocked, profile.level)
			level = math.min(level, profile.level)
		end
	end
	if #players == 0 then
		current, snapshot = nil, nil
		return
	end
	local now = clock()
	local before = snapshot
	if again and before then
		level = before.run.next
	end
	local run = Run.new({
		now = now,
		seed = math.random(1, 2 ^ 31 - 1),
		level = math.clamp(level, 1, unlocked),
		unlocked = unlocked,
		players = players,
		again = again,
		test = not Config.autoAgain,
	})
	local snap = run:snapshot()
	current, snapshot, metrics = run, snap, nil
	finished = false
	startedAt, steppedAt = now, now
	Metrics.runStarted(ids, pressed)
	drain(run, now)
	sendState(snap)
end

-- Записывает итог: монеты и полка каждому, строка в журнал, счётчики клиентам.
local function finish(run: Run.Run, snap: Types.Snapshot, result: Types.Result, now: number)
	finished = true
	local rows: { Metrics.Row } = {}
	local shown: { [string]: Metrics.Row } = {}
	for id, player in present do
		local coins, stats = result.coins[tostring(id)], run:stats(id)
		if coins and stats then
			Data.finish(player, snap.run.level, result.win, result.items, result.stars, coins)
			sendProfile(player)
			local row = Metrics.row(id, player.DisplayName, stats)
			table.insert(rows, row)
			shown[tostring(id)] = row
		end
	end
	Metrics.report(snap.run.level, result.win, result.sum, now - startedAt, rows)
	metrics = shown
end

-- Следующий заход: все нажали «Ещё раз» — сразу, иначе в конце показа, но только если нажал хоть кто-то.
local function nextRun(result: Types.Result, now: number)
	local pressed: { [number]: boolean } = {}
	for _, id in result.again do
		local n = tonumber(id)
		if n then
			pressed[n] = true
		end
	end
	local all = true
	for id in present do
		if inRun[id] and not pressed[id] then
			all = false
		end
	end
	if all or (now >= result.finish and (Config.autoAgain or next(pressed) ~= nil)) then
		begin(pressed, true)
	end
end

------------------------------------------------------------------------- Шаг

-- Место у двери: сюда ставим вошедшего и того, кто упал, пока ждёт следующего захода.
local function toDoor(player: Player, index: number)
	local spot = Layout.spawn[index % #Layout.spawn + 1]
	Transfer.go(player, Vector3.new(spot[1], Build.slipHeight(spot[2]), spot[2]), 0, false)
end

-- Упал или погиб (кнопка сброса в меню — тоже гибель). Обычно вернёт логика событием move; ждущего она не ведёт, его ставим сами.
local function lose(player: Player, now: number)
	local id = player.UserId
	if lost[id] or not present[id] then
		return
	end
	lost[id] = true
	local run, snap = current, snapshot
	local view = if snap then snap.players[tostring(id)] else nil
	if run and view and view.state ~= "wait" then
		run:fell(now, id)
		return
	end
	task.spawn(function()
		toDoor(player, id)
		lost[id] = nil
	end)
end

local function inputs(now: number): { [number]: Types.Input }
	local out: { [number]: Types.Input } = {}
	local snap = snapshot
	for id, player in present do
		local input = Characters.input(player)
		if not input then
			continue
		end
		out[id] = input
		local view = if snap then snap.players[tostring(id)] else nil
		Characters.watch(player, now, input, view ~= nil and view.state == "tub")
		local body = Characters.body(player)
		if body and input.y < Config.player.fallY and not body.root.Anchored then
			-- подвешиваем, чтобы не долетел до высоты, где движок удаляет тела; отпустит Transfer.
			-- Уже висящий ждёт возвращения, второй раз падение не считаем.
			body.root.Anchored = true
			lose(player, now)
		end
	end
	return out
end

-- Первый промах новичку прощают один раз за всю игру.
local function noteLearned(snap: Types.Snapshot)
	for id, player in present do
		local view = snap.players[tostring(id)]
		if view and not view.newcomer then
			Data.learned(player)
		end
	end
end

local function gateOpen(snap: Types.Snapshot, now: number): boolean
	local openAt = snap.wheel.openAt
	return snap.run.phase ~= "loud" or (openAt ~= nil and now >= openAt)
end

local function seatPlayers(run: Run.Run, snap: Types.Snapshot, now: number)
	local wanted: { [number]: Player } = {}
	for id, seat in snap.tub.seats do
		local player = present[tonumber(id) or 0]
		if player then
			wanted[seat] = player
		end
	end
	TubBody.seat(wanted, now, function(player)
		return run:press(clock(), player.UserId, "stand")
	end)
end

local function step(run: Run.Run, now: number)
	local n = math.clamp(math.round((now - steppedAt) / Config.tick), 1, CATCH_UP)
	local from = steppedAt
	local where = inputs(now)
	for i = 1, n do
		run:step(from + (now - from) * i / n, where)
	end
	steppedAt = now
	local snap = run:snapshot()
	snapshot = snap
	drain(run, now)
	noteLearned(snap)
	Build.setGate(gateOpen(snap, now))
	seatPlayers(run, snap, now)
	local result = snap.result
	if result and not finished then
		finish(run, snap, result, now)
	end
	if now - stateAt >= STATE_EVERY then
		stateAt = now
		sendState(snap)
	end
	if result then
		nextRun(result, now)
	end
end

local function frame()
	local run = current
	if not run then
		return
	end
	local now = clock()
	if now - steppedAt >= Config.tick then
		step(run, now)
	end
	local snap = snapshot
	if not snap or run ~= current then
		return
	end
	local pose = run:pose()
	local loud = snap.run.phase == "loud" or snap.run.phase == "finale" or snap.tub.state == "arrived"
	TubBody.update(pose.s + snap.tub.v * (now - steppedAt), snap.water, loud, now)
	if now - poseAt >= POSE_EVERY then
		poseAt = now
		-- время шага, а не кадра: поза посчитана именно на него
		Net.get("Pose"):FireAllClients(Codec.pack(steppedAt, pose.x, pose.y, pose.z, pose.yaw, pose.s))
	end
end

------------------------------------------------------------------------- Игроки

-- Пока заход не идёт, ждём готовности клиента: иначе телефон проспит сцену двери.
local function beginFirst()
	if waiting or current then
		return
	end
	waiting = true
	local deadline = os.clock() + FIRST_WAIT
	while os.clock() < deadline do
		local any = false
		for id in present do
			any = any or ready[id] == true
		end
		if any then
			break
		end
		task.wait()
	end
	waiting = false
	begin({}, false)
end

local function enter(player: Player)
	local id = player.UserId
	Data.load(player)
	if not player.Parent then
		return
	end
	sendProfile(player)
	toDoor(player, #Players:GetPlayers())
	if not player.Parent then
		return
	end
	present[id] = player
	local run = current
	if not run then
		beginFirst()
		return
	end
	Net.get("State"):FireClient(player, sent)
	local taking = 0
	for _ in inRun do
		taking += 1
	end
	if taking < Config.maxPlayers then
		local profile = Data.get(player)
		inRun[id] = true
		Metrics.joined(id)
		run:join(clock(), {
			id = id,
			name = player.DisplayName,
			newcomer = profile ~= nil and profile.newcomer,
			unlocked = if profile then profile.level else 1,
		})
	end
end

local function leave(player: Player)
	local id = player.UserId
	local run = current
	local stats = if run then run:stats(id) else nil
	if run and stats then
		if not finished then
			print(`[Проверка] вышел посреди захода {Metrics.line(Metrics.row(id, player.DisplayName, stats))}`)
		end
		run:leave(clock(), id)
	end
	present[id] = nil
	inRun[id] = nil
	ready[id] = nil
	lost[id] = nil
	presses.forget(id)
	taps.forget(id)
	Metrics.forget(id)
	Transfer.forget(player)
	Characters.forget(player)
	Data.leave(player)
	if next(present) == nil then
		current, snapshot = nil, nil
		table.clear(sent)
	end
end

local function plain(arg: any): boolean
	local kind = type(arg)
	return kind == "nil" or kind == "boolean" or (kind == "number" and arg == arg) or (kind == "string" and #arg <= 32)
end

local function onPress(player: Player, action: any, arg: any)
	local id = player.UserId
	if type(action) ~= "string" or #action > 16 or not plain(arg) then
		return
	end
	local now = clock()
	local limiter = if TAPS[action] then taps else presses
	if not limiter.allow(id, now) then
		return
	end
	if action == "ready" then
		ready[id] = true
		return
	end
	local run = current
	if not run or not inRun[id] or Characters.muted(player, now) then
		return
	end
	run:press(now, id, action, arg)
end

function Game.start()
	TubBody.start()
	Characters.onLost = function(player)
		lose(player, clock())
	end
	Net.get("Press").OnServerEvent:Connect(onPress)
	Players.PlayerAdded:Connect(enter)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(enter, player)
	end
	RunService.Heartbeat:Connect(frame)
end

return Game
