--!strict
-- Небо, свет и жизнь крыши: вечер → ночь → вечер по фазе Двора, глаз ЕДИНОЙ, вентиляторы, лавка торговца, большие экраны.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local State = require("./State")

local Sky = {}
local hex = Color3.fromHex
local clock, night, applied = 0, 0, -1
local crown: any = nil -- чья ИИ выиграла неделю: её цветом тронута дымка

-- вечер, ночь
type Mood = { clock: number, ambient: Color3, outdoor: Color3, bright: number, exposure: number, haze: number, density: number, air: Color3, decay: Color3, glare: number, tint: Color3, contrast: number, bloom: number, rays: number }
local EVE: Mood = { clock = 17.72, ambient = hex("#4c4657"), outdoor = hex("#756f93"), bright = 2.1, exposure = 0.3, haze = 1.7, density = 0.3, air = hex("#c98f86"), decay = hex("#4d4f86"), glare = 0.32, tint = hex("#fff4ea"), contrast = 0.12, bloom = 0.55, rays = 0.07 }
local DARK: Mood = { clock = 19.4, ambient = hex("#343650"), outdoor = hex("#4b5280"), bright = 1.3, exposure = 0.45, haze = 1.1, density = 0.31, air = hex("#4a5687"), decay = hex("#1c2147"), glare = 0, tint = hex("#eef2ff"), contrast = 0.15, bloom = 0.8, rays = 0 }

local air: Atmosphere, bloom: BloomEffect, tint: ColorCorrectionEffect, rays: SunRaysEffect
local function make(class: string, name: string, parent: Instance): any
	local old = parent:FindFirstChild(name)
	if old then
		return old
	end
	local x = Instance.new(class :: any) :: Instance
	x.Name = name
	x.Parent = parent
	return x
end

local function mix(a: number, b: number): number
	return a + (b - a) * night
end
local lamps: { [Light]: number } = {} -- свет и его дневная сила
local function light()
	Lighting.ClockTime = mix(EVE.clock, DARK.clock)
	Lighting.Ambient, Lighting.OutdoorAmbient = EVE.ambient:Lerp(DARK.ambient, night), EVE.outdoor:Lerp(DARK.outdoor, night)
	Lighting.Brightness, Lighting.ExposureCompensation = mix(EVE.bright, DARK.bright), mix(EVE.exposure, DARK.exposure)
	local haze = EVE.air:Lerp(DARK.air, night)
	local f = crown and Factions[crown]
	if f then
		haze = haze:Lerp(hex(f.color), 0.22)
	end
	air.Density, air.Haze, air.Glare = mix(EVE.density, DARK.density), mix(EVE.haze, DARK.haze), mix(EVE.glare, DARK.glare)
	air.Color, air.Decay = haze, EVE.decay:Lerp(DARK.decay, night)
	tint.TintColor, tint.Contrast = EVE.tint:Lerp(DARK.tint, night), mix(EVE.contrast, DARK.contrast)
	bloom.Intensity, rays.Intensity = mix(EVE.bloom, DARK.bloom), mix(EVE.rays, DARK.rays)
	for l, power in lamps do
		l.Brightness = power * (0.85 + 0.4 * night)
	end
end

---------------------------------------------------------------- подвижные вещи
type Spin = { part: BasePart, foot: CFrame, kind: string, rate: number, seed: number }
local spins: { [BasePart]: Spin } = {}
local stalls: { { model: Model, n: number, lamp: PointLight, warm: PointLight, text: TextLabel? } } = {}
local boards: { { title: TextLabel, sub: TextLabel } } = {}
local eye: Spin? = nil
local shown = -1 -- у чьей лавки стоят; -1: пересчитать

local function label(on: BasePart, name: string, y: number, h: number, color: string, dots: number): TextLabel
	local g = on:FindFirstChild("Face") :: SurfaceGui?
	if not g then
		local n = Instance.new("SurfaceGui")
		n.Name, n.Face, n.SizingMode, n.PixelsPerStud = "Face", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, dots
		n.LightInfluence, n.Brightness, n.MaxDistance, n.ResetOnSpawn = 0, 1.7, 220, false
		n.Parent = on
		g = n
	end
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency, l.TextScaled = 1, true
	l.Position, l.Size = UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, h)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	l.TextColor3, l.Text = hex(color), ""
	l.Parent = g
	return l
