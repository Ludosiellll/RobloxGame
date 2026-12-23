--!strict
-- Где человек может пройти, проплыть и залезть. Карта в два стада на клетку, три слоя:
-- пол (или поверхность воды), лестницы и галерея. Пути — поля расстояний до цели, общие для всех ботов.
local Config = require("../../src/shared/core/Config")
local Geo = require("../../src/shared/core/Geo")
local Layout = require("../../src/shared/core/Layout")

export type Field = buffer

local Ground = {}

local CELL = 2
local X0, X1, Z0, Z1 = -56, 56, -48, 50
local W, H = (X1 - X0) / CELL + 1, (Z1 - Z0) / CELL + 1
local N = W * H
local FLOOR, STAIRS, GALLERY = 0, 1, 2
local FAR = 65535
local BODY = Config.player.radius
local STEP = 1 -- выше этого предмет обходят
local JUMP = 6 -- на лестницу сбоку запрыгивают до такой высоты
local TOP = Layout.gallery.top
local SWIM = Config.player.swimDepth

Ground.FLOOR, Ground.STAIRS, Ground.GALLERY = FLOOR, STAIRS, GALLERY

local function cellOf(x: number, z: number): number?
	local cx, cz = math.round((x - X0) / CELL), math.round((z - Z0) / CELL)
	if cx < 0 or cx >= W or cz < 0 or cz >= H then
		return nil
	end
	return cz * W + cx
end

local function centre(cell: number): (number, number)
	return X0 + cell % W * CELL, Z0 + cell // W * CELL
end

-- Высота ступени в точке. nil — лестницы тут нет.
function Ground.stair(x: number, z: number): number?
	for _, s in Layout.gallery.stairs do
		if x >= s.x0 and x <= s.x1 and z >= s.zTop and z <= s.zBottom then
			return TOP * (s.zBottom - z) / (s.zBottom - s.zTop)
		end
	end
	return nil
end

function Ground.onGallery(x: number, z: number): boolean
	for _, s in Layout.gallery.strips do
		if x >= s.x0 + 0.5 and x <= s.x1 - 0.5 and z >= s.z0 + 0.5 and z <= s.z1 then
			return true
		end
	end
	return false
end

type Map = { feet: number, free: { [number]: boolean }, fields: { [number]: Field } }

local function openFloor(x: number, z: number, feet: number): boolean
	if Layout.roomAt(x, z) == nil and not (math.abs(x) <= Layout.slipWidth / 2 - 1 and z >= Layout.door.z) then
		return false
	end
	for _, b in Layout.occluders do
		if b.y0 < feet + Config.player.height and b.y1 > feet + STEP and Geo.boxDistance(x, z, b) < BODY then
			return false
		end
	end
	local stair = Ground.stair(x, z)
	return stair == nil or stair <= feet + STEP
end

local function build(feet: number): Map
	local free: { [number]: boolean } = {}
	for cell = 0, N - 1 do
		local x, z = centre(cell)
		free[cell] = openFloor(x, z, feet)
		free[N + cell] = Ground.stair(x, z) ~= nil and math.abs(x) < 32
		free[N * 2 + cell] = Ground.onGallery(x, z)
	end
	return { feet = feet, free = free, fields = {} }
end

-- Карта зависит от того, насколько вода подняла человека.
local maps: { [number]: Map } = {}
local function mapFor(level: number): Map
	local feet = math.round(math.max(0, level - SWIM))
	local map = maps[feet]
	if map == nil then
		map = build(feet)
		maps[feet] = map
	end
	return map
end

local AROUND = { { 1, 0, 10 }, { -1, 0, 10 }, { 0, 1, 10 }, { 0, -1, 10 }, { 1, 1, 14 }, { 1, -1, 14 }, { -1, 1, 14 }, { -1, -1, 14 } }

local function stairHeight(cell: number): number
	local x, z = centre(cell)
	return Ground.stair(x, z) or 0
end

-- Можно ли шагнуть из слоя from в слой to. С галереи и лестницы вниз прыгают, вверх — только с невысокого места.
local function shift(map: Map, from: number, to: number, a: number, b: number): number?
	if from == to then
		return 0
	elseif from == FLOOR and to == STAIRS then
		return if stairHeight(b) - map.feet <= JUMP then 6 else nil
	elseif to == FLOOR then
		-- сквозь настил галереи не проваливаются: только через перила
		local x, z = centre(b)
		return if from == GALLERY and Ground.onGallery(x, z) then nil else 6
	elseif from == STAIRS and to == GALLERY then
		return if stairHeight(a) > TOP - 3 then 0 else nil
	elseif from == GALLERY and to == STAIRS then
		return if stairHeight(b) > TOP - 3 then 0 else nil
	end
	return nil
end

