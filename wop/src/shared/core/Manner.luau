--!strict
-- Манера: жмёт ли боец по одному простому правилу. После каждой стычки сверяем со всеми правилами, какое угадало его кнопку, тому и верим больше.
-- Нужна соперникам лестницы: заметил манеру — бьёт то, что ты нажмёшь (Fight.cue). Чтение приметы манерой не считается: у чтеца кнопка зависит от приметы.
local N = require("../data/Numbers")
local State = require("./State")
local Types = require("../Types")

type Order = Types.Order
local Manner = {}

-- что нажал бы он сейчас по каждому правилу. Порядок правил постоянный: в памяти лежат их веса
local function rules(F: State.F, me: State.Who): { Order }
	local foe = F.who[3 - me.i]
	local own, shown = F.tell[me.i], F.tell[foe.i]
	local seen = F.ask[foe.i]
	local will = if seen then seen.will else foe.will
	local answer = N.counter[shown] :: Order
	local mine, his = me.last[1], foe.last[1]
	local out: { Order } = {
		own, answer, shown, N.counter[answer] :: Order, if will > 0 then shown else answer,
		"hit", "guard", "dodge",
		State.ORDERS[F.clash % 3 + 1], State.ORDERS[(F.clash + 1) % 3 + 1], State.ORDERS[(F.clash + 2) % 3 + 1],
		State.ORDERS[3 - F.clash % 3], State.ORDERS[3 - (F.clash + 1) % 3], State.ORDERS[3 - (F.clash + 2) % 3],
		his or shown, if his then N.counter[his] :: Order else shown, if mine then N.counter[mine] :: Order else shown,
	}
	return out
end

-- какую кнопку он скорее всего нажмёт и насколько это видно: 0 — играет как попало или читает, 1 — всегда по правилу
function Manner.next(F: State.F, me: State.Who): (Order, number)
	local w = me.manner
	local sum = { hit = 0, guard = 0, dodge = 0 } :: { [string]: number }
	local all = N.manner.free
	for k, o in rules(F, me) do
		local v = w[k] or N.manner.start[k] or N.manner.start[0]
		sum[o] += v
		all += v
	end
	local best: Order = "hit"
	for _, o in State.ORDERS do
		best = if sum[o] > sum[best] then o else best
	end
	return best, sum[best] / all
end

-- после стычки: что он сделал на самом деле. Звать до того, как запомнится прошлый приказ
function Manner.learn(F: State.F, me: State.Who, done: Order)
	for k, o in rules(F, me) do
		-- 3 раза из 3 вместо 1: правило угадало; промах почти хоронит правило
		me.manner[k] = (me.manner[k] or N.manner.start[k] or N.manner.start[0]) * (if o == done then 3 else N.manner.miss)
	end
end

return Manner
