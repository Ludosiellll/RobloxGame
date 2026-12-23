--!strict
-- Звук. SLOTS — звуки из магазина Roblox, которые любая игра берёт бесплатно: их выложили официальные партнёры
-- Pro Sound Effects (PSE) и APM Music (APM). Каждый номер проверен через магазин: есть, это звук, цена ноль.
-- Подобраны по названию, меткам, длине и измеренной громкости: на слух их ещё никто не проверял.
-- Не загрузился — играет замена из файлов, которые в клиенте Roblox лежат всегда (VOICES).

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Hold = require("@game/ReplicatedStorage/Shared/core/Hold")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Store = require("./Store")

type Ctx = Store.Ctx
type Voice = { file: string, volume: number, pitch: number, from: number?, length: number? }
type Channel = { sound: Sound, at: Attachment, busyUntil: number, stopAt: number }
type Slot = { id: string, volume: number, from: number, length: number? }

local Sound = {}

-- volume выравнивает записи разной громкости, from пропускает тишину в начале, length обрывает длинный хвост.
local function own(id: number, volume: number, from: number?, length: number?): Slot
	return { id = `rbxassetid://{id}`, volume = volume, from = from or 0, length = length }
end

local SLOTS: { [string]: Slot } = {
	-- по кругу
	musicQuiet = own(1839885984, 0.3), -- On Tiptoes, APM, 66 с
	musicLoud = own(1845463755, 0.34), -- Scary Comedy Chase, APM, 191 с
	musicHold = own(9044811581, 0.4), -- Wind-Up Birdsong (60), APM, 60 с
	hold = own(9112889917, 5), -- Underwater Ambience 1, PSE, 59 с
	house = own(9112828981, 0.7), -- Marina Ambience 2: скрип лодок и плеск, PSE, 36 с
	rush = own(9114492881, 0.5), -- Flood Massive Flowing Water 1, PSE, 27 с
	winch = own(9126234868, 0.8), -- Winch Hand Cranked, PSE, 2,7 с
	-- дела моржа, тоже по кругу
	stir = own(9116446274, 0.7), -- Making Eggs 3: ложка в миске, PSE, 16,7 с
	clock = own(9118047105, 1.3), -- Ratchet Wrench Gear Winding 4, PSE, 10,3 с
	accordion = own(1841171944, 0.5), -- Sea Shanty, аккордеон, APM, 7 с
	telescope = own(9120367738, 1), -- Vehicle Brake Squeaks Ronks 8, PSE, 19,9 с
	blanket = own(9117373366, 0.4), -- Pillow Blanket 1, PSE, 2,4 с
	boil = own(9120500963, 5, 2.2), -- Water Boil 3, PSE, 18,1 с
	-- морж
	step = own(9116478399, 0.8), -- Massive Footstep Impact 22, PSE, 1,4 с
	yawn = own(9119635600, 2.5, 0.3), -- Steer Bellows 11 (настоящего зевка в магазине нет), PSE, 3,2 с
	inhale = own(9114554782, 4, 0.4), -- Gasp Deep Inhale And Exhale 2, PSE, 2,3 с
	sneeze = own(9119304514, 1.3), -- Sneezing Comical 2, PSE, 1,3 с
	hiccup = own(9114396420, 0.8, 0.25), -- Female Hiccup 13, PSE, 1,2 с
	gulp = own(9113859745, 3), -- Comic Gulp Swallow Ice Cube 1, PSE, 1,9 с
	button = own(9117020129, 2.5), -- Mouth Pop Thudding Airy Lip Smacks 4, PSE, 0,4 с
	favour = own(9114132512, 0.8, 0, 2), -- Door Chime 10, PSE, 5,4 с
	kettle = own(9119628064, 2, 0.2), -- Steam Train Whistle Single Blows 3 (свистка чайника нет), PSE, 6,8 с
	-- люди и вещи
	take = own(9113617984, 5), -- Buggy Whip Swish 7, PSE, 0,9 с
	drop = own(9120871244, 0.35, 0.29), -- Wood Drop Wooden Log Fall 2, PSE, 1,4 с
	put = own(9120917861, 1.6), -- Wood Impacts Soft 7, PSE, 0,6 с
	open = own(9120881884, 0.7), -- Wood Groan Creak Opening Wood Chest 8, PSE, 2,2 с
	alarm = own(9042321568, 0.55), -- Pocket Ghost, Sting 2, APM, 5 с
	polite = own(9114058690, 2), -- Desk Bell Rings 1, PSE, 3,9 с
	coins = own(9113849579, 1.8), -- Coin Throws 1, PSE, 2,3 с
	pepper = own(9113917620, 1.6, 0, 1.4), -- Coral Grinds 3, PSE, 3,2 с
	gong = own(9114630316, 1.1), -- Gong Hit Resonant Trail 1, PSE, 7 с
	bell = own(9113804401, 2), -- Church Bell Soft Clanking Hits 2, PSE, 4,9 с
	-- вода и погоня
	loud = own(9116326014, 1.4, 0.15), -- Logs And Boards Splash Thrown In Water 3, PSE, 6,5 с
	gateShut = own(9116632772, 1), -- Metal Gate Slam 1, PSE, 0,6 с
	gateOpen = own(9126234872, 0.9, 0.2), -- Winch Hand Cranked, второй дубль, PSE, 4,5 с
	warn = own(9114374966, 2, 0.2), -- Fast Pass By Airy Whooshes 2, PSE, 1,4 с
	slam = own(9120610532, 1, 0.38, 5), -- Wave Crash 3, PSE, 8,6 с
	crash = own(9113647302, 1.4, 0.3), -- Bust Door Open 3, PSE, 2,1 с
	rope = own(9120672806, 8), -- Whip Wrap And Unwrap 5, PSE, 1,5 с
	splash = own(9117942473, 2.5), -- Puddle Impact 20, PSE, 2,7 с
	bigSplash = own(9119477073, 1, 0.4), -- Splash Deep Thunking Impact 4, PSE, 3,7 с
	row = own(9117941618, 3.5), -- Puddle Impact 14, PSE, 2 с
	-- итог
	win = own(9046171154, 0.38), -- Clown Parade Sting 1, APM, 7 с
	fail = own(1836245036, 1), -- Comic Falling Sting, APM, 2 с
}
Sound.slots = SLOTS

