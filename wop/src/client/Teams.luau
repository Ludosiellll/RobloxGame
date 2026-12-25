--!strict
-- Свалка на странице раунда: две команды при наборе и итог с лучшим моментом. Сам бой рисует показ боя.
local Portrait = require("./Portrait")
local Round = require("./Round")
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local SEATS = 4 -- мест в команде
type Man = { nick: string, mine: boolean, quiet: boolean }
local Teams = {}

local function title(k: number, own: number?, ai: string?): string
	if own then
		return tr(if k == own then "Твоя команда" else "Против вас")
	elseif ai then
		return State.named(ai)
	end
	return tr("Команда {n}", { n = k })
end
local function seat(f: Instance, x: number, y: number, w: number, h: number, m: Man?, free: string)
	local s = Ui.frame(f, x, y, w, h, if m and m.mine then State.color() else C.plate2, 5, { Name = "Seat", BackgroundTransparency = if m then 0 else 0.6 })
	Ui.text(s, 10, 0, w - 16, h, if m then m.nick else free, 20, if not m then C.dim elseif m.mine then C.ink else C.text, "bold", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = if m and m.quiet then 0.45 else 0 })
end
-- Столбец команды: название и четыре места
local function column(P: any, x: number, y: number, w: number, row: number, name: string, main: boolean, men: { Man }, free: string)
	local f = Ui.frame(P.f, x, y, w, 34 + SEATS * row, nil, nil, { Name = "Team" })
	Ui.text(f, 2, 0, w - 4, 30, name, Ui.fit(name, w - 6, 22, "black", 20), if main then State.color() else C.text, "black")
	for i = 1, SEATS do
		seat(f, 0, 34 + (i - 1) * row, w, row - 4, men[i], free)
	end
end
-- Две команды рядом, своя слева
local function both(P: any, x: number, y: number, w: number, row: number, men: { { Man } }, own: number?, ai: (number) -> string?, free: string)
	local cw = (w - 10) / 2
	for at = 1, 2 do
		local k = if own == 2 then 3 - at else at
		column(P, x + (at - 1) * (cw + 10), y, cw, row, title(k, own, ai(k)), k == own, men[k], free)
	end
end

-- Набор и письмо: кто за кого. Команды сервер делит к началу письма, до того — один список на восемь мест.
function Teams.sign(P: any, v: any, x: number, y: number, w: number, h: number)
	local side: { number }? = v.side
	local all: { Man } = {}
	local men: { { Man } } = { {}, {} }
	local own: number? = nil
	for i, nick in v.names do
		local m = { nick = nick, mine = v.users[i] == State.user, quiet = v.state == "write" and not table.find(v.ready or {}, v.users[i]) }
		table.insert(all, m)
		if side then
			own = if m.mine then side[i] else own
			table.insert(men[side[i]] or men[1], m)
		end
	end
	if side then
		both(P, x, y, w, math.clamp((h - 34) / SEATS, 28, 48), men, own, function(k)
			local a = (v.teams or {})[k]
			return a and a.ai
		end, tr(if v.state == "write" then "бот" else "свободно")) -- письмо началось: пустые места займут боты
		return
	end
	for _, l in v.later or {} do -- записались из боя, ещё не пришли
		table.insert(all, { nick = l.nick, mine = l.user == State.user, quiet = true })
	end
	local cw, row = (w - 10) / 2, math.clamp(h / SEATS, 28, 48)
	for i = 1, SEATS * 2 do
		seat(P.f, x + (i - 1) % 2 * (cw + 10), y + (i - 1) // 2 * row, cw, row - 4, all[i], tr("свободно"))
	end
end

-- Угол итога: следующий раунд. Можно созвать — кнопка, рано — сказано когда. Возвращает, сколько места занял.
function Teams.next(P: any): number
	local can, _, at = Round.may()
	if can then
		local text = tr("Следующий раунд")
		local w = Ui.measure(text, 22, "black") + 76
		Ui.button(P.f, P.w - w, 0, w, 60, text, "main", function()
			Round.mode = if Round.now and Round.now.kind == "brawl" then "brawl" else "pairs"
			Round.plan()
		end, { name = "round-next", icon = "pen", size = 22 })
		return w
	end
	Ui.button(P.f, P.w - 130, 0, 130, 60, tr("Дальше"), "main", P.close, { name = "round-close" })
	if not at then
		return 130
	end
	local text = tr("Новый раунд через")
	local w = Ui.measure(text, 20, "bold") + 8
	Ui.text(P.f, P.w - 144 - w, 0, w, 28, text, 20, C.dim, "bold", Ui.RIGHT).Name = "Next"
	local time = Ui.text(P.f, P.w - 144 - w, 28, w, 32, "", 26, C.text, "black", Ui.RIGHT)
	P.tick(function()
		time.Text = Ui.clock(at - State.now())
	end)
	return w + 144
end

-- Чем запомнился бой: сервер прислал момент, а если нет — кто больше снёс.
local function hero(v: any): (any, string)
	local m = v.moment
	if m and v.fighters[m.i] then
		return v.fighters[m.i], if State.lang == "ru" then m.ru else m.en
	end
	local best = nil :: any
	for _, x in v.fighters do
		if not best or (x.dealt or 0) > (best.dealt or 0) then
			best = x
		end
	end
	return best, tr("Ударил сильнее всех")
end
function Teams.done(P: any, v: any)
	local own: number? = nil
	for _, x in v.fighters do
		own = if x.user == State.user and not x.kind then x.team else own
	end
	local room = P.w - Teams.next(P) - 12
	local head = if own then tr(if own == v.win then "Твоя команда победила" else "Твоя команда проиграла") elseif v.ai then tr("Победа: {name}", { name = State.named(v.ai) }) else tr("Победила команда {n}", { n = v.win })
	local size = if Ui.measure(head, 26, "black") > room then 20 else 26
	Ui.text(P.f, 0, 0, room, 60, head, size, if own == v.win then State.color() else C.text, "black", { TextWrapped = true })
	-- слева лучший момент
	local y, h = 72, P.h - 72
	local rw = math.clamp(P.w * 0.46, 280, 560)
	local lw = P.w - rw - 16
	local x, text = hero(v)
	if x then
		local f = Ui.sticker(P.f, 0, y, lw, h, 0)
		f.Name = "Moment"
		local big = if lw > 560 then 30 else 20
		local lines = Ui.lines(text, big, "black", lw - 28)
		local foot = lines * math.ceil(big * 1.2) + 34
		local ph = h - foot - 12
		local hole = Ui.frame(f, 6, 6, lw - 12, ph, State.deep(x.ai), 5, { ClipsDescendants = true })
		Portrait.prompt(hole, x.p, x.ai, 0, 0, lw - 12, ph, { bright = true, face = (x :: any).face } :: any)
		Ui.text(f, 14, ph + 10, lw - 24, foot - 30, text, big, C.ink, "black", { TextWrapped = true, Name = "Say" })
		Ui.text(f, 14, h - 32, lw - 24, 26, x.p, 20, C.soft, "mono", { Name = "Nick", TextTruncate = Enum.TextTruncate.AtEnd })
	end
	-- справа обе команды: упавшие тише
	local men: { { Man } } = { {}, {} }
	for _, m in v.fighters do
		local mine = m.user == State.user and not m.kind
		table.insert(men[m.team], { nick = if mine then tr("Ты") else m.nick, mine = mine, quiet = m.down == true })
	end
	both(P, lw + 16, y, rw, math.clamp((h - 34) / SEATS, 28, 56), men, own, function(k)
		return if k == v.win then v.ai else nil
	end, "")
end

return Teams
