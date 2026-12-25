--!strict
-- Замах врага крупно у его головы, вокруг значка тает кольцо времени. Внизу три кнопки: Бей, Закройся, Обойди.
-- На каждой написано, что она бьёт. Первые бои светится верный ответ на замах врага; цена и множители приходят позже (Lesson).
local Duel = require("./Duel")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight") :: any
local Lesson = require("./Lesson")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers")
local State = require("../State")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Ui = require("../Ui")
local Words = require("./Words")

type D = Duel.Duel
local Orders = {}
local C = Ui.C
local tr = State.tr
Orders.icon = { hit = "fight", guard = "guard", dodge = "next" } :: { [string]: string }
Orders.name = { hit = "Бей", guard = "Закройся", dodge = "Обойди" } :: { [string]: string }
local WILL: { [string]: string } = { hit = "сейчас ударит", guard = "закроется", dodge = "обойдёт" }
local RULE: { [string]: string } = { hit = "бьёт Обойди", guard = "гасит Бей", dodge = "проходит Закройся" }
local LIST = { "hit", "guard", "dodge" }

type Badge = { box: Frame, who: number, ticks: { Frame }, shown: number }
local badges: { Badge } = {}
local winks: { Badge } = {} -- «подмигнул»: значок приметы до окна, на его место встаёт замах
local HINTS = 2 -- столько раз за всю игру объясняем примету
local taught = 0 -- сколько раз сказали в этом сеансе: ответ сервера (me.cues) мог ещё не дойти
local buttons: { [string]: TextButton } = {}
local chosen: string? = nil
local shaky: { b: TextButton, at: UDim2, t: number }? = nil -- качается нажатая не та кнопка
local guide: { cap: Frame, arrow: ImageLabel, x: number, color: Color3, t: number }? = nil -- ведём к верной
local N = 22

-- order nil: замах спрятан сбоем
local function badge(root: Frame, d: D, who: number, order: string?, small: boolean): Badge
	local size = if small then 52 else 60
	local text = if order then tr(WILL[order]) else tr("замах скрыт")
	local font = if small then 16 else 21
	local w = size + 16 + Ui.measure(text, font, "black")
	local f = Ui.frame(root, 0, 0, w, size, C.plate, size / 2, { Name = "Intent", BackgroundTransparency = 0.06, AnchorPoint = Vector2.new(0.5, 1) })
	local ticks = {}
	for i = 1, N do
		local a = i / N * math.pi * 2
		local r = size / 2 - 6
		ticks[i] = Ui.frame(f, size / 2 + math.sin(a) * r, size / 2 - math.cos(a) * r, 3, 8, State.color((if who == 1 then d.m.a else d.m.b).ai), 1, { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = math.deg(a) })
	end
	local k = size * 0.42
	if order then
		Ui.icon(f, (size - k) / 2, (size - k) / 2, k, Orders.icon[order])
	else
		Ui.text(f, 0, 0, size, size, "?", k * 1.2, C.text, "black", Ui.MIDDLE)
	end
	Ui.text(f, size + 2, 0, w - size - 12, size, text, font, C.text, "black")
	Ui.pop(f, 0.6)
	return { box = f, who = who, ticks = ticks, shown = N }
end

-- число из правил, как его пишут на этом языке
local function times(k: number): string
	local s = tostring(k)
	return "×" .. if State.lang == "en" then s else (s:gsub("%.", ","))
end

