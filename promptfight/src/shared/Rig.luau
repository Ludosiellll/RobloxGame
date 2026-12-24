--!strict
-- Чертёж бойца: узлы, которые двигаются, и детали на них. Сам ничего не создаёт — это делает client/Puppet.
-- Место и размеры — в единицах боя, лицом в +Z, ступни на y = 0. Повторяет prototypes/prompt-fight/build.js.
local Rules = require("@game/ReplicatedStorage/Shared/core/Rules")

export type Piece = { n: number, s: string, size: Vector3, cf: CFrame, color: Color3, glow: boolean, tag: string? }
export type Node = { p: number, at: Vector3, k: number, turn: CFrame? }
export type Rig = {
	f: Rules.Fighter, nodes: { Node }, pieces: { Piece }, body: number, head: number, mouth: number, legs: { number }, arms: { number }, wings: { number }, tail: { number }, wheels: { number },
	eyes: { number }, height: number,
}
type V3 = { number }

local Rig = {}
local rad = math.rad

local function v3(a: V3): Vector3
	return Vector3.new(a[1], a[2], a[3])
end
local function angles(a: V3?): CFrame
	return if a then CFrame.Angles(rad(a[1]), rad(a[2]), rad(a[3])) else CFrame.identity
end

-- Где луч входит в деталь: нужно, чтобы лицо и руки легли на поверхность предмета.
local function cast(p: Piece, from: Vector3, dir: Vector3): number?
	local s = p.size
	local o: Vector3, d: Vector3 = p.cf:PointToObjectSpace(from) / s, p.cf:VectorToObjectSpace(dir) / s
	local function quad(a: number, b: number, c: number): number?
		local q = b * b - 4 * a * c
		if q < 0 or a < 1e-9 then
			return nil
		end
		local t = (-b - math.sqrt(q)) / (2 * a)
		return if t > 0 then t else nil
	end
	if p.s == "ball" then
		return quad(d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 0.25)
	elseif p.s == "cyl" or p.s == "cone" then
		local best: number? = nil
		-- у конуса радиус убывает кверху: x² + z² = (0,25 − y/2)²
		local a, b, c = d.X * d.X + d.Z * d.Z, 2 * (o.X * d.X + o.Z * d.Z), o.X * o.X + o.Z * o.Z
		if p.s == "cone" then
			local r, k = 0.25 - o.Y / 2, -d.Y / 2
			a, b, c = a - k * k, b - 2 * r * k, c - r * r
		else
			c -= 0.25
		end
		local t = quad(a, b, c)
		if t and math.abs(o.Y + d.Y * t) <= 0.5 then
			best = t
		end
		if math.abs(d.Y) > 1e-9 then
			for _, y in { -0.5, 0.5 } do
				local u = (y - o.Y) / d.Y
				local x, z = o.X + d.X * u, o.Z + d.Z * u
				local r = if p.s == "cone" and y > 0 then 0 else 0.5
				if u > 0 and x * x + z * z <= r * r and (best == nil or u < best) then
					best = u
				end
			end
		end
		return best
	end
	local near: number, far: number = -math.huge, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local oo: number, dd: number = (o :: any)[axis], (d :: any)[axis]
		if math.abs(dd) < 1e-9 then
			if math.abs(oo) > 0.5 then
				return nil
			end
		else
			local t1, t2 = (-0.5 - oo) / dd, (0.5 - oo) / dd
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			near = if t1 > near then t1 else near
			far = if t2 < far then t2 else far
		end
	end
	if near <= far and near > 0 then
		return near
	end
	return nil
end