local F = "rbxasset://sounds/"
local STEP = F .. "action_jump_land.mp3"
local BOOM = F .. "impact_explosion_03.mp3"
local SPLASH = F .. "impact_water.mp3"
local TICK = F .. "volume_slider.ogg"
local HIT = F .. "oof.ogg"
local HOP = F .. "action_jump.mp3"
local RISE = F .. "action_get_up.mp3"
local WIND = F .. "action_falling.ogg"
local SWIM = F .. "action_swim.mp3"

local function voice(file: string, volume: number, pitch: number): Voice
	return { file = file, volume = volume, pitch = pitch }
end

-- Замены: один звук может складываться из нескольких.
local VOICES: { [string]: { Voice } } = {
	step = { voice(STEP, 0.7, 0.5) },
	take = { voice(HOP, 0.35, 1.5), voice(TICK, 0.4, 1.2) },
	drop = { voice(STEP, 0.6, 0.9) },
	put = { voice(STEP, 0.7, 0.75), voice(TICK, 0.5, 1.5) },
	open = { voice(RISE, 0.5, 0.7), voice(TICK, 0.4, 0.9) },
	alarm = { voice(TICK, 0.9, 0.55), voice(TICK, 0.7, 0.82) },
	polite = { voice(TICK, 0.7, 1.5), voice(TICK, 0.6, 1.9) },
	caught = { voice(BOOM, 0.25, 2.2), voice(HIT, 0.4, 0.7) },
	kettle = { voice(WIND, 0.4, 2.4) },
	yawn = { voice(WIND, 0.5, 0.55) },
	inhale = { voice(WIND, 0.7, 0.8) },
	sneeze = { voice(BOOM, 0.8, 1.5), voice(SPLASH, 1, 0.7) },
	gong = { voice(BOOM, 0.5, 0.45) },
	bell = { voice(TICK, 1, 0.35) },
	pepper = { voice(STEP, 0.4, 2) },
	button = { voice(TICK, 0.7, 2.2) },
	hiccup = { voice(RISE, 0.6, 1.6) },
	gulp = { voice(SWIM, 0.7, 0.5) },
	favour = { voice(TICK, 0.6, 1.2), voice(TICK, 0.6, 1.5) },
	coins = { voice(TICK, 0.5, 2), voice(TICK, 0.5, 2.3), voice(TICK, 0.5, 2.6) },
	loud = { voice(BOOM, 0.8, 0.6), voice(SPLASH, 1, 0.5) },
	gateShut = { voice(BOOM, 0.8, 0.9), voice(STEP, 1, 0.4) },
	gateOpen = { voice(BOOM, 0.6, 0.7), voice(SPLASH, 1, 0.6) },
	warn = { voice(WIND, 0.6, 1.4) },
	slam = { voice(BOOM, 1, 0.8), voice(SPLASH, 1, 0.6) },
	ram = { voice(BOOM, 0.6, 1.2), voice(SPLASH, 0.8, 0.9) },
	crash = { voice(BOOM, 0.8, 0.7), voice(HIT, 0.4, 0.5) },
	rope = { voice(HOP, 0.8, 0.6) },
	free = { voice(HOP, 0.6, 1.3) },
	knock = { voice(HIT, 0.5, 1) },
	splash = { voice(SPLASH, 0.5, 1.2) },
	bigSplash = { voice(SPLASH, 1, 0.55) },
	lost = { voice(SPLASH, 0.5, 0.8) },
	wheelFree = { voice(BOOM, 0.35, 1.8), voice(TICK, 0.7, 1) },
	row = { voice(SPLASH, 0.3, 1.6) },
	swing = { voice(HOP, 0.6, 0.8) },
	win = { voice(TICK, 0.8, 1), voice(TICK, 0.8, 1.26), voice(TICK, 0.8, 1.5) },
	fail = { voice(TICK, 0.8, 0.8), voice(TICK, 0.8, 0.6) },
}

