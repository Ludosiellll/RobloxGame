--!strict
-- Связывает всё на клиенте: что пришло с сервера, что нажал игрок, куда смотрит камера.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Arena = require("./Arena")
local Bases = require("./Bases")
local Cheer = require("./Cheer")
local Fx = require("./Fx")
local Hero = require("./Hero")
local Hud = require("./Hud")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Plates = require("./Plates")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("./Ui")
local View = require("./View")
local WorkView = require("./WorkView")

local player = Players.LocalPlayer
local tr = State.tr
local clock = 0

-------------------------------------------------------------------------- режимы
local SEATED = { pick = true, lab = true, gen = true, fight = true, work = true, res = true, duel = true, album = true, shop = true }

local function screen()
	local me = State.me
	if not me then
		return
	end
	local mode = State.mode
	if mode == "pick" then
		Bases.write(me.base, tr("новая папка (3)"), tr("Кем будет твоя ИИ?"), { tr("chatGPD всё знает. Иногда даже правильно."), tr("Clawde сначала поблагодарит за вопрос.") })
	elseif mode == "work" then
		WorkView.write()
	elseif me.ai then
		local name = Numbers.ais[me.ai].name
		local s = Arena.at(me.base)
		if s and (mode == "fight" or mode == "duel" or mode == "res") then
			Bases.write(me.base, name, `{s.m.a.nick} : {s.m.b.nick}`, { "> " .. s.m.a.prompt, "> " .. s.m.b.prompt }, me.ai)
		else
			local draft = Text.trim(State.draft)
			local n = #Text.words(draft)
			Bases.write(me.base, name, if n > 0 then draft else tr("Кого создать?"), { if n > 0 then tr("слов: {n} из {m}", { n = n, m = me.words }) else tr("> жду промпт") }, me.ai)
		end
	end
end

local function character(): (Model?, Humanoid?)
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid")
end

local function seat()
	-- за ноутбуком персонаж стоит на месте и не заслоняет экран
	local c, h = character()
	local sit = SEATED[State.mode] == true
	if c and h then
		h.WalkSpeed = if sit then 0 else 26
		h.JumpHeight = if sit then 0 else 11
		if sit and State.me then
			c:PivotTo(Places.spawn(State.me.base))
		end
	end
	GuiService.TouchControlsEnabled = not sit
end

local function go(mode: string)
	local was = State.mode
	State.mode = mode
	local me = State.me
	if me then
		if mode ~= "work" and WorkView.now then
			WorkView.stop()
		end
		local own = Arena.own()
		if own and mode ~= "fight" and mode ~= "duel" and mode ~= "res" then
			Arena.stop(own.m.id)
		end
		if mode == "pick" then
			Hero.pick(me.base)
		elseif mode == "lab" or mode == "work" or mode == "album" or mode == "shop" or mode == "gen" then
			Hero.show(me.base, me, mode == "work")
		else
			Hero.hide()
		end
		Bases.hide = mode ~= "walk"
	end
	if SEATED[mode] ~= SEATED[was] then
		seat()
		if mode == "walk" then
			View.free()
		end
	end
	if was == "walk" or was == "wait" then
		View.snap = true
	end
	screen()
	Hud.draw()
end

local function hello()
	local me = State.me
	local list = { "Ещё промпт?", "Я стал умнее. Проверь.", "Напиши, кого создать." }
	Hero.say(tr(if me.fights > 0 then list[me.fights % 3 + 1] elseif me.ai == "gpd" then "Напиши любого бойца. Я всё умею." else "Отличный выбор. Кого создаём?"), 5)
end
local function lab(daily: boolean?)
	State.daily = daily == true
	go("lab")
	hello()
end

------------------------------------------------------------------------- кнопки
local do_ = Hud.on
do_.pick = function(ai: string)
	State.go("pick", ai)
end
do_.typed = function()
	Sound.play("pop", 1.6 + math.random() * 0.4, 0.25)
	if State.me and SEATED[State.mode] and State.mode ~= "duel" then
		Fx.tap(State.me.base)
	end
	screen()
end
do_.make = function(text: string)
	local daily = State.daily
	go("gen")
	Hero.say(tr("Собираю бойца…"), 6)
	State.go("make", text, daily)
end
do_.write = function(text: string)
	State.go("write", text)
	State.draft = ""
end
do_.patch = function(text: string)
	State.go("patch", text)
end
do_.up = function(line: string)
	State.go("up", line)
end
do_.version = function()
	State.go("version")
end
do_.lab = function(daily: boolean?)
	lab(daily)
end
do_.daily = function()
	if State.me.day == math.floor(State.now() / 86400) then
		Hero.say(tr("Новое задание будет завтра."), 3)
	else
		lab(true)
	end
end
do_.work = function()
	State.go("work")
end
Hud.work = function()
	return WorkView.now
end
do_.quit = function()
	State.go("quit")
	lab()
end
do_.answer = function(i: number)
	WorkView.answer(i)
end
do_.album = function()
	go("album")
