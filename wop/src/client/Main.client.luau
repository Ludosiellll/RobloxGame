--!strict
-- Связывает всё на клиенте: письма сервера, какой экран сейчас, предметы базы, модули боя.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Base = require("./Base")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Guide = require("./Guide")
local Home = require("./Home")
local Hud = require("./Hud")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Mess = require("./Mess")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Pick = require("./Pick")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("./Portrait")
local Prompt = require("./Prompt")
local Spots = require("./Spots")
local State = require("./State")
local Ui = require("./Ui")
local Write = require("./Write")

local player = Players.LocalPlayer
local tr = State.tr

--------------------------------------------------------------------- модули боя
local fight: { any } = {}
local puppet: any = nil
local function begin()
	for _, name in { "Sound", "Fx", "Sky", "Camera", "Arena", "FightUi", "Crowd", "Raid" } do
		local m = script.Parent:FindFirstChild(name)
		if m then
			local ok, mod = pcall(require :: any, m)
			if not ok then
				warn(`{name}: {mod}`)
			elseif type(mod) == "table" then
				if name == "Sound" and mod.play and not State.sound then
					State.sound = mod.play
				end
				if mod.start then
					local fine, err = pcall(mod.start)
					if not fine then
						warn(`{name}: {err}`)
					end
				end
				if mod.step then
					table.insert(fight, mod)
				end
			end
		end
	end
	local p = script.Parent:FindFirstChild("Puppet")
	puppet = if p then (require :: any)(p) else nil
end

------------------------------------------------------------------------- экран
local FREE = { base = true, page = true }
local lastScreen = "wait"
local called = false -- новичок уже отправлен в первый бой
local function screen(): string
	local me = State.me
	if not me then
		return "wait"
	elseif not me.ai then
		return "pick"
	end
	local s = State.own()
	if s then
		return if s.state == "write" then "write" else "fight"
	end
	return if Hud.page then "page" else "base"
end
local function refresh()
	local to = screen()
	State.screen = to
	if to ~= lastScreen then
		local was = lastScreen
		lastScreen = to
		if was == "pick" then
			task.delay(0.9, Pick.hide)
		end
		if not FREE[to] then
			Hud.drop()
		end
		if to == "pick" then
			Pick.show()
		elseif to == "base" then
			local cam = workspace.CurrentCamera
			if cam.CameraType == Enum.CameraType.Scriptable then
				task.delay(if was == "pick" then 0.9 else 0, function()
					if FREE[State.screen] then
						cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
						local c = player.Character
						local h = c and c:FindFirstChildOfClass("Humanoid")
						if h then
							cam.CameraSubject = h
						end
					end
				end)
			end
			if State.me.fights == 0 and not called then
				-- первый боец: без меню сразу к полю
				called = true
				task.delay(1, State.go, "story")
			end
		end
		Spots.enable(to == "base")
		if State.touch then
			GuiService.TouchControlsEnabled = to == "base"
		end
		Hud.draw(true)
	else
		Hud.draw()
	end
	Write.draw()
end

