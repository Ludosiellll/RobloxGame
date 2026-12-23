--!strict
-- Математика движений моржа: распаковка клипов, поза по времени, смешивание, подгонка удара ко времени, оси импорта.
-- Всё в осях файла: x — влево от моржа, y — вверх, z — вперёд; в покое у всех костей нулевой поворот.
-- Кватернионы — x, y, z, w подряд в плоских массивах: так на каждый кадр не создаётся ни одной таблицы.

export type Track = { at: { number }, v: { number } } -- кадры ключей и по 4 (поворот) или 3 (сдвиг) числа на ключ
export type Clip = {
	name: string,
	seconds: number,
	frames: number,
	loop: boolean,
	speed: number, -- скорость земли под ногами, стадов файла в секунду
	hit: number?,
	hold: { number }?, -- замирание перед ударом: его можно растянуть
	part: { number }?, -- повторяемая середина: вход, круг, выход
	phases: { { name: string, at: number } },
	rot: { Track | false },
	pos: { Track | false },
}
export type Point = { bone: string, at: { number } }
export type Set = {
	fps: number,
	height: number,
	count: number,
	bones: { string },
	index: { [string]: number },
	parents: { number }, -- 0 — без родителя; родитель всегда стоит раньше
	rest: { number },
	points: { [string]: Point },
	clips: { [string]: Clip },
}
export type Pose = { q: { number }, t: { number } }
export type Timing = { start: number, hit: number?, finish: number?, loop: boolean? }
-- Отрезки «настоящее время → время клипа». Между from и till идёт круг (a, b) со скоростью rate.
export type Plan = { real: { number }, clip: { number }, ends: number, around: { from: number, till: number, a: number, b: number, rate: number }? }
export type Fit = { q: { number }, scale: number, x: number, y: number, z: number, error: number }

local ClipMath = {}

local sqrt, abs, sin, cos, min, max, floor = math.sqrt, math.abs, math.sin, math.cos, math.min, math.max, math.floor

local function clamp(v: number, a: number, b: number): number
	return max(a, min(b, v))
end

