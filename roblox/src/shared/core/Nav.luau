--!strict
-- Пути моржа. Он обходит стены и мебель: любой отрезок пути проверен с запасом на его ширину.
-- Далёкие места соединяют точки Layout.nav, лишние точки срезаются, если прямая свободна.
local Config = require("./Config")
local Geo = require("./Geo")
local Layout = require("./Layout")

export type Point = { x: number, z: number }

local Nav = {}

Nav.clearance = Config.host.radius - 0.2

-- Всё, во что он может врезаться, стоя на полу.
local solids: { Geo.Box } = {}
for _, list in { Layout.walls, Layout.furniture } do
	for _, b in list do
		if b.y0 < Config.host.height then
			table.insert(solids, b)
		end
	end
end
for _, s in Layout.gallery.stairs do
	-- под верхом лестницы он проходит: ступени выше его роста только у z < 3,5
	table.insert(solids, { id = s.id, x = (s.x0 + s.x1) / 2, z = (3.5 + s.zBottom) / 2, sx = s.x1 - s.x0, sz = s.zBottom - 3.5, y0 = 0, y1 = 14 })
end
table.insert(solids, { id = "tub", x = Layout.rail[1][1], z = Layout.rail[1][2], sx = Config.tub.width, sz = Config.tub.length, y0 = 0, y1 = Config.tub.height })
Nav.solids = solids

local R = Nav.clearance

-- Ближе R к предмету отрезок подходит, если пересёк его или прошёл рядом с углом.
local function touches(ax: number, az: number, bx: number, bz: number, b: Geo.Box): boolean
	if not Geo.segmentHits(ax, az, bx, bz, b, R) then
		return false
	end
	if Geo.segmentHits(ax, az, bx, bz, b, 0) or Geo.boxDistance(ax, az, b) < R or Geo.boxDistance(bx, bz, b) < R then
		return true
	end
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	if len2 < 1e-9 then
		return false
	end
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local cx, cz = b.x + sx * b.sx / 2, b.z + sz * b.sz / 2
			local k = math.clamp(((cx - ax) * dx + (cz - az) * dz) / len2, 0, 1)
			if Geo.distance(ax + dx * k, az + dz * k, cx, cz) < R then
				return true
			end
		end
	end
	return false
end

function Nav.clear(ax: number, az: number, bx: number, bz: number): boolean
	for _, b in solids do
		if touches(ax, az, bx, bz, b) then
			return false
		end
	end
	return true
end

-- Сетка свободных мест в один стад.
local X0, X1, Z0, Z1 = -56, 56, -48, 24
local W = X1 - X0 + 1
local grid: { boolean } = table.create(W * (Z1 - Z0 + 1), false)
for x = X0, X1 do
	for z = Z0, Z1 do
		grid[(z - Z0) * W + x - X0 + 1] = Layout.roomAt(x, z) ~= nil
	end
end
for _, b in solids do
	for x = math.max(X0, math.floor(b.x - b.sx / 2 - R)), math.min(X1, math.ceil(b.x + b.sx / 2 + R)) do
		for z = math.max(Z0, math.floor(b.z - b.sz / 2 - R)), math.min(Z1, math.ceil(b.z + b.sz / 2 + R)) do
			if Geo.boxDistance(x, z, b) < R then
				grid[(z - Z0) * W + x - X0 + 1] = false
			end
		end
	end
end

-- Карман, из которого не видно ни одной точки пути, для него всё равно что стена.
for i, free in grid do
	if free then
		local x, z = X0 + (i - 1) % W, Z0 + (i - 1) // W
		local seen = false
		for _, n in Layout.nav do
			if Nav.clear(x, z, n.x, n.z) then
				seen = true
				break
			end
		end
		grid[i] = seen
	end
end

function Nav.free(x: number, z: number): boolean
	local gx, gz = math.round(x), math.round(z)
	return gx >= X0 and gx <= X1 and gz >= Z0 and gz <= Z1 and grid[(gz - Z0) * W + gx - X0 + 1]
end

local function exact(x: number, z: number): boolean
	for _, b in solids do
		if Geo.boxDistance(x, z, b) < R then
			return false
		end
	end
	return Layout.roomAt(x, z) ~= nil
end

local function freeCell(x: number, z: number, room: string?): Point?
	local best, bx, bz = math.huge, 0, 0
	for gz = Z0, Z1 do
		for gx = X0, X1 do
			if grid[(gz - Z0) * W + gx - X0 + 1] then
				local d = (gx - x) ^ 2 + (gz - z) ^ 2
				if d < best and (room == nil or Layout.roomAt(gx, gz) == room) then
					best, bx, bz = d, gx, gz
				end
			end
		end
	end
	return if best < math.huge then { x = bx, z = bz } else nil
end

-- Ближайшее место, где он помещается. В той же комнате, а если задано room — в ней.
function Nav.nearest(x: number, z: number, room: string?): Point?
	local want = room or Layout.roomAt(x, z)
	if exact(x, z) and Nav.free(x, z) and (want == nil or Layout.roomAt(x, z) == want) then
		return { x = x, z = z }
	end
	return freeCell(x, z, want)
