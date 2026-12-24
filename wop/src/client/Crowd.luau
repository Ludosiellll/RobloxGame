--!strict
-- Зрители: фигурки из пяти деталей за рингом и на трибунах площадки. Подпрыгивают на ударах, скандируют, держат плакаты с промптами.
-- Детали созданы один раз, двигаются по трети за кадр. На больших экранах площадки — оба промпта и счёт.
local CollectionService = game:GetService("CollectionService")

local Arena = require("./Arena")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Pool = require("./Fight/Pool")
local State = require("./State")
local Ui = require("./Ui")

type Fan = { parts: { BasePart }, at: { Vector3 }, home: CFrame, jump: number, vy: number, phase: number, side: number, k: number, away: boolean }
type Board = { part: Part, label: TextLabel, fan: number }
local Crowd = {}
local fans: { Fan } = {}
local boards: { Board } = {}
local V = Vector3.new
local N = if Pool.small then 22 else 40
local rnd = Random.new(7)
local where = "" -- за каким рингом сидят
local mood, chant = 0, 0
local seen: Arena.Duel? = nil

local function part(size: Vector3, color: Color3, kind: Enum.MeshType): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, color, size
	local m = Instance.new("SpecialMesh")
	m.MeshType = kind
	m.Parent = p
	p.CFrame = Pool.AWAY
	p.Parent = Pool.folder
	return p
end
-- туловище, голова, два глаза; место каждой детали от ступней
-- четыре телосложения и пять уборов: круглый, коробка, жердь, крепыш; кепка, ухо, ирокез, рог, наушники
type Build = { body: Enum.MeshType, head: Enum.MeshType, size: { Vector3 }, at: { Vector3 } }
local BALL, BRICK, WEDGE = Enum.MeshType.Sphere, Enum.MeshType.Brick, Enum.MeshType.Wedge
local BUILDS: { Build } = {
	{ body = BALL, head = BALL, size = { V(1.5, 2, 1.2), V(1.2, 1.15, 1.1) }, at = { V(0, 0.95, 0), V(0, 2.2, 0.05) } },
	{ body = BRICK, head = BRICK, size = { V(1.25, 1.5, 0.85), V(1.15, 0.95, 0.95) }, at = { V(0, 0.8, 0), V(0, 2.05, 0) } },
	{ body = BALL, head = BALL, size = { V(0.95, 2.7, 0.85), V(0.9, 1.05, 0.9) }, at = { V(0, 1.3, 0), V(0, 2.95, 0.05) } },
	{ body = BALL, head = BRICK, size = { V(1.95, 1.8, 1.35), V(0.95, 0.85, 0.85) }, at = { V(0, 0.9, 0), V(0, 1.95, 0.05) } },
}
local HATS: { { kind: Enum.MeshType, size: Vector3, at: Vector3 } } = { -- at от макушки
	{ kind = BRICK, size = V(1.05, 0.26, 1.35), at = V(0, -0.08, 0.16) }, { kind = WEDGE, size = V(0.3, 0.65, 0.5), at = V(0.34, 0.1, 0) },
	{ kind = BRICK, size = V(0.18, 0.5, 1), at = V(0, 0.12, -0.05) }, { kind = WEDGE, size = V(0.28, 0.75, 0.45), at = V(0, 0.24, 0.1) },
	{ kind = BRICK, size = V(1.4, 0.45, 0.36), at = V(0, -0.5, 0) },
}

