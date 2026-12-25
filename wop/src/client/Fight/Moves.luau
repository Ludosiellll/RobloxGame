--!strict
-- Постановка стычек: для каждой пары приказов несколько вариантов. Здесь только расписание — кто куда идёт, каким клипом бьёт и когда.
-- Чистые функции без движка, поэтому проверяются тестами. Играет расписание Fight/Duel.
-- Места — в единицах боя: X вдоль линии боя, Z к камере. Время — от начала развязки.
export type Body = { x: number, z: number, r: number, h: number, kind: string, far: boolean, still: boolean?, way: number?, blink: boolean?, front: number? } -- kind: вид приёма; far: бьёт издалека; still: не сходит с места (клетка, сон); way: манера приёма 1…WAYS
export type Step = { t: number, k: string, who: number, x: number?, z: number?, dur: number?, up: number?, clip: string?, on: number?, main: boolean?, power: number?, kind: string?, back: boolean?, text: string?, hold: boolean?, turns: number? }
export type Plan = { name: string, steps: { Step }, hit: number, done: number }
type Make = (S: any, w: number, l: number, W: Body, L: Body, s: number) -> ()

local Moves = {}
Moves.X, Moves.Z = 6.2, 1.9
Moves.CLIP = { melee = "jab", slash = "slash", slam = "slam", kick = "kick", bite = "bite", charge = "charge", shot = "shoot", throw = "throw", beam = "beam", cast = "cast", swarm = "summon", shield = "guard", counter = "jab", heal = "cast" } :: { [string]: string }
Moves.WAYS = 3
Moves.POSE = 0.42 -- столько победитель стоит в позе удара
Moves.GONE = 0.24 -- столько телепортиста не видно
-- Манера приёма от его имени: один и тот же приём всегда выглядит одинаково, а соседние одного вида — по-разному.
function Moves.way(name: string): number
	local n = 0
	for i = 1, #name do
		n = (n * 31 + name:byte(i)) % 65521
	end
	return n % Moves.WAYS + 1
end
-- клип второй и третьей манеры ближнего удара; нет строки — тот же клип
local WAY: { [string]: { string } } = { melee = { "jab", "jab", "slash" }, slam = { "slam", "slam", "kick" }, slash = { "slash", "slash", "slash" }, kick = { "kick", "kick", "slam" }, bite = { "bite", "bite", "charge" }, charge = { "charge", "kick", "charge" } }
Moves.FAR = { shot = true, throw = true, beam = true, cast = true, swarm = true } :: { [string]: boolean }

----------------------------------------------------------------- запись расписания
local function sheet(b: { Body }): any
	local S = { steps = {} :: { Step }, at = { { b[1].x, b[1].z }, { b[2].x, b[2].z } } :: { { any } }, b = b }
	local function add(x: Step): Step
		table.insert(S.steps, x)
		return x
	end
	-- дойти за dur; up — высота прыжка, turns — кувырков за это время
	function S.go(t: number, who: number, x: number, z: number, dur: number, up: number?, turns: number?)
		if b[who].still then
			return
		end
		x, z = math.clamp(x, -Moves.X, Moves.X), math.clamp(z, -Moves.Z, Moves.Z)
		S.at[who] = { x, z }
		add({ t = t, k = "go", who = who, x = x, z = z, dur = dur, up = up, turns = turns })
	end
	-- t — секунда, когда клип бьёт
	function S.clip(t: number, who: number, clip: string, hold: boolean?)
		add({ t = t, k = "clip", who = who, clip = clip, hold = hold })
	end
	-- удар дошёл: здесь показываем урон. main — урон победителя, иначе ответный
	function S.hit(t: number, by: number, power: number, main: boolean?, own: boolean?)
		add({ t = t, k = "hit", who = by, on = if own then by else 3 - by, power = power, main = main ~= false, kind = b[by].kind })
	end
	function S.fall(t: number, who: number, x: number, z: number, dur: number, up: number, turns: number?)
		S.go(t, who, x, z, dur, up, turns)
		add({ t = t, k = "fall", who = who, dur = dur })
	end
	-- пропал здесь, появился там; up — на какой высоте
	function S.blink(t: number, who: number, x: number, z: number, up: number?)
		x, z = math.clamp(x, -Moves.X, Moves.X), math.clamp(z, -Moves.Z, Moves.Z)
		S.at[who] = { x, z }
		add({ t = t, k = "blink", who = who, x = x, z = z, dur = Moves.GONE, up = up })
	end
	function S.act(t: number, k: string, who: number, more: any?)
		local x: any = more or {}
		x.t, x.k, x.who = t, k, who
		add(x)
	end
	return S
