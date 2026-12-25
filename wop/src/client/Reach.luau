--!strict
-- Просьбы самого Roblox: согласие на уведомления и доступность рекламы. Сервер молчит (нет номеров) — ничего не спрашиваем.
local Home = require("./Home")
local State = require("./State")

local Reach = {}
local calm = 0 -- сколько секунд игрок спокойно стоит на базе
local asked = false
local checked: number? = nil -- для какого предложения уже спросили про рекламу

-- Согласие просим, когда есть чего ждать: ИИ осталась учить слово на ночь или бойца забрали. Одна просьба за вход; остальное решает Roblox.
local function consent()
	asked = true
	pcall(function()
		local Notes = game:GetService("ExperienceNotificationService") :: any
		if Notes:CanPromptOptInAsync() then
			Notes:PromptOptIn()
		end
	end)
end
-- Кнопка есть, только если ролик можно показать прямо сейчас: возраст, страна и запас — дело Roblox.
local function ready(): boolean
	local ok, yes = pcall(function(): boolean
		return (game:GetService("AdService") :: any):GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo).AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
	end)
	return ok and yes == true
end
local function look(n: number)
	checked = n
	local yes = ready()
	if checked == n then
		Home.ad = if yes then n else nil
		Home.draw(true)
	end
end
Home.watch = function()
	task.spawn(function()
		if ready() then
			State.go("ad")
		else
			State.told("say", State.tr("Рекламы сейчас нет. Загляни позже"))
		end
		Home.ad = nil
		Home.draw(true)
	end)
end

function Reach.step(dt: number)
	local me = State.me
	local n = if me and me.ad then me.ad.tokens else nil
	if not n and checked then
		checked, Home.ad = nil, nil
		Home.draw(true)
	end
	calm = if me and State.screen == "base" and not me.busy then calm + dt else 0
	if calm < 1.5 then
		return
	end
	if n and checked ~= n then
		task.spawn(look, n)
	elseif me.push and not asked and ((me.night and me.night.till > State.now()) or me.grudge) then
		task.spawn(consent)
	end
end

return Reach
