--!strict
-- Надписи в мире: цифры урона с причиной, реплики и слова промпта, которые летают и рассыпаются. Всё заготовлено заранее.
local Pool = require("./Pool")
local Ui = require("../Ui")

local Words = {}
Words.top = 72 -- низ верхней плашки в единицах экрана: выше него надписи не заходят
Words.roof = 0 -- сколько ещё занято под плашкой: там стоит имя приёма
local C = Ui.C

local function anchor(): Attachment
	local a = Instance.new("Attachment")
	a.Name = "Word"
	a.Parent = workspace.Terrain
	return a
end

-- верх кадра занят полосами жизни: надпись опускаем под них. Возвращает, на сколько точек сдвинуть вниз
local function under(p: Vector3, up: number, half: number): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 0
	end
	local s = cam:WorldToViewportPoint(p)
	return if s.Z > 0 then math.max(0, (Words.top + Words.roof + 4) * Ui.unit() + half - (s.Y - up)) else 0 -- высокий боец верхом уходит за верх кадра целиком: сдвиг не ограничен
end

------------------------------------------------------------------------- цифры
-- key — чья цифра (боец): у каждого стоит одна, новая сменяет старую. Цифры первого уходят влево, второго вправо.
type Float = { gui: BillboardGui, label: TextLabel, stroke: UIStroke, spot: Attachment, left: number, life: number, p: Vector3, side: number, kind: string, key: any, dx: number, dy: number, low: number, wide: number, size: number }
local floats: { Float } = {}
local at = 0
local LOOK: { [string]: { any } } = { -- кегль, шрифт, жизнь, подъём в точках, важность
	num = { 28, "loud", 0.8, 26, 1 }, big = { 50, "loud", 1.2, 20, 3 }, note = { 20, "loud", 1.6, 16, 1 }, good = { 28, "loud", 1.1, 26, 2 }, title = { 25, "loud", 1.05, 8, 1 },
}
local BOX = 460
local function float(): Float
	local spot = anchor()
	local gui = Ui.make("BillboardGui", nil, { Name = "Float", Adornee = spot, Size = UDim2.fromOffset(BOX, 70), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, MaxDistance = 130, ResetOnSpawn = false })
	local label = Ui.text(gui, 0, 0, 0, 0, "", 26, C.text, "loud", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None })
	local stroke = Ui.make("UIStroke", label, { Color = C.light, Thickness = 3 })
	gui.Parent = Pool.folder
	return { gui = gui, label = label, stroke = stroke, spot = spot, left = 0, life = 1, p = Vector3.zero, side = 0, kind = "num", key = nil, dx = 0, dy = 0, low = 0, wide = 0, size = 26 }
end
type Line = { gui: BillboardGui, label: TextLabel, spot: Attachment, left: number, w: number, h: number, dy: number }
local lines: { [any]: Line } = {}

local function place(f: Float)
	local k = Ui.unit()
	local grow = 1 - math.max(0, f.left) / f.life
	local up = (1 - (1 - grow) ^ 3) * LOOK[f.kind][4] * k - f.low
	f.dx = f.side * (0.5 + grow * 0.5) * k
	f.dy = up - under(f.p, up, LOOK[f.kind][1] * 0.6 * k)
	f.gui.SizeOffset = Vector2.new(f.dx / (BOX * k), f.dy / (70 * k))
end
function Words.float(p: Vector3, text: string, kind: string, color: Color3?, key: any?)
	local look = LOOK[kind]
	local k = Ui.unit()
	local lane = 0
	for _, o in floats do
		if o.left > 0 and key and o.key == key then
			if LOOK[o.kind][5] > look[5] and o.left > o.life * 0.35 then
				return -- крупную цифру мелочь не перебивает
			end
			o.left = 0
			o.gui.Enabled = false
		elseif not key and o.left > o.life * 0.4 and (o.p - p).Magnitude < 5 then
			lane += 1 -- у босса бьют многие: встают лесенкой вниз, к полосе не лезут
		end
	end
	at = at % #floats + 1
	local f = floats[at]
	f.life, f.left, f.p, f.kind, f.key = look[3], look[3], p, kind, key
	f.side = if key then (if type(key) == "table" and key.side and key.side > 0 then 42 else -42) else 0
	local l = if key then lines[key] else nil
	f.low = if l and l.left > 0 then 56 * k else (lane % 4) * 44 * k -- говорит: цифра ниже реплики
	f.spot.WorldPosition = p
	Ui.write(f.label, text, look[1] * k, look[2])
	f.size = f.label.TextSize
	f.label.TextColor3 = color or C.text
	f.label.TextTransparency, f.stroke.Transparency = 0, 0
	f.stroke.Thickness = if look[1] > 30 then 4 * k else 3 * k
	f.wide = Ui.measure(text, look[1], look[2]) * k
	f.gui.Size = UDim2.fromOffset(BOX * k, 70 * k)
	f.gui.Enabled = true
	place(f)
