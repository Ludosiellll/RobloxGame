--!strict
-- Играет расписание стычки: шаги из Moves превращает в клипы, рывки, снаряды, остановку кадра, осколки и цифры.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Clashes = require("@game/ReplicatedStorage/Shared/data/Clashes")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Glitch = require("./Glitch")
local Items = require("./Items")
local Mark = require("./Mark")
local Moves = require("./Moves")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers")
local Power = require("./Power")
local Puppet = require("../Puppet") :: any
local Rim = require("./Rim")
local Shout = require("./Shout")
local State = require("../State")
local Strikes = require("./Strikes")
local Stuff = require("./Stuff")
local Things = require("./Things")
local Turns = require("./Turns")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Weight = require("./Weight")

type D = Duel.Duel
type Event = Types.Event
local Play = {}
Play.legend = function(_d: D, _who: number, _v: any, _dur: number) end -- ставит Fight/Legend
Play.ko = function(_d: D, _who: number, _dir: Vector3) end -- ставит Fight/Ending
local V, WHITE = Vector3.new, Color3.new(1, 1, 1)
local DUST = Color3.fromHex("#efe6d6")
local tr = State.tr

local function kindOf(d: D, i: number, order: string?): string
	local m = d.F.who[i].f.moves
	return if order and m[order] then m[order].kind else "melee"
end
local function elOf(d: D, i: number, order: string?): string
	local m = d.F.who[i].f.moves
	return if order and m[order] and m[order].el ~= "normal" then m[order].el else d.F.who[i].el
end

----------------------------------------------------------------------- удар дошёл
local WAY = { fire = "fire", water = "water", ice = "ice", electric = "electric", nature = "nature", metal = "hit_metal", dark = "dark", light = "light", poison = "poison", wind = "wind" }
-- power: 0.3 тычок … 1.5 приём, 2 легенда
function Play.land(d: D, on: number, dir: Vector3, power: number, el: string, k: number?)
	local a = d.A[on]
	local p = Duel.body(d, on, k or 0.58) - dir * a.r * 0.6 * d.u
	local by = d.A[3 - on]
	local push = if by then Weight.push(by.mass, a.mass) else 1 -- великан по коту отбрасывает, кот по великану едва качает
	if d.near then
		Fx.hit(a.f, p, dir, power, el, d.u)
		if power > 0.45 then
			Rim.show(d, on, WHITE, 0.1)
		end
		Puppet.shake(a.P, 0.4 + power * 0.6)
		Puppet.squash(a.P, 0.4 + power * 0.5)
		if dir.Y < 0.9 then -- не из-под ног
			Actor.recoil(a, math.clamp(0.35 + power * 0.55, 0.4, 1) * push)
		end
		Duel.freeze(d, if power < 0.45 then 0.045 else math.clamp((0.045 + power * 0.045) * (0.6 + 0.4 * push), 0.06, 0.14))
		Duel.punch(d, dir, power * (0.5 + 0.5 * push))
		local stuff = Stuff.of(a.f)
		Duel.sound(d, stuff.sound, 1.08 - power * 0.12, 0.5 + power * 0.4)
		if power > 0.7 then
			Duel.sound(d, "heavy", nil, 0.55 + power * 0.2)
		end
		if el ~= "normal" and power > 0.5 then
			Duel.sound(d, WAY[el] or el, nil, 0.7)
		end
	else
		Fx.star(p, Fx.color(el), d.u * power)
	end
end

-- Почему так вышло: одна фраза после стычки. Своему бойцу её называет ядро (strike.v.why, data/Clashes), зрителю — связь слов или сам расклад.
local WON = { hit = "Поймал на обходе", guard = "Закрылся и ответил", dodge = "Обошёл щит" }
local JOKE: { [string]: string } = { -- ничья: чем кончилась сценка
	heads = "Оба били: лбом в лоб", lock = "Оба били и сцепились", whiff = "Оба били, оба мимо",
	tangle = "Оба в обход: запутались", corridor = "Оба в обход: не разошлись", backs = "Оба в обход: спина к спине",
}
local EVEN = { hit = "Ударили разом", guard = "Оба закрылись", dodge = "Оба пошли в обход" }
local function reason(d: D, events: { Event }, win: number, order: string, scene: string): string
	if win == 0 and JOKE[scene] then
		return tr(JOKE[scene])
	end
	for _, e in events do
		local row = Clashes[e.v.why or ""]
		if row and (e.k == "strike" and e.who == d.mine or e.k == "draw") then
			return if State.lang == "en" then row[2] else row[1]
		end
	end
	if win > 0 and d.t - d.lastWhy > 9 then -- связь слов одна на бой, поэтому не чаще раза в несколько стычек
		for _, w in d.F.why do
			if w.who == win then
				d.lastWhy = d.t
				return tr(w.text)
			end
		end
	end
	return tr(if win > 0 then WON[order] or WON.hit else EVEN[order] or EVEN.hit)
end

-- урон из события: цифра, полоса, причина
function Play.hurt(d: D, e: Event)
	local v = e.v
	Duel.show(d, e)
	local head = Duel.body(d, e.who, 0.82)
	if v.d >= 0.5 then
		local mine = d.mine == e.who
		if not v.jab then -- удар обрывает реплику: цифра на неё не ложится
			Fx.say(d.A[e.who], nil)
		end
		Fx.float(head, "−" .. math.floor(v.d + 0.5), if v.big or v.legend or v.special then "big" else "num", if mine then Color3.fromHex("#ff8a78") else Color3.fromHex("#fff6e6"), d.A[e.who])
	end
	if v.lava then
		Duel.caption(d, tr("Лава"), Fx.color("fire"))
	end
end

local function release(d: D, by: number, dir: Vector3, power: number)
	for _, e in d.pending[by] do
		Play.hurt(d, e)
		if e.v.hp <= 0 then
			d.last = true
		end
	end
	table.clear(d.pending[by])
end

