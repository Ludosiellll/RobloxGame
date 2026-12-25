--!strict
-- Поправка соперников лестницы: пишет src/shared/data/Foes.luau. У соперников разные тела, нравы и привычки, поэтому соседние ступени отличались на 10–25 побед из ста.
-- Запускать после правки ступеней (Climb), обмана (Numbers.lie), привычек или промптов соперников: lune run tools/foes.luau [матчей] [шагов] [доля поправки] [с какой ступени] [по какую]
-- Каждый шаг меряет ступени с шестой и сдвигает силу и внимание к плавной кривой. Начинает с того, что уже лежит в файле.
local fs = require("@lune/fs") :: any
local args: { string } = (require("@lune/process") :: any).args
local Climb = require("../src/shared/core/Climb") :: any
local Foes = require("../src/shared/data/Foes") :: any
local Sim = require("./Sim") :: any

local n, steps, gain = tonumber(args[1]) or 500, tonumber(args[2]) or 1, tonumber(args[3]) or 0.5
-- сколько матчей берут обычный игрок и тот, кто всегда отвечает на замах: { ступень, обычный, ответ }
local GOAL = { { 6, 92, 98 }, { 7, 90, 96 }, { 8, 82, 87 }, { 14, 64, 76 }, { 20, 50, 48 }, { 24, 48, 44 }, { 36, 44, 37 }, { 48, 41, 32 } }
local POWER, WIT = 170, 35 -- на сколько очков меняют победы единица силы и единица внимания к манере
local MOST = 2

local function goal(rung: number, k: number): number
	for i = 2, #GOAL do
		local a, b = GOAL[i - 1], GOAL[i]
		if rung <= b[1] then
			return a[k] + (b[k] - a[k]) * (rung - a[1]) / (b[1] - a[1])
		end
	end
	return GOAL[#GOAL][k]
end

Sim.reseed(os.time()) -- проверка (tests/Balance.spec) видит другие бои
for step = 1, steps do
	local worst = 0
	for rung = math.max(Climb.EASY + 1, tonumber(args[4]) or 0), tonumber(args[5]) or Climb.LAST do
		local nick = Climb.at(0, rung - 1).foe.nick
		local own = Foes[nick] or { power = 0, wit = 1 }
		Foes[nick] = own
		local usual, answer = Sim.rung(n, rung, 0.6) * 100 - goal(rung, 2), Sim.rung(n, rung, "answer") * 100 - goal(rung, 3)
		worst = math.max(worst, math.abs(usual), math.abs(answer))
		-- сила двигает обоих, внимание — почти только «всегда ответ»
		own.wit = math.clamp(own.wit + gain * (answer - usual) / WIT, 0, MOST)
		local rest = if own.wit == MOST and answer > usual then (usual + answer) / 2 else usual -- замечать лучше некуда: делим ошибку пополам
		own.power = math.clamp(own.power + gain * rest / POWER, -0.3, 0.3)
	end
	print(`шаг {step}: дальше всего от кривой {math.round(worst)}`)
end

local out = { "--!strict", "-- Поправка соперников лестницы с шестой ступени: power — прибавка к силе, wit — во сколько раз лучше замечает простую манеру. Считает tools/foes.luau, руками не править.", "return {" }
for rung = Climb.EASY + 1, Climb.LAST do
	local nick = Climb.at(0, rung - 1).foe.nick
	table.insert(out, string.format('\t["%s"] = { power = %.3f, wit = %.2f },', nick, Foes[nick].power, Foes[nick].wit))
end
table.insert(out, "} :: { [string]: { power: number, wit: number } }\n")
fs.writeFile("src/shared/data/Foes.luau", table.concat(out, "\n"))
