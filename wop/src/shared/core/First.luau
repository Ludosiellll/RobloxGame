--!strict
-- Первые четыре боя новичка: сила сторон, зерно первого боя и поблажка после поражения. Дальше лестница идёт сама (core/Climb).
local Fight = require("./Fight")
local Types = require("../Types")

local First = {}
First.POWER = { 1.1, 0.83 } -- бой 1: сила игрока и врага. Кто жмёт хоть что-то, побеждает; кто не жмёт — примерно в трёх боях из четырёх
First.LAST = 4 -- столько боёв действует поблажка
First.EASY = { 0.95, 0.7 } -- бои 2 и 3: во сколько раз слабее враг
First.FELL = 0.62 -- прошлый бой проигран: ещё слабее

-- Сила и ум соперника. fights — сколько боёв сыграно, fell — последний из них проигран
function First.foe(power: number, skill: number, fights: number, fell: boolean): (number, number)
	if fights >= First.LAST then
		return power, skill
	end
	local k = if fell then First.FELL else First.EASY[math.max(1, fights)] or 1
	return power * k, if fell then 0 else skill
end

-- Первый бой: зерно, при котором после второй стычки игроку выпадает «Великан», а врагу ничего.
function First.giant(m: Types.Match): number
	local x: any = table.clone(m)
	for _ = 1, 3000 do
		x.seed = math.random(1, 2 ^ 30)
		local F = Fight.new(x)
		for _ = 1, 3 do
			local b = Fight.beat(F)
			if b.kind == "over" then -- боец валит врага до сбоя: сделать его слабее, иначе новичок сбоя не увидит
				m.a.power = math.max(0.4, (m.a.power or 1) - 0.05)
				break
			elseif b.kind == "glitch" then
				local g = b.glitch :: any
				if #g == 1 and g[1].key == "giant" and g[1].who == 1 then
					return x.seed
				end
				break
			end
			Fight.go(F, { { order = Fight.answer(F, 1) }, {} })
		end
	end
	return m.seed
end

return First
