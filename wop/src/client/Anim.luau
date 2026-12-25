--!strict
-- Клипы бойцов. Чистые функции: семейство, клип и время → поза (узел → { rx, ry, rz, x, y, z }).
-- Клип — ключи с кривыми или функция времени; чего нет в ключе, то стоит в стойке семейства.
local Biped = require("./clips/Biped")
local Beast = require("./clips/Beast")
local Birds = require("./clips/Birds")
local Retarget = require("./clips/Retarget")
local Shape = require("./clips/WayShape")
local Small = require("./clips/Small")
local Ways = require("./clips/Ways")

export type Pose = { [string]: { number } }
export type Key = { any } -- { время, кривая, { узел = { … } } }
export type Clip = { len: number, hit: number?, loop: boolean?, hold: boolean?, keys: { Key }?, fn: ((t: number, pose: Pose) -> ())?, mood: { { any } }?, tracks: { [string]: { { any } } }?, base: Pose?, lag: { [string]: number }?, tune: ((pose: any, t: number, clip: string) -> ())? }
export type Family = { base: Pose, lag: { [string]: number }, clips: { [string]: Clip }, live: ((t: number, pose: any, clip: string) -> ())?, tune: ((pose: any, t: number, clip: string) -> ())? }

local Anim = {}
local sin, abs, floor = math.sin, math.abs, math.floor
local FAMILIES: { [string]: Family } = { biped = Biped :: any, beast = Beast, bird = Birds.bird, dragon = Birds.dragon, serpent = Small.serpent, blob = Small.blob, machine = Small.machine, thing = Small.thing }
-- Семейство бывает составным: «biped@ninja», «thing@goof/round» — тело, повадка и форма предмета (Anim.of). Собирается при первом обращении.
local function family(name: string): Family
	local fam = FAMILIES[name]
	if not fam then
		local body, way, shape = name:match("^(%w+)@(%w+)/?(%w*)$")
		fam = FAMILIES[body or name] or FAMILIES.blob
		if way and Ways[way] then
			fam = Retarget.family(body :: string, fam, Ways[way], if shape ~= "" then shape else nil, way)
		end
		FAMILIES[name] = fam
	end
	return fam
end
-- Имя семейства для чертежа и повадки. Предмету нужна форма: от неё зависит, катится он или хлещет; кукле (rig/Doll) — меньшие наклоны.
function Anim.of(rig: any, way: string?): string
	local body: string = rig.family
	if not way or not Ways[way] then
		return body
	end
	local more = if rig.doll and body == "biped" then "/doll" else ""
	if body == "thing" then
		for _, q in rig.pieces do
			if rig.nodes[q.node].name == "torso" then
				more = "/" .. Shape.of(q.size)
				break
			end
		end
	end
	return `{body}@{way}{more}`
end
Anim.ways = Ways
local BASIC = { "idle", "walk", "run", "tell_hit", "tell_guard", "tell_dodge", "jab", "slam", "bite", "charge", "shoot", "hurt", "hurt_big", "knockdown", "win1", "ko" }
Anim.basic = BASIC
-- нет своего клипа — играет ближайший
local LIKE: { [string]: string } = {
	slash = "jab", kick = "jab", bite = "charge", charge = "jab", beam = "shoot", cast = "shoot", throw = "shoot", summon = "slam", guard = "tell_guard", dodge = "tell_dodge", stun = "dizzy", dizzy = "hurt",
	getup = "idle", glitch = "hurt", jailbreak = "win1", hug = "charge", sleep = "ko", dance = "win1", born = "win1", taunt = "win1", win2 = "win1", win3 = "win2", lose = "dizzy", run = "walk",
}
local STRIKE: { [string]: string } = { melee = "slash", shot = "shoot", beam = "beam", slam = "slam", swarm = "summon", shield = "guard", heal = "cast" }

