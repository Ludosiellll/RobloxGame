--!strict
-- Движения моржа: по действию и времени — углы и сдвиги суставов. Чистые числа, без Roblox.
-- Углы в градусах. Плюс: наклон вперёд, рука или нога вперёд, рука в сторону от тела, голова вниз, поворот влево.

export type Pose = {
	rootY: number, -- подъём всего тела
	rootZ: number, -- сдвиг вперёд
	rootPitch: number,
	rootYaw: number,
	rootRoll: number,
	prone: number, -- 0 стоит, 1 лежит на животе (плывёт)
	hipY: number,
	spinePitch: number,
	spineYaw: number,
	spineRoll: number,
	headPitch: number,
	headYaw: number,
	headRoll: number,
	jaw: number, -- 0 закрыт, 1 открыт
	puff: number, -- надутая грудь
	lids: number, -- 1 — глаза закрыты
	armL: number,
	armR: number,
	outL: number,
	outR: number,
	elbowL: number,
	elbowR: number,
	legL: number,
	legR: number,
	liftL: number,
	liftR: number,
}
export type Args = {
	act: string,
	t: number, -- секунд от начала действия
	left: number, -- секунд до конца, большое число, если конец неизвестен
	chore: string?,
	speed: number,
	gait: number, -- фаза шага, рад
	seated: boolean,
	wet: number, -- 0 на суше, 1 на плаву
	attack: { kind: string, warn: number, toHit: number }?, -- toHit < 0 — удар уже был
}

local HostPose = {}

local sin, cos, exp, min, max, abs = math.sin, math.cos, math.exp, math.min, math.max, math.abs

local function clamp01(v: number): number
	return max(0, min(1, v))
end

local function smooth(a: number, b: number, v: number): number
	local k = clamp01((v - a) / (b - a))
	return k * k * (3 - 2 * k)
end

-- 0 → 1 за up, держится до конца, 1 → 0 за последние down секунд
local function hold(t: number, left: number, up: number, down: number): number
	return min(smooth(0, up, t), smooth(0, down, left))
end

-- Затухающее качание после удара: 1 в момент удара, потом вокруг нуля.
local function settle(t: number, rate: number, freq: number): number
	return if t < 0 then 0 else exp(-t * rate) * cos(t * freq)
end

function HostPose.rest(): Pose
	return {
		rootY = 0,
		rootZ = 0,
		rootPitch = 0,
		rootYaw = 0,
		rootRoll = 0,
		prone = 0,
		hipY = 0,
		spinePitch = 0,
		spineYaw = 0,
		spineRoll = 0,
		headPitch = 0,
		headYaw = 0,
		headRoll = 0,
		jaw = 0,
		puff = 0,
		lids = 0,
		armL = 0,
		armR = 0,
		outL = 0,
		outR = 0,
		elbowL = 8,
		elbowR = 8,
		legL = 0,
		legR = 0,
		liftL = 0,
		liftR = 0,
	}
end

local REST = HostPose.rest() :: any

local function reset(p: Pose)
	local out = p :: any
	for name, value in REST do
		out[name] = value
	end
end

-- Дышит всегда: без этого большое тело выглядит неживым.
local function breathe(p: Pose, t: number)
	local b = sin(t * 1.7)
	p.puff += 0.12 + 0.1 * b
	p.hipY += 0.05 * b
	p.armL += b
	p.armR += b
	p.headPitch -= 1.2 * sin(t * 1.7 - 0.6)
end

-- Тяжёлый шаг: переваливается с ноги на ногу, оседает в момент касания, руки отстают.
local function walk(p: Pose, gait: number, amount: number)
	local s, c = sin(gait), cos(gait)
	p.legL += 27 * s * amount
	p.legR -= 27 * s * amount
	p.liftL += max(0, c) * 0.55 * amount
	p.liftR += max(0, -c) * 0.55 * amount
	p.hipY += (abs(c) * 0.32 - 0.24) * amount
	p.rootRoll += 4.5 * c * amount
	p.spineRoll -= 6 * c * amount
	p.spineYaw += 6 * s * amount
	p.spinePitch += 5 * amount
	p.headRoll += 3 * cos(gait - 0.5) * amount
	p.armL -= 20 * sin(gait - 0.35) * amount
	p.armR += 20 * sin(gait - 0.35) * amount
	p.outL += 5 * amount
	p.outR += 5 * amount
