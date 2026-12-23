--!strict
-- Свет и цвет по частям захода: тёплые лампы в тихой, сине-фиолетовая ночь с печью в громкой, сон в трюме.
-- Здесь же чёрный экран на время переноса своего персонажа. Имена ламп, огня и стёкол — docs/HOUSE_IMPORT.md.

local Lighting = game:GetService("Lighting")

local Import = require("@game/ReplicatedStorage/Shared/Import")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Ease = require("./Ease")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Tone = {
	ambient: Color3,
	outdoor: Color3,
	brightness: number,
	exposure: number,
	clock: number,
	fog: Color3,
	fogStart: number,
	fogEnd: number,
	tint: Color3,
	contrast: number,
	saturation: number,
}
type Lamp = { glass: { BasePart }, light: PointLight, dies: number, on: number }

local Mood = {}

local C = Look.color
local rgb = Color3.fromRGB
local L = Look.lighting

-- Рисунок света лежит в текстурах, поэтому тень держит общий свет Ambient: доска в тени видна на телефоне днём.
-- OutdoorAmbient всюду равен Ambient: крыша тень не бросает, и движок считает дом улицей. Темнее Ambient он не бывает.
local TONES: { [string]: Tone } = {
	quiet = {
		ambient = L.Ambient,
		outdoor = L.OutdoorAmbient,
		brightness = L.Brightness,
		exposure = L.ExposureCompensation,
		clock = L.ClockTime,
		fog = L.FogColor,
		fogStart = L.FogStart,
		fogEnd = L.FogEnd,
		tint = rgb(255, 248, 236),
		contrast = 0.05,
		saturation = 0.08,
	},
	loud = {
		ambient = rgb(140, 144, 192),
		outdoor = rgb(140, 144, 192),
		brightness = 0.9,
		exposure = 0.1,
		clock = 19.6,
		fog = rgb(62, 70, 116),
		fogStart = 70,
		fogEnd = 440,
		tint = rgb(226, 230, 255),
		contrast = 0.12,
		saturation = 0.1,
	},
	finale = {
		ambient = rgb(148, 154, 198),
		outdoor = rgb(148, 154, 198),
		brightness = 1.2,
		exposure = 0.1,
		clock = 19.6,
		fog = rgb(84, 100, 142),
		fogStart = 120,
		fogEnd = 760,
		tint = rgb(230, 235, 255),
		contrast = 0.1,
		saturation = 0.1,
	},
	-- сон о затонувшем корабле: сверху бирюзовый свет, вдали светлая вода, а не чёрный коридор
	hold = {
		ambient = rgb(158, 156, 204),
		outdoor = rgb(158, 156, 204),
		brightness = 1.1,
		exposure = 0.1,
		clock = L.ClockTime,
		fog = rgb(74, 118, 146),
		fogStart = 26,
		fogEnd = 190,
		tint = rgb(232, 240, 255),
		contrast = 0.08,
		saturation = 0.24,
	},
	result = {
		ambient = rgb(184, 168, 162),
		outdoor = rgb(184, 168, 162),
		brightness = 1.4,
		exposure = 0.05,
		clock = 16.6,
		fog = rgb(214, 170, 136),
		fogStart = 200,
		fogEnd = 900,
		tint = rgb(255, 242, 224),
		contrast = 0.05,
		saturation = 0.1,
	},
}
Mood.tones = TONES
local SPEED: { [string]: number } = { quiet = 1.2, loud = 1.6, finale = 1.4, hold = 6, result = 1.6 }

-- Лампы: где висят и откуда спускается верёвка. Ниже 13 ничего нет: морж не задевает головой.
local LAMPS = {
	{ -14, 19.5, 8, 36 },
	{ 14, 19.5, 8, 36 },
	{ 0, 19, -9, 36 },
	{ 44, 15.5, -8, 20 },
	{ -44, 15.5, -8, 20 },
	{ 0, 15.5, -37, 20 },
	{ 39, 13.6, -33, 15 },
	{ -39, 13.6, -33, 15 },
}
local FADE_OUT, FADE_IN = 0.22, 0.35
local FADE_LIMIT = 1.4 -- дольше темноту не держим, даже если персонаж ещё в дороге