end

-- сколько места телу на деле: r — без рук и морды, front — с мордой
local function wide(b: Body): number
	return b.front or b.r * 1.35
end
-- на расстоянии удара от соперника, со стороны side: между телами виден просвет
local function near(S: any, foe: number, me: number, side: number, gap: number?): number
	return S.at[foe][1] + side * (wide(S.b[foe]) + wide(S.b[me]) + (gap or 0.15))
end
local function strike(b: Body): string
	local list = WAY[b.kind]
	return if list then list[b.way or 1] else Moves.CLIP[b.kind] or "jab"
end
-- манера: 2 — серия из двух, 3 — с разворота
local function flourish(S: any, t: number, who: number)
	local b: Body = S.b[who]
	if WAY[b.kind] and t >= 0.24 then
		if b.way == 2 then
			S.act(t - 0.13, "tap", who, { on = 3 - who })
		elseif b.way == 3 then
			S.act(t - 0.22, "twirl", who, { dur = 0.22 })
		end
	end
end
local function big(b: Body): string -- удар ближнего боя для тех, кто обычно стреляет
	return if b.far or b.kind == "heal" or b.kind == "shield" or b.kind == "counter" then "kick" else strike(b)
end

-- снаряд, луч или рой от W к L: k — имя шага по виду приёма
local function send(S: any, t: number, w: number, dur: number, main: boolean?)
	local kind = S.b[w].kind
	S.act(t, if kind == "beam" then "beam" elseif kind == "swarm" then "swarm" else "shot", w, { dur = dur, kind = kind, on = 3 - w, main = main ~= false })
end

----------------------------------------------------------------- «Бей» против «Обойди»
local hit: { Make } = {
	function(S, w, l, W, L, s) -- поймал на бегу
		S.act(0, "name", w, { text = "catch" })
		S.go(0, l, L.x - s * 2.2, -1.5, 0.42)
		S.clip(0.46, w, big(W))
		flourish(S, 0.46, w)
		S.go(0.06, w, near(S, l, w, -s), -1.1, 0.34)
		S.hit(0.46, w, 1.25)
		S.fall(0.46, l, L.x + s * 1.6, -0.3, 0.5, 1.1, 1)
	end,
	function(S, w, l, W, L, s) -- прихлопнул в прыжке
		S.act(0, "name", w, { text = "swat" })
		local x = L.x - s * 2.3
		S.go(0.02, l, x, 0, 0.42, 2.7, 1)
		S.go(0, w, x - s * (wide(W) + wide(L) + 0.1), 0, 0.3)
		S.clip(0.4, w, if big(W) == "kick" then "kick" else "slam")
		flourish(S, 0.4, w)
		S.hit(0.4, w, 1.45)
		S.act(0.42, "slam", l, { dur = 0.09 }) -- камнем вниз
		S.fall(0.56, l, L.x + s * 0.3, 0, 0.42, 0.8)
	end,
	function(S, w, l, W, L, s) -- зашёл за спину, а там пятка
		S.act(0, "name", w, { text = "heel" })
		S.go(0, l, W.x, 1.6, 0.26)
		S.go(0.26, l, W.x - s * (wide(W) + wide(L) + 0.1), 0.2, 0.2)
		S.act(0.3, "back", w, { dur = 0.5 }) -- бьёт не глядя
		S.clip(0.54, w, "kick")
		S.hit(0.54, w, 1.35)
		S.fall(0.54, l, L.x + s * 0.5, 0, 0.62, 3, 2) -- летит через голову обратно
	end,
}
local hitFar: { Make } = {
	function(S, w, l, W, L, s) -- два мимо, третий с упреждением
		S.act(0, "name", w, { text = "lead" })
		local beam = W.kind == "beam" or W.kind == "swarm"
		S.go(0, l, L.x - s * 0.5, -1.6, 0.24)
		S.go(0.24, l, L.x - s * 1.4, 1.5, 0.34)
		S.clip(0.16, w, strike(W))
		flourish(S, 0.16, w)
		if not beam then
			S.act(0.08, "stray", w, { dur = 0.28, x = L.x + s * 2.5, z = -0.7, kind = W.kind })
			S.act(0.2, "stray", w, { dur = 0.28, x = L.x + s * 2.5, z = 0.9, kind = W.kind })
		end
		send(S, if beam then 0.14 else 0.34, w, if beam then 0.44 else 0.24)
		S.hit(0.58, w, 1.25)
		S.fall(0.58, l, L.x + s * 1.5, 0.4, 0.5, 1.2, 1)
	end,
	function(S, w, l, W, L, s) -- перепрыгнул первый, приземлился на второй
		S.act(0, "name", w, { text = "skeet" })
		S.go(0.04, l, L.x - s * 1.8, 0, 0.5, 2.9, 1)
		S.clip(0.2, w, strike(W))
		flourish(S, 0.2, w)
		send(S, 0.26, w, 0.2)
		S.hit(0.46, w, 1.4)
		S.fall(0.48, l, L.x + s * 1.9, 0, 0.6, 2.2, 2)
	end,
}