Sound.voices = VOICES

-- Что играет по кругу и чем заменить, если не загрузилось. false — без этого просто тише.
type Loop = { file: string, volume: number, pitch: number }
local LOOPS: { [string]: Loop | false } = {
	musicQuiet = false,
	musicLoud = false,
	musicHold = false,
	hold = false,
	house = false,
	rush = voice(SWIM, 0.6, 0.6),
	winch = voice(STEP, 0.35, 1.4),
	stir = voice(SWIM, 0.25, 1.6),
	clock = voice(TICK, 0.4, 0.8),
	accordion = false,
	telescope = voice(TICK, 0.25, 0.5),
	blanket = false,
	boil = false,
}
Sound.loops = LOOPS

-- Дело моржа → его звук.
local CHORES: { [string]: string } = {
	tea = "boil",
	soup = "stir",
	clock = "clock",
	accordion = "accordion",
	telescope = "telescope",
	bed = "blanket",
}
local CHORD: { [string]: boolean } = { alarm = true, polite = true, win = true, fail = true, favour = true, coins = true }

local CHANNELS = 20
local FAR = 150

local channels: { Channel } = {}
local group: SoundGroup
local speaker: Part
local loops: { [string]: Sound } = {}
local spots: { [string]: Attachment } = {} -- у звуков с местом: дело моржа и лебёдка
local broken: { [string]: boolean } = {} -- не загрузились
local lastWheel, turnedAt = 0, -100
local lastAct, lastStart = "", 0

local function free(now: number): Channel
	local best = channels[1]
	for _, c in channels do
		if now >= c.busyUntil then
			return c
		end
		if c.busyUntil < best.busyUntil then
			best = c
		end
	end
	return best
end

local function sing(v: Voice, at: Vector3?, now: number, delay: number)
	local c = free(now)
	c.busyUntil = now + (v.length or 1.6) + delay
	c.stopAt = if v.length then c.busyUntil else math.huge
	local s = c.sound
	s:Stop()
	s.SoundId = v.file
	s.Volume = v.volume
	s.PlaybackSpeed = v.pitch * (1 + (math.random() - 0.5) * 0.08)
	-- без места звук слышен одинаково везде: ставим его к самому слушателю
	s.RollOffMaxDistance = if at then FAR else 100000
	s.RollOffMinDistance = if at then 14 else 10000
	c.at.WorldPosition = at or Vector3.zero
	if delay > 0 then
		task.delay(delay, function()
			s:Play()
		end)
	else
		s.TimePosition = v.from or 0
		s:Play()
	end
end

local function play(ctx: Ctx, name: string, at: Vector3?, power: number?)
	local now = ctx.store.now()
	local slot = SLOTS[name]
	if slot and not broken[slot.id] then
		sing({ file = slot.id, volume = slot.volume * (power or 1), pitch = 1, from = slot.from, length = slot.length }, at, now, 0)
		return
	end
	for i, v in VOICES[name] or {} do
		sing(v, at, now, if CHORD[name] then (i - 1) * 0.11 else 0)
	end
end

local function point(e: any): Vector3?
	return if e.x and e.z then Vector3.new(e.x, e.y or 3, e.z) else nil
end

local function whereIs(ctx: Ctx, id: any): Vector3?
	local root = if id ~= nil then ctx.store:root(id) else nil
	return if root then root.Position else nil
end

local function mouthAt(): Vector3?
	return if HostView.known() then HostView.mouth().Position else nil
end