local EASE: { [string]: (number) -> number } = {
	lin = function(k) return k end,
	["in"] = function(k) return k * k * k end,
	out = function(k) return 1 - (1 - k) ^ 3 end,
	io = function(k) return k * k * (3 - 2 * k) end,
	snap = function(k) return 1 - (1 - k) ^ 5 end,
	back = function(k) return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2 end, -- перелёт и возврат
	settle = function(k) return if k >= 1 then 1 else 1 - math.cos(k * 14) * (1 - k) ^ 2.2 end, -- затухающие качания
	hold = function(k) return if k >= 1 then 1 else 0 end,
}

local function value(v: { number }, i: number): number
	return v[i] or 0
end

-- Ключи → дорожка каждого узла. Ключ с rest = true возвращает всё в стойку.
local function compile(c: Clip, base: Pose): { [string]: { { any } } }
	local tracks: { [string]: { { any } } } = {}
	local keys = c.keys :: { Key }
	for _, key in keys do
		for name in key[3] or {} do
			if not tracks[name] then
				tracks[name] = { { 0, "lin", base[name] or { 0, 0, 0 } } }
			end
		end
	end
	for _, key in keys do
		for name, track in tracks do
			local v = if (key :: any).rest then base[name] or { 0, 0, 0 } else (key[3] or {})[name]
			if v then
				if key[1] <= 0 then
					track[1][3] = v
				else
					table.insert(track, { key[1], key[2], v })
				end
			end
		end
	end
	c.tracks = tracks
	return tracks
end

local function resolve(of: string, clip: string): (Family, Clip, string)
	local fam = family(of)
	local name = clip
	for _ = 1, 6 do
		if fam.clips[name] then
			break
		end
		name = LIKE[name] or "idle"
	end
	return fam, fam.clips[name], name
end

local function put(pose: Pose, name: string): { number }
	local v = pose[name]
	if not v then
		v = { 0, 0, 0, 0, 0, 0 }
		pose[name] = v
	end
	return v
end

-- out переиспользуется: узлы, которых клип не трогает, возвращаются в стойку.
function Anim.sample(of: string, clip: string, t: number, out: Pose?): Pose
	local fam, c, played = resolve(of, clip)
	local base, lag, tune = c.base or fam.base, c.lag or fam.lag, c.tune or fam.tune
	local raw = t
	local pose: Pose = out or {}
	for name, v in pose do
		local b = base[name]
		for i = 1, 6 do
			v[i] = if b then value(b, i) else 0
		end
	end
	for name, b in base do
		if not pose[name] then
			local v = put(pose, name)
			for i = 1, 6 do
				v[i] = value(b, i)
			end
		end
	end
	if c.loop then
		t %= c.len
	else
		t = math.clamp(t, 0, c.len)
	end
	if c.keys then
		for name, track in c.tracks or compile(c, base) do
			-- кисти, голова и хвост чуть опаздывают за телом
			local at = if c.loop then t else math.max(0, t - (lag[name] or 0) * math.min(1, (c.len - t) * 6))
			local v = put(pose, name)
			local last = track[1]
			local done = false
			for k = 2, #track do
				local key = track[k]
				if at < key[1] then
					local u = EASE[key[2]]((at - last[1]) / (key[1] - last[1]))
					for i = 1, 6 do
						local a = value(last[3], i)
						v[i] = a + (value(key[3], i) - a) * u
					end
					done = true
					break
				end
				last = key
			end
			if not done then
				for i = 1, 6 do
					v[i] = value(last[3], i)
				end
			end
		end
	end
	if c.fn or fam.live or tune then
		local free = setmetatable({}, {
			__index = function(_, name)
				return put(pose, name)
			end,
		}) :: any
		if c.fn then
			c.fn(t, free)
		end
		if tune then
			tune(free, raw, played)
		end
		if fam.live then -- хвост, уши, щупальца живут всегда
			fam.live(raw, free, played)
		end
	end
	return pose
end

function Anim.info(of: string, clip: string): { len: number, hit: number, loop: boolean, hold: boolean, name: string }
	local _, c, name = resolve(of, clip)
	return { len = c.len, hit = c.hit or 0, loop = c.loop == true, hold = c.hold == true, name = name }
end
function Anim.has(of: string, clip: string): boolean
	return family(of).clips[clip] ~= nil or LIKE[clip] ~= nil
end
function Anim.list(of: string): { string }
	local out = {}
	for name in family(of).clips do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end
