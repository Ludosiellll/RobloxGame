--!strict
-- Как выглядят вещи. Начало — низ по центру, перёд смотрит на −z.
-- Модель с тем же именем в ReplicatedStorage.Models заменяет рисунок из простых тел.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shapes = require("./Shapes")

type Spec = Shapes.Spec

local Items = {}

local C = Look.color
local box, egg, ball, rod, wedge, glow, fade = Shapes.box, Shapes.egg, Shapes.ball, Shapes.rod, Shapes.wedge, Shapes.glow, Shapes.fade

local STEEL = Color3.fromRGB(176, 188, 194)
local CREAM = Color3.fromRGB(247, 238, 214)
local RED = Color3.fromRGB(176, 58, 46)
local GLASS = Color3.fromRGB(178, 226, 220)
local SKIN = Color3.fromRGB(214, 164, 122)
Items.blue = Color3.fromRGB(70, 170, 255)

local draw: { [string]: () -> { Spec } } = {}

function draw.spoon()
	return {
		rod(0.34, 2.2, 0, 1.1, 0, C.plank),
		rod(0.5, 0.35, 0, 0.2, 0, C.gold),
		egg(1.25, 1.55, 0.6, 0, 2.75, 0, C.gold),
		egg(0.9, 1.15, 0.4, 0, 2.8, -0.2, C.ochreDark),
	}
end

function draw.watch()
	local out = {
		rod(2.3, 0.5, 0, 1.2, 0, C.gold, 90, 0, 0),
		rod(1.85, 0.56, 0, 1.2, 0, CREAM, 90, 0, 0),
		box(0.16, 0.75, 0.1, 0, 1.5, -0.3, C.ink),
		box(0.16, 0.55, 0.1, 0.2, 1.1, -0.3, C.ink, 0, 0, 60),
		ball(0.26, 0, 1.2, -0.3, RED),
		rod(0.4, 0.4, 0, 2.5, 0, C.gold),
	}
	for i = 1, 5 do
		table.insert(out, ball(0.3, 0.35 + i * 0.22, 2.75 - i * i * 0.075, 0, C.ochreDark))
	end
	return out
end

function draw.sextant()
	local out = {
		box(0.28, 2.6, 0.28, -0.62, 1.5, 0, C.gold, 0, 0, -26),
		box(0.28, 2.6, 0.28, 0.62, 1.5, 0, C.gold, 0, 0, 26),
		box(1.1, 0.24, 0.24, 0, 1.3, 0, C.ochreDark),
		box(0.2, 2.6, 0.2, 0.12, 1.45, -0.24, C.leather, 0, 0, 6),
		rod(0.6, 1.5, -0.1, 2, -0.45, C.teal, 0, 0, 90),
		rod(0.74, 0.3, 0.7, 2, -0.45, C.gold, 0, 0, 90),
		box(0.6, 0.6, 0.2, 0, 2.75, 0, GLASS),
	}
	for i = -3, 3 do
		local a = math.rad(i * 13)
		table.insert(out, box(0.62, 0.34, 0.34, math.sin(a) * 2.6, 2.85 - math.cos(a) * 2.6, 0, C.gold, 0, 0, i * 13))
	end
	return out
end

function draw.whistle()
	return {
		rod(0.42, 1.9, 0.35, 1.3, 0, C.gold, 0, 0, 90),
		ball(1, -0.75, 1.3, 0, C.gold),
		box(0.5, 0.22, 0.6, -0.55, 1.78, 0, C.ink),
		box(1.5, 0.75, 0.16, 0.3, 0.85, 0, C.ochreDark),
		egg(0.24, 0.9, 0.24, -0.9, 0.5, 0, C.rope, 0, 0, 20),
		egg(0.24, 1, 0.24, 0.6, 0.35, 0, C.rope, 0, 0, -35),
		ball(0.45, 1.1, 0.25, 0, RED),
	}
end

