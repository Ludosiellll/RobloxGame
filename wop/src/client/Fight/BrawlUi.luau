--!strict
-- Экран Свалки: сверху здоровье двух команд, над своим бойцом крупное имя на жёлтом, над чужими мелкие имена с полосками, внизу те же три кнопки. Лежащему кнопки говорят, что он кинет.
-- Над кнопками видно, сколько своих нажали то же: больше половины — общий удар.
local Lesson = require("./Lesson")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers")
local Orders = require("./Orders")
local Shout = require("./Shout")
local Stage = require("./BrawlStage")
local State = require("../State")
local Ui = require("../Ui")
local Words = require("./Words")

type Tag = { box: Frame, set: (number) -> (), high: number, name: TextLabel? }
local BrawlUi = {}
local C, tr = Ui.C, State.tr
local LIST = { "hit", "guard", "dodge" }
local RULE: { [string]: string } = { hit = "бьёт Обойди", guard = "гасит Бей", dodge = "проходит Закройся" }
local WILL: { [string]: string } = { hit = "сейчас ударит", guard = "закроется", dodge = "обойдёт" }
local DOWN: { [string]: { string } } = { hit = { "Кинь", "во врага" }, guard = { "Помоги", "самому слабому своему" }, dodge = { "Подложи", "врагу под ноги" } }
local HIGH = 84
local GOLD = Color3.fromHex("#ffd23c")
local buttons: { [string]: TextButton } = {}
local counts: { [string]: Frame } = {}
local tags: { Tag } = {}
local sides: { { set: (number) -> (), dots: { Frame } } } = {}
local badge: { box: Frame, who: number }? = nil
local clock: Frame? = nil
local round: TextLabel? = nil
local chosen: string? = nil
BrawlUi.send = function(_o: string) end -- ставит client/Brawl
BrawlUi.leave = function() end

local function root(): Frame
	return Ui.layer("Brawl", 6)
end
local function name(p: any, k: number): string
	local ai = p.m.teams[k].ai
	return if ai then State.named(ai) elseif k == p.own then tr("Твоя команда") else tr("Враги")
end

local function top(p: any)
	local W, left = Ui.size(), Ui.top()
	local mid, out = 92, 78 -- посередине ход, справа выход
	local w = math.min(330, (W - left - out - mid - 12) / 2)
	local x = math.max(left, (W - w * 2 - mid) / 2)
	for k = 1, 2 do
		local team = if k == 1 then p.own else 3 - p.own
		local f = Ui.plate(root(), if k == 1 then x else x + w + mid, 6, w, 56)
		f.Name = "Team" .. k
		local color = p.colors[team]
		local dots, n = {}, 0
		for _, m in p.men do
			n += if m.team == team then 1 else 0
		end
		for i = 1, n do
			dots[i] = Ui.frame(f, w - 12 - (n - i + 1) * 18, 10, 13, 13, color, 7)
		end
		local text = name(p, team)
		Ui.text(f, 12, 3, w - 30 - n * 18, 28, text, Ui.fit(text, w - 34 - n * 18, 20, "black", 13), color:Lerp(Color3.new(1, 1, 1), 0.35), "black")
		sides[team] = { set = (Ui.bar(f, 12, 33, w - 24, 14, color)), dots = dots }
	end
	local f = Ui.plate(root(), x + w + 6, 6, mid - 12, 56)
	f.Name = "Turn"
	round = Ui.text(f, 0, 0, mid - 12, 56, "", 22, C.text, "black", Ui.MIDDLE)
	if p.mine then
		Ui.button(root(), W - 70, 6, 62, 56, "", "plain", function()
			BrawlUi.leave()
		end, { icon = "leave", name = "leave", size = 20 })
	end
	Words.top = 64
end

local function tag(p: any, i: number): Tag
	local m = p.men[i]
	local color = p.colors[m.team]
	if i ~= p.mine then
		local f = Ui.frame(root(), 0, 0, 58, 22, C.plate, 4, { Name = "Hp", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 })
		local l = Ui.text(f, -10, 0, 78, 14, m.nick, 12, C.text, "bold", Ui.MIDDLE)
		l.Name = "Nick"
		Ui.make("UIStroke", l, { Color = C.plate, Thickness = 1.5 })
		return { box = f, set = (Ui.bar(f, 4, 15, 50, 5, color)), high = 22, name = l }
	end
	local w = math.clamp(Ui.measure(m.nick, 20, "black") + 24, 96, 200)
	local f = Ui.frame(root(), 0, 0, w, 38, GOLD, 8, { Name = "Mine", AnchorPoint = Vector2.new(0.5, 1), ZIndex = 3 })
	Ui.text(f, 6, 0, w - 12, 27, m.nick, Ui.fit(m.nick, w - 14, 20, "black", 13), C.ink, "black", Ui.MIDDLE)
	return { box = f, set = (Ui.bar(f, 8, 28, w - 16, 6, color)), high = 38, name = nil }
end

