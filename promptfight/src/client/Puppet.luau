--!strict
-- Живой боец: детали по чертежу Rig, походка, замах, удар, прыжок, сборка по кусочкам и развал.
local Rig = require("@game/ReplicatedStorage/Shared/Rig")
local Rules = require("@game/ReplicatedStorage/Shared/core/Rules")
local Shapes = require("./Shapes")

type Piece = { bit: Shapes.Bit, n: number, cf: CFrame, rest: CFrame, size: Vector3, far: Vector3, late: number, tag: string? }
export type Mood = { walk: number, wind: number, act: number, hurt: number, win: number, squash: number, y: number, dead: boolean }
export type Puppet = {
	rig: Rig.Rig, model: Model, parts: { Piece }, unit: number, grow: number, height: number, mood: Mood, frames: { CFrame }, scales: { number }, offs: { Vector3 },
	form: number, blink: boolean, open: number, shield: BasePart, glow: Highlight, flashT: number, at: CFrame, shown: boolean,
}

local Puppet = {}

local LEG4 = { true, false, false, true }

function Puppet.new(f: Rules.Fighter, unit: number, parent: Instance, calm: boolean?): Puppet
	local rig = Rig.build(f, calm)
	local model = Instance.new("Model")
	model.Name = "Fighter"
	local self: Puppet = {
		rig = rig, model = model, parts = {}, unit = unit, grow = 0, height = 0, mood = { walk = 0, wind = 0, act = 0, hurt = 0, win = 0, squash = 0, y = 0, dead = false }, frames = {}, scales = {}, offs = {},
		form = 1, blink = false, open = 1, shield = nil :: any, glow = Instance.new("Highlight"), flashT = 0, at = CFrame.identity, shown = true,
	}
	local _, scales = Rig.rest(rig)
	self.scales = scales
	for i, p in rig.pieces do
		local k = scales[p.n]
		for _, bit in Shapes.make(p.s, p.size * k, p.color, p.glow, model) do
			local a = i * 2.4
			table.insert(self.parts, {
				bit = bit, n = p.n, cf = CFrame.new(p.cf.Position * k) * p.cf.Rotation, rest = CFrame.identity, size = p.size, tag = p.tag,
				far = Vector3.new(math.cos(a) * (3 + i % 4), 2 + i % 5, math.sin(a) * (3 + i % 3)), late = (i % 12) / 24,
			})
		end
	end
	local shield = Instance.new("Part")
	shield.Shape = Enum.PartType.Ball
	shield.Material = Enum.Material.ForceField
	shield.Color = Color3.fromHex("#62b7ff")
	shield.Anchored, shield.CanCollide, shield.CanQuery, shield.CanTouch, shield.CastShadow = true, false, false, false, false
	shield.Transparency = 1
	shield.Parent = model
	self.shield = shield
	self.glow.FillColor = Color3.new(1, 1, 1)
	self.glow.FillTransparency = 0.25
	self.glow.OutlineTransparency = 1
	self.glow.DepthMode = Enum.HighlightDepthMode.Occluded
	self.glow.Enabled = false
	self.glow.Parent = model
	Puppet.scale(self, 1)
	model.Parent = parent
	return self
end

-- Размер меняет каждую деталь: дорого, поэтому только при росте.
function Puppet.scale(self: Puppet, grow: number)
	if math.abs(self.grow - grow) < 0.01 then
		return
	end
	self.grow = grow
	local f = self.rig.f
	local s = self.unit * f.scale * grow
	local wide = Vector3.new(s * f.wide, s, s * f.wide)
	for i, n in self.rig.nodes do
		self.offs[i] = n.at * (if n.p == 0 then 1 else self.scales[n.p]) * wide
	end
	for _, p in self.parts do
		local r = p.cf.Rotation
		-- ширину делим между осями детали по тому, куда они смотрят
		local function along(v: Vector3): number
			return math.sqrt((v.X * wide.X) ^ 2 + (v.Y * wide.Y) ^ 2 + (v.Z * wide.Z) ^ 2)
		end
		Shapes.resize(p.bit, Vector3.new(along(r.RightVector), along(r.UpVector), along(r.LookVector)))
		local at = p.bit.at
		p.rest = CFrame.new(p.cf.Position * wide) * r * CFrame.new(at.Position * s) * at.Rotation
	end
	self.height = self.rig.height * self.unit * grow
	self.shield.Size = Vector3.one * math.max(3.4 * s, self.height * 1.25)
end

local function squeeze(self: Puppet, tag: string, k: number)
	local f = self.rig.f
	local s = self.unit * f.scale * self.grow
	for _, p in self.parts do
		if p.tag == tag and (tag == "mouth" or p.n ~= self.rig.head) then
			Shapes.resize(p.bit, Vector3.new(s * f.wide, s * k, s * f.wide))
		end
	end
end

function Puppet.flash(self: Puppet)
	self.flashT = 0.12
end

