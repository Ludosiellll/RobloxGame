--!strict
-- Свалка на клиенте: письма канала World, экран участника и камера. Показ — Fight/BrawlStage, кнопки — Fight/BrawlUi, что приходит — docs/SERVER.md.
-- Пока бой идёт, у участника нет своего State.own(): экран «fight» держим сами и возвращаем прежний в конце и при выходе.
local GuiService = game:GetService("GuiService")

local Arena = require("./Arena")
local Camera = require("./Camera")
local Caption = require("./Fight/Caption")
local Crowd = require("./Crowd")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Shout = require("./Fight/Shout")
local Sound = require("./Sound")
local Spots = require("./Spots")
local Stage = require("./Fight/BrawlStage")
local State = require("./State")
local Ui = require("./Ui")
local View = require("./Fight/BrawlUi")

local Brawl = {}
local tr = State.tr
local GOLD = Color3.fromHex("#ffd23c")
local pit: Stage.Pit? = nil
local held: string? = nil -- какой экран вернуть; nil — экран не наш
local out = 0 -- бой, из которого игрок вышел: письмо об этом может прийти позже
local told = false -- про общий удар говорим один раз за вход в игру
local FAR = 90

----------------------------------------------------------------------------- экран
local function base(on: boolean)
	Ui.show("Base", on)
	Spots.enable(on)
	if State.touch then
		GuiService.TouchControlsEnabled = on
	end
end
-- Экран сервера (Main.refresh) о Свалке не знает и каждый раз ставит базу, поэтому держим его каждый кадр
local function hold()
	if State.screen ~= "fight" then
		held = State.screen
		State.screen = "fight"
	end
	base(false)
	Ui.show("Page", false)
end
local function free()
	local was = held
	if not was then
		return
	end
	held = nil
	if State.screen == "fight" then
		State.screen = was
	end
	View.clear()
	Caption.clear()
	Shout.clear()
	Ui.show("Page", true)
	base(State.screen == "base")
	State.changed()
end

local function close()
	local p = pit
	pit, Arena.brawl = nil, nil
	if p then
		Stage.destroy(p)
	end
	free()
end
-- игрок больше не участник: бой идёт дальше, но кнопки и камера вернулись
local function quit()
	local p = pit
	if p then
		out = p.id
		p.mine = nil
	end
	free()
end
Stage.others = Crowd.parts
View.send = function(o: string)
	State.go("order", o)
end
View.leave = function()
	State.go("leave")
	quit()
end

function Brawl.on(): boolean
	return pit ~= nil and held ~= nil
end
function Brawl.open(): boolean
	return Brawl.on() and View.open()
end
function Brawl.press(o: string)
	View.press(o)
end
function Brawl.now(): any
	return pit
end

---------------------------------------------------------------------------- события
local function mine(m: any): number?
	for i, f in m.f do
		if f.user == State.user and f.kind == nil and m.id ~= out then
			return i
		end
	end
	return nil
end
Stage.on = function(p: Stage.Pit, k: string, who: number, v: any)
	local own = held ~= nil and p.mine ~= nil
	if k == "hurt" and v.big then
		Crowd.cheer(if v.hp <= 0 then 1.3 else 0.5)
	elseif k == "ko" then
		State.play("ooh", 1, 0.5)
	end
	if not own then
		return
	end
	if k == "turn" then
		p.votes = {}
		View.sync(p)
		View.choose(p, v)
		if v.late and not p.last then
			Caption.push(tr("Урон ×1,5: добиваем!"), GOLD, true)
		elseif p.men[p.mine].down and not p.fx.laid then
			p.fx.laid = true
			Caption.push(tr("Ты за канатами: кидай вещи!"), GOLD, true)
		elseif not told and v.n == 1 and p.men[p.mine].n > 1 then
			told = true
			Caption.push(tr("Нажмите одно и то же — будет общий удар"), nil, true)
		end
	elseif k == "go" then
		View.close()
	elseif k == "team" then
		if v.team == p.own or not p.both then -- ударили обе команды: говорим о своей
			Shout.show(if v.team == p.own then tr("Общий удар!") else tr("Враги бьют вместе!"), p.colors[v.team], -1) -- слева: справа встанет замах врага
		end
	elseif k == "hold" then
		Caption.push(tr("{nick} держится!", { nick = p.men[who].nick }), GOLD, true)
	elseif k == "over" then
		View.close()
		View.sync(p)
		Shout.clear()
		Caption.clear()
		local win = v.win == p.own
		Sound.sting(if win then "win" else "lose")
		Caption.push(if win then tr("Твоя команда победила!") else tr("Победили враги"), if win then GOLD else nil, true)
	elseif k == "replay" then
		Caption.clear()
		View.replay(p.men[who].nick, if State.lang == "en" then v.en else v.ru)
	elseif k == "end" then
		View.replay(nil, nil)
	else
		View.sync(p)
	end
	if k == "turn" then
		p.last = v.late == true
	end
