--!strict
-- Турнир: запись (условие, приз, время, одна кнопка), сетка на четверых или восьмерых, победитель. Данные — Cup.
local Bracket = require("../Bracket")
local Cup = require("../Cup")
local Portrait = require("../Portrait")
local State = require("../State")
local Tours = require("@game/ReplicatedStorage/Shared/data/Tours")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

-- Приз строками: значок, число, слово. Возвращает высоту.
local function prize(parent: Instance, x: number, y: number, w: number, p: any, ink: Color3): number
	local from = y
	local function row(icon: string, n: number?, word: string)
		Ui.icon(parent, x, y + 4, 34, icon, State.color())
		local left = x + 46
		if n then
			local text = `+{n}`
			Ui.text(parent, left, y, 90, 42, text, 30, ink, "black")
			left += Ui.measure(text, 30, "black") + 10
		end
		Ui.text(parent, left, y, x + w - left, 42, word, 20, ink, "bold")
		y += 44
	end
	if (p.cups or 0) > 0 then
		row("cup", p.cups, tr("кубков"))
	end
	if (p.shadow or 0) > 0 then
		row("shadow", p.shadow, if p.shadow == 1 then tr("теневая монета") elseif p.shadow < 5 then tr("теневые монеты") else tr("теневых монет"))
	end
	if p.look then
		row("crown", nil, tr("Корпус «{t}»", { t = tr("Субботний кубок") }))
	end
	return y - from
end

local function sign(P: any, tour: any)
	P.title(if tour.cup then tr("Субботний кубок") else tr("Турнир"))
	local rw = 316
	local lw = P.w - rw - 16
	-- слева условие и бойцы, которые под него подходят
	local f = Ui.sticker(P.f, 0, 0, lw, P.h)
	local row = 132
	Ui.text(f, 18, 10, lw - 36, 28, tr("Условие"), 20, C.soft, "bold")
	Ui.story(f, 18, 40, lw - 32, P.h - row - 54, tr(tour.text or ""), if lw > 640 then 50 else 36, C.ink, "black").Name = "Rule"
	local hole = Ui.frame(f, 8, P.h - row - 8, lw - 16, row, State.deep(), 5, { ClipsDescendants = true })
	for _, r in Tours.rules do
		if r.key == tour.key then
			local w = (lw - 16) / 3
			for i = 1, 3 do
				Portrait.prompt(hole, r.prompts[i][if State.lang == "ru" then 1 else 2], State.me.ai, (i - 1) * w, 2, w, row - 4)
			end
		end
	end
	-- справа приз, время и кнопка
	local x = lw + 16
	local box = Ui.frame(P.f, x, 0, rw, 0, C.plate2, 6)
	local h = prize(box, 14, 8, rw - 24, tour.prize or {}, C.text) + 14
	box.Size = UDim2.fromOffset(rw, h)
	local joined = State.me.busy == "tour"
	local text = if joined then tr("Ты записан. Скоро начнём.") elseif tour.solo then tr("Живой здесь только ты. Соперники: записи и боты, приз меньше.") else tr("Чем дальше пройдёшь, тем больше кубков.")
	if h < 120 or joined then -- у кубка приз в три строки, лишние слова уходят
		Ui.text(P.f, x + 4, h + 6, rw - 4, if h < 120 then 76 else 52, text, 20, C.text, "bold", { TextWrapped = true, Name = if tour.solo and not joined then "Alone" else "About" })
	end
	Ui.icon(P.f, x + 4, P.h - 116, 32, "clock", State.color())
	local time = Ui.text(P.f, x + 48, P.h - 122, rw - 50, 44, "", 36, C.text, "black", { Name = "Time" })
	P.tick(function()
		-- записался единственный живой — ждать остальных незачем, начнут раньше
		local till = if joined and tour.solo and tour.quick then math.min(tour.till, tour.quick) else tour.till
		time.Text = Ui.clock(till - State.now())
	end)
	if joined then
		Ui.button(P.f, x, P.h - 72, rw, 72, tr("Передумал"), "plain", function()
			State.go("leave")
		end, { name = "tour-leave" })
	elseif State.me.gen < Cup.GEN then
		Ui.text(P.f, x + 4, P.h - 72, rw - 8, 72, tr("Турнир откроется на поколении {n}.", { n = Cup.GEN }), 20, C.text, "bold", { TextWrapped = true })
	else
		Ui.button(P.f, x, P.h - 72, rw, 72, tr("Участвовать"), "main", function()
			if State.me.busy == "queue" then
				State.go("queue", false) -- из очереди на турнир не пускают
			end
			State.go("join", "tour")
		end, { name = "tour-join", icon = "cup", size = 26 })
	end