local function make()
	local colors = { "#f0c9a0", "#c98f5f", "#8a5636", "#59b83c", "#7d5bb0", "#4d86d1", "#ffcf33", "#ff8fc0" }
	local shirts = {}
	for _, a in Factions do
		if type(a) == "table" and a.color then
			table.insert(shirts, a.color)
		end
	end
	table.sort(shirts)
	local dusk = Color3.fromHex("#2c2a3a") -- зрители в тени: ярче всех те, кто дерётся
	for i = 1, N do
		local k = 0.85 + rnd:NextNumber() * 0.4
		local skin = Color3.fromHex(colors[rnd:NextInteger(1, #colors)])
		local b = BUILDS[(i * 3 + i // 5) % #BUILDS + 1]
		local top = b.at[2] + V(0, b.size[2].Y / 2, 0)
		local eye = b.at[2] + V(0, 0.1, b.size[2].Z / 2 - (if b.head == BALL then 0.06 else 0))
		local hat = HATS[(i * 2 + i // 4) % #HATS + 1]
		local shirt = Color3.fromHex(shirts[i % #shirts + 1])
		local f: Fan = { parts = {}, at = { b.at[1], b.at[2], eye + V(0.2, 0, 0), eye - V(0.2, 0, 0), top + hat.at }, home = Pool.AWAY, jump = 0, vy = 0, phase = rnd:NextNumber() * 6, side = i % 2 + 1, k = k, away = true }
		f.parts = {
			part(b.size[1] * k, shirt:Lerp(dusk, 0.35), b.body), part(b.size[2] * k, skin:Lerp(dusk, 0.2), b.head),
			part(V(0.17, 0.26, 0.12) * k, Color3.fromHex("#15181a"), BALL), part(V(0.17, 0.26, 0.12) * k, Color3.fromHex("#15181a"), BALL),
			part(hat.size * k, Color3.fromHex(shirts[(i * 3 + 1) % #shirts + 1]):Lerp(dusk, 0.25), hat.kind),
		}
		fans[i] = f
	end
	for i = 1, 2 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, Color3.fromHex("#f2efe8"), V(3.8, 1.5, 0.12)
		p.CFrame = Pool.AWAY
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.PixelsPerStud, gui.LightInfluence = Enum.NormalId.Back, 45, 0.6
		local label = Ui.text(gui, 0, 0, 0, 0, "", 40, Ui.C.ink, "mono", { Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.84), TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		gui.Parent = p
		p.Parent = Pool.folder
		boards[i] = { part = p, label = label, fan = ({ 1, 11 })[i] } -- с краёв: в середине кадра бой
	end
end

-- Рассадка. У ринга базы — буквой П: за дальним от камеры краем и по бокам, у площадки — по трибунам.
local function sit(place: number, ring: CFrame, cam: number)
	for i, f in fans do
		if place == 0 then
			f.home = Places.seat((i * 7) % Places.SEATS)
			f.k = f.k
		else
			local face = ring * CFrame.Angles(0, if cam > 0 then 0 else math.pi, 0)
			if i <= 11 then
				f.home = face * CFrame.new((i - 6) * 2.3, -0.2, -11.2 + math.abs(i - 6) * 0.1)
			else
				local n = i - 12
				local side, row, step = n % 2 * 2 - 1, n // 12, n % 12 // 2 -- по шесть вдоль бока, второй ряд только на сильных устройствах
				f.home = if row < 2 then face * CFrame.new(side * (15.4 + row * 2.3), -0.2, -8 + step * 2.6 + row * 1.2) * CFrame.Angles(0, -side * 1.35, 0) else Pool.AWAY
			end
		end
		f.away = false
	end
end

local screens: { [Instance]: { gui: SurfaceGui, a: TextLabel, b: TextLabel, s: TextLabel } } = {}
local function screen(p: Instance)
	if not p:IsA("BasePart") or screens[p] then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.ZOffset, gui.Enabled = "Bout", Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0, 2, false
	local old = p:FindFirstChildOfClass("SurfaceGui")
	if old then
		gui.Face = old.Face
	end
	local f = Ui.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.C.plate })
	local function line(y: number, h: number): TextLabel
		return Ui.text(f, 0, 0, 0, 0, "", 60, Ui.C.text, "mono", { Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.92, h), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local a, s, b = line(0.06, 0.3), line(0.38, 0.22), line(0.64, 0.3)
	s.FontFace = Ui.font.black
	gui.Parent = p
	screens[p] = { gui = gui, a = a, b = b, s = s }
end

local function show(d: Arena.Duel?)
	if d then
		for i, b in boards do
			local r = if i % 2 == 1 then d.m.a else d.m.b
			b.label.Text = r.prompt
			b.part.Color = Color3.fromHex("#f2efe8"):Lerp(State.color(r.ai), 0.25)
		end
	end
	local pad: Arena.Duel? = nil
	for _, x in Arena.duels do
		if x.place == 0 then
			pad = x
		end
	end
	for _, s in screens do
		s.gui.Enabled = pad ~= nil
		if pad then
			s.a.Text, s.b.Text = pad.m.a.prompt, pad.m.b.prompt
			s.a.TextColor3, s.b.TextColor3 = State.color(pad.m.a.ai), State.color(pad.m.b.ai)
			s.s.Text = `{pad.m.score[1]} : {pad.m.score[2]}`
		end
	end
end

-- все, кто болеет за side (0 — все), подпрыгивают
function Crowd.cheer(power: number, side: number?)
	mood = math.max(mood, power)
	for _, f in fans do
		if (side or 0) == 0 or f.side == side then
			f.vy = math.max(f.vy, (3 + rnd:NextNumber() * 5) * power)
		end
	end
end

local function event(d: Arena.Duel, k: string, who: number, v: any)
	if d ~= seen or not d.near then
		if k == "open" or k == "close" then
			show(seen)
		end
		return
	end
	if k == "hurt" and v.big then
		Crowd.cheer(0.8, 3 - who)
		State.play("ooh", 0.95 + rnd:NextNumber() * 0.15, 0.35)
	elseif k == "legend" then
		Crowd.cheer(1.2)
		State.play("cheer", 1.1, 0.4)
	elseif k == "ko" or k == "win" then
		Crowd.cheer(1.7, if k == "win" then who else 0)
	elseif k == "glitch" and not v.off then
		Crowd.cheer(0.6)
		State.play("laugh", nil, 0.4)
		chant = if v.key == "crowd" then 12 else chant
	elseif k == "jail" then
		State.play(if v.ok then "cheer" else "sigh", nil, 0.5)
		Crowd.cheer(if v.ok then 1.2 else 0.2)
	elseif k == "cage" then
		State.play("laugh", 0.9, 0.5)
	end
end

local turn = 0
function Crowd.step(dt: number)
	if #fans == 0 then
		return
	end
	local d = Arena.focus(75)
	if d and d.place > 0 and not d.mine and not d.near then
		d = nil
	end
	local yard = State.yard
	local raid = d == nil and yard ~= nil and yard.boss ~= nil
	local key = if d then `{d.place} {d.cam}` elseif raid then "raid" else ""
	if d ~= seen then
		seen = d
		show(d)
	end
	if key ~= where then
		where = key
		if key == "" then
			for _, f in fans do
				f.home, f.away = Pool.AWAY, false
			end
		else
			sit(if d then d.place else 0, if d then d.cf else Places.ring(0), if d then d.cam else 1)
		end
	end
	mood = math.max(0, mood - dt * 0.8)
	chant = math.max(0, chant - dt)
	turn = (turn + 1) % 3
	local now = State.now()
	local s = dt * 3
	for i = turn + 1, N, 3 do
		local f = fans[i]
		if f.away then
			continue
		end
		local up = 0
		if f.home.Position.Y > -100 then
			f.vy -= 26 * s
			f.jump += f.vy * s
			if f.jump <= 0 then
				f.jump = 0
				-- в такт скандированию или просто переминаются
				f.vy = if chant > 0 and math.sin(now * 10) > 0.6 then 5 elseif mood > 0.5 and rnd:NextNumber() < 0.3 then 4 + mood * 2 else 0
			end
			up = f.jump
		else
			f.away = true
		end
		local lean = math.sin(now * 2.1 + f.phase) * 0.07
		local at = f.home * CFrame.new(0, up, 0) * CFrame.Angles(0, math.sin(now * 0.7 + f.phase) * 0.15, lean)
		for n, p in f.parts do
			Pool.shift(p, if f.away then Pool.AWAY else at * CFrame.new(f.at[n] * f.k))
		end
	end
	for i, b in boards do
		local f = fans[b.fan]
		if f and (i - 1) % 3 == turn then
			Pool.shift(b.part, if f.away then Pool.AWAY else f.home * CFrame.new(0, 4.1 + f.jump + math.sin(now * 3 + i) * 0.12, 0.3) * CFrame.Angles(0, 0, math.sin(now * 2.4 + i) * 0.1))
		end
	end
end

function Crowd.start()
	make()
	Arena.on(event)
	CollectionService:GetInstanceAddedSignal("BigScreen"):Connect(screen)
	for _, p in CollectionService:GetTagged("BigScreen") do
		screen(p)
	end
end

return Crowd
