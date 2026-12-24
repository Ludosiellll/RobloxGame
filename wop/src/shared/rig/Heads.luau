--!strict
-- Несколько голов у любого тела: f.heads от 1 до 5 (или heads в строке вида). Копии зовутся так же, как первая голова, поэтому поза и лицо у всех общие.
local Kit = require("../data/Kit") :: { [string]: any }
local V = Vector3.new
local rad = math.rad

local Heads = {}
Heads.most = 5
local TRIS, PIECES = 36000, 90 -- предел бойца из docs/RIG.md
function Heads.count(B: any): number
	local own = B.look.heads
	-- у предмета, машины и шара голова — всё тело, больше трёх не помещается
	local most = if B.R.family == "serpent" then 4 elseif B.R.index.head then Heads.most else 3
	return math.clamp(math.floor(B.f.heads or (if type(own) == "number" then own else 1)), 1, most)
end
-- места: 0 — посередине, −1 и 1 — по бокам
local function places(n: number): { number }
	return ({ { 0 }, { -0.62, 0.62 }, { 0, -1, 1 }, { -0.45, 0.45, -1.35, 1.35 }, { 0, -0.8, 0.8, -1.55, 1.55 } } :: { { number } })[n]
end
Heads.places = places
local FACE = { "eye", "lid", "low", "brow", "mouth", "jaw", "ear" }
local function facial(name: string): boolean
	for _, x in FACE do
		if name:sub(1, #x) == x then
			return true
		end
	end
	return false
end

-- сколько весит боец сейчас и сколько прибавит копия узлов со from
local function weight(R: any, inside: { [number]: any }?): (number, number)
	local tris, count = 0, 0
	for _, q in R.pieces do
		if (not inside or inside[q.node]) and not (inside and q.part == "low") then
			local e = if inside then Kit[q.part .. "_x"] or Kit[q.part] else Kit[q.part]
			tris += if e then e.tris else 0
			count += 1
		end
	end
	return tris, count
end
local function under(R: any, from: number): { [number]: any }
	local set: { [number]: any } = { [from] = true }
	for i = from + 1, #R.nodes do
		set[i] = set[R.nodes[i].p]
	end
	return set
end
-- столько голов, сколько влезает в предел
local function fit(R: any, n: number, inside: { [number]: any }): number
	local tris, count = weight(R)
	local more, bits = weight(R, inside)
	while n > 2 and (tris + (more + (if R.index.head and R.nodes[R.index.head].p == R.index.neck then 0 else 320)) * (n - 1) > TRIS or count + (bits + 1) * (n - 1) > PIECES) do
		n -= 1
	end
	return n
end

-- Копия поддерева from под родителя p на место at; возвращает новый корень.
local function copy(R: any, from: number, p: number, at: CFrame, k: number, two: boolean): number
	local map: { [number]: number } = { [from] = 0 }
	local last = #R.nodes
	for i = from, last do
		local n = R.nodes[i]
		if i == from or map[n.p] then
			table.insert(R.nodes, { name = n.name, p = if i == from then p else map[n.p], at = if i == from then at else n.at, k = if i == from then n.k * k else n.k })
			map[i] = #R.nodes
		end
	end
	for i = 1, #R.pieces do
		local q = R.pieces[i]
		-- у копии сетки легче (models/lite.py), нижнего века нет, шапка — только когда голов две
		if map[q.node] and q.part ~= "low" and (q.tag ~= "gear" or two or Kit[q.part .. "_x"]) then
			local c = table.clone(q)
			c.node = map[q.node]
			if Kit[c.part .. "_x"] then
				c.part ..= "_x"
			end
			table.insert(R.pieces, c)
		end
	end
	return map[from]
end

function Heads.grow(Build: any, B: any)
	local n, R = Heads.count(B), B.R
	if n < 2 or R.family == "serpent" and not B.look.snail then -- змея растит шеи сама
		return
	end
	local head = R.index.head
	if head then
		local long = R.index.neck ~= nil and R.nodes[head].p == R.index.neck
		local top: number = if long then R.index.neck else head
		n = fit(R, n, under(R, top))
		local list = places(n)
		local small = ({ 1, 0.92, 0.84, 0.76, 0.7 })[n]
		local main = R.nodes[top]
		local at, p = main.at, main.p
		local wide = 0.72 * R.nodes[head].k / 1.12
		-- у зверей морды расходятся на свою ширину: сколько не добрала шея, добавляет сдвиг
		local skull = 0
		for _, q in R.pieces do
			if q.node == head and q.part:sub(1, 3) == "hd_" then
				skull = math.max(skull, q.size.X)
			end
		end
		local off = math.clamp(skull * R.nodes[head].k * 0.74 - R.nodes[head].at.Position.Magnitude * 0.56, 0.17, 0.6)
		local function place(u: number): CFrame
			if long then -- у зверя и дракона веером расходятся шеи
				return at * CFrame.new(u * off, -0.05 * math.abs(u), -0.06 * math.abs(u)) * CFrame.Angles(0, 0, rad(-u * 34)) * CFrame.Angles(0, rad(u * 16), 0)
			end
			return CFrame.new(u * wide, -0.13 * u * u, 0) * at * CFrame.Angles(0, rad(u * 14), 0) * CFrame.Angles(0, 0, rad(-u * 17))
		end
		for i = 2, n do
			local new = copy(R, top, p, place(list[i]), small, n == 2)
			if long then -- сама морда держится почти прямо
				for j = new, #R.nodes do
					if R.nodes[j].name == "head" then
						R.nodes[j].at *= CFrame.Angles(0, 0, rad(list[i] * 24))
					end
				end
			else
				local to = R.nodes[new].at.Position
				local from = V(at.X + (to.X - at.X) * 0.35, at.Y - 0.2, at.Z)
				local up = (to - from).Unit
				local right = up:Cross(Vector3.zAxis).Unit
				Build.put(B, p, if Kit.nk_beast_x then "nk_beast_x" else "nk_beast", if B.f.skin then "s" else (B.look.c or {}).head or "a", { at = CFrame.fromMatrix(from, right, up, right:Cross(up)), k = V(0.72, (to - from).Magnitude / 0.4 + 0.25, 0.72) })
			end
		end
		main.at = place(list[1])
		main.k *= if n > 2 then 0.94 else small
		return
	end
	-- лицо прямо на теле: сверху на шеях вырастают маленькие копии
	local body = R.index.torso
	local face = R.mounts.top
	if not body or not face then
		return
	end
	local size: Vector3 = if typeof(R.mounts.body.k) == "Vector3" then R.mounts.body.k else V(1, 1, 1)
	local pieces: { any } = {}
	for _, q in R.pieces do
		if q.tag ~= "gear" and q.node == body then
			table.insert(pieces, q)
		end
	end
	local kids: { number } = {}
	for i, m in R.nodes do
		if m.p == body and facial(m.name) then
			table.insert(kids, i)
		end
	end
	local inside: { [number]: any } = { [body] = true }
	for _, i in kids do
		for j in under(R, i) do
			inside[j] = true
		end
	end
	n = fit(R, n, inside)
	local spots = if n == 2 then { 0.75 } else { -0.9, 0.9 }
	local k = math.clamp(0.62 / math.max(size.X, size.Y * 0.8), 0.3, 0.62)
	for _, u in spots do
		local neck = { name = "neck", p = body, at = face.cf * CFrame.new(u * size.X * 0.36, -0.12 - 0.1 * math.abs(u) * size.Y, -0.05) * CFrame.Angles(0, 0, rad(-u * 26)), k = 1 }
		table.insert(R.nodes, neck)
		local at = #R.nodes
		Build.put(B, at, if Kit.nk_long_x then "nk_long_x" else "nk_long", "a", { k = V(0.72, 1.1, 0.72) })
		table.insert(R.nodes, { name = "head", p = at, at = CFrame.new(0, 0.36, 0) * CFrame.Angles(0, 0, rad(u * 14)), k = k })
		local base = #R.nodes
		for _, q in pieces do
			local c = table.clone(q)
			c.node = base
			table.insert(R.pieces, c)
		end
		for _, i in kids do
			copy(R, i, base, R.nodes[i].at, 1, false)
		end
	end
end

return Heads
