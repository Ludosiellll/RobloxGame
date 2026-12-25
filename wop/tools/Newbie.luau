--!strict
-- Первые четыре боя новичка настоящим ядром: числа для tests/First.spec.luau и tools/balance.luau first.
local Climb = require("../src/shared/core/Climb")
local Fight = require("../src/shared/core/Fight")
local First = require("../src/shared/core/First")
local Recipe = require("../src/shared/Recipe")
local Story = require("../src/shared/data/Story")

local Newbie = {}
-- так пишут в первый раз: коротко, длинно, с ошибкой, без тела
Newbie.prompts = {
	"кот", "огненный кот", "слон", "муха", "бабушка на танке", "пельмень", "абракадабра", "ледяной рыцарь", "улитка", "робот с лазером",
	"чёрный дракон", "собака", "акула с ногами", "мой брат", "очень сильный медведь", "летающая акула с лазером", "динозавр в шляпе", "супер мега босс", "зомби", "принцесса с мечом",
	"fire knight with a sword", "flying shark with a laser", "cat", "big red dragon", "tiny mouse", "robot ninja with a sword", "a very strong guy", "pizza", "skibidi", "dog with a gun",
	"ice queen", "zombie", "unicorn", "giant spider", "banana man", "golden robot", "my teacher", "spider with laser eyes", "monster truck", "asdfgh",
}
-- Как жмут. random — любую из трёх, пока не примут; once — то же, но один раз за стычку; hit — всегда «Бей»; hint — что светится; idle — ничего
Newbie.styles = { "random", "once", "hit", "hint", "idle" }
local ORDERS = { "hit", "guard", "dodge" }
local TEACH = {
	{ hit = true, guard = true, glitch = true, led = true }, { hit = true, guard = true, glitch = true, patch = true },
	{ hit = true, guard = true, dodge = true, glitch = true, patch = true, jail = true },
} :: { any }

-- второе — сколько секунд ждали верную кнопку
local function press(F: any, style: string): (any, number?)
	if F.kind == "patch" then
		return if style == "idle" then {} else { patch = "щит" }
	elseif F.kind ~= "clash" or style == "idle" then
		return {}
	end
	local must = Fight.must(F, 1)
	for try = 1, if style == "once" then 1 else 6 do -- окно шесть секунд: по нажатию в секунду
		local o = if style == "hit" then "hit" elseif style == "hint" then Fight.answer(F, 1) else ORDERS[math.random(3)]
		if not must or o == must then
			return { order = o }, if must then try else nil
		end
	end
	return {}
end

-- fights — какой по счёту бой (с нуля), rung — ступень, fell — прошлый проигран. Второе — секунды раунда
function Newbie.fight(prompt: string, style: string, fights: number, rung: number, fell: boolean): (boolean, number)
	local s = Climb.at(0, rung)
	local list, ai = s.foe.prompts, s.foe.ai
	local power, skill = First.foe(s.power, s.skill, fights, fell)
	local mine = 1
	if fights == 0 then
		local boss = Story.chapters[1].list[6]
		list, ai, mine, power, skill = boss.prompts, boss.ai, First.POWER[1], First.POWER[2], 0
	end
	local score, round, seconds = { 0, 0 }, 0, 0
	local best = if fights < 3 then 1 else 2
	while math.max(score[1], score[2]) < best do
		round += 1
		local m: any = {
			id = 1, place = 1, kind = if fights == 0 then "tutorial" else "story", seed = math.random(1, 2 ^ 30), round = round, best = best, score = table.clone(score), jail = {}, teach = TEACH[math.min(3, fights + 1)],
			a = Recipe.new(prompt, { bot = false, ai = "gpd", power = mine }), b = Recipe.new(list[(round - 1) % #list + 1][1], { ai = ai, power = power }),
		}
		m.a.fresh = round == 1
		if fights == 0 then
			m.seed = First.giant(m)
		end
		local F = Fight.new(m)
		while true do
			local b = Fight.beat(F)
			if b.kind == "over" then
				break
			end
			local input, wait = press(F, style)
			local events = Fight.go(F, { input, Fight.bot(F, 2, skill) })
			seconds += (if wait then b.open + wait else b.close) + (if #events > 0 then events[#events].t else 0)
		end
		score[F.win :: number] += 1
	end
	return score[1] > score[2], seconds
end

-- n новичков на каждый промпт проходят четыре боя подряд. win — доли побед по боям, fell — после поражения, twice — два поражения подряд
function Newbie.run(style: string, n: number): any
	local out = { win = { 0, 0, 0, 0 }, fell = 0, twice = 0, all = n * #Newbie.prompts, most = 0 }
	local after = 0
	for _, prompt in Newbie.prompts do
		for _ = 1, n do
			local rung, fell, twice = 0, false, false
			for i = 1, 4 do
				local won, seconds = Newbie.fight(prompt, style, i - 1, rung, fell)
				if i == 1 then
					out.most = math.max(out.most, seconds)
				end
				after += if fell then 1 else 0
				out.fell += if fell and won then 1 else 0
				out.win[i] += if won then 1 else 0
				rung += if won and i > 1 then 1 else 0
				twice = twice or fell and not won
				fell = not won
			end
			out.twice += if twice then 1 else 0
		end
	end
	for i, w in out.win do
		out.win[i] = w / out.all
	end
	out.fell, out.twice = out.fell / math.max(1, after), out.twice / out.all
	return out
end

return Newbie