-- Расстояние от каждой клетки до цели, десятые доли клетки.
local function flood(map: Map, goal: number): Field
	local out = buffer.create(N * 3 * 2)
	buffer.fill(out, 0, 255)
	local buckets: { [number]: { number } } = { [0] = { goal } }
	buffer.writeu16(out, goal * 2, 0)
	local cost, last = 0, 0
	while cost <= last do
		local list = buckets[cost]
		if list then
			for _, at in list do
				if buffer.readu16(out, at * 2) ~= cost then
					continue
				end
				local layer, cell = at // N, at % N
				local cx, cz = cell % W, cell // W
				for _, d in AROUND do
					local nx, nz = cx + d[1], cz + d[2]
					if nx < 0 or nx >= W or nz < 0 or nz >= H then
						continue
					end
					local prev = nz * W + nx
					for from = 0, 2 do
						local id = from * N + prev
						if not map.free[id] then
							continue
						end
						-- наискосок мимо угла не проходят
						if d[3] == 14 and from == layer and not (map.free[from * N + cz * W + nx] and map.free[from * N + nz * W + cx]) then
							continue
						end
						local extra = shift(map, from, layer, prev, cell)
						if extra ~= nil then
							local c = cost + d[3] + extra
							if c < buffer.readu16(out, id * 2) then
								buffer.writeu16(out, id * 2, c)
								local b = buckets[c]
								if b then
									table.insert(b, id)
								else
									buckets[c] = { id }
								end
								last = math.max(last, c)
							end
						end
					end
				end
			end
			buckets[cost] = nil
		end
		cost += 1
	end
	return out
end

-- Ближайшая свободная клетка слоя: цели стоят и у стен, и на мебели.
local function snap(map: Map, x: number, z: number, layer: number): number
	local direct = cellOf(x, z)
	if direct ~= nil and map.free[layer * N + direct] then
		return layer * N + direct
	end
	local best, bestD = 0, math.huge
	local room = Layout.roomAt(x, z)
	for cell = 0, N - 1 do
		if map.free[layer * N + cell] then
			local cx, cz = centre(cell)
			local d = Geo.distance(x, z, cx, cz) + (if Layout.roomAt(cx, cz) == room then 0 else 20)
			if d < bestD then
				best, bestD = cell, d
			end
		end
	end
	return layer * N + best
end

local snaps: { [Map]: { [number]: number } } = {}
local function snapped(map: Map, x: number, z: number, layer: number): number
	local list = snaps[map]
	if list == nil then
		list = {}
		snaps[map] = list
	end
	-- ищем от округлённого места: иначе ответ зависел бы от того, кто спросил первым
	local rx, rz = math.round(x), math.round(z)
	local key = (rx * 1000 + rz) * 4 + layer
	local got = list[key]
	if got == nil then
		got = snap(map, rx, rz, layer)
		list[key] = got
	end
	return got
end

local function fieldTo(map: Map, x: number, z: number, layer: number): Field
	local goal = snapped(map, x, z, layer)
	local f = map.fields[goal]
	if f == nil then
		f = flood(map, goal)
		map.fields[goal] = f
	end
	return f
end

-- Длина пути в стадах. math.huge — не дойти.
function Ground.length(level: number, x: number, z: number, layer: number, tx: number, tz: number, tlayer: number): number
	local map = mapFor(level)
	local d = buffer.readu16(fieldTo(map, tx, tz, tlayer), snapped(map, x, z, layer) * 2)
	return if d == FAR then math.huge else d * CELL / 10
end

function Ground.free(level: number, x: number, z: number, layer: number): boolean
	if layer == GALLERY then
		return Ground.onGallery(x, z)
	end
	local cell = cellOf(x, z)
	return cell ~= nil and mapFor(level).free[layer * N + cell] == true
end

local function straight(map: Map, layer: number, ax: number, az: number, bx: number, bz: number): boolean
	local d = Geo.distance(ax, az, bx, bz)
	for i = 1, math.ceil(d) do
		local k = i / math.ceil(d)
		local cell = cellOf(ax + (bx - ax) * k, az + (bz - az) * k)
		if cell == nil or not map.free[layer * N + cell] then
			return false
		end
	end
	return true
end

-- Куда идти сейчас, чтобы попасть к цели: дальняя точка пути, до которой можно дойти по прямой, и её слой.
function Ground.aim(level: number, x: number, z: number, layer: number, tx: number, tz: number, tlayer: number): (number, number, number)
	local map = mapFor(level)
	local field = fieldTo(map, tx, tz, tlayer)
	local at = snapped(map, x, z, layer)
	local ax, az = centre(at % N)
	local outLayer = layer
	for hop = 1, 9 do
		local cost = buffer.readu16(field, at * 2)
		if cost == 0 or cost == FAR then
			break
		end
		local l, cell = at // N, at % N
		local cx, cz = cell % W, cell // W
		local best, bestCost = -1, cost
		for _, d in AROUND do
			local nx, nz = cx + d[1], cz + d[2]
			if nx < 0 or nx >= W or nz < 0 or nz >= H then
				continue
			end
			local nextCell = nz * W + nx
			for to = 0, 2 do
				local id = to * N + nextCell
				local c = buffer.readu16(field, id * 2)
				if c < bestCost and map.free[id] and shift(map, l, to, cell, nextCell) ~= nil then
					if d[3] == 14 and to == l and not (map.free[l * N + cz * W + nx] and map.free[l * N + nz * W + cx]) then
						continue
					end
					best, bestCost = id, c
				end
			end
		end
		if best < 0 then
			break
		end
		local bx, bz = centre(best % N)
		local bl = best // N
		if bl ~= layer then
			if hop == 1 then
				return bx, bz, bl
			end
			break
		end
		if hop > 1 and not straight(map, layer, x, z, bx, bz) then
			break
		end
		ax, az, outLayer = bx, bz, bl
		at = best
	end
	return ax, az, outLayer
end

return Ground