----------------------------------------------------------------- «Закройся» против «Бей»
local guard: { Make } = {
	function(S, w, l, W, L, s) -- отбил и толкнул
		S.act(0, "name", w, { text = "parry" })
		S.clip(0.12, w, "guard", true)
		S.go(0, l, near(S, w, l, s), 0, 0.24)
		S.clip(0.26, l, big(L))
		S.act(0.26, "block", w, { power = 1 })
		S.go(0.27, l, W.x + s * (wide(W) + wide(L) + 1), 0, 0.2, 0.25)
		S.go(0.4, w, near(S, l, w, -s), 0, 0.2)
		S.clip(0.62, w, "kick")
		S.hit(0.62, w, 1.2)
		S.fall(0.62, l, L.x + s * 1.2, 0, 0.5, 1)
	end,
	function(S, w, l, W, L, s) -- удар отскочил в лоб самому
		S.act(0, "name", w, { text = "bonk" })
		S.clip(0.12, w, "guard", true)
		S.go(0, l, near(S, w, l, s), 0, 0.26)
		S.clip(0.28, l, big(L))
		S.act(0.28, "block", w, { power = 1.3 })
		S.act(0.3, "spin", l, { dur = 0.4, turns = 1.5 })
		S.hit(0.6, w, 1.1)
		S.fall(0.62, l, W.x + s * (wide(W) + wide(L) + 1.7), 0, 0.4, 0.5)
		S.clip(0.95, w, "taunt")
	end,
	function(S, w, l, W, L, s) -- поймал, поднял и приложил
		S.act(0, "name", w, { text = "throw" })
		S.clip(0.1, w, "guard")
		S.go(0, l, near(S, w, l, s), 0, 0.24)
		S.clip(0.24, l, big(L))
		S.act(0.24, "block", w, { power = 0.8 })
		S.act(0.27, "lift", l, { dur = 0.3, x = W.x, up = W.h + 0.3 })
		S.clip(0.72, w, "slam")
		S.act(0.58, "drop", l, { dur = 0.14, x = W.x + s * (wide(W) + wide(L) + 0.2) })
		S.hit(0.72, w, 1.5)
		S.fall(0.74, l, L.x, 0, 0.44, 1)
	end,
}
local guardFar: { Make } = {
	function(S, w, l, W, L, s) -- снаряд вернулся хозяину
		S.act(0, "name", w, { text = "return" })
		S.clip(0.1, w, "guard", true)
		S.clip(0.12, l, strike(L))
		S.act(0.12, if L.kind == "beam" then "beam" elseif L.kind == "swarm" then "swarm" else "shot", l, { dur = 0.22, kind = L.kind, on = w, main = false })
		S.act(0.34, "block", w, { power = 1.1 })
		S.act(0.36, "return", w, { dur = 0.24, kind = L.kind, on = l, main = true })
		S.hit(0.6, w, 1.2)
		S.fall(0.6, l, L.x + s * 1.2, 0, 0.5, 1, 1)
	end,
	function(S, w, l, W, L, s) -- идёт сквозь огонь за щитом и бьёт
		S.act(0, "name", w, { text = "march" })
		S.clip(0.08, w, "guard", true)
		S.clip(0.12, l, strike(L))
		S.act(0.12, if L.kind == "swarm" then "swarm" else "beam", l, { dur = 0.42, kind = L.kind, on = w, main = false })
		S.go(0.1, w, near(S, l, w, -s), 0, 0.5)
		S.act(0.24, "block", w, { power = 0.6 })
		S.act(0.42, "block", w, { power = 0.6 })
		S.clip(0.74, w, big(W))
		flourish(S, 0.74, w)
		S.hit(0.74, w, 1.3)
		S.fall(0.74, l, L.x + s * 1.4, 0, 0.46, 1.1)
	end,
}

