--!strict
-- Один бой на сцене: свои часы (замирают на ударе, тянутся на последнем), очередь того, что должно случиться, двое бойцов и камера.
-- Числа считает общий Fight, здесь только показ. Что показано, лежит в hud: полосы жизни меняются вместе с ударом, а не раньше него.
local Actor = require("./Actor")
local Caption = require("./Caption")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Fx = require("../Fx")
local Look = require("./Look")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Pool = require("./Pool")
local State = require("../State")
local Types = require("@game/ReplicatedStorage/Shared/Types")

export type Bar = { hp: number, max: number, meter: number, will: number, el: string, star: string }
export type Duel = {
	id: number, m: Types.Match, F: any, place: number, cf: CFrame, u: number, folder: Folder, mine: number?, A: { Actor.Actor }, hud: { Bar },
	t: number, rate: number, stop: number, slow: { k: number, left: number }?, cues: { { t: number, fn: () -> () } }, busy: number, -- busy: до какой секунды показа идёт схватка
	phase: string, n: number, beat: Types.Beat?, beatAt: number, from: number, gone: number, theta: number, home: number, cam: number, near: boolean, skip: number,
	shot: { kind: string, who: number, left: number, t: number }?, kick: Vector3, shake: number, pending: { { Types.Event } }, pick: number, tellShown: number, birth: any, order: string?,
	last: boolean, main: boolean, words: { { string } }, fx: { [string]: any }, close: number?, lastWhy: number, floor: number,
}

local Duel = {}
local STAY = { 0, 0 }
Duel.on = function(_d: Duel, _k: string, _who: number, _v: any) end -- слушатель: кнопки, толпа

-- Оси боя у этого игрока. У базы в 13 стадах за кольцом стоит контейнер, поэтому снимаем с открытой стороны, от середины крыши:
-- свой боец первый — разворачиваем поле, второй — камера и так смотрит оттуда (d.cam = -1).
function Duel.stage(place: number, mine: number?): CFrame
	local cf = Places.ring(place)
	return if place > 0 and mine ~= 2 then cf * CFrame.Angles(0, math.pi, 0) else cf
end

function Duel.new(m: Types.Match, side: number?): Duel
	local folder = Instance.new("Folder")
	folder.Name = `Duel{m.id}`
	folder.Parent = workspace
	local F = Fight.new(m)
	local mine = if m.a.user == State.user and not m.a.ghost then 1 elseif m.b.user == State.user and not m.b.ghost then 2 else nil
	local cf, u = Duel.stage(m.place, mine), Places.unit(m.place)
	local ring = { cf = cf, u = u, folder = folder }
	local function bar(i: number): Bar
		local w = F.who[i]
		return { hp = w.hp, max = w.max, meter = w.meter, will = w.will, el = w.el, star = w.star }
	end
	local d: Duel = {
		id = m.id, m = m, F = F, place = m.place, cf = cf, u = u, folder = folder, mine = mine,
		A = { Actor.new(1, Look.of(m.a, F.who[1].f), ring), Actor.new(2, Look.of(m.b, F.who[2].f), ring) }, hud = { bar(1), bar(2) },
		t = 0, rate = 1, stop = 0, slow = nil, cues = {}, busy = 0, phase = "birth", n = 0, beat = nil, beatAt = 0, from = 0, gone = 0, theta = 0, home = 2.6, cam = side or 1, near = true, skip = 0,
		shot = nil, kick = Vector3.zero, shake = 0, pending = { {}, {} }, pick = m.seed % 97, tellShown = 0, birth = nil, order = nil, last = false, main = false,
		words = { m.a.prompt:split(" "), m.b.prompt:split(" ") }, fx = { keep = {} }, close = nil, lastWhy = 0, floor = cf.Position.Y,
	}
	return d
end

function Duel.destroy(d: Duel)
	for _, a in d.A do
		Actor.destroy(a)
		Fx.say(a, nil)
	end
	table.clear(d.cues)
	d.folder:Destroy()
end

-- через dt секунд показа
function Duel.cue(d: Duel, after: number, fn: () -> ())
	table.insert(d.cues, { t = d.t + math.max(0, after), fn = fn })
end
function Duel.point(d: Duel, x: number, y: number, z: number): Vector3
	return (d.cf:PointToWorldSpace(Vector3.new(x, y, z) * d.u))
