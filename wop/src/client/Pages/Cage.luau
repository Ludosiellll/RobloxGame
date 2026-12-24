--!strict
-- Клетка: кто сидит у тебя, что он даёт, и твой боец в чужой клетке. arg — предложение поменять пленника.
local Portrait = require("../Portrait")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function cell(P: any, x: number, w: number, prompt: string?, ai: string, bars: boolean): Frame
	local h = P.h - 76
	local f = Ui.frame(P.f, x, 0, w, h, C.plate2, 6, { ClipsDescendants = true })
	Ui.frame(f, 0, h - 40, w, 40, C.plate)
	if prompt then
		Portrait.prompt(f, prompt, ai, 0, 4, w, h - 14, { near = 1.25 })
	end
	if bars then
		for i = 0, 8 do
			Ui.frame(f, 10 + i * (w - 26) / 8, 0, 6, h, C.line, 3, { ZIndex = 4 })
		end
		Ui.frame(f, 0, 10, w, 7, C.line, nil, { ZIndex = 4 })
		Ui.frame(f, 0, h - 26, w, 7, C.line, nil, { ZIndex = 4 })
	end
	return f
end
local function label(f: Frame, w: number, y: number, s: string)
	local size = Ui.fit(s, w - 60, 18, "mono", 11)
	local lw = Ui.measure(s, size, "mono") + 24
	local l = Ui.sticker(f, (w - lw) / 2, y, lw, 32, -1)
	l.ZIndex = 6
	Ui.text(l, 0, 0, lw, 32, s, size, C.ink, "mono", Ui.MIDDLE)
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
			Ui.button(P.f, (i - 1) * (w + 20), P.h - 66, w, 62, tr("Оставить бойца {n}", { n = x.nick }), if i == 2 then "main" else "plain", function()
				State.go("cage", i == 2)
				P.close()
			end, { name = if i == 2 then "take" else "stay", size = Ui.fit(tr("Оставить бойца {n}", { n = x.nick }), w - 24, 18, "black") })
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
		end, { name = "release", size = 18 })
	else
		Ui.text(f, 30, 0, w - 60, P.h - 76, tr("Пусто"), 22, C.dim, "black", { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	end
	local x = w + 26
	local rw = P.w - x - 4
	if q then
		Ui.text(P.f, x, 0, rw, 30, tr("Боец игрока {n} работает на тебя", { n = q.nick }), Ui.fit(tr("Боец игрока {n} работает на тебя", { n = q.nick }), rw, 20, "black", 13), C.text, "black")
		Ui.icon(P.f, x, 38, 22, "token", State.color())
		Ui.text(P.f, x + 30, 36, rw - 30, 26, tr("+30 % токенов в копилку"), 17, C.text, "bold")
		Ui.icon(P.f, x, 68, 22, "clock", C.dim)
		local time = Ui.text(P.f, x + 30, 66, rw - 30, 26, "", 17, C.dim, "bold")
		P.tick(function()
			time.Text = tr("сбежит через {t}", { t = Ui.clock(q.till - State.now()) })
		end)
	else
		Ui.text(P.f, x, 0, rw, 90, if me.gen >= 4 then tr("Победи живого игрока, и его боец посидит здесь 12 часов. Пока сидит, база приносит на 30 % больше.") else tr("Клетка откроется на поколении {n}", { n = 4 }), 18, C.text, "body", Ui.WRAP)
	end
	local g = me.grudge
	if g and g.till > State.now() then
		local y = P.h - 196
		local note = Ui.plate(P.f, x, y, rw, 118)
		note.BackgroundTransparency, note.BackgroundColor3 = 0, C.plate2
		Ui.text(note, 14, 8, rw - 28, 24, tr("А твой сидит у {n}", { n = g.nick }), 17, C.text, "black")
		Ui.text(note, 14, 34, rw - 28, 26, g.p, Ui.fit(g.p, rw - 30, 19, "mono", 11), State.color(), "mono")
		Ui.text(note, 14, 62, rw - 28, 42, tr("Бой против того, кто его победил. Награда двойная."), 15, C.dim, "body", Ui.WRAP)
		Ui.button(P.f, x, P.h - 66, rw, 62, tr("Отбить"), "main", function()
			P.close()
			State.go("revenge")
		end, { name = "revenge", icon = "fight", size = 21 })
	end
end

return { title = "Клетка", draw = draw }
