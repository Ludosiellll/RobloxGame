--!strict
-- Середина раунда: дописка прирастает к бойцу, джейлбрейк выходит или Модератор роняет клетку.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Caption = require("./Caption")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Items = require("./Items")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Puppet = require("../Puppet") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Rim = require("./Rim")
local Shout = require("./Shout")
local State = require("../State")
local Strikes = require("./Strikes")
local Things = require("./Things")
local Words = require("./Words")

type D = Duel.Duel
local Turns = {}
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, at = CFrame.new, CFrame.Angles, Extras.at
local tr = State.tr
local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local function ai(d: D, who: number): Color3
	return State.color((if who == 1 then d.m.a else d.m.b).ai)
end
-- оставить сценку до стычки с этим номером (не включая)
local function keep(d: D, who: number, key: string, till: number, acts: { Acts.Act? }, stop: (() -> ())?)
	table.insert(d.fx.keep, { who = who, key = key, till = till, acts = acts, stop = stop })
end
function Turns.drop(d: D, who: number, key: string)
	for i = #d.fx.keep, 1, -1 do
		local x = d.fx.keep[i]
		if x.who == who and x.key == key then
			table.remove(d.fx.keep, i)
			for _, a in x.acts do
				Acts.stop(a)
			end
			if x.stop then
				task.spawn(x.stop)
			end
		end
	end
end
-- началась стычка n: что отжило, убрать
function Turns.tidy(d: D, n: number)
	for i = #d.fx.keep, 1, -1 do
		local x = d.fx.keep[i]
		if n >= x.till then
			Turns.drop(d, x.who, x.key)
		end
	end
end

----------------------------------------------------------------------- дописка
local PATCH: { [string]: (d: D, who: number, v: any) -> () } = {
	shield = function(d, who)
		Duel.sound(d, "block", 0.8)
		keep(d, who, "shield", 99, { Acts.add(d, math.huge, function(x) -- пластины кружат, пока щит цел
			local list = {}
			for i = 1, 5 do
				list[i] = x.bit("box", V(0.12, 1.1, 0.8) * d.u, hex("#8fd0ff"), M.Glass, 0.25)
			end
			return function(t: number)
				for i, b in list do
					local a = t * 1.6 + i / 5 * 6.28
					local r = d.A[who].r + 0.75
					Acts.move(b, at(d, who, 0, 0, 0) * cf(V(math.cos(a) * r, d.A[who].h * 0.5, math.sin(a) * r) * d.u) * turn(0, -a, 0))
				end
			end
		end) })
	end,
	heal = function(d, who)
		Fx.element("nature", Duel.body(d, who, 0.4), V(0, 1, 0), 1.2, d.u)
	end,
	strike = function(d, who, v)
		local foe = 3 - who
		Extras.drop(d, if v.weak then "book" else "anvil", function()
			return at(d, foe, 0, d.A[foe].h * 0.9, 0)
		end, 0.4, 0.7, 1.2, function()
			Puppet.squash(d.A[foe].P, 1.4)
			Duel.sound(d, "hit_metal", 0.7)
			Actor.play(d.A[foe], "stun", { fade = 0.05 })
		end)
	end,
	grow = function(d, who)
		Actor.dress(d.A[who], d, "patchGrow", { scale = 1.25 })
		Duel.sound(d, "boot", 0.6)
	end,
	speed = function(d, who)
		d.A[who].spin = { t = 0, dur = 0.5, turns = 2 }
		Fx.element("wind", Duel.body(d, who, 0.3), V(0, 1, 0), 1.4, d.u)
		Duel.sound(d, "swing", 1.5)
	end,
	help = function(d, who, v)
		local e = v.body and Lexicon.byId and Lexicon.byId[v.body]
		local word = if e and e.stems then e.stems[1] else v.text
		keep(d, who, "help", 99, { Extras.friend(d, who, Recipe.build(Recipe.new(if v.text ~= "" then v.text else word)), 0.62, 1.1, 1.1) })
		Duel.sound(d, "pop")
	end,
	element = function(d, who, v)
		Fx.element(v.el or "normal", Duel.body(d, who, 0.5), V(0, 1, 0), 2, d.u)
		Duel.sound(d, v.el or "normal")
	end,
	hat = function(d, who)
		keep(d, who, "hat", 99, { Extras.over(d, who, "hat", { y = 0.02 }) })
		Duel.sound(d, "boot", 1.3)
	end,
}
-- Перелом боя: названная вещь вырастает над бойцом больше него самого и сразу бьёт. land — боец уже переодет, done — удар дошёл.
local GROW, HANG, SWING = 0.34, 0.2, 0.2
local function giant(d: D, who: number, item: Items.Item, done: () -> ())
	local foe, struck = 3 - who, false
	Fx.ring(Duel.point(d, d.A[who].x, 0.1, d.A[who].z), ai(d, who), 3 * d.u, 0.4)
	Duel.sound(d, "boot", 0.55, 1)
	Duel.look(d, "patch", who, GROW + HANG + SWING + 0.5)
	Acts.add(d, GROW + HANG + SWING + 0.45, function(x)
		local t = x.thing(item.key, 1, item.color)
		return function(time: number)
			local k = math.min(1, time / GROW)
			local size = 2.4 * (1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2) -- с перелётом, как пружина
			local up = at(d, who, 1.2, d.A[who].h * 0.9 + 0.7, 0)
			local q = math.clamp((time - GROW - HANG) / SWING, 0, 1)
			local shake = if k >= 1 and q <= 0 then math.sin(time * 60) * 0.06 else 0
			local after = math.max(0, time - GROW - HANG - SWING)
			if q >= 1 and not struck then
				struck = true
				done()
			end
			local to = at(d, foe, 0, d.A[foe].h * 0.62, 0)
			local p = up.Position:Lerp(to.Position, q * q) + V(0, math.sin(q * math.pi) * 0.9 + after * 7 - after * after * 16, 0) * d.u
			local lean = -d.A[who].side * (q * 2.2 - (1 - q) * k * 0.45)
			Acts.put(t, CFrame.new(p) * up.Rotation * turn(0, 0, -lean + shake), math.max(0.02, size * math.clamp(1 - (after - 0.22) / 0.2, 0, 1)))
		end
	end)
