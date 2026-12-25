--!strict
-- Бои на крыше: по письмам сервера держит свой такой же Fight и ставит его на сцену. Постановка — в папке Fight.
-- Своих правил нет: beat и go зовутся ровно по разу на такт, как в docs/EVENTS.md.
local Workspace = game:GetService("Workspace")

local Choice = require("./Fight/Choice")
local Actor = require("./Fight/Actor")
local Acts = require("./Fight/Acts")
local Birth = require("./Fight/Birth")
local Dance = require("./Fight/Dance")
local Duel = require("./Fight/Duel")
local Ending = require("./Fight/Ending")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Forge = require("./Fight/Forge")
local Fx = require("./Fx")
local Glitch = require("./Fight/Glitch")
local Look = require("./Fight/Look")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local UserInputService = game:GetService("UserInputService")
local Play = require("./Fight/Play")
local Pool = require("./Fight/Pool")
local Puppet = require("./Puppet") :: any
local Scene = require("./Scene")
local Sound = require("./Sound")
local State = require("./State")
local Strikes = require("./Fight/Strikes")
local Tell = require("./Fight/Tell")
local Turns = require("./Fight/Turns")
local Types = require("@game/ReplicatedStorage/Shared/Types")
require("./Fight/Legend")

export type Duel = Duel.Duel
local Arena = {}
local duels: { [number]: Duel } = {}
Arena.duels = duels
local LIMIT = if Pool.small then 2 else 4 -- столько боёв показываем разом
local NEAR = 80 -- дальше бой идёт упрощённо

local hooks: { (d: Duel, k: string, who: number, v: any) -> () } = {}
function Arena.on(fn: (d: Duel, k: string, who: number, v: any) -> ())
	table.insert(hooks, fn)
end
Duel.on = function(d, k, who, v)
	Scene.event(d, k, who, v)
	for _, fn in hooks do
		fn(d, k, who, v)
	end
end

function Arena.mine(): Duel?
	for _, d in duels do
		if d.mine then
			return d
		end
	end
	return nil
end
local function eye(): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end
-- бой, на который сейчас смотрят: свой или ближайший. Свалка (client/Brawl) — тоже бой: у неё те же часы, место и камера
Arena.brawl = nil :: any
function Arena.focus(reach: number?): Duel?
	local own, brawl = Arena.mine(), Arena.brawl
	if own then
		return own
	elseif brawl and brawl.mine then
		return brawl
	end
	local best, far = nil, reach or 60
	if brawl and (brawl.cf.Position - eye()).Magnitude < far then
		best, far = brawl, (brawl.cf.Position - eye()).Magnitude
	end
	for _, d in duels do
		local r = (d.cf.Position - eye()).Magnitude
		if r < far then
			best, far = d, r
		end
	end
	return best
end

local function drop(id: number)
	local d = duels[id]
	if d then
		duels[id] = nil
		Acts.clear(d)
		Birth.stop(d)
		Duel.destroy(d)
		Duel.on(d, "close", 0, {})
	end
end

-- нового боя мест нет: свой вытесняет самый далёкий чужой
local function room(m: Types.Match): boolean
	local n, worst, far = 0, nil :: Duel?, -1
	for _, d in duels do
		n += 1
		local r = (d.cf.Position - eye()).Magnitude
		if not d.mine and r > far then
			worst, far = d, r
		end
	end
	if n < LIMIT then
		return true
	end
	local own = m.a.user == State.user and not m.a.ghost or m.b.user == State.user and not m.b.ghost
	if worst and (own or m.place == 0) then
		drop(worst.id)
		return true
	end
	return false
end

function Arena.open(m: Types.Match, at: number)
	drop(m.id)
	for id, d in duels do
		if d.place == m.place then
			drop(id)
		end
	end
	if not room(m) then
		return
	end
	local d = Duel.new(m)
	duels[m.id] = d
	Duel.on(d, "open", 0, {})
	local after = at - State.now()
	if after < -2 then
		Birth.stop(d)
	else
		Birth.start(d, after)
	end
end

-- Вошёл посреди боя: сервер присылает прошлые такты подряд, считаем их молча.
local function silent(d: Duel)
	for i, h in d.hud do
		local w = d.F.who[i]
		h.hp, h.meter, h.will, h.el = w.hp, w.meter, w.will, w.el
	end
	d.phase = "clash"
	d.fx.late = true
end
local function catch(d: Duel) -- догнали: показать то, что уже действует
	if d.fx.late then
		d.fx.late = nil
		Birth.stop(d)
		for i, w in d.F.who do
			if w.glitch then
				Glitch.start(d, w.glitch, i)
			end
		end
	end
end