----------------------------------------------------------------- «Обойди» против «Закройся»
local dodge: { Make } = {
	function(S, w, l, W, L, s) -- перекатился за спину
		S.act(0, "name", w, { text = "behind" })
		S.clip(0.1, l, "guard", true)
		S.clip(0.12, w, "dodge")
		S.go(0, w, L.x - s * 0.6, 1.6, 0.26, 0, 1)
		S.go(0.26, w, near(S, l, w, s), 0.2, 0.16)
		S.clip(0.56, w, big(W))
		flourish(S, 0.56, w)
		S.hit(0.56, w, 1.15)
		S.fall(0.56, l, L.x - s * 0.9, -0.5, 0.36, 0.5)
		S.go(0.86, w, L.x - s * 3.4, 0.2, 0.42, L.h + 0.9, 1) -- перепрыгнул обратно
	end,
	function(S, w, l, W, L, s) -- прыгнул на голову
		S.act(0, "name", w, { text = "stomp" })
		S.clip(0.1, l, "guard", true)
		S.act(0.02, "lift", w, { dur = 0.4, x = L.x, up = L.h, arc = 1.6 })
		S.hit(0.44, w, 1.15)
		S.act(0.44, "squash", l, { power = 1 })
		S.act(0.46, "bounce", w, { dur = 0.46, x = L.x - s * 3.2, up = 1.8, turns = 1 })
		S.clip(0.5, l, "stun")
	end,
	function(S, w, l, W, L, s) -- качнул влево, ударил справа
		S.act(0, "name", w, { text = "feint" })
		S.clip(0.1, l, "guard", true)
		S.go(0, w, near(S, l, w, -s, 0.5), -1.2, 0.2)
		S.act(0.1, "turn", l, { dur = 0.5, z = -1.4 }) -- щит повёрнут не туда
		S.go(0.24, w, near(S, l, w, -s, 0.1), 1.1, 0.2)
		S.clip(0.58, w, big(W))
		flourish(S, 0.58, w)
		S.hit(0.58, w, 1.2)
		S.fall(0.58, l, L.x + s * 1.1, -1.1, 0.44, 0.9)
	end,
}
-- телепорт: четверть секунды его нет, потом он за спиной или над головой и сразу бьёт
local blink: { Make } = {
	function(S, w, l, W, L, s)
		S.act(0, "name", w, { text = "blink" })
		S.clip(0.1, l, "guard", true)
		S.blink(0.04, w, near(S, l, w, s), 0.25)
		S.clip(0.52, w, big(W))
		S.hit(0.52, w, 1.25)
		S.fall(0.52, l, L.x - s * 1.6, -0.3, 0.46, 1, 1)
		S.go(1, w, L.x + s * 0.6, 0.2, 0.3)
	end,
	function(S, w, l, W, L, s)
		S.act(0, "name", w, { text = "above" })
		S.clip(0.1, l, "guard", true)
		S.blink(0.04, w, L.x, 0, L.h + 1.5)
		S.act(0.32, "drop", w, { dur = 0.14, x = L.x, up = L.h })
		S.hit(0.46, w, 1.25)
		S.act(0.46, "squash", l, { power = 1 })
		S.act(0.48, "bounce", w, { dur = 0.46, x = L.x - s * 3.2, up = 1.8, turns = 1 })
		S.clip(0.52, l, "stun")
	end,
}
local dodgeFar: { Make } = {
	function(S, w, l, W, L, s) -- вышел сбоку от щита
		S.act(0, "name", w, { text = "flank" })
		S.clip(0.1, l, "guard", true)
		S.go(0, w, L.x - s * 2.4, 1.8, 0.36, 0, 1)
		S.clip(0.46, w, strike(W))
		flourish(S, 0.46, w)
		send(S, 0.44, w, 0.18)
		S.hit(0.62, w, 1.15)
		S.fall(0.62, l, L.x + s * 0.7, -1.4, 0.44, 0.8)
	end,
	function(S, w, l, W, L, s) -- навесом через щит
		S.act(0, "name", w, { text = "lob" })
		S.clip(0.1, l, "guard", true)
		S.go(0, w, W.x - s * 0.4, 0, 0.3, 1.8)
		S.clip(0.26, w, strike(W))
		flourish(S, 0.26, w)
		if W.kind == "beam" or W.kind == "swarm" then
			send(S, 0.3, w, 0.36)
		else
			S.act(0.26, "shot", w, { dur = 0.4, kind = W.kind, on = l, up = 3, main = true })
		end
		S.hit(0.66, w, 1.15)
		S.act(0.66, "squash", l, { power = 0.8 })
		S.clip(0.72, l, "stun")
	end,
}