end

local nodes = Layout.nav
local index: { [string]: number } = {}
for i, n in nodes do
	index[n.id] = i
end
local edges: { { number } } = {}
for i, n in nodes do
	local list = {}
	for _, id in n.to do
		table.insert(list, index[id])
	end
	edges[i] = list
end

-- Кратчайший путь по точкам. Точек два с половиной десятка, поэтому без кучи.
local function route(fx: number, fz: number, tx: number, tz: number, room: string?): { Point }
	local n = #nodes
	local cost, from, done = table.create(n, math.huge), table.create(n, 0), table.create(n, false)
	local exit = table.create(n, math.huge)
	for i, p in nodes do
		if room == nil or Layout.roomAt(p.x, p.z) == room then
			if Nav.clear(fx, fz, p.x, p.z) then
				cost[i] = Geo.distance(fx, fz, p.x, p.z)
			end
			if Nav.clear(p.x, p.z, tx, tz) then
				exit[i] = Geo.distance(p.x, p.z, tx, tz)
			end
		else
			done[i] = true
		end
	end
	local best, last = math.huge, 0
	while true do
		local at, low = 0, best
		for i = 1, n do
			if not done[i] and cost[i] < low then
				at, low = i, cost[i]
			end
		end
		if at == 0 then
			break
		end
		done[at] = true
		if low + exit[at] < best then
			best, last = low + exit[at], at
		end
		for _, j in edges[at] do
			local c = low + Geo.distance(nodes[at].x, nodes[at].z, nodes[j].x, nodes[j].z)
			if not done[j] and c < cost[j] then
				cost[j], from[j] = c, at
			end
		end
	end
	if last == 0 then
		return {}
	end
	local out: { Point } = { { x = tx, z = tz } }
	while last ~= 0 do
		table.insert(out, 1, { x = nodes[last].x, z = nodes[last].z })
		last = from[last]
	end
	return out
end

-- Точки пути без начальной. Пусто — уже на месте или идти некуда.
-- hallOnly: в глубокой воде он не выходит из зала.
function Nav.path(fx: number, fz: number, tx: number, tz: number, hallOnly: boolean?): { Point }
	local room = if hallOnly then "hall" else nil
	local goal = Nav.nearest(tx, tz, room)
	if goal == nil then
		return {}
	end
	if Nav.clear(fx, fz, goal.x, goal.z) then
		return { goal }
	end
	local raw = route(fx, fz, goal.x, goal.z, room)
	local out: { Point } = {}
	local x, z, i = fx, fz, 1
	if #raw == 0 then
		-- таран и прыжок заносят его в щель, откуда не видно ни одной точки пути: сперва выбирается на свободное место
		local open = freeCell(fx, fz, room or Layout.roomAt(fx, fz))
		if open == nil then
			return {}
		end
		raw = route(open.x, open.z, goal.x, goal.z, room)
		x, z = open.x, open.z
		table.insert(out, open)
	end
	while i <= #raw do
		local far = i
		for j = #raw, i + 1, -1 do
			if Nav.clear(x, z, raw[j].x, raw[j].z) then
				far = j
				break
			end
		end
		table.insert(out, raw[far])
		x, z, i = raw[far].x, raw[far].z, far + 1
	end
	return out
end

local BAR = Config.host.radius + 3 -- ближе к проёму мимо него уже не протиснуться
local FEET = 8

-- Стоя здесь, он загородит проём или подножие лестницы.
function Nav.bars(x: number, z: number): boolean
	for _, d in Layout.doors do
		local across, along = math.abs(x - d.x), math.abs(z - d.z)
		if d.axis == "x" then
			across, along = along, across
		end
		if across < BAR and along < Layout.doorWidth / 2 + R then
			return true
		end
	end
	for _, s in Layout.gallery.stairs do
		local edge = if s.x0 < 0 then s.x1 else s.x0 -- на ступени заходят со стороны зала
		if Geo.distance(x, z, edge, s.zBottom - 3) < FEET then
			return true
		end
	end
	return false
end

-- Где он может остановиться, никому не мешая: по комнатам. Коридоры узкие, в них он не стоит.
local stands: { [string]: { Point } } = { hall = {}, galley = {}, study = {}, bedroom = {} }
for x = X0, X1, 3 do
	for z = Z0, Z1, 3 do
		local list = stands[Layout.roomAt(x, z) or ""]
		if list and Nav.free(x, z) and not Nav.bars(x, z) then
			table.insert(list, { x = x, z = z })
		end
	end
end
Nav.stands = stands

-- Сколько он пролетит по прямой до первой преграды, не больше max. (dx, dz) — единичный вектор.
function Nav.reach(x: number, z: number, dx: number, dz: number, max: number): number
	if Nav.clear(x, z, x + dx * max, z + dz * max) then
		return max
	end
	local lo, hi = 0, max
	for _ = 1, 9 do
		local mid = (lo + hi) / 2
		if Nav.clear(x, z, x + dx * mid, z + dz * mid) then
			lo = mid
		else
			hi = mid
		end
	end
	return lo
end

return Nav