------------------------------------------------------------------------- шаги
local function dirOf(d: D, from: number, to: number): Vector3
	local a, b = d.A[from], d.A[to]
	local x = d.cf:VectorToWorldSpace(V(b.x - a.x, 0, (b.z - a.z) * 0.7))
	return if x.Magnitude > 0.05 then x.Unit else d.cf:VectorToWorldSpace(V(-b.side * -1, 0, 0))
end
local function hand(d: D, i: number): Vector3
	local a = d.A[i]
	local f = a.f
	return Actor.at(a, if f.plan == "biped" or f.plan == "thing" then "hand" else "face").Position
end
local function chest(d: D, i: number): () -> Vector3
	return function()
		return Duel.body(d, i, 0.55)
	end
end

-- s: шаг из Moves, more: приказы, сила и легенда сторон
local function moveOf(d: D, i: number, order: string?): any
	return if order then d.F.who[i].f.moves[order] else nil
end
Play.move = moveOf
local function wayOf(d: D, i: number, order: string?): number
	local m = moveOf(d, i, order)
	return if m then Moves.way(m.name) else 1
end
function Play.name(m: any): string
	return if State.lang == "en" then m.en else m.name
end
-- Вещь ближнего приёма вырастает в руке на замахе и пропадает после удара. Что и так в руке, второй раз не даём.
local function wield(d: D, who: number, order: string, lead: number)
	local a, m = d.A[who], moveOf(d, who, order)
	local item = Items.of(m)
	if not item or Moves.FAR[m.kind] or m.kind == "heal" or table.find(a.f.kit or {}, item.key) or d.fx["wield" .. who] then
		return
	end
	d.fx["wield" .. who] = true
	Acts.add(d, lead + 0.42, function(x)
		local t = x.thing(item.key, 1.25, item.color)
		return function(time: number)
			if not a.gone then
				local k = Acts.env(time, lead + 0.42, math.min(0.14, lead * 0.6))
				local hold = Actor.at(a, if a.f.plan == "biped" or a.f.plan == "thing" then "hand" else "face")
				Acts.put(t, CFrame.new(hold.Position + V(0, 0.5 * d.u, 0)) * hold.Rotation * CFrame.Angles(math.pi, 0, 0), math.max(0.02, k))
			end
		end
	end).done = function()
		d.fx["wield" .. who] = nil
	end
end
-- Чем попали, то отскакивает и ложится рядом: на лету вещь не разглядеть
local function rebound(d: D, on: number, item: Items.Item, dir: Vector3)
	local from = Duel.body(d, on, 0.7)
	local to = V(from.X, d.floor + 0.4 * d.u, from.Z) - dir * 1.9 * d.u + d.cf:VectorToWorldSpace(V(0, 0, d.cam * 1.1 * d.u))
	Acts.add(d, 1.5, function(x)
		local t = x.thing(item.key, 1.15, item.color)
		return function(time: number)
			local q = math.min(1, time / 0.5)
			local hop = if time > 0.5 and time < 0.75 then math.sin((time - 0.5) / 0.25 * math.pi) * 0.5 else 0
			local p = from:Lerp(to, q) + V(0, (math.sin(q * math.pi) * 2.2 + hop) * d.u, 0)
			Acts.put(t, CFrame.new(p) * CFrame.Angles(q * 9, 0.6, q * 5), if time > 1.3 then (1.5 - time) / 0.2 else 1)
		end
	end)
end

local RUN: { [string]: (d: D, s: any, more: any) -> () } = {}
-- Как он движется сам: робот на струе, ниндзя пропадает на полпути, громила приземляется так, что трясёт пол
local JET = { Color3.fromHex("#ff8a2b"), Color3.fromHex("#fff2a8") }
local function stride(d: D, who: number, mark: string, s: any)
	local a = d.A[who]
	local far = math.abs(s.x - a.x) + math.abs(s.z - a.z)
	if mark == "jet" and (far > 1 or (s.up or 0) > 0.4) then
		Duel.sound(d, "fire", 1.5, 0.4)
		Acts.add(d, s.dur, function(x)
			local b = { x.bit("wedge", V(0.1, 0.1, 0.1), JET[1], Enum.Material.Neon), x.bit("wedge", V(0.1, 0.1, 0.1), JET[2], Enum.Material.Neon) }
			return function(t: number)
				local foot = Duel.body(d, who, 0)
				for i, w in b do
					local long = (1.5 - i * 0.45) * (0.8 + 0.3 * math.sin(t * 90 + i)) * Acts.env(t, s.dur, 0.06) * d.u
					Acts.size(w, V((0.62 - i * 0.16) * d.u, math.max(0.05, long), (0.62 - i * 0.16) * d.u))
					Acts.move(w, CFrame.new(foot + V(0, -long * 0.4 + 0.15 * d.u, 0)) * CFrame.Angles(math.pi, i * 1.5, 0))
				end
			end
		end)
	elseif mark == "vanish" and far > 2 and s.dur > 0.2 then
		local function smoke()
			Fx.puff(Duel.body(d, who, 0.5), 8, Color3.fromHex("#4a4458"), d.u, 1.1, 1.1)
			Duel.sound(d, "pop", 0.6, 0.5)
		end
		smoke()
		Duel.cue(d, s.dur * 0.18, function()
			a.vanish = s.dur * 0.5
		end)
		Duel.cue(d, s.dur * 0.7, smoke)
	elseif mark == "stomp" then
		Duel.cue(d, s.dur, function()
			if not a.gone then
				Duel.punch(d, V(0, -1, 0), 0.18 + Weight.quake(a.mass) * 1.6)
				Duel.sound(d, "thud", 0.75, 0.6)
				Puppet.squash(a.P, 0.35)
				Fx.puff(Duel.point(d, a.x, 0.1, a.z), 6, DUST, d.u, 1.1, 1.3)
			end
		end)
	elseif mark == "wings" or mark == "float" then
		for i = 0, 2 do
			Duel.cue(d, s.dur * i / 3, function()
				if not a.gone then
					Fx.puff(Duel.body(d, who, 0.05), 2, if mark == "wings" then WHITE else Power.color(d, who), d.u, 0.7, 0.5)
				end
			end)
		end
	end