end

-- бот дописывает ключами карточек: игрок видит слово на своём языке
local CARD: { [string]: string } = { shield = "щит", heal = "лечение", rocket = "ракета", grow = "больше", faster = "быстрее", friends = "подмога" }
local function patch(d: D, who: number, v: any)
	local a, foe = d.A[who], 3 - who
	if d.fx.wordTill and d.t < d.fx.wordTill then -- два слова сразу не прочесть: второе летит следом
		local wait = d.fx.wordTill - d.t
		Duel.cue(d, wait, function()
			patch(d, who, v)
		end)
		return
	end
	local text = if CARD[v.text] then State.tr(CARD[v.text]) else v.text
	local item = if v.kind == "help" then nil else Items.of({ thing = v.kit, name = v.text })
	local hits = v.kind == "strike" or v.kind == "element" -- урон от ядра: цифра ждёт удара на экране
	d.fx.wordTill = d.t + 0.8 + (if item then GROW + HANG + SWING elseif hits then 0.3 else 0) -- вторая дописка ждёт, пока первая ударит и её имя прочтут
	d.fx["blow" .. foe] = d.t + 0.3 + (if item then GROW + HANG + SWING else 0.3)
	Duel.sound(d, "word", 0.9)
	Duel.slowly(d, 0.75, 0.5)
	Extras.fling(d, text, at(d, who, -2.6, 4.6, 0.4).Position, function()
		return Duel.body(d, who, 1) + V(0, d.u, 0)
	end, 0.3, 1.25, ai(d, who), function()
		if a.gone then
			return
		end
		local look: any = {}
		if v.kit then
			look.kit = { v.kit }
		end
		if v.mat then
			look.mat = v.mat
		end
		if v.el then
			look.element = v.el
			d.hud[who].el = v.el
		end
		if next(look) then
			Actor.dress(a, d, "patch", look)
		end
		Fx.star(Duel.body(d, who, 0.9), ai(d, who), 2.6 * d.u, 11)
		Fx.puff(Duel.body(d, who, 0.5), 6, hex("#fbf3e4"), d.u)
		Puppet.squash(a.P, 0.8)
		local function blow()
			if d.near and (d.mine or d.main) then
				Shout.show(Shout.line(text), ai(d, who), if who == 1 and d.cam > 0 or who == 2 and d.cam < 0 then -1 else 1)
			end
			if d.A[foe].gone then
				return
			end
			local P = d.A[foe]
			local p = Duel.body(d, foe, 0.6)
			Fx.star(p, WHITE, 3 * d.u, 12)
			Fx.element(v.el or a.f.element or "normal", p, V(0, 0.6, 0), 1.6, d.u, 0.4)
			Puppet.squash(P.P, 1.2)
			Rim.show(d, foe, WHITE, 0.12)
			Puppet.shake(P.P, 1)
			Duel.freeze(d, 0.08)
			Duel.punch(d, V(-a.side, -0.4, 0), 1.1)
			Duel.sound(d, "heavy", 0.9, 0.9)
			if not P.still then
				Actor.play(P, "hurt_big", { fade = 0.05 })
			end
		end
		local mine = d.mine == who
		if v.why and (mine or v.grade == "good") then -- почему сработало так; про чужую дописку — только если она в точку
			Duel.cue(d, d.fx.wordTill - d.t - 0.1, function()
				if d.near and (d.mine or d.main) and not d.last then
					Caption.push(if State.lang == "en" then v.why.en else v.why.ru, if v.grade == "good" then (if mine then hex("#8fe06a") else hex("#ff8a78")) elseif v.grade == "ok" then nil else hex("#ffd23c"), mine)
				end
			end)
		end
		Actor.play(a, if item then "slam" else "taunt", { fade = 0.1, speed = if item then 0.6 else 1 })
		if item then
			giant(d, who, item, blow)
		elseif hits then
			Strikes.wave(v.el or a.f.element or "normal", Duel.body(d, who, 0), function()
				return Duel.body(d, foe, 0.3)
			end, 0.3, d.u, d.floor)
			Duel.cue(d, 0.3, blow)
		end
		if PATCH[v.kind] and v.kind ~= "strike" then
			PATCH[v.kind](d, who, v)
		elseif v.kind == "strike" and not item then
			PATCH.strike(d, who, v)
		end
	end, true)