local grade: ColorCorrectionEffect
local tone: Tone = table.clone(TONES.quiet)
local settled = false
local lamps: { Lamp } = {}
local fires: { BasePart } = {}
local fireLight: PointLight? = nil
local ports: { BasePart } = {}
local portsLit = -1
local LAMP = 1.3 -- яркость лампы
local cover: Frame
local fade: { since: number, to: Vector3, open: number? }? = nil

local function mix(a: Color3, b: Color3, k: number): Color3
	return a:Lerp(b, k)
end

local function toneOf(ctx: Ctx): string
	local me = ctx.store:me()
	if me and me.state == "hold" then
		return "hold"
	end
	local phase = ctx.store.snapshot.run.phase
	return if phase == "door" then "quiet" else phase
end

local function stepTone(ctx: Ctx, dt: number)
	local name = toneOf(ctx)
	local goal = TONES[name]
	local k = if settled then Ease.follow(dt, SPEED[name]) else 1
	-- из трюма и в трюм свет меняется за чёрным экраном
	if fade and fade.open == nil then
		k = math.max(k, Ease.follow(dt, 12))
	end
	settled = true
	local t: any = tone
	for key, value in goal :: any do
		t[key] = if typeof(value) == "Color3" then mix(t[key], value, k) else t[key] + (value - t[key]) * k
	end
	Lighting.Ambient = tone.ambient
	Lighting.OutdoorAmbient = tone.outdoor
	Lighting.Brightness = tone.brightness
	Lighting.ExposureCompensation = tone.exposure
	if math.abs(Lighting.ClockTime - tone.clock) > 0.01 then
		Lighting.ClockTime = tone.clock
	end
	Lighting.FogColor = tone.fog
	Lighting.FogStart = tone.fogStart
	Lighting.FogEnd = tone.fogEnd
	grade.TintColor = tone.tint
	grade.Contrast = tone.contrast
	grade.Saturation = tone.saturation
end

-- Лампа из дома: стекло красим сами, поэтому рисунок с него снимаем.
local function given(i: number): { BasePart }?
	local found = Import.given(`lamp-{i}`)
	if not found then
		return nil
	end
	local glass = Import.parts(found)
	for _, part in glass do
		Shapes.bare(part, true)
		part.Color = C.ember
	end
	return glass
end

local function hang(i: number, holder: Instance): { BasePart }
	local p = LAMPS[i]
	local x, y, z, top = p[1], p[2], p[3], p[4]
	local group = Shapes.group("Lamp", {
		Shapes.named(Shapes.glow(Shapes.ball(1.5, 0, 0, 0, C.ember)), "glass"),
		Shapes.rod(2, 0.35, 0, 0.95, 0, C.gold),
		Shapes.rod(1.2, 0.5, 0, 1.3, 0, C.leather),
		Shapes.rod(1.7, 0.3, 0, -0.85, 0, C.gold),
		Shapes.box(0.18, 1.9, 0.18, 0.85, 0, 0, C.leather),
		Shapes.box(0.18, 1.9, 0.18, -0.85, 0, 0, C.leather),
		Shapes.rod(0.2, top - y - 1.4, 0, (top - y - 1.4) / 2 + 1.4, 0, C.ropeDark),
	}, holder)
	Shapes.place(group, CFrame.new(x, y, z))
	return { Shapes.find(group, "glass") :: BasePart }
end

