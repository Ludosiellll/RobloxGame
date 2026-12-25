--!strict
-- «Ещё попытка» на итоге боя: строка под бесплатным «Реваншем». Показываем, если сервер предложил или попытка уже куплена.
local Offer = require("../Offer")
local Panels = require("./Panels")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local Again = {}
local row: Frame? = nil
local key = ""
local sent = false

local function clear()
	if row then
		row:Destroy()
		row = nil
	end
	Offer.busy = false
	key = ""
end
local function play()
	if not sent then
		sent = true
		State.go("retry")
	end
end
-- Только ступень лестницы, проигранная 1:2: сервер помнит её и после следующего боя, но на чужом итоге кнопка ни к чему.
function Again.fits(s: any, mine: number?): boolean
	return s ~= nil and mine ~= nil and s.kind == "story" and s.score[mine] == 1 and s.score[3 - mine] == 2
end
-- open — на экране итог такого боя
function Again.step(open: boolean)
	local me: any = State.me
	if not open then
		if key ~= "" or sent then
			clear()
			sent = false
		end
		if State.screen ~= "fight" then
			Offer.retry = nil
		end
		return
	end
	local left = if me.retry then me.retry.left else 0
	local mine = ((me.credits or {}).retry or 0) > 0
	local price = Offer.retry
	local want = if left > 0 and (mine or price) then `{left} {mine} {price}` else ""
	if want == key then
		return
	end
	clear()
	key = want
	if want == "" then
		return
	end
	local f, y = Panels.more(64)
	if not f then
		key = ""
		return
	end
	local film = (f.Parent :: Instance):FindFirstChild("film")
	if film then
		film:Destroy() -- плашка выросла до кнопки съёмки, а бой уже кончился
	end
	local w = f.Size.X.Offset
	local r = Ui.frame(f, 0, y, w, 60, nil, nil, { Name = "Retry" })
	row = r
	Offer.busy = true
	local text = if mine then tr("Ещё попытка") else `{tr("Ещё попытка")}  \u{E002}{price}`
	local bw = Ui.measure(text, 20, "bold") + 56
	Ui.button(r, w - 16 - bw, 0, bw, 56, text, "plain", function()
		if mine then
			play()
		else
			State.go("shop", "retry")
		end
	end, { name = "retry", size = 20 })
	local about = tr("начнёшь со счёта 1:1, на сегодня осталось: {n}", { n = left })
	local rows, wide = Ui.lines(about, 20, "bold", w - bw - 84)
	local note = Ui.board(r, w - bw - 28 - wide - 32, if rows > 1 then 0 else 10, wide + 32, if rows > 1 then 58 else 38, "white", { name = "Sheet" })
	Ui.text(note, 14, 0, wide + 6, if rows > 1 then 54 else 34, about, 20, C.text, "bold", { Name = "About", TextWrapped = true })
end
-- купил прямо с итога — сразу решающий раунд
State.tell("reward", function(a: any)
	if type(a) == "table" and a.kind == "shop" and a.key == "retry" and row then
		play()
	end
end)

return Again
