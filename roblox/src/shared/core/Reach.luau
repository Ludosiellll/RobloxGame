--!strict
-- Откуда до чего можно дотянуться. Одни и те же условия у кнопки на экране и у проверки на сервере.
-- slack — запас на задержку связи: на экране 0, на сервере немного больше.
local Config = require("./Config")
local Geo = require("./Geo")
local Hold = require("./Hold")
local Layout = require("./Layout")

local Reach = {}

local S = Layout.spots

function Reach.near(x: number, y: number, z: number, px: number, py: number, pz: number, range: number, height: number): boolean
	return math.abs(y - py) <= height and Geo.distance(x, z, px, pz) <= range
end

function Reach.item(x: number, y: number, z: number, ix: number, iy: number, iz: number, slack: number): boolean
	return Reach.near(x, y, z, ix, iy, iz, Config.quiet.pickupRange + slack, 6)
end

-- Просимое лежит и на столе, и на бочках: рукой достают выше, чем до добычи.
function Reach.favour(x: number, y: number, z: number, fx: number, fy: number, fz: number, slack: number): boolean
	return Reach.near(x, y, z, fx, fy, fz, Config.quiet.pickupRange + slack, 9)
end

function Reach.pepper(x: number, y: number, z: number, slack: number): boolean
	return Reach.near(x, y, z, S.pepper.x, S.pepper.y, S.pepper.z, Config.tea.giveRange + slack, 9)
end

function Reach.kettle(x: number, y: number, z: number, slack: number): boolean
	return Reach.near(x, y, z, S.kettle.x, S.kettle.y, S.kettle.z, Config.tea.giveRange + slack, 9)
end

function Reach.host(x: number, z: number, hx: number, hz: number, range: number, slack: number): boolean
	return Geo.distance(x, z, hx, hz) <= range + slack
end

function Reach.mouth(x: number, y: number, z: number, slack: number): boolean
	return Reach.near(x, y, z, S.chairMouth.x, 4, S.chairMouth.z, Config.tea.diveRange + slack, 8)
end

function Reach.gong(x: number, y: number, z: number, slack: number): boolean
	return Reach.near(x, y, z, S.gong.x, 0, S.gong.z, Config.gong.range + slack, 8)
end

function Reach.wheel(x: number, y: number, z: number, slack: number): boolean
	return Reach.near(x, y, z, S.wheel.x, S.wheel.y, S.wheel.z, Config.loud.wheelRange + slack, 5)
end

function Reach.tub(x: number, z: number, s: number, range: number, slack: number): boolean
	local t = Geo.railAt(Layout.rail, s)
	return Geo.distance(x, z, t.x, t.z) <= range + slack
end

function Reach.inHold(x: number, z: number, p: Hold.Place, slack: number): boolean
	return Geo.distance(x, z, p.x, p.z) <= Config.hold.useRange + slack
end

return Reach