-- at — ступни и поворот, t — часы, dt — кадр
function Puppet.pose(self: Puppet, at: CFrame, t: number, dt: number)
	self.at = at
	local R, m, F, offs = self.rig, self.mood, self.frames, self.offs
	local f = R.f
	local u = self.unit * f.scale * self.grow
	local w = m.walk * math.sin(t * 11)
	local fly = if f.fly then 1 else 0
	local hop = if f.plan == "blob" then math.abs(math.sin(t * 6)) * 0.32 * m.walk else math.abs(math.sin(t * 11)) * 0.07 * m.walk
	local turn: { [number]: CFrame } = {}
	for i, n in R.legs do
		local ahead = if #R.legs > 2 then LEG4[i] else i == 2
		turn[n] = CFrame.Angles(w * 0.75 * (if ahead then 1 else -1), 0, 0)
	end
	for i, n in R.wings do
		turn[n] = CFrame.Angles(0, 0, (if i == 2 then 1 else -1) * (math.sin(t * (if f.fly then 13 else 5)) * (if f.fly then 0.55 else 0.14) + 0.1 + m.wind * 0.5))
	end
	for i, n in R.tail do
		turn[n] = CFrame.Angles(0, math.sin(t * 4 - (i - 1) * 0.7) * (if f.plan == "serpent" then 0.3 else 0.22), 0)
	end
	for i, n in R.arms do
		local side = if i == 2 then 1 else -1
		turn[n] = CFrame.Angles(-w * 0.6 * side - m.wind * 1.9 * (if i == 2 then 1 else 0.4) - m.act * 1.3 - m.win * 2.7, 0, side * (0.12 + m.win * 0.3))
	end
	for _, n in R.wheels do
		turn[n] = CFrame.Angles(t * 7 * math.min(1, m.walk * 3), 0, 0)
	end
	if R.head > 0 then
		turn[R.head] = (R.nodes[R.head].turn or CFrame.identity) * (if f.flip then CFrame.identity else CFrame.Angles(m.wind * 0.3 - m.act * 0.3 + math.sin(t * 2.1) * 0.04, 0, 0))
	end
	F[1] = CFrame.new(0, (hop + fly * (0.45 + math.sin(t * 3) * 0.12) + m.y) * u, (m.act * 0.75 - m.wind * 0.3 - m.hurt * 0.25) * u) * CFrame.Angles(m.wind * -0.28 + m.act * 0.42 - m.hurt * 0.35, 0, math.sin(t * 40) * 0.05 * m.hurt)
	for i = 2, #R.nodes do
		local n = R.nodes[i]
		local cf = F[n.p] * CFrame.new(offs[i])
		F[i] = if turn[i] then cf * turn[i] else cf
	end
	-- дыхание и приземление двигают детали, размеров не трогая
	local breathe = math.sin(t * 3.2) * 0.018
	local tall, wide = 1 + breathe - m.squash * 0.28, 1 - breathe + m.squash * 0.22
	local form = self.form
	for _, p in self.parts do
		local cf = F[p.n] * p.rest
		local pos = cf.Position
		pos = Vector3.new(pos.X * wide, pos.Y * tall, pos.Z * wide)
		if form < 1 then
			local k = 1 - math.clamp((form - p.late) * 2, 0, 1)
			k *= k
			cf = CFrame.new(pos + p.far * k * u) * CFrame.Angles(k * 5, k * 4, 0) * cf.Rotation
		else
			cf = CFrame.new(pos) * cf.Rotation
		end
		Shapes.move(p.bit.part, at * cf)
	end
	local blink = m.dead or (t * 0.37) % 1 > 0.965
	if blink ~= self.blink then
		self.blink = blink
		squeeze(self, "eye", if blink then 0.12 else 1)
	end
	local open = math.floor((0.5 + m.wind * 1.2 + m.act * 1.5 + m.win) * 3 + 0.5) / 3
	if open ~= self.open then
		self.open = open
		squeeze(self, "mouth", open)
	end
	if self.shield.Transparency < 1 then
		Shapes.move(self.shield, at * CFrame.new(0, self.height * 0.5 + m.y * u, 0))
	end
	self.flashT -= dt
	local lit = self.flashT > 0
	if self.glow.Enabled ~= lit then
		self.glow.Enabled = lit
	end
end

function Puppet.shielded(self: Puppet, on: boolean, dt: number)
	local now, want = self.shield.Transparency, if on then 0.1 else 1
	if now ~= want then
		local k = now + (want - now) * math.min(1, dt * 10)
		self.shield.Transparency = if math.abs(k - want) < 0.03 then want else k
	end
end

-- Боец рассыпается: детали остаются, дальше их ведёт Fx.
function Puppet.shatter(self: Puppet): { BasePart }
	local out = {}
	for _, p in self.parts do
		table.insert(out, p.bit.part)
	end
	self.shield:Destroy()
	self.glow:Destroy()
	return out
end

function Puppet.destroy(self: Puppet)
	self.model:Destroy()
end

return Puppet
