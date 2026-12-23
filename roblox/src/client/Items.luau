--!strict
-- Как выглядят вещи. Начало — низ по центру, перёд смотрит на −z.
-- Модель с тем же именем в ReplicatedStorage.Models заменяет рисунок из простых тел.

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

-- Дужка из яиц в плоскости x–y вокруг точки (x, y): углы в градусах, 0 — вправо, 90 — вверх.
local function arc(out: { Spec }, count: number, x: number, y: number, radius: number, thick: number, from: number, to: number, color: Color3)
	local step = (to - from) / count
	local length = 2 * radius * math.sin(math.rad(math.abs(step)) / 2) * 1.5
	for i = 1, count do
		local a = from + (i - 0.5) * step
		table.insert(out, egg(thick, length, thick, x + math.cos(math.rad(a)) * radius, y + math.sin(math.rad(a)) * radius, 0, color, 0, 0, a))
	end
end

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

-- ---------- мелочь для компании

-- Коробочка с откинутой крышкой: стоячий кружок был бы не отличить от часов.
function draw.compass()
	return {
		rod(1.9, 0.45, 0, 0.23, 0, C.gold),
		rod(1.55, 0.1, 0, 0.46, 0, CREAM),
		box(0.26, 0.1, 0.7, 0.13, 0.54, -0.3, RED, 0, -24, 0),
		box(0.26, 0.1, 0.7, -0.13, 0.54, 0.3, C.slateDark, 0, -24, 0),
		ball(0.26, 0, 0.56, 0, C.gold),
		rod(1.5, 0.2, 0, 1.12, 1.02, C.ochreDark, 78, 0, 0),
		rod(1.1, 0.24, 0, 1.12, 1, C.teal, 78, 0, 0),
		rod(0.3, 0.5, 0, 0.3, -1.05, C.ochreDark, 90, 0, 0),
	}
end

function draw.candle()
	local out = {
		rod(2.2, 0.2, 0, 0.1, 0, C.ochreDark),
		rod(1.9, 0.12, 0, 0.24, 0, C.gold),
		rod(1, 0.4, 0, 0.45, 0, C.ochreDark),
		rod(0.74, 1.3, 0, 1.15, 0, CREAM),
		egg(0.3, 0.8, 0.3, 0.3, 1.45, -0.18, CREAM),
		egg(0.26, 0.6, 0.26, -0.32, 1.55, -0.1, CREAM),
		glow(ball(0.44, 0, 2.12, 0, C.ember)),
		glow(ball(0.26, 0, 2.42, 0, C.gold)),
	}
	arc(out, 5, 1.3, 0.5, 0.36, 0.2, -110, 170, C.ochreDark)
	return out
end

function draw.mug()
	local out = {
		rod(1.55, 1.6, 0, 0.82, 0, STEEL),
		rod(1.68, 0.24, 0, 1.62, 0, C.teal),
		rod(1.3, 0.06, 0, 1.74, 0, C.ink),
		rod(1.6, 0.16, 0, 0.3, 0, C.teal),
	}
	arc(out, 5, 0.72, 0.85, 0.56, 0.26, -80, 80, STEEL)
	return out
end

function draw.globe()
	local out = {
		rod(2.1, 0.4, 0, 0.2, 0, C.leather),
		rod(0.5, 0.6, 0, 0.6, 0, C.gold),
		ball(2.7, 0, 2.35, 0, C.teal),
		egg(1.3, 1.1, 0.5, 0.35, 2.75, -1.12, C.plank, 14, -14, 20),
		egg(0.7, 1, 0.5, -0.1, 1.75, -1.16, C.plank, -20, 0, -20),
		egg(0.5, 1.4, 1.3, 1.12, 2.3, 0.3, C.plank, 0, 14, 0),
		egg(1.4, 0.9, 0.5, -0.2, 2.6, 1.16, C.plank, -8, 0, 12),
		ball(0.36, 0, 4.02, 0, C.gold),
	}
	arc(out, 8, 0, 2.35, 1.66, 0.26, 90, 270, C.gold)
	return out
