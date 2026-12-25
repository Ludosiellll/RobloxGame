--!strict
-- Боец на сцене: где стоит, куда идёт, чем занят. Места — в единицах боя, перевод в мир делает кольцо.
local Anim = require("../Anim")
local Fx = require("../Fx")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local Rig = require("@game/ReplicatedStorage/Shared/Rig") :: any

export type Path = { t: number, dur: number, x0: number, z0: number, y0: number, x: number, z: number, y: number, up: number, turns: number, line: boolean }
export type Actor = {
	i: number, f: any, own: any, P: any, family: string, x: number, y: number, z: number, yaw: number, speed: number, r: number, h: number, front: number, -- front: сколько тела впереди, к врагу
	path: Path?, busy: number, down: boolean, still: boolean, hidden: boolean, gone: boolean, twist: number, spin: { t: number, dur: number, turns: number }?,
	turned: { z: number, till: number, back: boolean }?, side: number, sway: number, skin: { [string]: any }, held: boolean,
	trail: Trail?, tip: Part?, cut: number, lift: number, float: number, over: number,
	twin: { { b: Pool.Bit, at: CFrame } }, -- вещь во второй руке («с двумя пистолетами»)
	frozen: { act: any, left: number, speed: number }?, -- замер в позе удара
	vanish: number, -- столько секунд его не видно: телепорт
	sink: number, -- провалился (минус) или всплыл из-за условия арены
	wind: { t: number, lead: number, k: number }?, -- замах корпусом: отвёлся, вложился, вернулся
	kick: { t: number, k: number }?, -- отдача от чужого удара
	bend: number, roll: number, hop: number, -- наклон вперёд, вбок и подскок, пока выбирают приказ (Dance)
	stance: string, ease: number, tilt: number, -- hot пританцовывает и наступает, calm стоит ровно
}
type Ring = { cf: CFrame, u: number, folder: Folder }

local Actor = {}
local atan2 = math.atan2
local NONE = {}

-- лицо покоя бойца решает и стойку
local HOT: { [string]: boolean } = { angry = true, brave = true, sly = true, joy = true, goofy = true, happy = true, shout = true }

local function measure(a: Actor)
	local R = Rig.build(a.f)
	local k = R.scale or a.f.scale or 1
	a.family = R.family
	a.h = math.clamp((if R.height > 0 then R.height else 3) * k, 1.2, 9)
	a.r = math.clamp((if R.width > 0 then R.width else 1.6) * k * 0.36, 0.45, if k > 2.2 then 2.6 else 1.7)
end

-- f.pair: чертёж держит вещь одной рукой, вторую такую же ведём сами
local function untwin(a: Actor)
	for _, x in a.twin do
		Pool.give(x.b)
	end
	a.twin = {}
