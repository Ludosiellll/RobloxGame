--!strict
-- Службы Roblox: время кадра, игроки, ввод, твины, звук, анимации, сохранение и мелочи.
local Data = require("./Data") :: any
local Characters = require("./Characters") :: any
local Gui = require("./Gui") :: any
local Instances = require("./Instances") :: any
local Kind = require("./Kind")
local Physics = require("./Physics") :: any
local Scheduler = require("./Scheduler")
local serde = require("@lune/serde") :: any

local Services: any = {}

local prop = Physics.prop
local emit, write = Instances.emit, Instances.write
local typeof: any = Kind.typeof
local Enum = Data.Enum
local v2 = Data.v2

local function wait(world: any, seconds: number)
	Scheduler.sleep(world, coroutine.running(), seconds, false)
	coroutine.yield()
end
local function none() end
local function serverOnly(d: any, what: string)
	if not d.world.isServer then
		error(`{what} can only be called from the server`, 0)
	end
end
local function clientOnly(d: any, what: string)
	if d.world.isServer then
		error(`{what} can only be called from the client`, 0)
	end
end

------------------------------------------------------------------------- DataModel

local SM = Instances.class("ServiceProvider")
SM.GetService = function(d: any, name: any): any
	local desc = Instances.describe(name)
	if not desc or not desc.service then
		error(`'{name}' is not a valid Service name`, 0)
	end
	return d.world:service(name).proxy
end
SM.FindService = SM.GetService
local GM, GG = Instances.class("DataModel")
GG.PlaceId = function(d: any)
	return if d.world.engine.options.published then 1001 else 0
end
GG.GameId = function(d: any)
	return if d.world.engine.options.published then 1000 else 0
end
GG.JobId = function(d: any)
	return if d.world.engine.options.studio then "" else "mock-job"
end
GG.PlaceVersion = function()
	return 1
end
GG.CreatorId = function()
	return 1
end
GG.PrivateServerId = function(d: any)
	return if d.world.engine.options.owner then "mock-private" else ""
end
GG.PrivateServerOwnerId = function(d: any)
	return d.world.engine.options.owner or 0
end
GG.Workspace = function(d: any)
	return d.world.workspace
end
GM.IsLoaded = function(d: any)
	return d.world.loaded == true
end
GM.BindToClose = function(d: any, fn: any)
	serverOnly(d, "BindToClose")
	table.insert(d.world.closers, fn)
end
local WM = Instances.class("Workspace")
WM.GetServerTimeNow = function(d: any)
	return d.world.engine:serverTime()
end
WM.GetRealPhysicsFPS = function()
	return 60
end
local _, WG = Instances.class("Workspace")
WG.DistributedGameTime = function(d: any)
	return d.world.engine.t
end

local _, BG, BS = Instances.class("BaseScript")
BG.Enabled = function(d: any)
	return not prop(d, "Disabled")
end
BS.Enabled = function(d: any, v: any)
	write(d, "Disabled", not v)
end

------------------------------------------------------------------------ RunService

local RM, RG = Instances.class("RunService")
RM.IsServer = function(d: any)
	return d.world.isServer
end
RM.IsClient = function(d: any)
	return not d.world.isServer
end
RM.IsStudio = function(d: any)
	return d.world.engine.options.studio
end
RM.IsRunning = function()
	return true
end
RM.IsRunMode = function()
	return false
end
RM.IsEdit = function()
	return false
end
RG.FrameNumber = function(d: any)
	return d.world.engine.frame