end

------------------------------------------------------------------------- реплики
-- who — чья реплика. Говорит один: новая реплика закрывает чужую.
function Words.say(who: any, p: Vector3?, text: string?, life: number?)
	local l = lines[who]
	if not text or not p then
		if l then
			l.left = 0
			l.gui.Enabled = false
		end
		return
	end
	Words.hush()
	if not l then
		local spot = anchor()
		local gui = Ui.make("BillboardGui", nil, { Name = "Line", Adornee = spot, SizeOffset = Vector2.new(0, 0.62), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 160, ResetOnSpawn = false })
		local back = Ui.board(gui, 0, 0, 100, 60, "white", { shape = "board" })
		back.Size = UDim2.fromScale(1, 1)
		local label = Ui.text(back, 0, 0, 0, 0, "", 20, C.ink, "mono", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true })
		gui.Parent = Pool.folder
		l = { gui = gui, label = label, spot = spot, left = 0, w = 0, h = 0, dy = 0 }
		lines[who] = l
	end
	local x, k = l :: Line, Ui.unit()
	local n = utf8.len(text) or 20
	local wide = n > 26
	x.w, x.h = (if wide then math.max(230, Ui.measure(text, 20, "mono") * 0.62) else Ui.measure(text, 20, "mono")) * k + 36 * k, (if wide then 72 else 46) * k
	x.gui.Size = UDim2.fromOffset(x.w, x.h)
	Ui.write(x.label, text, 20 * k, "mono")
	x.left = life or 2.4
	x.gui.Enabled = true
	Words.sayAt(who, p)
end
function Words.hush()
	for _, l in lines do
		if l.left > 0 then
			l.left = 0
			l.gui.Enabled = false
		end
	end
end
function Words.sayAt(who: any, p: Vector3)
	local l = lines[who]
	if l and l.left > 0 then
		l.spot.WorldPosition = p
		local dy = l.h * 0.62 - under(p, l.h * 0.62, l.h / 2)
		if math.abs(dy - l.dy) > 0.5 then
			l.dy = dy
			l.gui.SizeOffset = Vector2.new(0, dy / l.h)
		end
	end
end