----------------------------------------------------------------- одинаковые приказы
-- Ничья — отдельная шутка: одинаковые приказы сталкиваются, путаются или пролетают мимо друг друга.
local same: { [string]: { Make } } = {
	hit = {
		function(S, w, l, W, L, s) -- столкнулись лбами, постояли со звёздами и сели
			S.act(0, "name", 0, { text = "heads" })
			local m = (W.x + L.x) / 2
			S.clip(0.3, w, "charge")
			S.clip(0.3, l, "charge")
			S.go(0, w, m - s * (wide(W) + 0.02), 0, 0.3)
			S.go(0, l, m + s * (wide(L) + 0.02), 0, 0.3)
			S.act(0.3, "heads", 0, { x = m, power = 1 })
			S.hit(0.31, w, 0.6)
			S.hit(0.32, l, 0.6)
			S.act(0.36, "dizzy", w, { dur = 0.95 })
			S.act(0.36, "dizzy", l, { dur = 1 })
			S.go(0.36, w, m - s * (wide(W) + 0.7), 0, 0.3)
			S.go(0.36, l, m + s * (wide(L) + 0.7), 0, 0.3)
			S.fall(0.94, w, m - s * (wide(W) + 1.5), 0, 0.26, 0.35)
			S.fall(1.04, l, m + s * (wide(L) + 1.5), 0, 0.26, 0.35)
		end,
		function(S, w, l, W, L, s) -- сцепились: туда, обратно, туда — и отлетели
			S.act(0, "name", 0, { text = "lock" })
			local m = (W.x + L.x) / 2
			local function both(t: number, x: number, dur: number)
				S.go(t, w, x - s * (wide(W) + 0.05), 0, dur)
				S.go(t, l, x + s * (wide(L) + 0.05), 0, dur)
			end
			both(0, m, 0.26)
			S.clip(0.28, w, "jab", true)
			S.clip(0.28, l, "jab", true)
			S.act(0.28, "lock", 0, { x = m, dur = 0.72 })
			both(0.32, m + s * 0.8, 0.2)
			both(0.54, m - s * 0.8, 0.24)
			both(0.8, m + s * 0.35, 0.18)
			S.act(1, "bump", 0, { x = m })
			S.hit(1, w, 0.6)
			S.hit(1.01, l, 0.6)
			S.fall(1.02, w, W.x - s * 0.4, 0, 0.34, 0.9)
			S.fall(1.02, l, L.x + s * 0.4, 0, 0.34, 0.9)
		end,
		function(S, w, l, W, L, s) -- оба промахнулись, пролетели мимо и вернулись от канатов
			S.act(0, "name", 0, { text = "whiff" })
			S.go(0, w, L.x, 1.1, 0.4)
			S.go(0, l, W.x, -1.1, 0.4)
			S.clip(0.24, w, big(W))
			S.clip(0.24, l, big(L))
			S.act(0.2, "twirl", w, { dur = 0.34, turns = 2 })
			S.act(0.2, "twirl", l, { dur = 0.34, turns = 2 })
			S.act(0.4, "back", w, { dur = 0.42 }) -- где он?
			S.act(0.4, "back", l, { dur = 0.42 })
			S.act(0.46, "say", w, { text = "?" })
			S.go(0.84, w, (W.x + L.x) / 2 + s * (wide(W) + 0.02), 0, 0.2)
			S.go(0.84, l, (W.x + L.x) / 2 - s * (wide(L) + 0.02), 0, 0.2)
			S.act(1.04, "bump", 0, { x = (W.x + L.x) / 2 })
			S.hit(1.04, w, 0.6)
			S.hit(1.05, l, 0.6)
			S.go(1.08, w, W.x, 0.6, 0.4, 1.3, 1)
			S.go(1.08, l, L.x, -0.6, 0.4, 1.3, 1)
		end,
		function(S, w, l, W, L, s) -- одновременно в нос, постояли и упали
			S.act(0, "name", 0, { text = "cross" })
			local m = (W.x + L.x) / 2
			S.go(0, w, m - s * (wide(W) + 0.1), 0.15, 0.28)
			S.go(0, l, m + s * (wide(L) + 0.1), -0.15, 0.28)
			S.clip(0.32, w, "jab", true)
			S.clip(0.32, l, "jab", true)
			S.hit(0.32, w, 0.8)
			S.hit(0.33, l, 0.8)
			S.fall(0.62, w, m - s * (W.r + 1.6), 0, 0.4, 0.2)
			S.fall(0.74, l, m + s * (L.r + 1.6), 0, 0.4, 0.2)
		end,
	},
	guard = {
		function(S, w, l, W, L, s) -- выглянули и стукнулись щитами
			S.act(0, "name", 0, { text = "peek" })
			local m = (W.x + L.x) / 2
			S.clip(0.1, w, "guard", true)
			S.clip(0.1, l, "guard", true)
			S.go(0.15, w, m - s * (W.r + 0.35), 0, 0.42)
			S.go(0.15, l, m + s * (L.r + 0.35), 0, 0.42)
			S.act(0.58, "bump", 0, { x = m })
			S.go(0.6, w, W.x, 0, 0.36, 0.4)
			S.go(0.6, l, L.x, 0, 0.36, 0.4)
		end,
		function(S, w, l) -- стоят. Кто-то зевнул
			S.act(0, "name", 0, { text = "yawn" })
			S.clip(0.1, w, "guard", true)
			S.clip(0.1, l, "guard", true)
			S.act(0.45, "say", w, { text = "…" })
			S.clip(0.9, l, "taunt")
			S.act(0.8, "say", l, { text = "?" })
		end,
	},
	dodge = {
		function(S, w, l, W, L, s) -- вкатились друг в друга и запутались
			S.act(0, "name", 0, { text = "tangle" })
			local m = (W.x + L.x) / 2
			S.clip(0.1, w, "dodge")
			S.clip(0.1, l, "dodge")
			local r = math.min(1, (wide(W) + wide(L)) * 0.32)
			S.go(0, w, m - s * r, 0, 0.24, 0.2, 1)
			S.go(0, l, m + s * r, 0, 0.24, 0.2, 1)
			S.act(0.22, "tangle", 0, { x = m, dur = 0.62 })
			for k = 1, 4 do -- клубок: меняются местами с кувырками
				local x, z = math.cos(k * math.pi / 2) * r, math.sin(k * math.pi / 2) * r
				S.go(0.1 + k * 0.15, w, m - s * x, z, 0.15, 0.35, 1)
				S.go(0.1 + k * 0.15, l, m + s * x, -z, 0.15, 0.35, 1)
			end
			S.act(0.86, "bump", 0, { x = m })
			S.hit(0.86, w, 0.45)
			S.hit(0.87, l, 0.45)
			S.fall(0.88, w, W.x + s * 0.4, 0.3, 0.36, 1.2)
			S.fall(0.88, l, L.x - s * 0.4, -0.3, 0.36, 1.2)
		end,
		function(S, w, l, W, L, s) -- как в коридоре: оба влево, оба вправо, оба влево
			S.act(0, "name", 0, { text = "corridor" })
			local m = (W.x + L.x) / 2
			local x, y = m - s * (wide(W) + 0.45), m + s * (wide(L) + 0.45)
			S.go(0, w, x, 1.2, 0.22)
			S.go(0, l, y, 1.2, 0.22)
			S.act(0.2, "say", w, { text = "Проходи" })
			S.go(0.34, w, x, -1.2, 0.18, 0.15)
			S.go(0.34, l, y, -1.2, 0.18, 0.15)
			S.act(0.52, "say", l, { text = "Нет, ты" })
			S.go(0.66, w, x, 1.2, 0.16, 0.15)
			S.go(0.66, l, y, 1.2, 0.16, 0.15)
			S.go(0.88, w, m - s * wide(W), 0.4, 0.12)
			S.go(0.88, l, m + s * wide(L), 0.4, 0.12)
			S.act(1, "bump", 0, { x = m })
			S.hit(1, w, 0.45)
			S.hit(1.01, l, 0.45)
			S.go(1.05, w, W.x, 0, 0.4, 0.6)
			S.go(1.05, l, L.x, 0, 0.4, 0.6)
		end,
		function(S, w, l, W, L, s) -- обошли друг друга и столкнулись спинами
			S.act(0, "name", 0, { text = "backs" })
			local m = (W.x + L.x) / 2
			S.clip(0.1, w, "dodge")
			S.clip(0.1, l, "dodge")
			S.go(0, w, m + s * 1.7, 1.2, 0.24)
			S.go(0, l, m - s * 1.7, -1.2, 0.24)
			S.go(0.26, w, m - s * (wide(W) + 0.05), 0, 0.2)
			S.go(0.26, l, m + s * (wide(L) + 0.05), 0, 0.2)
			S.act(0.46, "bump", 0, { x = m })
			S.hit(0.46, w, 0.45)
			S.hit(0.47, l, 0.45)
			S.go(0.5, w, W.x, 0, 0.4, 1)
			S.go(0.5, l, L.x, 0, 0.4, 1)
		end,
	},
}
local bothFar: { Make } = {
	function(S, w, l, W, L) -- снаряды встретились
		S.act(0, "name", 0, { text = "meet" })
		local m = (W.x + L.x) / 2
		for _, i in { w, l } do
			S.clip(0.14, i, strike(S.b[i]))
			S.act(0.14, if S.b[i].kind == "beam" then "beam" else "stray", i, { dur = 0.24, x = m, z = 0, kind = S.b[i].kind, on = 0 })
		end
		S.act(0.38, "clash", 0, { x = m, power = 1.7 })
		S.hit(0.42, w, 0.6)
		S.hit(0.43, l, 0.6)
		S.fall(0.42, w, W.x + (if W.x < L.x then -1 else 1), 0, 0.42, 0.6)
		S.fall(0.42, l, L.x + (if W.x < L.x then 1 else -1), 0, 0.42, 0.6)
	end,
	function(S, w, l, W, L, s) -- попали оба
		S.act(0, "name", 0, { text = "trade" })
		S.clip(0.14, w, strike(W))
		flourish(S, 0.14, w)
		S.clip(0.2, l, strike(L))
		send(S, 0.14, w, 0.3)
		send(S, 0.2, l, 0.3)
		S.hit(0.44, w, 0.7)
		S.hit(0.5, l, 0.7)
		S.fall(0.45, l, L.x + s, 0, 0.4, 0.6)
		S.fall(0.51, w, W.x - s, 0, 0.4, 0.6)
	end,
}
local rushFar: { Make } = { -- один бежит, другой стреляет (w — ближний бой)
	function(S, w, l, W, L, s)
		S.act(0, "name", 0, { text = "rush" })
		S.clip(0.12, l, strike(L))
		send(S, 0.12, l, 0.18)
		S.go(0, w, near(S, l, w, -s), 0, 0.42)
		S.hit(0.3, l, 0.6)
		S.clip(0.46, w, big(W))
		flourish(S, 0.46, w)
		S.hit(0.46, w, 0.8)
		S.fall(0.46, l, L.x + s, 0, 0.42, 0.7)
		S.go(0.6, w, W.x, 0, 0.42, 0.5)
	end,
}
-- враг спит, сидит в клетке или стоит столбом: подошёл, примерился, ударил
local free: { Make } = {
	function(S, w, l, W, L, s)
		S.act(0, "name", w, { text = "free" })
		if W.far then
			S.clip(0.4, w, strike(W))
			flourish(S, 0.4, w)
			send(S, 0.36, w, 0.24)
		else
			S.go(0, w, near(S, l, w, -s), 0, 0.36)
			S.clip(0.6, w, strike(W))
			flourish(S, 0.6, w)
		end
		S.hit(0.6, w, 1.3)
		S.fall(0.6, l, L.x + s * 1.2, 0, 0.5, 0.9)
		S.go(0.9, w, W.x, 0, 0.4)
	end,
}
-- «Бей» прошёл насквозь
local through: { Make } = {
	function(S, w, l, W, L, s)
		S.act(0, "name", w, { text = "through" })
		S.clip(0.36, w, big(W))
		flourish(S, 0.36, w)
		S.go(0.04, w, L.x + s * 1.9, 0, 0.44)
		S.act(0.3, "pass", l, { dur = 0.4 })
		S.act(0.5, "say", w, { text = "?" })
		S.go(0.8, w, W.x, 1.4, 0.5)
	end,
}
local mute: { Make } = {
	function(S)
		S.act(0, "name", 0, { text = "loading" })
		S.act(0, "load", 0, { dur = 1 })
	end,
}

