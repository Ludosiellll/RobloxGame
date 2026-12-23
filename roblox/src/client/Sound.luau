--!strict
-- Звук. В клиенте Roblox всегда лежат только эти файлы, поэтому всё собрано из них разной высотой.
-- Чтобы поставить свой звук, впиши его id в SLOTS: "rbxassetid://…". Пустая строка — играет замена из файлов
-- или, если замены нет, тишина.

local SoundService = game:GetService("SoundService")

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Hold = require("@game/ReplicatedStorage/Shared/core/Hold")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Store = require("./Store")

type Ctx = Store.Ctx
type Voice = { file: string, volume: number, pitch: number }
type Channel = { sound: Sound, at: Attachment, busyUntil: number }

local Sound = {}

-- Своё: сюда вписать id, когда звуки появятся.
local SLOTS: { [string]: string } = {
	musicQuiet = "",
	musicLoud = "",
	musicHold = "",
	musicResult = "",
	gong = "",
	bell = "",
	sneeze = "",
	yawn = "",
	kettle = "",
	accordion = "",
}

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
	loud = { voice(BOOM, 0.8, 0.6), voice(SPLASH, 1, 0.5) },
	gateShut = { voice(BOOM, 0.8, 0.9), voice(STEP, 1, 0.4) },
	gateOpen = { voice(BOOM, 0.6, 0.7), voice(SPLASH, 1, 0.6) },
	warn = { voice(WIND, 0.6, 1.4) },
	slam = { voice(BOOM, 1, 0.8), voice(SPLASH, 1, 0.6) },
	ram = { voice(BOOM, 0.6, 1.2), voice(SPLASH, 0.8, 0.9) },
	rope = { voice(HOP, 0.8, 0.6) },
	free = { voice(HOP, 0.6, 1.3) },
	knock = { voice(HIT, 0.5, 1) },
	splash = { voice(SPLASH, 0.5, 1.2) },
	bigSplash = { voice(SPLASH, 1, 0.55) },
	lost = { voice(SPLASH, 0.5, 0.8) },
	wheelFree = { voice(BOOM, 0.35, 1.8), voice(TICK, 0.7, 1) },
	wheel = { voice(STEP, 0.35, 1.4) },
	row = { voice(SPLASH, 0.3, 1.6) },
	swing = { voice(HOP, 0.6, 0.8) },
	win = { voice(TICK, 0.8, 1), voice(TICK, 0.8, 1.26), voice(TICK, 0.8, 1.5) },
	fail = { voice(TICK, 0.8, 0.8), voice(TICK, 0.8, 0.6) },
}

local CHANNELS = 16
local FAR = 150

local channels: { Channel } = {}
local group: SoundGroup
local speaker: Part
local rush: Sound
local music: { [string]: Sound } = {}
local lastWheel = 0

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
	c.busyUntil = now + 1.6 + delay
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
		s:Play()
	end
end

local function play(ctx: Ctx, name: string, at: Vector3?)
	local now = ctx.store.now()
	local own = SLOTS[name]
	if own and own ~= "" then
		sing(voice(own, 0.8, 1), at, now, 0)
		return
	end
	local chord = name == "alarm" or name == "polite" or name == "win" or name == "fail"
	for i, v in VOICES[name] or {} do
		sing(v, at, now, if chord then (i - 1) * 0.11 else 0)
	end
end

local function point(e: any): Vector3?
	return if e.x and e.z then Vector3.new(e.x, e.y or 3, e.z) else nil
end

local function whereIs(ctx: Ctx, id: any): Vector3?
	local root = if id ~= nil then ctx.store:root(id) else nil
	return if root then root.Position else nil
end

local function loop(name: string, file: string, volume: number, pitch: number): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = file
	s.Looped = true
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.SoundGroup = group
	s.Parent = SoundService
	return s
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
		channels[i] = { sound = s, at = at, busyUntil = 0 }
	end
	rush = loop("Rush", SWIM, 0, 0.6)
	for name, id in SLOTS do
		if id ~= "" and name:sub(1, 5) == "music" then
			music[name] = loop(name, id, 0, 1)
		end
	end

	for _, name in { "put", "lost" } do
		store:onEvent(name, function(e)
			play(ctx, name, point(e))
		end)
	end
	store:onEvent("thud", function(e)
		play(ctx, e.what, point(e))
	end)
	for _, name in { "alarm", "polite", "caught", "knock", "free" } do
		store:onEvent(name, function(e)
			play(ctx, name, whereIs(ctx, e.id))
		end)
	end
	for _, name in { "yawn", "inhale", "sneeze" } do
		store:onEvent(name, function()
			play(ctx, name, if HostView.known() then HostView.mouth().Position else nil)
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
		for _, item in Layout.items do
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
	end)
	store:onEvent("splash", function(e)
		play(ctx, if e.power > 0.7 then "bigSplash" else "splash", point(e))
	end)
	store:onEvent("step", function(e)
		play(ctx, "step", point(e))
	end)
	store:onEvent("result", function()
		local result = store.snapshot.result
		play(ctx, if result and not result.win then "fail" else "win")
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
	return if phase == "result" then "musicResult" elseif phase == "loud" or phase == "finale" then "musicLoud" else "musicQuiet"
end

local function aim(s: Sound, volume: number, k: number)
	s.Volume += (volume - s.Volume) * k
	if s.Volume > 0.01 then
		if not s.IsPlaying then
			s:Play()
		end
	elseif s.IsPlaying then
		s:Stop()
	end
end

function Sound.step(ctx: Ctx, dt: number)
	local snapshot = ctx.store.snapshot
	local now = ctx.store.now()
	local me = ctx.store:me()
	local inside = me ~= nil and me.state == "hold"
	-- шум воды: сильнее, когда ворота открыты и поток несёт
	local level = Water.level(snapshot.water, now)
	local flowing = snapshot.water.drainFrom ~= nil and now >= snapshot.water.drainFrom
	local k = Ease.follow(dt, 2)
	aim(rush, if inside then 0.08 elseif level < 0.1 then 0 elseif flowing then 0.6 else 0.3, k)
	local current = musicFor(ctx)
	for name, s in music do
		aim(s, if name == current then 0.5 else 0, k)
	end
	-- штурвал щёлкает на каждой восьмой оборота
	local notch = math.floor(snapshot.wheel.progress * 24)
	if notch ~= lastWheel then
		if notch > lastWheel then
			local w = Layout.spots.wheel
			play(ctx, "wheel", Vector3.new(w.x, w.y, w.z))
		end
		lastWheel = notch
	end
end

return Sound
