-- Сценарий: новичок заходит, выбирает ИИ, играет первый бой, открывает все страницы, заходит в ночь и к боссу.
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local t0 = os.clock()
local SHORT = false
local function say(...) print(string.format("[%5.1f]", os.clock() - t0), ...) end
local Real = require(RS.Real) :: any
local me = Real.join(100 + math.random(1, 1e6), "Probe")
task.spawn(function() local ok, e = pcall(require, SS.Server.Main) if not ok then say("СЕРВЕР НЕ ПОДНЯЛСЯ", e) end end)
task.spawn(function() local ok, e = pcall(require, RS.Client.Main) if not ok then say("ЭКРАН НЕ ПОДНЯЛСЯ", e) end end)
local State = require(RS.Client.State) :: any
local function wait(what, s, f) local till = os.clock() + s while os.clock() < till do if f() then return true end task.wait(0.1) end say("НЕ ДОЖДАЛСЯ:", what, "экран", State.screen) return false end
local function perf(name) say(name, "| экран", State.screen, "| кадр средний", string.format("%.2f мс, худший %.1f мс", Real.spent / math.max(1, Real.frames) * 1000, Real.slow * 1000), "| кадров", Real.frames, "| экземпляров", #me.PlayerGui:GetDescendants(), #workspace:GetDescendants()) Real.slow, Real.frames, Real.spent = 0, 0, 0 end
if not wait("письмо Me", 20, function() return State.me end) then return "нет письма" end
wait("выбор ИИ", 10, function() return State.screen == "pick" end) task.wait(3) perf("выбор")
State.go("pick", "claw") wait("ИИ выбрана", 10, function() return State.me and State.me.ai end)
Real.Net.get("Tell").OnClientEvent:Connect(function(...) say("письмо", (game:GetService("HttpService"):JSONEncode({ ... }):sub(1, 200))) end)
local beats, went = 0, 0
local M = Real.Net.get("Match")
M.OnClientEvent:Connect(function(what, id, x)
	if what == "no" then say("не та кнопка", x) task.delay(0.4, function() State.go("order", ({ "hit", "guard" })[math.random(2)]) end) elseif what ~= "beat" and what ~= "go" then say("матч", what, if type(id) == "table" then `{id.state} раунд {id.round} до {id.till and math.floor(id.till - State.now())} готов {id.sides[1].ready} {id.sides[2].ready}` else id) end
	if what == "beat" then beats += 1
		task.delay((x.open or 0) + 0.6, function() State.go("order", ({ "hit", "guard", "dodge" })[beats % 3 + 1]) State.go("patch", ({ "laser", "army", "bigger" })[beats % 3 + 1]) State.go("fix", beats % 2 == 0) end)
	elseif what == "go" then went += 1 if went < 16 then say("ход", game:GetService("HttpService"):JSONEncode(x):sub(1, 330)) end end
end)
local words = { "fire knight with a sword", "angry toaster", "flying shark with a laser", "ice dragon" }
local function fight(n)
	wait("поле для промпта", 25, function() return State.screen == "write" end) task.wait(1) perf("пишу")
	say("отправляю", words[n]) State.go("word", words[n])
	wait("бой начался", 25, function() return State.screen == "fight" end)
	local was = went
	if not wait("бой закончился", 100, function() if State.screen == "write" and went > was then task.wait(0.4) State.go("word", words[n % 4 + 1]) was = went end return State.screen == "base" end) then State.go("skip") end
	say("тактов", beats, "развязок", went, "боёв", State.me.fights, "побед", State.me.wins, "токенов", State.me.tokens) perf("бой")
end
fight(1)
if SHORT then return end
local Hud = require(RS.Client.Hud) :: any
for _, c in RS.Client.Pages:GetChildren() do
	local name = c.Name:lower()
	local ok, e = pcall(Hud.open, name, if name == "buy" then "1-compute-1" else nil) task.wait(0.5)
	if not ok then say("СТРАНИЦА", name, e) end
	pcall(Hud.drop) task.wait(0.15)
end
perf("все страницы")
State.go("story") fight(3)
-- двор: что идёт сейчас, туда и заходим
for _ = 1, 2 do
	local y = State.yard say("двор", y and y.phase, "до смены", y and y.till and math.floor(y.till - State.now()))
	State.go("join", if y and y.phase == "boss" then "boss" else "tour") task.wait(6) say("этап", State.own() and State.own().state) State.go("word", "giant water dragon") task.wait(24) perf("двор")
end
say("писем", game:GetService("HttpService"):JSONEncode(Real.mail))
Real.exit(me) task.wait(3)
local n = 0 for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
say("деталей в мире", n, "память Луа, КБ", math.floor(gcinfo()))
