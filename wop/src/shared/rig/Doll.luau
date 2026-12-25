--!strict
-- Кукла: боец, слепленный Roblox по частям (docs/DREAM.md). Части приходят в T-позе или с опущенными руками, суставов в них нет:
-- плечи, локти, бёдра, корни крыльев и хвоста, оси колёс считаем по коробкам и лучам. Место лица — тоже лучами, только на голове.
-- Чистый счёт: measure(части) → примерка, build(чертёж) → узлы прежних семейств (docs/RIG.md, «Кукла»).
local Build = require("./Build")
local Fit = require("./Fit")
local Kit = require("../data/Kit") :: { [string]: any }

export type Part = { at: Vector3, size: Vector3, cast: Fit.Cast? } -- в осях модели: перёд -Z; луч — от середины части, way с длиной
type Dot = { p: Vector3, r: number } -- точка на оси части и полутолщина вперёд-назад
type Limb = { part: string, joint: Vector3, tip: Vector3, r: number, turn: CFrame } -- turn кладёт кость вдоль -Y
type Leg = { part: string, hip: Vector3, sole: Vector3, toe: number, heel: number, stiff: boolean } -- stiff: вместе с ногой слеплена и рука, шагать нельзя
export type Spot = { at: Vector3, yaw: number, pitch: number }
export type Look = { s: number, half: number, eyes: { Spot }, brows: { Spot }, mouth: Spot, mk: number } -- half — от середины до глаза
export type Seat = {
	kind: string, family: string, parts: { [string]: Part }, -- места уже в осях игры и в единицах куклы
	hip: number, neck: Vector3, arms: { [string]: { Limb } }, splay: { [string]: number }, legs: { [string]: Leg },
	wings: { [string]: { part: string, root: Vector3, tip: Vector3 } }, tail: { root: Vector3, tip: Vector3 }?, wheels: { string }, face: Look?, top: Vector3, brim: number,
	front: number, height: number, width: number, fit: Fit.Seat?, hoops: { [string]: Hoop }?,
}
type Hoop = { at: Vector3, k: Vector3 } -- повязка и шарф: середина и во сколько раз растянуть кольцо по телу

local Doll = {}
Doll.seats = {} :: { [string]: Seat }
Doll.find = nil :: ((f: any) -> ())? -- в игре (client/Puppet) примеряет модель из Dreams, когда её просят впервые
local V = Vector3.new
local min, max, abs, clamp, rad = math.min, math.max, math.abs, math.clamp, math.rad
local HALF = CFrame.Angles(0, math.pi, 0) -- модель смотрит в -Z, боец — в +Z
-- рост в единицах чертежа и предел ширины
local TALL: { [string]: { number } } = { person = { 2.9, 2.9 }, beast = { 1.8, 1.7 }, winged = { 2.35, 3.3 }, car = { 1.45, 1.75 } }
Doll.kinds = { person = "biped", beast = "beast", winged = "dragon", car = "machine", thing = "thing" } :: { [string]: string }

-- луч в осях игры; без сетки форма считается яйцом в своей коробке
local function shoot(p: Part, from: Vector3, way: Vector3): (Vector3?, Vector3?)
	local o = from - p.at
	local cast = p.cast
	if cast then
		local a, n = cast(o, way)
		return if a then a + p.at else nil, n
	end
	local r = p.size / 2
	local a, d = o / r, way / r
	local q, b, c = d:Dot(d), a:Dot(d), a:Dot(a) - 1
	local w = b * b - q * c
	if w < 0 then
		return nil, nil
	end
	local t = (-b - math.sqrt(w)) / q
	if t < 0 or t > 1 then
		return nil, nil
	end
	local x = o + way * t
	return x + p.at, (x / r / r).Unit
end

-- Силуэт спереди: середины толщи части по сетке n×n.
local function dots(p: Part, n: number): { Dot }
	local out: { Dot } = {}
	local s = p.size
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local x, y = p.at.X + ((i + 0.5) / n - 0.5) * s.X, p.at.Y + ((j + 0.5) / n - 0.5) * s.Y
			local a = shoot(p, V(x, y, p.at.Z + s.Z), V(0, 0, -2 * s.Z))
			if a then
				local b = shoot(p, V(x, y, p.at.Z - s.Z), V(0, 0, 2 * s.Z))
				local z = if b then (a.Z + b.Z) / 2 else p.at.Z
				table.insert(out, { p = V(x, y, z), r = if b then (a.Z - b.Z) / 2 else s.Z / 4 })
			end
		end
	end
	if #out == 0 then
		out[1] = { p = p.at, r = s.Z / 2 }
	end
	return out
