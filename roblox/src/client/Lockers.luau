--!strict
-- Запертые рундуки вокруг вещей, которые откроются позже. Дверцы распахиваются с перелётом, замок отлетает.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Burst = require("./Burst")
local Ease = require("./Ease")
local Items = require("./Items")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Spec = Shapes.Spec
type Locker = {
	id: string,
	at: CFrame,
	size: Vector3,
	left: Shapes.Group,
	right: Shapes.Group,
	lock: Shapes.Group,
	open: boolean,
	since: number,
	drawn: number,
}

local Lockers = {}

local C = Look.color
local box, rod = Shapes.box, Shapes.rod
local WIDE = math.rad(112)
local SIZE: { [string]: Vector3 } = {
	teatin = Vector3.new(3, 3.5, 2.6),
	bottleship = Vector3.new(6, 3.9, 3),
	accordion = Vector3.new(5.2, 3.5, 2.8),
	helmet = Vector3.new(4.2, 4.7, 4.2),
	harpoon = Vector3.new(3, 7.5, 3),
	bell = Vector3.new(5.6, 6, 5.6),
	figurehead = Vector3.new(4, 7.4, 5),
	safe = Vector3.new(5.6, 5.8, 5.2),
}

local lockers: { Locker } = {}

local function drawCase(s: Vector3): { Spec }
	local w, h, d = s.X, s.Y, s.Z
	return {
		box(w, 0.12, d, 0, 0.06, 0, C.leather),
		box(w, h, 0.25, 0, h / 2, d / 2 - 0.12, C.hullDark),
		box(0.25, h, d, -w / 2 + 0.12, h / 2, 0, C.hull),
		box(0.25, h, d, w / 2 - 0.12, h / 2, 0, C.hull),
		box(w + 0.4, 0.4, d + 0.4, 0, h + 0.1, 0, C.ochreDark),
		box(w + 0.1, 0.3, 0.3, 0, 0.25, d / 2, C.ochreDark),
	}
end

-- Дверца с петлёй в начале координат, тянется в сторону side.
local function drawDoor(s: Vector3, side: number): { Spec }
	local w, h = s.X / 2 - 0.06, s.Y - 0.2
	return {
		box(w, h, 0.25, side * w / 2, h / 2 + 0.12, 0, C.plank),
		box(w - 0.7, h - 0.9, 0.12, side * w / 2, h / 2 + 0.12, -0.14, C.plankDark),
		box(w * 0.7, 0.28, 0.12, side * w * 0.35, h * 0.24, -0.2, C.gold),
		box(w * 0.7, 0.28, 0.12, side * w * 0.35, h * 0.8, -0.2, C.gold),
	}
end

function Lockers.start(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "Lockers"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	for _, item in Layout.items do
		local at = CFrame.new(item.x, item.y, item.z) * CFrame.Angles(0, Items.facing[item.id], 0)
		local s = SIZE[item.id]
		if not s then
			-- открытые сразу вещи стоят на низком кружке: видно место, даже когда вещь унесли
			local stand = Shapes.group(`Stand-{item.id}`, {
				rod(3, 0.16, 0, 0.08, 0, C.gold),
				rod(2.6, 0.2, 0, 0.1, 0, C.leather),
			}, holder)
			Shapes.place(stand, at)
			continue
		end
		if item.id == "bottleship" then
			at *= CFrame.new(0.6, 0, 0) -- горлышко торчит в одну сторону
		end
		local case = Shapes.group(`Locker-{item.id}`, drawCase(s), holder)
		Shapes.place(case, at)
		local locker: Locker = {
			id = item.id,
			at = at,
			size = s,
			left = Shapes.group("Left", drawDoor(s, 1), holder),
			right = Shapes.group("Right", drawDoor(s, -1), holder),
			lock = Shapes.group("Lock", {
				box(0.9, 0.9, 0.4, 0, 0, 0, C.gold),
				box(0.2, 0.45, 0.1, 0, -0.05, -0.22, C.ink),
				rod(0.2, 0.6, -0.28, 0.6, 0, C.slate),
				rod(0.2, 0.6, 0.28, 0.6, 0, C.slate),
				rod(0.2, 0.75, 0, 0.88, 0, C.slate, 0, 0, 90),
			}, holder),
			open = false,
			since = -100,
			drawn = -1,
		}
		table.insert(lockers, locker)
	end
end

function Lockers.step(ctx: Ctx, _dt: number)
	local now = ctx.store.now()
	for _, l in lockers do
		local item = ctx.store.snapshot.items[l.id]
		local open = item ~= nil and item.state ~= "locked"
		local front = l.at * CFrame.new(0, l.size.Y * 0.5, -l.size.Z / 2 - 0.35)
		if open ~= l.open then
			l.open = open
			l.since = if l.drawn < 0 then -100 else now
			if open and l.since > 0 then
				Burst.spray("spark", 6, front.Position, front.LookVector * 9 + Vector3.yAxis * 6, 7, l.at.Y)
			end
		end
		local t = now - l.since
		-- сначала дверцы дрожат, потом распахиваются
		local k = if open then Ease.backOut((t - 0.12) / 0.45) else 1 - Ease.smooth(t / 0.3)
		if open and t < 0.12 then
			k = 0.03 * math.sin(t * 160)
		end
		Shapes.show(l.lock, not open)
		if not open then
			Shapes.place(l.lock, front)
		end
		if k ~= l.drawn then
			l.drawn = k
			local x, z = l.size.X / 2, -l.size.Z / 2
			Shapes.place(l.left, l.at * CFrame.new(-x, 0, z) * CFrame.Angles(0, WIDE * k, 0))
			Shapes.place(l.right, l.at * CFrame.new(x, 0, z) * CFrame.Angles(0, -WIDE * k, 0))
		end
	end
end

return Lockers