function draw.teatin()
	return {
		box(1.7, 1.9, 1.3, 0, 0.95, 0, C.teal),
		box(1.8, 0.3, 1.4, 0, 1.9, 0, C.gold),
		box(1.4, 0.3, 1.05, 0, 2.15, 0, C.gold),
		rod(0.4, 0.3, 0, 2.4, 0, C.ochreDark),
		box(1.2, 1.1, 0.1, 0, 0.9, -0.65, CREAM),
		egg(0.36, 0.8, 0.14, -0.16, 0.95, -0.7, C.teal, 0, 0, 34),
		egg(0.36, 0.8, 0.14, 0.2, 0.85, -0.7, C.teal, 0, 0, -30),
		box(1.8, 0.2, 1.4, 0, 0.12, 0, C.gold),
	}
end

function draw.bottleship()
	return {
		box(2.6, 0.4, 1.3, 0, 0.2, 0, C.plankDark),
		wedge(0.4, 0.7, 1.2, -1, 0.7, 0, C.plankDark, 0, 90, 0),
		wedge(0.4, 0.7, 1.2, 1, 0.7, 0, C.plankDark, 0, -90, 0),
		fade(rod(2.2, 2.8, -0.2, 1.75, 0, GLASS, 0, 0, 90), 0.62),
		fade(egg(1.4, 2.1, 2.1, 1.3, 1.75, 0, GLASS), 0.62),
		fade(rod(0.8, 0.9, 2.1, 1.75, 0, GLASS, 0, 0, 90), 0.4),
		rod(0.66, 0.55, 2.65, 1.75, 0, C.ochreDark, 0, 0, 90),
		box(1.5, 0.4, 0.5, -0.2, 1.2, 0, C.leather),
		wedge(0.5, 0.4, 0.5, 0.8, 1.2, 0, C.leather, 0, 90, 0),
		rod(0.1, 1.4, -0.3, 1.9, 0, C.leather),
		box(0.7, 0.8, 0.1, -0.3, 2, -0.1, CREAM),
		box(0.45, 0.55, 0.1, 0.35, 1.85, -0.1, CREAM),
	}
end

function draw.accordion()
	local out = {
		box(0.75, 2.5, 1.6, -1.6, 1.25, 0, RED),
		box(0.75, 2.5, 1.6, 1.6, 1.25, 0, RED),
		box(0.2, 2.6, 1.7, -1.15, 1.25, 0, C.gold),
		box(0.2, 2.6, 1.7, 1.15, 1.25, 0, C.gold),
		box(0.2, 1.9, 0.4, 2.05, 1.25, -0.1, CREAM),
		box(0.2, 1.8, 0.35, -2.05, 1.25, 0.1, C.leather),
	}
	for i = 0, 4 do
		local wide = i % 2 == 0
		table.insert(out, box(0.44, if wide then 2.3 else 1.95, if wide then 1.45 else 1.1, -0.84 + i * 0.42, 1.25, 0, if wide then C.teal else CREAM))
	end
	for i = 0, 2 do
		table.insert(out, ball(0.24, -1.6, 0.7 + i * 0.55, -0.82, C.gold))
	end
	return out
end

function draw.helmet()
	local out = {
		rod(3.3, 0.7, 0, 0.35, 0, C.ochreDark),
		egg(3.1, 3.1, 3.1, 0, 2, 0, C.gold),
		rod(1.75, 0.4, 0, 2.1, -1.45, C.ochreDark, 90, 0, 0),
		rod(1.35, 0.46, 0, 2.1, -1.5, C.tealDark, 90, 0, 0),
		box(0.14, 1.3, 0.1, 0, 2.1, -1.74, C.gold),
		box(1.3, 0.14, 0.1, 0, 2.1, -1.74, C.gold),
		rod(1.2, 0.4, -1.42, 2.1, 0, C.ochreDark, 0, 0, 90),
		rod(0.85, 0.46, -1.46, 2.1, 0, C.tealDark, 0, 0, 90),
		rod(1.2, 0.4, 1.42, 2.1, 0, C.ochreDark, 0, 0, 90),
		rod(0.85, 0.46, 1.46, 2.1, 0, C.tealDark, 0, 0, 90),
		rod(0.6, 0.5, 0, 3.6, 0, C.ochreDark),
	}
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + 0.5
		table.insert(out, ball(0.34, math.sin(a) * 1.5, 0.75, math.cos(a) * 1.5, CREAM))
	end
	return out
