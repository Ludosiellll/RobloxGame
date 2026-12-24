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
	Ui.text(s, 10, 0, lw - 44, 42, foe, Ui.fit(foe, lw - 46, 24, "mono", 20), C.ink, "mono", Ui.MIDDLE)
	local x = lw + 24
	local w = P.w - x - 8
	local note = Ui.frame(P.f, x, 12, w, 136, C.paper, 2, { Rotation = 0.8 })
	Ui.frame(note, w / 2 - 36, -9, 72, 17, C.tape, 1, { Rotation = -2.5, BackgroundTransparency = 0.25 })
	Ui.text(note, 18, 12, w - 36, 114, tr(puzzle.text), 24, C.ink, "black", { TextWrapped = true })
	if me.daily.done then
		Ui.icon(P.f, x, 172, 34, "check", State.color())
		Ui.text(P.f, x + 46, 160, w - 50, 60, tr("Решено. Завтра будет новое"), 22, C.text, "bold", { TextWrapped = true })
		return
	end
	Ui.icon(P.f, x, 168, 28, "token", State.color())
	Ui.text(P.f, x + 38, 166, w - 40, 32, tr("Награда {n}", { n = 150 }), 22, C.text, "bold")
	Ui.button(P.f, x, P.h - 82, math.min(w, 380), 74, tr("Написать промпт"), "main", function()
		P.close()
		State.go("daily")
	end, { name = "daily", icon = "pen", size = 24 })
end

return { title = "Задание дня", draw = draw }
