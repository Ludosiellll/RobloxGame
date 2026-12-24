--!strict
-- Надписи в мире: цифры урона с причиной, реплики и слова промпта, которые летают и рассыпаются. Всё заготовлено заранее.
local Pool = require("./Pool")
local Ui = require("../Ui")

local Words = {}
local C = Ui.C
local rnd = Random.new()

local function anchor(): Attachment
	local a = Instance.new("Attachment")
	a.Name = "Word"
	a.Parent = workspace.Terrain
	return a
end

------------------------------------------------------------------------- цифры
type Float = { gui: BillboardGui, label: TextLabel, stroke: UIStroke, spot: Attachment, left: number, life: number, p: Vector3, side: number, kind: string }
local floats: { Float } = {}
local at = 0
local LOOK: { [string]: { any } } = { -- кегль, шрифт, жизнь, подъём
	num = { 26, "black", 0.8, 0.5 }, big = { 50, "black", 1.2, 0.35 }, note = { 19, "bold", 1.6, 0.3 }, good = { 30, "black", 1.1, 0.5 }, title = { 25, "black", 1.05, 0.15 },
}
local function float(): Float
	local spot = anchor()
	local gui = Ui.make("BillboardGui", nil, { Name = "Float", Adornee = spot, Size = UDim2.fromOffset(420, 70), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, MaxDistance = 130, ResetOnSpawn = false })
	local label = Ui.text(gui, 0, 0, 0, 0, "", 26, C.text, "black", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None })
	local stroke = Ui.make("UIStroke", label, { Color = C.plate, Thickness = 3 })
	gui.Parent = Pool.folder
	return { gui = gui, label = label, stroke = stroke, spot = spot, left = 0, life = 1, p = Vector3.zero, side = 0, kind = "num" }
end
function Words.float(p: Vector3, text: string, kind: string, color: Color3?)
	at = at % #floats + 1
	local f = floats[at]
	local look = LOOK[kind]
	local k = Ui.unit()
	-- соседние надписи встают лесенкой
	local lane = 0
	for _, o in floats do
		if o ~= f and o.left > o.life * 0.4 and (o.p - p).Magnitude < 5 then
			lane += 1
		end
	end
	f.life, f.left, f.p, f.kind = look[3], look[3], p, kind
	f.side = if kind == "num" then (rnd:NextNumber() - 0.5) * 70 else 0
	f.spot.WorldPosition = p
	f.label.Text = text
	f.label.TextSize = look[1] * k
	f.label.FontFace = (Ui.font :: any)[look[2]]
	f.label.TextColor3 = color or C.text
	f.label.TextTransparency, f.stroke.Transparency = 0, 0
	f.stroke.Thickness = if look[1] > 30 then 4 * k else 3 * k
	f.label.Position = UDim2.fromOffset(0, -(lane % 4) * 34 * k)
	f.gui.Size = UDim2.fromOffset(460 * k, 70 * k)
	f.gui.SizeOffset = Vector2.zero
	f.gui.Enabled = true
end

------------------------------------------------------------------------- реплики
type Line = { gui: BillboardGui, label: TextLabel, spot: Attachment, left: number }
local lines: { [any]: Line } = {}
-- who — любой ключ, у каждого своя реплика. mono — говорит ИИ или игрок промптом.
function Words.say(who: any, p: Vector3?, text: string?, life: number?)
	local l = lines[who]
	if not text or not p then
		if l then
			l.left = 0
			l.gui.Enabled = false
		end
		return
	end
	if not l then
		local spot = anchor()
		local gui = Ui.make("BillboardGui", nil, { Name = "Line", Adornee = spot, SizeOffset = Vector2.new(0, 0.62), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 160, ResetOnSpawn = false })
		local back = Ui.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.label, round = 6 })
		local label = Ui.text(back, 0, 0, 0, 0, "", 17, C.ink, "mono", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true })
		gui.Parent = Pool.folder
		l = { gui = gui, label = label, spot = spot, left = 0 }
		lines[who] = l
	end
	local x, k = l :: Line, Ui.unit()
	local n = utf8.len(text) or 20
	local wide = n > 26
	x.gui.Size = UDim2.fromOffset((math.min(n, 26) * 10 + 26) * k, (if wide then 56 else 34) * k)
	x.label.TextSize = 16 * k
	x.label.Text = text
	x.spot.WorldPosition = p
	x.left = life or 2.4
	x.gui.Enabled = true
