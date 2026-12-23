--!strict
local Geo = require("../src/shared/core/Geo")
local Layout = require("../src/shared/core/Layout")
local Config = require("../src/shared/core/Config")

local HOST_H = Config.host.height
local HOST_R = Config.host.radius

-- Всё, во что морж может врезаться, стоя на полу.
local function solids(): { any }
	local out = {}
	for _, b in Layout.walls do
		if b.y0 < HOST_H then
			table.insert(out, b)
		end
	end
	for _, b in Layout.furniture do
		if b.y0 < HOST_H then
			table.insert(out, b)
		end
	end
	for _, s in Layout.gallery.stairs do
		-- под верхом лестницы морж проходит: низ ступеней выше 13 только у z < 3,5
		table.insert(out, { id = s.id, x = (s.x0 + s.x1) / 2, z = (3.5 + s.zBottom) / 2, sx = s.x1 - s.x0, sz = s.zBottom - 3.5, y0 = 0, y1 = 14 })
	end
	table.insert(out, { id = "tub", x = Layout.rail[1][1], z = Layout.rail[1][2], sx = Config.tub.width, sz = Config.tub.length, y0 = 0, y1 = 4 })
	return out
end

local function byId(list: { any }, id: string): any
	for _, v in list do
		if v.id == id then
			return v
		end
	end
	error("no " .. id)
end

local function segmentClear(a: any, b: any, r: number, list: { any }): string?
	local n = math.max(1, math.ceil(math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) / 0.25))
	for i = 0, n do
		local x, z = a.x + (b.x - a.x) * i / n, a.z + (b.z - a.z) * i / n
		for _, s in list do
			if Geo.boxDistance(x, z, s) < r - 0.2 then
				return `{s.id} at {string.format("%.1f %.1f", x, z)} is {string.format("%.2f", Geo.boxDistance(x, z, s))}`
			end
		end
	end
	return nil
end

