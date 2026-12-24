--!strict
-- Путь новичка в числах: случайные промпты, прокачка по мере денег. Сколько боёв и побед на каждого соперника.
--   lune run promptfight/tools/balance.luau [сколько игроков]
local process = require("@lune/process") :: any
local Config = require("../src/shared/Config")
local Numbers = require("../src/shared/data/Numbers") :: any
local Recipe = require("../src/shared/Recipe")
local Rivals = require("../src/shared/Rivals")
local Rules = require("../src/shared/core/Rules")

local N = tonumber(process.args[1]) or 120
local WHO = { "кот", "дракон", "робот", "пицца", "рыцарь", "акула", "утка", "танк", "медведь", "ниндзя", "слизень", "кракен", "холодильник", "единорог", "гриб" }
local HOW = { "огненный", "ледяной", "гигантский", "злой", "железный", "ядовитый", "быстрый", "золотой" }
local WITH = { "с мечом", "с щитом", "с пушкой", "в короне", "с лазером", "с крыльями" }
local PATCH = { "щит", "лечение", "быстрее", "больше", "ракета", "армия" }
local function one(list: { string }): string
	return list[math.random(#list)]
end
math.randomseed(7)
local STEPS = 14
local wins, fights, seconds, spent = table.create(STEPS, 0), table.create(STEPS, 0), table.create(STEPS, 0), table.create(STEPS, 0)
for i = 1, N do
	local ai = if i % 2 == 0 then "gpd" else "claw"
	local up: any = { context = 0, size = 0, training = 0, gpu = 0 }
	local coins, rung, n = 0, 0, 0
	while rung < STEPS and n < 80 do
		n += 1
		local words = Rules.maxWords(ai, up)
		local text = one(WHO)
		if words >= 2 then
			text = one(HOW) .. " " .. text
		end
		if words >= 4 then
			text ..= " " .. one(WITH)
		end
		if words >= 6 then
			text ..= " " .. one(WITH)
		end
		local r = Rivals.at(rung)
		local patches = {}
		for k = 1, Rules.value("gpu", up.gpu) do
			table.insert(patches, { tick = 120 + k * 200, who = 1, text = one(PATCH) })
		end
		table.insert(patches, { tick = 300, who = 2, text = r.patch })
		local m = { id = 1, place = 1, seed = math.random(1, 2 ^ 30), start = 0, kind = "rival", patches = patches,
			a = { prompt = text, ai = ai, size = up.size, training = up.training, patches = Rules.value("gpu", up.gpu), seed = math.random(1, 2 ^ 30), nick = "" },
			b = { prompt = r.prompt, ai = r.ai, size = r.level, training = math.min(4, r.level + 1), patches = 1, seed = rung * 31 + 5, edge = r.edge, tune = r.tune, nick = "" } } :: any
		local F = Recipe.fight(m)
		Recipe.advance(F, m, 60 * 120)
		local win = F.win == 1
		fights[rung + 1] += 1
		seconds[rung + 1] += F.t
		wins[rung + 1] += if win then 1 else 0
		coins += Config.fightPay(win, r.level)
		if win then
			rung += 1
		end
		-- самое дешёвое улучшение
		while true do
			local best, cost = nil :: string?, math.huge
			for key, u in Numbers.upgrades do
				local c = u.cost[up[key] + 2]
				if c and c < cost then
					best, cost = key, c
				end
			end
			if not best or cost > coins then
				break
			end
			coins -= cost
			up[best] += 1
			spent[math.min(STEPS, rung + 1)] += 1
		end
	end
end
print("соперник  побед  боёв на победу  секунд  улучшений перед ним")
for k = 1, STEPS do
	print(string.format("%5d    %4.0f%%      %5.1f        %5.1f      %4.1f", k, 100 * wins[k] / math.max(1, fights[k]), fights[k] / math.max(1, wins[k]), seconds[k] / math.max(1, fights[k]), spent[k] / N))
end
