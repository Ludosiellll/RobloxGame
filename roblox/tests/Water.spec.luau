--!strict
local Config = require("../src/shared/core/Config")
local Layout = require("../src/shared/core/Layout")
local Water = require("../src/shared/core/Water")

return function(t: any)
	t.test("no water before the loud part", function()
		t.eq(Water.level({ scale = 1 }, 1000), 0)
		t.eq(Water.level({ start = 1000, scale = 1 }, 1000), 0)
		t.eq(Water.level({ start = 1000, scale = 1 }, 900), 0)
	end)
	t.test("the curve passes the points of the rules and stops", function()
		local w: Water.State = { start = 1000, scale = 1 }
		t.near(Water.level(w, 1012), 3.5)
		t.near(Water.level(w, 1026), 6)
		t.near(Water.level(w, 1050), 9.5)
		t.near(Water.level(w, 1079), 9.5)
		t.near(Water.level(w, 1006), 1.75)
	end)
	t.test("alone the water is a quarter slower", function()
		local w: Water.State = { start = 0, scale = Config.loud.soloWaterScale }
		t.near(Water.level(w, 15), 3.5)
		t.near(Water.level(w, 62.5), 9.5)
	end)
	t.test("an open gate drains the house to six in five seconds and it stays there", function()
		local w: Water.State = { start = 0, scale = 1, drainFrom = 50, drainLevel = 9.5 }
		t.near(Water.level(w, 50), 9.5)
		t.near(Water.level(w, 52.5), 7.75)
		t.near(Water.level(w, 55), 6)
		t.near(Water.level(w, 79), 6)
	end)
	t.test("a gate opened early keeps the water from passing six", function()
		local w: Water.State = { start = 0, scale = 1, drainFrom = 21, drainLevel = 5 }
		t.near(Water.level(w, 21), Water.level({ start = 0, scale = 1 }, 21))
		t.near(Water.level(w, 60), 6)
	end)
	t.test("floors: hall, stairs, gallery, furniture, slip", function()
		t.near(Water.floorAt(0, 10, 0), 0)
		t.near(Water.floorAt(0, -4, 8), 8)
		t.near(Water.floorAt(4, -4, 0), 0, 1e-6)
		t.near(Water.floorAt(0, -20, 17), 17)
		t.near(Water.floorAt(0, -20, 0), 0)
		t.near(Water.floorAt(-29, 12, 8.5), 8.5)
		t.near(Water.floorAt(-29, 12, 9.4), 8.5)
		t.near(Water.floorAt(0, 40, -1), -1.2)
		t.near(Water.floorAt(-5, 150, -10), -14)
		t.near(Water.floorAt(0, 32, 3), -0.6)
	end)
	t.test("the hold: platforms at zero, gaps below", function()
		t.near(Water.floorAt(400, 10, 0), 0)
		t.truthy(Water.floorAt(400, 22, 0) < -4)
	end)
	t.test("outside the sea until the gate opens, then a stream down the slip", function()
		local shut: Water.State = { start = 0, scale = 1 }
		t.near(Water.at(shut, 40, 0, 60), Layout.seaLevel)
		t.near(Water.at(shut, 40, 0, 0), Water.level(shut, 40))
		local open: Water.State = { start = 0, scale = 1, drainFrom = 40, drainLevel = Water.level(shut, 40) }
		t.near(Water.at(open, 60, 0, 24), 6)
		local last = 6
		for z = 24, 150, 2 do
			local y = Water.at(open, 60, 0, z)
			t.truthy(y <= last + 1e-6, `water climbs at z {z}`)
			t.truthy(y >= Layout.seaLevel, "never below the sea")
			last = y
		end
		t.near(last, Layout.seaLevel)
	end)
end