end
RUN.go = function(d: D, s: any)
	local a = d.A[s.who]
	local up, turns, mark = s.up, s.turns, ""
	if s.thrown then -- летит от чужого удара: чем тяжелее, тем ниже
		up = if up then up * math.clamp(a.mass ^ -0.4, 0.6, 1.35) else nil
	else
		up, turns, mark = Weight.step(a.f.way, up, turns)
	end
	if d.near and mark ~= "" and not a.gone then
		stride(d, s.who, mark, s)
	end
	Actor.go(a, s.x, s.z, s.dur, up, turns)
	if d.near then
		if (s.up or 0) > 0.8 then
			Duel.sound(d, "slide", 1.2, 0.35)
		elseif s.dur < 0.45 then
			Duel.sound(d, "swing", 0.8, 0.3)
		end
		Fx.puff(Duel.point(d, a.x, 0.15, a.z), 3, DUST, d.u, 0.7, 0.8)
	end
end
RUN.blink = function(d: D, s: any, more: any) -- телепорт: пропал здесь, появился там
	local a, el = d.A[s.who], elOf(d, s.who, more.orders[s.who])
	local color = Fx.color(if el == "normal" then "electric" else el)
	local function puff(x: number, y: number, z: number, pitch: number)
		if d.near then
			local p = Duel.point(d, x, y + a.h * 0.5, z)
			Fx.ring(Duel.point(d, x, y + 0.1, z), color, 1.7 * d.u, 0.3)
			Fx.puff(p, 7, color, d.u, 0.8, 1)
			Duel.sound(d, "pop", pitch, 0.8)
		end
	end
	puff(a.x, a.y, a.z, 0.7)
	a.vanish = s.dur
	Actor.go(a, s.x, s.z, s.dur, 0, 0, true, s.up)
	Duel.cue(d, s.dur, function()
		puff(s.x, s.up or 0, s.z, 1.2)
		Rim.show(d, s.who, color, 0.2)
	end)
end
RUN.clip = function(d: D, s: any, more: any)
	-- сюда попадаем заранее: more.after — сколько до удара
	Duel.clip(d, s.who, s.clip, more.after, { hold = s.hold, cut = s.clip ~= "guard" and s.clip ~= "stun" and s.clip ~= "taunt" and s.clip ~= "dodge" })
	local order = more.orders[s.who]
	if s.clip == "guard" then -- у каждого своя защита: сеть, глыба льда, стена огня
		Duel.cue(d, math.max(0, more.after - 0.12), function()
			Power.ward(d, s.who, 0.62)
		end)
	end
	if s.clip ~= "guard" and s.clip ~= "stun" and s.clip ~= "taunt" and s.clip ~= "dodge" and not d.A[s.who].still then
		Actor.wind(d.A[s.who], more.after, if s.who == more.win then 1.15 else 0.9)
	end
	if order and d.near and not s.hold and s.clip ~= "guard" and s.clip ~= "stun" and s.clip ~= "taunt" and s.clip ~= "dodge" then
		wield(d, s.who, order, more.after)
	end
	if s.clip == "bite" then
		Duel.sound(d, "roar", 1.1, 0.5)
	end
	if s.who == more.win and more.shot and s.t < more.shot - 0.05 and s.clip ~= "guard" and s.clip ~= "dodge" then -- стрелок стоит в позе выстрела, пока снаряд летит
		Duel.cue(d, more.after + 0.03, function()
			Actor.freeze(d.A[s.who], more.shot - s.t)
		end)
	end
end
-- Удар дошёл, а тела вплотную: проигравшего сразу отодвигаем, чтобы в остановленном кадре между ними был воздух
local function apart(d: D, by: number, on: number)
	local a, b = d.A[on], d.A[by]
	if a.still or math.abs(a.y - b.y) > 0.9 then
		return
	end
	local gap = a.x - b.x
	local side = if math.abs(gap) > 0.05 then math.sign(gap) else a.side
	local push = a.front + b.front + 0.35 - math.sqrt(gap * gap + (a.z - b.z) ^ 2)
	if push > 0 then
		a.x = math.clamp(a.x + side * push, -Moves.X, Moves.X)
		if a.path then
			a.path.x0 = a.x
		end
	end
end
-- Победитель стычки замер в позе удара, обведён своим цветом и доволен
local function triumph(d: D, who: number)
	local a = d.A[who]
	local face = a.P.moodName
	Actor.freeze(a, Moves.POSE)
	Rim.show(d, who, State.color((if who == 1 then d.m.a else d.m.b).ai), Moves.POSE)
	Puppet.mood(a.P, "proud")
	Duel.cue(d, 0.9, function()
		if not a.gone and a.P.moodName == "proud" then
			Puppet.mood(a.P, face)
		end
	end)
