--!strict
local Geo = require("../src/shared/core/Geo")
local Layout = require("../src/shared/core/Layout")
local Config = require("../src/shared/core/Config")
local Reach = require("../src/shared/core/Reach")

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

local RADIUS = { small = 0.8, medium = 1.3, large = 2.4 }

-- По чему ходит человек: клетки в стад, куда он дойдёт от двери, и галерея, куда ведут лестницы.
local function walkable(): (x: number, z: number, y: number, r: number) -> boolean
	local list = {}
	for _, from in { Layout.walls, Layout.furniture } do
		for _, b in from do
			if b.y0 < 5 then
				table.insert(list, b)
			end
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
	return function(x: number, z: number, y: number, r: number): boolean
		if y >= Layout.gallery.top then
			for _, s in Layout.gallery.strips do
				if x >= s.x0 + 1 and x <= s.x1 - 1 and z >= s.z0 + 1 and z <= s.z1 - 1 then
					return true
				end
			end
			return false
		end
		for dx = -r, r do
			for dz = -r, r do
				if dx * dx + dz * dz <= r * r and seen[key(math.round(x) + dx, math.round(z) + dz)] then
					return true
				end
			end
		end
		return false
	end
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
		local n = { small = 0, medium = 0, large = 0 }
		for _, it in Layout.items do
			n[it.size] += 1
			t.eq(Layout.roomAt(it.x, it.z), it.room, it.id)
			for _, b in Layout.walls do
				t.truthy(Geo.boxDistance(it.x, it.z, b) >= RADIUS[it.size], `{it.id} in wall {b.id}`)
			end
			for _, b in Layout.furniture do
				local d = Geo.boxDistance(it.x, it.z, b)
				t.truthy(d >= RADIUS[it.size] or it.y == b.y1 or b.y0 > it.y + 4, `{it.id} inside {b.id}`)
			end
		end
		t.eq(n, { small = 5, medium = 4, large = 3 })
	end)
	t.test("extra things: free places in rooms and corridors, two of them on the gallery", function()
		t.eq(#Layout.extras, 10)
		t.eq(#Layout.loot, #Layout.items + #Layout.extras)
		local ids, high = {}, 0
		for _, it in Layout.loot do
			t.truthy(not ids[it.id], `{it.id} twice`)
			ids[it.id] = true
		end
		for _, it in Layout.extras do
			t.eq(Layout.roomAt(it.x, it.z), it.room, it.id)
			t.truthy(it.size ~= "large", it.id)
			high += if it.y == Layout.gallery.top then 1 else 0
			t.truthy(it.y == 0 or it.y == Layout.gallery.top, `{it.id} hangs in the air`)
			for _, b in Layout.walls do
				t.truthy(Geo.boxDistance(it.x, it.z, b) >= RADIUS[it.size], `{it.id} in wall {b.id}`)
			end
			for _, b in Layout.furniture do
				t.truthy(Geo.boxDistance(it.x, it.z, b) >= RADIUS[it.size] or b.y0 > it.y + 4 or b.y1 < it.y, `{it.id} inside {b.id}`)
			end
			for _, s in Layout.gallery.stairs do
				t.truthy(it.y > 0 or it.x < s.x0 - 1 or it.x > s.x1 + 1 or it.z < s.zTop, `{it.id} under {s.id}`)
			end
		end
		t.eq(high, 2)
	end)
	t.test("every thing keeps three studs from all the others, also from what the host asks for", function()
		local all: { any } = {}
		for _, list in { Layout.loot, Layout.favours } :: { any } do
			for _, it in list do
				table.insert(all, it)
			end
		end
		for _, id in { "kettle", "pepper", "wheel", "gong" } do
			local s = (Layout.spots :: any)[id]
			table.insert(all, { id = id, x = s.x, y = s.y or 0, z = s.z })
		end
		for i, a in all do
			for j = i + 1, #all do
				local b = all[j]
				local d = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
				t.truthy(d >= 3, `{a.id} is {d} from {b.id}`)
			end
		end
	end)
	t.test("the bigger the crew, the more things, and every stage gives it something", function()
		local total = { 0, 0, 0, 0 }
		for n = 1, Config.maxPlayers do
			local open: { number } = {}
			for _, it in Layout.items do
				open[it.open + 1] = (open[it.open + 1] or 0) + 1
			end
			for _, it in Layout.extras do
				if it.from <= n then
					open[it.open + 1] = (open[it.open + 1] or 0) + 1
				end
			end
			for stage = 1, 5 do
				t.truthy((open[stage] or 0) >= math.min(3, n), `{n} players, stage {stage - 1}: {open[stage]}`)
			end
			for _, count in open do
				total[n] += count
			end
		end
		t.eq(total[1], #Layout.items + 1, "alone only the compass is added")
		t.eq(total[4], #Layout.loot)
		for n = 2, 4 do
			t.truthy(total[n] >= total[n - 1] + 3, `{n}: {total[n]}`)
		end
	end)
	t.test("the host asks for things from another room, all four within reach", function()
		local reach = walkable()
		local asked = {}
		t.eq(#Layout.favours, 4)
		for _, f in Layout.favours do
			asked[f.chore] = true
			local chore = byId(Layout.chores, f.chore)
			t.eq(Layout.roomAt(f.x, f.z), f.room, f.id)
			t.truthy(f.room ~= chore.room, `{f.id} lies next to him`)
			local on = false
			for _, b in Layout.furniture do
				on = on or (Geo.boxDistance(f.x, f.z, b) == 0 and b.y1 == f.y)
			end
			t.truthy(on, `{f.id} does not lie on anything`)
			t.truthy(reach(f.x, f.z, 0, Config.quiet.pickupRange - 1), `{f.id} is out of reach`)
			t.truthy(Reach.favour(f.x, 0, f.z, f.x, f.y, f.z, 0), `{f.id} is too high`)
			-- туда и обратно шагом с вещью успевают с запасом
			local away = 1.5 * Geo.distance(chore.x, chore.z, f.x, f.z)
			t.truthy(away / Config.carry.empty + away / Config.carry.small < Config.favour.time, `{f.id}: {away} studs`)
		end
		t.eq(asked, { soup = true, clock = true, telescope = true, bed = true })
	end)
	t.test("cupboards open in the order of the rules", function()
		local open = {}
		for _, it in Layout.items do
			open[it.open + 1] = (open[it.open + 1] or 0) + 1
		end
		t.eq(open, { 4, 2, 2, 2, 2 })
	end)
	t.test("a player walks from the door to every item, the wheel and all landing spots", function()
		local reach = walkable()
		for _, it in Layout.loot do
			t.truthy(reach(it.x, it.z, it.y, 5), it.id)
			t.truthy(Reach.item(it.x, if it.y >= Layout.gallery.top then it.y else 0, it.z, it.x, it.y, it.z, 0), `{it.id} is too high`)
		end
		for _, s in Layout.gallery.stairs do
			t.truthy(reach((s.x0 + s.x1) / 2, 23, 0, 3), s.id)
		end
		for room, spots in Layout.landing do
			for i, p in spots do
				t.truthy(reach(p[1], p[2], 0, 0), `{room} landing {i}`)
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