end

local function sit(p: Pose)
	p.hipY = p.hipY - 0.35
	p.legL += 72
	p.legR += 72
	p.outL += 8
	p.outR += 8
	p.armL += 28
	p.armR += 28
	p.elbowL += 20
	p.elbowR += 20
end

local CHORES: { [string]: (p: Pose, a: Args, k: number) -> () } = {
	-- наклоняется над столом и льёт, левая рука держит край
	tea = function(p, a, k)
		local pour = sin(a.t * 1.3)
		p.spinePitch += 26 * k
		p.headPitch += 20 * k
		p.armR += (72 + 6 * pour) * k
		p.elbowR += (24 + 14 * pour) * k
		p.outR -= 6 * k
		p.armL += 46 * k
		p.elbowL += 12 * k
		p.spineRoll += 3 * pour * k
	end,
	-- мешает по кругу, раз в три секунды пробует
	soup = function(p, a, k)
		local w = a.t * 3.4
		local taste = smooth(0.62, 0.75, a.t / 3.2 % 1) * (1 - smooth(0.9, 1, a.t / 3.2 % 1))
		p.spinePitch += (18 - 12 * taste) * k
		p.spineRoll += 4 * sin(w) * (1 - taste) * k
		p.armR += (62 + 12 * sin(w) + 34 * taste) * k
		p.outR += (6 + 12 * cos(w)) * (1 - taste) * k
		p.elbowR += (18 + 62 * taste) * k
		p.armL += 30 * k
		p.elbowL += 34 * k
		p.headPitch += (18 - 26 * taste) * k
		p.jaw += 0.18 * taste * k
	end,
	-- присел к трубе, один глаз прищурен, еле двигается
	telescope = function(p, a, k)
		p.hipY -= 0.7 * k
		p.spinePitch += 30 * k
		p.headPitch -= 14 * k
		p.headRoll += (7 + 2 * sin(a.t * 0.9)) * k
		p.armL += 70 * k
		p.armR += 64 * k
		p.elbowL += 30 * k
		p.elbowR += (44 + 8 * sin(a.t * 2.2)) * k
		p.spineYaw += 5 * sin(a.t * 0.7) * k
	end,
	-- заводит часы рывками ключа
	clock = function(p, a, k)
		local turn = a.t * 1.6 % 1
		local crank = smooth(0, 0.45, turn) - smooth(0.6, 1, turn)
		p.spinePitch += 10 * k
		p.armR += (84 + 6 * crank) * k
		p.outR += (22 * crank - 6) * k
		p.elbowR += 14 * k
		p.spineRoll -= 7 * crank * k
		p.armL += 58 * k
		p.elbowL += 26 * k
		p.headRoll += 9 * k
		p.headPitch += 4 * k
	end,
	-- качается под свою музыку с закрытыми глазами
	accordion = function(p, a, k)
		local w = a.t * 2.4
		local pull = sin(w)
		p.lids = k
		p.armL += 52 * k
		p.armR += 52 * k
		p.elbowL += 46 * k
		p.elbowR += 46 * k
		p.outL += (10 + 14 * pull) * k
		p.outR += (10 + 14 * pull) * k
		p.spineRoll += 8 * sin(w / 2) * k
		p.headRoll += 12 * sin(w / 2 - 0.5) * k
		p.headPitch -= 8 * k
		p.hipY -= 0.12 * abs(sin(w)) * k
	end,
	-- подтыкает одеяло двумя руками по очереди
	bed = function(p, a, k)
		local w = sin(a.t * 3)
		p.hipY -= 0.5 * k
		p.spinePitch += 44 * k
		p.headPitch -= 4 * k
		p.armL += (66 + 14 * w) * k
		p.armR += (66 - 14 * w) * k
		p.outL += 9 * k
		p.outR += 9 * k
		p.spineYaw += 7 * w * k
	end,
}

local ACTS: { [string]: (p: Pose, a: Args) -> () } = {}

function ACTS.idle(p, a)
	breathe(p, a.t)
end

