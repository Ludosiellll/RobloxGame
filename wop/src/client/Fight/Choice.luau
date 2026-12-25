--!strict
-- Когда приказ примут: первый — всегда; второй — один раз, вместо своего замаха и за волю (docs/EVENTS.md: до развязки новый order заменяет прежний).
-- Второму игроку ничего не показываем: о смене знает только сервер.
local Duel = require("./Duel")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight") :: any
local State = require("../State")

local Choice = {}
Choice.GAP = 0.15 -- раньше этого второе нажатие считаем случайным

-- можно ли ещё потратить волю на другой приказ: по этому живут кнопки
function Choice.free(d: Duel.Duel): boolean
	local me, x = d.mine, d.fx.pick
	if not me or d.phase ~= "choose" or not d.order or d.order ~= d.F.tell[me] or not x or x.n ~= d.n or x.changed then
		return false
	end
	local teach: any = d.m.teach
	local all = teach == nil or (teach.hit and teach.guard and teach.dodge) == true -- открыты не все кнопки: первые бои
	return all and d.F.who[me].will > 0 and Fight.must(d.F, me) == nil
end

function Choice.can(d: Duel.Duel, order: string): boolean
	if not d.order then
		return true
	end
	return order ~= d.order and Choice.free(d) and State.now() - d.fx.pick.at >= Choice.GAP
end

function Choice.take(d: Duel.Duel, order: string)
	d.fx.pick = { n = d.n, at = State.now(), changed = d.order ~= nil }
	d.order = order
end

return Choice
