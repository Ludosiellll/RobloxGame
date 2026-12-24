--!strict
-- Лестница соперников-ботов: после последнего идёт новый круг, сильнее прежнего.
local Numbers = require("./data/Numbers") :: any

export type Rival = { nick: string, ai: string, prompt: string, level: number, patch: string, edge: number, tune: number }
local Rivals = {}

function Rivals.at(rung: number): Rival
	local n = #Numbers.rivals
	local r, lap = Numbers.rivals[rung % n + 1], rung // n
	return {
		nick = r.nick, ai = r.ai, prompt = r.prompt, patch = r.patch, level = math.min(4, r.lvl + lap * 2),
		-- первые двое слабее, чтобы первый промпт победил
		edge = if rung < 2 then rung - 3 else 0,
		tune = if rung < 2 then -0.22 + rung * 0.1 else math.min(0.25, math.max(0, lap - 1) * 0.05),
	}
end

function Rivals.daily(foe: string, size: number): Rival
	return { nick = "Задание дня", ai = "gpd", prompt = foe, level = size // 2, patch = "щит", edge = -3, tune = 0 }
end

return Rivals
