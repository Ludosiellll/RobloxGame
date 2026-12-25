--!strict
-- Общий раунд: набор (тема, кто записался), тема над полем промпта, ожидание боёв, трое лучших с одним голосом, итог. Данные — Round.
local Plan = require("../Plan")
local Portrait = require("../Portrait")
local Round = require("../Round")
local State = require("../State")
local Style = require("../Style")
local Teams = require("../Teams")
local Themes = require("@game/ReplicatedStorage/Shared/data/Themes")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

-- Тема на белой карточке и что под неё подходит.
local function theme(P: any, v: any, w: number, h: number): Frame
	local f = Ui.sticker(P.f, 0, 0, w, h, 0, "yellow")
	f.Name = "ThemeCard"
	local t = Themes.list[v.n]
	local hint = if t then Themes.hint(t, State.lang) else nil
	local text = if hint then tr("Засчитаем: {list}", { list = hint }) else nil
	local lines = if text then Ui.lines(text, 20, "bold", w - 40) else 0
	local foot = lines * 26 + (if text then 14 else 8)
	local big = tr(v.text)
	local size = if h > 220 then 50 else 38
	while size > 20 and Ui.lines(big, size, "black", w - 44) * size * 1.28 > h - foot - 14 do
		size -= 2
	end
	Ui.text(f, 18, 8, w - 32, h - foot - 12, big, size, C.ink, "black", { TextWrapped = true, Name = "Theme" })
	if text then
		Ui.text(f, 18, h - foot - 2, w - 34, lines * 26 + 4, text, 20, C.ink, "bold", { TextWrapped = true, Name = "Hint" })
	end
	return f
end
local function clock(P: any, x: number, y: number, w: number, till: number)
	Ui.toy(P.f, x - 4, y - 2, 46, "clock")
	local time = Ui.text(P.f, x + 48, y, w - 48, 44, "", 36, C.text, "black", { Name = "Time" })
	P.tick(function()
		time.Text = Ui.clock(till - State.now())
	end)
end

local function sign(P: any, v: any)
	local brawl = v.kind == "brawl"
	local rw = if brawl then math.clamp(P.w * 0.5, 316, 520) else 316
	local lw = P.w - rw - 16
	local x = lw + 16
	theme(P, v, lw, P.h)
	clock(P, x, 0, rw, v.till)
	if brawl then
		Teams.sign(P, v, x, 48, rw, P.h - 72 - 48 - 8)
	end
	-- кто записался: в два столбца, себя видно цветом
	local cw = (rw - 8) / 2
	local names = table.clone(v.names or {})
	local came = #names
	for _, l in v.later or {} do -- записались из боя, ещё не пришли: тише остальных
		table.insert(names, l.nick)
	end
	local rows = math.floor((P.h - 72 - 60 - (if v.by then 30 else 0)) / 32)
	for i = 1, if brawl then 0 else math.min(#names, rows * 2) do
		local mine = v.users[i] == State.user
		local f = Ui.board(P.f, x + (i - 1) % 2 * (cw + 8), 52 + (i - 1) // 2 * 32, cw, 32, if mine then "green" elseif i > came then "off" else "white", { name = "Who", shape = "strip" })
		Ui.text(f, 12, 0, cw - 20, 28, names[i], 20, C.ink, "bold", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd })
	end
	if #names == 0 and not brawl then
		Ui.text(P.f, x, 52, rw, 76, tr("Тема одна на всех. Самого смешного выбираем голосами."), 22, C.text, "bold", { TextWrapped = true })
	end
	if v.by and not brawl then
		Ui.text(P.f, x, P.h - 104, rw, 26, tr(if v.own then "Созвал и выбрал тему: {n}" else "Созвал: {n}", { n = v.by }), 20, C.text, "bold", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd })
	end
	if Round.joined() then
		Ui.button(P.f, x, P.h - 72, rw, 72, tr("Передумал"), "plain", function()
			State.go("leave")
			P.close()
		end, { name = "round-leave" })
	else
		Ui.button(P.f, x, P.h - 72, rw, 72, tr("Участвовать"), "main", Round.join, { name = "round-join", icon = "pen", size = 32, under = true })
	end
end

