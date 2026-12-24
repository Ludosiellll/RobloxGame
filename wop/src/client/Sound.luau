--!strict
-- Звук: удары и экран — Fight/Sounds (библиотека, которую Roblox раздаёт всем), музыка — своя, models/music.py.
local SoundService = game:GetService("SoundService")

local Sounds = require("./Fight/Sounds")
local State = require("./State")

local Sound = {}

---------------------------------------------------------------------------- звуки
type Voice = { s: Sound, free: number }
local pool: { [string]: { Voice } } = {}
local turn: { [string]: number } = {}
local last: { [string]: number } = {}
local group: SoundGroup, low: EqualizerSoundEffect
local SPARE = { hit_plastic = "hit_skin", hit_food = "hit_wet", hit_fur = "hit_skin", hit_leaf = "hit_cloth", hit_slime = "hit_wet", hit_gold = "hit_metal", hit_lava = "hit_stone", hit_none = "normal" }

local function voice(id: number, volume: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = `rbxassetid://{id}`
	s.Volume = volume
	s.Parent = SoundService
	return s
end

-- loud 0…1: далёкие бои тише. Повтор того же имени раньше 35 мс пропускаем: вместе они только громче.
function Sound.play(name: string, pitch: number?, loud: number?)
	local takes = Sounds[name] or Sounds[SPARE[name] or ""]
	local k, now = loud or 1, os.clock()
	if not takes or State.mute or k < 0.05 or now - (last[name] or 0) < 0.035 then
		return
	end
	last[name] = now
	local i = (turn[name] or math.random(0, #takes - 1)) % #takes + 1
	turn[name] = i
	local take = takes[i]
	local key = `{take.id}`
	local list = pool[key] or {}
	pool[key] = list
	local best: Voice? = nil
	for _, v in list do
		if v.free <= now then
			best = v
			break
		end
	end
	if not best then
		if #list < 3 then
			best = { s = voice(take.id, take.volume), free = 0 }
			table.insert(list, best :: Voice)
		else
			best = list[1]
			for _, v in list do
				if v.free < (best :: Voice).free then
					best = v
				end
			end
		end
	end
	local v = best :: Voice
	v.free = now + 1.2
	v.s.PlaybackSpeed = (pitch or 1) * (0.94 + math.random() * 0.12)
	v.s.Volume = take.volume * k
	v.s.TimePosition = take.from
	v.s:Play()
end

--------------------------------------------------------------------------- музыка
local MUSIC = "rbxassetid://77468126452145"
-- четыре темы по 75 с: пять частей по 15 с, каждая со своим голосом или гармонией; потом короткие вставки
local CUTS: { [string]: { number } } = {
	calm = { 0, 75 }, fight = { 75.25, 150.25 }, night = { 150.5, 225.5 }, final = { 225.75, 300.75 },
	win = { 301, 304.2 }, lose = { 304.45, 307.45 }, rise = { 307.7, 310.2 },
}
Sound.CUTS = CUTS
local PART = 15
local plays: { [string]: number } = {} -- сколько раз тема уже начиналась
local LOUD = 0.32
local tracks: { Sound } = {}
local names: { string? } = { nil, nil }
local on = 1
local want: string? = nil
local quiet, till = 1, 0 -- на сколько приглушить и до какого времени
local base = 1

local function track(name: string): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = MUSIC
	s.Volume = 0
	s.SoundGroup = group
	s.PlaybackRegionsEnabled = true
	s.Parent = SoundService
	return s
end
local function cut(s: Sound, name: string)
	local c = CUTS[name]
	s.PlaybackRegion = NumberRange.new(c[1], c[2])
	s.LoopRegion = NumberRange.new(c[1], c[2])
end

-- Какая тема на самом деле: ночью во Дворе спокойная сменяется ночной, «жарко» — финальная.
function Sound.theme(name: string): string
	if name == "calm" and State.yard and State.yard.phase == "night" then
		return "night"
	end
	return if name == "hot" then "final" else name
end
-- Что играет: calm, fight, hot или тишина (nil). loud — общая громкость. Зовут каждый кадр те, кому нужна музыка.
function Sound.music(name: string?, loud: number?)
	want, base = if name then Sound.theme(name) else nil, loud or 1
end
-- Короткая вставка поверх: win, lose, rise.
function Sound.sting(name: string, loud: number?)
	local s = tracks[3]
	if s and not State.mute then
		cut(s, name)
		s.Looped = false
		s.Volume = LOUD * 1.3 * (loud or 1)
		s.TimePosition = CUTS[name][1]
		s:Play()
		Sound.duck(0.15, CUTS[name][2] - CUTS[name][1])
	end
end
-- Музыка уступает удару.
function Sound.duck(k: number, seconds: number)
	quiet, till = k, os.clock() + seconds
end
-- Замедление: музыка звучит как из-под воды.
function Sound.deep(under: boolean)
	if low then
		low.Enabled = under
	end
end

function Sound.start()
	group = Instance.new("SoundGroup")
	group.Name = "Music"
	low = Instance.new("EqualizerSoundEffect")
	low.HighGain, low.MidGain, low.LowGain, low.Enabled = -40, -14, 2, false
	low.Parent = group
	group.Parent = SoundService
	for i = 1, 3 do
		tracks[i] = track(`Music{i}`)
	end
	State.sound = Sound.play
end

function Sound.step(dt: number)
	if not tracks[1] then
		return
	end
	local name = if State.mute then nil else want
	if name and names[on] ~= name then
		-- та же доля такта в другом круге: переход не сбивает ритм
		local from, was = tracks[on], names[on]
		local next = 3 - on
		local s = tracks[next]
		cut(s, name)
		s.Looped = true
		s.Volume = 0
		-- и не всегда с начала: через раз сразу с третьей части, чтобы короткие бои слышали не одно вступление
		plays[name] = (plays[name] or 0) + 1
		local part = if plays[name] % 2 == 0 then 2 * PART else 0
		s.TimePosition = CUTS[name][1] + part + (if was and from.IsPlaying then (from.TimePosition - CUTS[was][1]) % PART else 0)
		s:Play()
		names[next], on = name, next
	end
	local k = if os.clock() < till then quiet else 1
	for i = 1, 2 do
		local s = tracks[i]
		local goal = if i == on and name then LOUD * base * k else 0
		s.Volume += (goal - s.Volume) * math.min(1, dt * (if goal < s.Volume then 6 else 3))
		if goal == 0 and s.Volume < 0.004 and s.IsPlaying then
			s:Stop()
			names[i] = nil
		end
	end
end

return Sound