local function makeLamps(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "Lamps"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	local own = not Import.any("lamp-")
	for i = 1, #LAMPS do
		local glass = given(i) or (if own then hang(i, holder) else nil)
		if glass then
			local wide = glass[1].Position.Y > 17 -- в зале потолок выше, свет достаёт дальше
			local n = #lamps
			-- гаснут по одной от двери вглубь дома
			table.insert(lamps, { glass = glass, light = Shapes.light(glass[1], rgb(255, 190, 110), LAMP, if wide then 36 else 28), dies = 0.5 + n * 0.32, on = 1 })
		end
	end
end

local function stepLamps(ctx: Ctx, now: number, dt: number)
	local run = ctx.store.snapshot.run
	local dark = run.phase == "loud" or run.phase == "finale"
	local since = if run.phase == "loud" then now - run.start else 1000
	for i, lamp in lamps do
		local want = 1
		if dark then
			local left = lamp.dies - since
			-- перед тем как погаснуть, мигает
			want = if left < 0 then 0 elseif left < 0.35 then (if math.sin(now * 60 + i) > 0 then 1 else 0.2) else 1
		end
		local value = if dark then want else math.min(1, lamp.on + dt)
		if value ~= lamp.on or value == 1 then
			local changed = value ~= lamp.on
			lamp.on = value
			local flicker = 1 + 0.06 * math.sin(now * 7 + i * 2)
			lamp.light.Brightness = LAMP * value * flicker
			if changed then
				for _, part in lamp.glass do
					part.Color = mix(C.shade, C.ember, value)
				end
			end
		end
	end
end

local function light(list: { BasePart }, start: string)
	Import.each(start, function(_, found)
		for _, part in Import.parts(found) do
			Shapes.bare(part, true)
			table.insert(list, part)
		end
	end)
end

-- Огонь в печах, стёкла иллюминаторов и светящиеся мелочи принадлежат дому: находим их один раз.
local function findHouse()
	light(fires, "stove-fire")
	local stove = fires[1]
	light(fires, "galley-stove-fire")
	light(ports, "porthole-")
	light({}, "neon-")
	if stove then
		fireLight = Shapes.light(stove, C.ember, 1, 26)
	end
end

local function stepHouse(ctx: Ctx, now: number)
	local phase = ctx.store.snapshot.run.phase
	local dark = phase == "loud" or phase == "finale"
	local lick = 0.5 + 0.3 * math.sin(now * 9) + 0.2 * math.sin(now * 23)
	for _, f in fires do
		f.Color = mix(C.ember, rgb(255, 214, 110), lick)
	end
	if fireLight then
		fireLight.Brightness = (if dark then 2.6 else 0.9) * (0.8 + 0.3 * lick)
	end
	-- ночью и в трюме стёкла светятся, днём за ними просто вода
	local night = if toneOf(ctx) == "hold" then 1 else math.clamp((tone.clock - L.ClockTime) / 6, 0, 1)
	local lit = math.round(night * 10)
	if lit ~= portsLit then
		portsLit = lit
		for _, p in ports do
			p.Color = mix(C.teal, C.glow, 0.25 + 0.075 * lit)
		end
	end
end

local function makeCover(ctx: Ctx)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Fade"
	gui.DisplayOrder = 50
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	cover = Instance.new("Frame")
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = C.ink
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Visible = false
	cover.Parent = gui
	gui.Parent = ctx.player:WaitForChild("PlayerGui")
end

local function stepFade(ctx: Ctx, now: number)
	local f = fade
	if not f then
		return
	end
	local t = now - f.since
	if f.open == nil then
		local root = ctx.store:root(ctx.store.id)
		local there = root ~= nil and (root.Position - f.to).Magnitude < 14
		if t > FADE_LIMIT or (t > FADE_OUT + 0.1 and there) then
			f.open = now
		end
	end
	local open = f.open
	local dark = if open then 1 - (now - open) / FADE_IN else t / FADE_OUT
	cover.Visible = dark > 0
	cover.BackgroundTransparency = 1 - math.clamp(dark, 0, 1)
	if open and dark <= 0 then
		fade = nil
	end
end

function Mood.start(ctx: Ctx)
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Mood"
	grade.Parent = Lighting
	makeLamps(ctx)
	findHouse()
	makeCover(ctx)
	ctx.store:onEvent("move", function(e)
		if tostring(e.id) == ctx.store.id then
			fade = { since = ctx.store.now(), to = Vector3.new(e.x, e.y + 3, e.z), open = nil }
		end
	end)
end

function Mood.step(ctx: Ctx, dt: number)
	local now = ctx.store.now()
	stepTone(ctx, dt)
	stepLamps(ctx, now, dt)
	stepHouse(ctx, now)
	stepFade(ctx, now)
end

return Mood