------------------------------------------------------------------------- слова промпта
-- Слово — табличка в мире: её размер в стадах, вдали она мельче, как настоящая вещь.
export type Tag = { gui: BillboardGui, label: TextLabel, back: Frame, spot: Attachment, p: Vector3, v: Vector3, fall: boolean, left: number, floor: number, used: boolean }
local tags: { Tag } = {}
local function tag(): Tag
	local spot = anchor()
	local gui = Ui.make("BillboardGui", nil, { Name = "Tag", Adornee = spot, AlwaysOnTop = false, LightInfluence = 0, MaxDistance = 160, Enabled = false, ResetOnSpawn = false })
	local back = Ui.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.label })
	local label = Ui.text(back, 0, 0, 0, 0, "", 40, C.text, "mono", { Position = UDim2.fromScale(0.06, 0.1), Size = UDim2.fromScale(0.88, 0.8), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	gui.Parent = Pool.folder
	return { gui = gui, label = label, back = back, spot = spot, p = Vector3.zero, v = Vector3.zero, fall = false, left = 0, floor = 0, used = false }
end
-- ширина таблички в долях её высоты: по настоящей ширине букв
function Words.wide(text: string): number
	return Ui.measure(text, 100, "mono") / 100 * 0.75 + 0.5
end
-- h — высота таблички в стадах. Кто взял слово, тот двигает его (Words.put) и отпускает (Words.free) или бросает (Words.drop).
function Words.take(text: string, p: Vector3, h: number, color: Color3?): Tag?
	for _, t in tags do
		if not t.used then
			t.used, t.fall, t.left, t.p = true, false, math.huge, p
			t.label.Text = text
			t.label.TextColor3 = color or C.text
			t.gui.Size = UDim2.fromScale(Words.wide(text) * h, h)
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

-- Слова промпта горкой: стоят рядами, как были написаны, подпрыгивают и садятся вместе, поэтому читаются до конца.
type Heap = { tags: { Tag }, off: { Vector2 }, p: Vector3, v: Vector3, floor: number, left: number }
local heaps: { Heap } = {}
local ROW = 8 -- ширина ряда в высотах таблички
local function set(x: Heap)
	local cam = workspace.CurrentCamera
	local right = if cam then cam.CFrame.RightVector else Vector3.xAxis
	for k, t in x.tags do
		Words.put(t, x.p + right * x.off[k].X + Vector3.new(0, x.off[k].Y, 0))
	end
end
function Words.heap(list: { string }, p: Vector3, v: Vector3, h: number, floor: number, life: number, color: Color3?)
	local row1: { string } = {}
	local rows, wide = { row1 }, { 0 }
	for _, w in list do
		local size = Words.wide(w) + 0.2
		if wide[#rows] > 0 and wide[#rows] + size > ROW then
			local more: { string } = {}
			table.insert(rows, more)
			table.insert(wide, 0)
		end
		table.insert(rows[#rows], w)
		wide[#rows] += size
	end
	h = math.min(h, h * 2.1 / #rows)
	local heap: Heap = { tags = {}, off = {}, p = Vector3.new(p.X, floor, p.Z), v = v, floor = floor, left = life }
	for r, row in rows do
		local x = -wide[r] / 2
		for _, w in row do
			local size = Words.wide(w) + 0.2
			local t = Words.take(w, p, h, color)
			if t then
				t.gui.AlwaysOnTop = true
				table.insert(heap.tags, t)
				table.insert(heap.off, Vector2.new((x + size / 2) * h, (#rows - r + 0.6) * 1.14 * h))
			end
			x += size
		end
	end
	set(heap)
	table.insert(heaps, heap)
end
function Words.sweep()
	for _, heap in heaps do
		for _, t in heap.tags do
			Words.free(t)
		end
	end
	table.clear(heaps)
end
local function stepHeaps(dt: number)
	for i = #heaps, 1, -1 do
		local x = heaps[i]
		x.left -= dt
		if x.left <= 0 then
			for _, t in x.tags do
				Words.free(t)
			end
			table.remove(heaps, i)
			continue
		end
		x.v -= Vector3.new(0, 34 * dt, 0)
		x.p += x.v * dt
		if x.p.Y < x.floor then
			x.p = Vector3.new(x.p.X, x.floor, x.p.Z)
			x.v = Vector3.new(x.v.X * 0.5, math.abs(x.v.Y) * 0.3, x.v.Z * 0.5)
		end
		set(x)
	end
end

-- Что написано в мире прямо сейчас, для проверок: место, размер и сдвиг на экране (dy вверх).
function Words.seen(): { any }
	local out = {}
	for _, f in floats do
		if f.left > 0 then
			table.insert(out, { text = f.label.Text, p = f.p, w = f.wide, h = LOOK[f.kind][1] * 0.8 * Ui.unit(), dx = f.dx, dy = f.dy, studs = false })
		end
	end
	for _, l in lines do
		if l.left > 0 then
			table.insert(out, { text = l.label.Text, p = l.spot.WorldPosition, w = l.w, h = l.h, dx = 0, dy = l.dy, studs = false })
		end
	end
	for _, t in tags do
		if t.used then
			table.insert(out, { text = t.label.Text, p = t.p, w = t.gui.Size.X.Scale, h = t.gui.Size.Y.Scale, dx = 0, dy = 0, studs = true, flies = not t.gui.AlwaysOnTop })
		end
	end
	return out
end

function Words.start()
	for i = 1, 16 do
		floats[i] = float()
	end
	for i = 1, 18 do
		tags[i] = tag()
	end
end

-- после камеры: она тряслась от удара, и цифра могла заехать на полосы
function Words.settle()
	for _, f in floats do
		if f.left > 0 then
			place(f)
		end
	end
end

function Words.step(dt: number, slow: number)
	for _, f in floats do
		if f.left > 0 then
			f.left -= dt * (0.4 + slow * 0.6)
			local k = 1 - math.max(0, f.left) / f.life
			-- выскочила, чуть присела, поплыла вверх
			local pop = if k < 0.1 then 0.6 + k * 6 elseif k < 0.2 then 1.2 - (k - 0.1) * 2 else 1
			place(f)
			f.label.TextSize = f.size * pop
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
	stepHeaps(dt)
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