end
function Words.sayAt(who: any, p: Vector3)
	local l = lines[who]
	if l and l.left > 0 then
		l.spot.WorldPosition = p
	end
end

------------------------------------------------------------------------- слова промпта
-- Слово — табличка в мире: её размер в стадах, вдали она мельче, как настоящая вещь.
export type Tag = { gui: BillboardGui, label: TextLabel, back: Frame, spot: Attachment, p: Vector3, v: Vector3, fall: boolean, left: number, floor: number, used: boolean }
local tags: { Tag } = {}
local function tag(): Tag
	local spot = anchor()
	local gui = Ui.make("BillboardGui", nil, { Name = "Tag", Adornee = spot, AlwaysOnTop = false, LightInfluence = 0, MaxDistance = 160, Enabled = false, ResetOnSpawn = false })
	local back = Ui.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.plate, BackgroundTransparency = 0.1 })
	Ui.make("UICorner", back, { CornerRadius = UDim.new(0.18, 0) })
	local label = Ui.text(back, 0, 0, 0, 0, "", 40, C.text, "mono", { Position = UDim2.fromScale(0.06, 0.1), Size = UDim2.fromScale(0.88, 0.8), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	gui.Parent = Pool.folder
	return { gui = gui, label = label, back = back, spot = spot, p = Vector3.zero, v = Vector3.zero, fall = false, left = 0, floor = 0, used = false }
end
-- h — высота таблички в стадах. Кто взял слово, тот двигает его (Words.put) и отпускает (Words.free) или бросает (Words.drop).
function Words.take(text: string, p: Vector3, h: number, color: Color3?): Tag?
	for _, t in tags do
		if not t.used then
			t.used, t.fall, t.left, t.p = true, false, math.huge, p
			t.label.Text = text
			t.label.TextColor3 = color or C.text
			t.gui.Size = UDim2.fromScale(((utf8.len(text) or 5) * 0.62 + 0.5) * h, h)
			t.gui.AlwaysOnTop = false
			t.spot.WorldPosition = p
			t.gui.Enabled = true
			return t
		end
	end
	return nil
end
function Words.put(t: Tag, p: Vector3)
	t.p = p
	t.spot.WorldPosition = p
end
function Words.free(t: Tag)
	t.used = false
	t.gui.Enabled = false
end
function Words.drop(t: Tag, v: Vector3, floor: number, life: number)
	t.fall, t.v, t.floor, t.left = true, v, floor, life
end

function Words.start()
	for i = 1, 16 do
		floats[i] = float()
	end
	for i = 1, 18 do
		tags[i] = tag()
	end
end

function Words.step(dt: number, slow: number)
	for _, f in floats do
		if f.left > 0 then
			f.left -= dt * (0.4 + slow * 0.6)
			local k = 1 - math.max(0, f.left) / f.life
			local rise = LOOK[f.kind][4]
			-- выскочила, чуть присела, поплыла вверх
			local pop = if k < 0.1 then 0.6 + k * 6 elseif k < 0.2 then 1.2 - (k - 0.1) * 2 else 1
			f.gui.SizeOffset = Vector2.new(f.side * k / 460, 0.3 + (1 - (1 - k) ^ 3) * rise)
			f.label.TextSize = LOOK[f.kind][1] * Ui.unit() * pop
			local fade = math.clamp((k - 0.72) / 0.28, 0, 1)
			f.label.TextTransparency, f.stroke.Transparency = fade, fade
			if f.left <= 0 then
				f.gui.Enabled = false
			end
		end
	end
	for _, l in lines do
		if l.left > 0 then
			l.left -= dt
			if l.left <= 0 then
				l.gui.Enabled = false
			end
		end
	end
	dt *= slow
	for _, t in tags do
		if t.used and t.fall then
			t.left -= dt
			t.v -= Vector3.new(0, 34 * dt, 0)
			local p = t.p + t.v * dt
			if p.Y < t.floor then
				p = Vector3.new(p.X, t.floor, p.Z)
				t.v = Vector3.new(t.v.X * 0.6, math.abs(t.v.Y) * 0.3, t.v.Z * 0.6)
			end
			Words.put(t, p)
			if t.left <= 0 then
				Words.free(t)
			end
		end
	end
end

return Words