end
do_.again = function(prompt: string)
	State.draft = prompt
	lab()
end
do_.shop = function()
	go("shop")
end
do_.buy = function(key: string)
	State.go("buy", key)
end
do_.look = function(kind: string, key: string, free: boolean, item: string)
	if free then
		State.go("look", kind, key)
	else
		State.go("buy", item)
	end
end
do_.walk = function()
	go("walk")
end
do_.queue = function(on: boolean)
	State.go("queue", on)
	if State.mode == "res" then
		lab()
	end
end
do_.leave = function()
	State.go("queue", false)
	lab()
end
do_.guess = function(who: number, round: number)
	if not Hud.guessed or not Hud.guessed:find(`^{round}:`) then
		Hud.guessed = `{round}:{who}`
		State.go("guess", who)
		Hud.draw()
	end
end
do_.mute = function()
	State.mute = not State.mute
	Hud.draw()
end

---------------------------------------------------------------------- с сервера
Net.get("Me").OnClientEvent:Connect(function(me: any)
	local old = State.me
	State.me = me
	if State.mode == "wait" then
		Hud.start()
		if me.ai then
			lab()
		else
			go("pick")
		end
		return
	end
	if old and me.ai and old.ai ~= me.ai then
		Sound.play("chime")
		lab()
		return
	end
	if old and old.ai and State.mode == "lab" then
		for line, level in me.up do
			if level > old.up[line] then
				Sound.play("coins")
				go("lab")
				Hero.jump()
				Hero.say(tr(({ context = "Помню больше слов.", size = "Теперь вещей на бойце больше.", training = "Обещаю меньше выдумывать.", gpu = "Думаю прямо во время боя." } :: any)[line]), 3)
				Fx.burst(Places.point(Places.list[me.base], 0, 2, 0), Ui.C.sun, 24, 6, Places.list[me.base].unit)
				return
			end
		end
	end
	if State.mode == "gen" and not me.busy then
		lab(State.daily)
	elseif State.mode == "shop" and old and (old.skin ~= me.skin) then
		go("shop")
	elseif State.mode ~= "duel" and State.mode ~= "fight" then
		Hud.draw()
	end
	if me.busy == "duel" and State.mode ~= "duel" then
		State.draft = ""
		go("duel")
	end
end)

Net.get("Table").OnClientEvent:Connect(function(t: any)
	State.bases = t.bases
	State.stage = t.stage or nil
	if not State.stage then
		Hud.guessed = nil
	end
	Bases.update()
	screen()
	if State.mode == "walk" then
		Hud.draw()
	end
end)

Net.get("Fight").OnClientEvent:Connect(function(what: string, a: any, b: any)
	if what == "start" then
		local s = Arena.start(a)
		if s.mine and a.kind ~= "duel" then
			go("fight")
		elseif s.mine then
			go("duel")
		end
	elseif what == "patch" then
		Arena.patch(a, b)
	elseif what == "over" then
		Arena.over(a)
	elseif what == "stop" then
		Arena.stop(a)
	end
end)

Net.get("Tell").OnClientEvent:Connect(function(kind: string, a: any, b: any)
	if kind == "toast" then
		Hud.toast(tr(a, b))
		Sound.play("bell", 0.8, 0.6)
	elseif kind == "work" then
		Hud.ask = nil
		State.daily = false
		WorkView.start(State.me.base, a, b)
		go("work")
		Hero.say(tr("Пишу код. Баги бей тапком."), 3)
	elseif kind == "paid" then
		a.kind = "work"
		Hud.result = a
		go("res")
		Hero.show(State.me.base, State.me, false)
		Sound.play("coins")
	elseif kind == "result" then
		a.kind = "fight"
		Hud.result = a
		if a.win then
			State.draft = ""
		end
		State.daily = false
		go("res")
		Sound.play(if a.win then "win" else "fail")
	elseif kind == "duel" then
		local old = Hud.duel
		Hud.duel = a
		if State.mode == "duel" then
			-- соперник сдал промпт, пока я пишу: поле не трогаем
			local mine = if a.sides[1].user == State.user then 1 else 2
			if not (old and old.state == "write" and a.state == "write" and old.round == a.round and old.sides[mine].ready == a.sides[mine].ready) then
				go("duel")
			end
		else
			go("duel")
		end
	elseif kind == "duelover" then
		a.kind = "duel"
		Hud.result = a
		Hud.duel = nil
		State.draft = ""
		if State.mode == "duel" then
			go("res")
			Sound.play(if a.win then "win" else "fail")
		end
	elseif kind == "version" then
		lab()
		Hero.jump()
		Cheer.play("own", State.me.base, 0, 0, 1)
		Sound.play("win")
		Hud.toast(tr("Вышла версия {n}. Токенов теперь всегда больше.", { n = a }))
	end
end)

WorkView.onAsk = function(q: any)
	Hud.ask = q
	if State.mode == "work" then
		Hud.draw()
	end
end
WorkView.onDone = function(log: { any })
	State.go("done", log)