end

function draw.duck()
	return {
		egg(1.6, 1.2, 2.1, 0, 0.6, 0.1, C.gold),
		egg(0.8, 0.45, 0.9, 0, 1, 1, C.gold, 36, 0, 0),
		ball(1.05, 0, 1.48, -0.55, C.gold),
		egg(0.62, 0.24, 0.66, 0, 1.38, -1.12, C.ember),
		ball(0.18, -0.3, 1.66, -0.94, C.ink),
		ball(0.18, 0.3, 1.66, -0.94, C.ink),
		egg(0.3, 0.7, 1.2, -0.76, 0.75, 0.25, C.ochre, 14, 0, 0),
		egg(0.3, 0.7, 1.2, 0.76, 0.75, 0.25, C.ochre, 14, 0, 0),
	}
end

-- Селёдка на дощечке: боком к тому, кто смотрит.
function draw.herring()
	return {
		box(3, 0.2, 1, 0, 0.1, 0, C.plank),
		egg(2.4, 1.15, 0.7, -0.2, 0.86, 0, STEEL),
		egg(2.2, 0.7, 0.6, -0.22, 0.66, -0.06, CREAM),
		egg(1, 0.4, 0.24, 1.2, 1.16, 0, C.slate, 0, 0, 42),
		egg(1, 0.4, 0.24, 1.2, 0.56, 0, C.slate, 0, 0, -42),
		egg(0.9, 0.4, 0.2, -0.1, 1.4, 0, C.slate, 0, 0, -8),
		box(0.1, 0.62, 0.1, -0.72, 0.9, -0.31, C.slateDark, 0, 0, 10),
		ball(0.22, -1, 0.98, -0.2, C.ink),
		ball(0.22, -1, 0.98, 0.2, C.ink),
	}
end

-- Дедушка в овальной раме: котелок, усы, бивни. Сзади подпорка.
function draw.portrait()
	return {
		egg(3.3, 4, 0.5, 0, 2, 0.12, C.gold),
		egg(2.6, 3.2, 0.5, 0, 2, -0.02, C.tealDark),
		egg(2, 1.2, 0.5, 0, 1, -0.12, C.ochre),
		egg(1.45, 1.6, 0.5, 0, 1.95, -0.2, C.slate),
		egg(0.85, 0.5, 0.36, -0.34, 1.68, -0.4, CREAM, 0, 0, 16),
		egg(0.85, 0.5, 0.36, 0.34, 1.68, -0.4, CREAM, 0, 0, -16),
		box(0.18, 0.7, 0.16, -0.24, 1.25, -0.42, CREAM),
		box(0.18, 0.7, 0.16, 0.24, 1.25, -0.42, CREAM),
		ball(0.16, -0.3, 2.16, -0.42, C.ink),
		ball(0.16, 0.3, 2.16, -0.42, C.ink),
		egg(1.8, 0.3, 0.5, 0, 2.62, -0.26, C.leather),
		egg(1.1, 1, 0.5, 0, 2.86, -0.22, C.leather),
		box(0.3, 2.8, 0.2, 0, 1.35, 0.72, C.plankDark, -22, 0, 0),
	}
end

function draw.jam()
	local out = {
		rod(1.65, 1.15, 0, 0.62, 0, RED),
		rod(1.45, 0.14, 0, 0.07, 0, RED),
		rod(1.5, 0.3, 0, 1.3, 0, C.ember),
		egg(1.9, 0.8, 1.9, 0, 1.6, 0, CREAM),
		box(1.05, 0.75, 0.1, 0, 0.66, -0.8, CREAM),
		ball(0.3, -0.16, 0.6, -0.84, RED),
		ball(0.3, 0.18, 0.72, -0.84, RED),
	}
	Shapes.ring(out, 8, 0.86, 0.42, 1.32, CREAM)
	return out
