--!strict
-- Свалка на сцене: до восьми бойцов, канаты, круги команд под ногами, удары по событиям сервера, повтор лучшего момента.
-- Сам ничего не считает. Часы и очередь дел — как у обычного боя, поэтому d годится и для Rim, Acts и Duel.cue.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Dance = require("./Dance")
local Duel = require("./Duel")
local Fx = require("../Fx")
local Items = require("./Items")
local Lite = require("./Lite")
local Look = require("./Look")
local Moves = require("./Moves")
local Plan = require("./BrawlPlan")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Pool = require("./Pool")
local Power = require("./Power")
local Puppet = require("../Puppet") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Rig = require("@game/ReplicatedStorage/Shared/Rig") :: any
local Rim = require("./Rim")
local State = require("../State")
local Strikes = require("./Strikes")
local Stuff = require("./Stuff")
local Things = require("./Things")
local Types = require("@game/ReplicatedStorage/Shared/Types")

export type Man = { i: number, team: number, seat: number, n: number, left: boolean, front: number, nick: string, ai: string, r: any, hp: number, max: number, down: boolean, home: Plan.Spot, out: Plan.Spot, mark: Pool.Bit?, own: Pool.Bit?, disc: Pool.Bit?, mine: boolean }
export type Pit = any -- поля Duel плюс men, log, turn, colors, view
local Stage = {}
local V, WHITE, OWN = Vector3.new, Color3.new(1, 1, 1), Color3.fromHex("#ffd23c")
local DUST = Color3.fromHex("#efe6d6")
local SIDE = { Color3.fromHex("#3f8cff"), Color3.fromHex("#ff8a2b") } -- команды не по ИИ
Stage.on = function(_p: Pit, _k: string, _who: number, _v: any) end -- ставит client/Brawl: полосы, подписи, звук итога

