--!strict
-- Созвать общий раунд: какая тема, с кем, одна кнопка; список тем для владельца «Своей темы». Рисует страницу Pages/Round, пока раунда нет.
local Portrait = require("./Portrait")
local Round = require("./Round")
local State = require("./State")
local Themes = require("@game/ReplicatedStorage/Shared/data/Themes")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C

local function chosen(): Themes.Theme?
	for _, t in Themes.list do
		if t.key == Round.key then
			return t
		end
	end
	return nil
end

local function themes(P: any)
	P.title(tr("Выбери тему"))
	local cols, gap, h = if P.w > 1100 then 3 else 2, 10, 62
	local w = (P.w - 12 - gap * (cols - 1)) / cols
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Size = UDim2.fromOffset(P.w, P.h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, math.ceil(#Themes.list / cols) * (h + gap)), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	for i, t in Themes.list do
		local on = t.key == Round.key
		local b = Ui.button(list, (i - 1) % cols * (w + gap), (i - 1) // cols * (h + gap), w, h, "", "plain", function()
			Round.key = t.key
			P.open("round")
		end, { name = "theme-" .. t.key, paint = if on then "yellow" else "white" })
		Ui.text(b:FindFirstChild("Cap") :: Frame, 16, 0, w - 28, h - 4, tr(t.text), if Ui.lines(tr(t.text), 22, "bold", w - 34) > 2 or Ui.lines(tr(t.text), 22, "bold", w - 34) * 28 > h - 4 then 20 else 22, C.ink, "bold", { TextWrapped = true })
	end
end

-- Чем занять карточку темы: бойцы прошлого раунда, а если его не было — темы, которые могут выпасть.
local function preview(f: Frame, y: number, w: number, h: number, theme: Themes.Theme?)
	local past = Round.past
	if past and not theme and h >= 118 then
		local said = tr("В прошлый раз: {t}", { t = tr(past.text) })
		Ui.text(f, 18, y, w - 36, 26, said, Ui.fit(said, w - 40, 22, "bold", 20), C.ink, "bold", { Name = "Nick" })
		local n = math.min(if w > 640 then 3 else 2, #past.fighters)
		local cw = (w - 36 - (n - 1) * 8) / n
		for i = 1, n do
			local x = past.fighters[i]
			local hole = Ui.frame(f, 18 + (i - 1) * (cw + 8), y + 32, cw, h - 34, C.light, 2, { Name = "Past", ClipsDescendants = true })
			local side = math.min(h - 34, cw * 0.44)
			Portrait.prompt(hole, x.p, x.ai, 0, 0, side, h - 34, { bright = true, face = (x :: any).face })
			Ui.text(hole, side + 4, 4, cw - side - 12, h - 42, x.p, 20, C.ink, "mono", { Name = "Nick", TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		return
	end
	local texts = {}
	if theme then
		for _, p in theme.prompts do -- чем на неё отвечают
			table.insert(texts, p[if State.lang == "ru" then 1 else 2])
		end
	else
		local from = math.floor(State.now() / 180) * 7
		for i = 1, #Themes.list do
			table.insert(texts, tr(Themes.list[(from + i * 5) % #Themes.list + 1].text))
		end
	end
	local style: Ui.Style = if theme then "mono" else "bold"
	for row = 1, math.floor((h + 6) / 44) do
		local x = 18
		local at = 1
		while at <= #texts do -- в строку встаёт следующая тема, которая ещё помещается
			local cw = Ui.measure(texts[at], 20, style) + 32
			if x + cw <= w - 18 then
				local chip = Ui.board(f, x, y + (row - 1) * 44, cw, 40, "white", { name = "Chip", shape = "strip", tilt = ({ -0.8, 0.7, 1 })[(at + row) % 3 + 1] })
				Ui.text(chip, 16, 0, cw - 26, 36, table.remove(texts, at) :: string, 20, C.ink, style)
				x += cw + 8
			else
				at += 1
			end
		end
	end
end

local function plan(P: any)
	local me = State.me
	local can, why, at = Round.may()
	local n = (Round.slot() or { n = 2 }).n
	local own = ((me.credits or {}).theme or 0) > 0
	local good = (me.goods or {}).theme
	local theme = if own then chosen() else nil
	local rw = 316
	local lw = P.w - rw - 16
	-- слева тема
	local f = Ui.sticker(P.f, 0, 0, lw, P.h, 0, "yellow")
	local foot = if own or good then 76 else 8
	Ui.text(f, 18, 10, lw - 36, 28, tr("Тема"), 20, C.ink, "bold")
	local big = if theme then tr(theme.text) else tr("Тема выпадет случайно")
	local size = if lw > 640 then 50 elseif P.h < 300 then 32 else 38
	local high = math.min(P.h - 48 - foot, math.ceil(Ui.lines(big, size, "black", lw - 40) * size * 1.28) + 6)
	Ui.story(f, 18, 40, lw - 32, high, big, size, C.ink, "black").Name = "Theme"
	preview(f, 52 + high, lw, P.h - foot - 60 - high, theme)
	if own then
		Ui.button(f, 12, P.h - 74, math.min(lw - 24, 300), 60, if theme then tr("Другая тема") else tr("Выбрать тему"), "plain", function()
			P.open("round", "themes")
		end, { name = "round-theme", icon = "pen" })
	elseif good then
		Ui.button(f, 12, P.h - 74, math.min(lw - 24, 300), 60, `{tr("Своя тема")}  \u{E002}{good.price}`, "plain", function()
			State.go("shop", "theme")
		end, { name = "round-theme" })
	end
	-- справа с кем и кнопка
	local x = lw + 16
	local brawl = Round.mode == "brawl"
	for i, m in { { "pairs", tr("Пары") }, { "brawl", Round.brawl() } } do
		Ui.button(P.f, x + (i - 1) * (rw / 2 + 4), 0, rw / 2 - 4, 60, m[2], "plain", function()
			Round.mode = m[1]
			P.redraw()
		end, { name = "mode-" .. m[1], paint = if (m[1] == "brawl") == brawl then "green" else "white" })
	end
	if can then
		local about = if n < 2 then tr("Сейчас здесь только ты. Соперники: записи и боты.") elseif brawl then tr("Все на одном ринге, две команды. 25 секунд на промпт.") else tr("Бои один на один. 25 секунд на промпт, потом голоса.")
		Ui.text(P.f, x, 72, rw, 76, about, 20, C.text, "body", { TextWrapped = true, Name = "About", TextYAlignment = Enum.TextYAlignment.Top })
	else
		Ui.text(P.f, x, 72, rw, 52, tr(why :: string), 20, C.text, "bold", { TextWrapped = true, Name = "Why", TextYAlignment = Enum.TextYAlignment.Top })
		if at then
			local below = if Ui.measure(tr(why :: string), 20, "bold") > rw - 4 then 54 else 28
			local time = Ui.text(P.f, x, 72 + below, rw, 44, "", 36, C.text, "black", { Name = "Time" })
			P.tick(function()
				time.Text = Ui.clock(at - State.now())
			end)
		end
	end
	local text = if n < 2 then tr("Сыграть с записями") else tr("Созвать раунд")
	Ui.button(P.f, x, P.h - 72, rw, 72, text, "main", function()
		if can then
			Round.start()
		end
	end, { name = "round-call", icon = "pen", size = Ui.fit(text, rw - 84, 30, "black", 20), off = not can, under = can })
end

return function(P: any)
	if P.arg == "themes" and ((State.me.credits or {}).theme or 0) > 0 then
		themes(P)
	else
		plan(P)
	end
	local function sign(): string
		local can, why = Round.may()
		local call = Round.slot() or {}
		return `{can}{why}{call.n}{call.at}{(State.me.credits or {}).theme}`
	end
	local was = sign()
	P.tick(function()
		if Round.now or sign() ~= was then -- раунд начался или стало можно
			was = sign()
			P.redraw()
		end
	end)
end
