--!strict
-- Замах врага крупно у его головы, под словами тает черта времени. Внизу три таблички: Бей, Закройся, Обойди.
-- На каждой написано, что она бьёт. Первые бои светится верный ответ на замах врага; цена и множители приходят позже (Lesson).
local Choice = require("./Choice")
local Duel = require("./Duel")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight") :: any
local Lesson = require("./Lesson")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers")
local State = require("../State")
local Style = require("../Style")
local Tape = require("./Tape")
local Tell = require("./Tell")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Ui = require("../Ui")
local Words = require("./Words")

type D = Duel.Duel
local Orders = {}
local C = Ui.C
local tr = State.tr
Orders.icon = { hit = "fight", guard = "guard", dodge = "dodge" } :: { [string]: string }
Orders.name = { hit = "Бей", guard = "Закройся", dodge = "Обойди" } :: { [string]: string }
local PAINT: { [string]: string } = { hit = "orange", guard = "blue", dodge = "green" }
local WILL: { [string]: string } = { hit = "сейчас ударит", guard = "закроется", dodge = "обойдёт" }
local RULE: { [string]: string } = { hit = "бьёт Обойди", guard = "гасит Бей", dodge = "проходит Закройся" }
local LIST = { "hit", "guard", "dodge" }

type Badge = { box: Frame, who: number, set: ((number) -> ())?, shown: number } -- set: черта времени
local badges: { Badge } = {}
local winks: { Badge } = {} -- «подмигнул»: значок приметы до окна, на его место встаёт замах
local HINTS = 2 -- столько раз за всю игру объясняем примету
local taught = 0 -- сколько раз сказали в этом сеансе: ответ сервера (me.cues) мог ещё не дойти
local buttons: { [string]: TextButton } = {}
local chosen: string? = nil
local alive = false -- выбран свой замах: две другие кнопки ещё живы, одно нажатие меняет приказ за волю
local tape: Frame? = nil -- прошлые стычки соперника
local shaky: { b: TextButton, at: UDim2, t: number }? = nil -- качается нажатая не та кнопка
local guide: { cap: Frame, arrow: ImageLabel, x: number, color: Color3, t: number }? = nil -- ведём к верной
local N = 22

-- order nil: замах спрятан сбоем
local function badge(root: Frame, d: D, who: number, order: string?, small: boolean): Badge
	local high = if small then 50 else 64
	local text = if order then tr(WILL[order]) else tr("замах скрыт")
	local font = if small then 16 else 24
	local w = high + 18 + Ui.measure(text, font, "black")
	local f = Ui.board(root, 0, 0, w, high, "orange", { name = "Intent", tilt = -1.4 })
	f.AnchorPoint = Vector2.new(0.5, 1)
	if order then
		Ui.toy(f, 3, 1, high - 6, Style.toy[Orders.icon[order]])
	else
		Ui.text(f, 0, 0, high, high - 6, "?", high * 0.6, C.red, "black", Ui.MIDDLE)
	end
	Ui.text(f, high + 2, 0, w - high - 12, high - 14, text, font, C.text, "black")
	-- сколько ещё думать: черта под словами тает
	local set = Ui.bar(f, high + 2, high - 15, w - high - 18, 6, C.red)
	Ui.pop(f, 0.6)
	return { box = f, who = who, set = set, shown = N }
end