end
RM.BindToRenderStep = function(d: any, name: any, priority: any, fn: any)
	clientOnly(d, "RunService:BindToRenderStep")
	table.insert(d.world.renderSteps, { name = name, priority = priority, fn = fn, order = #d.world.renderSteps })
	table.sort(d.world.renderSteps, function(a: any, b: any)
		return a.priority < b.priority or (a.priority == b.priority and a.order < b.order)
	end)
end
RM.UnbindFromRenderStep = function(d: any, name: any)
	for i, s in d.world.renderSteps do
		if s.name == name then
			table.remove(d.world.renderSteps, i)
			return
		end
	end
	error(`Attempt to unbind {name}, which is not bound`, 0)
end
for _, event in { "RenderStepped", "PreRender" } do
	Instances.onSignal[event] = function(d: any)
		if d.world.isServer then
			error(`{event} event can only be used from local scripts`, 0)
		end
	end
end

--------------------------------------------------------------------------- Players

local PM, PG = Instances.class("Players")
PG.LocalPlayer = function(d: any)
	return if d.world.isServer then nil else d.world.player
end
PG.NumPlayers = function(d: any)
	return #PM.GetPlayers(d)
end
PM.GetPlayers = function(d: any): any
	local out = {}
	for _, c in d.children do
		if c.desc.name == "Player" then
			table.insert(out, c.proxy)
		end
	end
	return out
end
PM.GetPlayerByUserId = function(d: any, id: any)
	for _, c in d.children do
		if c.desc.name == "Player" and prop(c, "UserId") == id then
			return c.proxy
		end
	end
	return nil
end
PM.GetPlayerFromCharacter = function(d: any, model: any)
	for _, c in d.children do
		if model and c.desc.name == "Player" and c.props.Character == model._ then
			return c.proxy
		end
	end
	return nil
end
PM.GetNameFromUserIdAsync = function(d: any, id: any)
	wait(d.world, 0.1)
	return `Player{id}`
end
PM.GetUserThumbnailAsync = function(d: any, id: any)
	wait(d.world, 0.1)
	return `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150`, true
end

local UM, UG = Instances.class("Player")
UM.GetNetworkPing = function(d: any)
	return (if d.link then d.link.ping else d.world.client.ping) / 1000
end
UM.Kick = function(d: any, message: any)
	d.world.engine:warn(d.world, `{d.name} was kicked: {message}`)
	d.world.engine:kick(d)
end
UM.Move = function(d: any, direction: any, relative: any)
	clientOnly(d, "Player:Move")
	local model = d.props.Character
	local hum = model and Instances.findClass(model, "Humanoid")
	if hum and hum.actor then
		hum.proxy:Move(direction, relative)
	end
end
UM.HasAppearanceLoaded = function(d: any)
	return d.props.Character ~= nil
end
UM.DistanceFromCharacter = function(d: any, point: any)
	local model = d.props.Character
	local root = model and Instances.find(model, "HumanoidRootPart", false)
	return if root then (Physics.cfOf(root).Position - point).Magnitude else 0
end
UM.RequestStreamAroundAsync = function(d: any)
	wait(d.world, 0.1)
end
UM.IsInGroupAsync = function(d: any)
	wait(d.world, 0.1)
	return false
end
UM.GetJoinData = function()
	return {}
end
UG.AccountAge = function()
	return 100
end
UG.LocaleId = function(d: any)
	return if d.link then d.link.locale else d.world.client.locale
end
UG.MembershipType = function()
	return Enum.MembershipType.None
end

local function spawnPoint(world: any): any
	for _, x in world.workspace.children do
		local hit: any = nil
		Instances.eachBelow(x, function(c: any)
			if c.desc.name == "SpawnLocation" and prop(c, "Enabled") then
				hit = c
			end
		end)
		if hit then
			return Data.CFrame.new(0, prop(hit, "Size").Y / 2 + 3, 0) + Physics.cfOf(hit).Position
		end
	end
	return Data.CFrame.new(0, 100, 0)
end

-- Как в игре: старый персонаж удалён, новый собран, поставлен на точку появления, и только потом функция вернулась.
local function load(d: any, scales: any)
	serverOnly(d, "LoadCharacter")
	local world = d.world
	if d.dead or not d.parent then
		error(`LoadCharacter: player {d.name} is not in the game`, 0)
	end
	wait(world, 0.1)
	if d.dead then
		return
	end
	local old = d.props.Character
	if old then
		emit(d, "CharacterRemoving", old.proxy)
		write(d, "Character", nil)
		Instances.destroy(old)
	end
	local model = Characters.build(world, d.name, spawnPoint(world), scales)
	local root = model.props.PrimaryPart
	root.owner = d
	root.epoch = 1
	write(d, "Character", model)
	Instances.setParent(model, world.workspace)
	emit(d, "CharacterAdded", model.proxy)
	wait(world, 0.15)
	if not d.dead and not model.dead then
		emit(d, "CharacterAppearanceLoaded", model.proxy)
	end
end
UM.LoadCharacterAsync = function(d: any)
	load(d, d.link.look)
end
UM.LoadCharacter = UM.LoadCharacterAsync

local RULES = { AvatarType = "#GameAvatarType", ScaleMode = "#AvatarSettingsScaleMode", BuildMode = "#AvatarSettingsBuildMode", CustomWorldHeight = "NumberRange", CustomBuildHeight = "NumberRange", CustomBuildWidth = "NumberRange", CustomBuildHead = "NumberRange", CustomBuildBodyType = "NumberRange", CustomBuildProportions = "NumberRange" }
UM.LoadCharacterWithAvatarRulesAsync = function(d: any, rules: any)
	if d.world.engine.options.noAvatarRules then
		error("LoadCharacterWithAvatarRulesAsync is not enabled", 0)
	end
	local body = typeof(rules) == "table" and rules.AvatarRules and rules.AvatarRules.AvatarBodyRules
	if not body then
		error("not implemented in mock: LoadCharacterWithAvatarRulesAsync without AvatarBodyRules", 0)
	end
	for key, value in body do
		if not (RULES :: any)[key] then
			error(`LoadCharacterWithAvatarRulesAsync: {key} is not a property of AvatarBodyRules`, 0)
		end
		Instances.convert((RULES :: any)[key], value, `AvatarBodyRules.{key}`)
	end
	local look = table.clone(d.link.look)
	if body.ScaleMode == Enum.AvatarSettingsScaleMode.CustomScale and body.CustomWorldHeight then
		local tall = 5 * look.HeightScale * (1 + 0.15 * look.BodyTypeScale)
		local fit = math.clamp(tall, body.CustomWorldHeight.Min, body.CustomWorldHeight.Max)
		look.HeightScale *= fit / tall
	end
	load(d, look)
end
UM.LoadCharacterWithHumanoidDescriptionAsync = function(d: any, look: any)
	local scales: any = {}
	for _, key in { "HeightScale", "WidthScale", "DepthScale", "HeadScale", "BodyTypeScale", "ProportionScale" } do
		scales[key] = prop(look._, key)
	end
	load(d, scales)
end
UM.LoadCharacterWithHumanoidDescription = UM.LoadCharacterWithHumanoidDescriptionAsync

local _, _, playerSet = Instances.class("Player")
playerSet.Character = function(d: any, v: any)
	d.props.Character = v
	d.unset = d.unset or {}
	d.unset.Character = v == nil or nil
	if not d.world.isServer and v then
		-- клиент узнаёт о персонаже, когда тот уже в его мире
		d.world:characterArrived(d, v)
	end
end

----------------------------------------------------------------------- TweenService

local function bounce(k: number): number
	if k < 1 / 2.75 then
		return 7.5625 * k * k
	elseif k < 2 / 2.75 then
		k -= 1.5 / 2.75
		return 7.5625 * k * k + 0.75
	elseif k < 2.5 / 2.75 then
		k -= 2.25 / 2.75
		return 7.5625 * k * k + 0.9375
	end
	k -= 2.625 / 2.75
	return 7.5625 * k * k + 0.984375
end
local EASE: any = {
	Linear = function(k: number)
		return k
	end,
	Quad = function(k: number)
		return k * k
	end,
	Cubic = function(k: number)
		return k ^ 3
	end,
	Quart = function(k: number)
		return k ^ 4
	end,
	Quint = function(k: number)
		return k ^ 5
	end,
	Sine = function(k: number)
		return 1 - math.cos(k * math.pi / 2)
	end,
	Exponential = function(k: number)
		return if k <= 0 then 0 else 2 ^ (10 * (k - 1))
	end,
	Circular = function(k: number)
		return 1 - math.sqrt(math.max(0, 1 - k * k))
	end,
	Back = function(k: number)
		return k * k * (2.70158 * k - 1.70158)
	end,
	Elastic = function(k: number)
		return if k <= 0 or k >= 1 then k else -(2 ^ (10 * (k - 1))) * math.sin((k - 1.075) * 2 * math.pi / 0.3)
	end,
	Bounce = function(k: number)
		return 1 - bounce(1 - k)
	end,
}
local function ease(k: number, style: string, direction: string): number
	local f = EASE[style]
	if direction == "In" then
		return f(k)
	elseif direction == "Out" then
		return 1 - f(1 - k)
	end
	return if k < 0.5 then f(k * 2) / 2 else 1 - f(2 - k * 2) / 2
end
local function mix(a: any, b: any, k: number): any
	local kind = typeof(a)
	if kind == "number" then
		return a + (b - a) * k
	elseif kind == "boolean" or kind == "EnumItem" then
		return if k >= 1 then b else a
	elseif kind == "UDim" then
		return Data.UDim.new(a.Scale + (b.Scale - a.Scale) * k, a.Offset + (b.Offset - a.Offset) * k)
	elseif kind == "Rect" then
		return Data.Rect.new(a.Min:Lerp(b.Min, k), a.Max:Lerp(b.Max, k))
	end
	return a:Lerp(b, k)
end
local TWEENABLE = { number = true, boolean = true, CFrame = true, Rect = true, Color3 = true, UDim = true, UDim2 = true, Vector2 = true, Vector3 = true, EnumItem = true }

local TM = Instances.class("TweenService")
TM.Create = function(d: any, inst: any, info: any, goals: any)
	local target = inst._
	for name, value in goals do
		local p = target.desc.props[name]
		if not p then
			error(`TweenService:Create no property named '{name}' for object '{target.name}'`, 0)
		elseif not TWEENABLE[typeof(value)] then
			error(`TweenService:Create property named '{name}' cannot be tweened due to type mismatch (property is a '{p.type}', but given type is '{typeof(value)}')`, 0)
		end
		Instances.convert(p.type, value, `tween goal {name}`)
	end
	local tween = Instances.make(d.world, "Tween")
	tween.props.Instance = target
	tween.props.TweenInfo = info
	tween.goals = table.clone(goals)
	tween.props.PlaybackState = Enum.PlaybackState.Begin
	return tween.proxy
end
TM.GetValue = function(_: any, k: any, style: any, direction: any)
	return ease(math.clamp(k, 0, 1), style.Name, direction.Name)
end
local BM = Instances.class("TweenBase")
local function stopTween(d: any, state: any)
	d.world.tweens[d] = nil
	d.props.PlaybackState = state
	emit(d, "Completed", state)
end
BM.Play = function(d: any)
	if d.props.PlaybackState == Enum.PlaybackState.Playing then
		return
	end
	if d.props.PlaybackState ~= Enum.PlaybackState.Paused then
		d.spent = 0
		d.from = {}
		for name in d.goals do
			d.from[name] = d.props.Instance.proxy[name]
		end
	end
	-- новый твин отбирает свойство у старого
	for other in d.world.tweens do
		if other.props.Instance == d.props.Instance then
			for name in d.goals do
				if other.goals[name] ~= nil then
					stopTween(other, Enum.PlaybackState.Cancelled)
					break
				end
			end
		end
	end
	d.props.PlaybackState = Enum.PlaybackState.Playing
	d.world.tweens[d] = true
end
BM.Pause = function(d: any)
	d.world.tweens[d] = nil
	d.props.PlaybackState = Enum.PlaybackState.Paused
end
BM.Cancel = function(d: any)
	if d.props.PlaybackState == Enum.PlaybackState.Playing or d.props.PlaybackState == Enum.PlaybackState.Paused then
		stopTween(d, Enum.PlaybackState.Cancelled)
	end
end
function Services.stepTweens(world: any, dt: number)
	for d in table.clone(world.tweens) do
		if world.tweens[d] then
			local info = d.props.TweenInfo
			d.spent += dt
			local spent = d.spent - info.DelayTime
			if spent >= 0 then
				local lap = info.Time * (if info.Reverses then 2 else 1)
				local laps = info.RepeatCount + 1
				local over = info.RepeatCount >= 0 and spent >= lap * laps
				local at = if over then lap else spent % math.max(lap, 1e-6)
				local k = if info.Time <= 0 then 1 else at / info.Time
				if info.Reverses and k > 1 then
					k = 2 - k
				end
				local e = ease(math.clamp(k, 0, 1), info.EasingStyle.Name, info.EasingDirection.Name)
				for name, goal in d.goals do
					write(d.props.Instance, name, if over and not info.Reverses then goal else mix(d.from[name], goal, e))
				end
				if over then
					stopTween(d, Enum.PlaybackState.Completed)
				end
			end
		end
	end
end

------------------------------------------------------------------------ звук, анимации

local SoM, SoG, SoS = Instances.class("Sound")
local LENGTH = 2 -- сколько длится любой звук и любая анимация в поддельном движке
local function play(d: any)
	if d.props.SoundId == nil or d.props.SoundId == "" then
		return
	end
	d.world.engine.sounds[d.props.SoundId] = true
	d.props.Playing = true
	d.playedAt = d.world.engine.t
	d.world.playing[d] = true
	emit(d, "Played", d.props.SoundId)
end
local function stopSound(d: any, event: string)
	if d.props.Playing then
		d.props.Playing = false
		d.world.playing[d] = nil
		emit(d, event, d.props.SoundId)
	end
end
SoM.Play = play
SoM.Resume = play
SoM.Stop = function(d: any)
	stopSound(d, "Stopped")
end
SoM.Pause = function(d: any)
	stopSound(d, "Paused")
end
SoG.IsPlaying = function(d: any)
	return d.props.Playing == true
end
SoG.IsPaused = function(d: any)
	return d.props.Playing ~= true
end
SoG.IsLoaded = function(d: any)
	return d.props.SoundId ~= nil and d.props.SoundId ~= ""
end
SoG.TimeLength = function(d: any)
	return if SoG.IsLoaded(d) then LENGTH else 0
end
SoG.PlaybackLoudness = function(d: any)
	return if d.props.Playing then 100 else 0
end
SoS.Playing = function(d: any, v: any)
	if v then
		play(d)
	else
		stopSound(d, "Stopped")
	end
end
SoS.Volume = function(d: any, v: any)
	d.props.Volume = math.clamp(v, 0, 10)
end
function Services.stepSounds(world: any)
	for d in table.clone(world.playing) do
		if d.dead then
			world.playing[d] = nil
		elseif world.engine.t - d.playedAt >= LENGTH / math.max(0.01, prop(d, "PlaybackSpeed")) then
			if prop(d, "Looped") then
				d.playedAt = world.engine.t
				emit(d, "DidLoop", d.props.SoundId, 1)
			else
				stopSound(d, "Ended")
			end
		end
	end
	for track in table.clone(world.tracks) do
		if track.dead or (not track.looped and world.engine.t - track.playedAt >= LENGTH / math.max(0.01, track.speed)) then
			world.tracks[track] = nil
			track.playing = false
			emit(track, "Stopped")
			emit(track, "Ended")
		end
	end
end
local SSM = Instances.class("SoundService")
SSM.PlayLocalSound = function(d: any, sound: any)
	clientOnly(d, "SoundService:PlayLocalSound")
	play(sound._)
end
SSM.SetListener = none

local AM = Instances.class("Animator")
AM.LoadAnimation = function(d: any, animation: any)
	if not animation then
		error("Argument 1 missing or nil", 0)
	elseif not d.live then
		error("Cannot load the AnimationClipProvider Service.", 0)
	end
	local id = prop(animation._, "AnimationId")
	d.world.engine.animations[id] = true
	local track = Instances.make(d.world, "AnimationTrack")
	track.name = animation._.name
	track.props.Animation = animation._
	track.speed = 1
	track.weight = 1
	track.looped = false
	track.playing = false
	track.playedAt = 0
	d.tracks = d.tracks or {}
	table.insert(d.tracks, track)
	if #d.tracks > 256 then
		error("Animator has reached the limit of 256 AnimationTracks", 0)
	end
	return track.proxy
end
AM.GetPlayingAnimationTracks = function(d: any)
	local out = {}
	for _, t in d.tracks or {} do
		if t.playing then
			table.insert(out, t.proxy)
		end
	end
	return out
end
AM.StepAnimations = none
local HM = Instances.class("Humanoid")
HM.LoadAnimation = function(d: any, animation: any)
	return AM.LoadAnimation(Instances.findClass(d, "Animator"), animation)
end
HM.GetPlayingAnimationTracks = function(d: any)
	return AM.GetPlayingAnimationTracks(Instances.findClass(d, "Animator"))
end
local TrM, TrG, TrS = Instances.class("AnimationTrack")
TrM.Play = function(d: any, _fade: any, weight: any, speed: any)
	d.playing = true
	d.weight = weight or 1
	d.speed = speed or 1
	d.playedAt = d.world.engine.t
	d.world.tracks[d] = true
end
TrM.Stop = function(d: any)
	if d.playing then
		d.playing = false
		d.world.tracks[d] = nil
		emit(d, "Stopped")
		emit(d, "Ended")
	end
end
TrM.AdjustSpeed = function(d: any, speed: any)
	d.speed = speed or 1
end
TrM.AdjustWeight = function(d: any, weight: any)
	d.weight = weight or 1
end
TrM.GetMarkerReachedSignal = function(d: any, name: any)
	return Instances.signalOf(d, "marker:" .. name)
end
TrM.GetTimeOfKeyframe = function()
	error("Could not find a keyframe by that name!", 0)
end
TrG.IsPlaying = function(d: any)
	return d.playing
end
TrG.Length = function()
	return LENGTH
end
TrG.Speed = function(d: any)
	return d.speed
end
TrG.Animation = function(d: any)
	return d.props.Animation
end
TrG.WeightCurrent = function(d: any)
	return if d.playing then d.weight else 0
end
TrG.WeightTarget = TrG.WeightCurrent
TrG.TimePosition = function(d: any)
	return if d.playing then ((d.world.engine.t - d.playedAt) * d.speed) % LENGTH else 0
end
TrS.TimePosition = function(d: any, v: any)
	d.playedAt = d.world.engine.t - v / math.max(0.01, d.speed)
end
TrG.Looped = function(d: any)
	return d.looped
end
TrS.Looped = function(d: any, v: any)
	d.looped = v
end

local PaM = Instances.class("ParticleEmitter")
PaM.Emit = none
PaM.Clear = none
Instances.class("Trail").Clear = none
Instances.class("Beam").SetTextureOffset = none

----------------------------------------------------------------------------- ввод

local IM, IG = Instances.class("UserInputService")
local function device(d: any): any
	clientOnly(d, "UserInputService")
	return d.world.device
end
IG.TouchEnabled = function(d: any)
	return not d.world.isServer and device(d).touch
end
IG.KeyboardEnabled = function(d: any)
	return not d.world.isServer and device(d).keyboard
end
IG.MouseEnabled = IG.KeyboardEnabled
IG.GamepadEnabled = function(d: any)
	return not d.world.isServer and device(d).gamepad
end
IG.VREnabled = function()
	return false
end
IG.GyroscopeEnabled = IG.TouchEnabled
IG.AccelerometerEnabled = IG.TouchEnabled
IG.OnScreenKeyboardVisible = IG.VREnabled
IG.PreferredInput = function(d: any)
	local x = device(d)
	return if x.gamepad then Enum.PreferredInput.Gamepad elseif x.touch then Enum.PreferredInput.Touch else Enum.PreferredInput.KeyboardAndMouse
end
IM.GetLastInputType = function(d: any)
	local x = device(d)
	return if x.gamepad then Enum.UserInputType.Gamepad1 elseif x.touch then Enum.UserInputType.Touch else Enum.UserInputType.Keyboard
end
IM.IsKeyDown = function(d: any, key: any)
	return device(d).down[key] == true
end
IM.IsGamepadButtonDown = function(d: any, _pad: any, key: any)
	return device(d).down[key] == true
end
IM.IsMouseButtonPressed = function(d: any, kind: any)
	return device(d).down[kind] == true
end
IM.GetKeysPressed = function(d: any)
	local out = {}
	for key in device(d).down do
		local input = Instances.make(d.world, "InputObject")
		input.props.KeyCode = key
		table.insert(out, input.proxy)
	end
	return out
end
IM.GetConnectedGamepads = function(d: any)
	return if device(d).gamepad then { Enum.UserInputType.Gamepad1 } else {}
end
IM.GetGamepadConnected = function(d: any)
	return device(d).gamepad
end
IM.GetMouseLocation = function(d: any)
	return device(d).mouse
end
IM.GetMouseDelta = function()
	return v2(0, 0)
end
IM.GetFocusedTextBox = function(d: any)
	local box = d.world.focused
	return if box and box.live ~= false then box.proxy else nil
end
IM.GetStringForKeyCode = function(_: any, key: any)
	return if #key.Name == 1 then key.Name else ""
end
IM.GetImageForKeyCode = function(_: any, key: any)
	return `rbxasset://textures/ui/Controls/{key.Name}.png`
end

local CM = Instances.class("ContextActionService")
local function bind(d: any, name: any, fn: any, button: any, priority: number, keys: { any })
	clientOnly(d, "ContextActionService:BindAction")
	for _, key in keys do
		if typeof(key) ~= "EnumItem" then
			error(`ContextActionService:BindAction: {typeof(key)} is not a KeyCode, UserInputType or PlayerActions`, 0)
		end
	end
	local world = d.world
	world.actionOrder += 1
	world.actions[name] = { name = name, fn = fn, button = button, priority = priority, keys = keys, order = world.actionOrder }
end
CM.BindAction = function(d: any, name: any, fn: any, button: any, ...: any)
	bind(d, name, fn, button, 2000, { ... })
end
CM.BindActionAtPriority = function(d: any, name: any, fn: any, button: any, priority: any, ...: any)
	bind(d, name, fn, button, priority, { ... })
end
CM.UnbindAction = function(d: any, name: any)
	d.world.actions[name] = nil
end
CM.UnbindAllActions = function(d: any)
	table.clear(d.world.actions)
end
CM.GetBoundActionInfo = function(d: any, name: any)
	local a = d.world.actions[name]
	return if a then { inputTypes = table.clone(a.keys), createTouchButton = a.button, priorityLevel = a.priority } else {}
end
CM.SetTitle = none
CM.SetImage = none
CM.SetPosition = none
CM.SetDescription = none
CM.GetButton = none

local GuM, GuG, GuS = Instances.class("GuiService")
GuM.GetGuiInset = function()
	return v2(0, Gui.INSET), v2(0, 0)
end
GuM.IsTenFootInterface = function()
	return false
end
GuG.TopbarInset = function(d: any)
	local view = d.world.viewport or v2(0, 0)
	return Data.Rect.new(104, 0, view.X - 12, Gui.INSET)
end
GuG.MenuIsOpen = function()
	return false
end
GuG.ReducedMotionEnabled = function(d: any)
	return d.world.engine.options.reducedMotion == true
end
GuG.PreferredTransparency = function()
	return 1
end
GuG.PreferredTextSize = function()
	return Enum.PreferredTextSize.Medium
end
GuG.ViewportDisplaySize = function(d: any)
	return if d.world.viewport and d.world.viewport.Y < 500 then Enum.DisplaySize.Small else Enum.DisplaySize.Medium
end
GuS.TouchControlsEnabled = function(d: any, v: any)
	d.props.TouchControlsEnabled = v
end
GuM.Select = none
local HaM = Instances.class("HapticService")
HaM.IsVibrationSupported = function()
	return false
end
HaM.IsMotorSupported = HaM.IsVibrationSupported
HaM.SetMotor = none

local StM = Instances.class("StarterGui")
local CORE = { ResetButtonCallback = true, TopbarEnabled = true, ChatActive = true, ChatMakeSystemMessage = true, SendNotification = true, PointsNotificationsActive = true, BadgesNotificationsActive = true, AvatarContextMenuEnabled = true, DevConsoleVisible = true, PromptSendFriendRequest = true }
StM.SetCore = function(d: any, name: any, value: any)
	clientOnly(d, "StarterGui:SetCore")
	if not CORE[name] then
		error(`SetCore: {name} has not been registered by the CoreScripts`, 0)
	end
	-- первые мгновения скрипты Roblox ещё не готовы, вызов падает; игра должна повторять
	if d.world.engine.t - d.world.bornAt < 0.5 then
		error(`SetCore: {name} has not been registered by the CoreScripts`, 0)
	end
	d.world.core[name] = value
end
StM.GetCore = function(d: any, name: any)
	return d.world.core[name]
end
StM.SetCoreGuiEnabled = function(d: any, kind: any, on: any)
	clientOnly(d, "StarterGui:SetCoreGuiEnabled")
	d.world.core[kind.Name] = on
end
StM.GetCoreGuiEnabled = function(d: any, kind: any)
	return d.world.core[kind.Name] ~= false
end

-------------------------------------------------------------------- данные и мелочи

local function plainForStore(value: any, path: string)
	local kind = typeof(value)
	if kind == "table" then
		local n, count = #value, 0
		for k, v in value do
			count += 1
			if type(k) ~= "string" and type(k) ~= "number" then
				error(`Cannot store Dictionary in data store: key {tostring(k)} at {path}`, 0)
			end
			plainForStore(v, path .. "." .. tostring(k))
		end
		if n > 0 and n ~= count then
			error(`Cannot store a table with mixed keys at {path}`, 0)
		end
	elseif kind ~= "number" and kind ~= "string" and kind ~= "boolean" and kind ~= "nil" then
		error(`Cannot store {kind} in data store at {path}. Data stores can only accept valid UTF-8 characters.`, 0)
	elseif kind == "number" and (value ~= value or math.abs(value) == math.huge) then
		error(`Cannot store NaN or infinity in data store at {path}`, 0)
	end
end
local function deep(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deep(v)
	end
	return out
end
local DM = Instances.class("DataStoreService")
DM.GetDataStore = function(d: any, name: any, scope: any)
	serverOnly(d, "DataStoreService:GetDataStore")
	if not d.world.engine.options.published then
		error("You must publish this place to the web to access DataStore.", 0)
	end
	local stores = d.world.engine.stores
	local key = name .. "/" .. (scope or "global")
	stores[key] = stores[key] or {}
	local store = Instances.make(d.world, "DataStore")
	store.data = stores[key]
	return store.proxy
end
DM.GetRequestBudgetForRequestType = function()
	return 60
end
local StoreM = Instances.class("GlobalDataStore")
local function request(d: any)
	wait(d.world, 0.2)
	if d.world.engine.options.storeFails then
		error("502: API Services rejected request with error. HTTP 500 (Internal Server Error)", 0)
	end
end
StoreM.GetAsync = function(d: any, key: any)
	request(d)
	return deep(d.data[key])
end
StoreM.SetAsync = function(d: any, key: any, value: any)
	plainForStore(value, key)
	request(d)
	d.data[key] = deep(value)
end
StoreM.UpdateAsync = function(d: any, key: any, fn: any)
	request(d)
	local result: any = nil
	local thread = coroutine.create(function()
		result = fn(deep(d.data[key]))
	end)
	local ok, err = coroutine.resume(thread)
	if not ok then
		error(tostring(err), 0)
	elseif coroutine.status(thread) ~= "dead" then
		error("Callbacks cannot yield", 0)
	end
	if result ~= nil then
		plainForStore(result, key)
		d.data[key] = deep(result)
	end
	return deep(d.data[key])
end
StoreM.RemoveAsync = function(d: any, key: any)
	request(d)
	local old = d.data[key]
	d.data[key] = nil
	return old
end
StoreM.IncrementAsync = function(d: any, key: any, by: any)
	request(d)
	d.data[key] = (d.data[key] or 0) + (by or 1)
	return d.data[key]
end

local HtM = Instances.class("HttpService")
local guid = 0
HtM.GenerateGUID = function(_: any, braces: any)
	guid += 1
	local s = string.format("%08X-0000-4000-8000-%012X", guid, guid)
	return if braces == false then s else `\{{s}}`
end
HtM.JSONEncode = function(_: any, value: any)
	return serde.encode("json", value)
end
HtM.JSONDecode = function(_: any, text: any)
	return serde.decode("json", text)
end

local DeM = Instances.class("Debris")
DeM.AddItem = function(d: any, item: any, life: any)
	Scheduler.sleep(d.world, coroutine.create(function()
		Instances.destroy(item._)
	end), life or 10, false)
end

local CoM = Instances.class("CollectionService")
CoM.GetTagged = function(d: any, tag: any)
	local out = {}
	Instances.eachBelow(d.world.root, function(x: any)
		if x.tags and x.tags[tag] then
			table.insert(out, x.proxy)
		end
	end)
	return out
end
CoM.AddTag = function(_: any, inst: any, tag: any)
	Instances.setTag(inst._, tag, true)
end
CoM.RemoveTag = function(_: any, inst: any, tag: any)
	Instances.setTag(inst._, tag, false)
end
CoM.HasTag = function(_: any, inst: any, tag: any)
	return inst._.tags ~= nil and inst._.tags[tag] == true
end
for method, sign in { GetInstanceAddedSignal = "+", GetInstanceRemovedSignal = "-" } :: any do
	CoM[method] = function(d: any, tag: any)
		local all = d.world.tagSignals
		all[sign .. tag] = all[sign .. tag] or Scheduler.signal(d.world, `CollectionService.{method}("{tag}")`)
		return all[sign .. tag]
	end
end

local CpM = Instances.class("ContentProvider")
-- Как в движке: ответ на каждую ссылку отдельно, сам вызов не падает. С soundsFail чужие звуки не приходят.
CpM.PreloadAsync = function(d: any, list: any, fn: any)
	wait(d.world, 0.3)
	for _, x in list do
		local id = if type(x) == "string" then x else prop(x._, "SoundId") or ""
		if fn and id ~= "" then
			local failed = d.world.engine.options.soundsFail and id:find("rbxassetid://", 1, true) == 1
			Scheduler.spawn(d.world, fn, id, if failed then Enum.AssetFetchStatus.Failure else Enum.AssetFetchStatus.Success)
		end
	end
end
local _, CpG = Instances.class("ContentProvider")
CpG.RequestQueueSize = function()
	return 0
end

local TeM = Instances.class("TextService")
TeM.GetTextSize = function(_: any, text: any, size: any, _font: any, frame: any)
	local w, h = Gui.textSize(text, size, frame.X)
	return v2(w, h)
end
TeM.GetFamilyInfoAsync = function(d: any, id: any)
	wait(d.world, 0.05)
	local faces = {}
	for _, weight in Enum.FontWeight:GetEnumItems() do
		table.insert(faces, { Name = weight.Name, Weight = weight, Style = Enum.FontStyle.Normal })
	end
	return { Name = tostring(id), Faces = faces }
end
-- Фильтр: слово «badword» заменяется решётками, остальное проходит. options.filterFails — служба не отвечает.
TeM.FilterStringAsync = function(d: any, text: any, _from: any, _context: any)
	serverOnly(d, "TextService:FilterStringAsync")
	wait(d.world, 0.15)
	if d.world.engine.options.filterFails then
		error("Filter service is unavailable", 0)
	end
	local r = Instances.make(d.world, "TextFilterResult")
	r.text = text:gsub("badword", "#######")
	return r.proxy
end
local FiM = Instances.class("TextFilterResult")
for _, name in { "GetNonChatStringForBroadcastAsync", "GetNonChatStringForUserAsync", "GetChatForUserAsync" } do
	FiM[name] = function(d: any)
		wait(d.world, 0.05)
		return d.text
	end
end
-- options.generator(prompt) → ответ; без неё служба падает, как при исчерпанном лимите.
Instances.class("TextGenerator").GenerateTextAsync = function(d: any, request: any)
	serverOnly(d, "TextGenerator:GenerateTextAsync")
	wait(d.world, 0.6)
	local fn = d.world.engine.options.generator
	if not fn then
		error("HTTP 429 (Too Many Requests)", 0)
	end
	return { GeneratedText = fn(request.UserPrompt), ContextToken = "", Model = "mock" }
end

-- Покупки: options.owns = { [id] = true }; окна покупки складываются в engine.prompts.
local MaM = Instances.class("MarketplaceService")
MaM.UserOwnsGamePassAsync = function(d: any, _user: any, id: any)
	wait(d.world, 0.1)
	return (d.world.engine.options.owns or {})[id] == true
end
MaM.GetUserSubscriptionStatusAsync = function(d: any, _player: any, id: any)
	serverOnly(d, "MarketplaceService:GetUserSubscriptionStatusAsync")
	wait(d.world, 0.1)
	return { IsSubscribed = (d.world.engine.options.owns or {})[id] == true, IsRenewing = true }
end
for _, name in { "PromptGamePassPurchase", "PromptSubscriptionPurchase", "PromptProductPurchase" } do
	MaM[name] = function(d: any, player: any, id: any)
		local e = d.world.engine
		e.prompts = e.prompts or {}
		table.insert(e.prompts, { kind = name, player = player._, id = id })
	end
end

-- Поле ввода: фокус один на экран.
local BoM = Instances.class("TextBox")
BoM.CaptureFocus = function(d: any)
	clientOnly(d, "TextBox:CaptureFocus")
	d.world.focused = d
	emit(d, "Focused")
end
BoM.ReleaseFocus = function(d: any, submitted: any)
	if d.world.focused == d then
		d.world.focused = nil
		emit(d, "FocusLost", submitted == true)
	end
end
BoM.IsFocused = function(d: any)
	return d.world.focused == d
end

local LoM, LoG = Instances.class("LocalizationService")
LoG.RobloxLocaleId = function(d: any)
	return if d.world.isServer then "en-us" else d.world.client.locale
end
LoG.SystemLocaleId = LoG.RobloxLocaleId
LoM.GetCountryRegionForPlayerAsync = function(d: any)
	wait(d.world, 0.1)
	return "US"
end
local LiM, _, LiS = Instances.class("Lighting")
LiS.ClockTime = function(d: any, v: any)
	d.props.ClockTime = v % 24
	write(d, "TimeOfDay", string.format("%02d:%02d:%02d", v % 24 // 1, v * 60 % 60 // 1, v * 3600 % 60 // 1))
end
local _, LiG = Instances.class("Lighting")
LiG.ClockTime = function(d: any)
	local h, m, s = prop(d, "TimeOfDay"):match("^(%d+):(%d+):?(%d*)")
	local function number(text: any): number
		return tonumber(text) or 0
	end
	return number(h) + number(m) / 60 + number(s) / 3600
end
LiM.SetMinutesAfterMidnight = function(d: any, v: any)
	LiS.ClockTime(d, v / 60)
end
local PoM = Instances.class("PolicyService")
PoM.GetPolicyInfoForPlayerAsync = function(d: any)
	wait(d.world, 0.1)
	return { ArePaidRandomItemsRestricted = false, AllowedExternalLinkReferences = {} }
end
local AnM = Instances.class("AnalyticsService")
for _, name in { "LogCustomEvent", "LogOnboardingFunnelStepEvent", "LogFunnelStepEvent", "LogEconomyEvent", "LogProgressionEvent" } do
	AnM[name] = none
end

return Services
