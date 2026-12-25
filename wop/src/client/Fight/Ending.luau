--!strict
-- Последний удар и победа: замедление, смешной конец по приёму (Finish) или россыпь слов, победитель празднует.
local Actor = require("./Actor")
local Cheers = require("./Cheers")
local Duel = require("./Duel")
local Finish = require("./Finish")
local Fx = require("../Fx")
local Play = require("./Play")
local Puppet = require("../Puppet") :: any
local State = require("../State")
local Strikes = require("./Strikes")
local Words = require("./Words")

type D = Duel.Duel
local Ending = {}
local V, WHITE = Vector3.new, Color3.new(1, 1, 1)

Play.ko = function(d: D, who: number, dir: Vector3)
	local a = d.A[who]
	if a.gone then
		return
	end
	if d.near then
		Duel.freeze(d, 0.14)
		Duel.slowly(d, 0.2, 1) -- последний удар тянется
		Duel.look(d, "ko", who, 2)
		Fx.tint(0.02, 0.22, -0.35, nil, 14)
	end
	Duel.sound(d, "gong", nil, 0.8)
	Puppet.mood(a.P, "dead")
	Duel.cue(d, 0.24, function()
		if a.gone then
			return
		end
		local mid = Duel.body(d, who, 0.5)
		Fx.say(a, nil)
		local name = if d.near then Finish.pick(d.fx.last) else nil
		if name then
			Fx.star(mid, WHITE, 3 * d.u, 12)
			Duel.punch(d, dir, 1.4)
			Duel.sound(d, "boom", 1.1, 0.8)
			d.fx.finale = d.t + Finish.play(d, who, name, d.fx.last, dir)
			if d.fx["chest" .. who] then
				d.fx["chest" .. who]:Destroy()
				d.fx["chest" .. who] = nil
			end
			Duel.show(d, { t = 0, k = "ko", who = who, v = {} })
			return
		end
		a.gone = true
		d.fx.finale = d.t + 1.6
		local parts = Puppet.shatter(a.P)
		local words = d.words[who]
		if d.near then
			Fx.shatter(parts, words, mid, dir + V(0, 0.4, 0), d.u, d.floor, State.color((if who == 1 then d.m.a else d.m.b).ai))
			Fx.star(mid, WHITE, 4 * d.u, 13)
			Fx.element(d.F.who[3 - who].el, mid, dir, 2, d.u)
			Fx.ring(Duel.point(d, a.x, 0.1, a.z), WHITE, 4.5 * d.u, 0.5)
			Duel.punch(d, dir, 1.6)
			Duel.sound(d, "crash", 0.8, 1)
			Duel.sound(d, "boom", 1.1, 0.8)
		else
			for _, p in parts do
				p:Destroy()
			end
		end
		if d.fx["chest" .. who] then
			d.fx["chest" .. who]:Destroy()
			d.fx["chest" .. who] = nil
		end
		Duel.show(d, { t = 0, k = "ko", who = who, v = {} })
	end)
end

function Ending.win(d: D, who: number, v: any)
	local till = d.fx.finale
	if till and d.t < till then -- сначала досмотрим конец
		Duel.cue(d, till - d.t, function()
			Ending.win(d, who, v)
		end)
		return
	end
	if d.near then
		Fx.tint(0, 0, 0)
	end
	local a, foe = d.A[who], d.A[3 - who]
	d.phase = "over"
	Words.sweep() -- дальше говорит итог
	Duel.show(d, { t = 0, k = "win", who = who, v = v })
	if not a.gone then
		a.still = true
		Puppet.mood(a.P, "happy")
		a.turned = { z = d.cam * 9, till = 9, back = false } -- лицом к зрителю
		-- щит в позах 2 и 3 закрывает лицо
		Actor.play(a, "win" .. (if table.find(a.f.kit or {}, "shield") then 1 else d.m.seed % 3 + 1), { fade = 0.12 })
	end
	if not foe.gone then -- по здоровью: проигравший стоит и переживает
		foe.still = true
		Puppet.mood(foe.P, "hurt")
		Actor.play(foe, "lose", { fade = 0.15, hold = true })
	end
	Duel.look(d, "win", who, 6)
	if d.near and Cheers.start(d, who, ((if who == 1 then d.m.a else d.m.b) :: any).cheer) then -- свой праздник вместо хлопушек
		Duel.sound(d, "cheer", nil, 0.9)
		return
	end
	-- хлопушки цвета своей ИИ
	local color = State.color((if who == 1 then d.m.a else d.m.b).ai)
	local paper = Fx.chip("box", Enum.Material.SmoothPlastic, V(0.26, 0.05, 0.16), { speed = 6, up = 15, grav = 7, drag = 1.6, flutter = true, life = 2.6, spin = 7 })
	for k = 1, 2 do
		Duel.cue(d, 0.15 + k * 0.3, function()
			local p = Duel.point(d, a.x + (k * 2 - 3) * 1.6, 0.3, a.z)
			Fx.throw(paper, p, V(0, 1, 0), 14, color, d.u)
			Fx.throw(paper, p, V(0, 1, 0), 8, Color3.fromHex("#ffd23c"), d.u)
			Duel.sound(d, "pop", 0.9 + k * 0.1, 0.8)
		end)
	end
	Duel.sound(d, "cheer", nil, 0.9)
end

Ending.strikes = Strikes
return Ending