end
RUN.hit = function(d: D, s: any, more: any)
	more.landed = true
	local on = s.on
	local dir = dirOf(d, s.who, on)
	local power = s.power * more.power[s.who]
	local order = more.orders[s.who]
	Play.land(d, on, dir, power, elOf(d, s.who, order))
	local charge = d.fx.charge and d.fx.charge[s.who] -- настучал на рождении: первый удар зрелищнее, числа те же
	if d.near and (s.main ~= false or not more.struck) then
		more.struck = true
		Power.hit(d, s.who, on, dir, power * (if s.main == false then 0.6 else 0.85) + (charge or 0) * 0.7, elOf(d, s.who, order))
		if charge and s.main ~= false then
			d.fx.charge[s.who] = nil
			local color = Power.color(d, s.who)
			Fx.ring(Duel.point(d, d.A[on].x, 0.1, d.A[on].z), color, (3 + 4 * charge) * d.u, 0.6)
			Fx.star(Duel.body(d, on, 0.55), color, (2 + 3 * charge) * d.u, 13)
			Fx.element(elOf(d, s.who, order), Duel.body(d, on, 0.5), dir, 1 + 2 * charge, d.u)
			Duel.punch(d, dir, 0.8 * charge)
			Duel.sound(d, "boom", 1, 0.5 + 0.5 * charge)
		end
	end
	if more.legend[s.who] and d.near then
		Fx.element(elOf(d, s.who, order), Duel.body(d, on, 0.5), dir, 2.4, d.u)
		Fx.ring(Duel.point(d, d.A[on].x, 0.1, d.A[on].z), Fx.color(d.F.who[s.who].el), 4 * d.u, 0.5)
		Duel.sound(d, "boom", nil, 0.9)
	end
	local m = moveOf(d, s.who, order)
	d.fx.last = { by = s.who, move = m, el = elOf(d, s.who, order), legend = more.legend[s.who], trick = d.A[s.who].f.trick } -- чем добили: по нему выбирается финал
	if m and not more.said and d.near and (d.mine or d.main) and not more.legend[s.who] then
		more.said = true
		local text = Shout.line(Play.name(m))
		if more.win == 0 then -- ударили разом: оба приёма одной строкой
			text = `{Shout.big(Play.name(m))} × {Play.name(moveOf(d, on, more.orders[on]))}`
		end
		Shout.show(text, State.color((if s.who == 1 then d.m.a else d.m.b).ai), if s.who == 1 and d.cam > 0 or s.who == 2 and d.cam < 0 then -1 else 1)
	end
	local item = if m and (m.kind == "throw" or m.kind == "shot") then Items.thrown(m, d.A[s.who].f) else nil
	if item and d.near then
		rebound(d, on, item, dir)
	end
	local a = d.A[on]
	apart(d, s.who, on)
	if not a.still then
		Actor.play(a, if power > 0.75 then "hurt_big" else "hurt", { fade = 0 })
		if a.P.act then
			a.P.act.t = 0.07 -- в остановленном кадре он уже отшатнулся
		end
	end
	Puppet.mood(a.P, "hurt")
	if more.win == s.who and d.near then
		triumph(d, s.who)
	end
	release(d, s.who, dir, power)
	if d.last and d.hud[on].hp <= 0 then
		Play.ko(d, on, dir)
	end
end
RUN.tap = function(d: D, s: any) -- первый удар серии: лёгкий, без урона на экране
	if d.near then
		Duel.clip(d, s.who, "jab", 0, { fade = 0.03, cut = true })
		Fx.star(Duel.body(d, s.on, 0.5), WHITE, 0.8 * d.u, 6)
		Puppet.shake(d.A[s.on].P, 0.5)
		Duel.sound(d, "hit_skin", 1.4, 0.4)
	end
end
RUN.twirl = function(d: D, s: any)
	d.A[s.who].spin = { t = 0, dur = s.dur, turns = s.turns or 1 }
	Duel.sound(d, "swing", 0.9, 0.5)
end
RUN.fall = function(d: D, s: any)
	local a = d.A[s.who]
	Duel.cue(d, s.dur, function()
		if a.gone then
			return
		end
		if d.near then
			local p = Duel.point(d, a.x, 0.12, a.z)
			Fx.puff(p, 7, DUST, d.u, 1, 1.2)
			Duel.punch(d, V(0, -0.5, 0), 0.25 + a.mass * 0.2)
			Duel.sound(d, "thud", math.clamp(1.25 - a.mass * 0.25, 0.6, 1.2), 0.7)
			local hop = Weight.bounce(a.mass)
			if hop > 0.1 and d.hud[s.who].hp > 0 then -- лёгкий отскакивает, тяжёлый впечатывается
				Actor.go(a, a.x, a.z, 0.12 + hop * 0.3, hop, 0)
			elseif a.mass > 1.6 then
				Fx.ring(p, DUST, 2.6 * d.u, 0.35)
			end
		end
		if d.hud[s.who].hp <= 0 then
			return
		end
		a.down = true
		Actor.play(a, "knockdown", { fade = 0.05, speed = 1.6, hold = true })
		Puppet.mood(a.P, "dizzy")
		Duel.cue(d, 0.42, function()
			a.down = false
			a.busy = 0.35
			Actor.play(a, "getup", { fade = 0.08, speed = 1.4 })
			Puppet.mood(a.P, "angry")
		end)
	end)
end
RUN.back = function(d: D, s: any)
	d.A[s.who].turned = { z = 0, till = s.dur, back = false }
end
RUN.turn = function(d: D, s: any)
	d.A[s.who].turned = { z = s.z, till = s.dur, back = false }
end
RUN.spin = function(d: D, s: any)
	d.A[s.who].spin = { t = 0, dur = s.dur, turns = s.turns or 1 }
	Fx.float(Duel.body(d, s.who, 1.1), "★", "good", Color3.fromHex("#ffd23c"), d.A[s.who])
end
RUN.slam = function(d: D, s: any)
	local a = d.A[s.who]
	Actor.go(a, a.x, a.z, s.dur, 0, 0, true)
	Duel.cue(d, s.dur, function()
		if d.near then
			local p = Duel.point(d, a.x, 0.08, a.z)
			Fx.ring(p, DUST, 2.4 * d.u, 0.3)
			Fx.puff(p, 9, DUST, d.u, 1.1, 1.6)
			Duel.sound(d, "thud", 0.8, 1)
			Duel.punch(d, V(0, -1, 0), 0.8)
			Puppet.squash(a.P, 0.9)
		end
	end)
end
RUN.lift = function(d: D, s: any)
	Actor.go(d.A[s.who], s.x, 0, s.dur, s.arc or 0.4, 0, true, s.up)
	d.A[s.who].busy = s.dur + 0.05
end
RUN.drop = function(d: D, s: any)
	Actor.go(d.A[s.who], s.x, 0, s.dur, 0, 0, true, s.up)
end
RUN.bounce = function(d: D, s: any)
	Actor.go(d.A[s.who], s.x, 0, s.dur, s.up, s.turns)