function ClipMath.smooth(a: number, b: number, v: number): number
	local k = clamp((v - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

----------------------------------------------------------------------- распаковка

local SIX: { [number]: number } = {}
do
	local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		SIX[string.byte(letters, i)] = i - 1
	end
	SIX[61] = 0
end

function ClipMath.base64(text: string): buffer
	local pad = if text:sub(-2) == "==" then 2 elseif text:sub(-1) == "=" then 1 else 0
	local out = buffer.create(#text // 4 * 3)
	local at = 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = SIX[a] * 262144 + SIX[b] * 4096 + SIX[c] * 64 + SIX[d]
		buffer.writeu8(out, at, n // 65536)
		buffer.writeu8(out, at + 1, n // 256 % 256)
		buffer.writeu8(out, at + 2, n % 256)
		at += 3
	end
	if pad == 0 then
		return out
	end
	local cut = buffer.create(at - pad)
	buffer.copy(cut, 0, out, 0, at - pad)
	return cut
end

-- Кватернион из 6 байт: номер самой большой части и три остальные по 15 бит.
local function readTurn(b: buffer, at: number, v: { number })
	local p, q, r = buffer.readu16(b, at), buffer.readu16(b, at + 2), buffer.readu16(b, at + 4)
	local big = p // 32768 * 2 + q // 32768 + 1
	local k = 1 / 32767 * sqrt(2)
	local s = 1 / sqrt(2)
	local x, y, z = p % 32768 * k - s, q % 32768 * k - s, r % 32768 * k - s
	local w = sqrt(max(0, 1 - x * x - y * y - z * z))
	local n = #v
	local small = 0
	for i = 1, 4 do
		if i == big then
			v[n + i] = w
		else
			small += 1
			v[n + i] = if small == 1 then x elseif small == 2 then y else z
		end
	end
end

local function decode(name: string, raw: any, count: number): Clip
	local b = ClipMath.base64(raw.data)
	local frames, wide, size = buffer.readu16(b, 0), buffer.readu8(b, 2) == 1, buffer.readf32(b, 3)
	local head, at = 7, 7 + count * 4
	local rot: { Track | false }, pos: { Track | false } = table.create(count, false), table.create(count, false)
	for bone = 1, count do
		for kind = 1, 2 do
			local n = buffer.readu16(b, head)
			head += 2
			if n > 0 then
				local track: Track = { at = table.create(n, 0), v = {} }
				for i = 1, n do
					track.at[i] = if wide then buffer.readu16(b, at) else buffer.readu8(b, at)
					at += if wide then 2 else 1
				end
				for _ = 1, n do
					if kind == 1 then
						readTurn(b, at, track.v)
					else
						for c = 0, 4, 2 do
							table.insert(track.v, buffer.readi16(b, at + c) / 32767 * size)
						end
					end
					at += 6
				end
				(if kind == 1 then rot else pos)[bone] = track
			end
		end
	end
	return {
		name = name,
		seconds = raw.seconds,
		frames = frames,
		loop = raw.loop == true,
		speed = raw.speed or 0,
		hit = raw.hit,
		hold = raw.hold,
		part = raw.part,
		phases = raw.phases or {},
		rot = rot,
		pos = pos,
	}
end

-- raw — то, что вернул модуль WalrusClips.
function ClipMath.load(raw: any): Set
	local index: { [string]: number } = {}
	for i, name in raw.bones do
		index[name] = i
	end
	local set: Set = {
		fps = raw.fps,
		height = raw.height,
		count = #raw.bones,
		bones = raw.bones,
		index = index,
		parents = raw.parents,
		rest = raw.rest,
		points = raw.points or {},
		clips = {},
	}
	for name, clip in raw.clips do
		set.clips[name] = decode(name, clip, set.count)
	end
	return set
end

----------------------------------------------------------------------- поза

function ClipMath.pose(count: number): Pose
	local p: Pose = { q = table.create(count * 4, 0), t = table.create(count * 3, 0) }
	for i = 4, count * 4, 4 do
		p.q[i] = 1
	end
	return p
end

function ClipMath.copy(from: Pose, to: Pose)
	table.move(from.q, 1, #from.q, 1, to.q)
	table.move(from.t, 1, #from.t, 1, to.t)
end

local function find(at: { number }, f: number): number
	local lo, hi = 1, #at
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if at[mid] <= f then
			lo = mid
		else
			hi = mid
		end
	end
	return lo
end

-- Поза клипа в момент time (секунды клипа). Цикл заворачивается сам.
function ClipMath.sample(set: Set, clip: Clip, time: number, out: Pose)
	local f = time * set.fps
	f = if clip.loop then f % clip.frames else clamp(f, 0, clip.frames)
	local q, t = out.q, out.t
	for bone = 1, set.count do
		local o = bone * 4 - 3
		local track = clip.rot[bone]
		if not track then
			q[o], q[o + 1], q[o + 2], q[o + 3] = 0, 0, 0, 1
		else
			local at, v = track.at, track.v
			local i = find(at, f)
			local a = i * 4 - 3
			if #at == 1 then
				q[o], q[o + 1], q[o + 2], q[o + 3] = v[a], v[a + 1], v[a + 2], v[a + 3]
			else
				local k = clamp((f - at[i]) / (at[i + 1] - at[i]), 0, 1)
				local ax, ay, az, aw = v[a], v[a + 1], v[a + 2], v[a + 3]
				local bx, by, bz, bw = v[a + 4], v[a + 5], v[a + 6], v[a + 7]
				local s = if ax * bx + ay * by + az * bz + aw * bw < 0 then -k else k
				local j = 1 - k
				local x, y, z, w = ax * j + bx * s, ay * j + by * s, az * j + bz * s, aw * j + bw * s
				local n = 1 / sqrt(x * x + y * y + z * z + w * w)
				q[o], q[o + 1], q[o + 2], q[o + 3] = x * n, y * n, z * n, w * n
			end
		end
		local p = bone * 3 - 2
		local shift = clip.pos[bone]
		if not shift then
			t[p], t[p + 1], t[p + 2] = 0, 0, 0
		else
			local at, v = shift.at, shift.v
			local i = find(at, f)
			local a = i * 3 - 2
			if #at == 1 then
				t[p], t[p + 1], t[p + 2] = v[a], v[a + 1], v[a + 2]
			else
				local k = clamp((f - at[i]) / (at[i + 1] - at[i]), 0, 1)
				t[p] = v[a] + (v[a + 3] - v[a]) * k
				t[p + 1] = v[a + 1] + (v[a + 4] - v[a + 1]) * k
				t[p + 2] = v[a + 2] + (v[a + 5] - v[a + 2]) * k
			end
		end
	end
end

-- a ← смесь a и b, w — доля b.
function ClipMath.mix(a: Pose, b: Pose, w: number)
	if w <= 0 then
		return
	elseif w >= 1 then
		ClipMath.copy(b, a)
		return
	end
	local p, q = a.q, b.q
	local j = 1 - w
	for o = 1, #p, 4 do
		local ax, ay, az, aw = p[o], p[o + 1], p[o + 2], p[o + 3]
		local bx, by, bz, bw = q[o], q[o + 1], q[o + 2], q[o + 3]
		local s = if ax * bx + ay * by + az * bz + aw * bw < 0 then -w else w
		local x, y, z, v = ax * j + bx * s, ay * j + by * s, az * j + bz * s, aw * j + bw * s
		local n = 1 / sqrt(x * x + y * y + z * z + v * v)
		p[o], p[o + 1], p[o + 2], p[o + 3] = x * n, y * n, z * n, v * n
	end
	local s, t = a.t, b.t
	for i = 1, #s do
		s[i] = s[i] * j + t[i] * w
	end
end

local function mul(ax: number, ay: number, az: number, aw: number, bx: number, by: number, bz: number, bw: number): (number, number, number, number)
	return aw * bx + ax * bw + ay * bz - az * by,
		aw * by - ax * bz + ay * bw + az * bx,
		aw * bz + ax * by - ay * bx + az * bw,
		aw * bw - ax * bx - ay * by - az * bz
end
ClipMath.mul = mul

local function turn(qx: number, qy: number, qz: number, qw: number, x: number, y: number, z: number): (number, number, number)
	local a, b, c = 2 * (qy * z - qz * y), 2 * (qz * x - qx * z), 2 * (qx * y - qy * x)
	return x + qw * a + qy * c - qz * b, y + qw * b + qz * a - qx * c, z + qw * c + qx * b - qy * a
end
ClipMath.turn = turn

-- Углы (радианы) → кватернион: сначала z, потом x, потом y.
local function euler(x: number, y: number, z: number): (number, number, number, number)
	local sx, cx, sy, cy, sz, cz = sin(x / 2), cos(x / 2), sin(y / 2), cos(y / 2), sin(z / 2), cos(z / 2)
	return cy * sx * cz + sy * cx * sz, sy * cx * cz - cy * sx * sz, cy * cx * sz - sy * sx * cz, cy * cx * cz + sy * sx * sz
end
ClipMath.euler = euler

-- Матрица 3×3 по строкам → кватернион. Без arccos и осей: при повороте ровно на 180° точность не теряется.
function ClipMath.fromMatrix(a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number): (number, number, number, number)
	local x, y, z, w
	if a + e + i > 0 then
		x, y, z, w = h - f, c - g, d - b, 1 + a + e + i
	elseif a >= e and a >= i then
		x, y, z, w = 1 + a - e - i, b + d, c + g, h - f
	elseif e >= i then
		x, y, z, w = b + d, 1 + e - a - i, f + h, c - g
	else
		x, y, z, w = c + g, f + h, 1 + i - a - e, d - b
	end
	local n = 1 / sqrt(x * x + y * y + z * z + w * w)
	return x * n, y * n, z * n, w * n
end

-- Довернуть кость поверх позы в осях её родителя.
function ClipMath.rotate(pose: Pose, bone: number, x: number, y: number, z: number)
	local q, o = pose.q, bone * 4 - 3
	local ax, ay, az, aw = euler(x, y, z)
	q[o], q[o + 1], q[o + 2], q[o + 3] = mul(ax, ay, az, aw, q[o], q[o + 1], q[o + 2], q[o + 3])
end

-- Довернуть кость в осях файла: world — повороты костей из fk той же позы.
function ClipMath.rotateWorld(set: Set, pose: Pose, world: Pose, bone: number, dx: number, dy: number, dz: number, dw: number)
	local q, o = pose.q, bone * 4 - 3
	local p = set.parents[bone]
	if p > 0 then
		local r, i = world.q, p * 4 - 3
		local px, py, pz, pw = r[i], r[i + 1], r[i + 2], r[i + 3]
		dx, dy, dz, dw = mul(-px, -py, -pz, pw, mul(dx, dy, dz, dw, px, py, pz, pw))
	end
	q[o], q[o + 1], q[o + 2], q[o + 3] = mul(dx, dy, dz, dw, q[o], q[o + 1], q[o + 2], q[o + 3])
end

function ClipMath.shift(pose: Pose, bone: number, x: number, y: number, z: number)
	local t, o = pose.t, bone * 3 - 2
	t[o] += x
	t[o + 1] += y
	t[o + 2] += z
end

-- Повороты (out.q) и места (out.t) всех костей в осях файла.
function ClipMath.fk(set: Set, pose: Pose, out: Pose)
	local q, t, rq, rp, rest = pose.q, pose.t, out.q, out.t, set.rest
	for bone = 1, set.count do
		local o, i = bone * 4 - 3, bone * 3 - 2
		local x, y, z = rest[i] + t[i], rest[i + 1] + t[i + 1], rest[i + 2] + t[i + 2]
		local p = set.parents[bone]
		if p == 0 then
			rq[o], rq[o + 1], rq[o + 2], rq[o + 3] = q[o], q[o + 1], q[o + 2], q[o + 3]
			rp[i], rp[i + 1], rp[i + 2] = x, y, z
		else
			local a, b = p * 4 - 3, p * 3 - 2
			local px, py, pz, pw = rq[a], rq[a + 1], rq[a + 2], rq[a + 3]
			rq[o], rq[o + 1], rq[o + 2], rq[o + 3] = mul(px, py, pz, pw, q[o], q[o + 1], q[o + 2], q[o + 3])
			x, y, z = turn(px, py, pz, pw, x, y, z)
			rp[i], rp[i + 1], rp[i + 2] = rp[b] + x, rp[b + 1] + y, rp[b + 2] + z
		end
	end
end

----------------------------------------------------------------------- время

local SLOWER, FASTER, RUSH = 0.5, 1.8, 2.5 -- пределы скорости проигрывания: обычной и перед ударом, о котором узнали поздно

local function constant(real: { number }, clip: { number }, ends: number): Plan
	return { real = real, clip = clip, ends = ends }
end

-- Растянуть отрезок клипа 0…to на span секунд: лишнее время уходит в замирание, а не в замедленный удар.
local function reach(clip: Clip, start: number, span: number, to: number, real: { number }, at: { number })
	table.insert(real, start)
	table.insert(at, 0)
	local hold = clip.hold
	local extra = span - to
	if extra > 0 and hold and hold[2] <= to + 1e-6 then
		local before = min(extra * 0.4, hold[1] * 0.25)
		table.insert(real, start + hold[1] + before)
		table.insert(at, hold[1])
		table.insert(real, start + span - (to - hold[2]))
		table.insert(at, hold[2])
	elseif span < to / RUSH then
		at[#at] = to - max(span, 0) * RUSH -- узнали слишком поздно: входим в середину замаха
	end
	table.insert(real, start + max(span, 1e-3))
	table.insert(at, to)
end

-- Как клип ложится на часы сервера: hit клипа попадает ровно в o.hit, конец — в o.finish.
function ClipMath.plan(clip: Clip, o: Timing): Plan
	local start = o.start
	local part = clip.part
	if part and not o.hit then
		local a, b = part[1], part[2]
		local out = clip.seconds - b
		if not o.finish then
			return { real = { start, start + a }, clip = { 0, a }, ends = math.huge, around = { from = start + a, till = math.huge, a = a, b = b, rate = 1 } }
		end
		local finish = o.finish :: number
		local free = finish - start - a - out
		local rounds = max(1, floor(free / (b - a) + 0.5))
		local rate = rounds * (b - a) / max(free, 1e-3)
		if free > 0 and rate <= FASTER then
			local till = finish - out
			return { real = { start, start + a, till, finish }, clip = { 0, a, b, clip.seconds }, ends = finish, around = { from = start + a, till = till, a = a, b = b, rate = rate } }
		end
		-- времени не хватает и на один круг: без повтора, всё целиком
		return constant({ start, finish }, { 0, clip.seconds }, finish)
	end
	if (clip.loop or o.loop) and not o.hit then
		return { real = { start }, clip = { 0 }, ends = o.finish or math.huge, around = { from = start, till = math.huge, a = 0, b = clip.seconds, rate = 1 } }
	end
	local real: { number }, at: { number } = {}, {}
	if o.hit and clip.hit then
		local hit, mark = o.hit :: number, clip.hit :: number
		reach(clip, start, hit - start, mark, real, at)
		local tail = clip.seconds - mark
		local rate = if o.finish then clamp(tail / max((o.finish :: number) - hit, 1e-3), SLOWER, FASTER) else 1
		table.insert(real, real[#real] + tail / rate)
		table.insert(at, clip.seconds)
		return constant(real, at, o.finish or real[#real])
	end
	if not o.finish then
		return constant({ start, start + clip.seconds }, { 0, clip.seconds }, start + clip.seconds)
	end
	local span = (o.finish :: number) - start
	if clip.hold and span > clip.seconds then
		reach(clip, start, span, clip.seconds, real, at)
		return constant(real, at, o.finish :: number)
	end
	local rate = clamp(clip.seconds / max(span, 1e-3), SLOWER, RUSH)
	return constant({ start, start + clip.seconds / rate }, { 0, clip.seconds }, o.finish :: number)
end

-- Время клипа в момент now.
function ClipMath.time(plan: Plan, now: number): number
	local round = plan.around
	if round and now >= round.from and now < round.till then
		return round.a + (now - round.from) * round.rate % (round.b - round.a)
	end
	local real, clip = plan.real, plan.clip
	local n = #real
	if now <= real[1] then
		return clip[1]
	end
	for i = 2, n do
		if now < real[i] then
			return clip[i - 1] + (clip[i] - clip[i - 1]) * (now - real[i - 1]) / (real[i] - real[i - 1])
		end
	end
	return clip[n]
end

----------------------------------------------------------------------- шаг

export type Gait = { still: number, run: number, rate: number }

-- Сколько стоять, сколько бежать и сколько кругов шага в секунду. walk, run — клипы, scale — во сколько раз модель больше файла.
-- Шаг и бег смешаны по одной фазе, длина шага смеси даёт ровно speed: стоящая нога не едет.
function ClipMath.gait(speed: number, walk: Clip, run: Clip?, scale: number, out: Gait)
	local v = walk.speed * scale
	local stride = v * walk.seconds
	out.still = 1 - ClipMath.smooth(0.05 * v, 0.45 * v, speed)
	out.run = 0
	if run then
		local fast = run.speed * scale
		out.run = ClipMath.smooth(1.5 * v, 0.75 * fast, speed)
		stride += (fast * run.seconds - stride) * out.run
	end
	out.rate = max(speed, 0.45 * v) / stride
end

----------------------------------------------------------------------- взгляд и пружины

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end
ClipMath.wrap = wrap

-- На сколько довернуть голову, чтобы смотреть в точку: (x, y, z) от головы, (fx, fy, fz) — куда смотрит сейчас.
-- Возвращает поворот влево, наклон вниз и силу: за спину он не оглядывается, а отпускает взгляд.
local YAW, UP, DOWN = math.rad(68), math.rad(-34), math.rad(42)
function ClipMath.aim(x: number, y: number, z: number, fx: number, fy: number, fz: number): (number, number, number)
	local yaw = math.atan2(x, z)
	local dy = wrap(yaw - math.atan2(fx, fz))
	local dp = -math.atan2(y, sqrt(x * x + z * z)) + math.atan2(fy, sqrt(fx * fx + fz * fz))
	local w = 1 - ClipMath.smooth(math.rad(115), math.rad(155), abs(wrap(yaw)))
	return clamp(dy, -YAW, YAW), clamp(dp, UP, DOWN), w
end

-- Пружина без перелёта. Возвращает новое значение и скорость; не зависит от частоты кадров.
function ClipMath.spring(x: number, v: number, goal: number, rate: number, dt: number): (number, number)
	local e = math.exp(-rate * dt)
	local d = x - goal
	local c = (v + rate * d) * dt
	return goal + (d + c) * e, (v - rate * c) * e
end

----------------------------------------------------------------------- оси импорта

-- Наибольший собственный вектор симметричной матрицы 4×4 методом вращений.
local function top(m: { { number } }): { number }
	local v = { { 1, 0, 0, 0 }, { 0, 1, 0, 0 }, { 0, 0, 1, 0 }, { 0, 0, 0, 1 } }
	for _ = 1, 24 do
		local off = 0
		for p = 1, 3 do
			for q = p + 1, 4 do
				local a = m[p][q]
				off += a * a
				if abs(a) > 1e-14 then
					local th = (m[q][q] - m[p][p]) / (2 * a)
					local t = (if th >= 0 then 1 else -1) / (abs(th) + sqrt(th * th + 1))
					local c = 1 / sqrt(t * t + 1)
					local s = t * c
					for k = 1, 4 do
						local kp, kq = m[k][p], m[k][q]
						m[k][p], m[k][q] = c * kp - s * kq, s * kp + c * kq
					end
					for k = 1, 4 do
						local pk, qk = m[p][k], m[q][k]
						m[p][k], m[q][k] = c * pk - s * qk, s * pk + c * qk
					end
					for k = 1, 4 do
						local kp, kq = v[k][p], v[k][q]
						v[k][p], v[k][q] = c * kp - s * kq, s * kp + c * kq
					end
				end
			end
		end
		if off < 1e-22 then
			break
		end
	end
	local best = 1
	for i = 2, 4 do
		if m[i][i] > m[best][best] then
			best = i
		end
	end
	return { v[1][best], v[2][best], v[3][best], v[4][best] }
end

-- Как файл лёг в игру: поворот, размер и сдвиг, при которых точки file ближе всего к точкам seen (по три числа на точку).
-- error — худшее расхождение в стадах файла; у зеркального или смятого импорта оно большое.
function ClipMath.fit(file: { number }, seen: { number }): Fit
	local n = #file // 3
	local a, b = { 0, 0, 0 }, { 0, 0, 0 }
	for i = 0, n - 1 do
		for c = 1, 3 do
			a[c] += file[i * 3 + c] / n
			b[c] += seen[i * 3 + c] / n
		end
	end
	local s = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
	local fa, fb = 0, 0
	for i = 0, n - 1 do
		for r = 1, 3 do
			local p = file[i * 3 + r] - a[r]
			fa += p * p
			fb += (seen[i * 3 + r] - b[r]) ^ 2
			for c = 1, 3 do
				s[r][c] += p * (seen[i * 3 + c] - b[c])
			end
		end
	end
	local xx, xy, xz, yx, yy, yz, zx, zy, zz = s[1][1], s[1][2], s[1][3], s[2][1], s[2][2], s[2][3], s[3][1], s[3][2], s[3][3]
	-- порядок частей: w, x, y, z
	local size = max(fa, 1e-12) ^ 0.5 * max(fb, 1e-12) ^ 0.5
	local m = {
		{ xx + yy + zz, yz - zy, zx - xz, xy - yx },
		{ yz - zy, xx - yy - zz, xy + yx, zx + xz },
		{ zx - xz, xy + yx, yy - xx - zz, yz + zy },
		{ xy - yx, zx + xz, yz + zy, zz - xx - yy },
	}
	for _, row in m do
		for c = 1, 4 do
			row[c] /= size
		end
	end
	local e = top(m)
	local qx, qy, qz, qw = e[2], e[3], e[4], e[1]
	local scale = sqrt(fb / max(fa, 1e-12))
	local x, y, z = turn(qx, qy, qz, qw, a[1] * scale, a[2] * scale, a[3] * scale)
	x, y, z = b[1] - x, b[2] - y, b[3] - z
	local worst = 0
	for i = 0, n - 1 do
		local px, py, pz = turn(qx, qy, qz, qw, file[i * 3 + 1] * scale, file[i * 3 + 2] * scale, file[i * 3 + 3] * scale)
		local dx, dy, dz = px + x - seen[i * 3 + 1], py + y - seen[i * 3 + 2], pz + z - seen[i * 3 + 3]
		worst = max(worst, sqrt(dx * dx + dy * dy + dz * dz))
	end
	return { q = { qx, qy, qz, qw }, scale = scale, x = x, y = y, z = z, error = worst / max(scale, 1e-9) }
end

-- Поворот и сдвиг кости из осей файла в оси, которые ей дал импорт: o — поворот кости относительно файла в покое.
-- Bone.Transform = o⁻¹ · (сдвиг, поворот) · o, сдвиг умножен на размер.
function ClipMath.convert(ox: number, oy: number, oz: number, ow: number, scale: number, qx: number, qy: number, qz: number, qw: number, x: number, y: number, z: number): (number, number, number, number, number, number, number)
	local tx, ty, tz = turn(-ox, -oy, -oz, ow, x * scale, y * scale, z * scale)
	return tx, ty, tz, mul(-ox, -oy, -oz, ow, mul(qx, qy, qz, qw, ox, oy, oz, ow))
end

return ClipMath
