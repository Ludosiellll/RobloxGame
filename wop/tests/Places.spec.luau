--!strict
-- Крыша: ничего не налезает друг на друга, у каждого вычислителя, питания и охлаждения своё место, каталог растёт ровно.
local fs = require("@lune/fs") :: any
local luau = require("@lune/luau") :: any
local roblox = require("@lune/roblox") :: any
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Places%.spec%.?l?u?a?u?$", ""))

local function load(path: string): any
	local env = setmetatable({ CFrame = roblox.CFrame, Vector3 = roblox.Vector3 }, { __index = getfenv() }) :: any
	return luau.load(fs.readFile(root .. "src/shared/" .. path), { debugName = path, environment = env, injectGlobals = true })()
end
local Places = load("Places.luau")
local Hardware = load("data/Hardware.luau")
local Props = load("data/Props.luau")

-- Прямоугольник на полу: середина, половины сторон по осям мира (повороты кратны 90°).
local function rect(cf: any, w: number, d: number): { number }
	local side = math.abs(cf.LookVector.X) > 0.7
	return { cf.X, cf.Z, (if side then d else w) / 2, (if side then w else d) / 2 }
end
local function hit(a: { number }, b: { number }): boolean
	return math.abs(a[1] - b[1]) < a[3] + b[3] - 0.01 and math.abs(a[2] - b[2]) < a[4] + b[4] - 0.01
end
local SIZE = { compute = { 3.8, 3 }, cool = { 3, 3 }, power = { 3, 3 }, decor = { 3.6, 3 } }

return function(t: any)
	t.test("вещи на этаже не налезают друг на друга и не торчат из стен", function()
		for floor = 1, 3 do
			local all = {}
			for _, id in Places.slots(floor) do
				local s = Places.parse(id)
				if s.floor == floor then
					local r = rect(Places.slot(s.floor, s.kind, s.n), SIZE[s.kind][1], SIZE[s.kind][2])
					t.truthy(math.abs(r[1]) + r[3] <= 12.7 and math.abs(r[2]) + r[4] <= 7.8, `{id} внутри этажа`)
					for other, q in all do
						t.truthy(not hit(r, q), `{id} и {other}`)
					end
					all[id] = r
				end
			end
			if floor == 1 then
				local desk = rect(Places.desk(), 8.9, 2.7)
				for id, r in all do
					t.truthy(not hit(desk, r), `верстак и {id}`)
				end
			else -- проход с лестницы у правой стены сзади свободен
				for id, r in all do
					t.truthy(not hit({ 10.9, 5.6, 1.6, 1.9 }, r), `вход и {id}`)
				end
			end
		end
	end)

	t.test("мест столько, сколько в договоре", function()
		t.eq(#Places.slots(1), 9)
		t.eq(#Places.slots(2), 9 + 11)
		t.eq(Places.slots(1)[1], "1-compute-1")
		t.eq(Places.parse("2-decor-3"), { floor = 2, kind = "decor", n = 3 })
		t.eq(Places.parse("1-compute-5"), nil)
		t.eq(Places.parse("ерунда"), nil)
		t.throws(function()
			Places.slot(1, "cool", 2)
		end)
	end)

	t.test("базы смотрят на середину, кольца, трибуны и участки не пересекаются", function()
		local rings = {}
		for i = 1, Places.PLOTS do
			local p = Places.plot(i)
			t.truthy(p.LookVector.Z * p.Z < 0, "база смотрит на середину")
			local r = rect(Places.ring(i), 24, 14)
			t.truthy(math.sqrt(math.max(0, math.abs(r[1]) - r[3]) ^ 2 + (math.abs(r[2]) - r[4]) ^ 2) > 38, "кольцо не залезает на трибуны")
			for _, q in rings do
				t.truthy(not hit(r, q), "кольца врозь")
			end
			table.insert(rings, r)
			for _, name in { "spawn", "terminal", "cage", "chest", "guard", "drop" } do
				local at = (p * Places.spot(name)).Position
				t.truthy(math.abs(at.X) < Places.ROOF.X / 2 - 2 and math.abs(at.Z) < Places.ROOF.Z / 2 - 2, `{name} на крыше`)
			end
		end
		for n = 0, Places.SEATS - 1 do
			local s = Places.seat(n)
			local r = math.sqrt(s.X ^ 2 + s.Z ^ 2)
			t.truthy(r > Places.PAD + 2 and r < 38, "место зрителя вокруг площадки")
			t.truthy(s.LookVector.X * s.X + s.LookVector.Z * s.Z < 0, "зритель смотрит на площадку")
		end
	end)

	t.test("места торговца на крыше и не в кольцах", function()
		t.eq(#Places.dealers, 6)
		for n, at in Places.dealers do
			t.truthy(math.abs(at.X) < Places.ROOF.X / 2 - 4 and math.abs(at.Z) < Places.ROOF.Z / 2 - 4, `место {n}`)
			for i = 0, Places.PLOTS do
				local r = Places.ring(i)
				t.truthy((r.Position - at.Position).Magnitude > (if i == 0 then 40 else 15), `место {n} у кольца {i}`)
			end
			t.truthy(n == 4 or at.LookVector.X * at.X >= 0, `торговец {n} спиной к краю`) -- четвёртый прячется спиной к экрану
		end
	end)

	t.test("каталог: ступени растут, номера не повторяются", function()
		local kinds: { [string]: { any } } = {}
		for _, it in Hardware.list do
			kinds[it.kind] = kinds[it.kind] or {}
			table.insert(kinds[it.kind], it)
			t.eq(Hardware.byId[it.id], it)
		end
		t.eq({ #kinds.compute, #kinds.cool, #kinds.power, #kinds.decor }, { 12, 5, 5, 14 })
		t.eq({ kinds.compute[1].price, kinds.compute[1].tf }, { 150, 5 })
		for kind, l in kinds do
			for i = 2, #l do
				local a, b = l[i - 1], l[i]
				t.truthy(b.price > a.price and b.tier == a.tier + 1, `{kind} {i}`)
				t.truthy(b.tf + b.supply + b.cool + b.fame > a.tf + a.supply + a.cool + a.fame, `{kind} {i} полезнее`)
			end
		end
	end)

	t.test("питание и охлаждение тянут этаж своей ступени, а первым вычислителям хватает розетки", function()
		local c, p, k = {}, {}, {}
		for _, it in Hardware.list do
			local to = if it.kind == "compute" then c elseif it.kind == "power" then p elseif it.kind == "cool" then k else {}
			table.insert(to :: any, it)
		end
		t.truthy(Hardware.free.watts >= 4 * c[1].watts and Hardware.free.cool >= 4 * c[1].heat)
		for i, top in { 2, 4, 7, 10, 12 } do
			t.truthy(p[i].supply >= 6 * c[top].watts, `питание {i}`)
			t.truthy(k[i].cool >= 6 * c[top].heat, `охлаждение {i}`)
		end
	end)

	t.test("у каждой вещи есть модель, и она помещается на своё место", function()
		for _, it in Hardware.list do
			local m = Props[it.model]
			if next(Props) then
				t.truthy(m, `нет модели {it.model}`)
				local s = SIZE[it.kind]
				local back, front, side = m.size.Z / 2 - m.at.Z, m.size.Z / 2 + m.at.Z, m.size.X / 2 + math.abs(m.at.X)
				t.truthy(it.mount == "rug" or side <= s[1] / 2 + 0.65 and back <= 1.75 and front <= 2.45, `{it.model} не на месте: сзади {back}, спереди {front}, вбок {side}`)
				t.truthy(m.size.Y <= 9.6, it.model)
			end
		end
	end)
end
