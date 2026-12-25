--!strict
-- Смешной конец по приёму добивания: унесло тапком, сплющило в наклейку, уехал на подушке. Боец уже не живёт сам — его ведёт сценка.
-- focus — точки, которые камера держит в кадре вместе с победителем (план finish).
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Items = require("./Items")
local Pool = require("./Pool")
local Puppet = require("../Puppet") :: any
local State = require("../State")

type D = Duel.Duel
type Last = { by: number, move: any, el: string, legend: boolean }
type Scene = { dur: number, text: string?, make: (x: Acts.Act, d: D, who: number, last: Last, dir: Vector3) -> (t: number, k: number, dt: number) -> () }
local Finish = {}
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn = CFrame.new, CFrame.Angles

-- место проигравшего: x от него наружу, y вверх, z к камере; лицом к зрителю
local function spot(d: D, who: number, x: number, y: number, z: number): CFrame
	return Extras.at(d, who, -x, y - d.A[who].y - d.A[who].lift, z)
end
local function smoke(d: D, p: Vector3, n: number, hex: string)
	Fx.puff(p, n, Color3.fromHex(hex), d.u, 0.9, 0.9)
end
-- вести живого бойца: середина тела в c, k — рост
local function hold(d: D, who: number, c: CFrame, k: number, dt: number)
	local a = d.A[who]
	Puppet.scale(a.P, k)
	Puppet.step(a.P, c * cf(0, -a.h * 0.5 * k * d.u, 0), dt)
	d.fx.focus = { c.Position }
end
-- развернуть к зрителю и поставить ровно: дальше тело разбирают на детали
local function face(d: D, who: number)
	Puppet.play(d.A[who].P, "idle", { fade = 0 })
	Puppet.step(d.A[who].P, spot(d, who, 0, 0, 0), 0.01)
end
local function wink(d: D, p: Vector3)
	Fx.star(p, WHITE, 3.4 * d.u, 4)
	Fx.star(p, Color3.fromHex("#ffd23c"), 2 * d.u, 8)
	Duel.sound(d, "chime", 1.7, 0.9)
end