-- at — место в мире; без него звук слышен отовсюду одинаково.
local function loop(name: string, at: boolean)
	local slot = SLOTS[name]
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = slot.id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = group
	if at then
		local spot = Instance.new("Attachment")
		spot.Parent = speaker
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 14
		s.RollOffMaxDistance = FAR
		s.Parent = spot
		spots[name] = spot
	else
		s.Parent = SoundService
	end
	loops[name] = s
end

-- Звук, который не пришёл, заменяем сразу, чтобы игра не молчала.
local function failed(id: string)
	broken[id] = true
	for name, s in loops do
		if s.SoundId == id then
			local other = LOOPS[name]
			s:Stop()
			s.SoundId = if other then other.file else ""
			s.PlaybackSpeed = if other then other.pitch else 1
		end
	end
end

local function preload()
	local folder = Instance.new("Folder")
	folder.Name = "Preload"
	local list: { Instance } = {}
	for name, slot in SLOTS do
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = slot.id
		s.Parent = folder
		table.insert(list, s)
	end
	folder.Parent = SoundService
	task.spawn(function()
		ContentProvider:PreloadAsync(list, function(id: string, status: Enum.AssetFetchStatus)
			if status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut then
				failed(id)
			end
		end)
	end)
end

function Sound.start(ctx: Ctx)
	local store = ctx.store
	group = Instance.new("SoundGroup")
	group.Name = "World"
	group.Volume = 0.8
	group.Parent = SoundService
	speaker = Instance.new("Part")
	speaker.Name = "Speaker"
	speaker.Anchored = true
	speaker.CanCollide = false
	speaker.CanQuery = false
	speaker.CanTouch = false
	speaker.Transparency = 1
	speaker.Size = Vector3.one * 0.2
	speaker.CFrame = CFrame.identity
	speaker.Parent = ctx.view
	for i = 1, CHANNELS do
		local at = Instance.new("Attachment")
		at.Parent = speaker
		local s = Instance.new("Sound")
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.SoundGroup = group
		s.Parent = at
		channels[i] = { sound = s, at = at, busyUntil = 0, stopAt = math.huge }
	end
	for _, chore in CHORES do
		loop(chore, true)
	end
	loop("winch", true)
	local w = Layout.spots.wheel
	spots.winch.WorldPosition = Vector3.new(w.x, w.y, w.z)
	for _, name in { "musicQuiet", "musicLoud", "musicHold", "hold", "house", "rush" } do
		loop(name, false)
	end
	preload()

	for _, name in { "put", "lost" } do
		store:onEvent(name, function(e)
			play(ctx, name, point(e))
		end)
	end
	store:onEvent("thud", function(e)
		play(ctx, e.what, point(e))
		if e.what == "crash" then
			play(ctx, "bigSplash", point(e))
		end
	end)
	store:onEvent("move", function(e)
		if e.how == "swallow" or e.how == "dive" then
			play(ctx, "gulp", if tostring(e.id) == store.id then nil else mouthAt())
		end
	end)
	-- пуговица отлетела или её пришили обратно
	for _, name in { "caught", "served" } do
		store:onEvent(name, function(e)
			if e.button then
				play(ctx, "button", mouthAt())
			end
			if name == "served" then
				play(ctx, "polite", mouthAt())
			end
		end)
	end
	store:onEvent("favour", function()
		play(ctx, "favour", mouthAt())
	end)
	for _, name in { "alarm", "polite", "caught", "knock", "free" } do
		store:onEvent(name, function(e)
			play(ctx, name, whereIs(ctx, e.id))
		end)
	end
	for _, name in { "yawn", "inhale", "sneeze" } do
		store:onEvent(name, function()
			play(ctx, name, mouthAt())
		end)
	end
	-- свои нажатия звучат сразу, чужие — по событию
	store:onEvent("take", function(e)
		if tostring(e.id) ~= store.id then
			play(ctx, "take", point(e))
		end
	end)
	store:onEvent("drop", function(e)
		play(ctx, "drop", point(e))
	end)
	store:onEvent("open", function(e)
		local at: Vector3? = nil
		for _, item in Layout.loot do
			if e.items and item.id == e.items[1] then
				at = Vector3.new(item.x, 3, item.z)
			end
		end
		play(ctx, "open", at)
	end)
	store:onEvent("teaReady", function()
		local k = Layout.spots.kettle
		play(ctx, "kettle", Vector3.new(k.x, k.y, k.z))
	end)
	store:onEvent("wheelFree", function()
		local w = Layout.spots.wheel
		play(ctx, "wheelFree", Vector3.new(w.x, w.y, w.z))
	end)
	store:onEvent("gong", function(e)
		if tostring(e.id) ~= store.id then
			play(ctx, "gong", Vector3.new(Layout.spots.gong.x, 5, Layout.spots.gong.z))
		end
	end)
	store:onEvent("bell", function(e)
		if tostring(e.id) ~= store.id then
			play(ctx, "bell", Vector3.new(Hold.bell.x, 6, Hold.bell.z))
		end
	end)
	store:onEvent("loud", function()
		play(ctx, "loud")
	end)
	store:onEvent("warn", function(e)
		play(ctx, "warn", point(e))
	end)
	store:onEvent("boom", function(e)
		play(ctx, e.kind, point(e))
		if e.kind == "slam" then
			play(ctx, "bigSplash", point(e))
		end
	end)
	store:onEvent("splash", function(e)
		play(ctx, if e.power > 0.7 then "bigSplash" else "splash", point(e))
	end)
	store:onEvent("step", function(e)
		play(ctx, "step", point(e), 0.4 + 0.6 * (e.power or 1))
	end)
	store:onEvent("result", function()
		local result = store.snapshot.result
		play(ctx, if result and not result.win then "fail" else "win")
		task.delay(1.2, function()
			play(ctx, "coins")
		end)
	end)

	local own: { [string]: string } = { take = "take", heart = "take", pearl = "take", tea = "take", help = "take", gong = "gong", bell = "bell", pepper = "pepper", swing = "swing", row = "row" }
	store:onPress(function(action)
		local name = own[action]
		if name then
			play(ctx, name, whereIs(ctx, store.id))
		end
	end)
