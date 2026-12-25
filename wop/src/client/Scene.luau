--!strict
-- Декорации условия арены вокруг ринга: ставит набор из Fight/Sets, пока камера смотрит на ринг, и убирает потом. Видит их только этот игрок.
-- Смена без рывка: старое опускается, новое встаёт по две вещи за кадр, свет и пол перетекают. Стоящие вещи кадр не занимают.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Conds = require("@game/ReplicatedStorage/Shared/data/Conds")
local Duel = require("./Fight/Duel")
local Fx = require("./Fx")
local Kit = require("@game/ReplicatedStorage/Shared/data/Kit") :: { [string]: any }
local Pool = require("./Fight/Pool")
local Sets = require("./Fight/Sets")
local State = require("./State")
local Things = require("./Fight/Things")
local Ui = require("./Ui")

type Bit = { part: BasePart, at: CFrame, pool: Pool.Bit?, stock: string? }
type Piece = { o: Sets.Item, bits: { Bit }, at: CFrame, t: number, h: number, out: boolean, done: boolean, beat: number }
type Mote = { b: Pool.Bit, x: number, y: number, z: number, s: number, t: number }

local Scene = {}
Scene.on = false -- камера снимает ринг: говорит Camera
Scene.key = "" -- что стоит сейчас: условие, место, сторона камеры
local V, rad, M = Vector3.new, math.rad, Enum.Material
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local folder = Instance.new("Folder")
folder.Name = "Scene"

local chip = Fx.chip
Scene.CHIP = {
	mud = chip("ball", M.SmoothPlastic, V(0.26, 0.26, 0.26), { grav = 26, up = 8, speed = 5, splat = true, life = 0.9, color = "#4a4f24" }),
	leaf = chip("box", M.SmoothPlastic, V(0.24, 0.05, 0.38), { grav = 5, up = 6, speed = 5, drag = 2.4, flutter = true, life = 1.4, color = "#8fd04a" }),
	steam = chip("ball", M.SmoothPlastic, V(0.7, 0.7, 0.7), { grav = -5, up = 3, speed = 3, drag = 2.6, life = 1, spin = 0, trans = 0.6, color = "#ffffff" }),
	snow = chip("ball", M.SmoothPlastic, V(0.2, 0.2, 0.2), { grav = 14, up = 5, speed = 4, life = 0.7, color = "#ffffff" }),
	ice = chip("wedge", M.Ice, V(0.12, 0.34, 0.28), { grav = 26, up = 6, speed = 8, bounce = 0.3, life = 1, color = "#dff4ff" }),
	sand = chip("ball", M.SmoothPlastic, V(0.34, 0.34, 0.34), { grav = 3, up = 2, speed = 4, drag = 3.4, life = 0.6, trans = 0.35, color = "#f0cf8c" }),
	star = chip("box", M.Neon, V(0.13, 0.13, 0.13), { grav = -3, up = 5, speed = 6, drag = 2, life = 1.2, color = "#ffe9a0" }),
	stone = chip("box", M.Slate, V(0.26, 0.2, 0.24), { grav = 32, up = 6, speed = 6, bounce = 0.3, life = 1, color = "#8d8a94" }),
	junk = chip("cyl", M.Metal, V(0.12, 0.34, 0.34), { grav = 30, up = 9, speed = 7, bounce = 0.55, life = 1.2, spin = 14, color = "#b9a27a" }),
	paper = chip("box", M.SmoothPlastic, V(0.46, 0.04, 0.34), { grav = 4, up = 7, speed = 6, drag = 2.8, flutter = true, life = 1.6, color = "#ffffff" }),
	water = chip("ball", M.Glass, V(0.24, 0.24, 0.24), { grav = 26, up = 9, speed = 5, splat = true, trans = 0.2, color = "#8fd4ff" }),
	food = chip("ball", M.SmoothPlastic, V(0.24, 0.24, 0.24), { grav = 26, up = 8, speed = 6, bounce = 0.4, life = 1.1, color = "#ffd28a" }),
} :: { [string]: any }

local set: Sets.Set? = nil
local cond = ""
local face, foot, yard, u = CFrame.identity, -0.5, false, 1.6
local pieces: { Piece } = {}
local queue: { Sets.Item } = {}
local motes: { Mote } = {}
local tiles: { [string]: Color3 } = {}
local clock, jolt, jets, sum = 0, 0, 0, 0
local rnd = Random.new(3)
local board: TextLabel? = nil

