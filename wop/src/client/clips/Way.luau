--!strict
-- Повадки: чем один боец двигается не так, как другой. Здесь общие приёмы записи, сами движения — в WayHeavy, WayQuick, WayOdd, WayGrand, WaySmall.
-- Пишем на двуногого короткими именами; зверю, крылатому, машине и предмету движения перекладывает Retarget.
export type Pose = { [string]: { number } }
export type Way = { base: Pose, lag: { [string]: number }, clips: { [string]: any }, car: { number }, beast: { number }, pace: number }
-- car — как едет: { тангаж, крен, занос, подскок, высота, оборотов }; beast — осанка зверя: { корпус, присед, шея, голова }; pace — темп

local Way = {}
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
local SHORT: { [string]: string } = { aR = "armR", aL = "armL", fR = "foreR", fL = "foreL", sR = "stepR", sL = "stepL" }

-- короткая поза → обычная; число у предплечья — сгиб локтя
function Way.pose(p: { [string]: any }): Pose
	local out: Pose = {}
	for name, v in p do
		out[SHORT[name] or name] = if type(v) == "number" then { v, 0, 0, 0, 0, 0 } else v
	end
	return out
end
function Way.key(t: number, ease: string, p: { [string]: any }): any
	return { t, ease, Way.pose(p) }
end
function Way.back(t: number, ease: string?): any
	return { t, ease or "io", rest = true }
end
-- поставить узел целиком
function Way.at(v: { number }, rx: number, ry: number?, rz: number?, x: number?, y: number?, z: number?)
	v[1], v[2], v[3], v[4], v[5], v[6] = rx, ry or 0, rz or 0, x or 0, y or 0, z or 0
end
-- разовый клип: ключи и сколько длится; more — hit, hold, mood, fn
function Way.clip(len: number, hit: number?, mood: any, keys: { any }, more: any?): any
	local c: any = { len = len, hit = hit, mood = mood, keys = keys }
	for k, v in more or {} do
		c[k] = v
	end
	return c
end
-- петля: fn получает долю круга в радианах и секунду
function Way.loop(len: number, fn: (w: number, P: any, t: number) -> (), mood: any?): any
	return { len = len, loop = true, mood = mood, fn = function(t: number, P: any)
		fn(t / len * 2 * pi, P, t)
	end }
end
-- походка: стопы по кругу. long — шаг, lift — высота, wide — ширина, toe — носки врозь, drag — волочит правую
export type Gait = { len: number, long: number, lift: number, wide: number?, toe: number?, heel: number?, drag: number?, more: ((w: number, P: any, t: number) -> ())? }
function Way.gait(g: Gait): any
	return Way.loop(g.len, function(w: number, P: any, t: number)
		for i, side in { "L", "R" } do
			local p = w + (i - 1) * pi
			local up = max(0, cos(p)) * (if i == 2 then 1 - (g.drag or 0) else 1)
			local out = if i == 1 then -1 else 1
			Way.at(P["step" .. side], up * (g.heel or 24) - sin(p) * 16, out * (g.toe or 0), 0, out * (g.wide or 0), up * up * g.lift, sin(p) * g.long)
		end
		if g.more then
			g.more(w, P, t)
		end
	end)
end
-- та же боль, но сильнее и дольше: отклонения от стойки растут
function Way.amp(c: any, base: Pose, k: number, slow: number): any
	local out = table.clone(c)
	out.len, out.keys, out.tracks = c.len * slow, {}, nil
	for i, key in c.keys do
		local new: any = { key[1] * (if i == 1 then 1 else slow), key[2], rest = key.rest }
		if key[3] then
			new[3] = {}
			for name, v in key[3] do
				local b, r = base[name] or {}, {}
				for n = 1, 6 do
					local x, z = v[n] or 0, b[n] or 0
					r[n] = z + (x - z) * (if n == 5 or math.abs(x) > 300 then 1 else k)
				end
				new[3][name] = r
			end
		end
		out.keys[i] = new
	end
	return out
end
-- встать оттуда, куда упал: последний ключ нокдауна → присед → стойка
function Way.rise(down: any): any
	local last: Pose = {}
	for _, key in down.keys do
		for name, v in key[3] or {} do
			last[name] = v
		end
	end
	return { len = 0.8, mood = { { 0, "hurt" }, { 0.4, "angry" } }, keys = {
		{ 0, "lin", last },
		{ 0.42, "io", Way.pose({ root = { 0, 0, 0, 0, 0, (last.root and last.root[6] or 0) * 0.3 }, hip = { 10, 0, 0, 0, -0.28, 0 }, torso = { 34, 0, 0 }, head = { -16, 0, 0 }, aR = { -20, 0, 30 }, aL = { -20, 0, -30 }, fR = -30, fL = -30, sR = { 0, 14, 0, 0.08, 0, -0.1 }, sL = { 0, -14, 0, -0.08, 0, 0.1 } }) },
		Way.back(0.8, "back"),
	} }
end
-- собрать: недостающее выводим из своего же
function Way.make(base: any, lag: { [string]: number }, clips: { [string]: any }, more: any): Way
	local b = Way.pose(base)
	clips.hurt_big = clips.hurt_big or Way.amp(clips.hurt, b, 1.55, 1.7)
	clips.getup = clips.getup or Way.rise(clips.knockdown)
	for like: string, from: string in { slash = "jab", bite = "jab", kick = "kick2", charge = "slam", shoot = "beam", cast = "beam", throw = "beam", summon = "beam", win1 = "win", win2 = "win", win3 = "win" } :: { [string]: string } do
		clips[like] = clips[like] or clips[from] or clips.jab
	end
	return { base = b, lag = lag, clips = clips, car = more.car, beast = more.beast, pace = more.pace or 1 }
end
-- дрожь: два быстрых колебания, которые не сходятся в такт
function Way.shiver(t: number, speed: number): number
	return sin(t * speed) * 0.6 + sin(t * speed * 1.37 + 1) * 0.4
end
-- плавно туда и обратно внутри отрезка
function Way.bell(t: number, from: number, to: number): number
	return if t <= from or t >= to then 0 else sin((t - from) / (to - from) * pi)
end
function Way.ramp(t: number, from: number, to: number): number
	local k = math.clamp((t - from) / (to - from), 0, 1)
	return k * k * (3 - 2 * k)
end
-- кувырок вокруг середины тела: a — градусы, up — высота; вперёд, если a растёт
function Way.flip(P: any, a: number, up: number, c: number?)
	local r, mid = math.rad(a), c or 1.35
	P.root[1] += a
	P.root[5] += up + mid - mid * cos(r)
	P.root[6] -= mid * sin(r)
end
-- то же вбок: колесо
function Way.wheel(P: any, a: number, up: number, c: number?)
	local r, mid = math.rad(a), c or 1.35
	P.root[3] += a
	P.root[4] += mid * sin(r)
	P.root[5] += up + mid - mid * cos(r)
end
Way.hop = function(w: number): number -- подскок: быстро вверх, миг на земле
	return max(0, abs(sin(w)) - 0.12) / 0.88
end

return Way