end
Arena.onEvent = function(s: Arena.Show, e: any)
	if e.t == "ko" then
		local win = 3 - e.who
		local r = if win == 1 then s.m.a else s.m.b
		local kind = "own"
		for _, b in State.bases do
			if b.user == r.user then
				kind = b.cheer
			end
		end
		if s.seen then
			task.delay(0.9, function()
				Cheer.play(kind, s.m.place, s.who[win].x, 0, s.loud)
			end)
		end
		if s.mine then
			Hud.draw()
		end
	end
end

-------------------------------------------------------------------------- камера
local function aim(dt: number)
	local me, mode = State.me, State.mode
	if not me or not SEATED[mode] then
		return
	end
	local own = Arena.own()
	local place = if own then own.m.place elseif mode == "duel" and Hud.duel then Hud.duel.place else me.base
	local shot: View.Shot
	if own and (mode == "fight" or mode == "duel" or mode == "res") then
		local a, b = own.who[1], own.who[2]
		local tallest = 2.6
		for _, x in own.who do
			if x.pup then
				tallest = math.max(tallest, x.pup.height / own.place.unit * 0.55 + 0.9)
			end
		end
		if own.F.win then
			shot = { place = place, x = own.who[own.F.win].x, y = 1.6, half = 3.8, tall = math.max(3, tallest), tilt = 0.26, dock = Hud.dock, roof = Hud.roof }
		else
			shot = { place = place, x = (a.x + b.x) / 2, y = tallest - 1.1, half = math.max(3.8, math.abs(a.x - b.x) / 2 + 2.4), tall = tallest, tilt = 0.3, dock = Hud.dock, roof = Hud.roof }
		end
	elseif mode == "work" then
		shot = { place = place, x = 0, y = 0.4, half = 7.6, tall = 4.4, tilt = 0.8, dock = Hud.dock * 0.6, roof = Hud.roof }
	elseif mode == "pick" then
		shot = { place = place, x = 0, y = 2.6, half = 5.4, tall = 3.3, tilt = 0.12, dock = Hud.dock, roof = 0 }
	elseif mode == "duel" then
		shot = { place = place, x = 0, y = 2.4, half = 8, tall = 4.2, tilt = 0.24, dock = Hud.dock, roof = Hud.roof }
	elseif mode == "gen" then
		shot = { place = place, x = 0, y = 3, half = 6.4, tall = 4, tilt = 0.16, dock = 0, roof = 0 }
	else
		shot = { place = place, x = 0, y = 2.9, half = 6.6, tall = 3.5, tilt = 0.12, dock = Hud.dock, roof = Hud.roof * 0.5 }
	end
	View.aim(shot, clock, dt)
end

-- Кто стоит между камерой и клавиатурой, того не рисуем.
local function ghosts()
	local eye = workspace.CurrentCamera.CFrame.Position
	local sit = SEATED[State.mode] == true
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = c and c.PrimaryPart
		if c and r then
			local hide = sit and (p == player or (r.Position - eye).Magnitude < 14)
			for _, x in c:GetDescendants() do
				if x:IsA("BasePart") then
					x.LocalTransparencyModifier = if hide then 1 else 0
				end
			end
		end
	end
end

------------------------------------------------------------------- места, где жмут E
local function prompt(on: Instance, text: string, fn: () -> ()): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = tr(text)
	p.ObjectText = ""
	p.HoldDuration = 0
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p.Triggered:Connect(function(_by: Player)
		fn()
	end)
	p.Parent = on
	return p
end
task.spawn(function()
	local desk = workspace:WaitForChild("Desk") :: any
	local call = prompt(desk:WaitForChild("Centre"):WaitForChild("Call"), "Бой с людьми", function()
		State.go("queue", true)
	end)
	while not State.me do
		task.wait(0.1)
	end
	local sit = prompt(desk:WaitForChild(`Base{State.me.base}`):WaitForChild("Seat"), "Сесть за ноутбук", function()
		if State.mode == "walk" then
			lab()
		end
	end)
	RunService.Heartbeat:Connect(function()
		local walking = State.mode == "walk"
		call.Enabled = walking and not State.me.queued
		sit.Enabled = walking
	end)
end)

player.CharacterAdded:Connect(function(c)
	c:WaitForChild("Humanoid")
	task.wait(0.1)
	seat()
end)

task.spawn(Bases.translate)
Shapes.preload()

local look = 0
RunService.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 0.05)
	clock += dt
	Arena.step(dt)
	Hero.step(clock, dt)
	Bases.step(clock, dt)
	if State.mode == "work" or State.mode == "res" then
		WorkView.step(clock, dt)
	end
	aim(dt)
	Fx.step(dt)
	Plates.step()
	Shapes.flush()
	Hud.step()
	Sound.music(if State.mode == "fight" or State.mode == "duel" then "fight" elseif State.me then "calm" else nil, dt)
	look += dt
	if look > 0.2 then
		look = 0
		ghosts()
	end
end)