-- Куда крепятся вещи: x, y, z, размер, наклон, к туловищу ли. Места свои у каждого строения.
local MOUNT: { [string]: { [string]: V3 } } = {
	beast = { top = { 0, 0.46, 0, 1.12 }, face = { 0, 0.1, 0.46, 1.12 }, skull = { 0, 0, 0, 1.12 }, back = { 0, 0.48, -0.05, 1 }, mount = { 0, 0.5, -0.1, 1 }, behind = { 0, 0.56, 0.1, 0.95, 82 }, chest = { 0, -0.3, 0.98, 0.85 }, arm = { 0.6, 0.02, 0.72 } },
	dragon = { top = { 0, 0.38, -0.05, 1 }, face = { 0, 0.13, 0.4, 1.1 }, skull = { 0, 0.05, -0.1, 1 }, back = { 0, 0.55, -0.5, 0.85, -48 }, mount = { 0, 0.75, -0.2, 0.9 }, behind = { 0, 0.45, -0.6, 1, 14 }, chest = { 0, 0.05, 0.88, 0.9 } },
	biped = { top = { 0, 0.42, 0, 1 }, face = { 0, 0, 0.4, 1 }, skull = { 0, 0, 0, 1 }, back = { 0, 0.72, -0.38, 0.85, -74 }, mount = { 0, 0.68, -0.1, 0.8 }, behind = { 0, 0.72, -0.4, 1 }, chest = { 0, 0.5, 0.41, 1 } },
	bird = { top = { 0, 0.46, 0, 1 }, face = { 0, 0.08, 0.36, 1.12 }, skull = { 0, 0, 0, 1 }, back = { 0, 0.6, -0.3, 0.9, -18 }, mount = { 0, 0.72, -0.1, 0.85 }, behind = { 0, 0.6, -0.35, 0.9, 42 }, chest = { 0, 0.1, 0.92, 0.85 }, arm = { 0.66, -0.05, 0.5 } },
	serpent = { top = { 0, 0.54, 0.08, 1.12 }, face = { 0, 0.24, 0.5, 1.12 }, skull = { 0, 0.1, 0.05, 1.2 }, back = { 0, 0.1, -0.95, 0.8 }, mount = { 0, 0.2, -0.9, 0.7 }, behind = { 0, 0.25, -0.9, 0.8, 80 }, chest = { 0, 0.3, 1.02, 0.7 }, arm = { 0.42, 0.55, 0.7 } },
	blob = { top = { 0, 1.98, 0, 1.35, 0, 1 }, face = { 0, 0.1, 0.22, 1.45 }, skull = { 0, -0.02, -0.62, 1.85 }, back = { 0, 1.72, -0.5, 1.05, -38 }, mount = { 0, 1.85, -0.1, 1 }, behind = { 0, 1.35, -0.9, 1.15, 8 }, chest = { 0, 0.52, 0.97, 1 }, arm = { 0.98, 0.95, 0.3 } },
	machine = { top = { 0, 0.76, -0.2, 1.25, 0, 1 }, face = { 0, 0.06, 0.02, 1.5 }, skull = { 0, 0.3, -1.2, 1.5 }, back = { 0, 0.74, -0.3, 0.9 }, mount = { 0, 0.74, -0.2, 1 }, behind = { 0, 0.8, -0.2, 1, 84 }, chest = { 0, -0.28, 1.12, 0.8, 0, 1 }, arm = { 0.84, 0.2, 0.5 } },
	thing = { face = { 0, 0.08, 0.02, 1.12 }, skull = { 0, 0.1, -0.55, 1.9 }, chest = { 0, -0.62, 0.02, 0.8 } },
}
local ON_HEAD = { top = true, face = true, skull = true }

