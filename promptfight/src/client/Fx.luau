--!strict
-- Всё мелкое и быстрое: брызги, слова над бойцами, реплики, обломки, клавиши под ногами.
local UserInputService = game:GetService("UserInputService")

local Places = require("@game/ReplicatedStorage/Shared/Places")
local Shapes = require("./Shapes")
local Ui = require("./Ui")

local Fx = {}
local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace
Fx.folder = folder
local away = CFrame.new(0, -4000, 0)

------------------------------------------------------------------------- брызги
type Bit = { part: BasePart, left: number, life: number, p: Vector3, v: Vector3, size: number, spin: number, floor: number, off: boolean }
local bits: { Bit } = {}
local COUNT = if UserInputService.TouchEnabled then 90 else 170
for i = 1, COUNT do
	local p = Shapes.plain("Part", Vector3.one * 0.3, away, Color3.new(1, 1, 1), folder)
	p.CastShadow = false
	bits[i] = { part = p, left = 0, life = 1, p = Vector3.zero, v = Vector3.zero, size = 1, spin = 0, floor = 0, off = true }
end
local at = 0

-- u — сколько стадов в единице боя: на большой арене и брызги крупнее
function Fx.burst(p: Vector3, color: Color3, n: number, speed: number, u: number, size: number?, up: number?)
	if UserInputService.TouchEnabled then
		n = math.ceil(n * 0.6)
	end
	for _ = 1, n do
		at = at % COUNT + 1
		local b = bits[at]
		local a, c = math.random() * 6.28, math.random() * 1.2
		local k = speed * math.cos(c) * (0.4 + math.random() * 0.7)
		b.life = 0.45 + math.random() * 0.5
		b.left, b.p, b.floor, b.off = b.life, p, p.Y - 1.3 * u, false
		b.v = Vector3.new(math.cos(a) * k, math.sin(c) * speed * (up or 1) + 1.5, math.sin(a) * k) * u
		b.size = (size or 0.22) * (0.5 + math.random()) * u
		b.spin = math.random() * 6
		b.part.Color = color
		b.part.Size = Vector3.one * b.size
	end
end

local function stepBits(dt: number)
	for _, b in bits do
		if b.left > 0 then
			b.left -= dt
			b.v -= Vector3.new(0, 60 * dt, 0)
			b.p += b.v * dt
			if b.p.Y < b.floor then
				b.p = Vector3.new(b.p.X, b.floor, b.p.Z)
				b.v = Vector3.new(b.v.X * 0.7, -b.v.Y * 0.35, b.v.Z * 0.7)
			end
			b.spin += dt * 6
			Shapes.move(b.part, CFrame.new(b.p) * CFrame.Angles(b.spin, b.spin * 0.7, 0))
		elseif not b.off then
			b.off = true
			Shapes.move(b.part, away)
		end
	end
end

------------------------------------------------------------------------- обломки
type Shard = { part: BasePart, cf: CFrame, v: Vector3, w: Vector3, floor: number, left: number }
local shards: { Shard } = {}
function Fx.shatter(model: Model, parts: { BasePart }, u: number, floor: number)
	model.Parent = folder
	for _, p in parts do
		table.insert(shards, { part = p, cf = p.CFrame, v = Vector3.new((math.random() - 0.5) * 9, 3 + math.random() * 7, (math.random() - 0.5) * 7) * u, w = Vector3.new(math.random(), math.random(), math.random()) * 8, floor = floor + 0.18 * u, left = 4.5 })
	end
	task.delay(5, function()
		model:Destroy()
	end)