return function(t: any)
	t.test("the walrus fits along every path edge", function()
		local list = solids()
		local bad = {}
		for _, a in Layout.nav do
			for _, id in a.to do
				local b = byId(Layout.nav, id)
				t.truthy(table.find(b.to, a.id), `{a.id} -> {id} has no way back`)
				local hit = if a.id < id then segmentClear(a, b, HOST_R, list) else nil
				if hit then
					table.insert(bad, `{a.id}->{id}: {hit}`)
				end
			end
		end
		t.eq(bad, {})
	end)
	t.test("every path point is reachable and every chore stands on one", function()
		local seen, queue = { tea = true }, { "tea" }
		while #queue > 0 do
			for _, id in byId(Layout.nav, table.remove(queue) :: string).to do
				if not seen[id] then
					seen[id] = true
					table.insert(queue, id)
				end
			end
		end
		for _, n in Layout.nav do
			t.truthy(seen[n.id], n.id)
		end
		for _, c in Layout.chores do
			local best = math.huge
			for _, n in Layout.nav do
				best = math.min(best, math.sqrt((n.x - c.x) ^ 2 + (n.z - c.z) ^ 2))
			end
			t.truthy(best < 2, `{c.id} is {best} from the nearest path point`)
			t.eq(segmentClear(c, c, HOST_R, solids()), nil, c.id)
		end
	end)
	t.test("items lie in their rooms, on the floor or on a top", function()
		local radius = { small = 0.8, medium = 1.3, large = 2.4 }
		local n = { small = 0, medium = 0, large = 0 }
		for _, it in Layout.items do
			n[it.size] += 1
			t.eq(Layout.roomAt(it.x, it.z), it.room, it.id)
			for _, b in Layout.walls do
				t.truthy(Geo.boxDistance(it.x, it.z, b) >= radius[it.size], `{it.id} in wall {b.id}`)
			end
			for _, b in Layout.furniture do
				local d = Geo.boxDistance(it.x, it.z, b)
				t.truthy(d >= radius[it.size] or it.y == b.y1 or b.y0 > it.y + 4, `{it.id} inside {b.id}`)
			end
		end
		t.eq(n, { small = 5, medium = 4, large = 3 })
	end)
	t.test("cupboards open in the order of the rules", function()
		local open = {}
		for _, it in Layout.items do
			open[it.open + 1] = (open[it.open + 1] or 0) + 1
		end
		t.eq(open, { Config.quiet.openAtStart, 2, 2, 2, 2 })
	end)
	t.test("a player walks from the door to every item, the wheel and all landing spots", function()
		local list = {}
		for _, b in Layout.walls do
			if b.y0 < 5 then
				table.insert(list, b)
			end
		end
		for _, b in Layout.furniture do
			if b.y0 < 5 then
				table.insert(list, b)
			end
		end
		for _, s in Layout.gallery.stairs do
			-- сбоку на лестницу не войти, под высокой частью пройти можно
			table.insert(list, { id = s.id, x = (s.x0 + s.x1) / 2, z = 15.5, sx = s.x1 - s.x0, sz = 15, y0 = 0, y1 = 14 })
		end
		local seen = {}
		local function key(x: number, z: number): number
			return (x + 100) * 1000 + (z + 100)
		end
		local queue = { { 0, 30 } }
		seen[key(0, 30)] = true
		while #queue > 0 do
			local c = table.remove(queue) :: { number }
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local x, z = c[1] + d[1], c[2] + d[2]
				if x > -58 and x < 58 and z > -50 and z < 40 and not seen[key(x, z)] then
					local free = true
					for _, b in list do
						if Geo.boxDistance(x, z, b) < Config.player.radius then
							free = false
							break
						end
					end
					if free then
						seen[key(x, z)] = true
						table.insert(queue, { x, z })
					end
				end
			end
		end
		local function near(x: number, z: number, r: number): boolean
			for dx = -r, r do
				for dz = -r, r do
					if seen[key(math.round(x) + dx, math.round(z) + dz)] then
						return true
					end
				end
			end
			return false
		end
		for _, it in Layout.items do
			t.truthy(near(it.x, it.z, 5), it.id)
		end
		for _, s in Layout.gallery.stairs do
			t.truthy(near((s.x0 + s.x1) / 2, 23, 3), s.id)
		end
		for room, spots in Layout.landing do
			for i, p in spots do
				t.truthy(near(p[1], p[2], 0), `{room} landing {i}`)
				t.eq(Layout.roomAt(p[1], p[2]), room, `{room} landing {i}`)
			end
		end
	end)
	t.test("the tub passes the gate and stays inside the slip", function()
		t.truthy(Config.tub.width + 2 <= Layout.door.width)
		t.truthy(Geo.railLength(Layout.rail) > 120)
		for i = 2, #Layout.rail do
			t.truthy(Layout.rail[i][3] <= Layout.rail[i - 1][3], "the slip only goes down")
		end
	end)
	t.test("heights: the walrus passes doors and the gallery, players pass under the table", function()
		t.truthy(Layout.doorHeight >= HOST_H + 1)
		t.truthy(Layout.gallery.bottom >= HOST_H + 2)
		t.truthy(byId(Layout.furniture, "table").y0 >= 7)
		t.truthy(Layout.door.height >= Config.loud.water[#Config.loud.water][2] + 8)
	end)
	t.test("each room keeps an island above the highest water", function()
		local top = Config.loud.water[#Config.loud.water][2]
		for _, room in { "hall", "galley", "study", "bedroom" } do
			local found = false
			for _, b in Layout.furniture do
				if b.y1 > top and Layout.roomAt(b.x, b.z) == room then
					found = true
				end
			end
			t.truthy(found, room)
		end
	end)
	t.test("the hold: the bell and the chest stand on platforms", function()
		local function on(s: number): boolean
			for _, p in Layout.hold.platforms do
				if s > p[1] + 1 and s < p[2] - 1 then
					return true
				end
			end
			return false
		end
		t.truthy(on(Layout.hold.bell.s))
		t.truthy(on(Layout.hold.chest.s))
		t.eq(Layout.hold.bell.s, Config.hold.bellAt)
		for _, p in Layout.hold.pearls do
			t.truthy(on(p[2]))
		end
	end)
end
