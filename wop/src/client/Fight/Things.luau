--!strict
-- Вещи сценок: тост, уточка, дверь, клетка… Собраны из деталей запаса, поэтому появляются мгновенно и ничего не весят.
local Kit = require("@game/ReplicatedStorage/Shared/data/Kit") :: { [string]: any }
local Pool = require("./Pool")
local Shot = require("@game/ReplicatedStorage/Shared/core/Shot")
local Ware = require("./Ware")

type Row = { any } -- форма, размер, место, поворот в градусах, цвет ("c" — цвет сцены), материал?, прозрачность?
export type Thing = { bits: { { b: Pool.Bit, at: CFrame, size: Vector3 } }, u: number, k: number, at: CFrame }

local M, v = Enum.Material, Vector3.new
local INK, WHITE, WOOD, STEEL = "#23262b", "#f7f4ee", "#9a6238", "#5c6670"
local O = v(0, 0, 0)

local function bars(n: number, w: number, h: number, thick: number, color: string): { Row }
	local out: { Row } = {}
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		table.insert(out, { "cyl", v(h, thick, thick), v(math.cos(a) * w, h / 2, math.sin(a) * w), v(0, 0, 90), color, M.Metal })
	end
	return out
end

local LIST: { [string]: { Row } } = {
	toast = { { "box", v(0.62, 0.6, 0.14), O, O, "#e0a45a" }, { "cyl", v(0.14, 0.44, 0.44), v(-0.12, 0.3, 0), v(0, 90, 0), "#e0a45a" }, { "cyl", v(0.14, 0.44, 0.44), v(0.12, 0.3, 0), v(0, 90, 0), "#e0a45a" }, { "box", v(0.48, 0.5, 0.16), v(0, 0.02, 0), O, "#fbe3ae" } },
	duck = { { "ball", v(0.7, 0.7, 0.7), v(0, 0.33, 0), O, "#ffd23c" }, { "ball", v(0.46, 0.46, 0.46), v(0, 0.78, 0.16), O, "#ffd23c" }, { "box", v(0.26, 0.09, 0.26), v(0, 0.74, 0.44), v(8, 0, 0), "#ff8a2b" }, { "ball", v(0.1, 0.1, 0.1), v(0.14, 0.88, 0.33), O, INK }, { "ball", v(0.1, 0.1, 0.1), v(-0.14, 0.88, 0.33), O, INK }, { "wedge", v(0.3, 0.26, 0.3), v(0, 0.52, -0.36), v(0, 180, 0), "#ffd23c" } },
	beet = { { "ball", v(0.56, 0.56, 0.56), O, O, "#9c1f4b" }, { "cyl", v(0.3, 0.1, 0.1), v(0, -0.34, 0), v(0, 0, 90), "#9c1f4b" }, { "box", v(0.14, 0.44, 0.05), v(0.08, 0.42, 0), v(0, 0, -18), "#4fae3f" }, { "box", v(0.14, 0.44, 0.05), v(-0.08, 0.42, 0), v(0, 0, 18), "#4fae3f" } },
	pot = { { "cyl", v(0.8, 1.5, 1.5), v(0, 0.4, 0), v(0, 0, 90), "#d9483b" }, { "cyl", v(0.1, 1.36, 1.36), v(0, 0.78, 0), v(0, 0, 90), "#8f1c3c" }, { "box", v(2, 0.14, 0.2), v(0, 0.62, 0), O, INK } },
	door = { { "box", v(0.2, 3.7, 0.3), v(-1.1, 1.85, 0), O, WOOD, M.Wood }, { "box", v(0.2, 3.7, 0.3), v(1.1, 1.85, 0), O, WOOD, M.Wood }, { "box", v(2.4, 0.2, 0.3), v(0, 3.75, 0), O, WOOD, M.Wood } },
	leaf = { { "box", v(2, 3.55, 0.14), v(1, 1.8, 0), O, "#c8402f" }, { "box", v(1.4, 1.2, 0.18), v(1, 2.6, 0), O, "#a93223" }, { "box", v(1.4, 1.2, 0.18), v(1, 1, 0), O, "#a93223" }, { "ball", v(0.2, 0.2, 0.2), v(1.8, 1.75, 0.16), O, "#ffc52e", M.Metal } },
	sign = { { "cyl", v(2, 0.12, 0.12), v(0, 0.8, 0), v(0, 0, 90), WOOD, M.Wood }, { "box", v(1.9, 1.1, 0.12), v(0, 2.1, 0), O, WHITE }, { "box", v(2.02, 1.22, 0.06), v(0, 2.1, -0.05), O, "#e4492b" } },
	hat = { { "cyl", v(0.09, 1.3, 1.3), O, v(0, 0, 90), INK }, { "cyl", v(0.8, 0.78, 0.78), v(0, 0.42, 0), v(0, 0, 90), INK }, { "cyl", v(0.16, 0.82, 0.82), v(0, 0.14, 0), v(0, 0, 90), "#e4492b" } },
	anvil = { { "box", v(1.5, 0.5, 0.7), v(0, 0.9, 0), O, STEEL, M.Metal }, { "box", v(0.7, 0.5, 0.5), v(0, 0.45, 0), O, STEEL, M.Metal }, { "box", v(1.2, 0.24, 0.8), v(0, 0.12, 0), O, STEEL, M.Metal }, { "wedge", v(0.6, 0.4, 0.6), v(0.98, 0.95, 0), v(180, 90, 0), STEEL, M.Metal } },
	rocket = { { "cyl", v(1.2, 0.5, 0.5), O, v(0, 90, 0), WHITE }, { "ball", v(0.5, 0.5, 0.5), v(0, 0, 0.62), O, "#e4492b" }, { "box", v(0.9, 0.06, 0.4), v(0, 0, -0.45), O, "#e4492b" }, { "box", v(0.06, 0.9, 0.4), v(0, 0, -0.45), O, "#e4492b" } },
	fridge = { { "box", v(2.1, 3.9, 1.7), v(0, 1.95, 0), O, "#dfe9ee" }, { "box", v(2.12, 0.06, 1.72), v(0, 2.75, 0), O, STEEL }, { "box", v(0.12, 0.9, 0.14), v(-0.8, 3.3, 0.92), O, STEEL, M.Metal }, { "box", v(0.12, 1.4, 0.14), v(-0.8, 1.8, 0.92), O, STEEL, M.Metal } },
	pillow = { { "box", v(1.5, 0.4, 1), v(0, 0.2, 0), O, WHITE, M.Fabric }, { "ball", v(0.44, 0.44, 0.44), v(0.72, 0.2, 0.46), O, WHITE, M.Fabric }, { "ball", v(0.44, 0.44, 0.44), v(-0.72, 0.2, 0.46), O, WHITE, M.Fabric }, { "ball", v(0.44, 0.44, 0.44), v(0.72, 0.2, -0.46), O, WHITE, M.Fabric }, { "ball", v(0.44, 0.44, 0.44), v(-0.72, 0.2, -0.46), O, WHITE, M.Fabric } },
	book = { { "box", v(1.1, 0.12, 0.8), v(-0.55, 0, 0), v(0, 0, -14), "#7d3fa0" }, { "box", v(1.1, 0.12, 0.8), v(0.55, 0, 0), v(0, 0, 14), "#7d3fa0" }, { "box", v(1, 0.1, 0.72), v(-0.5, 0.1, 0), v(0, 0, -14), WHITE }, { "box", v(1, 0.1, 0.72), v(0.5, 0.1, 0), v(0, 0, 14), WHITE } },
	stamp = { { "cyl", v(0.7, 0.3, 0.3), v(0, 0.75, 0), v(0, 0, 90), WOOD, M.Wood }, { "ball", v(0.5, 0.5, 0.5), v(0, 1.15, 0), O, WOOD, M.Wood }, { "box", v(1.2, 0.34, 0.8), v(0, 0.2, 0), O, "#e4492b" } },
	curtain = { { "box", v(0.7, 5.4, 0.3), v(0, 2.7, 0), O, "#b3202e", M.Fabric }, { "cyl", v(5.4, 0.5, 0.5), v(0.5, 2.7, 0.06), v(0, 0, 90), "#c92a38", M.Fabric }, { "cyl", v(5.4, 0.5, 0.5), v(-0.5, 2.7, 0.06), v(0, 0, 90), "#c92a38", M.Fabric }, { "box", v(1.7, 0.16, 0.44), v(0, 0.2, 0), O, "#ffc52e", M.Metal } },
	mask = { { "cyl", v(0.14, 1.1, 1.1), O, v(0, 90, 0), "#ffc52e", M.Metal }, { "ball", v(0.2, 0.2, 0.2), v(0.24, 0.16, 0.06), O, INK }, { "ball", v(0.2, 0.2, 0.2), v(-0.24, 0.16, 0.06), O, INK }, { "box", v(0.5, 0.12, 0.16), v(0, -0.24, 0.02), O, INK } },
	star = { { "box", v(0.62, 0.62, 0.16), O, v(0, 0, 0), "#ffd23c", M.Neon }, { "box", v(0.62, 0.62, 0.16), O, v(0, 0, 45), "#ffd23c", M.Neon } },
	wrench = { { "box", v(0.3, 1.5, 0.16), O, O, STEEL, M.Metal }, { "box", v(0.24, 0.5, 0.16), v(0.24, 0.9, 0), v(0, 0, -10), STEEL, M.Metal }, { "box", v(0.24, 0.5, 0.16), v(-0.24, 0.9, 0), v(0, 0, 10), STEEL, M.Metal }, { "cyl", v(0.18, 0.62, 0.62), v(0, -0.8, 0), v(0, 90, 0), STEEL, M.Metal } },
	megaphone = { { "cyl", v(0.5, 0.36, 0.36), v(0, 0, -0.3), v(0, 90, 0), INK }, { "cyl", v(0.3, 0.6, 0.6), v(0, 0, 0.1), v(0, 90, 0), WHITE }, { "cyl", v(0.2, 0.95, 0.95), v(0, 0, 0.34), v(0, 90, 0), "#e4492b" } },
	zipper = { { "box", v(0.3, 3.2, 0.1), O, O, INK }, { "box", v(0.44, 0.5, 0.2), v(0, 1.4, 0.06), O, "#ffc52e", M.Metal }, { "box", v(0.16, 0.6, 0.08), v(0, 1, 0.16), O, "#ffc52e", M.Metal } },
	clock = { { "cyl", v(0.24, 1.6, 1.6), O, v(0, 90, 0), INK }, { "cyl", v(0.26, 1.36, 1.36), v(0, 0, 0.02), v(0, 90, 0), WHITE }, { "ball", v(0.18, 0.18, 0.18), v(0, 0, 0.18), O, "#e4492b" } },
	hand = { { "box", v(0.12, 0.62, 0.08), v(0, 0.28, 0), O, INK } },
	gps = { { "cyl", v(0.14, 0.9, 0.9), O, v(0, 90, 0), "#2f7cff" }, { "wedge", v(0.16, 0.46, 0.3), v(0, 0.02, 0.1), O, WHITE } },
	screen = { { "box", v(5.4, 2.9, 0.16), O, O, INK }, { "box", v(5.1, 2.6, 0.06), v(0, 0, 0.09), O, "#0d1a1c" }, { "box", v(5.4, 0.12, 0.2), v(0, -1.42, 0.02), O, "c", M.Neon } },
	mast = { { "box", v(0.24, 2.2, 0.24), v(0, 1.1, 0), O, STEEL, M.Metal }, { "box", v(1.6, 0.14, 0.9), v(0, 0.07, 0), O, STEEL, M.Metal } },
	elephant = { { "ball", v(1.6, 1.6, 1.6), v(0, 1.3, -0.3), O, "#8fa3b5" }, { "ball", v(1.1, 1.1, 1.1), v(0, 1.7, 0.75), O, "#9db0c1" }, { "cyl", v(0.12, 1.1, 1.1), v(0.62, 1.8, 0.6), v(0, 60, 0), "#e3a9b8" }, { "cyl", v(0.12, 1.1, 1.1), v(-0.62, 1.8, 0.6), v(0, -60, 0), "#e3a9b8" }, { "cyl", v(1, 0.3, 0.3), v(0, 1.1, 1.3), v(0, 0, 90), "#9db0c1" }, { "cyl", v(0.7, 0.44, 0.44), v(0.4, 0.35, 0.1), v(0, 0, 90), "#8fa3b5" }, { "cyl", v(0.7, 0.44, 0.44), v(-0.4, 0.35, 0.1), v(0, 0, 90), "#8fa3b5" }, { "cyl", v(0.7, 0.44, 0.44), v(0.4, 0.35, -0.8), v(0, 0, 90), "#8fa3b5" }, { "cyl", v(0.7, 0.44, 0.44), v(-0.4, 0.35, -0.8), v(0, 0, 90), "#8fa3b5" }, { "ball", v(0.14, 0.14, 0.14), v(0.26, 1.86, 1.24), O, INK }, { "ball", v(0.14, 0.14, 0.14), v(-0.26, 1.86, 1.24), O, INK } },
	link = { { "box", v(0.12, 0.62, 0.12), v(0.18, 0, 0), O, STEEL, M.Metal }, { "box", v(0.12, 0.62, 0.12), v(-0.18, 0, 0), O, STEEL, M.Metal }, { "box", v(0.48, 0.12, 0.12), v(0, 0.3, 0), O, STEEL, M.Metal }, { "box", v(0.48, 0.12, 0.12), v(0, -0.3, 0), O, STEEL, M.Metal } },
	broken = { { "box", v(1.1, 1.1, 1.1), O, O, "#ff00dc" }, { "box", v(1.12, 0.55, 0.55), v(0, 0.28, 0.29), O, INK }, { "box", v(1.12, 0.55, 0.55), v(0, -0.28, -0.29), O, INK } },
	bubble = { { "ball", v(0.34, 0.34, 0.34), O, O, WHITE } },
	-- клетка Модератора: золотой замок, полосатый верх
	cage = bars(12, 1.75, 4.2, 0.17, STEEL),
}
table.insert(LIST.cage, { "cyl", v(0.3, 4, 4), v(0, 4.3, 0), v(0, 0, 90), "#ffb02e" })
table.insert(LIST.cage, { "cyl", v(0.3, 4, 4), v(0, 0.12, 0), v(0, 0, 90), INK })
table.insert(LIST.cage, { "box", v(0.9, 0.8, 0.4), v(0, 2, 1.85), O, "#ffc52e", M.Metal })
table.insert(LIST.cage, { "box", v(2.6, 0.7, 0.14), v(0, 3.5, 1.86), O, WHITE })

