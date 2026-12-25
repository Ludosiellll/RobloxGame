--!strict
-- Верх боя: две таблички с полосами жизни, шкала легенды, точки воли, счёт раундов. Здоровье показывает полоса, число снятого — цифра удара. Чужим боям — табличка над бойцом.
local Actor = require("./Actor")
local Duel = require("./Duel")
local Lesson = require("./Lesson")
local Pool = require("./Pool")
local State = require("../State")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Ui = require("../Ui")
local Words = require("./Words")

type D = Duel.Duel
type Half = { hp: (number) -> (), lag: Frame, was: number, slow: number, meter: ((number) -> ())?, dots: { Frame }, name: TextLabel, box: Frame, hot: boolean, right: boolean, hide: TextLabel, back: Frame }
local Bars = {}
Bars.side = 0 -- левее этого x под полосой стоит объяснение нового
local C = Ui.C
local tr = State.tr
local halves: { Half } = {}
local score: TextLabel? = nil
local plates: { GuiObject } = {}
local seen = true
local NEWS: { [string]: string } = {
	will = "Приказ не по замаху тратит синюю точку",
	meter = "Заполни жёлтую шкалу: будет легендарный приём",
}
local news: Frame? = nil

local BAR = 20 -- высота полосы жизни
-- Промпт одной строкой не мельче 17, длинный — двумя по 16.
local function lines(prompt: string, w: number): number
	return if Ui.measure(prompt, 17, "mono") > w then 2 else 1
end

-- Правая полоса убывает к середине, как в драках.
local function half(root: Instance, x: number, w: number, high: number, head: number, r: Types.Recipe, right: boolean, look: Lesson.Look): Half
	local f = Ui.board(root, x, 5, w, high + 3, "white", { name = if right then "BarRight" else "BarLeft", tilt = if right then 0.5 else -0.6 })
	local bw = w - 28
	local size = if lines(r.prompt, bw) > 1 then 16 else Ui.fit(r.prompt, bw, 22, "mono", 17)
	local name = Ui.text(f, 14, 1, bw, head + 4, r.prompt, size, C.text, "mono", { TextWrapped = true, TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left })
	local y = head + 7
	local set, back = Ui.bar(f, 14, y, bw, BAR, State.color(r.ai), right)
	local fill = back:FindFirstChild("Fill") :: Frame
	fill.Name = "Hp"
	-- бледный след: сколько только что сняли
	local side = if right then 1 else 0
	local lag = Ui.frame(back, 0, 0, bw, BAR, C.label2, nil, { Name = "Lag", ZIndex = 0, AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0) })
	local meter: ((number) -> ())? = nil
	if look.meter then
		local plain, box = Ui.bar(f, if right then 14 + 66 else 14, y + BAR + 8, bw - 66, 10, C.gold, right)
		meter = plain
		box.Name = "Meter"
	end
	local dots = {}
	for i = 1, if look.will then 3 else 0 do
		dots[i] = Ui.frame(f, if right then 14 + (i - 1) * 20 else w - 14 - 13 - (3 - i) * 20, y + BAR + 7, 13, 13, C.blue, 7, { Name = `Will{i}` })
		Ui.make("UIStroke", dots[i], { Color = C.ink, Thickness = 2 })
	end
	local hide = Ui.text(back, 0, 0, bw, BAR, tr("реклама"), 16, C.text, "bold", Ui.MIDDLE)
	hide.Size, hide.Position = UDim2.fromOffset(bw, BAR), UDim2.new()
	set(1)
	hide.Visible = false
	return {
		hp = set, lag = lag, was = 1, slow = 1, meter = meter, dots = dots, name = name, box = f, hot = false, right = right, hide = hide, back = fill,
	}
end

function Bars.build(root: Frame, d: D, left: number, W: number)
	table.clear(halves)
	local look = Lesson.at(State.me.fights)
	-- свой боец слева
	local first = if d.mine == 2 then 2 else 1
	local mid = (left + W - 8) / 2
	local gap = if d.m.best > 1 then 40 else 5 -- бой до одной победы: счёта нет
	local w = math.min((W - 8 - left) / 2 - gap, 380)
	local head = if math.max(lines(d.m.a.prompt, w - 24), lines(d.m.b.prompt, w - 24)) > 1 then 38 else 26
	local high = head + BAR + (if look.will or look.meter then 34 else 19)
	for k, i in { first, 3 - first } do
		halves[i] = half(root, if k == 1 then mid - gap - w else mid + gap, w, high, head, if i == 1 then d.m.a else d.m.b, k == 2, look)
	end
	plates = { halves[1].box :: GuiObject, halves[2].box }
	if d.m.best > 1 then
		local n = d.m.score
		local f = Ui.board(root, mid - 36, 8, 72, 54, "yellow", { name = "ScoreBoard", tilt = -1.8 })
		score = Ui.text(f, 0, 0, 72, 50, `{n[first]}:{n[3 - first]}`, 28, C.text, "black", { TextXAlignment = Enum.TextXAlignment.Center, Name = "Score" })
		table.insert(plates, f)
	end
	Words.top = 6 + high
	seen = true