end

function draw.boot()
	return {
		box(1.15, 0.22, 1.5, 0, 0.11, -0.62, C.slateDark),
		box(1.15, 0.36, 0.7, 0, 0.18, 0.62, C.slateDark),
		egg(1.2, 1.05, 1.7, 0, 0.66, -0.66, C.leather),
		box(1.05, 0.8, 1.3, 0, 0.66, 0.24, C.leather),
		rod(1.2, 1.6, 0, 1.4, 0.38, C.leather),
		rod(1.44, 0.5, 0, 2.3, 0.38, C.ochre),
		rod(1.1, 0.06, 0, 2.56, 0.38, C.ink),
		box(0.7, 0.12, 0.12, 0, 1.1, -0.26, C.rope),
		box(0.7, 0.12, 0.12, 0, 1.42, -0.24, C.rope),
	}
end

function draw.lantern()
	local out = {
		rod(2.1, 0.34, 0, 0.17, 0, C.ochreDark),
		rod(1.8, 0.2, 0, 0.42, 0, C.gold),
		fade(rod(1.5, 1.5, 0, 1.25, 0, GLASS), 0.6),
		glow(ball(0.8, 0, 1.1, 0, C.ember)),
		glow(ball(0.46, 0, 1.6, 0, C.gold)),
		rod(2, 0.22, 0, 2.08, 0, C.gold),
		egg(1.7, 1, 1.7, 0, 2.2, 0, C.ochreDark),
		rod(0.6, 0.3, 0, 2.76, 0, C.gold),
	}
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		table.insert(out, box(0.16, 1.6, 0.16, math.sin(a) * 0.8, 1.25, math.cos(a) * 0.8, C.ochreDark))
	end
	arc(out, 8, 0, 2.6, 0.92, 0.18, -14, 194, C.ink)
	return out
end

-- ---------- что просит подать хозяин

-- Солонка — мисочка с горкой и ложкой: рядом с перечницей её не спутать.
function draw.salt()
	return {
		rod(1.2, 0.26, 0, 0.13, 0, C.teal),
		egg(1.9, 1.3, 1.9, 0, 0.72, 0, C.teal),
		rod(1.94, 0.4, 0, 0.84, 0, C.teal),
		rod(2, 0.14, 0, 0.88, 0, C.gold),
		egg(1.7, 1.1, 1.7, 0, 1.04, 0, Color3.fromRGB(252, 250, 242)),
		rod(0.18, 1.1, 0.62, 1.32, 0, STEEL, 0, 0, -38),
	}
end

-- Ключ от часов: две петли бабочкой.
function draw.key()
	local out = {
		rod(0.36, 1, 0, 0.6, 0, C.gold),
		box(0.72, 0.44, 0.44, 0, 0.22, 0, C.gold),
		ball(0.5, 0, 1.14, 0, C.ochreDark),
	}
	for _, s in { -1, 1 } do
		arc(out, 7, s * 0.56, 1.3, 0.38, 0.26, 0, 360, C.gold)
	end
	return out
end

-- Полотенце в клетку: сложено вдвое, угол свесился.
function draw.cloth()
	local out = {
		box(2, 0.3, 1.6, 0.1, 0.17, 0, C.ropeDark),
		box(2, 0.3, 1.6, 0.1, 0.5, 0.04, CREAM),
		rod(0.64, 1.62, -0.9, 0.33, 0.02, CREAM, 90, 0, 0),
		box(2, 0.24, 1.66, 0.04, 0.82, 0, CREAM, 0, 5, 0),
		rod(0.24, 1.66, 1.04, 0.82, -0.09, CREAM, 90, 5, 0),
		box(1.1, 0.14, 1.1, 0.3, 0.56, -0.86, CREAM, 74, 0, 45),
		box(0.16, 0.16, 1.12, 0.3, 0.56, -0.88, C.teal, 74, 0, 45),
	}
	for i = -1, 1 do
		table.insert(out, box(0.18, 0.26, 1.68, 0.04 + i * 0.6, 0.83, 0, C.teal, 0, 5, 0))
		table.insert(out, box(2.02, 0.26, 0.16, 0.04 + i * 0.045, 0.83, i * 0.52, C.slate, 0, 5, 0))
	end
	return out