for name, rows in Ware do
	LIST[name] = rows
end

-- Вещь из лепки: как она выглядит, знает core/Shot. Серединой ставим в ноль и приводим к одному росту.
local MAT: { [string]: Enum.Material } = { metal = M.Metal, neon = M.Neon, glass = M.Glass }
local function sculpted(name: string): { Row }?
	local look = Shot.look(name)
	local low: Vector3, high: Vector3 = v(math.huge, math.huge, math.huge), v(-math.huge, -math.huge, -math.huge)
	for _, m in look or {} do
		local e = Kit[m.n]
		if e then
			low, high = low:Min(e.at - e.size / 2) :: Vector3, high:Max(e.at + e.size / 2) :: Vector3
		end
	end
	local size = high - low
	local big = math.max(size.X, size.Y, size.Z)
	if not look or big <= 0 or big == math.huge then
		return nil
	end
	local rows: { Row } = {}
	local k = math.min(1.5 / big, 1 / (size.X * size.Y * size.Z) ^ (1 / 3)) -- ядро толще тапка, поэтому меньше в длину
	for _, m in look do
		local e = Kit[m.n]
		if e then
			table.insert(rows, { "kit:" .. m.n, e.size * k, (e.at - (low + high) / 2) * k, O, m.color or "#ffffff", MAT[m.mat or ""] })
		end
	end
	return rows
