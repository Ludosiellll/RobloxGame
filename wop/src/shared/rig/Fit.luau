--!strict
-- Посадка чужой формы: модель от Roblox (Dreams) приходит одним куском, перёд неизвестен. Лучами находим, где у неё лицо, бока и низ.
-- Чистый счёт: луч даёт тот, кто зовёт, — workspace:Raycast в игре, треугольники в тестах. Готовая посадка лежит в Fit.seats, её читает rig/Others.
-- Оси тела: +Z вперёд, +Y вверх, 0 — середина низа. Единица — как у всех бойцов.
export type Cast = (from: Vector3, way: Vector3) -> (Vector3?, Vector3?) -- от середины сетки; way — с длиной; назад точка и нормаль
export type Spot = { at: Vector3, yaw: number, pitch: number } -- место на поверхности и её наклон, радианы
export type Seat = {
	kind: string, -- block, tall, thin, flat, long: по какому правилу посажен
	cf: CFrame, size: Vector3, -- сетка в осях тела и её новый размер
	wide: number, high: number, deep: number,
	s: number, eyes: { Spot }, brows: { Spot }, mouth: Spot, -- s — размер лица; первый — левый (-X)
	arms: { Vector3 }, legs: { number }, foot: Vector3, -- плечи; высота, где нога входит в тело; середина опоры и отступ (X — вбок)
	step: number, top: Vector3, brim: number, ears: { Vector3 }, back: Vector3, chest: Vector3,
	color: string?, -- цвет самой модели, если его кто-то знает
}
type Hit = { z: number, n: Vector3 }
type Frame = { x: Vector3, y: Vector3, z: Vector3, own: number } -- куда в сетке смотрят вправо, вверх и вперёд
type Body = { k: Vector3, w: number, h: number, d: number, f: Frame, ray: (Vector3, Vector3) -> (Vector3?, Vector3?) }

local Fit = {}
Fit.seats = {} :: { [string]: Seat }
local V = Vector3.new
local min, max, abs, clamp = math.min, math.max, math.abs, math.clamp
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

local function along(s: Vector3, a: Vector3): number
	return abs(s:Dot(a))
end
-- Как поставить: обычные стоят как есть, лежащие плашмя и длинные встают на торец.
local function frames(s: Vector3): ({ Frame }, string)
	local a, b, h = max(s.X, s.Z), min(s.X, s.Z), s.Y
	local flat, long = h < b * 0.42, a > h * 2.6
	local list: { Frame } = {}
	if flat or long then
		local up = if s.X > s.Z * 1.2 then X else Z
		local side = up:Cross(Y)
		for i, z in { Y, -Y, side, -side } do -- лицом то, что лежало сверху; у пиццы и доски это лицевая сторона
			table.insert(list, { x = up:Cross(z), y = up, z = z, own = if i == 1 then 0.4 elseif i == 2 then 0.1 else 0 })
		end
		return list, if flat then "flat" else "long"
	end
	for i, z in { -Z, X, -X, Z } do -- у моделей Roblox перёд обычно в -Z
		table.insert(list, { x = Y:Cross(z), y = Y, z = z, own = if i == 1 then 0.4 else 0 })
	end
	return list, if h > a * 1.7 then "tall" else "block"
end

-- Рост и толщина: в одном ряду с тостером и холодильником. Худое чуть толстеет, иначе лицу не за что держаться.
local function body(s: Vector3, f: Frame, cast: Cast): Body
	local w, h, d = along(s, f.x), along(s, f.y), along(s, f.z)
	local slim = clamp((h / max(w, d) - 1) / 1.2, 0, 1)
	local k = min((1.5 + 0.6 * slim) / h, 1.8 / w, 1.95 / d, 1.5 / math.sqrt(w * d))
	local kx = k * clamp(0.46 / (w * k), 1, 1.45)
	local ky = k * clamp(0.8 / (h * k), 1, 1.35)
	local kz = k * clamp(0.3 / (d * k), 1, 1.7)
	local low = h * ky / 2
	local function raw(v: Vector3): Vector3
		return f.x * (v.X / kx) + f.y * (v.Y / ky) + f.z * (v.Z / kz)
	end
	return {
		k = V(kx, ky, kz), w = w * kx, h = h * ky, d = d * kz, f = f,
		ray = function(from: Vector3, way: Vector3): (Vector3?, Vector3?)
			local p, n = cast(raw(from - V(0, low, 0)), raw(way))
			if not p or not n then
				return nil, nil
			end
			local m = V(n:Dot(f.x) / kx, n:Dot(f.y) / ky, n:Dot(f.z) / kz)
			return V(p:Dot(f.x) * kx, p:Dot(f.y) * ky + low, p:Dot(f.z) * kz), if m.Magnitude > 0 then m.Unit else Z
		end,
	}
