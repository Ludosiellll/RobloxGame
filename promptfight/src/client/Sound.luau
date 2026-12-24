--!strict
-- Звуки из бесплатной библиотеки Roblox (Pro Sound Effects и APM Music). Номера проверены через магазин, на слух ещё нет.
local SoundService = game:GetService("SoundService")

local State = require("./State")

local Sound = {}
type Slot = { id: number, volume: number, from: number?, pitch: number? }
local SLOTS: { [string]: Slot } = {
	swing = { id = 9113617984, volume = 3 }, -- взмах
	thud = { id = 9116478399, volume = 0.8 }, -- тяжёлый шаг: боец упал на клавиши
	hit = { id = 9120917861, volume = 1.6 }, -- удар по дереву
	crash = { id = 9113647302, volume = 1.2, from = 0.3 }, -- боец рассыпался
	pop = { id = 9117020129, volume = 2 }, -- щелчок: кнопки и баги
	coins = { id = 9113849579, volume = 1.5 },
	bell = { id = 9114058690, volume = 1.6 }, -- настольный звонок
	chime = { id = 9114132512, volume = 0.8 },
	win = { id = 9046171154, volume = 0.4 },
	fail = { id = 1836245036, volume = 0.9 },
	calm = { id = 1839885984, volume = 0.16 }, -- музыка мастерской
	fight = { id = 1845463755, volume = 0.22 }, -- музыка боя
}
local pool: { [string]: { Sound } } = {}
local turn: { [string]: number } = {}

local function new(name: string, loop: boolean): Sound
	local s, slot = Instance.new("Sound"), SLOTS[name]
	s.Name = name
	s.SoundId = `rbxassetid://{slot.id}`
	s.Volume = slot.volume
	s.Looped = loop
	s.Parent = SoundService
	return s
end

-- quiet 0–1: далёкие бои слышно тише
function Sound.play(name: string, pitch: number?, loud: number?)
	local slot, k = SLOTS[name], loud or 1
	if not slot or State.mute or k < 0.05 then
		return
	end
	local list = pool[name] or {}
	pool[name] = list
	local i = (turn[name] or 0) % 4 + 1
	turn[name] = i
	list[i] = list[i] or new(name, false)
	local s = list[i]
	s.PlaybackSpeed = (pitch or 1) * (0.95 + math.random() * 0.1)
	s.Volume = slot.volume * k
	s.TimePosition = slot.from or 0
	s:Play()
end

local music: { [string]: Sound } = {}
function Sound.music(name: string?, dt: number)
	for _, key in { "calm", "fight" } do
		local on = key == name and not State.mute
		local s = music[key]
		if on and not s then
			s = new(key, true)
			s.Volume = 0
			music[key] = s
			s:Play()
		end
		if s then
			local want = if on then SLOTS[key].volume else 0
			s.Volume += (want - s.Volume) * math.min(1, dt * 2.5)
			if not on and s.Volume < 0.005 and s.IsPlaying then
				s:Pause()
			elseif on and not s.IsPlaying then
				s:Resume()
			end
		end
	end
end

return Sound