local SCENES: { [string]: Scene } = {
	carry = { dur = 2.5, text = "Унесло!", make = function(x, d, who, last) -- вещь подхватила и унесла за трибуны, там блеснуло
		local u, item, gone = d.u, Items.thrown(last.move, d.A[3 - who].f), false
		local thing = x.thing(if item then item.key else "stone", 2.1, if item then item.color else nil)
		Puppet.play(d.A[who].P, "hurt_big", { hold = true, speed = 0.5 })
		return function(t: number, _: number, dt: number)
			local q = math.clamp(t / 1.3, 0, 1)
			local e = q * q * (2 - q)
			local c = spot(d, who, 5 * e, 1.6 + 5.4 * math.sin(e * 1.45), -14 * e) * turn(0, 0, -t * 7 * d.A[who].side)
			local k = 1 - e * 0.75
			if q < 1 then
				hold(d, who, c, k, dt)
				Acts.put(thing, c * cf(d.A[who].side * -1.1 * u * k, 0, 0.5 * u * k), k)
				if t % 0.12 < dt then
					smoke(d, c.Position, 1, "#fbf3e4")
				end
			elseif not gone then
				gone = true
				Puppet.scale(d.A[who].P, 0.01)
				Puppet.step(d.A[who].P, c, dt)
				Acts.put(thing, Pool.AWAY, 1)
				wink(d, c.Position)
			elseif t > 1.65 then -- блеснуло — и камера возвращается к победителю
				d.fx.focus = nil
			end
		end
	end },
	sticker = { dur = 2.4, text = "Теперь это наклейка", make = function(x, d, who) -- расплющило, отклеилась и спланировала на пол
		local a, u = d.A[who], d.u
		local mid = spot(d, who, 0, a.h * 0.5, 0)
		face(d, who)
		local parts, off = Puppet.shatter(a.P) :: { BasePart }, {} :: { CFrame }
		for i, p in parts do
			local at = mid:ToObjectSpace(p.CFrame)
			local n = at:VectorToObjectSpace(V(0, 0, 1)) -- поперёк какой стороны детали давим
			local s = p.Size
			local function thin(size: number, k: number): number
				return math.max(0.012 * u, size * (1.09 - math.min(1, math.abs(k))))
			end
			p.Size = V(thin(s.X, n.X), thin(s.Y, n.Y), thin(s.Z, n.Z))
			off[i] = cf(at.X * 1.1, at.Y, at.Z * 0.12) * at.Rotation
		end
		local card = x.bit("cyl", V(0.05 * u, (a.h + 0.7) * u, (a.h + 0.7) * u), Color3.fromHex("#ffd23c"), M.SmoothPlastic)
		Duel.sound(d, "thud", 1.5, 1)
		x.done = function()
			for _, p in parts do
				p:Destroy()
			end
		end
		return function(t: number)
			local stick = math.min(1, t / 0.12)
			local q = math.clamp((t - 0.75) / 1.1, 0, 1) -- постояла и поплыла листом
			local wave = math.sin(q * math.pi * 3) * (1 - q)
			local c = spot(d, who, wave * 1.3, a.h * 0.55 * (1 - q) + 0.12, q * 1.4) * turn(-q * q * 1.35, 0, wave * 0.35 + math.sin(t * 38) * 0.06 * (1 - math.min(1, t * 2.5)))
			for i, p in parts do
				Pool.shift(p, c * off[i])
			end
			Acts.size(card, V(0.05 * u, (a.h + 0.7) * u * stick, (a.h + 0.7) * u * stick))
			Acts.move(card, c * cf(0, 0, -0.12 * u) * turn(0, math.pi / 2, 0))
			d.fx.focus = { c.Position + V(0, 0.6 * u, 0) }
		end
	end },
	pillow = { dur = 2.4, text = "Уехал спать", make = function(x, d, who) -- уснул на подушке, и она увезла его с ринга
		local a, u, puffs = d.A[who], d.u, 0
		local pillow, z = x.thing("pillow", math.clamp(a.r * 1.5, 0.9, 1.7)), {}
		for i = 1, 3 do
			z[i] = { x.bit("box", V(0.5, 0.12, 0.12) * u, WHITE, M.Neon), x.bit("box", V(0.62, 0.12, 0.12) * u, WHITE, M.Neon), x.bit("box", V(0.5, 0.12, 0.12) * u, WHITE, M.Neon) }
		end
		Puppet.play(a.P, "sleep", { hold = true, fade = 0.1 })
		Puppet.mood(a.P, "sleepy")
		Duel.sound(d, "snore")
		return function(t: number, _: number, dt: number)
			local q = math.clamp((t - 0.7) / 1.7, 0, 1)
			local c = spot(d, who, q * q * 9, 0.05 + math.abs(math.sin(t * 9)) * 0.1 * math.min(1, q * 8), -0.4)
			Acts.put(pillow, c, Acts.env(t, 99, 0.2))
			Puppet.step(a.P, c * cf(0, a.r * 0.5 * u, 0) * turn(0, a.side * 1.9, 0), dt)
			for i, b in z do -- три буквы Z одна над другой
				local y = (t * 0.7 + i / 3) % 1
				local root = c * cf((0.8 + y) * u, (a.h * 0.8 + y * 1.4) * u, 0.4 * u)
				local s = 0.4 + y * 0.8
				Acts.move(b[1], root * cf(0, 0.24 * u * s, 0))
				Acts.move(b[2], root * turn(0, 0, 0.78))
				Acts.move(b[3], root * cf(0, -0.24 * u * s, 0))
			end
			if q > 0 and t - puffs > 0.14 then
				puffs = t
				smoke(d, (c * cf(-a.side * -1 * u, 0.2 * u, 0)).Position, 2, "#efe6d6")
			end
			d.fx.focus = { c.Position + V(0, 1.4 * u, 0) }
		end
	end },
	ash = { dur = 2.5, text = "Поджарился до корочки", make = function(x, d, who) -- чёрный, моргнул и осыпался своими словами
		local a, u, fell, puffs = d.A[who], d.u, false, 0
		local mid = Duel.body(d, who, 0.5)
		face(d, who)
		local eyes: { { at: CFrame, white: Pool.Bit, dot: Pool.Bit } } = {}
		for name in a.P.rig.index do
			if name:match("^eye") and #eyes < 4 then
				local place = d.cf.Rotation * turn(0, if d.cam > 0 then 0 else math.pi, 0) + Puppet.at(a.P, name).Position
				table.insert(eyes, { at = place, white = x.bit("ball", V(1, 1, 1), WHITE, M.SmoothPlastic), dot = x.bit("ball", V(1, 1, 1), Color3.fromHex("#17181b"), M.SmoothPlastic) })
			end
		end
		local parts, at = Puppet.shatter(a.P) :: { BasePart }, {} :: { CFrame }
		for i, p in parts do
			at[i] = p.CFrame
			p.Color, p.Material = Color3.fromHex(if i % 3 == 0 then "#3a3532" else "#262322"), M.Slate
		end
		d.fx.focus = { mid }
		x.done = function()
			if not fell then
				for _, p in parts do
					p:Destroy()
				end
			end
		end
		return function(t: number)
			if fell then
				return
			elseif t > 1.15 then
				fell = true
				for _, e in eyes do
					Acts.move(e.white, Pool.AWAY)
					Acts.move(e.dot, Pool.AWAY)
				end
				Fx.shatter(parts, d.words[who], mid, V(0, 0.15, 0), u, d.floor, State.color((if who == 1 then d.m.a else d.m.b).ai))
				smoke(d, mid, 14, "#4a4038")
				Duel.sound(d, "crash", 1.3, 0.7)
				return
			end
			local shake = if t > 0.7 then math.sin(t * 80) * 0.05 * u else 0
			for i, p in parts do
				Pool.shift(p, at[i] + V(shake, 0, 0))
			end
			local open = if t % 0.42 > 0.34 then 0.12 else 1 -- в саже видны одни глаза, и они моргают
			local s = math.clamp(a.h * 0.11, 0.24, 0.5) * u
			for _, e in eyes do
				Acts.size(e.white, V(s, s * open, s * 0.5))
				Acts.move(e.white, e.at * cf(shake, 0, s * 0.35))
				Acts.size(e.dot, V(s, s * open, s) * 0.42)
				Acts.move(e.dot, e.at * cf(shake, 0, s * 0.5))
			end
			if t - puffs > 0.1 then
				puffs = t
				smoke(d, mid + V(0, a.h * 0.45 * u, 0), 2, "#6b625a")
			end
		end
	end },
	swarm = { dur = 2.5, text = "Забрали с собой", make = function(x, d, who, last) -- рой подхватил за шиворот и утащил
		local a, u, item = d.A[who], d.u, if last.move.kind == "swarm" then Items.of(last.move) else nil
		local list = {}
		for i = 1, 9 do
			list[i] = if item then { t = x.thing(item.key, 0.8, item.color) } else { b = x.bit("ball", V(0.5, 0.5, 0.5) * u, if i % 3 == 0 then Color3.fromHex("#23262b") else Fx.color(last.el), M.SmoothPlastic) } :: any
		end
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.4 })
		Puppet.mood(a.P, "scared")
		Duel.sound(d, "wind", 1.5, 0.8)
		return function(t: number, _: number, dt: number)
			local q = math.clamp((t - 0.35) / 2, 0, 1)
			local e = q * q
			local c = spot(d, who, 4 * e + math.sin(t * 5) * 0.25, a.h * 0.5 + 8.5 * e, -6 * e) * turn(0, 0, math.sin(t * 7) * 0.28)
			hold(d, who, c, 1, dt)
			for i, b in list do
				local w = t * 6 + i * 0.7
				local p = c * cf(V(math.cos(w) * (a.r + 0.6), a.h * (0.35 + 0.12 * math.sin(i * 2)), math.sin(w) * (a.r + 0.6)) * u) * turn(0, w, math.sin(t * 20 + i) * 0.4)
				if b.t then
					Acts.put(b.t, p)
				else
					Acts.move(b.b, p)
				end
			end
		end
	end },
	deflate = { dur = 2.4, text = "Сдулся", make = function(_, d, who) -- прокусили: носится со свистом и падает маленьким
		local a, u, puffs, flat = d.A[who], d.u, 0, false
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.4 })
		Duel.sound(d, "slide", 1.6, 1)
		return function(t: number, _: number, dt: number)
			local q = math.clamp(t / 1.7, 0, 1)
			local live = 1 - q
			local x = math.sin(t * 7.5) * 2.6 * live + 0.8 * q
			local y = if q < 1 then a.h * 0.5 + math.abs(math.sin(t * 5.2)) * 4.2 * live else 0.35
			local c = spot(d, who, x, y, math.cos(t * 6) * 1.2 * live + q) * turn(0, t * 9 * live, t * 11 * live)
			hold(d, who, c, 1 - q * 0.72, dt)
			if t - puffs > 0.05 and q < 1 then
				puffs = t
				smoke(d, c.Position, 1, "#fbf3e4")
			elseif q >= 1 and not flat then
				flat = true
				Duel.sound(d, "pop", 1.6, 1)
				Puppet.squash(a.P, 1)
				Puppet.play(a.P, "lose", { hold = true })
				Fx.star(c.Position, WHITE, u, 6)
			end
		end
	end },
	ropes = { dur = 2.5, text = "Прямо в канаты", make = function(x, d, who) -- канаты спружинили, перелетел ринг и застрял вверх ногами
		local a, u, hits = d.A[who], d.u, 0
		local stars = {}
		for i = 1, 4 do
			stars[i] = x.thing("star", 0.55)
		end
		Puppet.play(a.P, "hurt_big", { hold = true, speed = 0.4 })
		local out = math.max(1.6, 6 - math.abs(a.x))
		return function(t: number, _: number, dt: number)
			local c: CFrame
			if t < 0.3 then
				local q = t / 0.3
				c = spot(d, who, out * q, a.h * 0.5 + math.sin(q * math.pi) * 0.6, 0) * turn(0, 0, -a.side * q * 1.4)
			elseif t < 0.5 then
				local q = (t - 0.3) / 0.2
				c = spot(d, who, out + math.sin(q * math.pi) * 0.9, a.h * 0.5, 0) * turn(0, 0, -a.side * 1.4)
			else
				local q = math.min(1, (t - 0.5) / 0.75)
				local far = out - 0.6
				c = spot(d, who, out - far * q, a.h * 0.5 + math.sin(q * math.pi) * 4, 1.4 * q) * turn(0, 0, a.side * (q * (4 * math.pi + math.pi + 1.4) - 1.4))
			end
			if t >= 0.3 and hits == 0 or t >= 1.25 and hits == 1 then
				hits += 1
				Duel.punch(d, V(0, -0.8, 0), 0.9)
				Duel.sound(d, if hits == 1 then "boot" else "thud", 0.8, 1)
				Fx.star(c.Position, WHITE, 2 * u, 9)
				smoke(d, c.Position - V(0, a.h * 0.3 * u, 0), 6, "#efe6d6")
				Puppet.squash(a.P, 1.1)
			end
			hold(d, who, c, 1, dt)
			for i, s in stars do
				local w = t * 5 + i / 4 * 6.28
				Acts.put(s, cf(c.Position + V(math.cos(w) * 1.3, a.h * 0.5 + 0.5, math.sin(w) * 1.3) * u), math.clamp((t - 1.3) * 5, 0.02, 1))
			end
		end
	end },
	cube = { dur = 2.4, text = "Заморожен до лучших времён", make = function(x, d, who) -- кубик льда скользит, крутится и встаёт набок
		local a, u, puffs = d.A[who], d.u, 0
		local w = a.r * 2 + 0.7
		local ice = x.bit("box", V(w, a.h + 0.5, w) * u, Fx.color("ice"), M.Glass, 0.5)
		local cap = x.bit("box", V(w + 0.1, 0.22, w + 0.1) * u, WHITE, M.SmoothPlastic)
		Puppet.play(a.P, "stun", { hold = true, speed = 0.05 })
		Puppet.mood(a.P, "scared")
		Duel.sound(d, "ice", 0.8, 1)
		return function(t: number, _: number, dt: number)
			local q = math.clamp((t - 0.45) / 1.6, 0, 1)
			local e = 1 - (1 - q) ^ 2
			local c = spot(d, who, 2.6 * e, a.h * 0.5 + 0.25, 1.2 * e) * turn(0, e * 8 * -a.side, math.sin(q * math.pi * 4) * 0.22 * (1 - q))
			hold(d, who, c, 1, dt)
			Acts.move(ice, c)
			Acts.move(cap, c * cf(0, (a.h * 0.5 + 0.3) * u, 0))
			if q > 0 and q < 1 and t - puffs > 0.1 then
				puffs = t
				smoke(d, c.Position - V(0, a.h * 0.5 * u, 0), 2, "#dff4ff")
			end
			if dt > 0 and t < 0.1 then
				Fx.element("ice", c.Position, V(0, 1, 0), 1.2, u)
			end
		end
	end },
}
Finish.scenes = SCENES
local OF: { [string]: string } = { throw = "carry", shot = "carry", slam = "sticker", heal = "pillow", shield = "pillow", counter = "pillow", beam = "ash", swarm = "swarm", bite = "deflate", kick = "ropes", charge = "ropes", melee = "ropes" }

