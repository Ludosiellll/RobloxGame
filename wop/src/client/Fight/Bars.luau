--!strict
-- Верх боя: две полосы жизни, шкала легенды, точки воли, счёт раундов. Чужим боям — табличка над бойцом.
local Actor = require("./Actor")
local Duel = require("./Duel")
local Pool = require("./Pool")
local State = require("../State")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Ui = require("../Ui")

type D = Duel.Duel
type Half = { hp: (number) -> (), lag: Frame, full: number, was: number, slow: number, meter: (number) -> (), dots: { Frame }, name: TextLabel, num: TextLabel, box: Frame, hot: boolean, right: boolean, hide: TextLabel, back: Frame }
local Bars = {}
local C = Ui.C
local tr = State.tr
local halves: { Half } = {}
local score: TextLabel? = nil
local plates: { Frame } = {}
local seen = true
local HIGH = 56

-- side: 1 слева, 2 справа. Правая полоса убывает к середине, как в драках.
local function half(root: Instance, x: number, w: number, r: Types.Recipe, right: boolean): Half
	local color = State.color(r.ai)
	local f = Ui.plate(root, x, 6, w, HIGH)
	f.Name = if right then "BarRight" else "BarLeft"
	local size = Ui.fit(r.prompt, w - 76, 16, "mono", 11)
	local name = Ui.text(f, if right then 66 else 12, 3, w - 78, 22, r.prompt, size, C.text, "mono", if right then Ui.RIGHT else {})
	local num = Ui.text(f, if right then 12 else w - 62, 3, 50, 22, "100", 18, C.text, "black", if right then {} else Ui.RIGHT)
	local bw = w - 24
	local back = Ui.frame(f, 12, 27, bw, 13, Color3.new(1, 1, 1), 2, { BackgroundTransparency = 0.84, ClipsDescendants = true })
	local function strip(c: Color3, name2: string): Frame
		return Ui.frame(back, 0, 0, bw, 13, c, 2, { Name = name2, AnchorPoint = Vector2.new(if right then 1 else 0, 0), Position = UDim2.fromScale(if right then 1 else 0, 0) })
	end
	local lag = strip(Color3.fromHex("#fff6e6"), "Lag") -- белый след: сколько только что сняли
	local fill = strip(color, "Hp")
	local meter = Ui.frame(f, if right then 12 + 58 else 12, 44, bw - 58, 6, Color3.new(1, 1, 1), 2, { BackgroundTransparency = 0.84 })
	local mfill = Ui.frame(meter, 0, 0, 0, 6, Color3.fromHex("#ffd23c"), 2, { Name = "Meter", AnchorPoint = Vector2.new(if right then 1 else 0, 0), Position = UDim2.fromScale(if right then 1 else 0, 0) })
	local dots = {}
	for i = 1, 3 do
		dots[i] = Ui.frame(f, if right then 12 + (i - 1) * 16 else w - 12 - 10 - (3 - i) * 16, 42, 10, 10, C.text, 5, { Name = `Will{i}` })
	end
	local hide = Ui.text(back, 0, 0, bw, 13, tr("реклама"), 11, C.ink, "bold", Ui.MIDDLE)
	hide.Visible = false
	return {
		hp = function(k)
			fill.Size = UDim2.new(k, 0, 0, 13)
		end, lag = lag, full = bw, was = 1, slow = 1, meter = function(k)
			mfill.Size = UDim2.new(k, 0, 0, 6)
		end, dots = dots, name = name, num = num, box = f, hot = false, right = right, hide = hide, back = fill,
	}
end

function Bars.build(root: Frame, d: D, left: number, W: number)
	table.clear(halves)
	-- свой боец слева
	local first = if d.mine == 2 then 2 else 1
	local mid = (left + W - 8) / 2
	local w = math.min((W - 8 - left) / 2 - 42, 330)
	for k, i in { first, 3 - first } do
		halves[i] = half(root, if k == 1 then mid - 42 - w else mid + 42, w, if i == 1 then d.m.a else d.m.b, k == 2)
	end
	local s = Ui.plate(root, mid - 38, 6, 76, HIGH)
	local n = d.m.score
	plates = { halves[1].box, halves[2].box, s }
	seen = true
	score = Ui.text(s, 0, 2, 76, 34, `{n[first]}:{n[3 - first]}`, 26, C.text, "black", Ui.MIDDLE)
	Ui.text(s, 0, 33, 76, 16, tr("раунд {n}", { n = d.m.round }), 12, C.dim, "body", Ui.MIDDLE)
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
			if k < h.was then
				Ui.pop(h.num, 1.35)
			end
			h.was = k
			h.hp(k)
			h.num.Text = tostring(math.ceil(x.hp))
			h.num.TextColor3 = if x.hp < 30 then C.bad else C.text
		end
		if h.slow > k then
			h.slow = math.max(k, h.slow - dt * 0.45)
			h.lag.Size = UDim2.new(h.slow, 0, 0, 13)
		elseif h.slow < k then
			h.slow = k
			h.lag.Size = UDim2.new(k, 0, 0, 13)
		end
		h.meter(x.meter / 100)
		local hot = x.meter >= 100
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
			h.back.Visible, h.lag.Visible, h.num.Visible = not d.F.blind, not d.F.blind, not d.F.blind
		end
	end
end
function Bars.clear()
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
		local w = math.clamp(Ui.measure(r.prompt, 15, "mono") + 20, 110, 260)
		local gui = Ui.make("BillboardGui", nil, { Name = "Sign", Adornee = spot, Size = UDim2.fromOffset(w, 34), SizeOffset = Vector2.new(0, 0.5), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 70, ResetOnSpawn = false })
		local f = Ui.plate(gui, 0, 0, w, 34)
		Ui.text(f, 8, 2, w - 16, 20, r.prompt, 14, C.text, "mono", Ui.MIDDLE)
		local back = Ui.frame(f, 8, 24, w - 16, 5, Color3.new(1, 1, 1), 2, { BackgroundTransparency = 0.8 })
		local fill = Ui.frame(back, 0, 0, w - 16, 5, State.color(r.ai), 2)
		gui.Parent = Pool.folder
		s = { gui = gui, fill = fill, spot = spot, was = -1 }
		signs[a] = s :: Sign
	end
	local x = s :: Sign
	x.spot.WorldPosition = Duel.body(d, i, 1.15)
	local k = d.hud[i].hp / d.hud[i].max
	if k ~= x.was then
		x.was = k
		x.fill.Size = UDim2.new(k, 0, 0, 5)
	end
end

return Bars