----------------------------------------------------------------- выбор
-- why: nil, "ghosting" (прошёл насквозь), "mute". win 0 — ничья.
local function pool(win: number, orders: { string }, b: { Body }, why: string?): ({ Make }, number)
	if why == "mute" then
		return mute, 1
	elseif why == "ghosting" then
		return through, win
	elseif win == 0 then
		local o = orders[1]
		if o == "hit" and (b[1].far or b[2].far) then
			return if b[1].far and b[2].far then bothFar else rushFar, if b[1].far then 2 else 1
		end
		return same[o] or same.guard, 1
	end
	local W, L = b[win], b[3 - win]
	if L.still then
		return free, win
	elseif orders[win] == "hit" then
		return if W.far then hitFar else hit, win
	elseif orders[win] == "guard" then
		return if L.far then guardFar elseif W.still then { guard[2] } else guard, win
	end
	return if W.far then dodgeFar else dodge, win
end
-- Кто выиграл, видно без надписей: победитель замер в позе удара, проигравший отлетел дальше.
local function part(steps: { Step }, w: number, l: number, x: number, at: number)
	for _, p in steps do
		if p.who == w and p.t > at and p.t < at + Moves.POSE and (p.k == "go" or p.k == "clip" or p.k == "blink") then
			p.t = at + Moves.POSE
		elseif p.who == l and p.k == "go" and p.t >= at and p.t <= at + 0.2 then
			p.x = math.clamp(p.x :: number + (if p.x :: number >= x then 1 else -1) * 0.9, -Moves.X, Moves.X)
			p.up = math.max(p.up or 0, 0.8)
		end
	end