function ACTS.walk(p, a)
	breathe(p, a.t * 1.3)
end

-- Смотрит сверху вниз, потом кивает и показывает рукой: проходите.
function ACTS.greet(p, a)
	breathe(p, a.t)
	local total = a.t + min(a.left, 8)
	local nod = smooth(0.42, 0.52, a.t / total) * (1 - smooth(0.6, 0.72, a.t / total))
	local invite = smooth(0.58, 0.7, a.t / total) * (1 - smooth(0.92, 1, a.t / total))
	p.headPitch += 24
	p.spinePitch += 6 + 24 * nod
	p.headPitch += 16 * nod
	p.armR += 34 * invite
	p.outR += 58 * invite
	p.elbowR += 12 * invite
	p.spineYaw -= 9 * invite
end

-- Рука козырьком, корпус чуть вперёд. Сам поворот задаёт клин взгляда.
function ACTS.look(p, a)
	breathe(p, a.t)
	local k = hold(a.t, a.left, 0.35, 0.3)
	p.spinePitch += 9 * k
	p.headPitch += 4 * k
	p.armR += 128 * k
	p.elbowR += 78 * k
	p.outR += 24 * k
	p.outL += 14 * k
end

function ACTS.search(p, a)
	local w = sin(a.t * 5)
	local k = hold(a.t, a.left, 0.3, 0.3)
	p.hipY -= 0.6 * k
	p.spinePitch += (26 + 4 * w) * k
	p.spineYaw += 10 * sin(a.t * 2.5) * k
	p.headPitch += 10 * k
	p.armL += (30 + 16 * w) * k
	p.armR += (30 - 16 * w) * k
	p.outL += 34 * k
	p.outR += 34 * k
	p.elbowL += 30 * k
	p.elbowR += 30 * k
end

-- Заметил: отшатнулся, замер, медленно подаётся вперёд.
function ACTS.stare(p, a)
	local jolt = exp(-a.t * 7)
	local creep = smooth(0.2, 1.2, a.t)
	p.hipY += 0.7 * jolt
	p.spinePitch += -16 * jolt + 17 * creep
	p.headPitch += -14 * jolt + 6 * creep
	p.outL += 20 + 18 * jolt
	p.outR += 20 + 18 * jolt
	p.armL += -10
	p.armR += -10
	p.elbowL += 46
	p.elbowR += 46
	p.puff += 0.35 * creep
end

function ACTS.take(p, a)
	local k = smooth(0, 0.3, a.t)
	p.spinePitch += 13 * k
	p.headPitch -= 4 * k
	p.armR += 74 * k
	p.elbowR += 10 * k
	p.outL += 12 * k
end

function ACTS.putback(p, a)
	local total = a.t + min(a.left, 4)
	local k = smooth(0, 0.45, a.t / total) * (1 - smooth(0.7, 1, a.t / total))
	p.hipY -= 0.8 * k
	p.spinePitch += 46 * k
	p.headPitch += 8 * k
	p.armR += 40 + 26 * k
	p.elbowR += 24 * (1 - k)
	p.armL += 24 * k
	p.outL += 20 * k
end

function ACTS.chore(p, a)
	breathe(p, a.t)
	local fn = CHORES[a.chore or ""]
	if fn then
		fn(p, a, hold(a.t, a.left, 0.6, 0.5))
	end
end

-- Чашка к усам, голова назад, довольный выдох.
function ACTS.sip(p, a)
	breathe(p, a.t)
	local up = smooth(0.3, 0.9, a.t) * (1 - smooth(2.3, 2.8, a.t))
	local tip = smooth(0.9, 1.4, a.t) * (1 - smooth(2, 2.4, a.t))
	p.armR += 34 + 44 * up
	p.elbowR += 24 + 66 * up
	p.outR -= 8 * up
	p.headPitch += 10 * up - 30 * tip
	p.spinePitch -= 7 * tip
	p.lids = tip
	p.puff += 0.35 * smooth(2.4, 2.8, a.t)
end

