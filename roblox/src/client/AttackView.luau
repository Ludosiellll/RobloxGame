--!strict
-- Удары громкой части. Рисунок на полу или на воде заполняется ровно к attack.hit по часам сервера.
-- Живот — круг и расходящаяся волна, канат и таран — полоса. Здесь же сам канат.

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Batch = require("./Batch")
local Burst = require("./Burst")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Attack = Store.Attack
type Strand = { beam: Beam, from: Attachment, to: Attachment, noose: Shapes.Group, on: boolean }

local AttackView = {}

local C = Look.color
local A = Config.attack
local LINE = Color3.fromRGB(255, 82, 48)
local FILL = Color3.fromRGB(255, 140, 60)
local FOAM = Color3.fromRGB(232, 244, 236)
local PARKED = CFrame.new(0, -260, 0)
local ARC = 28 -- частей в кольце
local PIECE = 5
local PIECES = math.ceil(A.ram.length / PIECE)
local LIFT, AFLOAT = 0.14, 0.55 -- над полом и над водой: поверхность качается, рисунок не должен в ней тонуть
local AFTER = 0.3 -- вспышка после удара

local disc: BasePart
local ring: { BasePart } = {}
local crest: { BasePart } = {}
local base: { BasePart } = {}
local sides: { BasePart } = {}
local fill: { BasePart } = {}
local strands: { Strand } = {}

local current: Attack? = nil
local seenSeq = -1
local kindShown = ""
local filled = 0
local sentAt = 0

local function flat(kind: "box" | "rod" | "egg", color: Color3, parent: Instance): BasePart
	local one = Vector3.one
	local spec: Shapes.Spec = { kind = kind, size = one, at = PARKED, color = color, glow = kind ~= "egg", alpha = 1 }
	return Shapes.part(spec, parent)
end

local function newStrand(folder: Instance, anchor: BasePart): Strand
	local from = Instance.new("Attachment")
	from.Parent = anchor
	local to = Instance.new("Attachment")
	to.Parent = anchor
	local beam = Instance.new("Beam")
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Width0 = 0.5
	beam.Width1 = 0.5
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(C.rope)
	beam.LightInfluence = 1
	beam.Segments = 12
	beam.Enabled = false
	beam.Parent = anchor
	local loop: { Shapes.Spec } = {}
	Shapes.ring(loop, 9, 1.5, 0.45, 0, C.rope)
	local noose = Shapes.group("Noose", loop, folder)
	Shapes.show(noose, false)
	return { beam = beam, from = from, to = to, noose = noose, on = false }
end

-- На чём лежит рисунок: на воде, если она выше пола.
local function surface(ctx: Ctx, x: number, z: number): number
	local water = Water.at(ctx.store.snapshot.water, ctx.store.now(), x, z)
	local floor = Water.floorAt(x, z, 0)
	return if water > floor then water + AFLOAT else floor + LIFT
end

local function hide()
	for _, list in { ring, crest, base, sides, fill } do
		for _, part in list do
			part.Transparency = 1
			Batch.move(part, PARKED)
		end
	end
	disc.Transparency = 1
	Batch.move(disc, PARKED)
	kindShown = ""
	filled = 0
end

local function circle(parts: { BasePart }, x: number, y: number, z: number, r: number, height: number, thick: number)
	local length = 2 * math.pi * r / #parts * 1.1
	for i, part in parts do
		local a = i / #parts * 2 * math.pi
		part.Size = Vector3.new(length, height, thick)
		Batch.move(part, CFrame.new(x + math.sin(a) * r, y, z + math.cos(a) * r) * CFrame.Angles(0, a, 0))
	end
end

local function alpha(parts: { BasePart }, value: number)
	for _, part in parts do
		part.Transparency = value
	end
end

-- Края рисунка совсем непрозрачные: полупрозрачное Roblox сортирует по серединам частей, и большой лист воды закрыл бы их собой.
-- Передний край заливки доходит до контура ровно в удар.
local function drawSlam(ctx: Ctx, a: Attack, now: number)
	local y = surface(ctx, a.x, a.z)
	if kindShown ~= "slam" then
		hide()
		kindShown = "slam"
		alpha(ring, 0)
		alpha(sides, 0)
		disc.Transparency = 0.45
	end
	local t = now - a.hit
	-- min: кадр мог перескочить через удар, круг всё равно должен стать полным
	local r = math.max(0.2, A.slam.radius * (1 + math.min(t, 0) / (a.hit - a.start)))
	if filled < A.slam.radius then
		filled = r
		disc.Size = Vector3.new(0.08, r * 2, r * 2)
		Batch.move(disc, CFrame.new(a.x, y - 0.04, a.z) * CFrame.Angles(0, 0, math.pi / 2))
	end
	if t < 0 then
		circle(ring, a.x, y, a.z, A.slam.radius, 0.12, 0.45)
		circle(sides, a.x, y, a.z, r, 0.14, 0.45)
		return
	end
	disc.Transparency = math.min(1, 0.2 + t / AFTER)
	alpha(ring, math.min(1, t / AFTER))
	alpha(sides, math.min(1, t / AFTER))
	-- волна: гребень в рост прыжка бежит от круга до конца
	r = A.slam.radius + A.slam.ringSpeed * t
	local left = 1 - (r - A.slam.radius) / (A.slam.ringTo - A.slam.radius)
	if left <= 0 then
		alpha(crest, 1)
		return
	end
	alpha(crest, 0.12 + 0.3 * (1 - left))
	circle(crest, a.x, y + 0.35, a.z, r, 1.5 + 0.9 * math.min(1, left * 2), 1.7)