end

local Things = { list = LIST }

-- Ключ лепки для вещи словаря; nil — такой сетки нет. Со знаком «=», чтобы не путать со сборными: skull есть и там, и там.
function Things.sculpt(name: string): string?
	local key = "=" .. name
	if not LIST[key] then
		local rows = sculpted(name)
		if not rows then
			return nil
		end
		LIST[key] = rows
	end
	return key
end

-- u — стадов в единице; color — цвет сцены. Вещь сцены создаётся, даже если запас кончился.
function Things.make(name: string, u: number, color: Color3?): Thing
	local t: Thing = { bits = {}, u = u, k = 1, at = Pool.AWAY }
	local rows = LIST[name] or error(`нет вещи {name}`)
	for _, r in rows do
		local c = if r[5] == "c" then color or Color3.new(1, 1, 1) else Color3.fromHex(r[5])
		local size: Vector3, turn: Vector3 = r[2], r[4]
		local b = Pool.take(r[1], size * u, c, r[6], r[7], true) :: Pool.Bit
		local at = CFrame.new((r[3] :: Vector3) * u) * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
		table.insert(t.bits, { b = b, at = at, size = size * u })
	end
	return t
end
-- k — во сколько раз увеличить (появление «выпрыгивает» от нуля)
function Things.put(t: Thing, at: CFrame, k: number?)
	local s = math.max(0.02, k or t.k)
	if math.abs(s - t.k) > 0.02 or s == 1 and t.k ~= 1 then
		t.k = s
		for _, x in t.bits do
			Pool.size(x.b, x.size * s)
		end
	end
	t.at = at
	for _, x in t.bits do
		Pool.move(x.b, at * (if t.k == 1 then x.at else CFrame.new(x.at.Position * t.k) * x.at.Rotation))
	end
end
function Things.free(t: Thing)
	for _, x in t.bits do
		Pool.give(x.b)
	end
	table.clear(t.bits)
end

return Things