function BrawlUi.sync(p: any)
	local hp, max, left = { 0, 0 }, { 0, 0 }, { 0, 0 }
	for i, m in p.men do
		hp[m.team] += m.hp
		max[m.team] += m.max
		left[m.team] += if m.down then 0 else 1
		if tags[i] then
			tags[i].set(m.hp / math.max(1, m.max))
		end
	end
	for k, s in sides do
		s.set(hp[k] / math.max(1, max[k]))
		for i, dot in s.dots do
			dot.BackgroundTransparency = if i <= left[k] then 0 else 0.8
		end
	end
	if round and p.count > 0 then
		round.Text = `{p.count}/{p.m.turns}`
	end
end

function BrawlUi.build(p: any)
	BrawlUi.clear()
	Ui.show("Brawl", true)
	top(p)
	for i in p.men do
		tags[i] = tag(p, i)
	end
	BrawlUi.sync(p)
end
function BrawlUi.close() -- только решения: кнопки, замах врага, часы
	for _, b in buttons do
		b:Destroy()
	end
	table.clear(buttons)
	table.clear(counts)
	if badge then
		badge.box:Destroy()
	end
	if clock then
		clock:Destroy()
	end
	badge, clock, chosen = nil, nil, nil
end
function BrawlUi.clear()
	BrawlUi.close()
	table.clear(tags)
	table.clear(sides)
	round = nil
	Ui.clear(root())
end
function BrawlUi.open(): boolean
	return next(buttons) ~= nil
end

local function mark(o: string) -- нажал: она яркая, остальные гаснут, но передумать можно
	chosen = o
	for k, b in buttons do
		for _, x in b:GetDescendants() do
			if x:IsA("TextLabel") then
				x.TextTransparency = if k == o then 0 else 0.55
			elseif x:IsA("ImageLabel") then
				x.ImageTransparency = if k == o then 0 else 0.55
			end
		end
	end
end
function BrawlUi.press(o: string)
	local b = buttons[o]
	if not b or chosen == o then
		return
	end
	mark(o)
	Ui.pop(b, 1.12)
	State.play("order")
	BrawlUi.send(o)
end

-- ход открылся
function BrawlUi.choose(p: any, b: any, keep: string?)
	BrawlUi.close()
	local i = p.mine
	if not i then
		return
	end
	local W, H = Ui.size()
	local down, tell, foe = p.men[i].down, b.tell[i], b.foe[i]
	local answer = if not down and Lesson.at(State.me.fights).light and b.tell[foe] then Numbers.counter[b.tell[foe]] else nil
	local gap = 10
	local w = math.min(262, (W - 24 - gap * 2) / 3)
	local x = (W - w * 3 - gap * 2) / 2
	for k, o in LIST do
		local sub = if down then tr(DOWN[o][2]) else tr(RULE[o])
		if o == tell then -- свой замах сильнее
			sub ..= if State.lang == "en" then " · ×1.2" else " · ×1,2"
		end
		local button = Ui.button(root(), x + (k - 1) * (w + gap), H - HIGH - 14, w, HIGH, tr(if down then DOWN[o][1] else Orders.name[o]), if o == answer then "main" else "plain", function()
			BrawlUi.press(o)
		end, { icon = Orders.icon[o], size = 24, sub = sub, name = "order-" .. o })
		Ui.rise(button, 40, (k - 1) * 0.03)
		buttons[o] = button
	end
	clock = Ui.frame(root(), x, H - 9, w * 3 + gap * 2, 5, C.text, 2, { Name = "Clock" })
	if not down and b.tell[foe] then
		local text = tr(WILL[b.tell[foe]])
		local wide = 54 + Ui.measure(text, 19, "black")
		local f = Ui.frame(root(), 0, 0, wide, 42, C.plate, 21, { Name = "Intent", BackgroundTransparency = 0.06, AnchorPoint = Vector2.new(0.5, 1) })
		Ui.make("UIStroke", f, { Color = p.colors[p.men[foe].team], Thickness = 2 })
		Ui.icon(f, 13, 10, 22, Orders.icon[b.tell[foe]])
		Ui.text(f, 42, 0, wide - 48, 42, text, 19, C.text, "black")
		Ui.pop(f, 0.6)
		badge = { box = f, who = foe }
	end
	if keep then
		mark(keep)
	end
	BrawlUi.votes(p, p.votes or {})
end
function BrawlUi.chosen(): string?
	return chosen
end

-- сколько своих нажали то же
function BrawlUi.votes(p: any, votes: { [number]: string })
	local own, n = p.men[p.mine or 1], { hit = 0, guard = 0, dodge = 0 } :: { [string]: number }
	for _, o in votes do
		n[o] += 1
	end
	for _, f in counts do
		f:Destroy()
	end
	table.clear(counts)
	for o, b in buttons do
		if n[o] > 0 and own.n > 1 then
			local full = n[o] * 2 > own.n
			local color = p.colors[own.team]
			local text = if full then tr("Общий удар!") else `{n[o]}/{own.n // 2 + 1}`
			local w = Ui.measure(text, 17, "bold") + 24
			local f = Ui.frame(b, b.Size.X.Offset / 2, -5, w, 28, if full then color else C.plate, 14, { AnchorPoint = Vector2.new(0.5, 1), Name = "Votes" })
			Ui.text(f, 0, 0, w, 28, text, 17, if full then C.ink else C.text, "bold", Ui.MIDDLE)
			Ui.pop(f, 1.2)
			counts[o] = f
		end
	end