-- Тянется вверх, пасть раскрывается и держится: в неё ныряют. В конце чавкает и сдувается.
function ACTS.yawn(p, a)
	local open = hold(a.t, a.left, 0.9, 0.55)
	local rise = smooth(0, 0.7, a.t) * (1 - smooth(1.1, 2, a.t))
	local shiver = sin(a.t * 17) * 0.8 * smooth(0.6, 1, a.t) * (1 - smooth(1.4, 2.2, a.t))
	p.jaw = open * (0.96 + 0.04 * sin(a.t * 2.3))
	p.lids = open
	p.puff += 0.8 * rise + 0.3 * open
	p.spinePitch += -14 * rise + 30 * (open - rise * 0.6)
	p.headPitch += -20 * rise - 16 * open + shiver
	p.headRoll += shiver
	p.armL += 60 * rise + 6 * open
	p.armR += 60 * rise + 6 * open
	p.outL += 84 * rise + 16 * open
	p.outR += 84 * rise + 16 * open
	p.elbowL += 50 * rise
	p.elbowR += 50 * rise
	p.hipY += 0.3 * rise
end

-- Подпрыгнул от икоты и удивился.
function ACTS.hiccup(p, a)
	local jump = settle(a.t - 0.08, 6, 14)
	p.hipY += 0.75 * jump
	p.spinePitch -= 9 * jump
	p.headPitch -= 20 * jump
	p.jaw = 0.35 * max(0, jump)
	p.outL += 24 * jump
	p.outR += 24 * jump
	p.puff += 0.35 * max(0, jump)
end

-- «А… а-а… А-А-А»: три вдоха, каждый больше прошлого, потом замер на вершине.
function ACTS.inhale(p, a)
	local total = max(1, a.t + min(a.left, 4))
	local u = a.t / total
	local k = 0.35 * smooth(0.02, 0.2, u) + 0.3 * smooth(0.34, 0.52, u) + 0.35 * smooth(0.66, 0.9, u)
	local dip = smooth(0.2, 0.33, u) * (1 - smooth(0.34, 0.45, u)) + smooth(0.52, 0.65, u) * (1 - smooth(0.66, 0.76, u))
	local shake = sin(a.t * 31) * k * k
	k -= 0.12 * dip
	p.puff += 1.5 * k
	p.spinePitch -= 27 * k
	p.headPitch -= 40 * k
	p.headRoll += 1.6 * shake
	p.hipY += 0.5 * k
	p.jaw = 0.55 * k
	p.lids = smooth(0.4, 0.8, u)
	p.armL += 34 * k
	p.armR += 34 * k
	p.outL += 46 * k + shake
	p.outR += 46 * k - shake
	p.elbowL += 60 * k
	p.elbowR += 60 * k
end

-- Складывается пополам одним кадром, потом тяжело раскачивается обратно.
function ACTS.sneeze(p, a)
	local hit = settle(a.t, 2.6, 6.5)
	local fold = exp(-a.t * 2.2)
	p.spinePitch += 52 * fold + 12 * hit
	p.headPitch += 26 * fold + 14 * hit
	p.jaw = exp(-a.t * 5)
	p.lids = exp(-a.t * 1.6)
	p.hipY -= 1.1 * fold
	p.rootZ -= 1.4 * exp(-a.t * 3)
	p.armL -= 62 * fold
	p.armR -= 62 * fold
	p.outL += 42 * fold
	p.outR += 42 * fold
	p.puff -= 0.4 * fold
end

-- Приходит в себя: голова по кругу, руки висят.
function ACTS.stun(p, a)
	local k = hold(a.t, a.left, 0.12, 0.4)
	local w = a.t * 4.2
	local bonk = settle(a.t, 5, 13)
	p.spinePitch += (12 - 26 * bonk) * k
	p.spineRoll += 8 * sin(w) * k
	p.headRoll += 17 * sin(w - 0.6) * k
	p.headPitch += (16 + 9 * cos(w - 0.6)) * k
	p.hipY -= (0.7 + 0.5 * bonk) * k
	p.outL += 14 * k
	p.outR += 14 * k
	p.lids = 0.5 * k
end