-- nil — рассыпался на слова: рубящие удары, магия и всё, чем добили не приёмом
function Finish.pick(last: Last?): string?
	if not last or not last.move then
		return nil
	end
	local kind = last.move.kind
	if last.el == "ice" and (kind == "beam" or kind == "cast" or kind == "shot" and not Items.of(last.move)) then
		return "cube"
	end
	return OF[kind]
end

-- Начать сценку; возвращает её длину в секундах показа.
function Finish.play(d: D, who: number, name: string, last: Last, dir: Vector3): number
	local a, s = d.A[who], SCENES[name]
	a.gone = true
	Puppet.mood(a.P, "dizzy")
	Duel.look(d, "finish", 3 - who, s.dur + 0.4)
	local act: Acts.Act
	act = Acts.add(d, s.dur, function(x)
		return s.make(x, d, who, last, dir)
	end)
	local own = act.done
	act.done = function()
		if own then
			own()
		end
		Puppet.destroy(a.P)
		d.fx.focus = nil
	end
	if s.text then
		Duel.cue(d, 0.45, function()
			Duel.caption(d, State.tr(s.text :: string), State.color((if who == 1 then d.m.b else d.m.a).ai))
		end)
	end
	local foe = d.A[3 - who]
	Duel.cue(d, 0.35, function()
		if not foe.gone then
			foe.turned = { z = d.cam * 5, till = s.dur, back = false }
			Puppet.mood(foe.P, "happy")
			Actor.play(foe, "taunt", { fade = 0.15 })
		end
	end)
	return s.dur
end

return Finish