end

-- «Лучший момент»: сверху чей, снизу что сделал. nil — убрать
local replay: { Frame } = {}
function BrawlUi.replay(who: string?, text: string?)
	for _, f in replay do
		f:Destroy()
	end
	table.clear(replay)
	for _, t in tags do
		t.box.Visible = false
	end
	if not who or not text then
		return
	end
	local W, H = Ui.size()
	local head = `{tr("Лучший момент")}: {who}`
	local w = math.min(W - 40, Ui.measure(head, 22, "black") + 36)
	local f = Ui.frame(root(), (W - w) / 2, 72, w, 40, Color3.fromHex("#ffd23c"), 8, { Name = "Moment" })
	Ui.text(f, 8, 0, w - 16, 40, head, Ui.fit(head, w - 20, 22, "black", 14), C.ink, "black", Ui.MIDDLE)
	local wide = math.min(W - 40, Ui.measure(text, 26, "black") + 40)
	local g = Ui.plate(root(), (W - wide) / 2, H - 66, wide, 50)
	g.Name = "Why"
	Ui.text(g, 10, 0, wide - 20, 50, text, Ui.fit(text, wide - 24, 26, "black", 15), C.text, "black", Ui.MIDDLE)
	Ui.pop(f, 1.2)
	replay = { f, g }
end

local function on(cam: Camera, at: Vector3, box: Frame, W: number, H: number)
	local s = cam:WorldToScreenPoint(at)
	local k, zero = Ui.unit(), root().AbsolutePosition
	local half, high = box.Size.X.Offset / 2, box.Size.Y.Offset
	box.Position = UDim2.fromOffset(math.clamp((s.X - zero.X) / k, half + 8, W - half - 8), math.clamp((s.Y - zero.Y) / k, Words.top + 4 + high, H - 20))
	box.Visible = s.Z > 0
end
function BrawlUi.step(p: any)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local W, H = Ui.size()
	local close = p.view ~= nil -- крупно: полоски только у тех, кто в кадре
	for i, t in tags do
		local m, a = p.men[i], p.A[i]
		if p.phase == "over" or Shout.text() or a.hidden or m.down and i ~= p.mine or close and p.view.who and i ~= p.view.who and i ~= p.view.by then
			t.box.Visible = false
		else
			on(cam, Stage.head(p, i), t.box, W, H)
		end
	end
	for i, t in tags do -- имена не ложатся друг на друга: остаётся тот, кто ближе к камере, у остальных одна полоска
		local q = t.box.Position
		local free = t.box.Visible
		for j, o in tags do
			local z = o.box.Position
			if j ~= i and o.box.Visible and math.abs(q.X.Offset - z.X.Offset) < 58 and math.abs(q.Y.Offset - z.Y.Offset) < 18 and (p.A[j].z > p.A[i].z or p.A[j].z == p.A[i].z and j < i) then
				free = false
			end
		end
		if t.name then
			t.name.Visible = free
		end
	end
	local mineTag = if p.mine then tags[p.mine] else nil
	if mineTag and mineTag.box.Visible then -- чужая полоска не ложится на своё имя
		local at, size = mineTag.box.Position, mineTag.box.Size
		for i, t in tags do
			local q = t.box.Position
			if i ~= p.mine and math.abs(q.X.Offset - at.X.Offset) < size.X.Offset / 2 + 32 and q.Y.Offset > at.Y.Offset - size.Y.Offset - 4 and q.Y.Offset < at.Y.Offset + 14 then
				t.box.Visible = false
			end
		end
	end
	local b = badge
	if b then
		local up = if tags[b.who] then tags[b.who].high + 5 else 0
		on(cam, Stage.head(p, b.who), b.box, W, H)
		b.box.Visible = b.box.Visible and not Shout.text() -- «Общий удар!» прошлого хода ещё договаривает
		b.box.Position -= UDim2.fromOffset(0, up)
		b.box.Position = UDim2.fromOffset(b.box.Position.X.Offset, math.max(b.box.Position.Y.Offset, Words.top + 4 + 42))
	end
	local c, turn = clock, p.turn
	if c and turn then
		local left = math.clamp((turn.at + turn.close - State.now()) / (turn.close - turn.open), 0, 1)
		c.Size = UDim2.fromOffset(left * (math.min(262, (W - 44) / 3) * 3 + 20), 5)
		c.BackgroundColor3 = if left < 0.3 then C.bad else C.text
	end
end

return BrawlUi
