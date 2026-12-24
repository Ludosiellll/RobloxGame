--!strict
-- Аналитика и журнал незнакомых слов. Ни одна ошибка отсюда игру не трогает.
local AnalyticsService = game:GetService("AnalyticsService")

local Store = require("./Store")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

local Log = {}

-- Первые шаги: где люди уходят. Номера не менять — собьётся воронка.
Log.STEPS = { "joined", "picked an AI", "first prompt", "first fight over", "first hardware", "first training", "first lesson", "fought a player", "second floor", "first night" }
function Log.funnel(player: Player, n: number)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, n, Log.STEPS[n])
	end)
end

-- amount больше нуля — пришло, меньше — потрачено
function Log.money(player: Player, amount: number, balance: number, reason: string)
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink, "tokens", math.abs(amount), balance, reason)
	end)
end
function Log.event(player: Player, name: string, value: number?)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

-- Незнакомые слова: копим и раз в две минуты прибавляем к счётчикам; самые частые попадут в словарь.
local unknown: { [string]: number } = {}
local kinds = 0
local FLUSH, MOST = 120, 15
function Log.unknown(words: { string })
	for _, w in words do
		if Text.len(w) >= 3 and Text.len(w) <= 20 and not w:match("^%d+$") then
			if unknown[w] then
				unknown[w] += 1
			elseif kinds < 300 then
				unknown[w] = 1
				kinds += 1
			end
		end
	end
end
local function flush()
	local store = Store.sorted("WoP_unknown")
	local list: { { w: string, n: number } } = {}
	for w, n in unknown do
		table.insert(list, { w = w, n = n })
	end
	table.sort(list, function(a: any, b: any): boolean
		return a.n > b.n or (a.n == b.n and a.w < b.w)
	end)
	unknown, kinds = {}, 0
	if store then
		for i = 1, math.min(MOST, #list) do
			pcall(function()
				store:IncrementAsync(list[i].w, list[i].n)
			end)
		end
	end
end
local next_ = 0
function Log.step(now: number)
	if now >= next_ then
		next_ = now + FLUSH
		flush()
	end
end

return Log