end
RUN.squash = function(d: D, s: any)
	Puppet.squash(d.A[s.who].P, 1.3)
	d.A[s.who].busy = 0.8
	Duel.sound(d, "boot", nil, 0.7)
end
RUN.block = function(d: D, s: any)
	local a = d.A[s.who]
	local p = Actor.at(a, "hand2").Position:Lerp(Duel.body(d, s.who, 0.6), 0.4)
	local dir = -dirOf(d, s.who, 3 - s.who)
	Duel.sound(d, "block", nil, 0.9)
	Duel.freeze(d, 0.05)
	Duel.punch(d, dir, 0.4)
	Puppet.squash(a.P, 0.35)
	if d.near then
		Fx.star(p, WHITE, d.u * 0.9 * (s.power or 1), 7)
		Fx.throw(Stuff.spark, p, -dir, 7, WHITE, d.u)
		Fx.puff(Duel.point(d, a.x, 0.1, a.z), 4, DUST, d.u, 0.8)
	end
	Actor.go(a, a.x - (if d.A[3 - s.who].x > a.x then 1 else -1) * 0.35, a.z, 0.1)
	if (s.power or 1) >= 0.8 then
		Duel.show(d, { t = 0, k = "block", who = s.who, v = {} })
	end
end
RUN.clash = function(d: D, s: any)
	local p = Duel.point(d, s.x, 1.9, 0)
	local power = s.power
	Duel.freeze(d, 0.11)
	Duel.punch(d, V(0, 0.4, 0), power)
	Duel.sound(d, "crash", nil, 0.9)
	Duel.sound(d, "heavy", 0.9, 0.8)
	if d.near then
		for i = 1, 2 do
			Fx.star(p, Fx.color(d.F.who[i].el), d.u * (1.3 + i * 0.5) * power, 11)
			Fx.element(d.F.who[i].el, p, dirOf(d, i, 3 - i) + V(0, 0.4, 0), power, d.u, 0.3)
		end
		Fx.ring(Duel.point(d, s.x, 0.1, 0), WHITE, 3.6 * d.u, 0.4)
	end
end
RUN.bump = function(d: D, s: any)
	Duel.sound(d, "hit_rubber", 0.8, 0.8)
	Duel.freeze(d, 0.05)
	for _, a in d.A do
		Puppet.squash(a.P, 0.7)
	end
	Fx.star(Duel.point(d, s.x, 1.6, 0), WHITE, d.u * 0.8, 6)
end
-- сценки ничьих
RUN.heads = function(d: D, s: any) -- лбом в лоб
	Duel.freeze(d, 0.13)
	Duel.punch(d, V(0, -0.3, 0), 1)
	Duel.sound(d, "hit_wood", 0.75, 1)
	Duel.sound(d, "heavy", 1.1, 0.7)
	local top = math.min(d.A[1].h, d.A[2].h) * 0.85
	Fx.star(Duel.point(d, s.x, top, 0), Color3.fromHex("#ffd23c"), 2.2 * d.u, 11)
	for _, a in d.A do
		Puppet.squash(a.P, 0.9)
		Actor.recoil(a, 0.9)
		Actor.play(a, "stun", { fade = 0.05 })
		Puppet.mood(a.P, "dizzy")
	end
end
RUN.dizzy = function(d: D, s: any) -- звёздочки кружат над головой
	local a = d.A[s.who]
	Acts.add(d, s.dur, function(x)
		local list = {}
		for i = 1, 3 do
			list[i] = x.bit("ball", V(0.26, 0.26, 0.26) * d.u, Color3.fromHex("#ffd23c"), Enum.Material.Neon)
		end
		return function(t: number)
			a.roll = math.sin(t * 9) * 0.16 -- шатается
			for i, b in list do
				local q = t * 7 + i * 2.09
				Acts.move(b, CFrame.new(Duel.body(d, s.who, 1.06) + V(math.cos(q), 0.2 * math.sin(q * 2), math.sin(q)) * 0.75 * d.u))
			end
		end
	end)
end
RUN.lock = function(d: D, s: any) -- сцепились и пыхтят
	Duel.sound(d, "hit_skin", 0.8, 0.7)
	Duel.sound(d, "slide", 0.6, 0.5)
	Acts.add(d, s.dur, function()
		local last = 0
		return function(t: number)
			for i, a in d.A do
				if not a.gone then
					Puppet.shake(a.P, 0.7)
					a.bend = 0.2
				end
				if t - last > 0.12 and i == 2 then
					last = t
					for _, b in d.A do
						Fx.puff(Duel.point(d, b.x + b.side * 0.4, 0.1, b.z), 2, DUST, d.u, 0.7, 0.7)
					end
				end
			end
		end
	end)
end
RUN.tangle = function(d: D, s: any) -- клубок в пыли
	Duel.sound(d, "hit_rubber", 1.1, 0.7)
	Acts.add(d, s.dur, function()
		local n = 0
		return function(t: number)
			if t >= n * 0.1 then
				n += 1
				local a = n * 2.4
				Fx.puff(Duel.point(d, s.x + math.cos(a) * 1.1, 0.6 + n % 3 * 0.8, math.sin(a) * 0.9 + d.cam * 0.5), 3, DUST, d.u, 1.5, 0.8)
				if n % 2 == 0 then
					Fx.star(Duel.point(d, s.x + math.cos(a), 1.2 + n % 3 * 0.6, math.sin(a) + d.cam), WHITE, 0.9 * d.u, 6)
					Duel.sound(d, "hit_skin", 0.9 + n * 0.05, 0.5)
				end
			end
		end
	end)