local function draw(root: Frame, d: D, b: Types.Beat, W: number, H: number)
	local me = d.mine :: number
	local mine = d.F.tell[me]
	local will = d.hud[me].will
	local star = d.F.who[me].star
	local look = Lesson.at(State.me.fights)
	local answer = if look.light or d.fx.read == b.n then Fight.read(d.F, me) else nil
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
		local cost = nil :: string?
		if o == mine then
			cost = if look.mult then times(Numbers.tell) else nil
		elseif look.will and will > 0 then
			cost = tr("−1 воля")
		elseif look.mult then
			cost = times(Numbers.tired)
		end
		local key = o
		-- под приказом одна строка: чем ударит. Новичку там же правило, а если вместе не влезли — только правило
		local rule, name = tr(RULE[o]), if State.lang == "en" then moves[o].en else moves[o].name
		local both = `{name} · {rule}`
		local sub = if not look.light then name elseif Ui.measure(both, 16) <= w - 60 then both else rule
		local button = Ui.button(root, x + (i - 1) * (w + gap), H - h - 12, w, h, tr(Orders.name[o]), if lit then "main" else "plain", function()
			Orders.press(d, key)
		end, { icon = Orders.icon[o], size = 24, sub = sub, name = "order-" .. o })
		if look.mult and o == star then
			Ui.icon(button, w - 26, 6, 18, "star", if lit then C.ink else Color3.fromHex("#ffd23c"))
		end
		if cost then -- цена ярлычком над кнопкой: на самой кнопке только правило
			local tw = Ui.measure(cost, 17, "bold") + 20
			local tag = Ui.frame(button, w / 2, -5, tw, 28, C.plate, 14, { AnchorPoint = Vector2.new(0.5, 1), Name = "Cost" })
			Ui.text(tag, 0, 0, tw, 28, cost, 17, if o == mine then Color3.fromHex("#ffd23c") else C.text, "bold", Ui.MIDDLE)
		end
		Ui.rise(button, 60, (i - 1) * 0.03)
		buttons[o] = button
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
		g.cap.BackgroundColor3 = g.color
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
		g.cap.BackgroundColor3 = g.color:Lerp(Color3.new(1, 1, 1), 0.15 + 0.4 * k)
		g.arrow.Position = UDim2.fromOffset(g.x, -66 + 12 * k)
	end
end

function Orders.press(d: D, o: string)
	if chosen or not buttons[o] then
		return
	end
	local must = Fight.must(d.F, d.mine) -- до отправки: ответ сервера сдвинет бой
	Orders.send(o)
	if must and must ~= o then -- первый бой: показываем верную сразу, ответа сервера не ждём
		Orders.no(o, must)
		return
	end
	chosen = o
	unlead()
	for name, b in buttons do
		if name == o then
			Ui.pop(b, 1.12)
		else
			fade(b, 0.6)
		end
	end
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
		local color = State.color()
		local arrow = Ui.icon(right, right.Size.X.Offset / 2 - 27, -62, 54, "down", color)
		arrow.Name = "Must"
		local cap = right:FindFirstChild("Cap") :: Frame
		cap.BackgroundColor3 = color
		guide = { cap = cap, arrow = arrow, x = right.Size.X.Offset / 2 - 27, color = color, t = 0 }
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
-- враг выдал себя: два глаза, один закрыт. Первые два раза за игру ещё и загорится верная кнопка — та же, что он показывает
function Orders.cue(root: Frame, d: D, who: number)
	local f = Ui.frame(root, 0, 0, 64, 44, C.plate, 22, { Name = "Cue", BackgroundTransparency = 0.06, AnchorPoint = Vector2.new(0.5, 1) })
	local eye = Ui.frame(f, 14, 13, 18, 18, C.text, 9)
	Ui.frame(eye, 7, 6, 8, 8, C.plate, 4)
	Ui.frame(f, 38, 21, 16, 5, C.text, 2)
	Ui.pop(f, 0.5)
	table.insert(winks, { box = f, who = who, ticks = {} :: { Frame }, shown = -1 })
	if d.beat and math.max(taught, State.me.cues or 0) < HINTS then
		taught = math.max(taught, State.me.cues or 0) + 1
		d.fx.read = d.beat.n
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
	chosen, shaky, guide = nil, nil, nil
end
function Orders.open(): boolean
	return next(buttons) ~= nil and chosen == nil
end

-- left: доля оставшегося времени; from: левее этого x место занято
function Orders.step(d: D, left: number, W: number, H: number, from: number, dt: number)
	lead(dt)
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
		if b.shown >= 0 and n ~= b.shown then
			for i, t in b.ticks do
				t.BackgroundTransparency = if i <= n then 0 else 0.85
			end
			b.shown = n
			if n <= 6 and Orders.open() then
				State.play("tick", 1.2, 0.5)
			end
		end
	end
end

Orders.beats = Numbers.beats
return Orders