function Rig.build(f: Rules.Fighter, calm: boolean?): Rig
	local nodes: { Node }, pieces: { Piece } = { { p = 0, at = Vector3.zero, k = 1 } }, {}
	local c0, c1, c2 = Color3.fromHex(f.colors[1]), Color3.fromHex(f.colors[2]), Color3.fromHex(f.colors[3])
	local white, black = Color3.new(1, 1, 1), Color3.fromHex("#17181c")
	local skin = if f.skin then Color3.fromHex(f.skin) else nil
	local R: Rig = { f = f, nodes = nodes, pieces = pieces, body = 0, head = 0, mouth = 0, legs = {}, arms = {}, wings = {}, tail = {}, wheels = {}, eyes = {}, height = 2 }

	local function node(p: number, x: number, y: number, z: number, k: number?): number
		table.insert(nodes, { p = p, at = Vector3.new(x, y, z), k = k or 1 })
		return #nodes
	end
	local function put(n: number, s: string, c: Color3, at: V3, size: V3, rot: V3?, glow: boolean?, tag: string?): Piece
		local p: Piece = { n = n, s = s, size = v3(size), cf = CFrame.new(v3(at)) * angles(rot), color = c, glow = glow == true, tag = tag }
		table.insert(pieces, p)
		return p
	end
	local function drop(test: (Piece) -> boolean)
		for i = #pieces, 1, -1 do
			if test(pieces[i]) then
				table.remove(pieces, i)
			end
		end
	end

	local function eyes(head: number, y: number, z: number, gap: number, size: number?)
		local r, n = size or 0.2, f.eyes
		drop(function(p)
			return p.tag == "eye"
		end)
		R.eyes = {}
		for i = 0, n - 1 do
			local side = if i == 0 then -1 else 1
			local e = node(head, if n == 3 then (i - 1) * gap * 1.15 else side * gap, y + (if n == 3 and i == 1 then 0.16 else 0), z)
			put(e, "ball", white, { 0, 0, 0 }, { r * 2, r * 2.2, r * 1.3 }, nil, false, "eye")
			local px, py = if f.derp then side * r * 0.4 else 0, if f.derp then side * r * 0.3 else 0
			put(e, "ball", black, { px, py - 0.02, r * 0.42 }, { r * 1.05, r * 1.25, r * 0.7 }, nil, false, "eye")
			put(e, "ball", white, { px + r * 0.2, py + r * 0.24, r * 0.72 }, { r * 0.36, r * 0.36, r * 0.2 }, nil, false, "eye")
			table.insert(R.eyes, e)
		end
		local bc = Color3.new(c0.R * 0.38, c0.G * 0.38, c0.B * 0.38)
		for _, s in { -1, 1 } do
			put(head, "box", bc, { s * gap, y + r * (if calm then 1.6 else 1.35), z + r * 0.4 }, { r * 2.3, r * 0.4, r * 0.7 }, { 0, 0, s * 20 * (if calm then -0.45 else 1) }, false, "eye")
		end
	end
	local function mouth(head: number, y: number, z: number, w: number)
		R.mouth = node(head, 0, y, z)
		put(R.mouth, "box", Color3.fromHex("#4a1420"), { 0, 0, 0 }, { w, w * 0.42, 0.1 }, nil, false, "mouth")
		if not calm then
			for _, s in { -1, 1 } do
				put(R.mouth, "cone", Color3.fromHex("#fffdf4"), { s * w * 0.3, w * 0.1, 0.05 }, { w * 0.17, w * 0.26, 0.08 }, { 180, 0, 0 }, false, "mouth")
			end
		end
	end
	local function leg(x: number, y: number, z: number, r: number, h: number, bare: boolean?): number
		local g = node(1, x, y, z)
		put(g, "cyl", c0, { 0, -h / 2, 0 }, { r, h, r })
		if not bare then
			put(g, "box", if skin then Color3.fromHex("#33261f") else c2, { 0, -h + 0.09, 0.09 }, { r * 1.25, 0.18, r * 1.7 })
		end
		table.insert(R.legs, g)
		return g
	end
	local function wing(s: number, x: number, y: number, z: number, k: number)
		local g = node(R.body, s * x, y, z)
		for i = 0, 3 do
			put(g, "box", if i % 2 == 1 then c1 else c0, { s * (0.35 + i * 0.3) * k, 0.18 - i * 0.03, -0.1 - i * 0.13 }, { 0.42 * k, 0.09, (1.15 - i * 0.17) * k }, { 0, s * (18 + i * 7), s * 10 })
		end
		table.insert(R.wings, g)
	end
	local function body(y: number): number
		R.body = node(1, 0, y, 0)
		return R.body
	end
	local function headAt(x: number, y: number, z: number): number
		R.head = node(R.body, x, y, z)
		return R.head
	end

	local P = f.plan
	if P == "beast" then
		local b = body(1.05)
		put(b, "box", c0, { 0, 0, 0 }, { 1.1, 1, 1.75 })
		put(b, "box", c1, { 0, -0.32, 0.05 }, { 0.9, 0.45, 1.5 })
		for _, z in { 0.55, -0.55 } do
			for _, x in { -0.36, 0.36 } do
				leg(x, 0.75, z, 0.32, 0.75)
			end
		end
		local h = headAt(0, 0.62, 0.95)
		put(h, "box", c0, { 0, 0, 0 }, { 1.15, 0.95, 0.9 })
		put(h, "box", c1, { 0, -0.22, 0.46 }, { 0.62, 0.42, 0.4 })
		put(h, "ball", c2, { 0, -0.06, 0.7 }, { 0.22, 0.16, 0.14 })
		eyes(h, 0.16, 0.46, 0.28)
		mouth(h, -0.36, 0.64, 0.4)
		local p = node(b, 0, 0.3, -0.85)
		for i = 0, 3 do
			put(p, "box", if i == 3 then c1 else c0, { 0, 0.12, -0.14 }, { 0.24, 0.24, 0.4 }, { 35, 0, 0 })
			table.insert(R.tail, p)
			p = node(p, 0, 0.26, -0.24)
		end
	elseif P == "dragon" then
		local b = body(1.2)
		put(b, "ball", c0, { 0, 0, 0 }, { 1.35, 1.5, 1.6 })
		put(b, "ball", c1, { 0, -0.08, 0.22 }, { 1, 1.25, 1.35 })
		for _, x in { -0.42, 0.42 } do
			leg(x, 0.8, 0, 0.42, 0.8)
		end
		for _, s in { -1, 1 } do
			local g = node(b, s * 0.6, 0.15, 0.45)
			put(g, "cyl", c0, { 0, -0.22, 0.1 }, { 0.2, 0.5, 0.2 }, { -35, 0, 0 })
			put(g, "cone", c1, { 0, -0.46, 0.3 }, { 0.18, 0.22, 0.18 }, { 120, 0, 0 })
			table.insert(R.arms, g)
		end
		put(b, "cyl", c0, { 0, 0.75, 0.3 }, { 0.62, 0.8, 0.62 }, { 22, 0, 0 })
		local h = headAt(0, 1.3, 0.55)
		put(h, "box", c0, { 0, 0, 0 }, { 0.95, 0.8, 0.85 })
		put(h, "box", c0, { 0, -0.12, 0.6 }, { 0.66, 0.42, 0.75 })
		put(h, "ball", c2, { 0.16, 0.06, 0.97 }, { 0.1, 0.1, 0.08 })
		put(h, "ball", c2, { -0.16, 0.06, 0.97 }, { 0.1, 0.1, 0.08 })
		eyes(h, 0.18, 0.42, 0.27)
		mouth(h, -0.34, 0.92, 0.46)
		if not f.nowings then
			for _, s in { -1, 1 } do
				wing(s, 0.55, 0.45, -0.25, 1.25)
			end
		end
		local p = node(b, 0, -0.35, -0.65)
		for i = 0, 4 do
			put(p, "box", c0, { 0, 0, -0.2 }, { 0.55 - i * 0.09, 0.5 - i * 0.08, 0.5 })
			put(p, "cone", c1, { 0, 0.34 - i * 0.04, -0.2 }, { 0.2, 0.3, 0.24 })
			table.insert(R.tail, p)
			p = node(p, 0, 0.02, -0.4)
		end
		put(p, "cone", c1, { 0, 0, 0 }, { 0.4, 0.5, 0.16 }, { -90, 0, 0 })
		for i = 0, 2 do
			put(b, "cone", c1, { 0, 0.72 - i * 0.3, -0.62 - i * 0.1 }, { 0.24, 0.36, 0.3 }, { -35, 0, 0 })
		end
	elseif P == "biped" then
		local b = body(0.85)
		put(b, "box", c0, { 0, 0.5, 0 }, { 1.15, 1.1, 0.8 })
		put(b, "box", c1, { 0, 0.02, 0 }, { 1.05, 0.28, 0.84 })
		for _, x in { -0.32, 0.32 } do
			leg(x, 0.85, 0, 0.38, 0.85)
		end
		for _, s in { -1, 1 } do
			local g = node(b, s * 0.74, 0.92, 0)
			put(g, "ball", c1, { 0, 0, 0 }, { 0.46, 0.46, 0.46 })
			put(g, "cyl", c0, { s * 0.04, -0.4, 0 }, { 0.3, 0.7, 0.3 })
			put(g, "ball", skin or c1, { s * 0.04, -0.82, 0.04 }, { 0.44, 0.44, 0.44 })
			table.insert(R.arms, g)
		end
		local h = headAt(0, 1.5, 0.03)
		put(h, "box", skin or (if f.colors[3] == "#f0c9a0" then c2 else c0), { 0, 0, 0 }, { 0.95, 0.85, 0.85 })
		eyes(h, 0.06, 0.4, 0.23, 0.17)
		mouth(h, -0.26, 0.42, 0.4)
	elseif P == "bird" then
		local b, beak = body(1.05), Color3.fromHex("#ff8a24")
		put(b, "ball", c0, { 0, 0, 0 }, { 1.5, 1.45, 1.75 })
		put(b, "ball", if f.colors[2] == "#ff8a24" then Color3.fromHex("#fff0b0") else c1, { 0, -0.08, 0.3 }, { 1.2, 1.2, 1.3 })
		put(b, "cone", c0, { 0, 0.28, -0.95 }, { 0.7, 0.8, 0.3 }, { -60, 0, 0 })
		for _, x in { -0.3, 0.3 } do
			put(leg(x, 0.5, 0.05, 0.13, 0.5, true), "box", beak, { 0, -0.45, 0.16 }, { 0.42, 0.1, 0.52 })
		end
		local h = headAt(0, 0.95, 0.5)
		put(h, "ball", c0, { 0, 0, 0 }, { 1.05, 1, 1 })
		put(h, "cone", beak, { 0, -0.1, 0.66 }, { 0.62, 0.6, 0.36 }, { 90, 0, 0 })
		eyes(h, 0.14, 0.38, 0.27)
		mouth(h, -0.24, 0.58, 0.26)
		for _, s in { -1, 1 } do
			wing(s, 0.6, 0.15, -0.05, if f.fly then 1.1 else 0.7)
		end
	elseif P == "serpent" then
		local b = body(0.42)
		local p = node(b, 0, 0, -1.5)
		for i = 0, 6 do
			local w = 0.42 + i * 0.09
			put(p, "ball", if i % 2 == 1 then c0 else c0:Lerp(c1, 0.28), { 0, 0, 0 }, { w, w, w * 1.25 })
			table.insert(R.tail, p)
			p = node(p, 0, if i > 3 then 0.42 else 0.03, if i > 3 then 0.16 else 0.42)
		end
		R.head = p
		put(p, "ball", c0, { 0, 0.1, 0.1 }, { 1.2, 0.95, 1.25 })
		put(p, "ball", c1, { 0, -0.12, 0.16 }, { 1.05, 0.62, 1.12 })
		put(p, "box", Color3.fromHex("#ff4d6a"), { 0, -0.12, 0.85 }, { 0.1, 0.05, 0.4 })
		eyes(p, 0.3, 0.46, 0.3, 0.19)
		mouth(p, -0.08, 0.68, 0.5)
	elseif P == "machine" then
		local b = body(0.75)
		put(b, "box", c0, { 0, 0.1, 0 }, { 1.6, 0.75, 2.2 })
		put(b, "box", c1, { 0, 0.5, -0.2 }, { 1.2, 0.55, 1.2 })
		for _, x in { -0.8, 0.8 } do
			for _, z in { -0.72, 0, 0.72 } do
				local w, s = node(1, x, 0.4, z), math.sign(x)
				put(w, "cyl", c2, { 0, 0, 0 }, { 0.8, 0.34, 0.8 }, { 0, 0, 90 })
				put(w, "cyl", c1, { s * 0.1, 0, 0 }, { 0.4, 0.3, 0.4 }, { 0, 0, 90 })
				put(w, "box", c1, { s * 0.19, 0, 0 }, { 0.08, 0.56, 0.14 })
				table.insert(R.wheels, w)
			end
		end
		local h = headAt(0, 0.12, 1.08)
		eyes(h, 0.12, 0.06, 0.36, 0.22)
		mouth(h, -0.2, 0.1, 0.6)
	elseif P == "thing" then
		local b = body(0)
		for _, x in { -0.34, 0.34 } do
			leg(x, 0.62, 0, 0.22, 0.62)
		end
		for _, s in { -1, 1 } do
			local g = node(b, s * 0.95, 1.35, 0.1)
			put(g, "cyl", c2, { s * 0.16, -0.22, 0.05 }, { 0.13, 0.55, 0.13 }, { 0, 0, s * 34 })
			put(g, "ball", c1, { s * 0.34, -0.5, 0.08 }, { 0.36, 0.36, 0.36 })
			table.insert(R.arms, g)
		end
		headAt(0, 1.6, 0.5)
		local own = false
		for _, x in f.extra do
			own = own or x.on == "body"
		end
		if not own then
			put(b, "box", c0, { 0, 1.45, 0 }, { 1.4, 1.6, 1.1 }, nil, false, "shape")
		end
	else
		local b, fish = body(0), f.body == "fish"
		put(b, "ball", c0, { 0, 1.02, 0 }, if fish then { 1.8, 1.9, 2.7 } else { 2, 2.04, 1.9 })
		if f.body == "puddle" then
			put(b, "ball", c0, { 0, 0.28, 0 }, { 2.3, 0.6, 2.2 })
		elseif fish then
			put(b, "ball", c1, { 0, 0.8, 0.2 }, { 1.55, 1.5, 2.4 })
		else
			for _, x in { -0.42, 0.42 } do
				leg(x, 0.3, 0.12, 0.3, 0.3)
			end
		end
		local h = headAt(0, 1.15, if fish then 0.98 else 0.62)
		eyes(h, 0.16, 0.26, 0.33, 0.25)
		mouth(h, -0.28, 0.36, 0.6)
	end

	if f.neck > 0 and (P == "beast" or P == "bird") then
		local h = nodes[R.head]
		put(R.body, "cyl", c0, { 0, h.at.Y - 0.1 + f.neck / 2, h.at.Z - 0.12 }, { 0.42, f.neck + 0.7, 0.42 })
		h.at += Vector3.new(0, f.neck, 0)
	end

	-- детали слова: от земли, а не от центра туловища
	local loose = {}
	local sink = nodes[R.body].at.Y
	for _, x in f.extra do
		if x.on == "head" and P ~= "thing" then
			put(R.head, x.s, Color3.fromHex(x.c), x.at, x.size, x.rot, x.glow)
		elseif x.on == "body" or x.on == "head" then
			local p = put(R.body, x.s, Color3.fromHex(x.c), x.at, x.size, x.rot, x.glow, "shape")
			p.cf += Vector3.new(0, -sink, 0)
		else
			table.insert(loose, x)
		end
	end

	-- предмет: лицо и руки ложатся на его поверхность
	local function surface(from: V3, dir: V3): Vector3?
		local best: number? = nil
		for _, p in pieces do
			if p.tag == "shape" then
				local t = cast(p, v3(from), v3(dir))
				if t and (best == nil or t < best) then
					best = t
				end
			end
		end
		return if best then v3(from) + v3(dir) * best else nil
	end
	if P == "thing" then
		local hit = surface({ 0, 1.55, 6 }, { 0, 0, -1 })
		nodes[R.head].at = Vector3.new(0, 1.55, if hit then hit.Z else 0.5)
		eyes(R.head, 0.14, 0.06, 0.27, 0.2)
		mouth(R.head, -0.24, 0.07, 0.44)
		for i, g in R.arms do
			local d = if i == 2 then 1 else -1
			local side = surface({ d * 6, 1.35, 0.1 }, { -d, 0, 0 })
			nodes[g].at = Vector3.new(d * math.clamp(if side then math.abs(side.X) - 0.04 else 0.5, 0.3, 1.25), 1.35, 0.1)
		end
	end

	-- вещи из наборов
	if #loose > 0 then
		local M: { [string]: { n: number, cf: CFrame, k: number } } = {}
		local function mount(k: string, a: V3)
			M[k] = { n = if a[6] or not ON_HEAD[k] then R.body else R.head, cf = CFrame.new(a[1], a[2], a[3]) * CFrame.Angles(rad(a[5] or 0), 0, 0), k = a[4] or 1 }
		end
		for k, a in MOUNT[P] do
			if k ~= "arm" then
				mount(k, a)
			end
		end
		if P == "thing" then
			local up, back = surface({ 0, 6, 0.1 }, { 0, -1, 0 }), surface({ 0, 1.6, -6 }, { 0, 0, 1 })
			local top, rear = if up then up.Y else 2.3, if back then back.Z else -0.4
			mount("top", { 0, top - 0.06, 0, 1.15, 0, 1 })
			mount("back", { 0, 1.7, rear + 0.06, 0.9, -80 })
			mount("mount", { 0, top - 0.1, -0.1, 0.9 })
			mount("behind", { 0, 1.75, rear, 1.05 })
			local c = surface({ 0, 0.95, 6 }, { 0, 0, -1 })
			mount("chest", { 0, 0.95, if c then c.Z + 0.01 else 0.5, 0.8 })
		end
		local hands = false
		for _, x in loose do
			hands = hands or x.on:sub(1, 4) == "hand"
		end
		local arm = MOUNT[P].arm
		if hands and #R.arms == 0 and arm then
			for _, s in { -1, 1 } do
				local g = node(R.body, s * arm[1], arm[2], arm[3])
				put(g, "cyl", c0, { s * 0.12, -0.12, 0.1 }, { 0.2, 0.5, 0.2 }, { -40, 0, s * 40 })
				put(g, "ball", c1, { s * 0.26, -0.28, 0.28 }, { 0.34, 0.34, 0.34 })
				table.insert(R.arms, g)
			end
		end
		if #R.arms == 2 then
			local a: V3 = if P == "biped" then { 0.04, -0.82, 0.1, 1 } elseif P == "thing" then { 0.34, -0.5, 0.12, 0.85 } elseif P == "dragon" then { 0, -0.45, 0.35, 0.85 } else { 0.26, -0.28, 0.32, 0.85 }
			for i, k in { "hand2", "hand" } do
				local s = if i == 2 then 1 else -1
				M[k] = { n = R.arms[i], cf = CFrame.new(s * a[1], a[2], a[3]), k = a[4] }
			end
		end
		for _, x in loose do
			for _, k in if x.on == "hands" then { "hand", "hand2" } else { x.on } do
				local m = M[k]
				if m then
					local p = put(m.n, x.s, Color3.fromHex(x.c), x.at, { x.size[1] * m.k, x.size[2] * m.k, x.size[3] * m.k }, x.rot, x.glow)
					p.cf = m.cf * CFrame.new(p.cf.Position * m.k) * p.cf.Rotation
				end
			end
		end
	end

	if f.fly and #R.wings == 0 then
		for _, s in { -1, 1 } do
			wing(s, 0.55, if P == "thing" then 1.7 elseif P == "blob" then 1.4 else 0.5, -0.35, 0.9)
		end
	end
	if f.headless then
		-- голову прячем вместе со всем, что на ней
		local under: { [number]: boolean } = { [R.head] = true }
		for i, n in nodes do
			if under[n.p] then
				under[i] = true
			end
		end
		drop(function(p)
			return under[p.n]
		end)
		local far = P == "thing" or P == "blob" or P == "machine"
		local g = node(R.head, 0, if far then 0.9 else 0, if far then -0.4 else 0)
		if f.headless == "cone" then
			local orange = Color3.fromHex("#ff6a1f")
			put(g, "cone", orange, { 0, 0.3, 0 }, { 0.95, 1.3, 0.95 })
			put(g, "cyl", white, { 0, 0.3, 0 }, { 0.56, 0.2, 0.56 })
			put(g, "box", orange, { 0, -0.36, 0 }, { 1.15, 0.12, 1.15 })
		else
			put(g, "box", Color3.fromHex("#cfd6d8"), { 0, 0, 0 }, { 1.1, 0.75, 0.7 })
			put(g, "box", Color3.fromHex("#c98a44"), { -0.2, 0.48, 0 }, { 0.5, 0.5, 0.12 })
			put(g, "box", Color3.fromHex("#d79a52"), { 0.25, 0.42, 0.1 }, { 0.5, 0.5, 0.12 })
		end
		eyes(g, 0.02, 0.4, 0.22, 0.16)
		R.mouth = 0
	end
	if f.flip then
		nodes[R.head].turn = CFrame.Angles(0, 0, math.pi)
	end
	if f.headScale then
		nodes[R.head].k = f.headScale
	end
	if f.limp then
		for i, g in R.legs do
			local k = if i % 2 == 0 then 0.62 else 1.15
			for _, p in pieces do
				if p.n == g then
					p.size *= Vector3.new(1, k, 1)
					p.cf = CFrame.new(p.cf.Position * Vector3.new(1, k, 1)) * p.cf.Rotation
				end
			end
		end
	end

	-- рост в спокойной позе
	local top = 0
	local frames, scales = Rig.rest(R)
	for _, p in pieces do
		local cf, k = frames[p.n] * CFrame.new(p.cf.Position * scales[p.n]) * p.cf.Rotation, scales[p.n]
		local s = p.size * k / 2
		local up = if p.s == "ball" then math.sqrt((cf.RightVector.Y * s.X) ^ 2 + (cf.UpVector.Y * s.Y) ^ 2 + (cf.LookVector.Y * s.Z) ^ 2) else math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
		top = math.max(top, cf.Position.Y + up)
	end
	R.height = top * f.scale
	return R
end

-- Места узлов без движения и их масштаб.
function Rig.rest(R: Rig): ({ CFrame }, { number })
	local frames, scales = {}, {}
	for i, n in R.nodes do
		if n.p == 0 then
			frames[i], scales[i] = CFrame.new(n.at), n.k
		else
			frames[i] = frames[n.p] * CFrame.new(n.at * scales[n.p]) * (n.turn or CFrame.identity)
			scales[i] = scales[n.p] * n.k
		end
	end
	return frames, scales
end

return Rig
