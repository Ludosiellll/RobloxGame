--!strict
-- Верх боя: две полосы жизни, шкала легенды, точки воли, счёт раундов. Здоровье показывает полоса, число снятого — цифра удара. Чужим боям — табличка над бойцом.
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
	will = "Белые точки — воля. Она тратится, когда идёшь против своего замаха",
	meter = "Жёлтая шкала. Заполнишь — следующий приказ станет легендарным",
	mult = "Числа на кнопках — сила приказа. По своему замаху она больше",
}
local news: Frame? = nil

local BAR = 20 -- высота полосы жизни
-- Промпт одной строкой не мельче 17, длинный — двумя по 16.
local function lines(prompt: string, w: number): number
	return if Ui.measure(prompt, 17, "mono") > w then 2 else 1
end

-- Правая полоса убывает к середине, как в драках.
local function half(root: Instance, x: number, w: number, high: number, head: number, r: Types.Recipe, right: boolean, look: Lesson.Look): Half
	local f = Ui.frame(root, x, 6, w, high, nil, nil, { Name = if right then "BarRight" else "BarLeft" })
	local bw = w - 24
	local size = if lines(r.prompt, bw) > 1 then 16 else Ui.fit(r.prompt, bw, 20, "mono", 17)
	local name = Ui.text(f, 12, 4, bw, head, r.prompt, size, C.text, "mono", { TextWrapped = true, TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left })
	local y = head + 7
	local back = Ui.frame(f, 12, y, bw, BAR, Color3.new(1, 1, 1), 4, { BackgroundTransparency = 0.8, ClipsDescendants = true })
	local function strip(c: Color3, name2: string): Frame
		return Ui.frame(back, 0, 0, bw, BAR, c, 4, { Name = name2, AnchorPoint = Vector2.new(if right then 1 else 0, 0), Position = UDim2.fromScale(if right then 1 else 0, 0) })
	end
	local lag = strip(Color3.fromHex("#fff6e6"), "Lag") -- белый след: сколько только что сняли
	local fill = strip(State.color(r.ai), "Hp")
	local mfill: Frame? = nil
	if look.meter then
		local meter = Ui.frame(f, if right then 12 + 62 else 12, y + BAR + 6, bw - 62, 9, Color3.new(1, 1, 1), 3, { BackgroundTransparency = 0.8 })
		mfill = Ui.frame(meter, 0, 0, 0, 9, Color3.fromHex("#ffd23c"), 3, { Name = "Meter", AnchorPoint = Vector2.new(if right then 1 else 0, 0), Position = UDim2.fromScale(if right then 1 else 0, 0) })
	end
	local dots = {}
	for i = 1, if look.will then 3 else 0 do
		dots[i] = Ui.frame(f, if right then 12 + (i - 1) * 18 else w - 12 - 13 - (3 - i) * 18, y + BAR + 4, 13, 13, C.text, 7, { Name = `Will{i}` })
	end
	local hide = Ui.text(back, 0, 0, bw, BAR, tr("реклама"), 16, C.text, "bold", Ui.MIDDLE)
	hide.Visible = false
	return {
		hp = function(k)
			fill.Size = UDim2.new(k, 0, 0, BAR)
		end, lag = lag, was = 1, slow = 1, meter = if mfill then function(k)
			(mfill :: Frame).Size = UDim2.new(k, 0, 0, 9)
		end else nil, dots = dots, name = name, box = f, hot = false, right = right, hide = hide, back = fill,
	}
end

function Bars.build(root: Frame, d: D, left: number, W: number)
	table.clear(halves)
	local look = Lesson.at(State.me.fights)
	-- свой боец слева
	local first = if d.mine == 2 then 2 else 1
	local mid = (left + W - 8) / 2
	local gap = if d.m.best > 1 then 36 else 4 -- бой до одной победы: счёта нет
	local w = math.min((W - 8 - left) / 2 - gap, 380)
	local head = if math.max(lines(d.m.a.prompt, w - 24), lines(d.m.b.prompt, w - 24)) > 1 then 38 else 26
	local high = head + BAR + (if look.will or look.meter then 28 else 15)
	local plate = Ui.plate(root, mid - gap - w, 6, (gap + w) * 2, high)
	plate.Name = "Top"
	for k, i in { first, 3 - first } do
		halves[i] = half(root, if k == 1 then mid - gap - w else mid + gap, w, high, head, if i == 1 then d.m.a else d.m.b, k == 2, look)
	end
	plates = { plate :: GuiObject, halves[1].box, halves[2].box }
	if d.m.best > 1 then
		local n = d.m.score
		local s = Ui.text(root, mid - 36, 6, 72, high, `{n[first]}:{n[3 - first]}`, 30, C.text, "black", Ui.MIDDLE)
		s.Name = "Score"
		score = s
		table.insert(plates, s)
	end
	Words.top = 6 + high
	seen = true
end
-- Новое на экране объясняем одной фразой под своей полосой, пока игрок выбирает приказ.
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
	if on and key and own then
		local w = math.max(own.Size.X.Offset, 250)
		local text = tr(NEWS[key])
		local h = Ui.lines(text, 16, "bold", w - 28) * 20
		local f = Ui.plate(root, own.Position.X.Offset, Words.top + 6, w, h + 14)
		f.Name = "News"
		Ui.text(f, 12, 7, w - 24, h, text, 16, C.text, "bold", Ui.WRAP)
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
			dot.BackgroundTransparency = if n <= x.will then 0 else 0.82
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
		local back = Ui.frame(f, 8, 28, w - 16, 7, Color3.new(1, 1, 1), 2, { BackgroundTransparency = 0.8 })
		local fill = Ui.frame(back, 0, 0, w - 16, 7, State.color(r.ai), 2)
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
