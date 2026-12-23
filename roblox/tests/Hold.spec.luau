--!strict
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")

return function(t: any)
	t.test("places of the hold are in world coordinates and on platforms", function()
		for slot = 1, 4 do
			local p = Hold.start(slot)
			t.truthy(Hold.inside(p.x), "start")
			t.eq(Hold.platformAt(Hold.along(p.z)), 1)
			local s = Hold.swallowed(slot)
			t.eq(Hold.platformAt(Hold.along(s.z)), 3)
		end
		t.eq(Hold.platformAt(Hold.along(Hold.chest.z)), 4)
		t.eq(Hold.platformAt(Hold.along(Hold.bell.z)), 3)
		t.eq(Hold.platformAt(22), nil)
		t.truthy(not Hold.inside(0))
	end)
	t.test("the anchor swings within its span and the barrels stay in the path", function()
		for i, a in Layout.hold.anchors do
			local lo, hi = math.huge, -math.huge
			for k = 0, 100 do
				local x = Hold.anchor(i, 1e9 + k * 0.05).x - Layout.hold.origin.x
				lo, hi = math.min(lo, x), math.max(hi, x)
			end
			t.near(hi, a[3], 0.1)
			t.near(lo, -a[3], 0.1)
		end
		for i in Layout.hold.barrels do
			for k = 0, 50 do
				t.truthy(math.abs(Hold.barrel(i, k * 0.3).x - Layout.hold.origin.x) <= Layout.hold.width / 2)
			end
		end
	end)
	t.test("the rope carries across the last gap both ways", function()
		local x0, z0 = Layout.hold.origin.x, Layout.hold.origin.z
		local over = Hold.swing(x0, 0, z0 + 71)
		t.truthy(over ~= nil and Hold.platformAt(Hold.along((over :: any).z)) == 4)
		local back = Hold.swing(x0, 0, z0 + 83)
		t.truthy(back ~= nil and Hold.platformAt(Hold.along((back :: any).z)) == 3)
		t.eq(Hold.swing(x0, 0, z0 + 60), nil)
		t.eq(Hold.swing(0, 0, 72), nil)
	end)
end