end
-- Новое на экране объясняем одной короткой фразой под своей полосой в том бою, где оно появилось. Ярлычки «сильнее» и «слабее» понятны сами.
function Bars.news(root: Frame, on: boolean)
	if news then
		news:Destroy()
		news = nil
	end
	local key = Lesson.at(State.me.fights).news
	Bars.side = 0
	local own = halves[1] and halves[1].box
	for _, h in halves do
		own = if not h.right then h.box else own
	end
	if on and key and NEWS[key] and own then
		local w = math.max(own.Size.X.Offset, 250)
		local text = tr(NEWS[key])
		local h = Ui.lines(text, 22, "bold", w - 32) * 28
		local f = Ui.board(root, own.Position.X.Offset, Words.top + 6, w, h + 18, "yellow", { name = "News" })
		Ui.text(f, 14, 6, w - 26, h + 2, text, 22, C.text, "bold", Ui.WRAP)
		Ui.pop(f, 0.8)
		news = f
		Bars.side = own.Position.X.Offset + w + 6
	end
end
-- на итоге боя счёт уже в панели, полосы только мешают победителю
function Bars.show(on: boolean)
	if on ~= seen then
		seen = on
		for _, f in plates do
			f.Visible = on
		end
	end
end
function Bars.score(a: number, b: number)
	if score then
		score.Text = `{a}:{b}`
		Ui.pop(score, 1.5)
	end
end

function Bars.step(d: D, dt: number)
	for i, h in halves do
		local x = d.hud[i]
		local k = x.hp / x.max
		if k ~= h.was then
			h.was = k
			h.hp(k)
		end
		if h.slow > k then
			h.slow = math.max(k, h.slow - dt * 0.45)
			h.lag.Size = UDim2.new(h.slow, 0, 0, BAR)
		elseif h.slow < k then
			h.slow = k
			h.lag.Size = UDim2.new(k, 0, 0, BAR)
		end
		if h.meter then
			h.meter(x.meter / 100)
		end
		local hot = x.meter >= 100 and h.meter ~= nil
		if hot ~= h.hot then
			h.hot = hot
			if hot then
				Ui.pop(h.box, 1.05)
				State.play("charge", 1.3, 0.5)
			end
		end
		for n, dot in h.dots do
			dot.BackgroundTransparency = if n <= x.will then 0 else 1
		end
		if h.hide.Visible ~= (d.F.blind == true) then
			h.hide.Visible = d.F.blind == true
			h.back.Visible, h.lag.Visible = not d.F.blind, not d.F.blind
		end
	end
end
function Bars.clear()
	news = nil
	table.clear(halves)
	table.clear(plates)
	score = nil
end

--------------------------------------------------- табличка над бойцом чужого боя
type Sign = { gui: BillboardGui, fill: Frame, spot: Attachment, was: number }
local signs: { [Actor.Actor]: Sign } = {}
function Bars.sign(d: D, i: number, on: boolean)
	local a = d.A[i]
	local s = signs[a]
	if not on or a.gone or a.hidden then
		if s then
			s.gui:Destroy()
			s.spot:Destroy()
			signs[a] = nil
		end
		return
	end
	if not s then
		local r = if i == 1 then d.m.a else d.m.b
		local spot = Instance.new("Attachment")
		spot.Parent = workspace.Terrain
		local w = math.clamp(Ui.measure(r.prompt, 17, "mono") + 20, 110, 300)
		local gui = Ui.make("BillboardGui", nil, { Name = "Sign", Adornee = spot, Size = UDim2.fromOffset(w, 40), SizeOffset = Vector2.new(0, 0.5), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 70, ResetOnSpawn = false })
		local f = Ui.plate(gui, 0, 0, w, 40)
		Ui.text(f, 8, 2, w - 16, 24, r.prompt, Ui.fit(r.prompt, w - 16, 17, "mono", 14), C.text, "mono", Ui.MIDDLE)
		local _, back = Ui.bar(f, 10, 28, w - 20, 7, State.color(r.ai))
		local fill = back:FindFirstChild("Fill") :: Frame
		gui.Parent = Pool.folder
		s = { gui = gui, fill = fill, spot = spot, was = -1 }
		signs[a] = s :: Sign
	end
	local x = s :: Sign
	x.spot.WorldPosition = Duel.body(d, i, 1.15)
	local k = d.hud[i].hp / d.hud[i].max
	if k ~= x.was then
		x.was = k
		x.fill.Size = UDim2.new(k, 0, 0, 7)
	end
end

return Bars