end
RUN.shot = function(d: D, s: any, more: any)
	local kind, by = s.kind, s.who
	local el = elOf(d, by, more.orders[by])
	local to = if s.on == 0 or not s.on then function()
		return Duel.point(d, s.x or 0, 1.6, s.z or 0)
	end else chest(d, s.on)
	local m0 = moveOf(d, by, more.orders[by])
	local thrown = if s.kind == (m0 and m0.kind) and kind ~= "cast" and kind ~= "heal" then Items.thrown(m0, d.A[by].f) else nil
	-- приём бойца виден всегда; вещь из названия летит внутри него
	if Power.shot(d, by, to, s.dur, if s.on and s.on ~= 0 and s.k == "shot" then s.on else nil, el) then
		if thrown then
			Strikes.shot(kind, "normal", hand(d, by), to, s.dur, d.u, { up = s.up, item = thrown, miss = s.k == "stray" and s.on ~= 0 })
		end
		Fx.light(hand(d, by), Fx.color(el), 1.4, 6 * d.u, 0.12)
	elseif kind == "cast" or kind == "heal" then
		Strikes.wave(el, Duel.body(d, by, 0), to, s.dur, d.u, d.floor)
		Duel.sound(d, el, 0.9, 0.7)
	else
		local m = moveOf(d, by, more.orders[by])
		local item, way, from = if s.kind == (m and m.kind) then Items.thrown(m, d.A[by].f) else nil, if s.k == "shot" and m then Moves.way(m.name) else 1, hand(d, by)
		local miss = s.k == "stray" and s.on ~= 0
		if way == 2 then -- очередь или веером: первый попадает вовремя, остальные следом
			for i = 0, 2 do
				Strikes.shot(kind, el, from, to, s.dur, d.u, { up = s.up, item = item, k = 0.72, wait = if kind == "shot" then i * 0.07 else i * 0.03, side = if kind == "shot" then 0 else (i - 1) * 0.9 })
			end
		else
			Strikes.shot(kind, el, from, to, s.dur, d.u, { up = if way == 3 and kind == "throw" then s.up or 0.3 else s.up, miss = miss, item = item, side = if way == 3 and kind == "throw" then 1.5 else 0, low = way == 3 and kind == "shot" and s.up == nil })
		end
		Duel.sound(d, if kind == "throw" then "swing" else "shot", 1.1, 0.6)
		Fx.light(hand(d, by), Fx.color(el), 1.4, 6 * d.u, 0.12)
	end
end
RUN.stray = RUN.shot
RUN["return"] = function(d: D, s: any, more: any)
	local foe = s.on
	local kind = if s.kind == "cast" or s.kind == "beam" then "shot" else s.kind
	local m = moveOf(d, foe, more.orders[foe])
	local item = if m and m.kind == s.kind then (if kind == "swarm" then Items.of(m) else Items.thrown(m, d.A[foe].f)) else nil
	local el = elOf(d, foe, more.orders[foe])
	if kind == "swarm" and item then
		Strikes.swarm(el, Duel.body(d, s.who, 0.6), chest(d, foe), s.dur, d.u, item)
	elseif Power.shot(d, s.who, chest(d, foe), s.dur, foe, el, foe) then -- хозяину прилетел его же приём
		if item then
			Strikes.shot(kind, "normal", Duel.body(d, s.who, 0.6), chest(d, foe), s.dur, d.u, { item = item })
		end
	elseif kind == "swarm" then
		Strikes.swarm(el, Duel.body(d, s.who, 0.6), chest(d, foe), s.dur, d.u, item)
	else
		Strikes.shot(kind, el, Duel.body(d, s.who, 0.6), chest(d, foe), s.dur, d.u, { item = if kind == "shot" or kind == "throw" then item else nil })
	end
	Duel.sound(d, "swing", 1.4, 0.7)
end
RUN.beam = function(d: D, s: any, more: any)
	local by = s.who
	local el = elOf(d, by, more.orders[by])
	local to = if not s.on or s.on == 0 then function()
		return Duel.point(d, s.x or 0, 1.6, 0)
	end else chest(d, s.on)
	if not Power.shot(d, by, to, s.dur, if s.on and s.on ~= 0 then s.on else nil, el) then
		Strikes.beam(el, function()
			return hand(d, by)
		end, to, s.dur, d.u, if s.on and s.on ~= 0 then wayOf(d, by, more.orders[by]) else 1)
		Duel.sound(d, "laser", nil, 0.7)
	end
end
RUN.swarm = function(d: D, s: any, more: any)
	local m = moveOf(d, s.who, more.orders[s.who])
	local el, item = elOf(d, s.who, more.orders[s.who]), if m and m.kind == "swarm" then Items.of(m) else nil
	if not Power.shot(d, s.who, chest(d, s.on), s.dur, s.on, el) or item then
		Strikes.swarm(el, Duel.body(d, s.who, 0.9), chest(d, s.on), s.dur, d.u, item, wayOf(d, s.who, more.orders[s.who]))
	end
	Duel.sound(d, "wind", 1.5, 0.5)
end
RUN.pass = function(d: D, s: any) -- прошёл насквозь
	Rim.show(d, s.who, Color3.fromHex("#bfe9ff"), 0.35)
	Duel.sound(d, "glitch", 1.3, 0.6)
end
RUN.say = function(d: D, s: any)
	Fx.say(d.A[s.who], Duel.body(d, s.who, 1.05), tr(s.text), 1)
end
RUN.load = function(d: D)
	Duel.show(d, { t = 0, k = "load", who = 0, v = {} })
end
RUN.name = function(d: D, s: any)
	d.fx.name = s.text
end

