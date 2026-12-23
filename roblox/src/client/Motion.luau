--!strict
-- Числа движения своего персонажа: плавание, прыжок из воды, отталкивание от моржа, полёты. Без обращений к Roblox.

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")

local Motion = {}

local ENTER, LEAVE = 3.6, 2.8 -- глубина над ступнями; разные пороги, чтобы не дёргалось на границе
local FLOAT = 1.2 -- середина тела ниже поверхности на столько
local CLIMB = 4 -- из воды можно запрыгнуть на то, что выше неё до 4 стадов
local SPARE = 0.7
local BODY = 1 -- радиус персонажа
local DOOR_FREE = 6 -- у проёма морж не толкает, иначе прижмёт к косяку
local PUSH = 14

function Motion.swimming(was: boolean, depth: number): boolean
	return depth >= (if was then LEAVE else ENTER)
end

-- Вертикальная скорость, которая держит тело у поверхности.
function Motion.rise(level: number, rootY: number): number
	return math.clamp((Motion.surfaced(level) - rootY) * 6, -8, 10)
end

-- Высота середины тела на плаву.
function Motion.surfaced(level: number): number
	return level - FLOAT
end

-- Начальная скорость прыжка из воды: ступни должны подняться чуть выше края.
function Motion.kick(level: number, feet: number, gravity: number): number
	return math.sqrt(2 * gravity * math.max(1, level + CLIMB + SPARE - feet))
end

-- Помещается ли человек в точке: ни стены, ни мебели, ни края дома.
function Motion.free(x: number, z: number, feet: number): boolean
	for _, b in Layout.occluders do
		-- на низкую ступеньку толчок не мешает, а стена и шкаф держат
		if b.y0 < feet + Config.player.height and b.y1 > feet + 1 and Geo.boxDistance(x, z, b) < BODY then
			return false
		end
	end
	return true
end

-- Сдвиг за dt, который выводит человека из моржа. Если там стена — вдоль неё. Ноль, если толкать не надо.
function Motion.push(x: number, z: number, feet: number, hx: number, hz: number, hy: number, dt: number): (number, number)
	local reach = Config.host.radius + BODY
	local dx, dz = x - hx, z - hz
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist >= reach or feet > hy + Config.host.height - 1 or feet < hy - 6 then
		return 0, 0
	end
	for _, d in Layout.doors do
		if Geo.distance(x, z, d.x, d.z) < DOOR_FREE then
			return 0, 0
		end
	end
	if dist < 0.05 then
		dx, dz, dist = 1, 0, 1
	end
	local step = math.min(PUSH * dt, reach - dist + 0.05)
	local nx, nz = dx / dist, dz / dist
	for _, try in { { nx, nz }, { -nz, nx }, { nz, -nx } } do
		-- заглядываем дальше шага, чтобы не упереться в стену на следующем
		if Motion.free(x + try[1] * (step + 0.3), z + try[2] * (step + 0.3), feet) then
			return try[1] * step, try[2] * step
		end
	end
	return 0, 0
end

-- Вдвоём с тяжёлой вещью: с какой скоростью тянет к напарнику.
function Motion.tether(dist: number): number
	return math.clamp((dist - Config.carry.helperPull) * 4, 0, 4)
end

-- Полёт из пасти: дуга от точки к точке, k от 0 до 1.
function Motion.arc(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, height: number, k: number): (number, number, number)
	return x0 + (x1 - x0) * k, y0 + (y1 - y0) * k + 4 * height * k * (1 - k), z0 + (z1 - z0) * k
end

-- Раскачка на канате: прыгнул, повис, пронёсся низко, отпустил. Возвращает долю пути, высоту и наклон тела.
function Motion.swing(k: number): (number, number, number)
	local hang = math.min(1, k / 0.18, (1 - k) / 0.18)
	local along = (1 - math.cos(k * math.pi)) / 2
	return along, 2.4 * hang * (1 - 0.7 * math.sin(k * math.pi)), math.rad(32) * math.cos(k * math.pi) * hang
end

-- Канат тянет к моржу: успеть подтащить к сроку, но не рывком.
function Motion.reel(dist: number, left: number): number
	return math.clamp((dist - Config.host.radius - 2) / math.max(0.2, left), 0, 24)
end

return Motion