end

local function musicFor(ctx: Ctx): string
	local me = ctx.store:me()
	if me and me.state == "hold" then
		return "musicHold"
	end
	local phase = ctx.store.snapshot.run.phase
	-- на итоге молчит: там играет сам итог
	return if phase == "result" then "" elseif phase == "loud" or phase == "finale" then "musicLoud" else "musicQuiet"
end

-- share — доля своей громкости: 1 играет как задумано, 0 стихает и останавливается.
local function aim(name: string, share: number, k: number)
	local s = loops[name]
	local slot, other = SLOTS[name], LOOPS[name]
	local full = if not broken[slot.id] then slot.volume elseif other then other.volume else 0
	s.Volume += (full * share - s.Volume) * k
	if s.Volume > 0.01 then
		if not s.IsPlaying then
			s.TimePosition = if broken[slot.id] then 0 else slot.from
			s:Play()
		end
	elseif s.IsPlaying then
		s:Stop()
	end
end

-- Морж занят: звук дела идёт из рук, пока он за ним стоит.
local function stepHost(ctx: Ctx, now: number, dt: number)
	local host = ctx.store.snapshot.host
	local at = mouthAt()
	if host.act ~= lastAct or host.start ~= lastStart then
		lastAct, lastStart = host.act, host.start
		if host.act == "hiccup" then
			play(ctx, "hiccup", at)
		elseif host.act == "sip" then
			play(ctx, "gulp", at)
		end
	end
	local current = if host.act == "chore" and host.chore then CHORES[host.chore] else nil
	for _, name in CHORES do
		if name == current and at then
			spots[name].WorldPosition = at
		end
		aim(name, if name == current then 1 else 0, Ease.follow(dt, 9))
	end
	-- лебёдка трещит, пока штурвал идёт вперёд
	local progress = ctx.store.snapshot.wheel.progress
	if progress > lastWheel then
		turnedAt = now
	end
	lastWheel = progress
	aim("winch", if now - turnedAt < 0.35 then 1 else 0, Ease.follow(dt, 12))
end

function Sound.step(ctx: Ctx, dt: number)
	local snapshot = ctx.store.snapshot
	local now = ctx.store.now()
	local me = ctx.store:me()
	local inside = me ~= nil and me.state == "hold"
	local loud = snapshot.run.phase == "loud" or snapshot.run.phase == "finale"
	-- шум воды: сильнее, когда ворота открыты и поток несёт
	local level = Water.level(snapshot.water, now)
	local flowing = snapshot.water.drainFrom ~= nil and now >= snapshot.water.drainFrom
	local k = Ease.follow(dt, 2)
	aim("rush", if inside then 0.12 elseif level < 0.1 then 0 elseif flowing then 1 else 0.5, k)
	aim("hold", if inside then 1 else 0, k)
	aim("house", if inside or loud then 0 else 1, k)
	local current = musicFor(ctx)
	for _, name in { "musicQuiet", "musicLoud", "musicHold" } do
		aim(name, if name == current then 1 else 0, k)
	end
	stepHost(ctx, now, dt)
	for _, c in channels do
		if now >= c.stopAt then
			c.stopAt = math.huge
			c.sound:Stop()
		end
	end
end

return Sound