end

local function strip(ctx: Ctx, a: Attack, width: number, now: number)
	local fx, fz = Geo.forward(a.yaw)
	local n = math.clamp(math.ceil(a.len / PIECE), 1, PIECES)
	local piece = a.len / n
	local function point(d: number): Vector3
		local x, z = a.x + fx * d, a.z + fz * d
		return Vector3.new(x, surface(ctx, x, z), z)
	end
	if kindShown ~= a.kind then
		hide()
		kindShown = a.kind
		for i = 1, n do
			local p, q = point((i - 1) * piece), point(i * piece)
			local cf = CFrame.lookAt((p + q) / 2, q)
			local long = (q - p).Magnitude + 0.1
			base[i].Size = Vector3.new(width, 0.06, long)
			base[i].Transparency = 0.72
			Batch.move(base[i], cf)
			for s = 0, 1 do
				local side = sides[i * 2 - s]
				side.Size = Vector3.new(0.4, 0.12, long)
				side.Transparency = 0
				Batch.move(side, cf * CFrame.new((s * 2 - 1) * width / 2, 0.02, 0))
			end
		end
		ring[1].Size = Vector3.new(width, 0.14, 0.45)
		ring[1].Transparency = 0
	end
	local t = now - a.hit
	local k = (1 + math.min(t, 0) / (a.hit - a.start)) * n
	for i = math.max(1, filled), n do
		local part = math.clamp(k - (i - 1), 0, 1)
		if part <= 0 then
			break
		end
		filled = if part < 1 then i else i + 1
		local p, q = point((i - 1) * piece), point(i * piece)
		local tip = p:Lerp(q, part)
		if (tip - p).Magnitude > 0.05 then
			fill[i].Transparency = 0.35
			fill[i].Size = Vector3.new(width - 0.4, 0.08, (tip - p).Magnitude)
			Batch.move(fill[i], CFrame.lookAt((p + tip) / 2, q) * CFrame.new(0, 0.03, 0))
			Batch.move(ring[1], CFrame.lookAt(tip, tip + (q - p)) * CFrame.new(0, 0.04, 0))
		end
	end
	if t >= 0 then
		local fade = math.min(1, t / AFTER)
		ring[1].Transparency = fade
		for i = 1, n do
			base[i].Transparency = 0.72 + 0.28 * fade
			fill[i].Transparency = 0.1 + 0.9 * fade
			sides[i * 2].Transparency = fade
			sides[i * 2 - 1].Transparency = fade
		end
	end
end

local function pick(ctx: Ctx, a: Attack)
	if a.seq == seenSeq then
		return
	end
	seenSeq = a.seq
	current = a
	hide()
	if a.kind == "rope" then
		sentAt = a.hit
	end
	if ctx.store.now() < a.hit - 0.3 then
		ctx.store:emit({ k = "warn", kind = a.kind, x = a.x, z = a.z, hit = a.hit })
	end
end

local function stretch(strand: Strand, a: Vector3, b: Vector3, slack: number, now: number)
	if not strand.on then
		strand.on = true
		strand.beam.Enabled = true
	end
	strand.from.WorldPosition = a
	strand.to.WorldPosition = b
	-- провисание вниз; натянутый канат дрожит
	strand.from.WorldAxis = Vector3.new(0, -1, 0)
	strand.to.WorldAxis = Vector3.new(0, 1, 0)
	strand.beam.CurveSize0 = slack + 0.3 * math.sin(now * 40)
	strand.beam.CurveSize1 = slack - 0.3 * math.sin(now * 40)
end

local function slacken(strand: Strand)
	if strand.on then
		strand.on = false
		strand.beam.Enabled = false
	end
	Shapes.show(strand.noose, false)
end