end

function draw.harpoon()
	local out = {
		rod(0.36, 4.6, 0, 2.3, 0, C.plank),
		rod(0.5, 0.9, 0, 4.4, 0, C.leather),
		rod(0.24, 1.2, 0, 5.1, 0, STEEL),
		wedge(0.26, 1.2, 0.5, 0, 6, -0.25, STEEL),
		wedge(0.26, 1.2, 0.5, 0, 6, 0.25, STEEL, 0, 180, 0),
		wedge(0.2, 0.7, 0.4, 0, 5.05, 0.4, STEEL, 180, 0, 0),
		wedge(0.2, 0.7, 0.4, 0, 5.05, -0.4, STEEL, 180, 180, 0),
		egg(1, 0.3, 0.3, 0, 3.2, -0.2, C.rope, 0, 0, 14),
		egg(1, 0.3, 0.3, 0, 3.5, -0.2, C.rope, 0, 0, 14),
	}
	Shapes.ring(out, 8, 0.95, 0.4, 0.2, C.rope)
	Shapes.ring(out, 7, 0.8, 0.4, 0.55, C.ropeDark)
	return out
end

function draw.bell()
	return {
		rod(4.6, 0.55, 0, 0.5, 0, C.gold),
		rod(3.9, 0.9, 0, 1.1, 0, C.gold),
		rod(3.3, 1.5, 0, 2.2, 0, C.gold),
		rod(3.45, 0.3, 0, 2.1, 0, C.ochreDark),
		egg(3.3, 2.2, 3.3, 0, 2.9, 0, C.gold),
		ball(0.9, 0, 0.35, 0, C.ochreDark),
		rod(0.9, 0.5, 0, 4.1, 0, C.ochreDark),
		box(3.6, 0.8, 0.9, 0, 4.65, 0, C.leather),
		box(0.4, 1, 1, -1.5, 4.65, 0, C.gold),
		box(0.4, 1, 1, 1.5, 4.65, 0, C.gold),
		box(0.9, 0.7, 0.2, 0, 2.7, -1.6, C.ochreDark),
	}
end

-- Русалка с носа корабля: хвост завитком, волосы назад, руки на груди.
function draw.figurehead()
	return {
		box(2.4, 0.7, 2.4, 0, 0.35, 0.3, C.leather),
		egg(2, 2.6, 2, 0, 1.6, 0.35, C.teal),
		egg(1.6, 1.5, 2, 0, 0.95, -0.9, C.teal, 24, 0, 0),
		egg(1.6, 0.7, 1, -0.7, 0.9, -1.9, C.teal, 0, 40, 0),
		egg(1.6, 0.7, 1, 0.7, 0.9, -1.9, C.teal, 0, -40, 0),
		rod(1.8, 0.35, 0, 2.7, 0.2, C.gold),
		egg(1.7, 2.1, 1.3, 0, 3.55, 0, RED, 12, 0, 0),
		rod(1.25, 0.2, 0, 4.35, -0.16, C.gold, 12, 0, 0),
		egg(0.55, 1.7, 0.55, -0.75, 3.6, -0.5, SKIN, 30, 0, -34),
		egg(0.55, 1.7, 0.55, 0.75, 3.6, -0.5, SKIN, 30, 0, 34),
		egg(1.3, 1.45, 1.3, 0, 5.1, -0.35, SKIN),
		egg(1.6, 1.5, 1.4, 0, 5.4, 0.1, C.ochreDark),
		egg(1.7, 3, 1, 0, 4, 0.8, C.ochreDark, -10, 0, 0),
		rod(1.3, 0.3, 0, 6.05, -0.15, C.gold),
		ball(0.35, 0, 6.35, -0.7, C.gold),
		ball(0.2, -0.3, 5.15, -0.95, C.ink),
		ball(0.2, 0.3, 5.15, -0.95, C.ink),
	}
