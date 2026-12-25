--!strict
-- Чужие формы для проверки посадки (shared/rig/Fit): наши сетки вместо ответа Roblox. Склеены в одну, повёрнуты как попало, лучи считаем по треугольникам.
local fs = require("@lune/fs") :: any
local serde = require("@lune/serde") :: any
local Rigs = require("./Rigs") :: any
local V, CF = Rigs.roblox.Vector3.new, Rigs.roblox.CFrame
local rad = math.rad

export type Shape = { name: string, size: Vector3, cast: (Vector3, Vector3) -> (Vector3?, Vector3?), tris: number, turn: { number }, colors: { string }, body: string }
-- имя, сетка, поворот в градусах (x, y), цвета деталей, как должна сесть
local LIST: { { any } } = {
	{ "огурец", "th_cucumber", 0, 180, { "#5c9a3a", "#8cc152", "#3f6d28" }, "tall" }, { "пицца лёжа", "th_pizza", -90, 0, { "#f0b64a", "#c8862e", "#c0392b" }, "flat" },
	{ "меч лёжа", "th_sword", -90, 0, { "#cfd6de", "#7a5230", "#d9a13a" }, "flat" }, { "пончик", "th_donut", 0, 180, { "#d79a5b", "#ef7fb0", "#fff2c9" }, "block" },
	{ "кружка", "th_mug", 0, 90, { "#4a8fd6", "#5a3220", "#ffffff" }, "block" }, { "гитара", "th_guitar", 0, 180, { "#c46a2b", "#3a241a", "#e8d3a4" }, "tall" },
	{ "зонт", "th_umbrella", 0, 0, { "#d8453e", "#f3efe4", "#3a3a40" }, "block" }, { "яблоко", "th_apple", 0, 45, { "#cf3f35", "#6fae3e", "#5a3a22" }, "block" },
	{ "диван", "th_sofa", 0, 180, { "#7a5bb8", "#9b7fd4", "#4b3a6e" }, "block" }, { "вилка", "th_fork", 0, 90, { "#c9ced6", "#9aa1ab", "#7f8791" }, "tall" },
	{ "машина", "ca_car", 0, 180, { "#e0532f", "#2f3a45", "#2f3a45" }, "block" }, { "дерево", "th_tree", 0, 180, { "#7a4f2c", "#57a03c", "#d8453e" }, "block" },
}

local SIZES: { [number]: number } = { [5121] = 1, [5123] = 2, [5125] = 4, [5126] = 4 }
-- точки и треугольники одного glb
local function read(path: string): ({ Vector3 }, { number })
	local raw = fs.readFile(path)
	local b = buffer.fromstring(raw)
	local n = buffer.readu32(b, 12)
	local j = serde.decode("json", raw:sub(21, 20 + n))
	local base = 20 + n + 8
	local function each(i: number, k: number, fn: (at: number, kind: number) -> ())
		local a = j.accessors[i + 1]
		local v = j.bufferViews[a.bufferView + 1]
		local from = base + (v.byteOffset or 0) + (a.byteOffset or 0)
		local step = v.byteStride or SIZES[a.componentType] * k
		for q = 0, a.count - 1 do
			fn(from + q * step, a.componentType)
		end
	end
	local p, f = {}, {}
	for _, m in j.meshes do
		for _, x in m.primitives do
			local was = #p
			each(x.attributes.POSITION, 3, function(at)
				table.insert(p, V(buffer.readf32(b, at), buffer.readf32(b, at + 4), buffer.readf32(b, at + 8)))
			end)
			each(x.indices, 1, function(at, kind)
				table.insert(f, was + 1 + (if kind == 5125 then buffer.readu32(b, at) elseif kind == 5123 then buffer.readu16(b, at) else buffer.readu8(b, at)))
			end)
		end
	end
	return p, f
end

local Shapes = {}
Shapes.names = {} :: { string }
for _, x in LIST do
	table.insert(Shapes.names, x[1])
end

-- Своя сетка: точки и номера треугольников → лучи от середины коробки.
function Shapes.solid(p: { Vector3 }, f: { number }): (Vector3, (Vector3, Vector3) -> (Vector3?, Vector3?))
	local lo, hi = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
	for _, v in p do
		lo, hi = lo:Min(v), hi:Max(v)
	end
	local mid = (lo + hi) / 2
	-- простые числа вместо векторов: в тестах так в разы быстрее
	local t: { number } = {}
	for i = 1, #f, 3 do
		local a, b, c = p[f[i]] - mid, p[f[i + 1]] - mid, p[f[i + 2]] - mid
		local e, g = b - a, c - a
		for _, v in { a, e, g } do
			table.insert(t, v.X)
			table.insert(t, v.Y)
			table.insert(t, v.Z)
		end
	end
	return hi - lo, function(from: Vector3, way: Vector3): (Vector3?, Vector3?)
		local ox, oy, oz, dx, dy, dz = from.X, from.Y, from.Z, way.X, way.Y, way.Z
		local best, at = 1, nil :: number?
		for i = 1, #t, 9 do
			local ax, ay, az, ex, ey, ez, gx, gy, gz = t[i], t[i + 1], t[i + 2], t[i + 3], t[i + 4], t[i + 5], t[i + 6], t[i + 7], t[i + 8]
			local px, py, pz = dy * gz - dz * gy, dz * gx - dx * gz, dx * gy - dy * gx
			local det = ex * px + ey * py + ez * pz
			if det > 1e-9 then -- изнанку луч не видит, как в игре
				local sx, sy, sz = ox - ax, oy - ay, oz - az
				local u = sx * px + sy * py + sz * pz
				if u >= 0 and u <= det then
					local qx, qy, qz = sy * ez - sz * ey, sz * ex - sx * ez, sx * ey - sy * ex
					local v = dx * qx + dy * qy + dz * qz
					if v >= 0 and u + v <= det then
						local k = (gx * qx + gy * qy + gz * qz) / det
						if k >= 0 and k < best then
							best, at = k, i
						end
					end
				end
			end
		end
		if not at then
			return nil, nil
		end
		local e, g = V(t[at + 3], t[at + 4], t[at + 5]), V(t[at + 6], t[at + 7], t[at + 8])
		return from + way * best, e:Cross(g).Unit
	end
end

function Shapes.get(name: string): Shape
	for _, x in LIST do
		if x[1] == name then
			local p, f = {}, {}
			local turn = CF.Angles(0, rad(x[4]), 0) * CF.Angles(rad(x[3]), 0, 0)
			for _, s in { "", "_2", "_3", "_own", "_metal", "_glow", "_glass" } do
				local path = `{Rigs.root}models/kit/{x[2]}{s}.glb`
				if fs.isFile(path) then
					local q, g = read(path)
					local was = #p
					for _, v in q do
						table.insert(p, turn * v)
					end
					for _, i in g do
						table.insert(f, was + i)
					end
				end
			end
			local size, cast = Shapes.solid(p, f)
			return { name = name, size = size, cast = cast, tris = #f / 3, turn = { x[3], x[4] }, colors = x[5], body = x[2], kind = x[6] } :: any
		end
	end
	error("нет формы: " .. name)
end

return Shapes
