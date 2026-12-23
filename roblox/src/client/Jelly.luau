--!strict
-- Медузы: в трюме висят в воздухе вместо ламп, в громкой части заплывают в дом вместе с водой.
-- Там же, в трюме, вокруг человека плывёт светящаяся взвесь: воздух кажется водой.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Batch = require("./Batch")
local Ease = require("./Ease")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
type Jelly = { group: Shapes.Group, x: number, y: number?, z: number, phase: number, light: PointLight, shown: number }

local Jelly = {}

local C = Look.color
local VIOLET = Color3.fromRGB(176, 150, 255)
local ENTER = 2.5 -- при такой воде заплывают в дом
local BRIGHT, BRIGHT_HOLD = 1.6, 2.4
local MOTES = 26
local CELL = Vector3.new(15, 12, 34) -- взвесь повторяется кубиками такого размера вокруг человека
local O = Layout.hold.origin

local all: { Jelly } = {}
local motes: Shapes.Group
local seeds: { Vector3 } = {}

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
	local light = Shapes.light(group.parts[1], color, 0, if y then 28 else 20)
	table.insert(all, { group = group, x = x, y = y, z = z, phase = #all * 1.9, light = light, shown = 0 })
	Shapes.show(group, false)
end

function Jelly.start(ctx: Ctx)
	for _, p in { { -18, 12 }, { 20, 14 }, { 17, -13 }, { -14, -14 }, { -44, -4 }, { 45, -3 } } do
		add(ctx, p[1], nil, p[2], C.glow)
	end
	-- в трюме это единственный тёплый взгляду свет: медуза над каждой площадкой и над каждым разрывом
	for i, s in { 8, 22, 34, 48, 62, 77, 90 } do
		add(ctx, O.x + (if i % 2 == 0 then 4.5 else -4.5), O.y + 9 + i % 3 * 1.5, O.z + s, if i % 2 == 0 then C.glow else VIOLET)
	end
	local specs = {}
	local rng = Random.new(7)
	for i = 1, MOTES do
		specs[i] = Shapes.fade(Shapes.glow(Shapes.ball(0.12 + 0.12 * (i % 3), 0, 0, 0, if i % 4 == 0 then VIOLET else C.glow)), 0.35)
		seeds[i] = Vector3.new(rng:NextNumber(), rng:NextNumber(), rng:NextNumber())
	end
	motes = Shapes.group("Motes", specs, ctx.view)
	Shapes.show(motes, false)
end

local function stepMotes(ctx: Ctx, inside: boolean, now: number)
	local root = if inside then ctx.store:root(ctx.store.id) else nil
	Shapes.show(motes, root ~= nil)
	if not root then
		return
	end
	local z0 = root.Position.Z - CELL.Z / 2
	for i, part in motes.parts do
		local seed = seeds[i]
		local x = O.x - CELL.X / 2 + CELL.X * seed.X + math.sin(now * 0.5 + i) * 0.6
		local y = O.y + 0.6 + (seed.Y * CELL.Y + now * 0.35) % CELL.Y
		-- остаток от деления держит пылинку на месте, пока человек проходит мимо
		local z = z0 + (seed.Z * CELL.Z + O.z - z0) % CELL.Z
		Batch.move(part, CFrame.new(x, y, z))
	end
end

function Jelly.step(ctx: Ctx, dt: number)
	local now = ctx.store.now()
	local level = Water.level(ctx.store.snapshot.water, now)
	local me = ctx.store:me()
	local inside = me ~= nil and me.state == "hold"
	stepMotes(ctx, inside, now)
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
		j.light.Brightness = (if j.y then BRIGHT_HOLD else BRIGHT) * j.shown * (0.75 + 0.25 * beat)
	end
end

return Jelly