end

local function near(at: Vector3): number
	local best, dist = 0, 9
	for n, d in Places.dealers do
		local r = (d.Position - at).Magnitude
		if r < dist then
			best, dist = n, r
		end
	end
	return best
end

local function meet(x: Instance)
	if x:IsA("Light") then
		lamps[x] = x.Brightness
		x.Brightness *= 0.85 + 0.4 * night
	elseif x:IsA("MeshPart") then
		local m = x.Parent :: Instance
		if m.Name == "TheOne" and x.Name:find("^eye") then
			spins[x] = { part = x, foot = x:GetPivot(), kind = "eye", rate = 0, seed = 0 }
			eye = eye or spins[x]
		elseif x.Name:find("^spin") then
			spins[x] = { part = x, foot = x:GetPivot(), kind = "y", rate = 2.2 + #m.Name % 3, seed = 0 }
		elseif x.Name:find("^head") and m.Name:find("^npc_") then
			spins[x] = { part = x, foot = x:GetPivot(), kind = "head", rate = 1, seed = x.Position.X }
		end
	end
end
local function forget(x: Instance)
	if x:IsA("Light") then
		lamps[x] = nil
	elseif x:IsA("BasePart") then
		spins[x] = nil
	end
end

local function stall(m: Instance)
	local s = m:WaitForChild("screen_main", 5)
	if not (m:IsA("Model") and s and s:IsA("BasePart")) then
		return
	end
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Enabled, lamp.Shadows = hex("#4dff96"), 17, 2.4, false, false
	lamp.Parent = s
	local hang = Instance.new("Attachment") -- тёплый фонарь над прилавком: видно товар и лица
	hang.Parent = s
	hang.WorldPosition = (m:GetPivot() * CFrame.new(0, 6.6, 4)).Position
	local warm = Instance.new("PointLight")
	warm.Color, warm.Range, warm.Brightness, warm.Enabled, warm.Shadows = hex("#ffc27d"), 18, 3, false, false
	warm.Parent = hang
	table.insert(stalls, { model = m, n = near(m:GetPivot().Position), lamp = lamp, warm = warm, text = label(s, "Text", 0.1, 0.8, "#5dffa6", 90) })
	shown = -1
end
local function board(s: Instance)
	if s:IsA("BasePart") then
		local old = s:FindFirstChild("Gui")
		if old then
			old:Destroy()
		end
		table.insert(boards, { title = label(s, "Title", 0.16, 0.36, "#ffe9c9", 24), sub = label(s, "Sub", 0.56, 0.24, "#ff9d5a", 24) })
	end
end
local function each(tag: string, fn: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	for _, x in CollectionService:GetTagged(tag) do
		task.spawn(fn, x)
	end
end

------------------------------------------------------------- торговец и Бабушка
local guests: { Model } = {}
local function dealer(n: number)
	if n == shown then
		return
	end
	shown = n
	for _, m in guests do
		m:Destroy()
	end
	table.clear(guests)
	local props = ReplicatedStorage:FindFirstChild("Props")
	local at = Places.dealers[n]
	for _, s in stalls do
		local on = s.n == n
		s.lamp.Enabled, s.warm.Enabled = on, on
		if s.text then
			s.text.Text = State.tr(if on then "ТЕНИ? ЗАХОДИ" else "ЗАКРЫТО")
			s.text.TextColor3 = hex(if on then "#5dffa6" else "#39443e")
		end
		local g = s.model:FindFirstChild("glow")
		if g and g:IsA("BasePart") then
			g.Transparency = if on then 0 else 1
		end
	end
	if not (props and at) then
		return
	end
	local places: { [string]: CFrame } = { npc_cash = CFrame.new(5, 0, 0.6) * CFrame.Angles(0, math.rad(-14), 0), npc_granny = CFrame.new(-5.6, 0, 1.2) * CFrame.Angles(0, math.rad(20), 0) }
	for name, foot in places do
		local from = props:FindFirstChild(name)
		if from and from:IsA("Model") then
			local m = from:Clone()
			m:PivotTo(at * foot)
			m.Parent = workspace:FindFirstChild("World") or workspace
			table.insert(guests, m)
			local face = m:FindFirstChild("screen_face")
			if face and face:IsA("BasePart") then
				label(face, "Grin", 0.1, 0.8, "#5dffa6", 90).Text = "$_$"
			end
		end
	end
end

------------------------------------------------------------------------- экраны
local NEXT = { calm = "до турнира {t}", boss = "ещё {t}", tour = "ещё {t}", night = "до босса {t}" }
local TITLE = { calm = "Свободная площадка", boss = "Босс идёт", tour = "Турнир Двора", night = "Ночь. Торговец здесь" }
local second = -1
local function tell()
	local y = State.yard :: any
	local now = math.floor(State.now())
	if not y or now == second then
		return
	end
	second = now
	local left = math.max(0, math.floor(y.till - now))
	local t = string.format("%d:%02d", left // 60, left % 60)
	for _, b in boards do
		b.title.Text = State.tr(TITLE[y.phase] or TITLE.calm)
		b.sub.Text = State.tr(NEXT[y.phase] or NEXT.calm, { t = t })
	end
end

function Sky.start()
	air = make("Atmosphere", "Air", Lighting)
	bloom = make("BloomEffect", "Glow", Lighting)
	tint = make("ColorCorrectionEffect", "Grade", Lighting)
	rays = make("SunRaysEffect", "Rays", Lighting)
	local stars = make("Sky", "Dusk", Lighting)
	stars.StarCount, stars.SunAngularSize, stars.MoonAngularSize = 1800, 14, 9
	air.Offset, bloom.Size, bloom.Threshold, tint.Saturation, rays.Spread = 0.15, 26, 1.15, 0.08, 0.7
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale, Lighting.GlobalShadows, Lighting.ShadowSoftness = 0.7, 0.9, true, 0.35
	Lighting.GeographicLatitude = 28
	local y = State.yard :: any
	night = if y and y.phase == "night" then 1 else 0

	local world = workspace:WaitForChild("World", 20)
	if world then
		world.DescendantAdded:Connect(meet)
		world.DescendantRemoving:Connect(forget)
		for _, x in world:GetDescendants() do
			meet(x)
		end
	end
	each("Stall", stall)
	each("BigScreen", board)
	each("Say", function(x: Instance)
		local ru: any = x:GetAttribute("ru")
		if ru and x:IsA("TextLabel") then
			x.Text = State.tr(ru)
		end
	end)
end

function Sky.step(dt: number)
	if not air then
		return
	end
	clock += dt
	local y = State.yard :: any
	local dark = y ~= nil and y.phase == "night"
	-- четверть минуты на смену света
	local to = if dark then 1 else 0
	if night ~= to then
		night = if to > night then math.min(1, night + dt / 16) else math.max(0, night - dt / 16)
	end
	local last: any = State.week and State.week.last
	local won: any = nil
	if last then
		won = if type(last) == "table" then last.ai else last
	end
	if won ~= crown then
		crown, applied = won, -1
	end
	if math.abs(night - applied) > 0.004 or (night == to and applied ~= night) then
		applied = night
		light()
	end
	dealer(if dark then y.dealer or 0 else 0)
	tell()

	local cam = workspace.CurrentCamera.CFrame.Position
	local parts, frames = {}, {}
	for part, s in spins do
		local turn: CFrame? = nil
		if s.kind == "eye" then -- глаз обводит крышу взглядом и иногда замирает
			local look = math.sin(clock * 0.11) * 0.34 + math.sin(clock * 0.37) * 0.07
			turn = CFrame.Angles(0.1 + math.sin(clock * 0.17) * 0.06, look, 0)
		elseif (part.Position - cam).Magnitude < 120 then
			if s.kind == "y" then
				turn = CFrame.Angles(0, clock * s.rate, 0)
			else
				turn = CFrame.Angles(math.sin(clock * 0.9 + s.seed) * 0.05, math.sin(clock * 0.43 + s.seed) * 0.35, 0)
			end
		end
		if turn then
			table.insert(parts, part)
			table.insert(frames, s.foot * turn * part.PivotOffset:Inverse())
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- зелёный экран торговца моргает: по нему лавку и находят
	for _, s in stalls do
		if s.lamp.Enabled then
			local on = math.noise(clock * 2.6, s.n * 7.3) > -0.22
			s.lamp.Brightness = if on then 2.4 + 0.5 * math.sin(clock * 9) else 0.4
			if s.text then
				s.text.TextTransparency = if on then 0 else 0.7
			end
		end
	end
end

return Sky