local function tells(d: Duel, b: Types.Beat)
	for i, t in b.tells do
		local a = d.A[i]
		local order = t.order or (if d.mine == i then d.F.tell[i] else nil)
		if order and not a.still and not a.gone then
			a.busy = 0
			-- выдал себя: замах начнёт чуть позже, чтобы лицо успели разглядеть
			Duel.cue(d, if t.cue and i ~= d.mine then Tell.LONG - Tell.LEAD else 0, function()
				if d.beat == b and d.phase == "choose" then
					Actor.play(a, "tell_" .. order, { fade = 0.12, hold = true })
				end
			end)
			Fx.puff(Duel.point(d, a.x, 0.1, a.z), 3, Color3.fromHex("#efe6d6"), d.u, 0.6)
		end
	end
	Duel.sound(d, "tick", 0.8, 0.5)
	Duel.look(d, "tell", if d.mine then 3 - d.mine else 0, b.close - b.open)
	d.phase = "choose"
	Dance.start(d, b.tells)
	Duel.on(d, "choose", 0, b)
end

function Arena.beat(id: number, at: number)
	local d = duels[id]
	if not d or d.F.win then
		return
	end
	local b, near = Fight.beat(d.F)
	d.beat, d.beatAt, d.n, d.order = b, at, b.n, nil
	if State.now() > at + b.dur + 1 then
		silent(d)
		return
	end
	catch(d)
	if at - State.now() < -0.3 then
		Birth.stop(d)
	end
	local after = math.max(0, at - State.now())
	if b.kind == "clash" then
		Turns.tidy(d, d.F.clash)
		-- прошлая схватка ещё доигрывает — сходимся, как только встанут
		local wait = math.max(after, math.min(after + 0.45, d.busy - d.t))
		Play.jabs(d, near, wait)
		Duel.cue(d, after, function()
			d.phase = "near"
			local say = (b :: any).say
			if say then -- реплика врага намекает на его привычку
				Fx.say(d.A[say.who], Duel.body(d, say.who, 1.28), if State.lang == "en" then say.en else say.ru, 2.8)
			end
			Duel.on(d, "clash", 0, b)
		end)
		if b.close > b.open then
			for i, t in b.tells do
				if t.cue and i ~= d.mine then -- замах ложный: выдаёт себя до окна
					local key = t.cue
					Duel.cue(d, math.max(wait + 0.85, after + b.open) - Tell.LEAD, function()
						if d.beat == b then
							Tell.cue(d, i, key)
							Duel.on(d, "cue", i, key)
						end
					end)
				end
			end
			Duel.cue(d, math.max(wait + 0.85, after + b.open), function()
				if d.beat == b then
					tells(d, b)
				end
			end)
		end
	elseif b.kind == "glitch" then
		Duel.cue(d, after + 0.05, function()
			d.phase = "glitch"
			for _, x in b.glitch or {} do
				Glitch.start(d, x.key, x.who)
			end
			local first = (b.glitch or {})[1]
			Duel.look(d, "glitch", if first then first.who else 0, 1.9)
			Duel.on(d, "glitching", 0, b)
		end)
	elseif b.kind == "patch" then
		Duel.cue(d, after, function()
			d.phase = "patch"
			d.home = 3.1
			Duel.slowly(d, 0.45, b.close - 0.2) -- пока пишут, время тянется
			Duel.look(d, "wide", 0, b.close)
			Duel.on(d, "patching", 0, b)
		end)
	end
end

function Arena.go(id: number, n: number, inputs: { Types.Input }, at: number)
	local d = duels[id]
	if not d or not d.beat or d.n ~= n then
		return
	end
	local kind = d.beat.kind
	local events = Fight.go(d.F, inputs)
	if State.now() > at + 1.6 and not d.F.win then
		silent(d)
		return
	end
	catch(d)
	local after = math.max(0, at - State.now())
	d.slow = nil
	Duel.on(d, "go", 0, inputs)
	local won: Types.Event? = nil
	for _, e in events do
		if e.k == "win" then
			won = e
		end
	end
	local wait = 0.4
	if kind == "clash" then
		wait = Play.clash(d, events, after) + (if won and won.v.by == "ko" then 0.42 else 0.9)
	else
		Duel.cue(d, after, function()
			d.phase = "act"
		end)
		for _, e in events do
			if e.k ~= "win" and e.k ~= "ko" then
				Duel.cue(d, after + e.t, function()
					Play.one(d, e)
				end)
			end
		end
	end
	if won then
		local w = won
		Duel.cue(d, after + math.max(w.t, wait), function()
			Ending.win(d, w.who, w.v)
		end)
	end
end

function Arena.over(id: number, r: any)
	local d = duels[id]
	if not d then
		return
	end
	if not d.F.win and type(r) == "table" and (r.win == 1 or r.win == 2) then -- кто-то ушёл или мы отстали
		d.F.win = r.win
		table.clear(d.cues)
		Ending.win(d, r.win, { by = "left", why = r.why })
	end
	Duel.on(d, "result", 0, r)
end

-- Свой приказ: в сеть и сразу на бойца. Чужим его видно только в развязке. Сменить можно один раз (Fight/Choice).
function Arena.order(order: string)
	local d = Arena.mine()
	if d and d.mine and d.phase == "choose" and Choice.can(d, order) then
		local must = Fight.must(d.F, d.mine)
		local fits = must == nil or must == order -- первый бой ждёт верную кнопку: другая не засчитана, жать можно сразу
		if fits then
			Choice.take(d, order)
		end
		State.go("order", order)
		if not fits then
			return
		end
		local a = d.A[d.mine]
		if not a.still and not a.gone then
			Actor.play(a, "tell_" .. order, { fade = 0.08, hold = true })
			Puppet.squash(a.P, 0.4)
		end
	end
