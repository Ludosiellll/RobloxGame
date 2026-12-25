--!strict
-- Задание дня: одно на всех, условие — на записке, соперник — рядом.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Portrait = require("../Portrait")
local Puzzles = require("@game/ReplicatedStorage/Shared/data/Puzzles") :: any
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local puzzle = Puzzles.today(Economy.day(State.now()))
	local foe = puzzle.foe[if State.lang == "ru" then 1 else 2]
	local lw = P.w * 0.42
	local ph = P.h - 10
	local left = Ui.photo(P.f, 0, 8, lw, ph, "green")
	Portrait.prompt(left, foe, "grok", 0, 0, lw - 16, ph - 66, { turn = 0.6 })
	Ui.text(Ui.frame(left, 0, ph - 66, lw - 16, 46, C.label), 10, 0, lw - 36, 46, foe, Ui.fit(foe, lw - 38, 26, "mono", 20), C.ink, "mono", Ui.MIDDLE)
	local x = lw + 24
	local w = P.w - x - 8
	local note = Ui.board(P.f, x, 10, w, 140, "yellow", { name = "Rule", tilt = 0.8 })
	Ui.tape(note, w / 2 - 36, -9, 72)
	local rule = tr(puzzle.text)
	local size = 34
	while size > 20 and Ui.lines(rule, size, "black", w - 44) * size * 1.27 > 112 do
		size -= 1
	end
	Ui.text(note, 20, 10, w - 38, 116, rule, size, C.ink, "black", { TextWrapped = true })
	if me.daily.done then
		Ui.mark(P.f, x, 164, 58, 50, "tick", C.good)
		Ui.text(P.f, x + 70, 160, w - 74, 60, tr("Решено. Завтра будет новое"), 22, C.text, "bold", { TextWrapped = true })
		return
	end
	Ui.toy(P.f, x, 158, 62, "coins")
	Ui.text(P.f, x + 72, 168, w - 76, 40, tr("Награда {n}", { n = 150 }), 26, C.text, "bold")
	Ui.button(P.f, x, P.h - 82, math.min(w, 380), 74, tr("Написать промпт"), "main", function()
		P.close()
		State.go("daily")
	end, { name = "daily", icon = "pen", size = 28, under = true })
end

return { title = "Задание дня", draw = draw }