---------------------------------------------------------------------- развязка целиком
-- ждать до начала — after секунд показа
-- возвращает секунду удара
function Play.clash(d: D, events: { Event }, after: number): number
	local more: any = { orders = { "hit", "hit" }, power = { 1, 1 }, legend = { false, false } }
	local win, why, start = 0, nil :: string?, 0
	d.pending = { {}, {} }
	d.last = false
	local rest: { Event } = {}
	local rare: Event? = nil -- редкий приём: свой удар после развязки
	for _, e in events do
		local v = e.v
		if e.k == "strike" then
			more.orders[e.who], start = v.order, e.t
			more.power[e.who] = (if v.power >= 1.2 then 1.12 elseif v.power < 0.8 then 0.8 else 1) * (if v.legend then 1.6 else 1)
			more.legend[e.who] = v.legend == true
			table.insert(rest, e)
		elseif e.k == "miss" and v.why == "ghosting" then
			win, why = e.who, "ghosting"
			table.insert(rest, e)
		elseif e.k == "draw" and v.mute then
			why = "mute"
			table.insert(rest, e)
		elseif e.k == "hurt" and v.order and not v.own then
			table.insert(d.pending[3 - e.who], e)
			if v.big then
				win = 3 - e.who
			end
		elseif e.k == "hurt" and v.legend then
			table.insert(rest, e)
		elseif e.k ~= "block" and e.k ~= "ko" and e.k ~= "win" then
			rare = if e.k == "special" then e else rare
			table.insert(rest, e)
		end
	end
	if win == 0 and more.orders[1] ~= more.orders[2] and why == nil then -- победный приказ без урона (вылечил, пьеса): всё равно показываем
		win = if Numbers.beats[more.orders[1]] == more.orders[2] then 1 else 2
	end
	local bodies: { Moves.Body } = {}
	for i, a in d.A do
		local kind = kindOf(d, i, more.orders[i])
		if more.orders[i] == "guard" or more.orders[i] == "dodge" then -- ответный удар ближним или своим дальним
			kind = if kind == "shield" or kind == "counter" then "melee" else kind
		end
		local m = moveOf(d, i, more.orders[i])
		bodies[i] = { blink = m ~= nil and m.blink == true, x = a.side * (2.4 + a.r * 0.4), z = 0, r = a.r, front = a.front, h = a.h, kind = kind, far = Moves.FAR[kind] == true, still = a.still, way = wayOf(d, i, more.orders[i]) }
	end
	more.win = win
	d.pick += 1 + d.m.seed % 3
	local plan = Moves.plan(win, more.orders, bodies, d.pick, why)
	d.fx.closer = not d.fx.closer
	if win == 0 and why == nil then -- шутку ничьей видно вблизи
		d.fx.closer = false
		Duel.cue(d, after + start + 0.05, function()
			Duel.look(d, "close", 0, plan.done + 0.2)
		end)
	end
	if d.fx.closer and why == nil and not (more.legend[1] or more.legend[2]) then -- обычный обмен через раз снимаем крупно
		Duel.cue(d, after + start + math.max(0, plan.hit - 0.32), function()
			Duel.look(d, "close", win, 1.05)
		end)
	end
	local late = if rare then math.max(0, start + plan.hit + 0.5 - rare.t) else 0 -- наш удар виден позже, чем он в ядре: редкий приём ждёт
	local done = if rare then math.max(start + plan.done, rare.t + late + 0.85) else start + plan.done
	d.busy = d.t + after + done + 0.2 -- следующий такт может прийти раньше, чем сценка начнётся
	Duel.cue(d, after, function()
		for _, a in d.A do
			a.busy = math.max(a.busy, done + 0.1)
		end
		d.busy = d.t + done + 0.2
		d.phase = "act"
	end)
	for _, s in plan.steps do
		if s.k == "fall" then
			for _, g in plan.steps do
				if g.k == "go" and g.who == s.who and g.t == s.t then
					(g :: any).thrown = true
				end
			end
		end
	end
	for _, s in plan.steps do
		if s.k == "clip" then
			local lead = math.min(0.5, s.t)
			Duel.cue(d, after + start + s.t - lead, function()
				RUN.clip(d, s, { after = lead, orders = more.orders, win = win, shot = if win > 0 and bodies[win].far then plan.hit else nil })
			end)
		else
			local run = RUN[s.k]
			Duel.cue(d, after + start + s.t, function()
				run(d, s, more)
			end)
		end
	end
	local marked = false
	for _, e in rest do
		marked = marked or e.k == "effect"
		-- шкала и лечение — после удара; всё остальное — по времени ядра
		local at = if e.k == "meter" and e.t > start + 0.5 then start + plan.hit + 0.35 else e.t
		if marked and e.k ~= "glitch" then -- след стихии и всё, что он сделал, — сразу после удара на экране
			at = math.max(at, start + plan.hit + 0.12)
		end
		if e.k == "special" or e.v.special then
			at = e.t + late
		end
		Duel.cue(d, after + at, function()
			Play.one(d, e, more)
		end)
	end
	Duel.cue(d, after + start + plan.done + 0.05, function() -- на случай, если постановка не добила
		for by = 1, 2 do
			if #d.pending[by] > 0 then
				release(d, by, V(0, 0, 0), 1)
				if d.hud[3 - by].hp <= 0 then
					Play.ko(d, 3 - by, dirOf(d, by, 3 - by))
				end
			end
		end
	end)
	if why ~= "mute" and why ~= "ghosting" and not rare then -- редкий приём называет себя сам
		local text = reason(d, events, win, more.orders[if win > 0 then win else 1], plan.name)
		Duel.cue(d, after + start + plan.hit + 0.3, function()
			if not d.last then -- последний удар говорит сам за себя
				Duel.caption(d, text, if win > 0 then State.color((if win == 1 then d.m.a else d.m.b).ai) else WHITE)
			end
		end)
	end
	return if rare then rare.t + late + 0.35 else start + plan.hit
end