-- Точки: сколько из записавшихся уже сдали.
local function dots(P: any, v: any, x: number, y: number)
	for i, user in v.users do
		local on = table.find(v.ready or {}, user) ~= nil
		Ui.make("UIStroke", Ui.frame(P.f, x + (i - 1) * 26, y, 16, 16, if on then C.blue else C.light, 8, { Name = "Dot" }), { Color = C.ink, Thickness = 2 })
	end
end
local function write(P: any, v: any)
	local _, H = Ui.size()
	local typing = Round.joined() and not Round.ready()
	-- поле промпта стоит снизу поверх страницы: тема занимает всё, что выше
	if v.kind == "brawl" and not typing then -- сдал: видно, с кем в команде и кто ещё пишет
		local rw = math.clamp(P.w * 0.5, 316, 520)
		theme(P, v, P.w - rw - 16, P.h - 52)
		clock(P, 0, P.h - 44, 130, v.till)
		Teams.sign(P, v, P.w - rw, 0, rw, P.h - 40)
		Ui.text(P.f, P.w - rw, P.h - 32, rw, 30, tr(if v.more then "Кто-то доигрывает бой, подождём" else "Ждём остальных"), 20, C.text, "bold")
		return
	end
	local h = if typing then math.min(P.h, H - 206 - P.f.Position.Y.Offset) else P.h - 110
	theme(P, v, P.w, math.min(h, 240))
	if typing then
		return
	end
	local y = math.min(h, 240) + 14
	if Round.sent ~= "" and Round.joined() then
		local size = Ui.fit(Round.sent, P.w / 2 - 40, 26, "mono", 20)
		local w = math.min(P.w - 260, Ui.measure(Round.sent, size, "mono") + 32)
		local s = Ui.sticker(P.f, 0, y, w, 50, -0.6)
		Ui.text(s, 14, 0, w - 24, 48, Round.sent, size, C.ink, "mono", { TextTruncate = Enum.TextTruncate.AtEnd, Name = "Nick" })
	end
	clock(P, P.w - 130, y, 130, v.till)
	Ui.text(P.f, 0, P.h - 34, P.w - 220, 30, tr(if v.more then "Кто-то доигрывает бой, подождём" else "Ждём остальных"), 20, C.text, "bold")
	dots(P, v, P.w - #v.users * 26, P.h - 28)
end

-- Свой бой кончился, чужие идут: пары строками, победители цветом.
local function fight(P: any, v: any)
	local pairs_ = v.pairs or {}
	Ui.text(P.f, 4, 0, P.w - 144, 40, tr("Бои ещё идут. Потом выберем самого смешного."), 22, C.text, "bold", { TextWrapped = true })
	clock(P, P.w - 130, -2, 130, v.till)
	local h = math.min(66, (P.h - 56) / math.max(1, #pairs_) - 8)
	for i, p in pairs_ do
		local y = 52 + (i - 1) * (h + 8)
		local f = Ui.frame(P.f, 0, y, P.w, h)
		local half = P.w / 2
		for k = 1, 2 do
			local won = p.win == k
			local x = if k == 1 then 0 else half
			local side = Ui.board(f, x + (if k == 1 then 0 else 22), 0, half - 22, h, if won then "green" elseif p.win then "off" else "white", { name = "Side" })
			Ui.text(side, 18, 0, half - 90, h - 4, if k == 1 then p.a else p.b, 24, if p.win and not won then C.quiet else C.ink, "bold", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd })
			if won then
				Ui.mark(side, half - 66, h / 2 - 19, 38, 34, "tick", C.ink)
			end
		end
		if not p.win then
			Ui.toy(f, half - 21, h / 2 - 22, 42, "glove")
		end
	end
end

local function badge(hole: Frame, y: number, text: string, name: string, main: boolean)
	local w = Ui.measure(text, 20, "black") + 30
	local b = Ui.board(hole, 6, y - 2, w, 36, if main then "main" else "yellow", { name = name })
	b.ZIndex = 3
	Ui.text(b, 14, 0, w - 20, 32, text, 20, C.ink, "black", { ZIndex = 3 })
end
local function votes(n: number): string
	return tr(if n == 1 then "{n} голос" elseif n > 1 and n < 5 then "{n} голоса" else "{n} голосов", { n = n })
end
local function trio(P: any, v: any)
	local done = v.state == "done"
	local head = if done then 66 else 44
	Ui.text(P.f, 4, 0, P.w - 244, 38, if done then tr("Итог раунда") elseif Round.mine then tr("Голос принят. Считаем.") else tr("Кто самый смешной?"), 26, C.text, "black")
	if done then
		Teams.next(P)
	else
		clock(P, P.w - 124, -4, 124, v.till)
	end
	-- трое лучших; самый смешной не из них — встаёт на третье место
	local list = table.clone(v.top or {}) :: { number }
	if done and v.funny and not table.find(list, v.funny) then
		list[math.max(1, #list)] = v.funny
	end
	local gap = 12
	local tall = P.h - head
	local w = math.min(400, (P.w - gap * 2) / 3)
	local left = (P.w - w * #list - gap * (#list - 1)) / 2
	for at, i in list do
		local x = v.fighters[i]
		if not x then
			continue
		end
		local mine = x.user == State.user and not x.kind
		local x0 = left + (at - 1) * (w + gap)
		local f = Ui.sticker(P.f, x0, head, w, tall, 0)
		-- длинный промпт — в две-три строки, остальное уходит в портрет
		local lines = math.min(3, (Ui.lines(x.p, 20, "mono", w - 32)))
		local foot = if done then 38 else 72
		local ph = tall - foot - lines * 26 - 36
		local hole = Ui.frame(f, 8, 8, w - 16, ph - 4, ({ C.shelf, C.paper, Style.paint.green })[at], 2, { ClipsDescendants = true })
		-- метки не лежат на бойце: ему остаётся место между ними
		local funny, best = done and i == v.funny, done and i == 1
		local up, down = if funny or best then 38 else 0, if funny and best then 38 else 0
		Portrait.prompt(hole, x.p, x.ai, 0, up, w - 16, ph - 4 - up - down, { bright = true, face = (x :: any).face })
		if funny then
			badge(hole, 6, tr("Самый смешной"), "Funny", true)
		end
		if best then
			badge(hole, if funny then ph - 38 else 6, tr("Лучший боец"), "Best", false)
		end
		Ui.text(f, 14, ph + 7, w - 26, lines * 26 + 2, x.p, 20, C.ink, "mono", { TextWrapped = true, Name = "Nick" })
		local who = if mine then tr("твой боец") elseif x.kind == "ghost" then `{x.nick}, {tr("запись")}` elseif x.kind == "bot" then `{x.nick}, {tr("бот")}` else x.nick
		Ui.text(f, 14, ph + 9 + lines * 26, w - 26, 24, who, 20, C.soft, "body", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd })
		if done then
			Ui.text(f, 14, tall - 40, w - 26, 30, votes(x.votes or 0), 24, C.ink, "black", { Name = "Votes" })
		elseif Round.mine == i then
			local b = Ui.board(f, 10, tall - 72, w - 20, 60, "green", { name = "Mine" })
			Ui.text(b, 0, 0, w - 20, 56, tr("Твой голос"), 22, C.ink, "black", Ui.MIDDLE)
		elseif not Round.mine and not mine then
			Ui.button(f, 10, tall - 72, w - 20, 60, tr("Этот смешнее"), "plain", function()
				Round.vote(i)
				P.redraw()
			end, { name = `vote-{i}`, size = 24, tilt = 0, paint = "main" })
		end
		if not Round.mine and not done then
			Ui.rise(f, 24, (at - 1) * 0.06)
		end
	end
end

local function draw(P: any)
	local v = Round.now
	if not v then
		Plan(P)
		return
	end
	if v.state == "vote" or v.state == "done" then
		P.title(tr(v.text))
		if v.kind == "brawl" then
			Teams.done(P, v)
		else
			trio(P, v)
		end
	elseif v.state == "write" then
		write(P, v)
	elseif v.state == "fight" then
		P.title(tr(v.text))
		fight(P, v)
	elseif v.state == "sign" then
		sign(P, v)
	else
		Ui.text(P.f, 0, 0, P.w, P.h - 40, tr("Никто не зашёл. Следующий раунд через круг."), 26, C.text, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local was = Round.sign()
	P.tick(function()
		if Round.now == nil then
			P.close()
		elseif Round.sign() ~= was then
			was = Round.sign()
			P.redraw()
		end
	end)
end

return { title = "Общий раунд", draw = draw }
