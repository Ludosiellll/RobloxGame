--!strict
-- Боец попроще: в Свалке их восемь, и телефону столько деталей не нужно. Убираем то, чего издали не видно: запасные рты, веки, зрачки, мелочь на вещах, потом самое мелкое на теле.
-- Одинаковые детали (четыре лапы, обе руки) уходят только вместе, глаза остаются всегда.
type Group = { v: number, list: { number } }
local Lite = {}

local function rank(q: any): number
	local tag, area = q.tag, math.max(q.size.X * q.size.Y, q.size.X * q.size.Z, q.size.Y * q.size.Z)
	if q.part == "low" then
		return 1
	elseif tag == "eye" then
		return if q.part:sub(-2) == "_2" then 2 else math.huge
	elseif tag == "gear" and area < 0.1 then
		return 3
	elseif q.part == "lid" then
		return 4
	end
	return 5 + area
end

-- какие номера оставить, чтобы вышло около n. mouth — какой рот виден сейчас
function Lite.keep(pieces: { any }, n: number, mouth: string?): { boolean }
	local keep: { boolean }, left = {}, 0
	local groups: { [string]: Group } = {}
	local face: string? = nil
	for _, q in pieces do -- рот один: тот, что виден, иначе первый
		if q.tag and q.tag:sub(1, 6) == "mouth:" and (not face or q.tag == "mouth:" .. (mouth or "")) then
			face = q.tag
		end
	end
	for i, q in pieces do
		keep[i] = not (q.tag and q.tag:sub(1, 6) == "mouth:") or q.tag == face
		if keep[i] then
			left += 1
			local v = rank(q)
			if v < math.huge and not (face and q.tag == face) then
				local name = (q.part:gsub("_l$", ""))
				local g: Group = groups[name] or { v = v, list = {} }
				g.v = math.max(g.v, v)
				table.insert(g.list, i)
				groups[name] = g
			end
		end
	end
	local order: { Group } = {}
	for _, g in groups do
		table.insert(order, g)
	end
	table.sort(order, function(a: Group, b: Group)
		return if a.v == b.v then a.list[1] < b.list[1] else a.v < b.v
	end)
	for _, g in order do
		if left <= n then
			break
		end
		for _, i in g.list do
			keep[i] = false
			left -= 1
		end
	end
	return keep
end

-- Убрать лишнее у куклы. Чертёж общий на многих не бывает, но свой список деталей делаем отдельно
function Lite.cut(P: any, n: number)
	if P.gone or #P.parts <= n then
		return
	end
	local keep = Lite.keep(P.rig.pieces, n, P.mouth)
	local rig = table.clone(P.rig)
	local pieces, parts, sizes = {}, {}, {}
	for i, q in P.rig.pieces do
		if keep[i] then
			if q.tag and q.tag:sub(1, 6) == "mouth:" then -- единственный рот больше не меняется
				q = table.clone(q)
				q.tag = nil
				P.parts[i].Transparency = 0
			end
			table.insert(pieces, q)
			table.insert(parts, P.parts[i])
			table.insert(sizes, P.sizes[i])
		else
			P.parts[i]:Destroy()
		end
	end
	rig.pieces = pieces
	P.rig, P.parts, P.sizes = rig, parts, sizes
end

return Lite