end

function draw.pillow()
	local out = {
		egg(3.1, 1.4, 2.5, 0, 0.7, 0, CREAM),
		box(2.3, 0.56, 1.7, 0, 0.64, 0, CREAM),
	}
	for i = -1, 1 do
		local k = math.sqrt(1 - (i * 0.75 / 1.55) ^ 2)
		table.insert(out, egg(0.36, 1.46 * k, 2.56 * k, i * 0.75, 0.7, 0, C.slate))
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			table.insert(out, egg(0.9, 0.56, 0.72, x * 1.14, 0.64, z * 0.82, CREAM, 0, x * z * -38, 0))
		end
	end
	return out
end

-- ---------- стол хозяина

-- Крышка чайника отдельно: она прыгает. У готовой модели чайник цельный.
function draw.kettle()
	return {
		rod(2, 0.3, 0, 0.35, 0, C.leather),
		egg(2.7, 2.1, 2.7, 0, 1.4, 0, C.teal),
		rod(2.4, 0.2, 0, 1.2, 0, C.gold),
		rod(0.5, 1.7, 0, 1.75, -1.5, C.gold, -52, 0, 0),
		box(0.3, 0.3, 2, 0, 3.2, 0.1, C.leather),
		rod(0.22, 1.1, 0, 2.7, -0.8, C.gold),
		rod(0.22, 1.1, 0, 2.7, 1, C.gold),
	}
end

function draw.cup()
	return {
		rod(2.2, 0.18, 0, 0.09, 0, C.teal),
		rod(1.5, 1.3, 0, 0.8, 0, C.rope),
		rod(1.25, 0.1, 0, 1.44, 0, C.ochreDark),
		box(0.25, 0.75, 0.8, 0, 0.8, 0.9, C.rope),
		rod(1.56, 0.25, 0, 0.75, 0, C.gold),
	}
end

function draw.pepper()
	return {
		rod(1.3, 0.6, 0, 0.3, 0, C.leather),
		rod(0.9, 1.4, 0, 1.2, 0, C.plank),
		egg(1.4, 1.1, 1.4, 0, 2.2, 0, C.plankDark),
		ball(0.55, 0, 2.95, 0, C.gold),
		box(1.7, 0.22, 0.3, 0.7, 2.85, 0, C.gold),
	}
end

-- Высота в игре. Готовая модель подгоняется под неё (docs/HOUSE_IMPORT.md).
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
	compass = 1.8,
	candle = 2.6,
	mug = 1.8,
	globe = 4.2,
	duck = 2,
	herring = 1.6,
	portrait = 4,
	jam = 2,
	boot = 2.6,
	lantern = 3.6,
	salt = 1.8,
	key = 1.8,
	cloth = 1,
	pillow = 1.4,
	kettle = 3.4,
	cup = 1.5,
	pepper = 3.3,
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
	compass = PI,
	candle = PI,
	mug = 0,
	globe = 0,
	duck = -PI * 0.25,
	herring = -PI / 2,
	portrait = -PI / 2,
	jam = 0,
	boot = PI / 2,
	lantern = PI,
	salt = 0,
	key = 0,
	cloth = 0,
	pillow = PI / 2,
} :: { [string]: number }

function Items.new(id: string, parent: Instance): Shapes.Group
	local source = Shapes.source(id)
	local group = if source then Shapes.fromModel(source, id, HEIGHT[id], parent) else nil
	return group or Shapes.group(id, draw[id](), parent)
end

return Items