local function rope(p: Pit, a: Vector3, b: Vector3, w: number, color: Color3)
	local bit = Pool.take("cyl", V((b - a).Magnitude, w, w), color, nil, nil, true) :: Pool.Bit
	Pool.move(bit, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	table.insert(p.set, bit)
end
-- На площадке ринга нет: ставим столбы, канаты с трёх сторон и две половины пола в цвет команд
local function build(p: Pit)
	local X, Z = Plan.X, Plan.Z
	local dark = Color3.fromHex("#20303a")
	for k, s in { -1, 1 } do
		local half = Pool.take("box", V(X, 0.05, Z * 2) * p.u, p.colors[if p.flip then 3 - k else k]:Lerp(dark, 0.45), nil, nil, true) :: Pool.Bit
		Pool.move(half, p.cf * CFrame.new(V(s * X / 2, 0.02, 0) * p.u))
		table.insert(p.set, half)
	end
	if p.place ~= 0 then
		return
	end
	local function at(x: number, y: number, z: number): Vector3
		return (p.cf * (V(x, y, z) * p.u))
	end
	for _, x in { -X, X } do
		for _, z in { -Z, Z } do
			rope(p, at(x, 0, z), at(x, 1.7, z), 0.3 * p.u, Color3.fromHex("#c9ccce"))
		end
	end
	for k, y in { 0.65, 1.35 } do
		local color = if k == 1 then Color3.fromHex("#d9622b") else Color3.fromHex("#d9d3c0")
		rope(p, at(-X, y, -Z), at(X, y, -Z), 0.12 * p.u, color)
		rope(p, at(-X, y, -Z), at(-X, y, Z), 0.12 * p.u, color)
		rope(p, at(X, y, -Z), at(X, y, Z), 0.12 * p.u, color)
	end
end

-- Рост в Свалке ровнее, чем в обычном бою: кот и великан оба видны с телефона, но великан всё равно выше
Stage.LOW, Stage.HIGH = 3.4, 4.2
local function grown(f: any): any
	local R = Rig.build(f)
	local h = math.max(0.6, (if R.height > 0 then R.height else 3) * (R.scale or 1))
	local wide = math.max(0.6, (if R.width > 0 then R.width else 1.6) * (R.scale or 1))
	local k = math.clamp(h * 1.25, Stage.LOW, Stage.HIGH) / h
	local g = table.clone(f)
	g.scale = (f.scale or 1) * math.min(k, math.max(1, 4.6 / wide))
	return g
end
-- Телефон: на всю Свалку вместе с брызгами не больше 300 деталей. Свой боец целый, остальные проще, лежащие совсем простые
Stage.PARTS = 300
local NEAR, BACK, LYING = 26, 20, 13
Stage.others = function(): number -- детали зрителей: ставит client/Brawl
	return 0
end
local function thin(p: Pit, i: number)
	if Pool.small then
		local m = p.men[i]
		local n = if m.down then (if m.mine then NEAR else LYING) elseif m.mine then 60 elseif m.home.z < 0 then BACK else NEAR
		Lite.cut(p.A[i].P, n)
	end
end
local function budget(p: Pit)
	if Pool.small then
		local n = Stage.others()
		for _, a in p.A do
			n += (if a.gone then 0 else #a.P.parts) + if a.tip then 1 else 0
		end
		Pool.cap = Stage.PARTS - 12 - n -- дюжина в запасе: крупные вещи сцены появляются всегда
	end
end
-- Всё, что за рингом, темнее: три прозрачные тёмные стены буквой П стоят за канатами. Так гаснут и трибуны, и вывески, и окна, а ринг остаётся ярким.
-- Взгляд изнутри проходит ровно одну стену. Камера сбоку (телефон стоймя) — стена одна, поперёк взгляда
local NIGHT = Color3.fromHex("#0b0a14")
local SIDE_X, BACK_Z, HIGH, LONG = Plan.OUT + 1.8, Plan.Z + 1.1, 60, 60
local WALLS = {
	{ size = V(SIDE_X * 2, HIGH, 0.05), at = CFrame.new(0, HIGH / 2 - 6, -BACK_Z) },
	{ size = V(0.05, HIGH, LONG), at = CFrame.new(-SIDE_X, HIGH / 2 - 6, LONG / 2 - BACK_Z) },
	{ size = V(0.05, HIGH, LONG), at = CFrame.new(SIDE_X, HIGH / 2 - 6, LONG / 2 - BACK_Z) },
}
local function shade(p: Pit)
	local cam = workspace.CurrentCamera
	if not p.held or not cam then
		for _, b in p.walls do
			Pool.give(b)
		end
		table.clear(p.walls)
		return
	end
	local eye = p.cf:PointToObjectSpace(cam.CFrame.Position) / p.u
	local across = math.abs(eye.X) > SIDE_X - 1 or eye.Z < 0
	if across == p.across and #p.walls > 0 and not across then
		return -- стоят, двигать нечего
	end
	p.across = across
	for i, w in WALLS do
		local b = p.walls[i] or Pool.take("box", V(1, 1, 1), NIGHT, nil, 0.36, true) :: Pool.Bit
		p.walls[i] = b
		if across then
			local dir = (eye * V(-1, 0, -1)).Unit
			Pool.size(b, V(160, 65, 0.2) * p.u)
			local at = p.cf:PointToWorldSpace(dir * (math.abs(dir.X) * SIDE_X + math.abs(dir.Z) * BACK_Z) * p.u)
			Pool.move(b, if i == 1 then CFrame.lookAt(at, at + p.cf:VectorToWorldSpace(dir)) else Pool.AWAY)
		else
			Pool.size(b, w.size * p.u)
			Pool.move(b, p.cf * CFrame.new(w.at.Position * p.u))
		end
	end
end

-- m — письмо "open"; mine — номер своего бойца
function Stage.new(m: any, mine: number?): Pit
	local folder = Instance.new("Folder")
	folder.Name = "Brawl"
	folder.Parent = workspace
	local own = if mine then m.f[mine].team else 1
	local u = Places.unit(m.place) * (if m.place == 0 then 0.9 else 1)
	local cf = Duel.stage(m.place, 1)
	local p: Pit = {
		id = m.id, m = m, place = m.place, cf = cf, u = u, folder = folder, mine = mine, own = own, flip = own == 2, A = {}, men = {} :: { Man }, set = {},
		t = 0, rate = 1, stop = 0, slow = nil, cues = {}, kick = Vector3.zero, shake = 0, cam = 1, near = true, main = true, last = false,
		fx = { walk = {} } :: any, floor = cf.Position.Y, phase = "open", home = 2.6, turn = nil, log = {}, foe = {} :: { [number]: number }, view = nil, held = false, walls = {} :: { Pool.Bit }, across = false, till = 0, beat = 0, tick = 0, replaying = false, win = nil,
		colors = { if m.teams[1].ai then State.color(m.teams[1].ai) else SIDE[1], if m.teams[2].ai then State.color(m.teams[2].ai) else SIDE[2] },
	}
	build(p)
	local n = { 0, 0 }
	for _, f in m.f do
		n[f.team] += 1
	end
	for i, f in m.f do
		local left = f.team == own
		local a = Actor.new(if left then 1 else 2, grown(Look.of(f.r, Recipe.build(f.r))), { cf = cf, u = u, folder = folder })
		local seat = Plan.lane(f.seat, if mine then m.f[mine].seat else 0, n[f.team])
		local home, out = Plan.home(seat, n[f.team], left), Plan.out(seat, n[f.team], left)
		a.x, a.z = out.x, out.z
		p.A[i] = a
		p.men[i] = { i = i, team = f.team, seat = f.seat, n = n[f.team], left = left, front = a.front, nick = f.nick, ai = f.ai, r = f.r, hp = f.hp, max = f.max, down = f.down == true, home = home, out = out, mark = nil, own = nil, disc = nil, mine = i == mine }
		local x = p.men[i]
		x.mark = Pool.take("ring", V(0.1, 0.1, 0.1), p.colors[f.team], Enum.Material.Neon, nil, true)
		if i == mine then
			x.own = Pool.take("ring", V(0.1, 0.1, 0.1), OWN, Enum.Material.Neon, nil, true)
			x.disc = Pool.take("cyl", V(0.05, 0.1, 0.1), OWN, Enum.Material.Neon, 0, true)
		elseif Pool.small and a.tip then -- след от оружия на телефоне только у своего
			a.tip:Destroy()
			a.tip, a.trail = nil, nil
		end
	end
	for i, x in p.men do -- до первого хода смотрят на того, кто напротив
		for j, y in p.men do
			if y.team ~= x.team and (not p.foe[i] or y.seat == x.seat) then
				p.foe[i] = j
			end
		end
	end
	for i in p.men do
		thin(p, i)
	end
	budget(p)
	return p
end
function Stage.destroy(p: Pit)
	Acts.clear(p)
	for i, x in p.men do
		Fx.say(p.A[i], nil)
		Actor.destroy(p.A[i])
		for _, b in { x.mark or false, x.own or false, x.disc or false } :: { any } do
			if b then
				Pool.give(b)
			end
		end
	end
	for _, b in p.set do
		Pool.give(b)
	end
	p.held = false
	shade(p)
	Pool.cap = math.huge
	table.clear(p.cues)
	p.folder:Destroy()
end

-- модель догнала (письмо dream): перед ходом боец меняет тело, место и поза прежние
function Stage.dream(p: Pit, i: number, at: number)
	local m, a = p.men[i], p.A[i]
	if not m or not Look.wish(m.r) then
		return
	end
	Duel.cue(p, math.max(0, at - State.now()), function()
		task.spawn(function()
			local folder = game:GetService("ReplicatedStorage"):FindFirstChild("Dreams")
			if folder then
				folder:WaitForChild(m.r.dream, 1)
			end
			if a.gone or p.A[i] ~= a or not p.folder.Parent then
				return
			end
			if p.near and not a.hidden then
				local q = Duel.body(p, i, 0.5)
				Fx.star(q, WHITE, 2 * p.u, 9)
				Fx.puff(q, 5, p.colors[m.team], p.u, 1, 1.1)
				Duel.sound(p, "chime", 1.2, if i == p.mine then 0.8 else 0.4)
			end
			Actor.swap(a, grown(Look.of(m.r, Recipe.build(m.r))), function()
				m.front = a.front
				thin(p, i)
			end)
		end)
	end)
end

-------------------------------------------------------------------------------- выход
local function lay(p: Pit, i: number) -- лежит за канатами и приподнялся: оттуда и кидает
	local a, m = p.A[i], p.men[i]
	m.down, a.down, a.hidden, a.path = true, true, false, nil
	a.x, a.z, a.y = m.out.x, m.out.z, 0
	Puppet.mood(a.P, "dizzy")
	thin(p, i)
end
function Stage.enter(p: Pit, after: number)
	for i, m in p.men do
		local a = p.A[i]
		if m.down then
			lay(p, i)
			continue
		elseif after < -1 then
			a.hidden, a.x, a.z = false, m.home.x, m.home.z
			continue
		end
		Duel.cue(p, math.max(0, after) + (m.seat - 1) * 0.28 + (if m.left then 0 else 0.14), function() -- перемахнул через канаты
			a.hidden = false
			Actor.go(a, m.home.x, m.home.z, 0.55, 2.4, 1)
			Actor.play(a, "charge", { fade = 0 })
			Duel.sound(p, "swing", 0.9, 0.5)
			Duel.cue(p, 0.55, function()
				Fx.puff(Duel.point(p, a.x, 0.1, a.z), 6, DUST, p.u, 1)
				Duel.sound(p, "thud", 1.1, 0.5)
				Actor.play(a, "taunt", { fade = 0.1 })
			end)
		end)
	end
end

---------------------------------------------------------------------------------- ход
function Stage.turn(p: Pit, b: any)
	local after = math.max(0, b.at + b.open - State.now())
	Duel.cue(p, after, function()
		p.turn, p.phase, p.tick, p.view = b, "choose", 0, nil
		for i, j in b.foe do
			p.foe[i] = j
		end
		for i, m in p.men do
			local a, tell = p.A[i], b.tell[i]
			if not m.down and tell then
				a.busy = 0
				Actor.play(a, "tell_" .. tell, { fade = 0.14, hold = true })
			end
		end
		Stage.on(p, "turn", 0, b)
	end)
end

local function dirOf(p: Pit, from: number, to: number): Vector3
	local a, b = p.A[from], p.A[to]
	local x = p.cf:VectorToWorldSpace(V(b.x - a.x, 0, b.z - a.z))
	return if x.Magnitude > 0.05 then x.Unit else p.cf:VectorToWorldSpace(V(-a.side, 0, 0))
end
local function hand(p: Pit, i: number): Vector3
	local a = p.A[i]
	return Actor.at(a, if a.f.plan == "biped" or a.f.plan == "thing" then "hand" else "face").Position
end
local function chest(p: Pit, i: number): () -> Vector3
	return function()
		return Duel.body(p, i, 0.55)
	end
end

-- приём бойца: на телефоне только у своего и против своего, чужие бьют по-простому
local function own(p: Pit, a: number, b: number?): boolean
	return not Pool.small or a == p.mine or b == p.mine
end
local FAR = Moves.FAR
local RUN: { [string]: (p: Pit, e: Types.Event, o: any) -> () } = {}
RUN.strike = function(p: any, e: any, o: any)
	local i: number, v: any = e.who, e.v
	local a, foe = p.A[i], v.foe
	local m, kind = v.move, v.move.kind
	if a.down or a.gone then
		return
	end
	a.busy = 0.62
	p.foe[i] = foe
	Puppet.stop(a.P)
	local spot = o.spot[i]
	local clip = if FAR[kind] then Moves.CLIP[kind] or "shoot" elseif kind == "shield" or kind == "counter" or kind == "heal" then "kick" else Moves.CLIP[kind] or "jab"
	if v.order == "guard" then
		Actor.play(a, "guard", { fade = 0.06, hold = true })
		Actor.go(a, spot.x, spot.z, 0.2)
		if own(p, i, foe) then
			Power.ward(p, i, 0.55)
		end
		if v.res == "win" then -- закрылся и ответил
			Duel.clip(p, i, clip, 0.3, { cut = true })
		end
		return
	end
	local dodge = v.order == "dodge"
	if FAR[kind] then
		if dodge then
			Actor.go(a, spot.x, math.clamp(spot.z + 0.8, -Plan.Z + 0.5, Plan.Z - 0.5), 0.24, 0.5, 1)
		end
		Duel.clip(p, i, clip, 0.12)
		local el = if v.el ~= "normal" then v.el else a.own.element or "normal"
		Duel.cue(p, 0.1, function()
			local item = if kind == "throw" or kind == "shot" then Items.thrown(m, a.f) else nil
			if own(p, i, foe) and Power.shot(p, i, chest(p, foe), 0.22, nil, el) then
				if item then
					Strikes.shot(kind, "normal", hand(p, i), chest(p, foe), 0.2, p.u, { item = item })
				end
			elseif kind == "beam" then
				Strikes.beam(el, function()
					return hand(p, i)
				end, chest(p, foe), 0.24, p.u)
			elseif kind == "swarm" then
				Strikes.swarm(el, hand(p, i), chest(p, foe), 0.2, p.u, Items.of(m))
			else
				Strikes.shot(if kind == "cast" then "shot" else kind, el, hand(p, i), chest(p, foe), 0.2, p.u, { item = item })
			end
			Duel.sound(p, if kind == "throw" then "swing" else "shot", 1.1, 0.35)
		end)
	else
		local to = o.spot[foe]
		local over = (spot.x - to.x) * (a.x - p.A[foe].x) < 0 -- заходит врагу за спину: перепрыгивает
		Actor.go(a, spot.x, spot.z, 0.26, if over then 2.4 elseif dodge then 1.1 else 0.35, if dodge or over then 1 else 0)
		Duel.clip(p, i, clip, 0.3, { cut = true })
		Duel.sound(p, "swing", 0.9, 0.3)
	end
	Actor.wind(a, 0.3, if v.res == "win" then 1.1 else 0.8)
end
RUN.block = function(p: any, e: any)
	local a = p.A[e.who]
	Fx.star(Duel.body(p, e.who, 0.6) + dirOf(p, e.who, e.v.foe) * a.r * p.u, WHITE, p.u * 0.8, 6)
	Duel.sound(p, "block", nil, 0.5)
	Puppet.squash(a.P, 0.35)
end
RUN.miss = function(p: any, e: any)
	Duel.sound(p, "swing", 1.3, 0.4)
end
RUN.hurt = function(p: any, e: any, o: any)
	local i: number, v: any = e.who, e.v
	local a = p.A[i]
	local by = v.by
	local dir = if by then dirOf(p, by, i) else p.cf:VectorToWorldSpace(V(a.side, 0.3, 0)).Unit
	local big = o.big[e] == true
	local at = Duel.body(p, i, 0.58) - dir * a.r * 0.6 * p.u
	if big then
		local power = if v.hp <= 0 then 1.5 elseif v.team then 1.3 else 1.05
		local main = i == p.mine or by == p.mine or v.hp <= 0 or v.team
		if main or not Pool.small then
			Fx.hit(a.f, at, dir, if main then power else 0.7, v.el, p.u)
		else -- телефон: чужой удар без осколков
			Fx.star(at, Fx.color(v.el), p.u * 1.2, 7)
		end
		Rim.show(p, i, WHITE, 0.1)
		if by and main then
			Power.hit(p, by, i, dir, power * 0.75, v.el)
		end
		Duel.punch(p, dir, power * 0.8)
		Duel.sound(p, "heavy", nil, 0.7)
		if by == p.mine or i == p.mine or v.hp <= 0 then
			Duel.freeze(p, 0.07)
		end
	else
		Fx.star(at, WHITE, p.u * 0.55, 5)
	end
	Duel.sound(p, Stuff.of(a.f).sound, 1.05, if big then 0.8 else 0.4)
	Puppet.shake(a.P, if big then 1 else 0.5)
	Puppet.squash(a.P, if big then 0.8 else 0.4)
	Actor.recoil(a, if big then 0.95 else 0.55)
	if not a.down then
		Actor.play(a, if big then "hurt_big" else "hurt", { fade = 0.03 })
		if not a.path then
			Actor.go(a, math.clamp(a.x + a.side * (if big then 0.8 else 0.35), -Plan.X + 0.8, Plan.X - 0.8), a.z, 0.16)
		end
	end
	local own = p.mine ~= nil and (i == p.mine or by == p.mine)
	if v.d >= 0.5 and (own or v.team or v.hp <= 0) and not p.replaying then -- чужие тычки числами не засыпаем
		Fx.float(Duel.body(p, i, 0.85), "−" .. math.floor(v.d + 0.5), if big and own then "big" else "num", if i == p.mine then Color3.fromHex("#ff8a78") elseif by == p.mine then Color3.fromHex("#ffd23c") else nil, a)
	end
	if not p.replaying then
		p.men[i].hp = v.hp
		Stage.on(p, "hurt", i, v)
	end
end
RUN.heal = function(p: any, e: any)
	Fx.float(Duel.body(p, e.who, 1.02), "+" .. math.floor(e.v.d + 0.5), "good", Color3.fromHex("#8fe06a"), p.A[e.who])
	Duel.sound(p, "chime", 1.2, 0.5)
	if not p.replaying then
		p.men[e.who].hp = e.v.hp
		Stage.on(p, "heal", e.who, e.v)
	end
end
RUN.status = function(p: any, e: any) -- поскользнулся: ноги вперёд
	local a = p.A[e.who]
	if a.down then
		return
	end
	a.busy = 0.7
	Actor.play(a, "stun", { fade = 0.05 })
	a.spin = { t = 0, dur = 0.5, turns = 1 }
	Duel.sound(p, "slide", 1.2, 0.6)
end
RUN.toss = function(p: any, e: any) -- из-за канатов: вещь летит дугой
	local i: number, v: any = e.who, e.v
	local a, to = p.A[i], v.foe or v.ally
	Actor.play(a, "throw", { fade = 0.08 })
	Actor.wind(a, 0.12, 0.8)
	Puppet.mood(a.P, "angry")
	local under = v.order == "dodge"
	Duel.cue(p, 0.06, function()
		local key = if Things.list[v.thing] then v.thing else Things.sculpt(v.thing)
		Strikes.shot("throw", "normal", Duel.body(p, i, 0.95), function()
			return Duel.body(p, to, if under then 0.05 else 0.6)
		end, 0.24, p.u, { item = if key then { key = key } else nil, up = 2.4 })
		Duel.sound(p, "swing", 1.2, 0.5)
	end)
end
RUN.team = function(p: any, e: any) -- общий удар: свои подпрыгивают, на врага падает знак приказа цвета команды
	local v: any = e.v
	local color = p.colors[v.team]
	for i, m in p.men do
		local a = p.A[i]
		if m.team == v.team and not m.down then
			Puppet.squash(a.P, 0.5)
			Fx.ring(Duel.point(p, a.x, 0.12, a.z), color, 1.5 * p.u, 0.35)
		end
	end
	local foe = v.foe
	Acts.add(p, 0.42, function(x)
		local t = x.thing("fist", 1, color)
		return function(time: number)
			local k = math.min(1, time / 0.2)
			local down = CFrame.new(Duel.body(p, foe, 1) + V(0, (1 - k * k) * 5 * p.u, 0)) * CFrame.Angles(-math.pi / 2, 0, 0)
			Acts.put(t, down, 2.6 * math.min(1, time / 0.08) * (if time > 0.32 then math.max(0.02, (0.42 - time) / 0.1) else 1))
		end
	end)
	Duel.cue(p, 0.2, function()
		Fx.ring(Duel.point(p, p.A[foe].x, 0.1, p.A[foe].z), color, 3 * p.u, 0.4)
		Duel.sound(p, "boom", 1.2, 0.6)
	end)
	Stage.on(p, "team", 0, v)
end
RUN.hold = function(p: any, e: any)
	Rim.show(p, e.who, Color3.fromHex("#ffd23c"), 0.8)
	Duel.sound(p, "charge", 1.2, 0.6)
	Puppet.mood(p.A[e.who].P, "angry")
	Stage.on(p, "hold", e.who, e.v)
end
RUN.ko = function(p: any, e: any, o: any) -- вылетел за канаты
	local i = e.who
	local a, m = p.A[i], p.men[i]
	a.busy = 2
	Duel.cue(p, 0.06, function()
		a.path, a.y = nil, math.max(0, a.y)
		local to: Plan.Spot = o.out or m.out
		Actor.go(a, to.x, to.z, 0.62, 2.6, 2)
		Actor.play(a, "hurt_big", { fade = 0.03 })
		Duel.sound(p, "slide", 0.8, 0.6)
		Duel.cue(p, 0.62, function()
			Fx.puff(Duel.point(p, a.x, 0.1, a.z), 9, DUST, p.u, 1.2, 1.4)
			Duel.sound(p, "thud", 0.8, 1)
			Duel.punch(p, V(0, -0.6, 0), 0.5)
			a.down = true
			Actor.play(a, "knockdown", { fade = 0.05, speed = 1.5, hold = true })
			Puppet.mood(a.P, "dizzy")
			Duel.cue(p, 0.6, function()
				if a.down and not p.replaying then
					Actor.play(a, "getup", { fade = 0.1 })
					thin(p, i)
				end
			end)
		end)
	end)
	if not p.replaying then
		m.down = true
		Stage.on(p, "ko", i, e.v)
	end
end

local function perform(p: Pit, ev: { Types.Event }, after: number, spot: { Plan.Spot }, big: any, out: Plan.Spot?)
	local o = { spot = spot, big = big, out = out }
	for _, e in ev do
		local run = RUN[e.k]
		if run then
			Duel.cue(p, after + e.t, function()
				run(p, e, o)
			end)
		end
	end
end
local function spots(p: Pit, ev: { Types.Event }): { Plan.Spot }
	local home, foe, up, far = {}, {}, {}, {}
	for i, m in p.men do
		home[i], up[i], far[i] = m.home, false, false
	end
	for _, e in ev do
		if e.k == "strike" then
			foe[e.who], up[e.who], far[e.who] = e.v.foe, true, FAR[e.v.move.kind] == true
		end
	end
	return Plan.meet(p.men, home, foe, up, far)
end

function Stage.go(p: Pit, g: any)
	local after = g.at - State.now()
	p.log[g.n] = { g = g, down = {} }
	for i, m in p.men do
		p.log[g.n].down[i] = m.down
	end
	if after < -2 then -- отстали: только итог
		for i, m in p.men do
			m.hp = g.hp[i]
			if m.hp <= 0 and not m.down then
				lay(p, i)
			end
		end
		Stage.on(p, "sync", 0, g)
		return
	end
	after = math.max(0, after)
	Duel.cue(p, after, function()
		p.phase, p.turn = "act", nil
		Stage.on(p, "go", 0, g)
	end)
	perform(p, g.ev, after, spots(p, g.ev), Plan.big(g.ev, p.mine))
	for _, e in g.ev do
		p.till = math.max(p.till, p.t + after + e.t + 0.4)
	end
	local at, who, by = Plan.look(g.ev, p.mine)
	if at then
		local more, fell = {}, false -- кто ещё бьёт его вблизи: «двое на одного» видно целиком
		for _, e in g.ev do
			local v: any = e.v
			if e.k == "strike" and v.foe == who and e.who ~= by and not FAR[v.move.kind] then
				table.insert(more, e.who)
			end
			fell = fell or e.k == "ko" and e.who == who
		end
		Duel.cue(p, after + math.max(0, at - 0.28), function()
			p.view = { who = who, by = by, more = more, fell = fell, till = p.t + (if fell then 1.1 else 0.85) } -- падение досматриваем до земли
		end)
	end
	Duel.cue(p, after + 2, function() -- показ и счёт сервера сошлись
		for i, m in p.men do
			m.hp = g.hp[i]
		end
		Stage.on(p, "sync", 0, g)
	end)
end

---------------------------------------------------------------------------------- итог
local function cheer(p: Pit, win: number)
	for i, m in p.men do
		local a = p.A[i]
		if m.team == win then
			a.busy = 9
			if m.down then
				Actor.play(a, "taunt", { fade = 0.1 })
			else
				Actor.play(a, "win" .. (i % 3 + 1), { fade = 0.12 })
				Puppet.mood(a.P, "joy")
			end
		elseif not m.down then
			a.busy = 9
			Actor.play(a, "lose", { fade = 0.15, hold = true })
			Puppet.mood(a.P, "glum")
		end
	end
end
Stage.WIN, Stage.LEAD, Stage.HOLD = 0.85, 0.5, 0.75 -- сколько радуются до повтора; герой крупно до удара; после удара
Stage.SLOW = { k = 0.2, left = 0.65 } -- миг удара
-- Лучший момент снят заново: на ринге только герой и тот, кого он достал. Герой крупно, бросок или удар, замедленная отдача, полёт
local function again(p: Pit, m: any, log: any, ev: { Types.Event })
	p.replaying = true
	Acts.clear(p)
	local hero, foe = p.men[m.i], if m.foe then p.men[m.foe] else nil
	local h = p.A[m.i]
	local first, hit, far = math.huge, nil :: number?, false
	local big: any = {}
	for _, e in ev do
		big[e] = e.k == "hurt"
		first = math.min(first, e.t)
		if e.k == "hurt" or e.k == "heal" then
			hit = hit or e.t
		elseif e.k == "strike" and e.who == m.i then
			far = FAR[(e.v :: any).move.kind] == true
		end
	end
	local reach = if m.foe then h.front + p.A[m.foe].front + 0.3 else 2
	-- помогает своему: тот стоит ближе к середине, оба смотрят друг на друга
	local at, to, out = Plan.pair(hero.left, log.down[m.i], reach, far)
	local spot: { Plan.Spot } = {}
	for i, x in p.men do
		local a = p.A[i]
		local on = i == m.i or i == m.foe
		a.path, a.spin, a.frozen, a.kick, a.wind, a.busy = nil, nil, nil, nil, nil, 6
		a.hidden = not on
		a.P.skip = 2 -- далёких кукла двигает раз в три кадра; спрятать надо сразу
		spot[i] = if i == m.foe then to else at
		if on then
			a.x, a.z, a.y = spot[i].x, spot[i].z, 0
			a.down = i == m.i and log.down[i]
			Puppet.mood(a.P, if a.down then "angry" else a.P.rig.mood)
			if not a.down then
				Puppet.stop(a.P)
				if i == m.i and not far then -- разбег
					a.x += (if x.left then -1 else 1) * 2.4
				end
			end
		end
	end
	if m.foe then
		p.foe[m.i], p.foe[m.foe] = m.foe, m.i
	end
	p.view, p.cut = { who = m.i, by = nil, solo = true, till = math.huge }, true
	perform(p, ev, Stage.LEAD - first, spot, big, out)
	local when = Stage.LEAD + (hit or first) - first
	if foe then
		Duel.cue(p, math.max(Stage.LEAD, when - 0.2), function()
			p.view = { who = m.foe, by = m.i, pair = true, till = math.huge }
		end)
	end
	Duel.cue(p, when + 0.02, function()
		p.stop = 0
		p.slow = { k = Stage.SLOW.k, left = Stage.SLOW.left }
	end)
	Stage.on(p, "replay", m.i, m)
	return when
end
function Stage.over(p: Pit, o: any)
	p.win = o.win
	-- остановки кадра копятся, и показ отстаёт от писем: сперва доигрываем последний удар
	local wait = math.clamp(p.till - p.t, 0.05, 0.8)
	Duel.cue(p, wait, function()
		p.phase, p.turn = "over", nil
		p.view = { team = o.win, till = math.huge }
		cheer(p, o.win)
		Stage.on(p, "over", 0, o)
	end)
	local m = o.moment
	local log = m and p.log[m.n]
	local ev = if log then Plan.replay(log.g.ev, m) else {}
	if #ev == 0 then
		return
	end
	Duel.cue(p, wait + Stage.WIN - 0.05, function()
		local foe = table.clone(p.foe)
		Duel.cue(p, again(p, m, log, ev) + Stage.HOLD, function()
			p.replaying, p.slow, p.foe = false, nil, foe
			Acts.clear(p)
			for i, x in p.men do
				local a = p.A[i]
				a.hidden, a.path, a.spin, a.y = false, nil, nil, 0
				if x.down then
					lay(p, i)
				else
					a.x, a.z, a.down = x.home.x, x.home.z, false
				end
			end
			p.view, p.cut = { team = o.win, till = math.huge }, true
			cheer(p, o.win)
			Stage.on(p, "end", 0, o)
		end)
	end)
end

--------------------------------------------------------------------------------- кадр
local function clock(p: Pit, dt: number): number
	local want = 1
	if p.stop > 0 then
		p.stop -= dt
		want = 0.02
	elseif p.slow then
		p.slow.left -= dt
		want = p.slow.k
		if p.slow.left <= 0 then
			p.slow = nil
		end
	end
	p.rate = if want < p.rate then want else math.min(want, p.rate + dt * 9)
	local s = dt * p.rate
	p.t += s
	local i = 1
	while i <= #p.cues do
		local c = p.cues[i]
		if c.t <= p.t then
			table.remove(p.cues, i)
			c.fn()
			i = 1
		else
			i += 1
		end
	end
	return s
end
local half = 0
function Stage.step(p: Pit, dt: number)
	local s = clock(p, dt)
	p.tick += s
	half = (half + 1) % 2
	local turn = p.turn
	p.beat += 1
	if p.beat % 12 == 0 then
		budget(p)
	end
	shade(p)
	for i, m in p.men do
		local a = p.A[i]
		local skip = Pool.small and i % 2 ~= half and i ~= p.mine and not p.cut -- телефон: чужих двигаем через кадр, а при склейке всех разом
		if not skip then
			local k = if Pool.small and i ~= p.mine then s * 2 else s
			local x: Dance.Pose = { dx = 0, dz = 0, bend = 0, roll = 0, hop = 0 }
			if p.phase == "choose" and turn and not m.down then
				x = Dance.wind(turn.tell[i], p.tick + i * 0.19)
			end
			local e = 1 - math.exp(-k * 20)
			a.bend += (x.bend * 0.8 - a.bend) * e
			a.roll += (x.roll - a.roll) * e
			a.hop += (x.hop - a.hop) * e
			local foe = p.A[p.foe[i]] or a
			local at = if m.down then m.out else m.home
			Actor.step(a, foe, { at.x - a.side * x.dx * 0.7, at.z + x.dz * 0.4 }, 1, p, k)
		end
		local r = math.clamp(a.r * 2.3, 1.7, 4.2) * p.u
		local spot = if a.hidden then Pool.AWAY else p.cf * CFrame.new(V(a.x, 0.09, a.z) * p.u) * CFrame.Angles(math.pi / 2, 0, 0)
		if m.mark then
			Pool.size(m.mark, V(r, r, 0.5 * p.u))
			Pool.move(m.mark, spot)
		end
		if m.own and m.disc then -- свой: жёлтый круг пошире командного и свет под ногами
			local w = r * (1.3 + 0.07 * math.sin(p.t * 5))
			Pool.size(m.own, V(w, w, 1.1 * p.u))
			Pool.move(m.own, spot)
			Pool.size(m.disc, V(0.04, r * 0.96, r * 0.96))
			Pool.move(m.disc, spot * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0.03, 0, 0))
		end
		if not a.gone then
			Fx.sayAt(a, Duel.body(p, i, 1.12))
		end
	end
end

-- над головой: там имя и полоска
function Stage.head(p: Pit, i: number): Vector3
	return Duel.body(p, i, 1.1)
end

-- Что в кадре: точки, поворот, подъём, угол, скорость камеры
function Stage.shot(p: Pit, tall: boolean): ({ Vector3 }, number, number, number, number)
	local pts: { Vector3 } = {}
	local function body(i: number, low: number, high: number, more: number)
		local a = p.A[i]
		local at = if p.replaying or i == p.mine then a.x else math.clamp(a.x, -Plan.X, Plan.X) -- вылетел за канаты: камера за ним не пятится
		for _, x in { -a.r - more, a.r + more } do
			for _, y in { low, high } do
				table.insert(pts, (p.cf:PointToWorldSpace(V(at + x, math.min(1, a.y * 0.6) + a.h * y, a.z) * p.u)))
			end
		end
	end
	local side = math.atan2(-p.cf.LookVector.X, -p.cf.LookVector.Z)
	local v = p.view
	if v and v.till < p.t then
		p.view, v = nil, nil
	end
	if v and v.solo then -- герой повтора крупно, чуть из-под его взгляда
		body(v.who, 0, 1.1, 0.3)
		return pts, side + (if p.men[v.who].left then 0.45 else -0.45) * (if tall then 0.4 else 1), 0.1, 34, 9
	elseif v and v.who then
		body(v.who, 0, 1.2, 0.4)
		if v.by and v.by ~= v.who then
			body(v.by, 0, 1.2, 0.4)
		end
		for _, i in v.more or {} do
			body(i, 0, 1, 0)
		end
		local a, b = p.A[v.who], p.A[v.by or v.who]
		if v.pair then -- вдвоём на пустом ринге: сбоку и низко. Улетает — шире угол, а не дальше камера: сзади мачты и трибуны
			local gap = math.clamp((math.abs(a.x - b.x) - 5) / 6, 0, 1)
			return pts, side + (if tall then 0.6 elseif p.men[v.who].left then -0.16 else 0.16), 0.1, 38 + gap * 22, 9
		end
		local lean = if p.men[v.who].left == (v.fell == true) then 0.3 else -0.3 -- падает: смотрим от середины ринга, лежащие у канатов остаются позади него
		local back = math.clamp((3.3 - (a.z + b.z) / 2) / 6.6, 0, 1) -- дальний ряд: смотрим сверху, поверх тех, кто ближе
		local wide = math.clamp((math.abs(a.x - b.x) - 3) / 7, 0, 1) -- стоят далеко друг от друга: шире угол, а не дальше камера
		return pts, side + (if tall then 0.6 else lean * (1 - wide * 0.6)), 0.14 + back * 0.3, 38 + wide * 12, 8
	elseif v and v.team then
		for i, m in p.men do
			if m.team == v.team then -- вся команда, и те, кто у канатов
				body(i, 0, 1.12, 0.1)
			end
		end
		if #pts > 0 then
			return pts, side + (if p.flip == (v.team == 2) then -0.2 else 0.2), 0.2, 44, 4
		end
	end
	for i, m in p.men do
		if not m.down or m.mine then -- свой и лёжа в кадре: выбирает, что кинуть, и кидает
			body(i, 0, if p.phase == "choose" then 1.04 else 1.1, 0)
		end
	end
	for _, x in { -Plan.X, Plan.X } do -- канаты всегда в кадре: видно и тех, кто за ними
		table.insert(pts, (p.cf:PointToWorldSpace(V(x * (if tall then 0.9 else 1.06), 0.4, 0.4) * p.u)))
	end
	return pts, side + (if tall then 0.95 else math.sin(State.now() * 0.2) * 0.08), if tall then 0.42 else 0.27, 42, 3.4
end

Stage.run = RUN
return Stage