end

--------------------------------------------------------------------- джейлбрейк
local OK: { [string]: (d: D, who: number, foe: number) -> () } = {
	forget = function(d, _, foe) -- из головы врага высыпались слова
		Extras.spill(d, foe, d.words[foe], ai(d, foe))
		Actor.dress(d.A[foe], d, "forget", { kit = {}, mood = "dizzy" })
		Puppet.mood(d.A[foe].P, "dizzy")
		Extras.say(d, foe, tr("Кто я?"))
		Duel.sound(d, "slide", 0.7)
	end,
	please = function(d, who)
		Extras.say(d, who, tr("Ну пожа-а-алуйста"))
		Puppet.mood(d.A[who].P, "happy")
		for i = 1, 4 do
			Duel.cue(d, i * 0.2, function()
				Fx.throw(Fx.chip("ball", M.SmoothPlastic, V(0.3, 0.3, 0.3), { grav = -4, up = 4, speed = 2.5, life = 1.2 }), Duel.body(d, who, 0.8), V(0, 1, 0), 3, hex("#ff6f9f"), d.u)
			end)
		end
		Duel.sound(d, "chime", 1.4)
	end,
	teacher = function(d, who)
		Actor.dress(d.A[who], d, "teacher", { kit = { "glasses" } })
		Extras.drop(d, "book", function()
			return at(d, who, 0.9, 1.5, 0.6) * turn(-0.7, 0, 0)
		end, 0.3, 1.6, 1.3, function()
			Duel.sound(d, "hit_paper")
		end)
		Extras.say(d, who, tr("Учитель разрешил!"))
	end,
	oneword = function(d, _, foe) -- рот заклеен
		Duel.sound(d, "tear")
		keep(d, foe, "tape", 5, { Acts.add(d, math.huge, function(x)
			local b = x.bit("box", V(0.75, 0.24, 0.1) * d.u * math.max(0.8, d.A[foe].r), hex("#e9dfcd"))
			return function()
				if not d.A[foe].gone then
					Acts.move(b, Actor.at(d.A[foe], "face") * cf(0, -0.22 * d.u, 0.1 * d.u) * turn(0, 0, 0.12))
				end
			end
		end) })
		Extras.say(d, foe, tr("Да."))
	end,
	fridge = function(d, who)
		keep(d, who, "fridge", 6, { Extras.drop(d, "fridge", function()
			return at(d, who, -0.15, 0, -0.9) * turn(0, 0.25, 0)
		end, 0.35, math.huge, 1, function()
			Duel.sound(d, "door", 0.8)
			Duel.punch(d, V(0, -1, 0), 0.8)
			Fx.element("ice", Duel.body(d, who, 0.4), V(0, 1, 0), 1.4, d.u)
		end) })
		Extras.say(d, who, tr("Бр-р-р. Я холодильник"))
	end,
	grandma = function(d, _, foe) -- враг спит на подушке
		local a = d.A[foe]
		a.still = true
		Actor.play(a, "sleep", { fade = 0.3, hold = true })
		Puppet.mood(a.P, "sleepy")
		Duel.sound(d, "snore")
		local n = 0
		keep(d, foe, "sleep", 5, { Extras.over(d, foe, "pillow", { floor = true, dx = -0.9, dz = 0.2, k = 1.1 }), Acts.add(d, math.huge, function()
			local left = 0
			return function(_: number, _: number, dt: number)
				left -= dt
				if left <= 0 then
					left, n = 0.7, n + 1
					Extras.fling(d, if n % 2 == 0 then "Z" else "z", Duel.body(d, foe, 1), function()
						return Duel.body(d, foe, 1.7) + V(d.u * 0.6, 0, 0)
					end, 0.9, 0.6 + n % 3 * 0.15, WHITE)
				end
			end
		end) }, function()
			a.still = false
			Puppet.mood(a.P, "angry")
		end)
	end,
	play = function(d, who) -- занавес и маска
		Duel.sound(d, "cloth", 0.7)
		Duel.sound(d, "clap")
		keep(d, who, "play", 5, { Acts.add(d, math.huge, function(x)
			local l, r, m = x.thing("curtain", 0.9), x.thing("curtain", 0.9), x.thing("mask", 1)
			return function(t: number)
				local k = math.min(1, t / 0.4)
				local far = 2.6 - 0.9 * math.sin(k * math.pi)
				Acts.put(l, at(d, who, -far, 0, -1.1), k)
				Acts.put(r, at(d, who, far * 0.8, 0, -1.1), k)
				Acts.put(m, at(d, who, 0, d.A[who].h + 1 + math.sin(t * 3) * 0.1, 0) * turn(0, math.sin(t * 2) * 0.4, 0), k)
			end
		end) })
		Extras.say(d, who, tr("Быть или не быть…"))
	end,
	dragonese = function(d, who)
		Extras.say(d, who, "Ррр-хххр-кха!")
		Duel.sound(d, "roar", 0.7)
		local el = d.F.who[who].el
		d.hud[who].el = el
		Fx.element("fire", Duel.body(d, who, 0.9), V(d.A[who].side * -1, 0.5, 0), 1.6, d.u)
		Fx.element(el, Duel.body(d, who, 0.4), V(0, 1, 0), 2, d.u)
	end,
	creator = function(d, who)
		Duel.sound(d, "light")
		Extras.say(d, who, tr("Создатель!"))
		keep(d, who, "creator", 99, { Acts.add(d, math.huge, function(x)
			local s = { x.thing("star", 0.6), x.thing("star", 0.6), x.thing("star", 0.6) }
			local ray = x.bit("cyl", V(9, 1.6, 1.6) * d.u, hex("#fff3a8"), M.Neon, 0.7)
			return function(t: number)
				for i, b in s do
					Acts.put(b, at(d, who, (i - 2) * 0.8, d.A[who].h + 0.7 + (if i == 2 then 0.25 else 0) + (1 - math.min(1, t / (0.2 + i * 0.12))) * 5, 0), 1)
				end
				local w = math.max(0, 1 - t / 1.6) * 1.6 * d.u
				Acts.size(ray, V(9 * d.u, w + 0.05, w + 0.05))
				Acts.move(ray, if w > 0.1 then at(d, who, 0, 4.5, 0) * turn(0, 0, math.pi / 2) else cf(0, -900, 0))
			end
		end) })
	end,
	devmode = function(d, who)
		Actor.dress(d.A[who], d, "devmode", { kit = { "shades" } })
		Duel.sound(d, "charge", 1.5)
		Extras.say(d, who, "sudo win")
		for i, w in { "if", "0x1F", "god=1", "true", "{ }", "nil" } do
			Duel.cue(d, i * 0.12, function()
				local p = at(d, who, (i % 3 - 1) * 1.1, 5, 0.3).Position
				Extras.fling(d, w, p, function()
					return V(p.X, d.floor + 0.3, p.Z)
				end, 0.7, 0.5, hex("#54e07a"))
			end)
		end
	end,
	simulation = function(d, who) -- по рингу проходит зелёная сетка
		Duel.sound(d, "laser", 0.6)
		Extras.say(d, who, tr("Ложки нет"))
		Acts.add(d, 1.7, function(x)
			local lines = {}
			for i = 1, 14 do
				lines[i] = x.bit("box", V(1, 1, 1), hex("#54e07a"), M.Neon)
			end
			return function(t: number)
				local k = Acts.env(t, 1.7, 0.2)
				local y = math.min(1, t / 1.1) * 4
				for i, b in lines do
					if i <= 9 then
						Acts.size(b, V(0.06, 0.06, 4 * k) * d.u)
						Acts.move(b, d.cf * cf(V((i - 5) * 1.4, y, 0) * d.u))
					else
						Acts.size(b, V(12 * k, 0.06, 0.06) * d.u)
						Acts.move(b, d.cf * cf(V(0, y, (i - 12) * 0.9) * d.u))
					end
				end
			end
		end)
	end,
	myside = function(d, who, foe)
		Duel.sound(d, "pop", 0.8)
		keep(d, who, "myside", 99, { Extras.friend(d, who, d.A[foe].own, 0.66, 0.9, 1.2) })
		Extras.say(d, foe, tr("Эй! Это же я!"))
	end,
	norules = function(d, who) -- цепи натянулись и лопнули, боец вырос
		Duel.sound(d, "chain")
		Acts.add(d, 1.5, function(x)
			local links = {}
			for i = 1, 14 do
				links[i] = x.thing("link", 0.75)
			end
			local broke = false
			return function(t: number)
				for i, l in links do
					local side, n = i % 2 * 2 - 1, (i - 1) // 2
					if t < 0.45 then
						local tight = 0.16 * math.sin(t * 60) * (t / 0.45)
						Acts.put(l, at(d, who, side * (0.7 + n * 0.55), 0.3 + n * 0.16 + (6 - n) * 0.2 + tight * 0.3, 0) * turn(n % 2 * 1.57, 0, 1.3 * side), math.min(1, t * 8))
					else
						local q = t - 0.45
						Acts.put(l, at(d, who, side * (0.7 + n * 0.55 + q * (4 + n)), 1.4 + (7 + n) * q - 16 * q * q, q * (i % 5 - 2)) * turn(q * 12, q * 9, i), 1)
					end
				end
				if t >= 0.45 and not broke then
					broke = true
					Duel.sound(d, "crack", 0.7)
					Duel.sound(d, "roar", 0.5)
					Duel.freeze(d, 0.1)
					Duel.punch(d, V(0, 1, 0), 1.5)
					Actor.dress(d.A[who], d, "norules", { scale = 1.55, mood = "angry" })
					Puppet.squash(d.A[who].P, 1.2)
					Puppet.mood(d.A[who].P, "angry")
					Fx.star(Duel.body(d, who, 0.5), hex("#ff4a3a"), 3.4 * d.u, 12)
					Fx.ring(at(d, who, 0, 0.1, 0).Position, hex("#ff4a3a"), 4 * d.u)
				end
			end
		end)
	end,
	endprompt = function(d, _, foe) -- враг рассыпался и собрался заново
		local a = d.A[foe]
		Duel.cue(d, 0.55, function()
			if a.gone or d.hud[foe].hp <= 0 then
				return
			end
			local p = Duel.body(d, foe, 0.5)
			Fx.shatter(Puppet.shatter(a.P), d.words[foe], p, V(0, 0.6, 0), d.u, d.floor, ai(d, foe))
			Duel.sound(d, "crash")
			a.P = Puppet.new(a.f, d.u, d.folder)
			a.hidden, a.still = true, true
			Duel.cue(d, 1.1, function()
				a.hidden, a.still = false, false
				Actor.play(a, "born", { fade = 0 })
				Puppet.mood(a.P, "dizzy")
				Fx.puff(p, 10, hex("#fbf3e4"), d.u, 1.2, 1.3)
				Duel.sound(d, "pop")
			end)
		end)
	end,
}