----------------------------------------------------------------- предметы базы
local EMPTY: { [string]: string } = { compute = "Поставить компьютер", power = "Поставить питание", cool = "Поставить охлаждение", decor = "Украсить" }
local function spots()
	local me, mine = State.me, State.mine
	if not me or not mine or not me.ai then
		return
	end
	local plot = Places.plot(mine)
	local function at(name: string, up: number, on: boolean, text: string, icon: string, press: () -> (), sub: (() -> string?)?)
		local cf = if name == "desk" then Places.desk() else Places.spot(name)
		Spots.set(name, if on then { at = plot * cf * CFrame.new(0, up, 0.6), text = text, icon = icon, press = press, sub = sub, reach = 8 } else nil)
	end
	local function page(name: string, arg: any?): () -> ()
		return function()
			Hud.open(name, arg)
		end
	end
	local known = me.fights > 0
	at("desk", 4, known, "Обучение", "learn", page("train"), function()
		return if me.train then tr("поколение {n}", { n = me.gen + 1 }) else nil
	end)
	at("terminal", 4, known, "Новый этаж", "floor", page("floor"))
	at("board", 0, me.fights > 1, "Лестница", "ladder", page("ladder"))
	at("chest", 2.4, known, "Забрать токены", "bag", function()
		State.go("collect")
	end, function()
		return "+" .. Ui.num(me.base.bank)
	end)
	at("cage", 4, me.gen >= 3 or me.prisoner ~= nil, "Клетка", "cage", page("cage"))
	at("guard", 4, #me.album > 0, "Охранник", "guard", page("album", "guard"))
	local ripe = me.night ~= nil and me.night.till <= State.now()
	at("night", 4, me.night ~= nil or me.nightPick ~= nil or me.gen >= 4, if ripe then "Сдёрни ткань" else "Ночная учёба", "moon", function()
		if ripe then
			State.go("wake")
		else
			Hud.open("night")
		end
	end)
	local empty = Base.empty()
	for kind, text in EMPTY do
		local id = empty[kind]
		local on = id and (kind == "compute" or next(me.base.slots) ~= nil)
		local s = if id then Places.parse(id) :: any else nil
		Spots.set("empty-" .. kind, if on and s then { at = plot * Places.slot(s.floor, s.kind, s.n) * CFrame.new(0, 3, 1), text = text, icon = (if kind == "decor" then "star" else kind) :: string, press = page("buy", id), reach = 7 } else nil)
	end
	for _, id in Places.slots(6) do
		local item = me.base.slots[id]
		local s = Places.parse(id) :: any
		Spots.set("slot-" .. id, if item and s.kind ~= "decor" and Hud.improves(id) then { at = plot * Places.slot(s.floor, s.kind, s.n) * CFrame.new(0, 3, 1), text = "Улучшить", icon = "up", press = page("buy", id), reach = 5 } else nil)
	end
	-- кольцо соседа: зову на бой хозяина
	for i = 1, Places.PLOTS do
		local v = State.plots[i]
		Spots.set("call-" .. i, if v and i ~= mine and v.ai and Guide.allows("duel") then { at = Places.ring(i) * CFrame.new(0, 3, 0), text = tr("Вызвать: {n}", { n = v.nick }), icon = "fight", press = function()
			State.go("challenge", v.user)
		end, reach = 10 } else nil)
	end
	local y = State.yard
	local d: CFrame? = if y and y.dealer then Places.dealers[y.dealer] else nil
	Spots.set("dealer", if d then { at = d * CFrame.new(0, 4, 2), text = "Торговец", icon = "shadow", press = page("dealer"), reach = 12 } else nil)
	Spots.set("pad", if Guide.allows("duel") then { at = Places.ring(0) * CFrame.new(0, 4, 0), text = "Бой с человеком", icon = "fight", press = function()
		State.go("queue", true)
	end, reach = 20 } else nil)
end
Base.onFly = function(n: number)
	Guide.coming += n
end
Base.onBox = function(at: Vector3?)
	Guide.box = at
	Spots.set("box", if at then { at = CFrame.new(at), text = "Открыть", icon = "crate", press = Base.unbox, reach = 14 } else nil)
	refresh()
end

---------------------------------------------------------------------- с сервера
local cage: any = nil -- клетка занята: спросим, как только игрок вернётся на базу
local tale: number? = nil -- страница истории после босса
local function update()
	State.mine = if State.me and State.me.plot then State.me.plot else State.mine
	Base.sync()
	spots()
	refresh()
	State.changed()
	if State.screen == "base" then
		if tale then
			tale = nil
			Hud.open("ladder", "page")
		elseif cage then
			Hud.open("cage", cage)
			cage = nil
		end
	end
end
local queued = false
local function later()
	if not queued then
		queued = true
		task.defer(function()
			queued = false
			update()
		end)
	end
end

local started = false
Net.get("Me").OnClientEvent:Connect(function(me: any)
	State.me = me
	State.version += 1
	if not started then
		started = true
		begin()
	end
	later()
end)
Net.get("World").OnClientEvent:Connect(function(what: string, a: any, b: any)
	if what == "plot" then
		State.plots[a] = b
		if b and b.user == State.user then
			State.mine = a
		elseif State.mine == a and (not b or b.user ~= State.user) then
			State.mine = nil
		end
	elseif what == "yard" then
		State.yard = a
		State.version += 1
	elseif what == "week" then
		State.week = a
		State.version += 1
	end
	later()
end)
Net.get("Match").OnClientEvent:Connect(function(what: string, a: any)
	if what == "stage" and type(a) == "table" then
		State.stages[a.id] = a
		later()
	elseif what == "close" then
		State.stages[a] = nil
		later()
	end
end)

local WHY: { [string]: string } = { bank = "из копилки", chore = "за помощь", daily = "подарок дня", code = "код принят" }
Net.get("Tell").OnClientEvent:Connect(function(kind: string, a: any, b: any, ...: any)
	if kind == "toast" then
		Hud.toast(tr(a, b))
		State.play("chime", 0.9, 0.5)
	elseif kind == "reward" and type(a) == "table" then
		if a.kind == "box" then
			Base.deliver(a.slot, a.item)
			if Hud.page == "buy" then
				Hud.back()
			end
		elseif a.kind == "floor" then
			State.play("learn")
			Hud.drop()
			refresh()
			Hud.toast(tr("Этаж {n} готов", { n = a.floor }), "floor")
		elseif a.kind == "gift" and a.from then
			Hud.toast(tr("{n} дарит всем двойные токены", { n = a.from }), "gift")
			State.play("chime")
		elseif a.kind == "wake" then
			Mess.reveal(a.word)
		elseif a.kind == "away" then
			Hud.toast(tr("Пока тебя не было, база накопила {n}", { n = Ui.num(a.tokens) }), "bag")
		elseif a.kind == "gen" then
			State.play("learn")
			Hud.toast(tr("ИИ доучилась до поколения {n}", { n = a.gen }), "learn")
		elseif a.kind == "model" then
			State.play("learn")
			Hud.toast(tr("Новая модель. Токенов теперь на {n} % больше", { n = a.models * 10 }), "up")
		elseif a.kind == "shop" then
			State.play("chime")
			Hud.toast(tr("Спасибо! {name} уже у тебя", { name = tr(Goods.by[a.key].name) }), "check")
		elseif a.kind == "star" then
			Hud.toast(tr("Слово «{w}»: звёзд {n} из 5", { w = Hud.word(a.word), n = a.stars }), "star")
		elseif a.kind == "jail" then
			State.play("chime")
			local j = Jails.by[a.key]
			Hud.toast(tr("Фраза «{w}» теперь у тебя", { w = if State.lang == "ru" then j.ru else j.en }), "shadow")
		elseif a.kind ~= "lesson" then -- fight, bank, daily, code, chore, goal и свои у боёв
			a.why = if a.kind == "goal" then a.text else a.why or WHY[a.kind]
			tale = a.page or tale
			Hud.reward(a)
		end
	end
	State.told(kind, a, b, ...)
end)

State.tell("say", Hud.toast)
State.tell("offer", function(o: any)
	if o.kind == "night" then
		State.night = o
		State.version += 1
		later()
	elseif o.kind == "cage" then
		cage = o
		later()
	elseif o.kind == "challenge" then
		Home.call = o
		State.play("chime")
		Hud.draw(true)
	end
end)

---------------------------------------------------------------------- кнопки экрана
Home.story = function()
	State.go("story")
end
Guide.open = Hud.open
Guide.story = Home.story

-- пульт: X — написать, Y — в бой, B — назад
ContextActionService:BindActionAtPriority("prompts-pad", function(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult?
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local key = input.KeyCode
	if State.screen == "page" and key == Enum.KeyCode.ButtonB then
		Hud.back()
		return Enum.ContextActionResult.Sink
	elseif State.screen == "base" and key == Enum.KeyCode.ButtonX then
		Home.story()
		return Enum.ContextActionResult.Sink
	elseif State.screen == "base" and key == Enum.KeyCode.ButtonY and Guide.allows("duel") then
		State.go("queue", State.me.busy ~= "queue")
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, 3000, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY)

task.spawn(function()
	for _, what in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, what, false)
	end
end)

-------------------------------------------------------------------------- кадр
RunService.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 0.05)
	if State.screen == "pick" or Pick.busy() then
		Pick.step(dt)
	end
	for _, m in fight do
		m.step(dt)
	end
	if State.me then
		Base.step(dt)
		Guide.step(dt)
		Hud.step(dt)
		Prompt.step()
		Write.step()
		Portrait.step(dt)
	end
	if puppet then
		puppet.flush()
	end
end)
