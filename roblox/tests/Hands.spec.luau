--!strict
-- Числа клиента, которые можно проверить без Roblox: движение, камера, места кнопок, линии рисунков.
local fs = require("@lune/fs") :: any
local luau = require("@lune/luau") :: any
local Config = require("../src/shared/core/Config")
local Layout = require("../src/shared/core/Layout")

local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Hands%.spec%.?l?u?a?u?$", ""))
if root == "" then
	root = "./"
end

-- Клиентские модули берут общие по пути @game/…, а Lune таких путей не знает.
local loaded: { [string]: any } = {}
local function load(path: string): any
	if loaded[path] == nil then
		local scope: any = setmetatable({
			require = function(name: string): any
				local shared = name:match("^@game/ReplicatedStorage/(.+)$")
				return load(if shared then `src/{(shared :: string):gsub("^Shared", "shared")}` else `{path:match("^(.*)/")}/{name:gsub("^%./", "")}`)
			end,
		}, { __index = getfenv(1) } :: any)
		loaded[path] = luau.load(fs.readFile(`{root}{path}.luau`), { debugName = path, environment = scope })()
	end
	return loaded[path]
end

return function(t: any)
	local Motion = load("src/client/Motion")
	local Lens = load("src/client/Lens")
	local Place = load("src/client/hud/Place")
	local Shape = load("src/client/hud/Shape")
	local HOST = Config.host.radius + 1

	t.test("swimming starts deeper than it ends", function()
		t.eq(Motion.swimming(false, 3.2), false)
		t.eq(Motion.swimming(false, 3.7), true)
		t.eq(Motion.swimming(true, 3.2), true)
		t.eq(Motion.swimming(true, 2.7), false)
	end)

	t.test("the body settles at the surface from both sides", function()
		for _, from in { 1, 9 } do
			local y = from
			for _ = 1, 240 do
				y += Motion.rise(6, y) / 60
			end
			t.near(y, Motion.surfaced(6), 0.05)
		end
	end)

	t.test("the kick out of the water clears an edge 4 studs above it", function()
		local feet = 6 - 4.2
		local v = Motion.kick(6, feet, 196.2)
		local top = feet + v * v / (2 * 196.2)
		t.truthy(top > 10.2 and top < 11.5, `{top}`)
	end)

	t.test("the walrus pushes out of himself and never into a wall", function()
		local stuck = 0
		for x = -50, 50, 4 do
			for z = -44, 20, 4 do
				for a = 0, 7 do
					local px, pz = x + math.cos(a) * 2, z + math.sin(a) * 2
					if not Motion.free(px, pz, 0) then
						continue
					end
					for _ = 1, 90 do
						local dx, dz = Motion.push(px, pz, 0, x, z, 0, 1 / 60)
						px, pz = px + dx, pz + dz
					end
					t.truthy(Motion.free(px, pz, 0), `pushed into a wall at {px} {pz}`)
					if (px - x) ^ 2 + (pz - z) ^ 2 < (HOST - 0.5) ^ 2 then
						stuck += 1
					end
				end
			end
		end
		-- в углу и у проёма толкать некуда, там морж просто проходит сквозь человека
		t.truthy(stuck < 1200, `{stuck} stay inside`)
	end)

	t.test("the walrus does not push those above him or at a door", function()
		t.eq({ Motion.push(0, 0, 17, 1, 0, 0, 1 / 60) }, { 0, 0 })
		local d = Layout.doors[1]
		t.eq({ Motion.push(d.x, d.z, 0, d.x + 1, d.z, 0, 1 / 60) }, { 0, 0 })
	end)

	t.test("flights begin and end where they should", function()
		local x, y, z = Motion.arc(1, 2, 3, 10, 4, 30, 7, 0)
		t.eq({ x, y, z }, { 1, 2, 3 })
		x, y, z = Motion.arc(1, 2, 3, 10, 4, 30, 7, 1)
		t.eq({ x, y, z }, { 10, 4, 30 })
		for _, k in { 0, 1 } do
			local along, up, lean = Motion.swing(k)
			t.near(along, k, 1e-6)
			t.near(up, 0, 1e-6)
			t.near(lean, 0, 1e-6)
		end
	end)

	t.test("furniture between the head and the camera is found, clear air is not", function()
		local b = Layout.furniture[1]
		local y = (b.y0 + b.y1) / 2
		t.eq(Lens.blocking(b.x - b.sx, y, b.z, b.x + b.sx, y, b.z), b.id)
		t.eq(Lens.blocking(b.x, b.y1 + 60, b.z, b.x + 1, b.y1 + 61, b.z), nil)
		t.truthy(Lens.belongs(b.id, b.x, y, b.z, 1))
		t.truthy(not Lens.belongs(b.id, b.x + b.sx * 3, y, b.z, 1))
	end)
	t.test("the wheel between the head and the camera is found like furniture", function()
		local wheel = Layout.spots.wheel
		t.eq(Lens.blocking(wheel.x - 1, wheel.y + 4.5, wheel.z - 3, wheel.x + 1, wheel.y + 6, wheel.z + 8), "wheel")
		t.eq(Lens.blocking(wheel.x + 9, wheel.y + 4.5, wheel.z - 3, wheel.x + 9, wheel.y + 6, wheel.z + 8), nil)
	end)
	t.test("a segment meets a box when it passes through it or ends in it", function()
		t.truthy(Lens.hits(0, 5, 0, 0, 5, 20, -4, 0, 9, 4, 6, 11), "through")
		t.truthy(Lens.hits(0, 5, 0, 0, 5, 10, -4, 0, 9, 4, 6, 11), "ends inside")
		t.truthy(not Lens.hits(0, 5, 0, 0, 5, 8, -4, 0, 9, 4, 6, 11), "stops before it")
		t.truthy(not Lens.hits(0, 7, 0, 0, 7, 20, -4, 0, 9, 4, 6, 11), "passes over it")
	end)
	t.test("a table top the camera has dived under is found", function()
		local top = Layout.furniture[1]
		t.eq(Lens.under(top.x + 2, top.y0 - 1, top.z + top.sz / 2), top.id)
		t.eq(Lens.under(top.x + 2, top.y1 + 3, top.z), nil, "above it nothing is in the way")
		t.eq(Lens.under(top.x + top.sx, top.y0 - 1, top.z), nil)
	end)
	t.test("a thing in my own hands fades only when the camera is pressed close to it", function()
		t.eq(Lens.near(12), 0)
		t.eq(Lens.near(7), 0)
		t.truthy(Lens.near(5) > 0.2 and Lens.near(5) < Lens.near(4))
		t.truthy(Lens.near(1) <= 0.7, "it never disappears")
	end)
	t.test("the arrow: over a thing in sight, under it when the thing is high, at the edge only when it is out of sight", function()
		local w, h, under, above, box = 844, 390, 116, 216, 84
		local x, y, turn = Place.arrow(400, 260, true, 0, 0, w, h, under, above, box)
		t.eq({ x, turn }, { 400, 0 })
		t.truthy(y < 260 and y > 260 - box, "above the thing, pointing down")
		-- дальняя цель всегда у горизонта: стрелка над ней, а не поперёк своей спины
		x, y, turn = Place.arrow(400, 177, true, 0, 0, w, h, under, above, box)
		t.eq(turn, 0)
		x, y, turn = Place.arrow(400, 130, true, 0, 0, w, h, under, above, box)
		t.eq(x, 400)
		t.near(turn, math.pi, 1e-6, "under the thing, pointing up")
		t.truthy(y > 130 and y < 130 + box)
		x, y, turn = Place.arrow(2000, 200, true, 1, 0, w, h, under, above, box)
		t.truthy(x > w * 0.8 and x < w, "at the right edge")
		t.near(turn, math.pi / 2, 1e-6)
		-- слева под пуговицами счёт добычи, справа часы: стрелка у края не ложится на них
		t.truthy(x + box / 2 < 760, `on the clock: {x}`)
		x = Place.arrow(-900, 200, true, -1, 0, w, h, under, above, box)
		t.truthy(x - box / 2 > 118, `on the sum of the loot: {x}`)
		-- прямо перед ним, но выше экрана: стрелка смотрит вверх, а не вниз
		x, y, turn = Place.arrow(420, -200, true, 0.05, 1, w, h, under, above, box)
		t.truthy(math.cos(turn) < -0.9, `turn {turn}`)
	end)

	t.test("the buttons are big enough and touch neither the jump button, nor each other, nor the edge", function()
		for _, size in { { 750, 332 }, { 640, 302 }, { 568, 262 }, { 1024, 710 }, { 1366, 966 } } do
			local w, h = size[1], size[2]
			local s = { w = w, h = h, unit = Place.unit(w, h), touch = true }
			local jx, jy = Place.jump(w, h)
			local x, y, a = Place.action(s)
			local dx, dy, b = Place.drop(s)
			t.truthy(a >= 72, `{a} px`)
			t.truthy(b >= 48, `{b} px`)
			t.truthy(x + a + a * 0.2 <= jx, "the ring touches the jump button")
			t.truthy(dx + b < x and dy >= 0, "the drop button touches the big one")
			t.truthy(y >= 0 and y + a <= h and jy > 0, "off the screen")
			t.truthy(dx > w * 0.4, `the drop button at {dx} is under the thumbstick of {w} x {h}`)
		end
	end)

	t.test("every stroke fits Path2D and keeps to its shape", function()
		for _, d in { "M8 50 L92 50 C91 66 86 80 80 88 C64 92 36 92 20 88 C14 80 9 66 8 50 Z", "M2 34 C14 30 26 40 38 46" } do
			for _, c in Shape.parse(d) do
				local x0, y0, x1, y1 = Shape.bounds(c.points)
				for _, stroke in Shape.ink(c.points, c.closed, 5, 1) do
					t.truthy(#stroke.points / 2 <= 50, `{#stroke.points / 2} points`)
					local a0, b0, a1, b1 = Shape.bounds(stroke.points)
					t.truthy(a0 > x0 - 6 and b0 > y0 - 6 and a1 < x1 + 6 and b1 < y1 + 6, "the line ran away")
				end
			end
		end
	end)

	t.test("fill rows cover exactly the area of the shape", function()
		local square = Shape.parse("M10 10 L30 10 L30 30 L10 30 Z")[1].points
		local area = 0
		for _, s in Shape.strips(10, 30, 2, function(y: number)
			return Shape.spans({ square }, y)
		end) do
			area += s.w * s.h
		end
		t.near(area, 400, 1)
		t.eq(Shape.minus({ 0, 10 }, { 4, 6 }), { 0, 4, 6, 10 })
	end)
end