function Anim.strike(kind: string): string
	return STRIKE[kind] or "jab"
end

-- a → b, k от 0 до 1
function Anim.mix(a: Pose, b: Pose, k: number, out: Pose?): Pose
	local pose: Pose = out or {}
	for name, v in a do
		local w, r = b[name], put(pose, name)
		for i = 1, 6 do
			local x = v[i] or 0
			local d = (if w then w[i] or 0 else 0) - x
			if i <= 3 and (d > 180 or d < -180) then -- полный оборот — то же место
				d = (d + 180) % 360 - 180
			end
			r[i] = x + d * k
		end
	end
	for name, w in b do
		if not a[name] then
			local r = put(pose, name)
			for i = 1, 6 do
				r[i] = (w[i] or 0) * k
			end
		end
	end
	return pose
end

-- skew — одна бровь выше другой
-- Выражения: веко (наклон вниз, внутрь), нижнее веко, бровь (выше, внутрь), рот, челюсть, зрачки (вниз)
export type Face = { lid: number, tilt: number, low: number, brow: number, roll: number, mouth: string, jaw: number, gaze: number, skew: number }
local function face(lid: number, tilt: number, low: number, brow: number, roll: number, mouth: string, jaw: number, gaze: number?, skew: number?): Face
	return { lid = lid, tilt = tilt, low = low, brow = brow, roll = roll, mouth = mouth, jaw = jaw, gaze = gaze or 0, skew = skew or 0 }
end
local FACES: { [string]: Face } = {
	calm = face(-34, 6, 0, 0, 6, "grin", 3), angry = face(-14, 24, 16, -0.055, 30, "grit", 8), sly = face(-16, 8, 26, 0.0, 16, "smirk", 4, 0, 14), happy = face(-40, -8, 34, 0.06, -8, "open", 16),
	hurt = face(8, -22, 26, 0.03, -26, "grit", 12), scared = face(-64, -12, -24, 0.07, -30, "wave", 14, 4), sleepy = face(30, -4, 4, 0.02, -10, "yawn", 10, 12), mad = face(-66, 8, -20, 0.02, 16, "mad", 22, 0, 16), dizzy = face(-4, -12, 6, 0.06, -18, "flat", 12),
	dead = face(52, 0, 8, 0.02, -14, "flat", 18), shout = face(-30, 22, 10, -0.02, 26, "open", 30), blink = face(74, 0, 26, 0, 0, "grin", 0),
	-- покой: у каждого тела свой нрав (data/Looks)
	smug = face(-14, 0, 18, 0.02, 8, "smirk", 2, 0, 16), proud = face(-4, 8, 8, 0.045, 12, "firm", 0, 6), brave = face(-44, 8, 4, 0.03, 16, "firm", 5), joy = face(-44, -8, 26, 0.05, -10, "smile", 14),
	kind = face(-46, -10, 20, 0.05, -18, "sweet", 3), stern = face(-4, 12, 10, -0.045, 14, "firm", 0), glum = face(4, -16, 4, 0.03, -22, "flat", 2, 5), bored = face(14, 0, 6, 0.02, 0, "flat", 0, 3, 6),
	goofy = face(-48, -6, 0, 0.04, -8, "tongue", 14, -5, 16),
}
Anim.faces = FACES
function Anim.face(mood: string): Face
	return FACES[mood] or FACES.calm
end
-- стойка бойца (R.stance): свой клип покоя или общий idle
function Anim.stance(of: string, name: string?): string
	local clip = "idle_" .. (name or "")
	return if family(of).clips[clip] then clip else "idle"
end
-- какое лицо просит клип в эту секунду
function Anim.mood(of: string, clip: string, t: number): string?
	local _, c = resolve(of, clip)
	local now: string? = nil
	for _, m in c.mood or {} do
		if t >= m[1] then
			now = m[2]
		end
	end
	return now
end

Anim.wave = function(t: number, speed: number, shift: number?): number
	return sin((t * speed + (shift or 0)) * math.pi * 2)
end
Anim.step = function(t: number): number
	return abs(t - floor(t) - 0.5) * 2
end

return Anim
