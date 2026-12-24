--!strict
-- Лестница соперников-ботов: после последнего идёт новый круг, сильнее прежнего.
local Numbers = require("./data/Numbers") :: any

export type Rival = { nick: string, ai: string, prompt: string, level: number, patch: string, edge: number, tune: number }
local Rivals = {}

-- Поправка силы на первом круге: сложность растёт ровно, без порога на третьем сопернике (tools/balance.luau).
local EASE = { -0.3, -0.16, -0.24, -0.16, -0.04, 0, -0.16, 0, -0.1 }

function Rivals.at(rung: number): Rival
	local n = #Numbers.rivals
	local r, lap = Numbers.rivals[rung % n + 1], rung // n
	return {
		nick = r.nick, ai = r.ai, prompt = r.prompt, patch = r.patch, level = math.min(4, r.lvl + lap * 2),
		-- первые двое слабее, чтобы первый промпт победил
		edge = if rung < 2 then rung - 3 else 0,
		tune = if lap == 0 then EASE[rung + 1] or 0 else math.min(0.25, (lap - 1) * 0.05),
	}
end

function Rivals.daily(foe: string, size: number): Rival
	return { nick = "Задание дня", ai = "gpd", prompt = foe, level = size // 2, patch = "щит", edge = -3, tune = 0 }
end

return Rivals
