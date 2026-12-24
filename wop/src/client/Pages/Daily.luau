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
	local left = Ui.frame(P.f, 0, 0, lw, P.h - 4, C.plate2, 6, { ClipsDescendants = true })
	Portrait.prompt(left, foe, "grok", 0, 0, lw, P.h - 54, { turn = 0.6 })
	local s = Ui.sticker(left, 12, P.h - 58, lw - 24, 42)
	Ui.text(s, 10, 0, lw - 44, 42, foe, Ui.fit(foe, lw - 46, 19, "mono", 11), C.ink, "mono", Ui.MIDDLE)
	local x = lw + 24
	local w = P.w - x - 8
	local note = Ui.frame(P.f, x, 12, w, 124, C.paper, 2, { Rotation = 0.8 })
	Ui.frame(note, w / 2 - 36, -9, 72, 17, C.tape, 1, { Rotation = -2.5, BackgroundTransparency = 0.25 })
	Ui.text(note, 18, 12, w - 36, 104, tr(puzzle.text), 23, C.ink, "black", { TextWrapped = true })
	if me.daily.done then
		Ui.icon(P.f, x, 158, 34, "check", State.color())
		Ui.text(P.f, x + 46, 156, w - 50, 40, tr("Решено. Новое задание в полночь по Гринвичу"), 17, C.text, "bold", { TextWrapped = true })
		return
	end
	Ui.icon(P.f, x, 156, 24, "token", State.color())
	Ui.text(P.f, x + 34, 153, w - 40, 30, tr("Награда {n}, если уложишься в условие", { n = 150 }), 16, C.dim)
	Ui.button(P.f, x, P.h - 76, math.min(w, 330), 66, tr("Написать промпт"), "main", function()
		P.close()
		State.go("daily")
	end, { name = "daily", icon = "pen", size = 21 })
end

return { title = "Задание дня", draw = draw }