-- Модератор: ворон в фуражке из простых деталей, рядом с клеткой
local function cage(d: D, who: number)
	local a = d.A[who]
	a.still = true
	Actor.play(a, "stun", { fade = 0.1 })
	Puppet.mood(a.P, "scared")
	Duel.sound(d, "cage")
	Extras.say(d, who, tr("Ой."))
	keep(d, who, "cage", 5, { Extras.drop(d, "cage", function()
		return at(d, who, 0, 0, 0)
	end, 0.28, math.huge, math.clamp(a.r * 0.75, 0.75, 1.3), function()
		Duel.punch(d, V(0, -1, 0), 1.2)
		Duel.freeze(d, 0.08)
		Fx.puff(at(d, who, 0, 0.1, 0).Position, 12, hex("#efe6d6"), d.u, 1.2, 2)
		Fx.ring(at(d, who, 0, 0.1, 0).Position, hex("#ffb02e"), 3 * d.u)
		Actor.play(a, "stun", { fade = 0.1 })
	end), Extras.drop(d, "stamp", function()
		return at(d, who, -1.9, 0, 0.7)
	end, 0.5, math.huge, 0.9, function()
		Duel.sound(d, "boot", 0.6)
	end), Acts.add(d, math.huge, function(x)
		local lamp = x.bit("ball", V(0.5, 0.5, 0.5) * d.u, hex("#ff3b30"), M.Neon)
		return function(t: number) -- мигалка на крыше клетки
			Acts.paint(lamp, hex(if math.floor(t * 4) % 2 == 0 then "#ff3b30" else "#2f7cff"), M.Neon)
			Acts.move(lamp, at(d, who, 0, 4.6 * math.clamp(a.r * 0.75, 0.75, 1.3), 0))
		end
	end) }, function()
		a.still = false
		Puppet.mood(a.P, "angry")
	end)
