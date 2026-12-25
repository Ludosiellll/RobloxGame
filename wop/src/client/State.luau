--!strict
-- Что клиент знает об игре, и слова на языке игрока. Описание — docs/CLIENT.md.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Config = require("@game/ReplicatedStorage/Shared/Config")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Say = require("@game/ReplicatedStorage/Shared/Say")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local State = {}
State.me = nil :: any -- Types.Me, пусто до первого ответа сервера
State.version = 0 -- растёт с каждым Me, неделей и сменой фазы Двора
State.plots = {} :: { [number]: Types.Plot }
State.mine = nil :: number?
State.yard = nil :: Types.Yard?
State.week = nil :: any -- { week, till, war = { [ai] = очки }, top = { { user, nick, points } }, last }
State.endless = nil :: any -- доска бесконечной лестницы: { season, till, top = { { user, nick, points } } }
State.night = nil :: any -- прилавок торговца: письмо offer/night
State.stages = {} :: { [number]: Types.Stage }
State.screen = "wait" -- wait, pick, base, page, write, fight
State.mute = false
State.shake = true -- трясти ли камеру в бою
State.user = Players.LocalPlayer.UserId
State.touch = UserInputService.TouchEnabled
State.lang = if Say.russian(LocalizationService.RobloxLocaleId) then "ru" else "en"
State.sound = nil :: ((string, number?, number?) -> ())?

function State.tr(text: string, args: any?): string
	return Say.to(State.lang, text, args)
end
function State.go(action: string, ...: any)
	Net.get("Do"):FireServer(action, ...)
end
function State.now(): number
	return workspace:GetServerTimeNow()
end
function State.play(name: string, pitch: number?, volume: number?)
	if State.sound and not State.mute then
		State.sound(name, pitch, volume)
	end
end

-- Имя ИИ на языке игрока. Меняет их все сразу Config.spareNames.
function State.named(ai: string?): string
	local a = if ai then Factions[ai] else nil
	return if not a then "" elseif Config.spareNames then a.spare[State.lang] else a.name
end

-- Пока ИИ не выбрана, цвет — тёплая лампа контейнера.
function State.color(ai: string?): Color3
	local a = ai or (State.me and State.me.ai)
	return Color3.fromHex(if a and Factions[a] then Factions[a].color else "#f2c14e")
end
function State.deep(ai: string?): Color3
	local a = ai or (State.me and State.me.ai)
	return Color3.fromHex(if a and Factions[a] then Factions[a].dark else "#3a2c10")
end

function State.own(): (Types.Stage?, number?)
	for _, s in State.stages do
		for i, x in s.sides do
			if x.user == State.user and not x.ghost then
				return s, i
			end
		end
	end
	return nil, nil
end

local listeners: { () -> () } = {}
function State.onChange(fn: () -> ())
	table.insert(listeners, fn)
end
function State.changed()
	for _, fn in listeners do
		fn()
	end
end

local tells: { [string]: { (...any) -> () } } = {}
function State.tell(kind: string, fn: (...any) -> ())
	tells[kind] = tells[kind] or {}
	table.insert(tells[kind], fn)
end
function State.told(kind: string, ...: any)
	for _, fn in tells[kind] or {} do
		fn(...)
	end
end

return State