end
function Duel.body(d: Duel, i: number, k: number): Vector3
	return Actor.point(d.A[i], d, k)
end
function Duel.sound(d: Duel, name: string, pitch: number?, loud: number?)
	if d.near then
		State.play(name, pitch, (loud or 1) * (if d.mine or d.place == 0 then 1 else 0.6))
	end
end
-- строка внизу кадра: только о бое, на который смотрим
function Duel.caption(d: Duel, text: string, color: Color3, must: boolean?)
	if d.near and (d.mine or d.main) then
		Caption.push(text, color, must)
	end
end
-- заказать камере план: who — за кем, dur — сколько держать
function Duel.look(d: Duel, kind: string, who: number, dur: number)
	d.shot = { kind = kind, who = who, left = dur, t = 0 }
end
function Duel.punch(d: Duel, dir: Vector3, power: number)
	d.kick += dir * power
	d.shake = math.max(d.shake, power)
end
function Duel.freeze(d: Duel, sec: number)
	d.stop = math.max(d.stop, sec)
end
function Duel.slowly(d: Duel, k: number, sec: number)
	d.slow = { k = k, left = sec }
end
function Duel.ring(d: Duel): any
	return d
end

-- клип, удар которого придётся через after секунд
function Duel.clip(d: Duel, i: number, clip: string, after: number, o: any?)
	local a = d.A[i]
	local wait, speed = Actor.lead(a, clip, after)
	local more: any = o or {}
	Duel.cue(d, wait, function()
		Actor.play(a, clip, { speed = speed, fade = more.fade or 0.08, hold = more.hold })
		if more.cut then
			a.cut = math.max(0.16, after - wait + 0.06)
		end
	end)
end

function Duel.step(d: Duel, dt: number): number
	-- часы: остановка кадра, замедление, обычный ход
	local want = 1
	if d.stop > 0 then
		d.stop -= dt
		want = 0.02
	elseif d.slow then
		d.slow.left -= dt
		want = d.slow.k
		if d.slow.left <= 0 then
			d.slow = nil
		end
	end
	d.rate = if want < d.rate then want else math.min(want, d.rate + dt * 9)
	local s = dt * d.rate
	d.t += s
	local i = 1
	while i <= #d.cues do
		local c = d.cues[i]
		if c.t <= d.t then
			table.remove(d.cues, i)
			c.fn()
			i = 1 -- дело могло заказать новое на ту же секунду
		else
			i += 1
		end
	end
	-- между стычками кружат: медленно и вокруг общей середины
	local walk = d.fx.walk -- окно выбора: кружат шире, наскакивают и отходят (Dance)
	d.theta = math.sin(State.now() * 0.55 + d.id) * 0.42 + (if walk then walk.turn else 0)
	local w1, w2 = if walk then walk[1] else STAY, if walk then walk[2] else STAY
	local cx, sx = math.cos(d.theta) * d.home, math.sin(d.theta) * d.home * 0.62
	local far = not d.near
	d.skip = (d.skip + 1) % 3
	if not far or d.skip == 0 then
		local k = if far then s * 3 else s
		Actor.step(d.A[1], d.A[2], { -cx - d.A[1].r * 0.4 + w1[1], -sx + w1[2] }, d.cam, d, k)
		Actor.step(d.A[2], d.A[1], { cx + d.A[2].r * 0.4 - w2[1], sx + w2[2] }, d.cam, d, k)
	end
	if d.shot then
		d.shot.left -= dt
		d.shot.t += dt
		if d.shot.left <= 0 then
			d.shot = nil
		end
	end
	return s
end

-- показать событие в полосах и сказать остальным
function Duel.show(d: Duel, e: Types.Event)
	local v = e.v
	local h = d.hud[e.who]
	if e.k == "hurt" then
		h.hp = v.hp or math.max(0, h.hp - v.d)
	elseif e.k == "heal" then
		h.hp = math.min(h.max, h.hp + v.d)
	elseif e.k == "meter" then
		h.meter = v.v
	elseif e.k == "will" then
		h.will = v.v
	elseif e.k == "rewind" then
		for i, x in d.hud do
			x.hp, x.meter, x.will = v.hp[i], v.meter[i], v.will[i]
		end
	end
	Duel.on(d, e.k, e.who, v)
end

Duel.pool = Pool
return Duel
