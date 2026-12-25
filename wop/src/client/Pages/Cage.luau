--!strict
-- Клетка: кто сидит у тебя, что он даёт, и твой боец в чужой клетке. arg — предложение поменять пленника.
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function cell(P: any, x: number, w: number, prompt: string?, ai: string, bars: boolean): Frame
	local h = P.h - 76
	local f = Ui.board(P.f, x, 0, w, h, "orange", { name = "Cell" })
	if prompt then
		Portrait.prompt(f, prompt, ai, 8, 6, w - 16, h - 22, { near = 1.25 })
	end
	if bars then
		for i = 0, 8 do
			Ui.frame(f, 12 + i * (w - 32) / 8, 6, 8, h - 18, C.ink, 4, { ZIndex = 4 })
		end
		Ui.frame(f, 6, 6, w - 12, 11, C.ink, 4, { ZIndex = 4 })
		Ui.frame(f, 6, h - 24, w - 12, 11, C.ink, 4, { ZIndex = 4 })
	end
	return f
end
local function label(f: Frame, w: number, y: number, s: string)
	local size = Ui.fit(s, w - 48, 24, "mono", 20)
	local lw = math.min(w - 12, Ui.measure(s, size, "mono") + 36)
	local l = Ui.sticker(f, (w - lw) / 2, y - 6, lw, 44, -1)
	l.ZIndex = 6
	Ui.text(l, 6, 0, lw - 12, 41, s, size, C.ink, "mono", Ui.MIDDLE)
end

local function draw(P: any)
	local me = State.me
	local offer = P.arg
	if type(offer) == "table" and offer.till > State.now() and me.prisoner then
		-- клетка одна: кто останется
		P.title(tr("Клетка занята. Кого оставить?"))
		local w = (P.w - 20) / 2
		for i, x in { { p = me.prisoner.p, ai = me.prisoner.ai, nick = me.prisoner.nick }, { p = offer.p, ai = offer.ai, nick = offer.nick } } do
			local f = cell(P, (i - 1) * (w + 20), w, x.p, x.ai, i == 1)
			label(f, w, P.h - 124, x.p)
			Ui.button(P.f, (i - 1) * (w + 20), P.h - 66, w, 62, tr("Оставить: {n}", { n = x.nick }), if i == 2 then "main" else "plain", function()
				State.go("cage", i == 2)
				P.close()
			end, { name = if i == 2 then "take" else "stay", size = Ui.fit(tr("Оставить: {n}", { n = x.nick }), w - 24, 24, "black", 20) })
		end
		return
	end
	local w = P.w * 0.46
	local q = me.prisoner
	local f = cell(P, 0, w, if q then q.p else nil, if q then q.ai else "gpd", true)
	if q then
		label(f, w, P.h - 124, q.p)
		Ui.button(P.f, 0, P.h - 66, w, 62, tr("Отпустить"), "plain", function()
			State.go("cage", false)
		end, { name = "release", size = 24 })
	else
		label(f, w, (P.h - 76) / 2 - 16, tr("Пусто"))
	end
	local x = w + 26
	local rw = P.w - x - 4
	if q then
		Ui.text(P.f, x, 0, rw, 60, tr("Боец игрока {n} работает на тебя", { n = q.nick }), 24, C.text, "black", { TextWrapped = true })
		Ui.toy(P.f, x, 60, 36, "coins")
		Ui.text(P.f, x + 44, 64, rw - 44, 30, tr("Копилка полнится быстрее"), 22, C.text, "bold")
		Ui.toy(P.f, x, 96, 34, "clock")
		local time = Ui.text(P.f, x + 44, 98, rw - 44, 30, "", 22, C.text, "bold")
		P.tick(function()
			time.Text = tr("сбежит через {t}", { t = Ui.clock(q.till - State.now()) })
		end)
	else
		Ui.story(P.f, x, 0, rw, P.h * 0.5, if me.gen >= 4 then tr("Победи живого игрока, и его боец посидит здесь 12 часов. Копилка будет полниться быстрее.") else tr("Клетка откроется на поколении {n}", { n = 4 }), 26, C.text, "bold")
	end
	local g = me.grudge
	if g and g.till > State.now() then
		local y = P.h - 176
		local note = Ui.board(P.f, x, y - 2, rw, 104, "white", { name = "Grudge" })
		Ui.text(note, 14, 6, rw - 28, 30, tr("А твой сидит у {n}", { n = g.nick }), 20, C.text, "black")
		Ui.text(note, 14, 36, rw - 28, 28, g.p, Ui.fit(g.p, rw - 32, 24, "mono", 20), C.red, "mono")
		Ui.text(note, 14, 66, rw - 28, 28, tr("Отбить можно только последнего"), 20, C.text, "body")
		Ui.button(P.f, x, P.h - 66, rw, 62, tr("Отбить"), "main", function()
			P.close()
			State.go("revenge")
		end, { name = "revenge", icon = "fight", size = 24 })
	end
end

return { title = "Клетка", draw = draw }