end
-- Падает целиком, не разваливаясь: уточки.
function Fx.fall(model: Model, parts: { BasePart }, u: number, floor: number)
	model.Parent = folder
	local v = Vector3.new((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2) * u
	local low = math.huge
	for _, p in parts do
		low = math.min(low, p.Position.Y - p.Size.Y / 2)
	end
	for _, p in parts do
		table.insert(shards, { part = p, cf = p.CFrame, v = v, w = Vector3.zero, floor = floor + p.Position.Y - low, left = 4 })
	end
	task.delay(4.6, function()
		model:Destroy()
	end)
end
local function stepShards(dt: number, slow: number)
	dt *= slow
	for i = #shards, 1, -1 do
		local s = shards[i]
		s.left -= dt
		if s.left <= 0 or not s.part.Parent then
			shards[i] = shards[#shards]
			shards[#shards] = nil
			continue
		end
		if s.left > 1 then
			s.v -= Vector3.new(0, 70 * dt, 0)
			local p = s.cf.Position + s.v * dt
			if p.Y < s.floor then
				p = Vector3.new(p.X, s.floor, p.Z)
				s.v = Vector3.new(s.v.X * 0.72, math.abs(s.v.Y) * 0.38, s.v.Z * 0.72)
				s.w *= 0.6
			end
			s.cf = CFrame.new(p) * s.cf.Rotation * CFrame.Angles(s.w.X * dt, s.w.Y * dt, 0)
			Shapes.move(s.part, s.cf)
		else
			s.part.Transparency = 1 - s.left
		end
	end
end

------------------------------------------------------------------------ надписи
type Float = { gui: BillboardGui, label: TextLabel, spot: Attachment, left: number, life: number, side: number }
local floats: { Float } = {}
local nextFloat = 0
for i = 1, 26 do
	local spot = Instance.new("Attachment")
	spot.Name = "Word"
	spot.Parent = workspace.Terrain
	local gui = Ui.make("BillboardGui", nil, { Name = "Word", Adornee = spot, Size = UDim2.fromOffset(260, 50), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, MaxDistance = 100, ResetOnSpawn = false })
	local label = Ui.text(gui, 0, 0, 260, 50, "", 30, Ui.C.white, true, { TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, TextWrapped = false })
	Ui.make("UIStroke", label, { Color = Ui.C.ink, Thickness = 3 })
	gui.Parent = folder
	floats[i] = { gui = gui, label = label, spot = spot, left = 0, life = 1, side = 0 }
end
local BIG, WORD = Ui.C.sun, Ui.C.white
-- kind: big — важное, word — слово помельче, иначе число урона
function Fx.float(p: Vector3, text: string, kind: string?, life: number?)
	nextFloat = nextFloat % #floats + 1
	local f = floats[nextFloat]
	-- соседние надписи встают лесенкой
	local lane = 0
	for _, o in floats do
		if o ~= f and o.left > o.life * 0.45 and (o.spot.WorldPosition - p).Magnitude < 8 then
			lane += 1
		end
	end
	f.spot.WorldPosition = p
	f.life = life or 0.9
	f.left, f.side = f.life, (math.random() - 0.5) * 30
	f.label.Text = text
	f.label.TextSize = if kind == "big" then 40 elseif kind == "word" then 22 else 30
	f.label.TextColor3 = if kind == "big" then BIG else WORD
	f.gui.StudsOffset = Vector3.zero
	f.label.Position = UDim2.fromOffset(0, -(lane % 4) * 28)
	f.gui.Enabled = true
end
local function stepFloats(dt: number)
	for _, f in floats do
		if f.left > 0 then
			f.left -= dt
			local k = 1 - math.max(0, f.left) / f.life
			f.gui.SizeOffset = Vector2.new(f.side * k / 260, 0.4 + k * 1.3)
			local fade = if k > 0.7 then (k - 0.7) / 0.3 else 0
			f.label.TextTransparency = fade
			local stroke = f.label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = fade
			end
			if f.left <= 0 then
				f.gui.Enabled = false
			end
		end
	end
end

-- Реплика над бойцом. who — любой ключ, у каждого своя.
type Line = { gui: BillboardGui, label: TextLabel, spot: Attachment, left: number }
local lines: { [any]: Line } = {}
function Fx.say(who: any, p: Vector3?, text: string?, life: number?)
	local l = lines[who]
	if not text or not p then
		if l then
			l.left = 0
			l.gui.Enabled = false
		end
		return
	end
	if not l then
		local spot = Instance.new("Attachment")
		spot.Parent = workspace.Terrain
		local gui = Ui.make("BillboardGui", nil, { Name = "Line", Adornee = spot, Size = UDim2.fromOffset(240, 58), SizeOffset = Vector2.new(0, 0.55), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 320, ResetOnSpawn = false })
		local back = Ui.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.C.paper, round = 14 })
		local label = Ui.text(back, 10, 4, 220, 50, "", 17, Ui.C.ink, true, { TextXAlignment = Enum.TextXAlignment.Center })
		gui.Parent = folder
		l = { gui = gui, label = label, spot = spot, left = 0 }
		lines[who] = l
	end
	local width = math.clamp(utf8.len(text) or 20, 8, 24) * 10 + 24
	l.gui.Size = UDim2.fromOffset(width, if (utf8.len(text) or 0) > 24 then 58 else 38)
	l.label.Size = UDim2.new(0, width - 20, 1, -8)
	l.spot.WorldPosition = p
	l.label.Text = text
	l.left = life or 2.6
	l.gui.Enabled = true
end
function Fx.sayAt(who: any, p: Vector3)
	local l = lines[who]
	if l and l.left > 0 then
		l.spot.WorldPosition = p
	end
end

------------------------------------------------------------------------ клавиши
type Cap = { part: BasePart, at: CFrame, d: number, to: number, unit: number }
local boards: { [number]: { Cap } } = {}
local moving: { [Cap]: boolean } = {}
local function board(i: number): { Cap }
	local list = boards[i]
	if not list then
		list = {}
		local desk = workspace:FindFirstChild("Desk")
		local model = desk and desk:FindFirstChild(if i == 0 then "Centre" else `Base{i}`)
		local keys = model and model:FindFirstChild("Keys")
		if keys then
			for n in Places.keys do
				local p = keys:FindFirstChild(`K{n}`)
				if p and p:IsA("BasePart") then
					list[n] = { part = p, at = p.CFrame, d = 0, to = 0, unit = Places.list[i].unit }
				end
			end
			if #list == #Places.keys then
				boards[i] = list
			end
		end
	end
	return list
end
Fx.board = board
function Fx.press(place: number, x: number, z: number, d: number)
	local caps = board(place)
	for n, k in Places.keys do
		if math.abs(k.x - x) < k.w / 2 and math.abs(k.z - z) < 0.59 and caps[n] then
			caps[n].to = math.max(caps[n].to, d)
			moving[caps[n]] = true
		end
	end
end
function Fx.tap(place: number)
	local caps = board(place)
	local c = caps[math.random(math.max(1, #caps))]
	if c then
		c.to = 0.22
		moving[c] = true
	end
end
local function stepKeys(dt: number)
	for c in moving do
		c.d += (c.to - c.d) * math.min(1, dt * 18)
		c.to = math.max(0, c.to - dt * 2.4)
		if c.to == 0 and c.d < 0.004 then
			c.d = 0
			moving[c] = nil
		end
		Shapes.move(c.part, c.at * CFrame.new(0, 0, -c.d * c.unit))
	end
end

Fx.slow = 1
function Fx.step(dt: number)
	stepBits(dt)
	stepShards(dt, Fx.slow)
	stepFloats(dt)
	stepKeys(dt)
	for _, l in lines do
		if l.left > 0 then
			l.left -= dt
			if l.left <= 0 then
				l.gui.Enabled = false
			end
		end
	end
end

return Fx