local function draw(root: Frame, d: D, b: Types.Beat, W: number, H: number)
	local me = d.mine :: number
	local mine = d.F.tell[me]
	local will = d.hud[me].will
	local star = d.F.who[me].star
	local look = Lesson.at(State.me.fights)
	local answer = if look.light then Fight.read(d.F, me) else nil
	local moves = d.F.who[me].f.moves
	local open: { string } = {}
	for _, o in LIST do
		if d.m.teach == nil or (d.m.teach :: any)[o] then
			table.insert(open, o)
		end
	end
	local gap = 10
	local w = math.min(262, (W - 24 - gap * 2) / 3)
	local h = 84
	local x = (W - w * #open - gap * (#open - 1)) / 2
	for i, o in open do
		local lit = o == answer
		local cost, spends = nil :: string?, false
		if o == mine then
			cost = if look.mult then tr("сильнее") else nil
		elseif look.will and will > 0 then
			cost = tr("тратит")
			spends = true
		elseif look.mult then
			cost = tr("слабее")
		end
		local key = o
		-- под приказом одна строка: чем ударит. Новичку там же правило, а если вместе не влезли — только правило. Открыты не все приказы — только правило
		local rule, name = tr(RULE[o]), if State.lang == "en" then moves[o].en else moves[o].name
		local both = `{name} · {rule}`
		local sub = if not look.light then name elseif #open == #LIST and Ui.measure(both, 16) <= w - 60 then both else rule
		local button = Ui.button(root, x + (i - 1) * (w + gap), H - h - 12, w, h, tr(Orders.name[o]), if lit then "main" else "plain", function()
			Orders.press(d, key)
		end, { icon = Orders.icon[o], size = 36, sub = sub, name = "order-" .. o, paint = if answer then "white" else PAINT[o], tilt = ({ -1.4, 0.8, -0.7 })[i] })
		if look.mult and o == star then
			Ui.toy(button, w - 30, -12, 38, "star", 10)
		end
		if cost then -- ярлычок над табличкой: свой замах сильнее, чужой тратит синюю точку воли — такую же, как под полосой
			local cw = Ui.measure(cost, 20, "bold")
			local tw = cw + 28 + (if spends then 22 else 0)
			local tag = Ui.board(button, (w - tw) / 2, -36, tw, 36, if o == mine then "gold" else "white", { name = "Cost", tilt = if o == mine then -2 else 1 })
			Ui.text(tag, 14, 0, cw + 4, 32, cost, 20, C.text, "bold")
			if spends then
				Ui.make("UIStroke", Ui.frame(tag, tw - 32, 9, 14, 14, C.blue, 7, { Name = "Drop" }), { Color = C.ink, Thickness = 2 })
			end
		end
		Ui.rise(button, 60, (i - 1) * 0.03)
		buttons[o] = button
	end
	if #open == #LIST then -- между ярлычками второй и третьей кнопки
		local mid = x + w * 1.5 + gap
		tape = Tape.show(root, d, mid + 58, mid + w + gap - 58, H - h - 12 - 33)
	end
end

-- пригасить или вернуть надписи кнопки
local function fade(b: TextButton, k: number)
	for _, x in b:GetDescendants() do
		if x:IsA("TextLabel") then
			x.TextTransparency = k
		elseif x:IsA("ImageLabel") then
			x.ImageTransparency = k
		end
	end
end

local function unlead()
	local g = guide
	if g then
		g.arrow:Destroy()
		Ui.paint(g.cap, g.color)
		guide = nil
	end
end
local function lead(dt: number)
	local s, g = shaky, guide
	if s then
		s.t += dt
		local k = math.max(0, 1 - s.t / 0.35)
		s.b.Position = s.at + UDim2.fromOffset(math.sin(s.t * 48) * 9 * k, 0)
	end
	if g then
		g.t += dt
		local k = 0.5 - 0.5 * math.cos(g.t * 7)
		Ui.paint(g.cap, g.color:Lerp(Color3.new(1, 1, 1), 0.1 + 0.4 * k))
		g.arrow.Position = UDim2.fromOffset(g.x, -66 + 12 * k)
	end
end

-- пригасить всё, кроме выбранной; живые кнопки только чуть тише
local function dim()
	for name, b in buttons do
		fade(b, if name == chosen then 0 elseif alive then 0.15 else 0.6)
	end
end

function Orders.press(d: D, o: string)
	if not buttons[o] or not Choice.can(d, o) or chosen and not alive then
		return
	end
	local must = Fight.must(d.F, d.mine) -- до отправки: ответ сервера сдвинет бой
	Orders.send(o)
	if must and must ~= o then -- первый бой: показываем верную сразу, ответа сервера не ждём
		Orders.no(o, must)
		return
	end
	chosen = o
	alive = Choice.free(d)
	unlead()
	Ui.pop(buttons[o], 1.12)
	dim()
end

-- Нажал не ту: она коротко качнулась, верная дышит светом, над ней стрелка. Жать можно снова.
function Orders.no(o: string, must: string)
	local wrong, right = buttons[o], buttons[must]
	if not wrong or not right or chosen == must then
		return
	end
	chosen = nil
	for _, b in buttons do
		fade(b, 0)
	end
	if not shaky or shaky.b ~= wrong or shaky.t > 0.45 then -- сервер подтвердил то, что уже показали
		if shaky then
			shaky.b.Position = shaky.at
		end
		shaky = { b = wrong, at = wrong.Position, t = 0 }
		State.play("tick", 0.8, 0.7)
	end
	if not guide then
		local color = Style.paint.main
		local arrow = Ui.mark(right, right.Size.X.Offset / 2 - 32, -62, 64, 56, "down", C.gold, { Name = "Must" })
		local cap = right:FindFirstChild("Cap") :: Frame
		Ui.paint(cap, color)
		guide = { cap = cap, arrow = arrow, x = right.Size.X.Offset / 2 - 32, color = color, t = 0 }
	end
end
Orders.send = function(_o: string) end -- ставит FightUi

function Orders.show(root: Frame, d: D, b: Types.Beat, W: number, H: number)
	Orders.clear()
	for i, t in b.tells do
		if i ~= d.mine and not d.A[i].gone then
			table.insert(badges, badge(root, d, i, t.order, d.mine == nil))
		end
	end
	if d.mine then
		draw(root, d, b, W, H)
	end
end
-- Враг, похоже, врёт. Обычный обман: тёмный значок, один глаз закрыт. В час привычки (Tell.kind): светлый, оба глаза открыты и бегают врозь.
-- Верную кнопку не подсвечиваем: примета бывает и у честного замаха. Первые два раза за игру поможет строка (FightUi)
function Orders.cue(root: Frame, d: D, who: number)
	local two = Tell.kind(d.F, who) == "two"
	local back, ink = if two then C.light else C.ink, if two then C.ink else C.light
	local w = if two then 84 else 64
	local f = Ui.frame(root, 0, 0, w, 44, back, 22, { Name = "Cue", BackgroundTransparency = 0.06, AnchorPoint = Vector2.new(0.5, 1) })
	f:SetAttribute("kind", if two then "two" else "one")
	if two then
		for i, x in { 16, 46 } do
			local eye = Ui.frame(f, x, 11, 22, 22, ink, 11)
			Ui.frame(eye, if i == 1 then 1 else 12, 6, 9, 9, back, 5)
		end
	else
		local eye = Ui.frame(f, 14, 13, 18, 18, ink, 9)
		Ui.frame(eye, 7, 6, 8, 8, back, 4)
		Ui.frame(f, 38, 21, 16, 5, ink, 2)
	end
	Ui.pop(f, 0.5)
	table.insert(winks, { box = f, who = who, set = nil, shown = -1 })
	if d.beat and math.max(taught, State.me.cues or 0) < HINTS then
		taught = math.max(taught, State.me.cues or 0) + 1
		d.fx.read = { n = d.beat.n, two = two }
		State.go("cue") -- запомнит сервер: docs/SERVER.md
	end
end
function Orders.clear()
	for _, b in winks do
		b.box:Destroy()
	end
	table.clear(winks)
	for _, b in badges do
		b.box:Destroy()
	end
	table.clear(badges)
	for _, b in buttons do
		b:Destroy()
	end
	table.clear(buttons)
	if tape then
		tape:Destroy()
		tape = nil
	end
	chosen, alive, shaky, guide = nil, false, nil, nil
end
function Orders.open(): boolean
	return next(buttons) ~= nil and chosen == nil
end
-- примут ли ещё нажатие: первое или смену
function Orders.live(): boolean
	return Orders.open() or alive
end

-- left: доля оставшегося времени; from: левее этого x место занято
function Orders.step(d: D, left: number, W: number, H: number, from: number, dt: number)
	lead(dt)
	if alive and not Choice.free(d) then
		alive = false
		dim()
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local n = math.ceil(math.clamp(left, 0, 1) * N)
	for _, b in if winks[1] then winks else badges do
		local p = cam:WorldToScreenPoint(Duel.body(d, b.who, 1.12))
		local k = Ui.unit()
		local zero = (b.box.Parent :: Frame).AbsolutePosition -- вырез экрана сдвигает слой
		local half = b.box.Size.X.Offset / 2
		b.box.Position = UDim2.fromOffset(math.clamp((p.X - zero.X) / k, math.min(half + math.max(8, from), W - half - 8), W - half - 8), math.clamp((p.Y - zero.Y) / k, Words.top + 6 + b.box.Size.Y.Offset, H - 110))
		if b.set then
			b.set(math.clamp(left, 0, 1))
		end
		if b.shown >= 0 and n ~= b.shown then
			b.shown = n
			if n <= 6 and Orders.open() then
				State.play("tick", 1.2, 0.5)
			end
		end
	end
end

Orders.beats = Numbers.beats
return Orders
