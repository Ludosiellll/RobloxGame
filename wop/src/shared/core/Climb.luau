--!strict
-- Кто стоит на ступени лестницы. Первый раз — как в data/Story; после «Новой модели» соперники перемешаны, условие меняется каждый раунд, боты умнее.
-- Боссы остаются в конце своих глав: за ними страницы истории. Бесконечная лестница: те же соперники по кругу, каждый следующий сильнее.
local Conds = require("../data/Conds")
local Foes = require("../data/Foes")
local Rng = require("./Rng")
local Story = require("../data/Story")

-- n, ch — место на лестнице; conds — условие каждого раунда, видно заранее
export type Step = { n: number, ch: number, boss: boolean, foe: Story.Rung, conds: { string }?, skill: number, power: number }

local Climb = {}
Climb.LAST = #Story.rungs
Climb.EASY = 5 -- столько первых ступеней без поправок
Climb.REST = 5 -- бесконечная: проиграл — назад до такой вехи

local function shuffle(list: { any }, seed: number)
	local r = Rng.new(seed)
	for i = #list, 2, -1 do
		local j = math.floor(r() * i) + 1
		list[i], list[j] = list[j], list[i]
	end
end
local function conds(seed: number): { string }
	local list = {}
	for i, c in Conds.list do
		list[i] = c.key
	end
	shuffle(list, seed)
	return { list[1], list[2], list[3] }
end

local orders: { [number]: { Story.Rung } } = {}
-- вся лестница по порядку; models — сколько раз собрана «Новая модель»
function Climb.order(models: number): { Story.Rung }
	if models <= 0 then
		return Story.rungs
	end
	models = (models - 1) % 100 + 1
	local out = orders[models]
	if not out then
		local pool = {}
		for _, r in Story.rungs do
			if not r.boss then
				table.insert(pool, r)
			end
		end
		shuffle(pool, models * 7717 + 3)
		out = {}
		for i, r in Story.rungs do
			out[i] = if r.boss then r else table.remove(pool) :: Story.Rung
		end
		orders[models] = out
	end
	return out
end

-- сила соперника: до пятой ступени почти ровно, до четырнадцатой растёт заметно, дальше всё медленнее
local function base(rung: number): number
	return if rung < 5 then 0.86 + 0.002 * rung elseif rung < 13 then 0.93 + 0.27 * (rung - 5) / 8 elseif rung < 18 then 1.2 + 0.02 * (rung - 13) else 1.3 + 0.06 * (rung - 18) / 29
end

-- rung — сколько уже побеждено, 0…47
function Climb.at(models: number, rung: number): Step
	rung = math.clamp(rung, 0, Climb.LAST - 1)
	local place = Story.rungs[rung + 1]
	-- трудность — ум бота. Первые пять соперников честные, шестой изредка обманывает замахом (Bot.lies), восьмой (Ксю) это объясняет, дальше ум растёт плавно до обычного игрока.
	-- Каждая новая модель закрывает пятую часть остатка до сильного (core/Mind)
	local wise = if rung < 7 then 0.01 * rung else 0.16 + 0.34 * (rung - 7) / (Climb.LAST - 8)
	wise += (1 - wise) * math.min(0.8, models * 0.2)
	local foe = Climb.order(models)[rung + 1]
	local own = if rung >= Climb.EASY then Foes[foe.nick] else nil -- поправка соперника: чтобы соседние ступени отличались чуть-чуть
	return {
		n = rung + 1, ch = place.ch, boss = place.boss, foe = foe, conds = if models > 0 then conds(models * 1009 + rung * 31) else nil,
		skill = 0.05 + 0.95 * wise, power = base(rung) + math.min(0.03, models * 0.03) + (if own then own.power else 0),
	}
end

-- n — номер боя с единицы; season — чтобы новый сезон начинался с других лиц, но у всех с одних
function Climb.endless(season: number, n: number): Step
	local list = table.clone(Story.rungs)
	shuffle(list, season * 613 + (n - 1) // Climb.LAST * 17 + 1)
	local foe = list[(n - 1) % Climb.LAST + 1]
	return { n = n, ch = foe.ch, boss = false, foe = foe, conds = { conds(season * 389 + n)[1] }, skill = math.min(1, 0.3 + 0.02 * n), power = math.min(3, 0.95 + 0.01 * n) }
end
function Climb.rest(run: number): number
	return run // Climb.REST * Climb.REST
end

return Climb