-- Превращение: сжался, потом вырос и заревел.
function ACTS.rage(p, a)
	local total = max(1, a.t + min(a.left, 3))
	local u = a.t / total
	local curl = smooth(0, 0.28, u) * (1 - smooth(0.34, 0.44, u))
	local roar = smooth(0.34, 0.44, u) * (1 - smooth(0.86, 1, u))
	local shake = sin(a.t * 38) * roar
	p.hipY += -1.4 * curl + 0.5 * roar
	p.spinePitch += 46 * curl - 20 * roar
	p.headPitch += 34 * curl - 24 * roar + shake
	p.armL += 60 * curl + 18 * roar
	p.armR += 60 * curl + 18 * roar
	p.elbowL += 74 * curl + 46 * roar
	p.elbowR += 74 * curl + 46 * roar
	p.outL += 74 * roar + shake * 2
	p.outR += 74 * roar - shake * 2
	p.jaw = roar
	p.puff += 1.1 * roar
end

-- Лёжа на воде: гребёт по очереди, перекатывается, голова над водой.
function ACTS.swim(p, a)
	local w = a.gait
	p.prone = 1
	p.headPitch -= 52
	p.armL += 88 + 78 * sin(w)
	p.armR += 88 - 78 * sin(w)
	p.outL += 24 + 14 * cos(w)
	p.outR += 24 - 14 * cos(w)
	p.elbowL += 14
	p.elbowR += 14
	p.rootRoll += 11 * sin(w + 0.4)
	p.spineYaw += 7 * sin(w)
	p.legL += 14 * sin(w * 2)
	p.legR -= 14 * sin(w * 2)
	p.rootY += 0.3 * sin(w * 2)
end

-- Присел, взлетел, лёг плашмя ровно к удару, потом собирает себя с пола.
function ACTS.slam(p, a)
	local toHit = if a.attack then a.attack.toHit else 0
	local warn = if a.attack then a.attack.warn else 1.7
	if toHit > 0 then
		local u = clamp01(1 - toHit / warn)
		local crouch = smooth(0, 0.3, u) * (1 - smooth(0.38, 0.5, u))
		local fly = clamp01((u - 0.42) / 0.58)
		p.hipY -= 1.7 * crouch
		p.spinePitch += 30 * crouch - 14 * smooth(0, 0.3, fly)
		p.armL += -56 * crouch + 100 * smooth(0, 0.4, fly)
		p.armR += -56 * crouch + 100 * smooth(0, 0.4, fly)
		p.outL += 18 * crouch + 52 * smooth(0.2, 0.7, fly)
		p.outR += 18 * crouch + 52 * smooth(0.2, 0.7, fly)
		-- вершина на середине полёта, вниз быстрее, чем вверх
		p.rootY += 9.5 * (1 - (2 * fly ^ 0.75 - 1) ^ 2) * (if fly > 0 then 1 else 0)
		p.prone = smooth(0.35, 0.95, fly)
		p.headPitch -= 40 * p.prone
		p.puff += 0.8 * fly
	else
		local after = -toHit
		local up = min(smooth(0.55, 1.15, after), 1)
		local squash = settle(after, 6, 16)
		p.prone = 1 - up
		p.headPitch -= 30 * (1 - up)
		p.rootY += (0.9 * max(0, -squash)) * (1 - up)
		p.puff -= 0.6 * max(0, squash)
		p.outL += 70 * (1 - up)
		p.outR += 70 * (1 - up)
		p.armL += 70 * (1 - up)
		p.armR += 70 * (1 - up)
	end
end

-- Раскручивает петлю над головой и бросает ровно к удару.
function ACTS.rope(p, a)
	local toHit = if a.attack then a.attack.toHit else 0
	if toHit > 0 then
		local w = a.t * 13
		local cock = smooth(0.22, 0, toHit)
		p.armR += 158 + 10 * sin(w) - 46 * cock
		p.outR += 14 + 12 * cos(w)
		p.elbowR += 24 + 40 * cock
		p.armL += 44
		p.outL += 24
		p.spinePitch -= 6 + 12 * cock
		p.spineYaw += -14 - 14 * cock
		p.spineRoll += 4 * sin(w)
		p.headPitch -= 4
	else
		local after = -toHit
		local whip = settle(after, 4, 9)
		p.armR += 78 + 34 * whip
		p.elbowR += 4
		p.armL += 30
		p.outL += 26
		p.spinePitch += 14 + 20 * whip
		p.spineYaw += 18
		p.hipY -= 0.4
	end