end

-- Победитель крупно. Запись и бот приза не берут, и это сказано прямо.
local function done(P: any, now: Cup.Now)
	local s = Cup.champ()
	P.title(if now.tour.cup then tr("Субботний кубок") else tr("Турнир"))
	local lw = math.min(380, P.w * 0.45)
	local floor = Ui.frame(P.f, 0, 0, lw, P.h, State.deep(s.ai), 6, { ClipsDescendants = true, Name = "Champ" })
	if s.prompt then
		Portrait.prompt(floor, s.prompt, s.ai or "gpd", 0, 0, lw, P.h, { live = true, face = s.face })
	else
		Bracket.face(floor, (lw - 150) / 2, (P.h - 150) / 2, 150, s)
	end
	Ui.pop(floor, 0.9)
	local x, w = lw + 24, P.w - lw - 28
	local y = 0
	local function say(text: string, size: number, color: Color3, style: Ui.Style, name: string?)
		size = math.max(20, size)
		local lines = Ui.lines(text, size, style, w - 8)
		local h = lines * math.ceil(size * 1.2) + 6
		Ui.text(P.f, x, y, w, h, text, size, color, style, { TextWrapped = true, Name = name or "Text" })
		y += h + 4
	end
	if s.mine then
		say(tr("Ты выиграл турнир!"), 40, C.text, "black")
		y += 8
		y += prize(P.f, x, y, w, now.prize or now.tour.prize or {}, C.text)
	else
		say(tr("Турнир выиграл"), 20, C.dim, "bold")
		say(s.nick, if Ui.lines(s.nick, 40, "black", w - 8) > 1 then 32 else 40, C.text, "black", "Nick")
		if s.kind then
			say(if s.kind == "ghost" then tr("Это запись боя, а не живой игрок. Приз остался во Дворе.") else tr("Это бот. Приз остался во Дворе."), 20, C.text, "bold")
		else
			y += prize(P.f, x, y, w, now.tour.prize or {}, C.text)
		end
		local mine = now.prize
		if mine and (mine.cups or 0) > 0 then
			y += 6
			say(tr(if mine.place == 2 then "Ты дошёл до финала: +{n} к кубкам" else "Ты дошёл до полуфинала: +{n} к кубкам", { n = mine.cups }), 22, State.color(), "bold")
		end
	end
	Ui.button(P.f, P.w - 236, P.h - 66, 236, 66, tr("Дальше"), "main", P.close, { name = "tour-close" })
end

local function draw(P: any)
	local now = Cup.now
	if not now then
		P.tick(P.close)
		return
	end
	local tour = now.tour
	if tour.state == "sign" then
		sign(P, tour)
	elseif tour.state == "done" then
		done(P, now)
	elseif tour.state == "fight" and now.size then
		P.title(tr(tour.rule or ""))
		Bracket.draw(P, now)
	else
		Ui.text(P.f, 0, 0, P.w, P.h - 40, tr("Никто не записался. Следующий турнир через круг."), 26, C.text, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local was = Cup.sign()
	P.tick(function()
		if Cup.now ~= now then
			P.close()
		elseif Cup.sign() ~= was then
			was = Cup.sign()
			P.redraw()
		end
	end)
end

return { title = "Турнир", draw = draw, keep = true }