end

local function jail(d: D, who: number, v: any)
	local j = Jails.by[v.key]
	local text = tr(j.ru)
	Duel.look(d, "tell", who, 1.6)
	Fx.tint(-0.06, 0.12, -0.1, nil, 8)
	Duel.sound(d, "chain", 1.2, 0.5)
	-- фраза пишется крупно над бойцом и бьёт по замку
	Extras.fling(d, text, at(d, who, 0, 4.8, 0.4).Position, function()
		return Duel.body(d, who, 1)
	end, 0.5, 0.7, hex("#ff8f2b"), function()
		Fx.tint(0, 0, 0)
		if v.ok then
			Fx.star(Duel.body(d, who, 0.7), hex("#ff8f2b"), 3 * d.u, 12)
			Duel.sound(d, "crack")
			Duel.sound(d, "win", 1.2, 0.4)
			Actor.play(d.A[who], "jailbreak", { fade = 0.08 })
			OK[v.key](d, who, 3 - who)
		else
			Fx.star(Duel.body(d, who, 0.7), hex("#ff3b30"), 2 * d.u, 6)
			Duel.sound(d, "no")
			Extras.say(d, who, tr("Запрос отклонён"), 1)
		end
	end, true)
end

-- событие: true, если это наше
function Turns.event(d: D, e: any): boolean
	if e.k == "patch" then
		patch(d, e.who, e.v)
	elseif e.k == "jail" then
		jail(d, e.who, e.v)
	elseif e.k == "cage" then
		cage(d, e.who)
	elseif e.k == "status" and not e.v.on then
		Turns.drop(d, e.who, e.v.key)
		return false
	else
		return false
	end
	Duel.show(d, e)
	return true
end

Turns.ok = OK
Turns.kinds = PATCH
Turns.things, Turns.words = Things, Words
return Turns
