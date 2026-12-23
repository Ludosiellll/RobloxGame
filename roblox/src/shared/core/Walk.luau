--!strict
-- Тело моржа: поворот с ограниченной скоростью и ход по проверенному пути. Больше ничто его не двигает.
local Config = require("./Config")
local Geo = require("./Geo")
local Nav = require("./Nav")
local Types = require("./Types")

type Host = Types.Host

local Walk = {}

local ACCEL = 30 -- стадов в секунду за секунду: трогается и встаёт за треть секунды
local TURN = Config.host.turnRate

function Walk.face(h: Host, yaw: number, rate: number, dt: number): boolean
	h.yaw = Geo.turn(h.yaw, yaw, math.min(rate, TURN) * dt)
	return math.abs(Geo.angleDiff(h.yaw, yaw)) < 0.05
end

function Walk.go(h: Host, x: number, z: number, hallOnly: boolean?)
	-- из кресла путь начинается с места, на которое он встанет
	local from: Types.Point = if h.seat > 0 then h.seatFrom else h
	h.path = Nav.path(from.x, from.z, x, z, hallOnly)
	h.at = 1
end

function Walk.stop(h: Host)
	if #h.path > 0 then
		h.path = {}
	end
	h.at = 1
	h.speed = 0
end

-- Шаг по пути. Сначала поворачивается, потом идёт: боком и задом не ходит.
-- true — пришёл ещё в прошлом шаге: в этом он больше не двигался и не поворачивался.
function Walk.follow(h: Host, top: number, dt: number): boolean
	local p = h.path[h.at]
	if p == nil then
		h.speed = 0
		return true
	end
	local dist = Geo.distance(h.x, h.z, p.x, p.z)
	if dist > 0.05 then
		local want = Geo.yawTo(p.x - h.x, p.z - h.z)
		Walk.face(h, want, TURN, dt)
		local ahead = math.max(0, math.cos(Geo.angleDiff(h.yaw, want)))
		local limit = top * ahead
		if h.at == #h.path then
			limit = math.min(limit, math.sqrt(2 * ACCEL * dist) + 0.5)
		end
		h.speed = if h.speed < limit then math.min(limit, h.speed + ACCEL * dt) else limit
	end
	local left = h.speed * dt
	if left >= dist then
		h.x, h.z = p.x, p.z
		h.at += 1
	else
		h.x += (p.x - h.x) / dist * left
		h.z += (p.z - h.z) / dist * left
	end
	return false
end

return Walk