end

function draw.safe()
	local out = {
		box(4.6, 4.4, 4, 0, 2.6, 0, C.slateDark),
		box(3.8, 3.6, 0.3, 0, 2.6, -2.05, C.slate),
		box(3.2, 3, 0.2, 0, 2.6, -2.2, C.slateDark),
		rod(1.1, 0.4, -0.65, 2.9, -2.4, C.gold, 90, 0, 0),
		rod(0.6, 0.5, -0.65, 2.9, -2.45, C.ink, 90, 0, 0),
		box(1.5, 0.22, 0.22, 0.75, 2.6, -2.5, C.gold, 0, 0, 45),
		box(1.5, 0.22, 0.22, 0.75, 2.6, -2.5, C.gold, 0, 0, -45),
		ball(0.5, 0.75, 2.6, -2.5, C.gold),
	}
	for _, s in { -1, 1 } do
		table.insert(out, box(0.9, 0.5, 0.9, s * 1.6, 0.25, -1.3, C.gold))
		table.insert(out, box(0.9, 0.5, 0.9, s * 1.6, 0.25, 1.3, C.gold))
		table.insert(out, box(0.4, 0.7, 0.3, 1.95, 2.6 + s * 1.1, -2.2, C.gold))
	end
	return out
end

function draw.heart()
	local a = 1.6
	local o = a * 0.3536
	local out = {
		Shapes.named(glow(box(a, a, 0.8, 0, 1.45, 0, Items.blue, 0, 0, 45)), "gem"),
		glow(rod(a, 0.8, -o, 1.45 + o, 0, Items.blue, 90, 0, 0)),
		glow(rod(a, 0.8, o, 1.45 + o, 0, Items.blue, 90, 0, 0)),
		glow(box(0.5, 0.5, 0.9, -o, 1.45 + o * 1.3, 0, CREAM, 0, 0, 45)),
		rod(0.3, 0.9, 0, 0.3, 0, C.gold),
		rod(0.5, 0.35, 0, 2.55, 0, C.gold),
	}
	for _, s in { -1, 1 } do
		table.insert(out, box(0.22, 1.5, 1, s * 0.85, 1.05, 0, C.gold, 0, 0, s * -45))
	end
	return out
end

function draw.pearl()
	return {
		egg(2.2, 0.6, 1.8, 0, 0.3, 0, C.slate),
		egg(2.2, 1.9, 0.6, 0, 1.1, 0.8, C.slate, -20, 0, 0),
		egg(1.8, 1.5, 0.4, 0, 1.1, 0.6, CREAM, -20, 0, 0),
		Shapes.named(glow(ball(1, 0, 0.95, -0.1, CREAM)), "pearl"),
	}
end

local HEIGHT: { [string]: number } = {
	spoon = 3.5,
	watch = 2.8,
	sextant = 3,
	whistle = 1.9,
	teatin = 2.5,
	bottleship = 2.9,
	accordion = 2.6,
	helmet = 3.8,
	harpoon = 6.6,
	bell = 5,
	figurehead = 6.5,
	safe = 4.8,
	heart = 2.8,
	pearl = 2,
}
Items.height = HEIGHT

-- Куда вещь смотрит на своём месте, поворот yaw: от стены в комнату.
local PI = math.pi
Items.facing = {
	spoon = -PI * 0.75,
	watch = PI,
	sextant = -PI / 2,
	whistle = PI,
	teatin = 0,
	bottleship = PI,
	accordion = PI,
	helmet = -PI / 2,
	harpoon = PI,
	bell = 0,
	figurehead = -PI / 2,
	safe = PI / 2,
} :: { [string]: number }

function Items.new(id: string, parent: Instance): Shapes.Group
	local models = ReplicatedStorage:FindFirstChild("Models")
	local source = models and models:FindFirstChild(id)
	local group = if source then Shapes.fromModel(source, id, HEIGHT[id], parent) else nil
	group = group or Shapes.group(id, draw[id](), parent)
	return group :: Shapes.Group
end

return Items