end

-- Насколько сторона годится в лицо: сплошная, смотрит вперёд, широкая и не с торца длинного тела.
local function rate(b: Body): number
	local hit, face = 0, 0
	for i = -3, 3 do
		for j = 0, 6 do
			local p, n = b.ray(V(i / 3 * b.w * 0.34, b.h * (0.48 + j * 0.07), b.d), V(0, 0, -2 * b.d))
			if p and n then
				hit += 1
				face += max(0, n.Z)
			end
		end
	end
	return hit / 49 + face / 49 * 0.8 + min(1, b.w / 0.95) * 0.8 - max(0, b.d / b.w - 1.7) * 0.5 + b.f.own
end

local NX, NY = 25, 29 -- сетка лучей спереди
type Map = { hit: { [number]: Hit }, front: number, low: number, high: number }
local function scan(b: Body): Map
	local m: Map = { hit = {}, front = -math.huge, low = 0.36, high = 0.94 }
	for j = 0, NY - 1 do
		for i = 0, NX - 1 do
			local p, n = b.ray(V(((i + 0.5) / NX - 0.5) * b.w, b.h * (m.low + (m.high - m.low) * j / (NY - 1)), b.d), V(0, 0, -2 * b.d))
			if p and n then
				m.hit[j * NX + i] = { z = p.Z, n = n }
				m.front = max(m.front, p.Z)
			end
		end
	end
	return m
end
local function read(b: Body, m: Map, x: number, y: number): Hit?
	local i, j = math.floor((x / b.w + 0.5) * NX), math.round((y / b.h - m.low) / (m.high - m.low) * (NY - 1))
	return if i < 0 or i >= NX or j < 0 or j >= NY then nil else m.hit[j * NX + i]
end

-- Лицо на сетке: точки глаз, краёв, бровей и рта. Чем их больше на поверхности и чем она ровнее, тем лучше.
local EYE, MOUTH, BROW = 0.215, -0.33, 0.17
local PROBE: { { number } } = { { 0, -0.02, 1 }, { 0, MOUTH, 2 }, { 0.15, MOUTH, 0.9 }, { -0.15, MOUTH, 0.9 }, { 0.32, 0, 0.7 }, { -0.32, 0, 0.7 }, { 0.22, BROW, 0.5 }, { -0.22, BROW, 0.5 }, { 0, MOUTH - 0.12, 0.6 } }
type Face = { x: number, y: number, s: number, pinch: number, cost: number }
local function face(b: Body, m: Map): Face
	local best: Face = { x = 0, y = b.h * 0.7, s = 0.7, pinch = 0.62, cost = math.huge }
	for _, s in { 1.25, 1.1, 0.96, 0.84, 0.74, 0.66 } do
		for _, pinch in { 1, 0.8, 0.62 } do
			for j = 0, 14 do
				local y = b.h * (0.5 + j * 0.028)
				for i = -8, 8 do
					local x = i / 8 * b.w * 0.4
					local l, r = read(b, m, x - EYE * s * pinch, y), read(b, m, x + EYE * s * pinch, y)
					if not l or not r then
						continue
					end
					local mid = (l.z + r.z) / 2
					local cost = abs(l.z - r.z) / s * 1.6 + (1 - max(0, l.n.Z)) * 0.5 + (1 - max(0, r.n.Z)) * 0.5
					for _, q in PROBE do
						local h = read(b, m, x + q[1] * s * (if q[2] == MOUTH then 1 else pinch), y + q[2] * s)
						if h then
							cost += min(1, max(0, abs(h.z - mid) / s - 0.06) * 1.3) * q[3] * 0.8 + (1 - max(0, h.n.Z)) * 0.12 * q[3]
						else
							cost += q[3] * 0.75
						end
					end
					cost += abs(y / b.h - 0.73) * 2.2 + abs(x) / b.w * 1.1 + max(0, m.front - mid) * 0.55 - s * 1.5 + (1 - pinch) * 0.9
					if cost < best.cost then
						best = { x = x, y = y, s = s, pinch = pinch, cost = cost }
					end
				end
			end
		end
	end
	return best
end