end

local function open(m: any)
	close()
	local i = mine(m)
	local p = Stage.new(m, i)
	p.frame = Stage.shot
	p.m = table.clone(m)
	p.m.a = m.f[i or 1].r -- чьи промпты держат зрители: свой и того, кто напротив
	p.m.b = m.f[p.foe[i or 1]].r
	pit, Arena.brawl = p, p
	p.count = if m.turn then m.turn.n else 0
	p.dead = m.first + 20 -- письма кончились, а конца нет: сервер сломался, экран отпускаем
	Stage.enter(p, m.at - State.now())
	if m.turn then
		p.count = m.turn.n
		Stage.turn(p, m.turn)
	end
	if i and State.me and State.me.busy == "party" and not State.own() then
		hold()
		View.build(p)
	end
end
local function letter(k: string, a: any, b: any, c: any, d: any)
	if k == "open" then
		open(a)
		return
	end
	local p = pit
	if not p or p.id ~= a then
		return
	end
	p.dead = State.now() + 15
	if k == "turn" then
		p.count = b.n
		Stage.turn(p, b)
	elseif k == "call" then
		if p.turn and p.turn.n == b and c == p.own and Brawl.open() then
			p.votes = d
			Caption.clear() -- уже нажали: на месте строки встают голоса
			View.votes(p, d)
		end
	elseif k == "go" then
		p.both = b.team[1].order ~= nil and b.team[2].order ~= nil
		Stage.go(p, b)
	elseif k == "over" then
		Stage.over(p, b)
	elseif k == "dream" then
		Stage.dream(p, b, d)
	elseif k == "close" then
		close()
	end
end

------------------------------------------------------------------------------- шаг
local skip = 0
function Brawl.step(dt: number)
	local p = pit
	if not p then
		return
	end
	if State.now() > p.dead then
		close()
		return
	end
	if held then
		if State.own() or not State.me or State.me.busy ~= "party" then -- вышел другой дорогой
			quit()
		else
			hold()
		end
	elseif p.mine and State.me and State.me.busy == "party" and not State.own() then -- письмо о бое обогнало письмо о себе
		hold()
		View.build(p)
	end
	local cam = workspace.CurrentCamera
	p.held = held ~= nil
	p.near = held ~= nil or cam ~= nil and (cam.CFrame.Position - p.cf.Position).Magnitude < FAR
	skip = (skip + 1) % 3
	if p.near then
		Stage.step(p, dt)
	elseif skip == 0 then -- далеко от ринга: через два кадра на третий
		Stage.step(p, dt * 3)
	end
	if held and pit == p then
		View.step(p)
		local _, H = Ui.size()
		Camera.high = (if p.phase == "over" then (if p.replaying then 108 else 70) else 92) / H -- под именем своего бойца, чужие имена ниже него
		Camera.low = if View.open() then 104 / H elseif p.replaying then 66 / H else 0
		if p.cut then -- камера в этом кадре уже отработала: при склейке ставим её заново, иначе мелькнёт лишний кадр
			Camera.step(0)
		end
	end
end

function Brawl.start()
	Net.get("World").OnClientEvent:Connect(function(what: string, k: any, a: any, b: any, c: any, d: any)
		if what == "brawl" then
			letter(k, a, b, c, d)
		end
	end)
	Ui.onSize(function()
		local p = pit
		if p and held then
			local was = View.chosen()
			View.build(p)
			if p.phase == "choose" and p.turn then
				View.choose(p, p.turn, was)
			end
		end
	end)
end

return Brawl