end
-- Середина той доли точек, что дальше всех вдоль way.
local function far(d: { Dot }, way: Vector3, part: number): Vector3
	local list: { Dot } = table.clone(d)
	table.sort(list, function(a: Dot, b: Dot): boolean
		return a.p:Dot(way) > b.p:Dot(way)
	end)
	local n = max(1, math.ceil(#list * part))
	local sum = Vector3.zero
	for i = 1, n do
		sum += list[i].p
	end
	return sum * (1 / n)
end
-- полутолщина поперёк оси
local function thick(d: { Dot }, a: Vector3, way: Vector3): number
	local side = V(-way.Y, way.X, 0)
	side = if side.Magnitude < 0.1 then Vector3.xAxis else side.Unit
	local wide: { number }, deep = {}, 0
	for _, q in d do
		table.insert(wide, abs((q.p - a):Dot(side)))
		deep += q.r
	end
	table.sort(wide)
	return (wide[math.ceil(#wide * 0.85)] + deep / #d) / 2
end
-- поворот, который кладёт way вдоль -Y кратчайшим путём
local function down(way: Vector3): CFrame
	local axis = way:Cross(-Vector3.yAxis)
	if axis.Magnitude < 1e-3 then
		return if way.Y < 0 then CFrame.identity else CFrame.Angles(0, 0, math.pi)
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(-way.Unit.Y, -1, 1)))
end

-- Рука: плечо у тела, локоть между частями, кулак на конце. Одна часть вместо двух — рука без локтя.
local function arm(parts: { [string]: Part }, up: string?, low: string?, side: number, body: Part): { Limb }
	local out: { Limb } = {}
	local u: Part?, f: Part? = if up then parts[up] else nil, if low then parts[low] else nil
	local one = u or f
	if not one then
		return out
	end
	local du, df = if u then dots(u, 9) else nil, if f then dots(f, 9) else nil
	local way: Vector3
	if u and f then
		way = f.at - u.at
	else -- длинная сторона коробки, от тела
		way = if one.size.X > one.size.Y then V(side, 0, 0) else V(side * 0.15, -1, 0)
	end
	way = if way.Magnitude < 1e-3 then V(side, 0, 0) else way.Unit
	local first = (du or df) :: { Dot }
	local start, stop = far(first, -way, 0.14), far(first, way, 0.14)
	local r = thick(first, (start + stop) / 2, way)
	local elbow = if du and df then (stop + far(df, -way, 0.14)) / 2 else stop
	local bone = elbow - start
	bone = if bone.Magnitude < 1e-3 then way else bone.Unit
	local joint = start + bone * min(r * 0.75, (elbow - start).Magnitude * 0.35)
	-- плечо сидит в теле, а не висит рядом
	local gap = (joint.X - body.at.X) * side - body.size.X / 2 - r * 0.4
	if gap > 0 then
		joint -= V(side * gap, 0, 0)
	end
	table.insert(out, { part = (if u then up else low) :: string, joint = joint, tip = elbow, r = r, turn = down(elbow - joint) })
	if u and f and df and low then
		local stop2 = far(df, f.at - elbow, 0.12)
		local w2 = stop2 - elbow
		w2 = if w2.Magnitude < 1e-3 then way else w2
		table.insert(out, { part = low, joint = elbow, tip = stop2, r = thick(df, f.at, w2.Unit), turn = down(w2) })
	end
	return out
end

type Ray = (number, number) -> (Vector3?, Vector3?)
-- Место плоской детали: наклон поверхности под ней, а глубина такая, чтобы щека или прядь деталь не проткнули.
local function spot(ray: Ray, x: number, y: number, rx: number, ry: number, near: number, loose: number): Spot
	local zs: { Vector3 } = {}
	local n = Vector3.zero
	for i = -2, 2 do
		for j = -1, 1 do
			local p, a = ray(x + i / 2 * rx, y + j * ry)
			if p and a and abs(p.Z - near) < loose then
				table.insert(zs, p)
				n += a
			end
		end
	end
	if #zs < 4 or n.Magnitude < 0.1 then
		return { at = V(x, y, near), yaw = 0, pitch = 0 }
	end
	n = n.Unit
	local yaw = clamp(math.atan2(n.X, max(0.25, n.Z)), -0.5, 0.5)
	local pitch = clamp(-math.asin(clamp(n.Y, -1, 1)), -0.45, 0.35)
	local front = (CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector * -1
	local out: { number } = {}
	for _, p in zs do
		table.insert(out, (p - V(x, y, near)):Dot(front))
	end
	table.sort(out)
	local mid, top = out[math.ceil(#out / 2)], out[max(1, #out - 1)]
	local push = mid + min(top - mid, 0.8 * rx) * 0.85
	return { at = V(x, y, near + push / max(0.5, front.Z)), yaw = yaw, pitch = pitch }
end

-- Лицо на голове. Высоту глаз берём по ширине лица над подбородком: причёска, шляпа и уши рост головы врут.
local function face(p: Part, kind: string, mask: string?): Look?
	local s, person = p.size, kind == "person"
	local ray: Ray = function(x, y)
		return shoot(p, V(x, y, p.at.Z + s.Z), V(0, 0, -2 * s.Z))
	end
	local low, cx, N = p.at.Y - s.Y / 2, p.at.X, 28
	-- ширина по строкам и верх сплошной середины: между ушами и рогами луч проходит насквозь
	local wide: { number }, deepAt: { number } = {}, {} -- глубина середины; -1e6 — сквозь
	local tops, front = 0, -math.huge
	for j = 1, N do
		local y = low + (j - 0.5) / N * s.Y
		local l, r = math.huge, -math.huge
		for i = 0, 20 do
			local x = cx + (i / 20 - 0.5) * s.X * 0.98
			local a = ray(x, y)
			if a and a.Z > p.at.Z - s.Z * 0.2 then
				l, r = min(l, x), max(r, x)
			end
		end
		wide[j] = max(0, r - l)
		local c = ray(cx, y)
		deepAt[j] = if c then c.Z else -1e6
		if c then
			front, tops = max(front, c.Z), j
		end
	end
	if tops == 0 then
		return nil
	end
	-- лицо — нижние две трети сплошной части; ширина серединная: поля шляпы шире и не в счёт
	local rows: { number } = {}
	for j = 1, max(3, math.floor(tops * 0.62)) do
		if wide[j] > 0 then
			table.insert(rows, wide[j])
		end
	end
	table.sort(rows)
	local w: number = rows[max(1, math.ceil(#rows * 0.55))] or s.X
	local chin = low
	for j = 1, N do
		if deepAt[j] > -1e5 and wide[j] > w * 0.3 then
			chin = low + (j - 1) / N * s.Y
			break
		end
	end
	-- поля шляпы и чёлка нависают над лицом: лоб кончается под ними
	if person then
		local flat = -math.huge
		for j = 1, tops do
			if j <= tops * 0.35 then
				flat = max(flat, deepAt[j])
			else
				local edge = w * (if j <= tops * 0.62 then 0.055 else 0.13)
				if deepAt[j] > flat and deepAt[j] - deepAt[max(1, j - 2)] > edge then -- уступ, а не выпуклый лоб
					tops = j - 1
					break
				end
			end
		end
	end
	local tall = max(low + tops / N * s.Y - chin, 0.05)
	local base = clamp(w * (if person then 1.04 else 0.9), 0.1, tall * 1.25)
	local want = chin + (if person then clamp(w * 0.52, tall * (if mask == "mask" then 0.55 else 0.48), tall * 0.6) else tall * 0.64)
	local y, z, near, least = want, base * 0.76, front, math.huge
	for _, k in { 1, 0.88, 0.76, 0.64, 0.52 } do
		local q = base * k
		for j = -7, 7 do
			local h = want + j * tall * 0.028
			local l, r = ray(cx - 0.17 * q, h), ray(cx + 0.17 * q, h)
			if not l or not r then
				continue
			end
			local mid = (l.Z + r.Z) / 2
			local cost = abs(h - want) / tall * 3 - k * 0.9 + abs(l.Z - r.Z) / q * 1.2
			for _, u in { { -0.29, 0 }, { 0.29, 0 }, { -0.17, 0.13 }, { 0.17, 0.13 }, { -0.17, -0.12 }, { 0.17, -0.12 }, { -0.06, 0 }, { 0.06, 0 } } do
				local a, n = ray(cx + u[1] * q, h + u[2] * q)
				if a and n then
					local d = (a.Z - mid) / q
					cost += (if d > 0 then d * 1.8 else max(0, -d - 0.08)) * 0.7 + (1 - max(0, n.Z)) * 0.1
				else
					cost += 0.45
				end
			end
			local m = ray(cx, h - 0.29 * q)
			cost += if mask == "mask" then 0 elseif not m then 0.9 elseif person then min(0.8, abs(m.Z - mid) / q) else 0
			if cost < least then
				least, y, z, near = cost, h, q, mid
			end
		end
	end
	local ex = 0.17 * z
	local l, r = spot(ray, cx - ex, y, 0.12 * z, 0.11 * z, near, 0.3 * z), spot(ray, cx + ex, y, 0.12 * z, 0.11 * z, near, 0.3 * z)
	-- глаза на одной глубине и с зеркальным наклоном: половины модели чуть разные
	local deep = max((l.at.Z + r.at.Z) / 2, max(l.at.Z, r.at.Z) - 0.03 * z)
	local yaw, pitch = (r.yaw - l.yaw) / 2, (l.pitch + r.pitch) / 2
	local eyes: { Spot }, brows: { Spot } = {}, {}
	for i, d in { -1, 1 } do
		eyes[i] = { at = V(cx + d * ex, y, deep), yaw = d * yaw, pitch = pitch }
		local b = spot(ray, cx + d * ex, y + 0.17 * z, 0.1 * z, 0.04 * z, deep, 0.22 * z)
		brows[i] = { at = V(b.at.X, b.at.Y, max(b.at.Z, deep - 0.02 * z)), yaw = d * yaw, pitch = pitch }
	end
	-- рот: у человека под глазами, у зверя — на морде, под самым выступом
	local my, mk = y - 0.3 * z, 1
	if kind == "beast" or kind == "winged" then
		local out, at = -math.huge, my
		for j = 0, 14 do
			local q = chin + (y - chin) * (0.12 + j / 14 * 0.7)
			local a = ray(cx, q)
			if a and a.Z > out + 0.01 * z then
				out, at = a.Z, q
			end
		end
		if out > deep + 0.1 * z then
			my, mk = chin + (at - chin) * 0.62, 0.8
		end
	end
	my = max(my, chin + 0.07 * z)
	local a = ray(cx, my)
	local mouth = spot(ray, cx, my, 0.13 * z * mk, 0.05 * z, if a then a.Z else deep, 0.2 * z)
	mouth.yaw = 0
	return { s = z, half = ex, eyes = eyes, brows = brows, mouth = mouth, mk = mk }
end

-- Части зовутся по-своему: левая рука модели (-X при лице в -Z) — это сторона R чертежа, поэтому сторону берём по месту.
local function pair(parts: { [string]: Part }, stem: string): { [string]: string }
	local out: { [string]: string } = {}
	for _, tag in { "L", "R" } do
		local p = parts[stem .. tag]
		if p then
			local other = parts[stem .. (if tag == "L" then "R" else "L")]
			out[if p.at.X < (if other then other.at.X else 0) then "L" else "R"] = stem .. tag
		end
	end
	return out
end

-- Предмет в осях тела бойца: лицо ищем тем же поиском, заодно обхват на двух высотах — лоб и шея под ртом.
local function dress(p: Part, seat: Fit.Seat): (Look?, { [string]: Hoop })
	local out: { [string]: Hoop } = {}
	local cast, inv, k = p.cast, seat.cf:Inverse(), seat.size / p.size
	local w, h, d = seat.wide, seat.high, seat.deep
	local mid = V(0, h / 2, 0)
	local own: Part = { at = mid, size = V(w, h, d), cast = if cast then function(from: Vector3, way: Vector3): (Vector3?, Vector3?)
		local a, n = cast((inv * (from + mid)) / k, (inv.Rotation * way) / k)
		if a and n then
			return seat.cf * (a * k) - mid, (seat.cf.Rotation * (n / k)).Unit
		end
		return nil, nil
	end else nil }
	local look = face(own, "thing")
	local eye, low, s = (seat.eyes[1].at.Y + seat.eyes[2].at.Y) / 2, seat.mouth.at.Y, seat.s
	if look then
		eye, low, s = look.eyes[1].at.Y, look.mouth.at.Y, look.s
	end
	for name, hoop in { band = { eye + 0.36 * s, 1 / 0.515 }, scarf = { low - 0.26 * s, 1 / 0.5 } } :: { [string]: { number } } do
		local y = clamp(hoop[1], h * 0.12, h * 0.94)
		-- тело бывает кривым (банан), поэтому обходим весь срез
		local xl: number, xr: number, zb: number, zf: number = w, -w, d, -d
		for i = -10, 10 do
			local at = i / 20 * w * 1.1
			local f, b = shoot(own, V(at, y, 2 * d), V(0, 0, -4 * d)), shoot(own, V(at, y, -2 * d), V(0, 0, 4 * d))
			if f and b then
				xl, xr, zb, zf = min(xl, at), max(xr, at), min(zb, b.Z), max(zf, f.Z)
			end
		end
		if xr < xl then
			xl, xr, zb, zf = -w / 2, w / 2, -d / 2, d / 2
		end
		local x, z = ((xr :: number) + (xl :: number)) / 2, ((zf :: number) + (zb :: number)) / 2
		out[name] = { at = V(x, y, z), k = V(max(0.2, (xr :: number) - x) * hoop[2], s, max(0.2, (zf :: number) - z) * hoop[2] * 1.06) }
	end
	return look, out
end

function Doll.measure(raw: { [string]: Part }, kind: string, way: string?, mask: string?): Seat?
	local body = raw.body
	if not body then
		return nil
	end
	if kind == "thing" then
		local fit = if body.cast then Fit.find(body.cast, body.size) else Fit.guess(body.size)
		local look, hoops = dress(body, fit)
		return { kind = kind, family = "thing", fit = fit, hoops = hoops, face = look, parts = raw, hip = 0.5, neck = Vector3.zero, arms = {}, splay = {}, legs = {}, wings = {}, wheels = {}, top = Vector3.zero, brim = 1, front = 0, height = 0, width = 0 }
	end
	-- в оси игры: пол на нуле, середина тела на нуле, рост — как у бойцов набора
	local lo: Vector3, hi: Vector3 = V(1, 1, 1) * 1e6, V(1, 1, 1) * -1e6
	for _, p in raw do
		lo = lo:Min(p.at - p.size / 2) :: Vector3
		hi = hi:Max(p.at + p.size / 2) :: Vector3
	end
	local size = hi - lo
	local lim = TALL[kind] or TALL.person
	local broad = if kind == "winged" then size.X elseif kind == "person" then body.size.X * 1.45 else body.size.X * 1.15
	local k = min(lim[1] / size.Y, lim[2] / broad)
	if kind == "beast" or kind == "car" then
		k = min(k, 2.9 / size.Z)
	end
	local parts: { [string]: Part } = {}
	for name, p in raw do
		local d = (p.at - V(body.at.X, lo.Y, body.at.Z)) * k
		local cast = p.cast
		parts[name] = {
			at = V(-d.X, d.Y, -d.Z), size = p.size * k,
			cast = if cast then function(from: Vector3, to: Vector3): (Vector3?, Vector3?)
				local a, n = cast(V(-from.X, from.Y, -from.Z) / k, V(-to.X, to.Y, -to.Z) / k)
				if a and n then
					return V(-a.X, a.Y, -a.Z) * k, V(-n.X, n.Y, -n.Z)
				end
				return nil, nil
			end else nil,
		}
	end
	local T = parts.body
	local td = dots(T, 13)
	local roof = T.at.Y + T.size.Y / 2
	local seat: Seat = {
		kind = kind, family = if kind == "winged" and way == "flyer" then "bird" else Doll.kinds[kind] or "biped", parts = parts, hip = T.at.Y - T.size.Y / 2, neck = V(0, roof, 0),
		arms = {}, splay = {}, legs = {}, wings = {}, wheels = {}, top = V(0, size.Y * k, 0), brim = 1, front = T.size.Z / 2, height = size.Y * k, width = T.size.X,
	}

	-- ноги: палка от бедра до подошвы
	local hips, n = 0, 0
	for _, q in { "", "F", "B" } do
		for side, name in pair(parts, "leg" .. q) do
			local p = parts[name]
			local d = dots(p, 9)
			local a, b = far(d, Vector3.yAxis, 0.2), far(d, -Vector3.yAxis, 0.2)
			local floor, head = p.at.Y - p.size.Y / 2, p.at.Y + p.size.Y / 2
			local stiff = q == "" and head > T.at.Y + T.size.Y * 0.12 -- выше середины тела: в части ещё и рука
			-- сустав внутри тела: ниже верха ноги, но не ниже низа тела
			local y = if stiff then T.at.Y - T.size.Y * 0.2 else max(head - min(p.size.X, p.size.Z) * 0.35, min(head, T.at.Y - T.size.Y * 0.42))
			seat.legs[q .. side] = { part = name, hip = V(if stiff then b.X else a.X, y, if stiff then b.Z else a.Z), sole = V(b.X, floor, b.Z), toe = p.at.Z + p.size.Z / 2 - b.Z, heel = b.Z - p.at.Z + p.size.Z / 2, stiff = stiff }
			hips += y
			n += 1
		end
	end
	if n > 0 then
		seat.hip = clamp(hips / n, 0.12, T.at.Y + T.size.Y * 0.1)
	end

	-- руки и насколько их отвести, чтобы не входили в тело
	local ups, lows = pair(parts, "arm"), pair(parts, "fore")
	for _, side in { "L", "R" } do
		local d = if side == "R" then 1 else -1
		local a = arm(parts, ups[side], lows[side], d, T)
		if #a > 0 then
			seat.arms[side] = a
			local s = a[1].joint
			local long, r = 0, 0
			for _, x in a do
				long += (x.tip - x.joint).Magnitude
				r = max(r, x.r)
			end
			local edge = 0
			for _, q in td do
				if q.p.Y < s.Y - long * 0.35 and q.p.Y > s.Y - long * 1.05 and abs(q.p.Z - s.Z) < q.r + r * 0.6 then -- плащ за спиной не мешает
					edge = max(edge, q.p.X * d)
				end
			end
			seat.splay[side] = math.asin(clamp((edge + r * 0.75 - s.X * d) / max(long * 0.8, 0.05), 0.06, 0.55))
			seat.width = max(seat.width, 2 * (s.X * d + r + 0.12))
		end
	end

	-- шея: где середина верха тела встречает низ головы
	local H = parts.head
	if H then
		if kind == "beast" then -- у зверя голова спереди: шея там, где коробки сошлись
			local z = clamp(T.at.Z + T.size.Z / 2, H.at.Z - H.size.Z / 2, H.at.Z) - 0.05
			seat.neck = V(H.at.X, clamp(H.at.Y - H.size.Y * 0.2, T.at.Y - T.size.Y * 0.2, roof), z)
		else
			local top = far(td, Vector3.yAxis, 0.08)
			local under = shoot(H, V(top.X, H.at.Y - H.size.Y, top.Z), V(0, 2 * H.size.Y, 0))
			local y = if under then under.Y else H.at.Y - H.size.Y / 2
			seat.neck = V((H.at.X + top.X) / 2, clamp((y + roof) / 2, H.at.Y - H.size.Y / 2, H.at.Y), clamp(top.Z, H.at.Z - H.size.Z * 0.3, H.at.Z + H.size.Z * 0.2))
		end
		local up = shoot(H, V(H.at.X, H.at.Y + H.size.Y, H.at.Z), V(0, -2 * H.size.Y, 0))
		seat.top = if up then up else H.at + V(0, H.size.Y / 2, 0)
		seat.brim = clamp(H.size.X / 0.95, 0.5, 1.5)
	end
	if mask ~= "own" then
		seat.face = face(H or T, if H then kind else "car", mask)
	end

	for side, name in pair(parts, "wing") do
		local d = if side == "R" then 1 else -1
		local list = dots(parts[name], 11)
		local root = far(list, V(-d, -0.25, 0), 0.08)
		seat.wings[side] = { part = name, root = V(d * min(root.X * d, max(T.size.X * 0.35, 0.05)), root.Y, root.Z), tip = far(list, V(d, 0.2, 0), 0.05) }
	end
	local tail = parts.tail
	if tail then -- корень там, где хвост ближе всего к телу, конец — где дальше
		local s = tail.size
		local root, tip, least, most = tail.at, tail.at, math.huge, 0
		for i = -4, 4 do
			for j = -4, 4 do
				local y, z = tail.at.Y + i / 9 * s.Y * 0.98, tail.at.Z + j / 9 * s.Z * 0.98
				local a = shoot(tail, V(tail.at.X + s.X, y, z), V(-2 * s.X, 0, 0))
				if a then
					local b = shoot(tail, V(tail.at.X - s.X, y, z), V(2 * s.X, 0, 0))
					local c = if b then (a + b) / 2 else a
					local d = ((c - T.at) / T.size).Magnitude
					if d < least then
						least, root = d, c
					end
					if d > most then
						most, tip = d, c
					end
				end
			end
		end
		seat.tail = { root = root, tip = tip }
	end
	for _, q in { "FL", "FR", "BL", "BR" } do
		if parts["wheel" .. q] then
			table.insert(seat.wheels, "wheel" .. q)
		end
	end
	local f = shoot(T, V(0, T.at.Y, T.at.Z + T.size.Z), V(0, 0, -2 * T.size.Z))
	seat.front = if f then f.Z else T.size.Z / 2
	return seat
end

-- Деталь куклы: её середина и поворот в осях узла.
local function put(B: Build.Builder, S: Seat, node: string, name: string, origin: Vector3, turn: CFrame?)
	local p, R = S.parts[name], B.R
	local clear = if R.ghost then min(0.9, (B.f.clear or 0.75) + 0.13) else 0
	table.insert(R.pieces, {
		node = R.index[node], part = name, dream = B.f.dream, cf = (turn or CFrame.identity) * CFrame.new(p.at - origin) * HALF, size = p.size,
		color = Color3.new(1, 1, 1), mat = "SmoothPlastic", refl = 0, trans = clear, shape = "mesh",
	})
end

-- Лицо набора: детали f_<лицо>_… на своих местах. Узлы глаз, зрачков, бровей и рта — от parent, origin — его место в кукле.
function Doll.mask(B: Build.Builder, parent: string, name: string, L: Look, origin: Vector3)
	local R = B.R
	local pre = "f_" .. name .. "_"
	local seats: any = (Kit[pre .. "eyeR"] or {}).seat or {}
	local function node(what: string, x: Spot, dx: number, dy: number, turn: number, k: number)
		Build.node(B, what, parent, CFrame.new(x.at - origin) * CFrame.Angles(0, x.yaw, 0) * CFrame.Angles(x.pitch, 0, 0) * CFrame.new(dx * k, dy * k, 0) * CFrame.Angles(0, 0, -rad(turn)), k)
	end
	local function piece(what: string, part: string, tag: string)
		for _, tail in { "_glow", "" } do
			if Kit[pre .. part .. tail] then
				Build.one(B, R.index[what], pre .. part .. tail, "w", { tag = tag } :: any, nil)
			end
		end
		return Kit[pre .. part] ~= nil
	end
	for i, tag in { "L", "R" } do
		local x = L.half / L.s * (if i == 1 then -1 else 1)
		-- места в наборе даны от середины между глаз, а узел уже стоит на глазу
		for _, what in { "eye", "pupil", "brow" } do
			local s = seats[what .. tag] or { x, 0, 0 }
			node(what .. tag, if what == "brow" then L.brows[i] else L.eyes[i], s[1] - x, s[2] - (if what == "brow" then 0.17 else 0), s[3], L.s)
			piece(what .. tag, what .. tag, if what == "brow" then "eye" else "open")
		end
		piece("eye" .. tag, "shut" .. tag, "shut")
	end
	local m = seats.mouth or { 0, -0.3, 0 }
	node("mouth", L.mouth, m[1], if L.mk == 1 then (m[2] + 0.3) * 0.8 else 0, 0, L.s * L.mk)
	for _, key in { "calm", "hit", "win", "fear" } do
		if piece("mouth", "mouth_" .. key, "mouth:" .. key) then
			R.mouths[key] = true
		end
	end
	if Kit[pre .. "drop"] then
		local s = seats.drop
		node("drop", L.eyes[2], s[1] - L.half / L.s, s[2], s[3], L.s)
		piece("drop", "drop", "eye")
	end
	R.flat, R.mood = true, "calm" -- нрав уже в самом лице
end

-- Руки, ноги и украшение предмета по повадке; из двух выбирает ключ модели.
local SET: { [string]: { { string } } } = {
	brute = { { "brawn", "glove" }, { "boots", "hoof" }, { "horns", "patch" } }, acrobat = { { "noodle", "glove" }, { "sneaker" }, { "band", "bow" } },
	ninja = { { "claw", "noodle" }, { "sneaker", "paws" }, { "band", "scarf" } }, boxer = { { "glove" }, { "sneaker", "boots" }, { "band", "patch" } },
	rubber = { { "noodle" }, { "slipper", "sneaker" }, { "bow", "patch" } }, machine = { { "robo" }, { "robofoot" }, { "antenna" } },
	guard = { { "brawn", "robo" }, { "boots" }, { "cape", "band" } }, royal = { { "noodle", "glove" }, { "boots", "slipper" }, { "crown", "cape" } },
	spooky = { { "bony", "claw" }, { "bonefoot", "paws" }, { "horns", "scarf" } }, mage = { { "claw", "leaf" }, { "slipper", "bird" }, { "wizard", "halo" } },
	cute = { { "noodle", "leaf" }, { "slipper", "sneaker" }, { "bow", "halo" } }, goof = { { "noodle", "wing" }, { "bird", "slipper" }, { "patch", "antenna" } },
	coward = { { "noodle", "leaf" }, { "slipper", "sneaker" }, { "patch", "scarf" } }, prowl = { { "claw" }, { "paws", "hoof" }, { "horns", "scarf" } },
	flyer = { { "wing" }, { "bird" }, { "halo", "band" } },
}
-- Число из ключа: одному бойцу всегда одни и те же детали и краски.
local function sum(key: string): number
	local n = 0
	for i = 1, #key do
		n = (n * 31 + key:byte(i)) % 65521
	end
	return n
end
-- Цвет слепленного тела узнать нельзя, поэтому краски такие, что идут к любому: тёмные рукава и штанины, светлые кисти, один яркий цвет на обуви и украшении.
-- Назвал игрок цвет сам (f.painted) — руки и ноги в нём, обувь того же цвета темнее.
local DARK, PALE = "#2f2a36", "#fbf1dc"
local BRIGHT = { "#e8432f", "#ffb52e", "#2f8fe0", "#3fae4c" } -- в словах яркого не нашлось
local function palette(f: any): { limb: string, hand: string, foot: string }
	local named = f.painted and f.colors and f.colors[1]
	if named then
		local c = Color3.fromHex(named)
		local h, s, v = c:ToHSV()
		return { limb = named, hand = PALE, foot = "#" .. Color3.fromHSV(h, s, if v > 0.35 then v * 0.68 else v + 0.3):ToHex() }
	end
	local best, most = nil :: string?, 0.3
	for _, hex in f.colors or {} do
		local h, s, v = Color3.fromHex(hex):ToHSV()
		if s * v > most then
			most, best = s * v, "#" .. Color3.fromHSV(h, clamp(s * 1.15, 0.62, 0.86), max(v, 0.86)):ToHex()
		end
	end
	return { limb = DARK, hand = PALE, foot = best or BRIGHT[sum(f.dream or "") % #BRIGHT + 1] }
end
-- Деталь набора: основа, _2 — кисть, обувь или украшение, _own — свои цвета.
local function set(B: Build.Builder, node: string, name: string, left: boolean, k: any, main: string, second: string)
	for tail, slot in { [""] = main, _2 = second, _own = "w" } :: { [string]: string } do
		local part = name .. tail .. (if left then "_l" else "")
		if Kit[part] then
			Build.one(B, B.R.index[node], part, slot, { k = k } :: any, nil)
		end
	end
end
function Doll.parts(way: string?, key: string): { string }
	local n, out = sum(key), {}
	for i, list in SET[way or ""] or SET.goof do
		out[i] = list[bit32.rshift(n, i) % #list + 1]
	end
	return out
end

-- Предмет: слепленное тело на ногах и с руками набора.
local function thing(B: Build.Builder, S: Seat, seat: Fit.Seat)
	local f, R = B.f, B.R
	local pick, tone = Doll.parts(f.way, f.dream or ""), palette(f)
	local legs = f.way ~= "mage" and not f.fly
	local lift = if legs then 0.5 else 0.55
	Build.node(B, "hip", "root", V(0, lift, 0))
	Build.node(B, "torso", "hip", CFrame.identity)
	local clear = if R.ghost then min(0.9, (f.clear or 0.75) + 0.13) else 0
	table.insert(R.pieces, { node = R.index.torso, part = "body", dream = f.dream, cf = seat.cf, size = seat.size, color = Color3.new(1, 1, 1), mat = "SmoothPlastic", refl = 0, trans = clear, shape = "mesh" })

	local k = clamp(0.66 + seat.high * 0.17, 0.82, 1.05)
	local arm = "s_" .. pick[1] .. "_"
	local long: { number } = (Kit[arm .. "arm"] or Kit[arm .. "arm_own"] or {}).long or { 0.36, 0.36 }
	for i, side in { "L", "R" } do
		Build.node(B, "arm" .. side, "torso", seat.arms[i], k)
		Build.node(B, "fore" .. side, "arm" .. side, V(0, -long[1], 0))
		Build.node(B, "hand" .. side, "fore" .. side, V(0, -long[2], 0))
		for _, x in { "arm", "fore", "hand" } do
			set(B, x .. side, arm .. x, i == 1, 1, tone.limb, tone.hand)
		end
	end
	Build.hands(B)
	local leg = "s_" .. pick[2] .. "_"
	if legs then
		local kl = clamp(0.55 + seat.wide * 0.3, 0.72, 1)
		local sole = 0.125 * kl
		local y = max(seat.legs[1], seat.legs[2])
		local a = (lift + y - sole) / 2 * 1.02
		for i, side in { "L", "R" } do
			local x = seat.foot.X + (if i == 2 then 1 else -1) * seat.step
			Build.leg(B, side, "hip", V(x, y, seat.foot.Z), a, a, 1, V(x + (if i == 2 then 0.03 else -0.03), sole, seat.foot.Z + 0.02))
			set(B, "leg" .. side, leg .. "leg", i == 1, V(kl, a / 0.3, kl), tone.limb, tone.foot)
			set(B, "shin" .. side, leg .. "shin", i == 1, V(kl, a / 0.3, kl), tone.limb, tone.foot)
			set(B, "foot" .. side, leg .. "foot", i == 1, kl, tone.limb, tone.foot)
			Build.mount(B, "foot" .. side, "foot" .. side, Vector3.zero)
		end
	end

	local half = (seat.eyes[2].at.X - seat.eyes[1].at.X) / 2
	local at: Look = S.face or { s = half / 0.17, half = half, eyes = seat.eyes, brows = seat.brows, mouth = seat.mouth, mk = 1 }
	local eyes, mouth, s = at.eyes, at.mouth, at.s
	if f.face ~= "own" then
		Doll.mask(B, "torso", (f.face or "cheeky") :: string, at, Vector3.zero)
	end
	Build.mount(B, "top", "torso", seat.top, seat.brim)
	Build.mount(B, "face", "torso", (eyes[1].at + eyes[2].at) / 2 - V(0, 0.06 * s, 0), s)
	Build.mount(B, "earR", "torso", seat.ears[2])
	Build.mount(B, "earL", "torso", CFrame.new(seat.ears[1]) * CFrame.Angles(0, math.pi, 0))
	Build.mount(B, "back", "torso", seat.back)
	Build.mount(B, "chest", "torso", seat.chest)
	Build.mount(B, "neck", "torso", V(0, seat.high * 0.9, 0))
	Build.mount(B, "waist", "hip", Vector3.zero)
	Build.mount(B, "tail", "torso", V(0, seat.high * 0.2, seat.back.Z))
	Build.mount(B, "shoulderL", "armL", Vector3.zero)
	Build.mount(B, "shoulderR", "armR", Vector3.zero)
	R.mounts.body = { node = R.index.torso, cf = CFrame.new(0, seat.high / 2, 0), k = V(seat.wide, seat.high, seat.deep) * 1.06 }

	-- украшение: кольца растянуты по телу, остальное стоит на своей точке
	local extra = pick[3]
	local hoop = S.hoops and S.hoops[extra]
	local place: CFrame, big: any = CFrame.new(seat.top * V(0.4, 1, 1)), clamp(seat.brim, 0.55, 1.3)
	if hoop then
		place, big = CFrame.new(hoop.at), hoop.k
	elseif extra == "cape" then
		local high = seat.high * 0.88
		place, big = CFrame.new(0, high, seat.back.Z - 0.02), V(clamp(seat.wide / 0.9, 0.6, 1.6), high * 0.95, 1)
	elseif extra == "bow" then
		place, big = CFrame.new(mouth.at - V(0, 0.3 * s, 0)) * CFrame.Angles(mouth.pitch, 0, 0), s
	elseif extra == "patch" then
		local up = eyes[2].at.Y + 0.42 * s < seat.high * 0.92 -- на лоб; лба нет — на щёку
		place, big = CFrame.new(eyes[2].at + V(0.1 * s, (if up then 0.4 else -0.22) * s, 0)) * CFrame.Angles(0, eyes[2].yaw, 0) * CFrame.Angles(eyes[2].pitch, 0, 0), s * 0.8
	end
	Build.node(B, "extra", "torso", place)
	set(B, "extra", "s_" .. extra, false, big, tone.limb, tone.foot)

	R.dream, R.height, R.width = f.dream, lift + max(seat.high, seat.top.Y), max(seat.wide, seat.arms[2].X - seat.arms[1].X)
	R.doll = { kind = S.kind, way = f.way, face = f.face, power = f.trick, arm = (long[1] + long[2]) * k, leg = lift, k = 1 }
end

function Doll.build(B: Build.Builder)
	local f, R = B.f, B.R
	local S = Doll.seats[f.dream or ""]
	local look: any = {}
	B.look, R.look = look, look
	if S.fit then
		thing(B, S, S.fit)
		return
	end
	local T = S.parts.body
	local hip = V(0, S.hip, 0)
	Build.node(B, "hip", "root", hip)
	Build.node(B, "torso", "hip", CFrame.identity)
	put(B, S, "torso", "body", hip)

	local H = S.parts.head
	local parent, origin = "torso", hip
	if H then
		if S.family == "biped" then
			Build.node(B, "head", "torso", S.neck - hip)
		else
			Build.node(B, "neck", "torso", S.neck - hip)
			Build.node(B, "head", "neck", CFrame.identity)
		end
		put(B, S, "head", "head", S.neck)
		parent, origin = "head", S.neck
	end

	local long = 0
	for _, side in { "L", "R" } do
		local a = S.arms[side]
		if a then
			local up, low = a[1], a[2]
			Build.node(B, "arm" .. side, "torso", CFrame.new(up.joint - hip) * CFrame.Angles(0, 0, (if side == "R" then 1 else -1) * S.splay[side]))
			put(B, S, "arm" .. side, up.part, up.joint, up.turn)
			local one = (up.tip - up.joint).Magnitude
			local two = one * 0.45
			if low then
				-- части заходят друг в друга, чтобы в локте не было щели
				Build.node(B, "fore" .. side, "arm" .. side, V(0, min(low.r, up.r) * 0.3 - one, 0))
				put(B, S, "fore" .. side, low.part, low.joint, low.turn)
				two = (low.tip - low.joint).Magnitude
			else
				Build.node(B, "fore" .. side, "arm" .. side, V(0, -one * 0.55, 0))
				one *= 0.55
			end
			Build.node(B, "hand" .. side, "fore" .. side, V(0, -max(0.05, two - (if low then low.r else up.r) * 0.8), 0))
			long = max(long, one + two)
		end
	end
	if S.arms.L and S.arms.R then
		Build.hands(B)
	end

	local legs = 0
	for _, tag in { "L", "R", "FL", "FR", "BL", "BR" } do
		local l = S.legs[tag]
		if l then
			local len = (l.hip - l.sole).Magnitude
			Build.leg(B, tag, "hip", l.hip - hip, len, 0, 1, l.sole)
			local leg = R.legs[#R.legs]
			-- узел смотрит вдоль палки бедро — подошва, а сетка стоит как слеплена: разница — её родной наклон
			local up = (l.hip - l.sole).Unit
			leg.solid = { toe = l.toe, heel = l.heel, stiff = l.stiff, up = up }
			local z = (Vector3.zAxis - up * up.Z).Unit
			put(B, S, "leg" .. tag, l.part, l.hip, CFrame.fromMatrix(Vector3.zero, up:Cross(z), up, z):Inverse())
			legs = max(legs, len)
		end
	end

	for _, side in { "L", "R" } do
		local w = S.wings[side]
		if w then
			Build.node(B, "wing" .. side, "torso", w.root - hip)
			put(B, S, "wing" .. side, w.part, w.root)
			Build.node(B, "tip" .. side, "wing" .. side, w.tip - w.root)
		end
	end
	local tail = S.tail
	if tail then
		Build.node(B, "tail1", "torso", tail.root - hip)
		put(B, S, "tail1", "tail", tail.root)
	end
	for _, name in S.wheels do
		local at = S.parts[name].at
		Build.node(B, "wheel", "hip", at - hip)
		put(B, S, "wheel", name, at)
	end

	local at, mask = S.face, (f.face or "hero") :: string
	if at and mask ~= "own" then
		Doll.mask(B, parent, mask, at, origin)
	end

	-- точки крепления: вещей на кукле нет, но эффекты и удары спрашивают их
	local top, mid = S.top - origin, T.at - hip
	Build.mount(B, "top", parent, top, S.brim)
	Build.mount(B, "face", parent, if at then at.mouth.at + V(0, 0.15 * at.s, 0) - origin else V(top.X, top.Y * 0.5, S.front), S.brim)
	local ear = (if H then H else T).size.X / 2
	Build.mount(B, "earR", parent, V(ear, top.Y * 0.5, 0))
	Build.mount(B, "earL", parent, CFrame.new(-ear, top.Y * 0.5, 0) * CFrame.Angles(0, math.pi, 0))
	Build.mount(B, "back", "torso", V(0, mid.Y + T.size.Y * 0.2, -T.size.Z / 2))
	Build.mount(B, "chest", "torso", V(0, mid.Y + T.size.Y * 0.12, S.front))
	Build.mount(B, "neck", "torso", S.neck - hip)
	Build.mount(B, "waist", "hip", Vector3.zero)
	Build.mount(B, "tail", "torso", if tail then tail.root - hip else V(0, 0, -T.size.Z / 2))
	R.mounts.body = { node = R.index.torso, cf = CFrame.new(mid), k = T.size * 1.06 }
	for i, side in { "L", "R" } do
		local n = R.index["arm" .. side]
		Build.mount(B, "shoulder" .. side, if n then "arm" .. side else "torso", if n then Vector3.zero else V((if i == 2 then 1 else -1) * T.size.X * 0.5, mid.Y + T.size.Y * 0.3, 0))
		if R.index["foot" .. side] then
			Build.mount(B, "foot" .. side, "foot" .. side, Vector3.zero)
		end
	end
	R.dream, R.height, R.width = f.dream, S.height, S.width
	R.doll = { kind = S.kind, way = f.way, face = f.face, power = f.trick, arm = long, leg = legs, k = if legs > 0 then clamp(legs / 0.8, 0.45, 1.3) else 1 }
end

return Doll
