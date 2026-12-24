--!strict
-- Что клиент знает о себе и о столе, и слова на языке игрока.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

local Net = require("@game/ReplicatedStorage/Shared/Net")
local Say = require("@game/ReplicatedStorage/Shared/Say")

local State = {}
State.me = nil :: any
State.bases = {} :: { [string]: any }
State.stage = nil :: any
State.mode = "wait" -- wait, pick, lab, walk, gen, fight, work, res, album, shop, duel
State.daily = false -- в мастерской открыто задание дня
State.draft = ""
State.mute = false
State.user = Players.LocalPlayer.UserId
State.lang = if Say.russian(LocalizationService.RobloxLocaleId) then "ru" else "en"

function State.tr(text: string, args: any?): string
	return Say.to(State.lang, text, args)
end
function State.go(action: string, ...: any)
	Net.get("Do"):FireServer(action, ...)
end
function State.now(): number
	return workspace:GetServerTimeNow()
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

return State