end
function Moves.count(win: number, orders: { string }, b: { Body }, why: string?): number
	return #pool(win, orders, b, why)
end
function Moves.plan(win: number, orders: { string }, b: { Body }, pick: number, why: string?): Plan
	local list, w = pool(win, orders, b, why)
	local S = sheet(b)
	local l = 3 - w
	list = if b[w].blink and win > 0 and why == nil and not b[w].still then blink else list
	list[(pick - 1) % #list + 1](S, w, l, b[w], b[l], if b[l].x >= b[w].x then 1 else -1)
	if win > 0 and why == nil then
		local x, at = b[w].x, math.huge
		for _, p in S.steps do
			at = if p.k == "hit" and p.main and p.who == w then math.min(at, p.t) else at
		end
		for _, p in S.steps do
			x = if p.who == w and p.x and p.t < at and (p.k == "go" or p.k == "blink") then p.x else x
			if p.who == l and b[l].blink and p.k == "go" and p.t < 0.1 and not p.up then -- его приём тоже телепорт: появился, а его уже ждут
				p.k, p.dur = "blink", Moves.GONE
			end
		end
		part(S.steps, w, l, x, at)
	end
	table.sort(S.steps, function(p: Step, q: Step)
		return p.t < q.t
	end)
	local name, first, done = "", math.huge, 0
	for _, x in S.steps do
		if x.k == "name" then
			name = x.text :: string
		elseif x.k == "hit" and x.main then
			first = math.min(first, x.t)
		end
		done = math.max(done, x.t + (x.dur or 0))
	end
	return { name = name, steps = S.steps, hit = if first < math.huge then first else 0.4, done = done }
end

return Moves