local function finish(b: Body, m: Map, q: Face, kind: string): Seat
	local s = q.s
	local eyeZ = 0
	local function front(x: number, y: number): (Vector3?, Vector3?)
		return b.ray(V(x, y, b.d), V(0, 0, -2 * b.d))
	end
	-- точка лица: глубина и наклон берутся с поверхности; мимо формы или в яме — держится за соседей
	local function spot(x: number, y: number, z: number, loose: number, wide: number): Spot
		local zs: { number } = {}
		local n, count = Vector3.zero, 0
		for _, d in { { 0, 0 }, { wide, 0 }, { -wide, 0 }, { 0, wide * 0.7 }, { 0, -wide * 0.7 } } do
			local p, a = front(x + d[1], y + d[2])
			if p and a then
				table.insert(zs, p.Z)
				n += a
				count += 1
			end
		end
		table.sort(zs)
		local found: number = zs[(count + 2) // 2] or z
		local at = clamp(found, z - loose, z + loose)
		local yaw: number, pitch: number = 0, 0
		if count >= 3 and n.Magnitude > 0.1 then
			n = n.Unit
			yaw = clamp(math.atan2(n.X, max(0.2, n.Z)), -0.42, 0.42)
			pitch = clamp(-math.asin(clamp(n.Y, -1, 1)), -0.6, 0.35)
		end
		return { at = V(x, y, at), yaw = yaw, pitch = pitch }
	end
	local ex = EYE * s * q.pinch
	local pl, pr = front(q.x - ex, q.y), front(q.x + ex, q.y)
	eyeZ = ((if pl then pl.Z else b.d / 2) + (if pr then pr.Z else if pl then pl.Z else b.d / 2)) / 2
	local eyes = { spot(q.x - ex, q.y, eyeZ, 0.12 * s, 0.05 * s), spot(q.x + ex, q.y, eyeZ, 0.12 * s, 0.05 * s) }
	local brow = max(ex * 1.13, 0.17 * s)
	local brows = { spot(q.x - brow, q.y + BROW * s, eyes[1].at.Z, 0.12 * s, 0.08 * s), spot(q.x + brow, q.y + BROW * s, eyes[2].at.Z, 0.12 * s, 0.08 * s) }
	local mouth = spot(q.x, q.y + MOUTH * s, eyeZ, 0.3 * s, 0.1 * s)

	-- бока: ищем плечо около середины роста, ниже глаз
	local arms: { Vector3 } = {}
	for i, d in { -1, 1 } do
		local best: Vector3, score: number = V(d * b.w * 0.3, b.h * 0.5, 0), -math.huge
		for _, k in { 0.5, 0.44, 0.56, 0.38, 0.62, 0.32 } do
			local y = min(b.h * k, q.y - 0.2 * s)
			for _, z in { 0, 0.18, -0.18, 0.34, -0.34 } do
				local p = b.ray(V(d * b.w, y, z * b.d), V(-2 * d * b.w, 0, 0))
				if p then
					local v = d * p.X / b.w - abs(k - 0.5) * 1.2 - abs(z) * 0.35
					if v > score and d * p.X > b.w * -0.1 then
						best, score = V(p.X - d * 0.05, y, p.Z), v
					end
				end
			end
		end
		arms[i] = best
	end
	if arms[2].X - arms[1].X < 0.24 then -- тоньше черенка: руки всё равно порознь
		local mid = (arms[1].X + arms[2].X) / 2
		arms[1], arms[2] = V(mid - 0.12, arms[1].Y, arms[1].Z), V(mid + 0.12, arms[2].Y, arms[2].Z)
	end

	-- низ: на чём стоит, туда и ноги
	local low: { Vector3 } = {}
	local floor = math.huge
	for i = -5, 5 do
		for j = -3, 3 do
			local p = b.ray(V(i / 5 * b.w * 0.47, -1, j / 3 * b.d * 0.45), V(0, b.h + 1, 0))
			if p then
				table.insert(low, p)
				floor = min(floor, p.Y)
			end
		end
	end
	local mid, n = Vector3.zero, 0
	local left: number, right: number = math.huge, -math.huge
	for _, p in low do
		if p.Y < floor + max(0.1, b.h * 0.16) then
			mid += p
			n += 1
			left, right = min(left, p.X), max(right, p.X)
		end
	end
	mid = if n > 0 then mid / n else Vector3.zero
	local wide: number = if n > 0 then (right :: any) - left else 0
	local step = clamp(wide * 0.29, 0.17, 0.42)
	local legs = { 0.12, 0.12 }
	for _ = 1, 4 do
		local ok = true
		for i, d in { -1, 1 } do
			local p = b.ray(V(mid.X + d * step, -1, mid.Z), V(0, b.h + 1, 0))
			legs[i] = if p then p.Y else math.huge
			ok = ok and legs[i] < 0.3
		end
		if ok or step <= 0.13 then
			break
		end
		step = max(0.13, step * 0.78)
	end
	for i in legs do
		legs[i] = min(if legs[i] == math.huge then legs[3 - i] else legs[i], 0.55)
		legs[i] = if legs[i] == math.huge then 0.12 else legs[i] + 0.09
	end

	-- верх, уши, спина, грудь
	local ups: { Vector3 } = {}
	for _, i in { -1, 0, 1 } do
		for _, j in { -1, 0, 1 } do
			local p = b.ray(V(q.x + i * 0.14 * s, b.h + 1, clamp(eyeZ - 0.3 * s, -b.d / 2, b.d / 2) + j * 0.12 * s), V(0, -b.h - 1, 0))
			if p and p.Y > q.y then
				table.insert(ups, p)
			end
		end
	end
	table.sort(ups, function(a: Vector3, c: Vector3)
		return a.Y < c.Y
	end)
	local up = ups[(#ups + 1) // 2] or V(q.x, b.h, 0)
	local half = 0
	for i = 0, NX - 1 do
		if read(b, m, ((i + 0.5) / NX - 0.5) * b.w, min(b.h * m.high, q.y + 0.2 * s)) then
			half += b.w / NX / 2
		end
	end
	local ears: { Vector3 } = {}
	for i, d in { -1, 1 } do
		local p = b.ray(V(d * b.w, q.y, eyeZ - 0.25 * s), V(-2 * d * b.w, 0, 0)) or b.ray(V(d * b.w, q.y, 0), V(-2 * d * b.w, 0, 0))
		ears[i] = p or V(q.x + d * (ex + 0.15 * s), q.y, eyeZ - 0.1)
	end
	local back = b.ray(V(0, b.h * 0.6, -b.d), V(0, 0, 2 * b.d)) or b.ray(V(q.x, q.y, -b.d), V(0, 0, 2 * b.d)) or V(0, b.h * 0.6, -b.d / 2)
	local chest = front(q.x, b.h * 0.3) or front(0, b.h * 0.3) or V(0, b.h * 0.3, eyeZ)

	local f, k = b.f, b.k
	-- оси сетки глазами тела
	local function own(a: Vector3): Vector3
		return V(a:Dot(f.x), a:Dot(f.y), a:Dot(f.z))
	end
	local function grow(a: Vector3): number
		return along(a, f.x) * k.X + along(a, f.y) * k.Y + along(a, f.z) * k.Z
	end
	return {
		kind = kind, cf = CFrame.fromMatrix(V(0, b.h / 2, 0), own(X), own(Y), own(Z)), size = V(grow(X), grow(Y), grow(Z)),
		wide = b.w, high = b.h, deep = b.d, s = s, eyes = eyes, brows = brows, mouth = mouth, arms = arms, legs = legs, foot = V(mid.X, 0, mid.Z), step = step,
		top = V(up.X, up.Y, up.Z), brim = clamp(half / 0.46, 0.55, 1.25), ears = ears, back = back, chest = chest, color = nil,
	}
end

-- cast — лучи по форме, size — её размер. Около 1200 лучей.
function Fit.find(cast: Cast, size: Vector3): Seat
	local s = size:Max(Vector3.one * 0.02)
	local list, kind = frames(s)
	local rated: { { b: Body, v: number } } = {}
	for _, f in list do
		local b = body(s, f, cast)
		table.insert(rated, { b = b, v = rate(b) })
	end
	table.sort(rated, function(a: { b: Body, v: number }, c: { b: Body, v: number }): boolean
		return a.v > c.v
	end)
	-- две лучшие стороны примеряют лицо по-настоящему
	local best: { b: Body, m: Map, q: Face }?, least = nil, math.huge
	for i = 1, 2 do
		local b = rated[i].b
		local m = scan(b)
		local q = face(b, m)
		local cost = q.cost - rated[i].v * 0.9
		if not best or cost < least then
			best, least = { b = b, m = m, q = q }, cost
		end
	end
	local x = best :: { b: Body, m: Map, q: Face }
	if x.q.cost > 1.2 and kind ~= "flat" and kind ~= "long" then
		kind = "thin"
	end
	local seat = finish(x.b, x.m, x.q, kind)
	seat.size *= s -- пока там лежали только множители
	return seat
end

-- Лучей нет совсем: считаем форму яйцом в её коробке, лицо хотя бы у поверхности.
function Fit.guess(size: Vector3): Seat
	local r = size:Max(Vector3.one * 0.02) / 2
	return Fit.find(function(from: Vector3, way: Vector3): (Vector3?, Vector3?)
		local o, d = from / r, way / r
		local a, b, c = d:Dot(d), o:Dot(d), o:Dot(o) - 1
		local q = b * b - a * c
		if q < 0 then
			return nil, nil
		end
		local t = (-b - math.sqrt(q)) / a
		if t < 0 or t > 1 then
			return nil, nil
		end
		local p = from + way * t
		return p, (p / r / r).Unit
	end, size)
end

return Fit