end

-- Сервер не засчитал приказ: боец снова ждёт. Верный успели нажать — опоздавший ответ уже ни при чём.
local function refuse(id: number, n: number, order: string, must: string)
	local d = duels[id]
	if not d or not d.mine or d.n ~= n or d.phase ~= "choose" or d.order == must then
		return
	end
	local a = d.A[d.mine]
	if d.order and not a.still and not a.gone then
		Actor.play(a, "tell_" .. d.F.tell[d.mine], { fade = 0.12, hold = true })
	end
	d.order = nil
	Duel.on(d, "no", d.mine, { order = order, must = must })
end

-------------------------------------------------------------------------- музыка
local function music()
	local d = Arena.focus(45)
	if State.screen == "write" then
		Sound.music("calm", 0.7)
	elseif d and d == Arena.brawl then
		Sound.music(if d.phase == "over" then "calm" elseif d.last then "hot" else "fight", if d.mine then 1 else 0.45)
	elseif d then
		local hot = d.F.clash >= 6 or d.hud[1].hp < 32 or d.hud[2].hp < 32
		if d.phase == "over" then
			Sound.music("calm", 0.4)
		else
			Sound.music(if hot then "hot" else "fight", if d.mine then 1 elseif State.screen == "fight" then 0.8 else 0.45)
		end
	else
		Sound.music("calm", 0.35)
	end
end

local chimed = 0
function Arena.step(dt: number)
	local main = Arena.focus()
	local from = eye()
	for id, d in duels do
		d.main = d == main
		d.near = d.main or d.mine ~= nil or (d.cf.Position - from).Magnitude < NEAR and Arena.mine() == nil
		Dance.step(d, dt)
		local s = Duel.step(d, dt)
		Birth.step(d, s)
		Forge.step(d, s)
		for i, a in d.A do
			if not a.gone then
				Fx.sayAt(a, Duel.body(d, i, 1.12))
				local tag = d.fx["chest" .. i]
				if tag then
					Fx.shift(tag, if a.hidden then Pool.AWAY else Actor.at(a, "chest") * CFrame.new(0, 0, 0.14 * d.u))
				end
			end
		end
		if d.close and State.now() > d.close then
			drop(id)
		end
	end
	Fx.rate = if main then main.rate else 1
	Sound.deep(main ~= nil and main.near and main.rate < 0.5 and main.slow ~= nil)
	Scene.step(dt, if State.screen == "write" and main and not main.mine then nil else main)
	Acts.step(dt)
	Strikes.step(dt * Fx.rate)
	Pool.flush()
	chimed -= dt
	if chimed <= 0 then
		chimed = 0.5
		music()
	end
end

-- Письма о лепке: ("dream", бой, кто, что, когда, есть ли модель)
local function dream(id: number, who: number, what: string, at: number, ok: boolean?)
	local d = duels[id]
	if not d or not d.A[who] then
		return
	elseif what == "wait" then
		Forge.wait(d, who, at)
	elseif what == "out" then
		Forge.out(d, who, at, ok == true)
	elseif what == "swap" then
		Forge.swap(d, who, at)
	end
end
-- На модель пожаловались: кто в ней — сейчас же в запасном теле, и больше её не берём
function Arena.hide(key: string)
	Look.hide(key)
	Puppet.hide(key)
	local all: { Actor.Actor } = {}
	for _, d in duels do
		table.move(d.A, 1, #d.A, #all + 1, all)
	end
	if Arena.brawl then
		table.move(Arena.brawl.A, 1, #Arena.brawl.A, #all + 1, all)
	end
	for _, a in all do
		if a.f.dream == key or a.own.dream == key then
			Actor.bare(a)
		end
	end
end

function Arena.start()
	Scene.start()
	Net.get("Tell").OnClientEvent:Connect(function(what: string, key: any)
		if what == "hide" and type(key) == "string" then
			Arena.hide(key)
		end
	end)
	-- пока бойца лепят, стук по экрану копит заряд. Кнопкам он не мешает: заряд только для вида
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			Forge.tap(Arena.mine())
		end
	end)
	Net.get("Match").OnClientEvent:Connect(function(what: string, a: any, b: any, c: any, e: any, g: any)
		if what == "open" then
			Arena.open(a, b, c)
		elseif what == "beat" then
			Arena.beat(a, c)
		elseif what == "no" then
			refuse(a, b, c, e)
		elseif what == "go" then
			Arena.go(a, b, c, e)
		elseif what == "dream" then
			dream(a, b, c, e, g)
		elseif what == "over" then
			Arena.over(a, b)
		elseif what == "close" then
			local d = duels[a]
			if d then
				d.close = State.now() + 0.3
			end
		end
	end)
end

return Arena
