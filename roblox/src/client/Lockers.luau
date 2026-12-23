--!strict
-- Запертые рундуки вокруг вещей, которые откроются позже. Дверцы распахиваются с перелётом, замок отлетает.
-- Рундук трофея может прийти из файла дома (docs/HOUSE_IMPORT.md), ящики мелочи всегда рисуем: они есть не в каждой игре.

local Import = require("@game/ReplicatedStorage/Shared/Import")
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
	case: Shapes.Group?,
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
	candle = Vector3.new(2.6, 3.4, 2.4),
	mug = Vector3.new(3, 2.6, 2.6),
	globe = Vector3.new(4.4, 5, 4.2),
	herring = Vector3.new(3.8, 2.6, 2.6),
	portrait = Vector3.new(4.4, 4.8, 2.4),
	jam = Vector3.new(2.8, 2.8, 2.6),
	boot = Vector3.new(3.4, 3.4, 3),
	lantern = Vector3.new(3.2, 4.4, 3),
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

local function drawLock(): { Spec }
	return {
		box(0.9, 0.9, 0.4, 0, 0, 0, C.gold),
		box(0.2, 0.45, 0.1, 0, -0.05, -0.22, C.ink),
		rod(0.2, 0.6, -0.28, 0.6, 0, C.slate),
		rod(0.2, 0.6, 0.28, 0.6, 0, C.slate),
		rod(0.2, 0.75, 0, 0.88, 0, C.slate, 0, 0, 90),
	}
end

-- Петли левой и правой створки, если стоять к рундуку лицом: перёд у него на −z, поэтому левая — на +x.
local function hinges(at: CFrame, s: Vector3): (CFrame, CFrame)
	return at * CFrame.new(s.X / 2, 0, -s.Z / 2), at * CFrame.new(-s.X / 2, 0, -s.Z / 2)
end

local function front(at: CFrame, s: Vector3): CFrame
	return at * CFrame.new(0, s.Y * 0.5, -s.Z / 2 - 0.35)
end

function Lockers.start(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "Lockers"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	for _, item in Layout.loot do
		local turn = Items.facing[item.id] or 0
		local at = CFrame.new(item.x, item.y, item.z) * CFrame.Angles(0, turn, 0)
		local s = SIZE[item.id]
		local extra = (item :: any).from ~= nil
		if not s or item.open == 0 then
			-- открытые сразу вещи стоят на низком кружке: видно место, даже когда вещь унесли
			if not extra and not Import.given(`stand-{item.id}`) then
				local stand = Shapes.group(`Stand-{item.id}`, {
					rod(3, 0.16, 0, 0.08, 0, C.gold),
					rod(2.6, 0.2, 0, 0.1, 0, C.leather),
				}, holder)
				Shapes.place(stand, at)
			end
			continue
		end
		if item.id == "bottleship" then
			at *= CFrame.new(0.6, 0, 0) -- горлышко торчит в одну сторону
		end
		-- корпус со створками либо целиком из файла, либо целиком рисованный: половинки не сойдутся
		local doorL, doorR = Import.given(`locker-{item.id}-left`), Import.given(`locker-{item.id}-right`)
		local hingeL, hingeR = hinges(at, s)
		local case, left, right, lock
		if doorL and doorR and not extra then
			left = Shapes.adopt("Left", doorL, hingeL, ctx.view)
			right = Shapes.adopt("Right", doorR, hingeR, ctx.view)
			local given = Import.given(`locker-{item.id}-lock`)
			lock = if given then Shapes.adopt("Lock", given, front(at, s), ctx.view) else Shapes.group("Lock", drawLock(), holder)
		else
			case = Shapes.group(`Locker-{item.id}`, drawCase(s), holder)
			Shapes.place(case, at)
			left = Shapes.group("Left", drawDoor(s, -1), holder)
			right = Shapes.group("Right", drawDoor(s, 1), holder)
			lock = Shapes.group("Lock", drawLock(), holder)
		end
		local locker: Locker = {
			id = item.id,
			case = if extra then case else nil,
			at = at,
			size = s,
			left = left,
			right = right,
			lock = lock,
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
		local case = l.case
		if case and case.shown ~= (item ~= nil) then
			-- мелочи в этом заходе нет — нет и ящика
			for _, group in { case, l.left, l.right } do
				Shapes.show(group, item ~= nil)
			end
			Shapes.place(case, l.at)
			l.drawn = -1
		end
		if case and not item then
			Shapes.show(l.lock, false)
			continue
		end
		local open = item ~= nil and item.state ~= "locked"
		local door = front(l.at, l.size)
		if open ~= l.open then
			l.open = open
			l.since = if l.drawn < 0 then -100 else now
			if open and l.since > 0 then
				Burst.spray("spark", 6, door.Position, door.LookVector * 9 + Vector3.yAxis * 6, 7, l.at.Y)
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
			Shapes.place(l.lock, door)
		end
		if k ~= l.drawn then
			l.drawn = k
			local left, right = hinges(l.at, l.size)
			Shapes.place(l.left, left * CFrame.Angles(0, -WIDE * k, 0))
			Shapes.place(l.right, right * CFrame.Angles(0, WIDE * k, 0))
		end
	end
end

return Lockers
