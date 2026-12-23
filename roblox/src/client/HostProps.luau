--!strict
-- Вещи в лапах моржа. Два набора: для заглушки — крупные, у ладони; для модели — под пальцы из клипов, места даёт WalrusMaw.grip.
-- Всё заводится сразу: посреди игры новых тел не появляется.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shapes = require("./Shapes")

export type Held = { [string]: CFrame } -- вещь → где она
export type Props = {
	holder: Model,
	groups: { [string]: Shapes.Group },
	bellows: Shapes.Group,
}

local HostProps = {}

local C = Look.color
local RED = Color3.fromRGB(176, 58, 46)
local CREAM = Color3.fromRGB(235, 221, 188)
local FOLDS = 10
local FOLD = 0.4 -- толщина складки: в сжатых мехах они заходят друг за друга

local box, egg, ball, rod = Shapes.box, Shapes.egg, Shapes.ball, Shapes.rod

local function loop(): { Shapes.Spec }
	local out: { Shapes.Spec } = {}
	Shapes.ring(out, 10, 1.7, 0.42, 0, C.rope)
	return out
end

-- Для модели: стоит прямо, лицом к −z, начало там же, где в tools/walrus/props.py.
local function fitted(): { [string]: { Shapes.Spec } }
	local half = {
		box(0.45, 2, 1.4, 0, 0, 0, RED),
		box(0.5, 0.16, 1.46, 0, 0.8, 0, C.gold),
		box(0.5, 0.16, 1.46, 0, -0.8, 0, C.gold),
		ball(0.24, 0, 0.3, -0.7, CREAM),
		ball(0.24, 0, -0.1, -0.7, CREAM),
		ball(0.24, 0, -0.5, -0.7, CREAM),
	}
	return {
		cup = {
			rod(0.92, 0.8, 0, 0, 0, C.rope),
			rod(1.06, 0.2, 0, 0.32, 0, C.rope),
			rod(0.86, 0.06, 0, 0.42, 0, C.ochreDark),
			box(0.16, 0.46, 0.36, 0, 0, -0.6, C.rope),
		},
		teapot = {
			egg(1.9, 1.5, 1.9, 0, -0.1, 0, C.teal),
			rod(0.9, 0.22, 0, 0.56, 0, C.gold),
			ball(0.28, 0, 0.8, 0, C.gold),
			rod(0.26, 1.3, 0, 0.2, -1.15, C.gold, -55, 0, 0),
			box(0.2, 0.2, 1.3, 0, 1.15, 0, C.leather),
			box(0.16, 0.7, 0.16, 0, 0.8, 0.6, C.gold),
			box(0.16, 0.7, 0.16, 0, 0.8, -0.6, C.gold),
		},
		ladle = {
			rod(0.18, 2.6, 0, -1, -0.1, C.plank),
			egg(0.95, 0.6, 0.95, 0, -2.35, -0.1, C.gold),
		},
		key = {
			rod(0.2, 1.5, 0, 0, -0.95, C.gold, 90, 0, 0),
			box(0.16, 0.5, 0.4, 0, -0.2, -1.55, C.gold),
			box(0.2, 1.3, 0.5, 0, 0, 0, C.gold),
		},
		accordionL = half,
		accordionR = half,
		blanket = {
			box(2.2, 0.3, 1.6, 0, 0, 0, C.teal),
			box(2.1, 0.22, 1.5, 0, 0.24, 0, C.rope),
			box(2.24, 0.12, 0.3, 0, 0.12, -0.6, C.ochre),
		},
		loop = loop(),
	}
end

-- Для заглушки: начало у ладони.
local function drawn(): { [string]: { Shapes.Spec } }
	return {
		cup = {
			rod(1.5, 1.5, 0, 0, 0, C.rope),
			rod(1.25, 0.1, 0, 0.74, 0, C.ochreDark),
			box(0.25, 0.8, 0.9, 0, 0, 0.95, C.rope),
			rod(2.1, 0.18, 0, -0.8, 0, C.teal),
		},
		teapot = {
			egg(2.1, 1.7, 2.1, 0, 0, 0, C.teal),
			rod(1.1, 0.3, 0, 0.85, 0, C.gold),
			rod(0.35, 1.5, 0, 0.35, -1.25, C.gold, -50, 0, 0),
			box(0.25, 0.3, 1.4, 0, 1.25, 0.2, C.leather),
		},
		ladle = {
			rod(0.26, 4, 0, -0.9, 0, C.plank),
			egg(1.1, 0.8, 1.1, 0, -2.9, 0, C.gold),
		},
		key = {
			rod(0.3, 1.8, 0, 0, -0.8, C.gold, 90, 0, 0),
			box(1.5, 0.8, 0.25, 0, 0, 0.2, C.gold),
		},
		loop = loop(),
	}
end

function HostProps.new(view: Instance, real: boolean): Props
	local holder = Instance.new("Model")
	holder.Name = "HostProps"
	holder.Parent = view
	Shapes.outline(holder, C.ink)
	local groups: { [string]: Shapes.Group } = {}
	for name, specs in if real then fitted() else drawn() do
		groups[name] = Shapes.group(name, specs, holder)
	end
	local folds: { Shapes.Spec } = {}
	for i = 1, FOLDS do
		local k = if i % 2 == 0 then 1 else 0.82
		table.insert(folds, box(FOLD, 1.75 * k, 1.2 * k, 0, 0, 0, if i % 2 == 0 then CREAM else C.ropeDark))
	end
	local self: Props = { holder = holder, groups = groups, bellows = Shapes.group("Bellows", folds, holder) }
	HostProps.show(self, {})
	return self
end

-- Показать ровно эти вещи, остальные спрятать.
function HostProps.show(self: Props, held: Held)
	for name, group in self.groups do
		local at = held[name]
		Shapes.show(group, at ~= nil)
		if at then
			Shapes.place(group, at)
		end
	end
	local a, b = held.accordionL, held.accordionR
	local bellows = self.bellows
	Shapes.show(bellows, a ~= nil and b ~= nil)
	if a and b then
		-- складки поровну между половинками; размер не меняем, это дорого
		local span = b.Position - a.Position
		local right = if span.Magnitude > 0.05 then span.Unit else a.RightVector
		local up = (a.UpVector + b.UpVector) / 2
		up = (up - right * up:Dot(right)).Unit
		local turn = CFrame.fromMatrix(Vector3.zero, right, up)
		for i = 1, FOLDS do
			bellows.offsets[i] = CFrame.new(span * ((i - 0.5) / FOLDS)) * turn
		end
		bellows.last = nil
		Shapes.place(bellows, CFrame.new(a.Position))
	end
end

function HostProps.destroy(self: Props)
	for _, group in self.groups do
		group.model:Destroy() -- спрятанная лежит вне дерева
	end
	self.bellows.model:Destroy()
	self.holder:Destroy()
end

return HostProps
