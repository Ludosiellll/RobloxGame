--!strict
-- Связывает всё на клиенте: письма сервера, какой экран сейчас, предметы базы, модули боя.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Base = require("./Base")
local Boost = require("./Boost")
local Call = require("./Call")
local Crate = require("./Crate")
local Cup = require("./Cup")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Guide = require("./Guide")
local Home = require("./Home")
local Hud = require("./Hud")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Mess = require("./Mess")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Next = require("./Next")
local Offer = require("./Offer")
local Pick = require("./Pick")
local Portrait = require("./Portrait")
local Prompt = require("./Prompt")
local Reach = require("./Reach")
local Rooms = require("@game/ReplicatedStorage/Shared/data/Rooms")
local Round = require("./Round")
local Spots = require("./Spots")
local State = require("./State")
local Talk = require("./Talk")
local Things = require("./Things")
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

Crate.onSet = function()
	Talk.about("part")
end
Crate.onFly = function(n: number, auto: boolean)
	if auto then
		Guide.meet += n
	else
		Guide.coming += n
	end
end
Crate.onBox = function(at: Vector3?)
	Guide.box = at
	Spots.set("box", if at then { at = CFrame.new(at), text = "Открыть", icon = "crate", press = Crate.unbox, reach = 14 } else nil)
	refresh()
end

---------------------------------------------------------------------- с сервера
local cage: any = nil -- клетка занята: спросим, как только игрок вернётся на базу
local tale: number? = nil -- страница истории после босса
local function update()
	State.mine = if State.me and State.me.plot then State.me.plot else State.mine
	Base.sync()
	Things.place()
	refresh()
	State.changed()
	Round.check()
	if State.screen ~= "base" then
		Cup.back()
	else
		if tale then
			tale = nil
			Hud.open("ladder", "page")
		elseif cage then
			Hud.open("cage", cage)
			cage = nil
		elseif Cup.back() then
			Hud.open("tour")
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
		Talk.start()
		Boost.start()
		Offer.start()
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
		Cup.see(if a then a.tour else nil)
		Round.see(if a then a.party else nil)
		State.version += 1
	elseif what == "week" then
		State.week = a
		State.version += 1
	elseif what == "endless" then
		State.endless = a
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

local WHY: { [string]: string } = { bank = "из копилки", chore = "за помощь", daily = "подарок дня", code = "код принят", season = "ступень сезона" }
Net.get("Tell").OnClientEvent:Connect(function(kind: string, a: any, b: any, ...: any)
	if kind == "toast" then
		if a == Round.NEWS and State.me.gen < Round.GEN then
			return -- идёт обучение
		end
		Hud.toast(tr(a, b))
		State.play("chime", 0.9, 0.5)
	elseif kind == "reward" and type(a) == "table" then
		if a.kind == "box" then
			Crate.deliver(a.slot, a.item)
			if Hud.page == "buy" then
				Hud.back()
			end
		elseif a.kind == "floor" then
			State.play("learn")
			Hud.drop()
			refresh()
			Hud.toast(tr("Этаж {n} готов", { n = a.floor }), "floor")
		elseif a.kind == "room" then
			State.play("learn")
			Hud.drop()
			refresh()
			Hud.toast(tr("Построено: {name}", { name = tr(Rooms.by[a.key].name) }), "up")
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
		elseif a.kind == "tour" then
			Cup.won(a)
			if Hud.page ~= "tour" and a.cups > 0 then -- на странице турнира награда уже видна
				Hud.toast(tr("Турнир: +{n} к кубкам", { n = a.cups }), "cup")
			end
		elseif a.kind == "party" then
			State.play("chime")
			Hud.toast(tr(if a.place == "best" then "Лучший боец раунда: +{n} токенов" else "Самый смешной боец: +{n} токенов", { n = a.tokens }), "token")
		elseif a.kind == "season" and not a.tokens then
			State.play("chime")
			Hud.toast(tr("Ступень сезона: награда уже у тебя"), "cup")
		elseif a.kind ~= "lesson" then -- fight, bank, daily, code, chore, goal и свои у боёв
			a.why = if a.kind == "goal" then a.text else a.why or WHY[a.kind]
			tale = a.page or tale
			Hud.reward(a)
			if a.record then
				Hud.toast(tr("Новый рекорд: {n} подряд", { n = a.best }), "cup")
			end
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
	elseif o.kind == "challenge" or o.kind == "live" then
		Call.show(o)
	end
end)

---------------------------------------------------------------------- кнопки экрана
Home.story = function()
	State.go("story")
end
Guide.open, Next.open, Guide.first = Hud.open, Hud.open, Next.go
Guide.story = Home.story
Round.open = Hud.open
Round.page = function()
	return Hud.page
end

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
		Talk.step(dt)
		Boost.step(dt)
		Offer.step(dt)
		Reach.step(dt)
		Round.step()
		Call.step()
	end
	if puppet then
		puppet.flush()
	end
end)