local function stepRope(ctx: Ctx, now: number)
	local used = 0
	if HostView.known() then
		local hand = HostView.hand().Position
		for id, p in ctx.store.snapshot.players do
			local root = if p.rope then ctx.store:root(id) else nil
			local strand = strands[used + 1]
			if root and p.rope and strand then
				used += 1
				stretch(strand, hand, root.Position, 0.4, now)
				Shapes.show(strand.noose, true)
				-- петля дёргается от каждого рывка пленника
				local fight = 1 + 0.12 * math.sin(p.rope.have * 2.4 + now * 20)
				Shapes.place(strand.noose, root.CFrame * CFrame.new(0, -0.2, 0) * CFrame.Angles(0.15 * fight, now * 1.5, 0))
			end
		end
		-- бросок: петля летит до конца полосы и, если никого нет, возвращается
		local a = current
		local t = now - sentAt
		if used == 0 and a and a.kind == "rope" and t > 0 and t < 0.7 then
			local fx, fz = Geo.forward(a.yaw)
			local reach = a.len * (if t < 0.22 then Ease.smooth(t / 0.22) else 1 - Ease.smooth((t - 0.22) / 0.48))
			local x, z = a.x + fx * reach, a.z + fz * reach
			local tip = Vector3.new(x, surface(ctx, x, z) + 1.2, z)
			used = 1
			stretch(strands[1], hand, tip, 1.5, now)
			Shapes.show(strands[1].noose, true)
			Shapes.place(strands[1].noose, CFrame.new(tip) * CFrame.Angles(0, now * 9, 0))
		end
	end
	for i = used + 1, #strands do
		slacken(strands[i])
	end
end

local function near(ctx: Ctx, x: number, z: number, range: number): number
	local root = ctx.store:root(ctx.store.id)
	return if root then math.clamp(1 - Geo.distance(root.Position.X, root.Position.Z, x, z) / range, 0, 1) else 0
end

function AttackView.start(ctx: Ctx)
	local folder = Instance.new("Folder")
	folder.Name = "Attack"
	disc = flat("rod", FILL, folder)
	for i = 1, ARC do
		ring[i] = flat("box", LINE, folder)
		crest[i] = flat("egg", FOAM, folder)
	end
	for i = 1, PIECES do
		base[i] = flat("box", LINE, folder)
		fill[i] = flat("box", FILL, folder)
		sides[i * 2 - 1] = flat("box", LINE, folder)
		sides[i * 2] = flat("box", LINE, folder)
	end
	local anchor = Shapes.part({ kind = "box", size = Vector3.one * 0.2, at = CFrame.new(0, 0, 0), color = C.rope, alpha = 1 }, folder)
	for i = 1, Config.maxPlayers do
		strands[i] = newStrand(folder, anchor)
	end
	folder.Parent = ctx.view

	ctx.store:onEvent("attack", function(e)
		pick(ctx, e.attack)
	end)
	ctx.store:changed("host", function(host)
		if host.attack then
			pick(ctx, host.attack)
		end
	end)
	ctx.store:changed("run", function(run, before)
		if before and before.id ~= run.id then
			seenSeq = -1
			current = nil
			hide()
		end
	end)
	ctx.store:onEvent("boom", function(e)
		local y = surface(ctx, e.x, e.z)
		local at = Vector3.new(e.x, y, e.z)
		local wet = y - AFLOAT > Water.floorAt(e.x, e.z, 0) + 0.3
		local power = near(ctx, e.x, e.z, 90)
		if e.kind == "slam" then
			-- на воде столб и пену поднимает Surge
			if not wet then
				Burst.spray("dust", 20, at, Vector3.new(0, 7, 0), 20, y - 1)
			end
			ctx.store:emit({ k = "shake", power = power, time = 0.8 })
		elseif e.kind == "ram" then
			Burst.spray(if wet then "foam" else "dust", 10, at, Vector3.new(0, 10, 0), 14, y - 1)
			ctx.store:emit({ k = "shake", power = power * 0.45, time = 1 })
		else
			ctx.store:emit({ k = "shake", power = power * 0.15, time = 0.2 })
		end
	end)
	ctx.store:onEvent("free", function(e)
		local root = ctx.store:root(e.id)
		if root then
			Burst.spray("splinter", 5, root.Position, Vector3.new(0, 10, 0), 12, root.Position.Y - 3)
		end
	end)
end

function AttackView.step(ctx: Ctx, _dt: number)
	local now = ctx.store.now()
	local a = current
	if a then
		local cancelled = now < a.hit and now > a.start + 0.5 and ctx.store.snapshot.host.attack == nil
		local life = if a.kind == "slam" then (A.slam.ringTo - A.slam.radius) / A.slam.ringSpeed + 0.1 else 0.8
		if cancelled or now > a.hit + life then
			current = nil
			hide()
		elseif a.kind == "slam" then
			drawSlam(ctx, a, now)
		else
			strip(ctx, a, if a.kind == "rope" then A.rope.width else A.ram.width, now)
		end
	end
	stepRope(ctx, now)
end

return AttackView
