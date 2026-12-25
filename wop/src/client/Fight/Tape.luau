--!strict
-- Лента прошлых стычек соперника: что показал → что сделал. Стоит между ярлычками двух правых кнопок, поэтому ничего не заслоняет.
-- Видна, только когда у соперника есть привычка: раньше читать по ней нечего. Где соврал, ячейка жёлтая.
local Duel = require("./Duel")
local Habit = require("@game/ReplicatedStorage/Shared/core/Habit")
local Style = require("../Style")
local Ui = require("../Ui")

local Tape = {}
local C = Ui.C
local CELL, HIGH, GAP = 50, 30, 3
Tape.icon = { hit = "fight", guard = "guard", dodge = "dodge" } :: { [string]: string }

-- последние стычки соперника: { показал? , сделал, соврал }
function Tape.rows(past: { any }, foe: number, most: number): { { tell: string?, order: string, lied: boolean } }
	local out = {}
	for i = math.max(1, #past - most + 1), #past do
		local x = past[i][foe]
		table.insert(out, { tell = x.tell, order = x.order, lied = x.tell ~= nil and x.tell ~= x.order })
	end
	return out
end

-- from, to: свободное место между ярлычками; y — их верх
function Tape.show(root: Frame, d: Duel.Duel, from: number, to: number, y: number): Frame?
	local foe = 3 - (d.mine or 1)
	local past = d.F.past
	if not past or #past == 0 or not Habit.sly(d.F.who[foe]) then
		return nil
	end
	local rows = Tape.rows(past, foe, math.clamp((to - from + GAP) // (CELL + GAP), 1, 4))
	local w = #rows * (CELL + GAP) - GAP
	local f = Ui.frame(root, (from + to - w) / 2, y, w, HIGH, nil, nil, { Name = "Tape" })
	for i, r in rows do
		local ink = C.ink
		local cell = Ui.board(f, (i - 1) * (CELL + GAP), 0, CELL, HIGH, if r.lied then "gold" else "white", { name = "Row" })
		if r.tell then
			Ui.toy(cell, 1, 3, 22, Style.toy[Tape.icon[r.tell]])
		else
			Ui.text(cell, 3, 0, 18, HIGH, "?", 18, ink, "black", Ui.MIDDLE)
		end
		Ui.text(cell, 19, 0, 12, HIGH, "›", 20, ink, "black", Ui.MIDDLE)
		Ui.toy(cell, 27, 3, 22, Style.toy[Tape.icon[r.order]])
		if i == #rows then
			Ui.pop(cell, 1.25)
		end
	end
	return f
end

return Tape
