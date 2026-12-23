--!strict
-- Медузы: в трюме висят в воздухе вместо ламп, в громкой части заплывают в дом вместе с водой.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Ease = require("./Ease")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Jelly = { group: Shapes.Group, x: number, y: number?, z: number, phase: number, light: PointLight, shown: number }

local Jelly = {}

local C = Look.color
local VIOLET = Color3.fromRGB(176, 150, 255)
local ENTER = 2.5 -- при такой воде заплывают в дом
local BRIGHT = 1.6

local all: { Jelly } = {}

local function draw(color: Color3): { Shapes.Spec }
	local out: { Shapes.Spec } = {
		Shapes.fade(Shapes.glow(Shapes.ball(1.7, 0, 0, 0, color)), 0.25),
		Shapes.fade(Shapes.egg(2.3, 1.2, 2.3, 0, -0.1, 0, color), 0.5),
	}
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		table.insert(out, Shapes.fade(Shapes.egg(0.24, 2.3, 0.24, math.sin(a) * 0.7, -1.7, math.cos(a) * 0.7, color, math.cos(a) * -9, 0, math.sin(a) * 9), 0.35))
	end
	return out
end

local function add(ctx: Ctx, x: number, y: number?, z: number, color: Color3)
	local group = Shapes.group("Jelly", draw(color), ctx.view)
	local light = Shapes.light(group.parts[1], color, 0, 20)
	table.insert(all, { group = group, x = x, y = y, z = z, phase = #all * 1.9, light = light, shown = 0 })
	Shapes.show(group, false)
end

function Jelly.start(ctx: Ctx)
	for _, p in { { -18, 12 }, { 20, 14 }, { 17, -13 }, { -14, -14 }, { -44, -4 }, { 45, -3 } } do
		add(ctx, p[1], nil, p[2], C.glow)
	end
	local o = Layout.hold.origin
	for i, s in { 10, 30, 48, 66, 86 } do
		add(ctx, o.x + (if i % 2 == 0 then 5 else -5), o.y + 10 + i % 3, o.z + s, if i % 2 == 0 then C.glow else VIOLET)
	end
end

function Jelly.step(ctx: Ctx, dt: number)
	local now = ctx.store.now()
	local level = Water.level(ctx.store.snapshot.water, now)
	local me = ctx.store:me()
	local inside = me ~= nil and me.state == "hold"
	for _, j in all do
		local on = if j.y then inside else level > ENTER and not inside
		j.shown = math.clamp(j.shown + (if on then dt else -dt), 0, 1)
		Shapes.show(j.group, j.shown > 0)
		if j.shown == 0 then
			continue
		end
		local w = now * 1.1 + j.phase
		local beat = math.max(0, math.sin(w * 2)) -- толчок куполом
		local y = (j.y or level - 1.4) + 0.5 * math.sin(w * 2 - 0.8) - 5 * (1 - Ease.smooth(j.shown))
		local pulse = CFrame.new(j.x + 2.2 * math.sin(w * 0.4), y, j.z + 2.2 * math.cos(w * 0.33))
		Shapes.place(j.group, pulse * CFrame.Angles(0.22 * math.sin(w * 0.7), w * 0.2, 0.22 * math.cos(w * 0.6)))
		j.light.Brightness = BRIGHT * j.shown * (0.75 + 0.25 * beat)
	end
end

return Jelly
