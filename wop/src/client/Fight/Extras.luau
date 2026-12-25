--!strict
-- Повторяющиеся номера для сбоев и джейлбрейков: помощник рядом, вещь над головой, вещи с неба, слова россыпью.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Loud = require("./Loud")
local Puppet = require("../Puppet") :: any
local Words = require("./Words")

type D = Duel.Duel
type A = Actor.Actor
local Extras = {}
local V = Vector3.new
local rnd = Random.new()

-- место у бойца: dx к врагу, dz к камере, y вверх — в единицах боя; лицом к камере
function Extras.at(d: D, who: number, dx: number, y: number, dz: number): CFrame
	local a = d.A[who]
	return d.cf * CFrame.new((a.x - a.side * dx) * d.u, (a.y + a.lift + y) * d.u, (a.z + dz * d.cam) * d.u) * CFrame.Angles(0, if d.cam > 0 then 0 else math.pi, 0)
end
function Extras.middle(d: D, y: number, dz: number): CFrame
	return d.cf * CFrame.new(0, y * d.u, dz * d.cam * d.u) * CFrame.Angles(0, if d.cam > 0 then 0 else math.pi, 0)
end

-- Вещь держится у бойца: y — над макушкой, bob — качается, spin — крутится
function Extras.over(d: D, who: number, thing: string, o: any, dur: number?): Acts.Act
	return Acts.add(d, dur or math.huge, function(x)
		local t = x.thing(o.name or thing, o.k or 1, o.color)
		return function(time: number)
			local a = d.A[who]
			if a.gone then
				return
			end
			local k = math.min(1, time / 0.22)
			k = 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
			local y = (if o.floor then 0 else a.h) + (o.y or 0) + math.sin(time * 3.2) * (o.bob or 0)
			Acts.put(t, Extras.at(d, who, o.dx or 0, y, o.dz or 0) * CFrame.Angles(o.tilt or 0, time * (o.spin or 0) + (o.yaw or 0), time * (o.roll or 0)), k)
		end
	end)
end

-- Ещё один боец рядом: двойник, копия, подмога. offset — позади и к камере.
function Extras.friend(d: D, who: number, f: any, k: number, back: number, dz: number, dur: number?): Acts.Act?
	if not d.near then
		return nil
	end
	local P = Puppet.new(f, d.u * k, d.folder)
	local a = d.A[who]
	local x, z = a.x + a.side * (back + 3), a.z + dz * d.cam
	local act = Acts.add(d, dur or math.huge, function()
		return function(t: number, _: number, dt: number)
			if a.gone then
				return
			end
			local tx, tz = a.x + a.side * back, a.z + dz * d.cam
			local m = 1 - math.exp(-dt * 5)
			local vx, vz = (tx - x) * m, (tz - z) * m
			x += vx
			z += vz
			Puppet.move(P, if dt > 0 then math.min(2, math.sqrt(vx * vx + vz * vz) / dt / 2) else 0)
			local foe = d.A[3 - who]
			local yaw = math.atan2(foe.x - x, foe.z - z + d.cam * 0.9)
			Puppet.step(P, d.cf * CFrame.new(V(x, math.abs(math.sin(t * 5 + back)) * 0.12, z) * d.u) * CFrame.Angles(0, yaw, 0), dt)
		end
	end);
	(act :: any).P = P
	act.done = function()
		Fx.puff((d.cf * CFrame.new(V(x, 1, z) * d.u)).Position, 6, Color3.fromHex("#fbf3e4"), d.u)
		Puppet.destroy(P)
	end
	return act
end

-- Вещь падает сверху на место over() и остаётся лежать до конца
function Extras.drop(d: D, thing: string, to: () -> CFrame, fall: number, stay: number, k: number, hit: () -> (), color: Color3?): Acts.Act
	return Acts.add(d, fall + stay, function(x)
		local t = x.thing(thing, k, color)
		local done = false
		return function(time: number)
			local q = math.min(1, time / fall)
			if q >= 1 and not done then
				done = true
				hit()
			end
			local since = time - fall
			local squash = if since > 0 and since < 0.25 then math.sin(since / 0.25 * math.pi) * 0.12 else 0
			local gone = if stay < math.huge and since > stay - 0.2 then math.max(0.02, (stay - since) / 0.2) else 1
			Acts.put(t, to() * CFrame.new(0, (1 - q * q) * 9 * d.u, 0), (1 - squash) * gone)
		end
	end)
end

-- Несколько вещей сыплются вокруг бойца
function Extras.rain(d: D, who: number, thing: string, n: number, k: number, dur: number): Acts.Act
	return Acts.add(d, dur, function(x)
		local list = {}
		for i = 1, n do
			list[i] = { t = x.thing(thing, k), at = i * 0.1, dx = (rnd:NextNumber() - 0.5) * 3.4, dz = (rnd:NextNumber() - 0.5) * 2, turn = rnd:NextNumber() * 6 }
		end
		return function(time: number)
			for _, r in list do
				local q = time - r.at
				local y = if q < 0 then 30 else 6 - 15 * q * q
				if y < 0.25 then -- отскочила и лежит
					local after = q - 0.62
					y = 0.25 + math.max(0, math.sin(math.min(1, after / 0.3) * math.pi) * 0.7)
				end
				Acts.put(r.t, Extras.at(d, who, r.dx, y - d.A[who].y, r.dz) * CFrame.Angles(q * 4 * (if y > 0.3 then 1 else 0), r.turn, 0), if time > dur - 0.25 then (dur - time) / 0.25 else 1)
			end
		end
	end)
end

-- Слова разлетаются от бойца и падают
function Extras.spill(d: D, who: number, words: { string }, color: Color3?)
	Words.heap(words, Duel.body(d, who, 0.95), V(0, 5, 0) * d.u, 0.55 * d.u, d.floor, 2.2, color)
end
-- Слово летит к точке за dur и пропадает
-- loud: слово крупное и главное сейчас, остальные надписи уступают ему место
function Extras.fling(d: D, text: string, from: Vector3, to: () -> Vector3, dur: number, h: number, color: Color3?, land: (() -> ())?, loud: boolean?)
	local tag: Words.Tag? = nil
	local slot: Loud.Slot? = nil
	local own = loud and d.near and (d.mine ~= nil or d.main)
	local function hide()
		if tag then
			Words.free(tag)
			tag = nil
		end
	end
	if own then
		slot = Loud.take(Loud.RANK.name, dur * 3 + 0.2, hide) -- в замедлении слово летит дольше
	end
	if slot or not own then
		tag = Words.take(text, from, h * d.u, color)
	end
	Acts.add(d, dur, function()
		return function(_: number, k: number)
			if tag then
				Words.put(tag, from:Lerp(to(), k * k) + V(0, math.sin(k * math.pi) * 1.5 * d.u, 0))
			end
		end
	end).done = function()
		hide()
		Loud.free(slot)
		if land then
			land()
		end
	end
end

function Extras.say(d: D, who: number, text: string, sec: number?)
	Fx.say(d.A[who], Duel.body(d, who, 1.12), text, sec or 1.9)
end

return Extras