end
local function twin(a: Actor)
	untwin(a)
	local pair, R = a.f.pair, a.P.rig
	local one, two = R.mounts.hand, R.mounts.hand2
	if not pair or not one or not two then
		return
	end
	local k = a.P.unit * a.P.k
	for _, q in R.pieces do
		if q.node == two.node and (q.part == pair or q.part:sub(1, #pair + 1) == pair .. "_") then
			untwin(a) -- чертёж уже дал обе
			return
		elseif q.node == one.node and (q.part == pair or q.part:sub(1, #pair + 1) == pair .. "_") then
			local at = one.cf:Inverse() * q.cf
			local b = Pool.take("kit:" .. q.part, q.size * k, q.color, (Enum.Material :: any)[q.mat], q.trans, true) :: Pool.Bit
			table.insert(a.twin, { b = b, at = CFrame.new(at.Position * k) * at.Rotation })
		end
	end
end

-- Насколько тело выступает к врагу: морда дракона длиннее его плеч. Вещи в руках не считаем.
local function front(a: Actor)
	local R, far = a.P.rig, a.r
	local k = R.scale or 1
	local hand = R.mounts.hand
	for _, q in R.pieces do
		if not hand or q.node ~= hand.node then
			local c = a.P.F[q.node] * q.cf
			local s = q.size
			far = math.max(far, (c.Position.Z + (math.abs(c.RightVector.Z) * s.X + math.abs(c.UpVector.Z) * s.Y + math.abs(c.LookVector.Z) * s.Z) * 0.42) * k)
		end
	end
	a.front = math.min(far, 2.4)
end

local function trail(a: Actor, ring: Ring)
	local p = Instance.new("Part")
	p.Name = "Tip"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size = Vector3.one * 0.1
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a1.Position = Vector3.new(0, 1.25 * ring.u, 0)
	a0.Parent, a1.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime, t.LightEmission, t.LightInfluence = 0.16, 0.6, 0
	t.Color = ColorSequence.new(Fx.color(a.f.element):Lerp(Color3.new(1, 1, 1), 0.45))
	t.Transparency = NumberSequence.new(0.15, 1)
	t.WidthScale = NumberSequence.new(1, 0.5)
	t.FaceCamera, t.Enabled = false, false
	t.Parent = p
	p.Parent = ring.folder
	a.trail, a.tip = t, p
end

function Actor.new(i: number, f: any, ring: Ring): Actor
	local s = if i == 1 then -1 else 1
	local a: Actor = {
		i = i, f = f, own = f, P = nil, family = "biped", x = s * 4.6, y = 0, z = 0, yaw = -s * math.pi / 2, speed = 0, r = 0.8, h = 3, front = 1,
		path = nil, busy = 0, down = false, still = false, hidden = true, gone = false, twist = 0, spin = nil, turned = nil, side = s, sway = i * 2.1, skin = {}, held = false,
		trail = nil, tip = nil, cut = 0, lift = 0, float = 0, over = 0,
		twin = {}, frozen = nil, vanish = 0, sink = 0, wind = nil, kick = nil, bend = 0, roll = 0, hop = 0, stance = "calm", ease = 0, tilt = 0,
	}
	measure(a)
	a.P = Puppet.new(f, ring.u, ring.folder)
	twin(a)
	front(a)
	a.stance = if HOT[a.P.moodName] then "hot" else "calm"
	trail(a, ring)
	return a
end

-- Переодеть: сбой или дописка меняет вид. changes кладутся поверх своего бойца; nil — вернуть как было.
function Actor.dress(a: Actor, ring: Ring, key: string, changes: any?)
	a.skin[key] = changes
	local f = table.clone(a.own)
	for _, c in a.skin do
		for k, v in c do
			if k == "scale" then
				f.scale = math.clamp((f.scale or 1) * v, 0.45, 2.1)
			elseif k == "kit" then
				local kit = table.clone(f.kit or {})
				for _, item in v do
					table.insert(kit, 1, item)
				end
				f.kit = kit
			else
				f[k] = v
			end
		end
	end
	a.f = f
	if a.gone then
		return
	end
	Puppet.destroy(a.P)
	a.P = Puppet.new(f, ring.u, ring.folder)
	twin(a)
	measure(a)
	front(a)
end

-- Кукла пропала в концовке, а на итоге проигравший нужен: новая падает сверху в x
function Actor.back(a: Actor, ring: Ring, x: number, high: number, dur: number)
	if not a.gone then
		return
	end
	untwin(a)
	a.P = Puppet.new(a.f, ring.u, ring.folder)
	a.gone, a.hidden, a.down, a.still, a.vanish, a.busy = false, false, false, true, 0, 0
	a.x, a.y, a.z, a.lift, a.float, a.sink, a.tilt, a.over, a.bend, a.roll, a.hop = x, high, 0, 0, 0, 0, 0, 0, 0, 0, 0
	a.spin, a.frozen, a.wind, a.kick, a.turned = nil, nil, nil, nil, nil
	twin(a)
	Actor.go(a, x, 0, dur, 0, 0, true)
end

function Actor.destroy(a: Actor)
	untwin(a)
	if not a.gone then
		a.gone = true
		Puppet.destroy(a.P)
	end
	if a.tip then
		a.tip:Destroy()
	end
end

-- клип так, чтобы удар пришёлся через `after` секунд; возвращает, сколько ждать до запуска
function Actor.lead(a: Actor, clip: string, after: number): (number, number)
	local hit = math.max(0.05, Anim.info(a.family, clip).hit or 0.2)
	if hit > after then
		return 0, math.min(4, hit / math.max(after, 0.06))
	end
	return after - hit, 1
end
function Actor.play(a: Actor, clip: string, o: any?)
	if not a.gone then
		Puppet.play(a.P, clip, o)
		a.held = o ~= nil and o.hold == true
	end
end

-- Замереть в том кадре клипа, который идёт сейчас. Новый клип позу снимает.
function Actor.freeze(a: Actor, sec: number)
	local act = if a.gone then nil else a.P.act
	if not act then
		return
	end
	local was = a.frozen
	a.frozen = { act = act, left = sec, speed = if was and was.act == act then was.speed else act.speed }
	act.speed = 0.03
end
local function thaw(a: Actor, dt: number)
	local z = a.frozen
	if z then
		z.left -= dt
		if z.left <= 0 or a.P.act ~= z.act then
			z.act.speed = z.speed
			a.frozen = nil
		end
	end
end

-- клип для вида приёма
function Actor.clip(kind: string): string
	return Anim.strike(kind)
end

function Actor.go(a: Actor, x: number, z: number, dur: number, up: number?, turns: number?, line: boolean?, y: number?)
	a.path = { t = 0, dur = math.max(0.02, dur), x0 = a.x, z0 = a.z, y0 = a.y, x = x, z = z, y = y or 0, up = up or 0, turns = turns or 0, line = line == true }
end

-- Замах корпусом: до удара lead секунд, k — сколько вложил. Наклон и разворот идут поверх клипа, поэтому и короткий тычок читается издали.
function Actor.wind(a: Actor, lead: number, k: number)
	a.wind = { t = 0, lead = math.max(0.05, lead), k = k }
end
-- Отдача: корпус отбрасывает назад, пружина возвращает
function Actor.recoil(a: Actor, k: number)
	a.kick = { t = 0, k = k }
end
-- сейчас: наклон вперёд и разворот плеч
function Actor.lean(a: Actor): (number, number)
	local bend, twist = 0, 0
	local w, x = a.wind, a.kick
	if w then
		local q = w.t / w.lead
		if q < 1 then
			local back = math.sin(math.min(1, q / 0.7) * math.pi / 2)
			local go = math.clamp((q - 0.72) / 0.28, 0, 1) ^ 2
			bend, twist = (-0.34 * back * (1 - go) + 0.36 * go) * w.k, (-0.6 * back * (1 - go) + 0.5 * go) * w.k
		else
			local k = math.exp(-(w.t - w.lead) * 6) * w.k
			bend, twist = 0.36 * k, 0.5 * k
		end
	end
	if x then
		bend -= 0.62 * x.k * math.exp(-x.t * 6) * math.cos(x.t * 9)
	end
	return bend, twist
end
local function pull(a: Actor, dt: number)
	local w, x = a.wind, a.kick
	if w then
		w.t = if a.frozen and w.t >= w.lead then w.t else w.t + dt -- замер в позе удара: корпус тоже вложен
		if w.t > w.lead + 0.7 then
			a.wind = nil
		end
	end
	if x then
		x.t += dt
		if x.t > 0.8 then
			a.kick = nil
		end
	end
end

local function yaw(from: number, to: number, k: number): number
	local d = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + d * k
end

-- home: куда тянет, когда боец ничем не занят; cam: с какой стороны камера (+1 или -1)
function Actor.step(a: Actor, foe: Actor, home: { number }, cam: number, ring: Ring, dt: number)
	if a.gone then
		if a.twin[1] then
			untwin(a)
		end
		return
	end
	a.vanish = math.max(0, a.vanish - dt)
	thaw(a, dt)
	pull(a, dt)
	local lean, twist = Actor.lean(a)
	local fx: any = (ring :: any).fx or NONE -- условие арены: вязнет, всплывает, ходит медленнее
	a.sink += ((if fx.rise then fx.rise[a.i] or 0 else 0) - a.sink) * math.min(1, dt * 2.5)
	local flip = 0
	local p = a.path
	if p then
		p.t += dt
		local k = math.min(1, p.t / p.dur)
		local e = if p.line or p.up > 0.6 then k else 1 - (1 - k) * (1 - k)
		local x, z = p.x0 + (p.x - p.x0) * e, p.z0 + (p.z - p.z0) * e
		a.speed = if dt > 0 then math.sqrt((x - a.x) ^ 2 + (z - a.z) ^ 2) / dt else 0
		a.x, a.z = x, z
		a.y = p.y0 + (p.y - p.y0) * k + p.up * 4 * k * (1 - k)
		flip = p.turns * k * 2 * math.pi
		if k >= 1 then
			a.path = nil
		end
	elseif a.busy > 0 or a.still or a.down then
		a.speed = 0
		a.y = math.max(0, a.y - 12 * dt)
	else
		-- кружит: идёт к своему месту, чем дальше, тем быстрее
		local dx, dz = home[1] - a.x, home[2] - a.z
		local far = math.sqrt(dx * dx + dz * dz)
		local want = (if fx.walk then math.min(11, far * 9) else math.min(6.5, far * 3.4)) * (if fx.drag then fx.drag[a.i] or 1 else 1)
		a.speed += (want - a.speed) * math.min(1, dt * (if fx.walk then 20 else 9))
		if far > 0.02 then
			local s = math.min(far, a.speed * dt)
			a.x += dx / far * s
			a.z += dz / far * s
		end
		a.y = math.max(0, a.y - 12 * dt)
	end
	a.busy = math.max(0, a.busy - dt)
	if a.turned then
		a.turned.till -= dt
		if a.turned.till <= 0 then
			a.turned = nil
		end
	end

	-- смотрит на врага, чуть развернувшись к камере
	local dx, dz = foe.x - a.x, foe.z - a.z
	if math.abs(dx) + math.abs(dz) < 0.3 then
		dx = -a.side
	end
	local want = atan2(dx, dz + cam * math.min(2.2, math.abs(dx) * 0.6 + 0.35))
	if a.turned then
		want = if a.turned.back then want + math.pi else atan2(foe.x - a.x, a.turned.z)
	end
	a.yaw = if a.vanish > 0 then want else yaw(a.yaw, want, 1 - math.exp(-dt * 14)) -- из телепорта выходит уже лицом к врагу
	local spun = 0
	if a.spin then
		a.spin.t += dt
		local k = math.min(1, a.spin.t / a.spin.dur)
		spun = a.spin.turns * 2 * math.pi * (1 - (1 - k) ^ 2)
		if k >= 1 then
			a.spin = nil
		end
	end
	a.sway += dt
	local free = p == nil and a.busy <= 0 and not a.still and not a.down and a.turned == nil
	a.ease += ((if free then 1 else 0) - a.ease) * math.min(1, dt * 8)
	a.lift += (a.float - a.lift) * math.min(1, dt * 3)
	local hot = a.stance == "hot"
	local up = a.y + a.hop + a.sink * (if a.sink > 0 then 1 + math.sin(a.sway * 1.3) * 0.5 elseif a.y > 0.3 then 0 else 1) + a.lift * (1 + math.sin(a.sway * 1.7) * 0.18) + (if hot then math.abs(math.sin(a.sway * 5.6)) * 0.17 * a.ease else 0)
	local u = ring.u
	local at = CFrame.new(a.x * u, up * u, a.z * u) * CFrame.Angles(0, a.yaw + spun + twist, 0)
		* CFrame.Angles((if hot then 0.11 else -0.05) * a.ease + a.tilt + a.bend + lean, 0, math.sin(a.sway * (if hot then 2.8 else 1.1)) * 0.045 * a.ease)
	local roll = a.over + a.roll + (if a.lift > 0.05 then math.sin(a.sway * 1.1) * a.lift * 0.3 else 0)
	if flip ~= 0 or roll ~= 0 then
		local mid = a.h * 0.5 * u
		at *= CFrame.new(0, mid, 0) * CFrame.Angles(flip, 0, roll) * CFrame.new(0, -mid, 0)
	end
	if a.hidden or a.vanish > 0 then
		at = CFrame.new(0, -500 - a.i * 20, 0)
	else
		at = ring.cf * at
	end
	-- шагает, пока сам идёт; в рывке бежит
	Puppet.move(a.P, if a.busy > 0 and not p or a.y > 0.4 then 0 else math.min(2, a.speed / 2.4))
	Puppet.step(a.P, at, dt)
	if a.twin[1] then
		local hand = Puppet.at(a.P, "hand2")
		for _, x in a.twin do
			Pool.move(x.b, hand * x.at)
		end
	end
	if a.trail then
		a.cut = math.max(0, a.cut - dt)
		local on = a.cut > 0
		if a.trail.Enabled ~= on then
			a.trail.Enabled = on
		end
		if on then
			Fx.shift(a.tip :: Part, Actor.at(a, "hand"))
		end
	end
end

function Actor.at(a: Actor, name: string): CFrame
	return Puppet.at(a.P, name)
end
-- точка на теле: k — доля роста
function Actor.point(a: Actor, ring: Ring, k: number): Vector3
	return (ring.cf:PointToWorldSpace(Vector3.new(a.x, a.y + a.lift + a.h * k, a.z) * ring.u))
end

return Actor
