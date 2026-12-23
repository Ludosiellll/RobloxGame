--!strict
-- Высота воды и пола. Сервер и клиент считают одинаково, по сети идёт только начало прилива.
local Config = require("./Config")
local Hold = require("./Hold")
local Layout = require("./Layout")

export type State = { start: number?, scale: number, drainFrom: number?, drainLevel: number? }

local Water = {}

local CURVE = Config.loud.water
local GATE_Z = Layout.door.z
local RAIL = Layout.rail
local G = Layout.gallery
local PIT = -8 -- дно разрывов в трюме
local STREAM = 2 -- глубина потока на слипе
local BLEND = 24 -- на стольких стадах за воротами вода из дома стекает до высоты потока
local STEP = 1.5 -- на такую высоту поднимается нога: предмет выше — уже не пол

local function curve(t: number): number
	for i = 2, #CURVE do
		local a, b = CURVE[i - 1], CURVE[i]
		if t <= b[1] then
			return a[2] + (b[2] - a[2]) * math.max(0, t - a[1]) / (b[1] - a[1])
		end
	end
	return CURVE[#CURVE][2]
end

-- Уровень воды в доме. До громкой части 0, то есть воды нет.
function Water.level(water: State, now: number): number
	local start = water.start
	if start == nil then
		return 0
	end
	local level = curve((now - start) / water.scale)
	local from = water.drainFrom
	if from ~= nil and now >= from then
		local to = Config.loud.drainTo
		local high = math.max(water.drainLevel or level, to)
		level = math.min(level, high + (to - high) * math.min(1, (now - from) / Config.loud.drainTime))
	end
	return level
end

-- Дно слипа по z.
function Water.slip(z: number): number
	for i = 2, #RAIL do
		local a, b = RAIL[i - 1], RAIL[i]
		if z <= b[2] then
			return a[3] + (b[3] - a[3]) * math.clamp((z - a[2]) / (b[2] - a[2]), 0, 1)
		end
	end
	return RAIL[#RAIL][3]
end

-- Поверхность воды в точке: в доме уровень, за воротами море, после открытия ворот — поток по слипу.
function Water.at(water: State, now: number, x: number, z: number): number
	if z <= GATE_Z or Hold.inside(x) then
		return Water.level(water, now)
	end
	if water.drainFrom == nil or now < water.drainFrom then
		return Layout.seaLevel
	end
	local stream = math.max(Layout.seaLevel, Water.slip(z) + STREAM)
	local level = math.max(Water.level(water, now), stream)
	return level + (stream - level) * math.min(1, (z - GATE_Z) / BLEND)
end

-- Пол под человеком, чьи ступни на высоте y: самая высокая опора не выше ступеньки над ними.
function Water.floorAt(x: number, z: number, y: number): number
	if Hold.inside(x) then
		return if Hold.platformAt(Hold.along(z)) then Layout.hold.origin.y else PIT
	end
	if z > GATE_Z then
		return Water.slip(z)
	end
	local best = 0
	local top = y + STEP
	for _, s in G.stairs do
		if x >= s.x0 and x <= s.x1 and z >= s.zTop then
			local h = G.top * (s.zBottom - z) / (s.zBottom - s.zTop)
			if h <= top then
				best = math.max(best, h)
			end
		end
	end
	if G.top <= top then
		for _, s in G.strips do
			if x >= s.x0 and x <= s.x1 and z >= s.z0 and z <= s.z1 then
				best = math.max(best, G.top)
			end
		end
	end
	for _, b in Layout.furniture do
		if b.y1 <= top and b.y1 > best and math.abs(x - b.x) <= b.sx / 2 and math.abs(z - b.z) <= b.sz / 2 then
			best = b.y1
		end
	end
	return best
end

return Water