------------------------------------------------------------------------- детали
local stock: { [string]: { BasePart } } = { box = {}, ball = {}, cyl = {} }
local function plain(shape: string): BasePart
	local old = table.remove(stock[shape])
	if old then
		return old
	end
	local p = Instance.new("Part")
	p.Shape = if shape == "ball" then Enum.PartType.Ball elseif shape == "cyl" then Enum.PartType.Cylinder else Enum.PartType.Block
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = Pool.AWAY
	p.Parent = folder
	return p
end

-- вещь набора: детали и их места от точки опоры
local function build(o: Sets.Item): { Bit }
	local bits: { Bit } = {}
	local size = o.size
	if size then
		local p = plain(o.n)
		p.Size, p.Color, p.Material, p.Transparency = if yard then V(size.X * 1.75, size.Y, size.Z * 1.75) else size, hex(o.color or "#ffffff"), o.mat or M.SmoothPlastic, o.trans or 0
		return { { part = p, at = CFrame.identity, stock = o.n } :: Bit }
	end
	local k = o.k * (if yard then 1.7 else 1)
	if o.n:sub(1, 5) == "prop:" then
		local props = ReplicatedStorage:FindFirstChild("Props")
		local from = props and props:FindFirstChild(o.n:sub(6))
		if from and from:IsA("Model") then
			local m = from:Clone()
			local _, box = m:GetBoundingBox()
			m:ScaleTo(k / math.max(box.X, box.Y, box.Z))
			local pivot = m:GetPivot()
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					p.CastShadow = false
					table.insert(bits, { part = p, at = pivot:ToObjectSpace(p.CFrame) })
					p.CFrame = Pool.AWAY
					p.Parent = folder
				end
			end
			m:Destroy()
		end
		return bits
	end
	-- лепка: строки «сетка, размер, место, цвет»; низ ставим в ноль
	local rows: { { any } } = {}
	if o.n:sub(1, 4) == "kit:" then
		for i, name in o.n:sub(5):split("+") do
			local e = Kit[name]
			if e then
				table.insert(rows, { "kit:" .. name, e.size, e.at, 0, if i == 1 or o.n:find("so_ball") then o.color or "#ffffff" else "#ffb43c", if name:find("glow") then M.Neon else nil })
			end
		end
	else
		local key = Things.sculpt((o.n:gsub("^=", "")))
		local main: string? = nil
		for _, r in if key then Things.list[key] else {} do
			local c = r[5]
			if o.color and c ~= "#ffffff" and (main == nil or main == c) then -- перекрасить главный цвет
				main, c = c, o.color
			end
			table.insert(rows, { r[1], r[2], r[3], 0, c, r[6] })
		end
	end
	local low: Vector3, high: Vector3 = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	for _, r in rows do
		low, high = low:Min(r[3] - r[2] / 2) :: Vector3, high:Max(r[3] + r[2] / 2) :: Vector3
	end
	local box = high - low
	local scale = k / math.max(box.X, box.Y, box.Z, 0.01)
	local base = V((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)
	for _, r in rows do
		local b = Pool.take(r[1], r[2] * scale, hex(r[5]), r[6], nil, true) :: Pool.Bit
		table.insert(bits, { part = b.part, at = CFrame.new((r[3] - base) * scale), pool = b })
	end
	return bits
end
local function free(p: Piece)
	for _, b in p.bits do
		if b.pool then
			Pool.give(b.pool)
		elseif b.stock then
			Pool.shift(b.part, Pool.AWAY)
			local gui = b.part:FindFirstChildOfClass("SurfaceGui")
			if gui then
				gui.Enabled = false
			end
			table.insert(stock[b.stock], b.part)
		else
			b.part:Destroy()
		end
	end
	table.clear(p.bits)
end

-- лежит на настиле, а не стоит вокруг
local function flat(o: Sets.Item): boolean
	return o.size ~= nil and math.abs(o.z) < 7
end
-- где вещь стоит. На площадке Двора трибуны по углам, поэтому всё уходит в проходы между ними
local function spot(o: Sets.Item): CFrame
	local x, z, y = o.x, o.z, o.y or 0
	if yard then
		if flat(o) then
			x, z = x * 1.75, z * 1.75
		elseif math.abs(x) > 11 then
			x, z = math.sign(x) * 30, (z + 7) * 1.5
		else
			x, z = x * 1.05, z * 2.6 - 3
		end
		y *= if flat(o) then 1 else 1.7
	end
	return face * CFrame.new(x, (if flat(o) then 0 else foot) + y, z) * CFrame.Angles(0, rad(o.yaw or 0), 0) * CFrame.Angles(rad(o.pitch or 0), 0, rad(o.roll or 0))
end

local function chalk(p: BasePart): TextLabel
	local gui = p:FindFirstChildOfClass("SurfaceGui")
	if gui then
		gui.Enabled = true
		return gui:FindFirstChildOfClass("TextLabel") :: TextLabel
	end
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0.4
	local l = Ui.text(g, 0, 0, 0, 0, "", 90, WHITE, "black", { Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.8), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	g.Parent = p
	return l
end

type Plate = { parts: { BasePart }, now: Color3, to: Color3, seen: number }
local plates: { [string]: Plate } = {} -- настил, земля, задник
local pads: { BasePart } = {} -- ямы под бойцами
-- сколько деталей добавил набор
function Scene.count(): number
	local n = #motes
	for _, p in pieces do
		n += #p.bits
	end
	for _, p in plates do
		n += if p.parts[1].Transparency < 1 then #p.parts else 0
	end
	for _, p in pads do
		n += if p.Position.Y > -100 then 1 else 0
	end
	return n
end
local LIMIT = 38 -- и ещё две ямы под бойцами
local function place(o: Sets.Item): Piece?
	if o.pc and Pool.small then
		return nil
	end
	local p: Piece = { o = o, bits = build(o), at = spot(o), t = 0, h = (if o.size then o.size.Y else o.k * 1.1) + math.max(0, o.y or 0) + 1, out = false, done = false, beat = -1 }
	if Pool.small and Scene.count() + #p.bits > LIMIT then -- лишнее телефону не ставим: в наборе главное идёт первым
		for _, b in p.bits do
			Pool.shift(b.part, Pool.AWAY)
		end
		free(p)
		return nil
	end
	if o.act == "board" and p.bits[1] then
		local l = chalk(p.bits[1].part)
		l.Text = "2 × 2 = 5"
		board = l
	end
	table.insert(pieces, p)
	return p
end

-------------------------------------------------------------- пол, задник и свет
local grade: ColorCorrectionEffect? = nil
local glow = { key = hex("#ffe6c4"), rim = hex("#a9c0ff"), tint = WHITE, sat = 0, dark = 0 } -- как сейчас
local PLAIN = table.clone(glow)
local aim = table.clone(glow)
local settled = true

local function lay(name: string, shape: string, look: { any }?, frames: { CFrame }, sizes: { Vector3 })
	local p = plates[name]
	if not look then
		if p then
			p.seen = 0
		end
		return
	end
	if not p then
		p = { parts = {}, now = WHITE, to = WHITE, seen = 0 }
		for i in frames do
			p.parts[i] = plain(shape)
			p.parts[i].Transparency = 1
		end
		plates[name] = p
	end
	p.to = hex(look[1])
	if p.parts[1].Transparency >= 1 then
		p.now = p.to
	end
	p.seen = 1
	for i, part in p.parts do
		part.Material, part.Size, part.Color = look[2], sizes[i], p.now
		Pool.shift(part, frames[i])
	end
end
local UPRIGHT = CFrame.Angles(0, 0, rad(90))
local function ground(s: Sets.Set?)
	settled = false
	if not s then
		for _, p in plates do
			p.seen = 0
		end
		aim = table.clone(PLAIN)
		return
	end
	lay("disc", "cyl", if yard then s.floor else nil, { face * CFrame.new(0, 0.02, 0) * UPRIGHT }, { V(0.1, 43, 43) })
	lay("floor", "box", if yard then nil else s.floor, { face }, { V(23, 0.1, 13) })
	lay("ground", "box", if yard then nil else s.ground, { face * CFrame.new(0, foot - 0.1, 2) }, { V(46, 0.2, 40) })
	local w = if yard then nil else s.wall
	local h = if w then w[3] else 1
	lay("wall", "box", w, { face * CFrame.new(0, foot + h / 2, -13), face * CFrame.new(-19, foot + h / 2, -8.6) * CFrame.Angles(0, rad(42), 0), face * CFrame.new(19, foot + h / 2, -8.6) * CFrame.Angles(0, rad(-42), 0) }, { V(29, h, 0.4), V(13, h, 0.4), V(13, h, 0.4) })
	local r = if yard then 12 else 6
	lay("line", "cyl", { s.line, M.SmoothPlastic }, { face * CFrame.new(0, 0.05, 0) * UPRIGHT }, { V(0.06, r, r) })
	lay("spot", "cyl", s.floor, { face * CFrame.new(0, 0.06, 0) * UPRIGHT }, { V(0.06, r * 0.93, r * 0.93) })
	aim = { key = hex(s.key), rim = hex(s.rim), tint = hex(s.tint), sat = s.sat or 0, dark = s.dark or 0 }
end
local function far(a: Color3, b: Color3): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end
local function melt(dt: number)
	if settled then
		return
	end
	local k, busy = 1 - math.exp(-dt * 7), false
	for _, p in plates do
		local gone, was = 1 - p.seen, p.parts[1].Transparency
		if far(p.now, p.to) > 0.01 or math.abs(was - gone) > 0.001 then
			busy = true
			p.now = p.now:Lerp(p.to, k)
			local t = if math.abs(was - gone) < 0.06 then gone else was + (gone - was) * k
			for _, part in p.parts do
				part.Color, part.Transparency = p.now, t
				if t >= 1 then
					Pool.shift(part, Pool.AWAY)
				end
			end
		end
	end
	if far(glow.key, aim.key) + far(glow.rim, aim.rim) + far(glow.tint, aim.tint) + math.abs(glow.sat - aim.sat) + math.abs(glow.dark - aim.dark) > 0.01 then
		busy = true
		glow.key, glow.rim, glow.tint = glow.key:Lerp(aim.key, k), glow.rim:Lerp(aim.rim, k), glow.tint:Lerp(aim.tint, k)
		glow.sat += (aim.sat - glow.sat) * k
		glow.dark += (aim.dark - glow.dark) * k
		Fx.mood(glow.key, glow.rim)
		if grade then
			grade.TintColor, grade.Saturation, grade.Brightness, grade.Enabled = glow.tint, glow.sat, glow.dark, true
		end
	elseif grade and not set then
		grade.Enabled = false
	end
	settled = not busy
end

------------------------------------------------------------------------- воздух
local function air(a: Sets.Air?)
	for _, m in motes do
		Pool.give(m.b)
	end
	table.clear(motes)
	if not a then
		return
	end
	for i = 1, if Pool.small then math.min(8, math.ceil(a.n * 0.6)) else a.n do
		local b = Pool.take(a.shape, a.size * (if yard then 1.6 else 1) * (0.7 + rnd:NextNumber() * 0.6), hex(a.colors[(i - 1) % #a.colors + 1]), a.mat, a.trans)
		if b then
			table.insert(motes, { b = b, x = rnd:NextNumber() * 2 - 1, y = rnd:NextNumber(), z = rnd:NextNumber(), s = 0.7 + rnd:NextNumber() * 0.6, t = rnd:NextNumber() * 20 })
		end
	end
end
-- всё летает за бойцами: перед ними воздух чист
local function drift(s: Sets.Set, dt: number)
	local W, H, D = if yard then 24 else 12.6, if yard then 14 else 8.5, if yard then 20 else 10
	local how, spin = s.air.how, s.air.size.Z > 0.2
	for i, m in motes do
		m.t += dt * m.s
		local t = m.t
		local x, y, z, turn = m.x * W, m.y * H, -1.5 - m.z * D, CFrame.identity
		if how == "fall" then
			y = H - (t * 1.5 + m.y * H) % H
			x += math.sin(t * 1.7 + i) * 0.9
			turn = CFrame.Angles(t * 1.3, t, math.sin(t * 2) * 0.8)
		elseif how == "rain" then
			y = H - (t * 17 + m.y * H) % H
		elseif how == "rise" then
			y = (t * 1.4 + m.y * H) % H
			x += math.sin(t * 2.3 + i) * 0.4
			turn = CFrame.Angles(t * 2, t, 0)
		elseif how == "steam" then
			local all = s.jet or { { 0, 0, -9 } }
			local j = all[(i - 1) % #all + 1]
			local k = (t * 0.32 + m.y) % 1
			x, y, z = j[1] * (if yard then 1.05 else 1) + math.sin(t + i) * 0.35 * k, j[2] + foot + k * 4.4, j[3] * (if yard then 2.6 else 1)
		elseif how == "fly" then
			x += math.sin(t * 0.6 + i) * 1.8
			y = 0.8 + m.y * 4.6 + math.sin(t * 1.1 + i * 2) * 0.7
			z += math.cos(t * 0.5 + i) * 1.2
		elseif how == "drift" then
			x = (m.x + 1 + t * 0.03) % 2 * W - W
			y = 0.6 + m.y * H + math.sin(t * 0.5 + i) * 0.3
			turn = CFrame.Angles(0, 0, t * 0.6)
		elseif how == "blow" then
			x = (m.x + 1 + t * 0.55) % 2 * W - W
			y = 0.3 + m.y * H * 0.62 + math.sin(t * 2.2 + i) * 0.3
			turn = CFrame.Angles(if spin then t * 3 else 0, 0, math.sin(t * 2.2 + i) * 0.16)
		elseif how == "fog" then
			x = (m.x + 1 + t * 0.05) % 2 * W - W
			y = 0.3 + m.y * 1.1
			z = -7.6 - m.z * 4
		elseif how == "spots" then -- зайчики от шара бегут по заднику
			local q = t * 0.7 + i * 1.9
			x, y, z = math.sin(q) * W, 1 + (math.sin(q * 0.63 + i) * 0.5 + 0.5) * H, if yard then -30 else -12.6
		end
		Pool.move(m.b, face * CFrame.new(x, y, z) * turn)
	end
end

-------------------------------------------------------------------------- вещи
local PALETTE = { "#ff4fa0", "#4f7bff", "#ffb02e", "#3fc98f", "#b45fff" }
local function live(p: Piece, dt: number)
	local o = p.o
	local act = o.act
	p.t += dt
	local k = math.min(1, p.t / (if p.out then 0.25 else 0.45))
	if k >= 1 and not p.out and not act and jolt <= 0 and p.done then
		return
	end
	p.done = k >= 1 and jolt <= 0
	local e = if p.out then k * k else 1 - (1 - k) ^ 3
	local up = if p.out then -e * p.h else (e - 1) * p.h + math.sin(k * math.pi) * 0.25
	local a = o.a or 0
	local t = clock + a * 1.7
	if jolt > 0 and not flat(o) then
		up += math.abs(math.sin(clock * 17 + o.x)) * jolt * 0.55
	end
	local more = CFrame.identity
	if act == "peek" then
		up += (math.clamp(math.sin(t * 0.8) * 2, -1, 1) - 1) * o.k * 0.32
	elseif act == "hang" then
		more = CFrame.Angles(math.sin(t * 1.2) * 0.04, 0, math.sin(t * 1.4) * (0.07 + jolt * 0.35))
	elseif act == "float" then
		up += math.sin(t * 0.9) * 0.35
		more = CFrame.Angles(math.sin(t * 0.7) * 0.14, math.sin(t * 0.4) * 0.5, math.sin(t * 0.8) * 0.16)
	elseif act == "spin" then
		more = CFrame.Angles(0, clock * 1.4, 0)
	elseif act == "shake" then
		if jolt > 0 or t % 4.2 < 0.7 then
			more = CFrame.Angles(0, 0, math.sin(clock * 46) * 0.05)
			up += math.abs(math.sin(clock * 23)) * 0.1
		end
	elseif act == "beat" then
		up += math.abs(math.sin(clock * 6.6)) * 0.22
	elseif act == "fire" then
		more = CFrame.Angles(math.sin(t * 13) * 0.02, 0, math.sin(t * 17) * 0.02)
	elseif act == "flag" then
		more = CFrame.new(0, 2.2, 0) * CFrame.Angles(math.sin(t * 1.6) * 0.07 + 0.06, 0, math.sin(t * 1.1) * 0.03) * CFrame.new(0, -2.2, 0)
	elseif act == "tile" then
		local beat = math.floor(clock * 1.66)
		if beat ~= p.beat and p.bits[1] then
			p.beat = beat
			local key = PALETTE[(beat + a) % #PALETTE + 1]
			tiles[key] = tiles[key] or hex(key):Lerp(hex("#2b2350"), 0.42)
			p.bits[1].part.Color = tiles[key]
		end
	end
	local x = 0
	if act == "roll" or act == "swim" then
		local w = if yard then 20 else 13
		x = (clock * (if act == "roll" then 2.6 else 1.5) + w) % (2 * w) - w - o.x
		if act == "roll" then
			up += math.abs(math.sin(clock * 3.1)) * 0.8
			more = CFrame.Angles(0, 0, -clock * 2.6)
		end
	end
	local at = CFrame.new((face:VectorToWorldSpace(V(x, up, 0)))) * p.at * more
	for _, b in p.bits do
		if b.pool then
			Pool.move(b.pool, at * b.at)
		else
			Pool.shift(b.part, at * b.at)
		end
	end
end

----------------------------------------------------------------- бойцы и условие
-- Условие видно на самих бойцах: кому плохо — вязнет глубже, кому хорошо — почти не замечает.
local function weigh(d: Duel.Duel, s: Sets.Set)
	local c = Conds.by[cond]
	local rise, drag = {}, {}
	for i, a in d.A do
		local tags = a.own.tags or {}
		local n = 0
		for _, tag in if c then c.up else {} do
			n += if tags[tag] then 1 else 0
		end
		for _, tag in if c then c.down else {} do
			n -= if tags[tag] then 1 else 0
		end
		local k = if n > 0 then 0.25 elseif n < 0 then 1.7 else 1
		rise[i] = (s.rise or 0) * k
		drag[i] = 1 - (1 - (s.drag or 1)) * math.min(1.3, k)
	end
	d.fx.rise, d.fx.drag, d.fx.set = rise, drag, cond
end
local walk = { 0, 0 }
local function feet(d: Duel.Duel, s: Sets.Set, dt: number)
	local wet = (s.rise or 0) < -0.2
	for i, a in d.A do
		local seen = not a.gone and not a.hidden and a.vanish <= 0
		if s.step and seen and a.speed > 1.1 and a.y < 0.15 then
			walk[i] -= dt * math.min(3, a.speed)
			if walk[i] <= 0 then
				walk[i] = 1.1
				Fx.throw(Scene.CHIP[s.step], Duel.point(d, a.x, 0.1, a.z), Vector3.zero, if wet then 3 else 2, WHITE, d.u, 0.45)
			end
		end
		if wet then -- яма, в которой он стоит
			local p = pads[i] or plain("cyl")
			pads[i] = p
			local r = (a.r * 2 + 1.2) * d.u
			if math.abs(p.Size.Y - r) > 0.1 then
				p.Size = V(0.05, r, r)
			end
			local c = hex(s.floor[1]):Lerp(Color3.new(0, 0, 0), 0.22)
			if p.Color ~= c then
				p.Color, p.Material, p.Transparency = c, s.floor[2], 0
			end
			Pool.shift(p, if seen and a.y < 0.5 then d.cf * CFrame.new(a.x * d.u, 0.08 + i * 0.004, a.z * d.u) * UPRIGHT else Pool.AWAY)
		end
	end
end

function Scene.event(d: Duel.Duel, k: string, who: number, v: any)
	local s = set
	if not s or not d.near or d.fx.set ~= cond then
		return
	end
	if k == "hurt" then
		local hurt = v.d or 0
		local big = v.big or hurt >= 12
		local a = d.A[who]
		if s.hit and a and (big or hurt >= 5) then
			Fx.throw(Scene.CHIP[s.hit], if (s.rise or 0) < 0 then Duel.point(d, a.x, 0.2, a.z) else Duel.body(d, who, 0.45), V(a.side * 0.5, 0.6, 0), if big then 9 else 4, hex(s.floor[1]), d.u, if big then 1.1 else 0.7)
		end
		if big then
			jolt = math.max(jolt, 0.7)
			jets = 0
		end
		if s.board and board and hurt > 0 then -- доска складывает урон столбиком
			local n = math.floor(hurt + 0.5)
			sum += n
			board.Text = if sum == n then `0 + {n} = {n}` else `{sum - n} + {n} = {sum}`
		end
	elseif k == "ko" or k == "legend" then
		jolt = 1.2
		jets = 0
	end
end

-- пар бьёт струёй из-под плиты: сам раз в несколько секунд и на каждый сильный удар
local function blast(s: Sets.Set, dt: number)
	if not s.jet or #queue > 0 then
		return
	end
	jets -= dt
	if jets <= 0 then
		jets = 4.5 + rnd:NextNumber() * 3
		for i = 3, 4 do
			local j = s.jet[i]
			if j then
				Fx.throw(Scene.CHIP.steam, face * V(j[1] * (if yard then 2 else 1), j[2], j[3] * (if yard then 2 else 1)), V(0, 1, 0), 6, WHITE, u, 2)
			end
		end
	end
end

------------------------------------------------------------------- что показать
local function want(d: Duel.Duel?): (string, number, number)
	if not Scene.on then
		return "", 0, 1
	end
	if d then
		local st = State.stages[d.id]
		return d.m.cond or st and st.cond or "", d.place, if d.place > 0 then 1 else d.cam
	end
	local s, mine = State.own()
	if s and s.cond then
		return s.cond, s.place, if s.place == 0 and mine == 2 then -1 else 1
	end
	return "", 0, 1
end

local function swap(name: string, where: number, side: number)
	for _, p in pieces do
		if not p.out then
			p.out, p.t = true, 0
		end
	end
	table.clear(queue)
	board, sum, jolt = nil, 0, 0
	for _, p in pads do
		Pool.shift(p, Pool.AWAY)
	end
	local s = Sets[name]
	set, cond = s, name
	if s then
		yard, u = where == 0, if where == 0 then 3 else 1.6
		foot = if yard then -1.2 else -0.5
		face = Duel.stage(where) * CFrame.Angles(0, if side > 0 then 0 else math.pi, 0)
		for _, o in s.items do
			table.insert(queue, o)
		end
	end
	ground(s)
	air(if s then s.air else nil)
end

function Scene.step(dt: number, d: Duel.Duel?)
	local name, where, side = want(d)
	local key = if Sets[name] then `{name} {where} {side}` else ""
	if key ~= Scene.key then
		Scene.key = key
		if d and key == "" then
			d.fx.rise, d.fx.drag, d.fx.set = nil, nil, nil
		end
		swap(name, where, side)
	end
	if key == "" and #pieces == 0 and settled then
		return
	end
	clock += dt
	jolt = math.max(0, jolt - dt * 1.6)
	melt(dt)
	local leaving = false
	for i = #pieces, 1, -1 do
		local p = pieces[i]
		leaving = leaving or p.out
		live(p, dt)
		if p.out and p.t >= 0.25 then
			free(p)
			table.remove(pieces, i)
		end
	end
	for _ = 1, 2 do -- не больше двух вещей за кадр и не раньше, чем уйдут старые
		local o = if leaving then nil else table.remove(queue, 1)
		local p = if o then place(o) else nil
		if p then
			live(p, 0)
		end
	end
	local s = set
	if s then
		drift(s, dt)
		blast(s, dt)
		if d then
			if d.fx.set ~= cond then
				weigh(d, s)
			end
			feet(d, s, dt * d.rate)
		end
	end
end

-- для проверок: стоящие детали набора (без настила и воздуха), вещи без деталей, всего деталей
function Scene.parts(): { BasePart }
	local out = {}
	for _, p in pieces do
		for _, b in if flat(p.o) then {} else p.bits do
			table.insert(out, b.part)
		end
	end
	for _, part in if plates.wall and plates.wall.seen > 0 then plates.wall.parts else {} do
		table.insert(out, part)
	end
	return out
end
function Scene.missing(): string
	local out = {}
	for _, p in pieces do
		if #p.bits == 0 and p.o.n:sub(1, 5) ~= "prop:" then
			table.insert(out, p.o.n)
		end
	end
	return table.concat(out, " ")
end

function Scene.start()
	folder.Parent = workspace
	local g = Instance.new("ColorCorrectionEffect")
	g.Name, g.Enabled = "SceneTint", false
	g.Parent = Lighting
	grade = g
	local first: { [string]: number } = { box = 14, ball = 2, cyl = 7 }
	for shape, n in first do -- запас заранее, чтобы посреди боя не создавать
		local new = {}
		for i = 1, n do
			new[i] = plain(shape)
		end
		stock[shape] = new
	end
end

return Scene
