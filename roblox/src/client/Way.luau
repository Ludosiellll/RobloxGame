--!strict
-- Дорога наверх в громкой части: огни бегут по ступеням обеих лестниц и по галерее к штурвалу.
-- Горят, пока ворота закрыты. Цепь от ворот к штурвалу светит Gate.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx

local Way = {}

local C = Look.color
local G = Layout.gallery
local WHEEL = Layout.spots.wheel
local STEPS = 9 -- светится каждая вторая ступень
local STEP = 2.4 -- шаг огней на галерее
local EVERY = 6 -- одна яркая на столько
local SPEED = 9 -- огней в секунду

local lane: Shapes.Group
local order: { number } = {} -- номер огня от низа лестницы: по нему бежит яркий
local drawn = -1

local function build(): { Shapes.Spec }
	local out: { Shapes.Spec } = {}
	for _, s in G.stairs do
		local x, width = (s.x0 + s.x1) / 2, s.x1 - s.x0
		local n = 0
		local function put(spec: Shapes.Spec)
			n += 1
			table.insert(out, Shapes.fade(Shapes.glow(spec), 0.65))
			table.insert(order, n)
		end
		for i = 1, STEPS do
			local t = (i - 0.5) / STEPS
			put(Shapes.box(width - 1.2, 0.14, 0.4, x, G.top * t + 0.35, s.zBottom - (s.zBottom - s.zTop) * t, C.gold))
		end
		local from, turn = Vector3.new(x, G.top + 0.12, s.zTop), Vector3.new(x, G.top + 0.12, WHEEL.z)
		local to = Vector3.new(if x > 0 then WHEEL.x + 4 else WHEEL.x - 4, G.top + 0.12, WHEEL.z)
		for _, leg in { { from, turn }, { turn, to } } do
			local a: Vector3, b: Vector3 = leg[1], leg[2]
			local count = math.floor((b - a).Magnitude / STEP)
			for i = 1, count do
				local p = a:Lerp(b, i / count)
				put(Shapes.rod(0.9, 0.12, p.X, p.Y, p.Z, C.gold))
			end
		end
	end
	return out
end

function Way.start(ctx: Ctx)
	local folder = Instance.new("Folder")
	folder.Name = "Way"
	folder.Parent = ctx.view
	lane = Shapes.group("Lights", build(), folder)
	Shapes.show(lane, false)
end

function Way.step(ctx: Ctx, _dt: number)
	local s = ctx.store.snapshot
	local on = s.run.phase == "loud" and s.wheel.openAt == nil
	Shapes.show(lane, on)
	if not on then
		return
	end
	local head = math.floor(ctx.store.now() * SPEED) % EVERY
	if head == drawn then
		return
	end
	drawn = head
	for i, part in lane.parts do
		local behind = (head - order[i]) % EVERY
		part.Transparency = if behind == 0 then 0 elseif behind == 1 then 0.35 else 0.65
		part.Color = if behind <= 1 then C.gold else C.ember
	end
end

return Way