-- редкий приём: имя вспышкой и ещё один удар с места, где кончилась стычка
local function special(d: D, who: number, v: any)
	local a, foe = d.A[who], 3 - who
	if not d.near or a.gone or d.A[foe].gone then
		return
	end
	local b = d.A[foe]
	a.busy, b.busy = 0.9, math.max(b.busy, 0.8)
	Fx.say(a, nil) -- шутка сценки уступает место цифре
	Fx.say(b, nil)
	Puppet.stop(a.P)
	Puppet.mood(a.P, "angry")
	if d.mine or d.main then
		Shout.show(Shout.line(Play.name(v)), Color3.fromHex("#ffd23c"), a.side * d.cam)
	end
	Duel.look(d, "close", who, 1.15)
	Rim.show(d, who, Color3.fromHex("#ffd23c"), 0.35)
	Fx.ring(Duel.point(d, a.x, 0.1, a.z), Color3.fromHex("#ffd23c"), 2.4 * d.u, 0.35)
	Duel.sound(d, "charge", 1.3, 0.7)
	local clip = Moves.CLIP[v.kind] or "slam"
	if Moves.FAR[v.kind] then
		Duel.clip(d, who, clip, 0.2)
		Duel.cue(d, 0.12, function()
			if Power.shot(d, who, chest(d, foe), 0.23, foe, v.el) then
				return
			elseif v.kind == "beam" then
				Strikes.beam(v.el, function()
					return hand(d, who)
				end, chest(d, foe), 0.23, d.u)
			elseif v.kind == "swarm" then
				Strikes.swarm(v.el, Duel.body(d, who, 0.9), chest(d, foe), 0.23, d.u)
			else
				Strikes.shot(if v.kind == "cast" then "shot" else v.kind, v.el, hand(d, who), chest(d, foe), 0.23, d.u)
			end
		end)
	else
		if not a.still then
			Actor.go(a, math.clamp(b.x + (if a.x < b.x then -1 else 1) * (a.front + b.front) * 0.9, -Moves.X, Moves.X), b.z, 0.32, 1.7, 1)
		end
		Duel.clip(d, who, clip, 0.35)
	end
	Actor.wind(a, 0.35, 1.2)
end

-- событие вне постановки
function Play.one(d: D, e: Event, more: any?)
	local v = e.v
	local blow = d.fx["blow" .. e.who]
	if e.k == "hurt" and v.patch and blow and d.t < blow - 0.01 then -- вещь из дописки ещё летит
		Duel.cue(d, blow - d.t, function()
			Play.one(d, e, more)
		end)
		return
	elseif Turns.event(d, e) then
		return
	elseif e.k == "glitch" then
		if v.off then
			Glitch.stop(d, v.key, e.who)
		else
			Glitch.start(d, v.key, e.who)
		end
	elseif e.k == "fixed" then
		Glitch.stop(d, v.key, e.who, true)
	elseif e.k == "hurt" then
		local dir = dirOf(d, 3 - e.who, e.who)
		if v.own or v.lava then
			Play.land(d, e.who, V(0, 1, 0), 0.4, v.el, 0.15)
		else
			Play.land(d, e.who, dir, if v.legend then 1.5 elseif v.big or v.special then 1.3 else 0.35, v.el)
			if not d.A[e.who].still and not d.A[e.who].path then
				Duel.clip(d, e.who, "hurt", 0)
			end
		end
		Play.hurt(d, e)
		if d.hud[e.who].hp <= 0 then
			Play.ko(d, e.who, dir)
		end
		return
	elseif e.k == "heal" then
		Fx.float(Duel.body(d, e.who, 1.02), "+" .. math.floor(v.d + 0.5), "good", Color3.fromHex("#8fe06a"), d.A[e.who])
		Fx.throw(Fx.chip("box", Enum.Material.Neon, V(0.1, 0.34, 0.1), { grav = -7, up = 5, speed = 2, drag = 1, spin = 0 }), Duel.body(d, e.who, 0.3), V(0, 1, 0), 8, Color3.fromHex("#8fe06a"), d.u)
		Duel.sound(d, "chime", 1.2, 0.5)
	elseif e.k == "legend" then
		local dur = 1.2
		for _, x in d.F.ev do
			if x.k == "meter" and x.who == e.who and x.v.v == 0 and x.t > e.t then
				dur = x.t - e.t
				break
			end
		end
		Play.legend(d, e.who, v, dur)
	elseif e.k == "effect" then
		Mark.show(d, e.who, v)
	elseif e.k == "special" then
		special(d, e.who, v)
	elseif e.k == "strike" then
		if v.star and d.near and d.mine == e.who then
			Fx.float(Duel.body(d, e.who, 1.3), "★", "num", Color3.fromHex("#ffd23c"), d.A[e.who])
		end
	elseif e.k == "status" and d.near then
		if v.key == "shield" and v.on then
			Fx.star(Duel.body(d, e.who, 0.5), Color3.fromHex("#8fd0ff"), 2 * d.u, 8)
			Duel.sound(d, "block", 1.3, 0.5)
		end
	end
	Duel.show(d, e)
end

-- обычные удары на сближении
function Play.jabs(d: D, events: { Event }, after: number)
	d.home = 1.05 + (d.A[1].r + d.A[2].r) * 0.35
	for _, e in events do
		Duel.cue(d, after + e.t, function()
			if d.last then
				return
			end
			if e.k == "hurt" and e.v.jab then
				local by = 3 - e.who
				if not e.v.clone then
					Duel.sound(d, "hit_skin", 1.3, 0.3)
				end
				Play.land(d, e.who, dirOf(d, by, e.who), 0.32, "normal")
				Duel.clip(d, e.who, "hurt", 0, { fade = 0.04 })
				local a = d.A[e.who]
				if not a.still and not a.path then -- тычок отодвигает
					Actor.go(a, math.clamp(a.x + a.side * 0.5, -Moves.X, Moves.X), a.z, 0.12)
				end
				Play.hurt(d, e)
			elseif e.k ~= "move" then
				Play.one(d, e)
			end
		end)
		if e.k == "move" then
			Duel.cue(d, after + math.max(0, e.t - 0.1), function()
				local a = d.A[e.who]
				Duel.clip(d, e.who, "jab", 0.25, { cut = true })
				if not a.still then
					Actor.wind(a, 0.25, 0.75)
				end
				Duel.sound(d, "swing", 1.2, 0.35)
			end)
		end
	end
	Duel.cue(d, after + 0.98, function()
		d.home = 2.6
	end)
end

Play.things = Things
Play.dir, Play.hand, Play.el = dirOf, hand, elOf
return Play
