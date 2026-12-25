--!strict
-- Какой раунд выпал: обычный или один из data/Paces. Выбирает сервер и кладёт в match.pace.
local Paces = require("../data/Paces")
local Rng = require("./Rng")

local Pace = {}
Pace.FROM = 5 -- столько боёв у новичка все раунды обычные

-- nil — обычный раунд. was — прошлый вид: два одинаковых подряд не бывает
function Pace.pick(seed: number, was: string?): string?
	local x = Rng.new((seed * 31 + 17) % 4294967296)() * 100
	for _, p in Paces.list do
		x -= p.w
		if x < 0 then
			return if p.key ~= was then p.key else nil
		end
	end
	return nil
end
return Pace