end

-- Тянет к себе рука за рукой, откинувшись назад.
function ACTS.reel(p, a)
	local w = a.t * 6.5
	local s = sin(w)
	p.hipY -= 0.6
	p.spinePitch -= 13 + 4 * abs(s)
	p.headPitch += 8
	p.armL += 58 + 28 * s
	p.armR += 58 - 28 * s
	p.elbowL += 40 - 34 * s
	p.elbowR += 40 + 34 * s
	p.spineYaw += 11 * s
	p.legL += 16
	p.legR -= 12
	p.jaw = 0.3
end

-- Пригнул голову и роет ногой, потом несётся бивнями вперёд.
function ACTS.ram(p, a)
	local toHit = if a.attack then a.attack.toHit else 0
	if toHit > 0 then
		local back = smooth(0, 0.35, a.t)
		local paw = sin(a.t * 9)
		local cock = smooth(0.28, 0, toHit)
		p.hipY -= (0.8 + 0.4 * cock) * back
		p.rootZ -= (0.6 + 1.2 * cock) * back
		p.spinePitch += (34 - 12 * cock) * back
		p.headPitch += 14 * back
		p.armL -= 40 * back
		p.armR -= 40 * back
		p.outL += 26 * back
		p.outR += 26 * back
		p.legR += (16 * paw - 8) * back
		p.liftR += max(0, paw) * 0.5 * back
	else
		p.spinePitch += 46
		p.headPitch -= 6
		p.armL -= 58
		p.armR -= 58
		p.outL += 22
		p.outR += 22
		p.hipY -= 0.5
	end
end

-- Провожает: медленный поклон с рукой на груди, потом машет.
function ACTS.wave(p, a)
	breathe(p, a.t)
	local bow = smooth(0.15, 0.95, a.t) * (1 - smooth(1.7, 2.6, a.t))
	local hello = smooth(2.4, 2.9, a.t)
	p.spinePitch += 44 * bow
	p.headPitch += 20 * bow + 6 * hello
	p.armL += 44 * bow
	p.elbowL += 84 * bow
	p.armR += -20 * bow + 150 * hello
	p.outR += 26 * bow + (16 + 17 * sin(a.t * 6)) * hello
	p.elbowR += 16 * hello
	p.spineRoll += 3 * sin(a.t * 3) * hello
end

-- На плаву стоячие действия делаются полулёжа, а ходьба превращается в плавание.
local SWIMS: { [string]: boolean } = { walk = true, idle = true, take = true, ram = true, swim = true }

function HostPose.at(p: Pose, a: Args)
	reset(p)
	local act = if ACTS[a.act] then a.act else "idle"
	if a.wet > 0.5 and SWIMS[act] then
		ACTS.swim(p, a)
		if act == "ram" then
			p.armL, p.armR, p.outL, p.outR = 168, 168, 6, 6 -- стрелой
			p.headPitch = -40
		end
		return
	end
	if a.seated then
		sit(p)
	end
	ACTS[act](p, a)
	if a.wet > 0.5 and act ~= "slam" then
		p.prone = max(p.prone, 0.3)
		p.headPitch -= 18
	elseif not a.seated and a.speed > 0.6 then
		walk(p, a.gait, min(1.15, a.speed / 9))
	end
end

-- С какой скоростью сустав догоняет цель, 1/с. Удары — почти сразу, дела — мягко.
local RATE: { [string]: number } = {
	sneeze = 45,
	hiccup = 40,
	stare = 28,
	slam = 26,
	rope = 24,
	ram = 22,
	stun = 24,
	reel = 18,
	inhale = 16,
	rage = 20,
	yawn = 14,
}

function HostPose.rate(act: string): number
	return RATE[act] or 9
end

function HostPose.follow(current: Pose, target: Pose, k: number)
	local a, b = current :: any, target :: any
	for name, value in b do
		a[name] += (value - a[name]) * k
	end
end

-- Все названия действий: по ним сверяются проверки и чужая модель.
HostPose.acts = {}
for name in ACTS do
	table.insert(HostPose.acts, name)
end
table.sort(HostPose.acts)

return HostPose
