--!strict
local Geo = require("../src/shared/core/Geo")
local Layout = require("../src/shared/core/Layout")
local Nav = require("../src/shared/core/Nav")

local function clearance(x: number, z: number): (number, string)
	local best, id = math.huge, ""
	for _, b in Nav.solids do
		local d = Geo.boxDistance(x, z, b)
		if d < best then
			best, id = d, b.id
		end
	end
	return best, id
end

local function checkPath(t: any, fx: number, fz: number, path: { { x: number, z: number } }, name: string)
	local x, z = fx, fz
	for _, p in path do
		local n = math.max(1, math.ceil(Geo.distance(x, z, p.x, p.z) / 0.5))
		for i = 0, n do
			local cx, cz = x + (p.x - x) * i / n, z + (p.z - z) * i / n
			local d, id = clearance(cx, cz)
			t.truthy(d >= Nav.clearance - 0.02, `{name}: {id} is {d} at {cx} {cz}`)
		end
		x, z = p.x, p.z
	end
end

return function(t: any)
	t.test("every place the walrus can stand in sees a path point", function()
		local cells = 0
		for x = -56, 56 do
			for z = -48, 24 do
				if Nav.free(x, z) then
					cells += 1
					local seen = false
					for _, n in Layout.nav do
						if Nav.clear(x, z, n.x, n.z) then
							seen = true
							break
						end
					end
					t.truthy(seen, `{x} {z} sees no path point`)
				end
			end
		end
		t.truthy(cells > 800, tostring(cells))
	end)
	t.test("paths between chores never cut a corner", function()
		for _, a in Layout.chores do
			for _, b in Layout.chores do
				local path = Nav.path(a.x, a.z, b.x, b.z)
				checkPath(t, a.x, a.z, path, `{a.id}->{b.id}`)
				local last = path[#path]
				t.truthy(Geo.distance(last.x, last.z, b.x, b.z) < 0.01, `{a.id}->{b.id}`)
			end
		end
	end)
	t.test("a goal in a corner ends at the nearest free place of the same room", function()
		for _, it in Layout.items do
			local path = Nav.path(0, 5, it.x, it.z)
			checkPath(t, 0, 5, path, it.id)
			local last = path[#path]
			t.truthy(Geo.distance(last.x, last.z, it.x, it.z) < 11, `{it.id} ends {Geo.distance(last.x, last.z, it.x, it.z)} away`)
			t.eq(Layout.roomAt(last.x, last.z), it.room, it.id)
		end
	end)
	t.test("random walks from any free place stay clear", function()
		local seed = 7
		local function rnd(n: number): number
			seed = seed * 48271 % 2147483647
			return seed % n
		end
		local x, z = 0, 5
		for i = 1, 400 do
			local tx, tz = rnd(112) - 56 + 0.4, rnd(72) - 48 + 0.4
			local path = Nav.path(x, z, tx, tz)
			checkPath(t, x, z, path, `walk {i}`)
			if #path > 0 then
				x, z = path[#path].x, path[#path].z
			end
		end
	end)
	t.test("in deep water he never leaves the hall", function()
		for _, it in Layout.items do
			local path = Nav.path(0, 5, it.x, it.z, true)
			for _, p in path do
				t.eq(Layout.roomAt(p.x, p.z), "hall", it.id)
			end
		end
	end)
	t.test("places to stop: in every room, clear of doorways and stairs, all joined by paths", function()
		for room, list in Nav.stands :: any do
			t.truthy(#list >= (if room == "hall" then 40 else 6), `{room}: {#list}`)
			for _, s in list do
				t.eq(Layout.roomAt(s.x, s.z), room)
				t.eq(Nav.bars(s.x, s.z), false)
				t.truthy(clearance(s.x, s.z) >= Nav.clearance - 0.02, `{s.x} {s.z}`)
				t.truthy(#Nav.path(s.x, s.z, 0, 5) > 0 or (s.x == 0 and s.z == 5), `{s.x} {s.z} is cut off`)
			end
		end
		for _, d in Layout.doors do
			t.eq(Nav.bars(d.x, d.z), true, d.id)
		end
		for _, s in Layout.gallery.stairs do
			t.eq(Nav.bars(if s.x0 < 0 then s.x1 + 2 else s.x0 - 2, 20), true, s.id)
		end
	end)
	t.test("wherever a dash ends, there is a way back", function()
		for i = 0, 4000 do
			local s = Nav.stands.hall[1 + i % #Nav.stands.hall]
			local dx, dz = math.cos(i * 2.4), math.sin(i * 2.4)
			local go = Nav.reach(s.x, s.z, dx, dz, 45)
			local x, z = s.x + dx * go, s.z + dz * go
			local path = Nav.path(x, z, 0, 5, Layout.roomAt(x, z) == "hall")
			local last = path[#path]
			t.truthy(last and Geo.distance(last.x, last.z, 0, 5) < 0.1, `из {x} {z} не выйти`)
		end
	end)
	t.test("reach is the free length of a straight dash", function()
		t.near(Nav.reach(12, -17, 0, -1, 45), 5 - Nav.clearance, 0.3)
		local len = Nav.reach(-14, -4, 0, 1, 45)
		t.truthy(len > 10 and len < 24, tostring(len))
		t.eq(Nav.reach(0, 5, 0, 1, 0), 0)
	end)
	t.test("garbage goals do not throw", function()
		t.truthy(#Nav.path(0, 5, 1e9, -1e9) >= 0)
	end)
end
