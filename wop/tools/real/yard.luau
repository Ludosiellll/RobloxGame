-- Сценарий: развитый игрок строит базу, учит ИИ, заходит туда, что идёт во Дворе (босс, турнир, ночь), берёт джейлбрейк в бой.
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local t0 = os.clock()
local function say(...) print(string.format("[%5.1f]", os.clock() - t0), ...) end
local Real = require(RS.Real) :: any
local me = Real.join(100 + math.random(1, 1e6), "Probe")
task.spawn(function() local ok, e = pcall(require, SS.Server.Main) if not ok then say("СЕРВЕР НЕ ПОДНЯЛСЯ", e) end end)
task.spawn(function() local ok, e = pcall(require, RS.Client.Main) if not ok then say("ЭКРАН НЕ ПОДНЯЛСЯ", e) end end)
local State = require(RS.Client.State) :: any
local json = function(x) local ok, s = pcall(function() return game:GetService("HttpService"):JSONEncode(x):sub(1, 170) end) return if ok then s else "?" end
local function wait(what, s, f) local till = os.clock() + s while os.clock() < till do if f() then return true end task.wait(0.1) end say("НЕ ДОЖДАЛСЯ:", what, "экран", State.screen) return false end
local function perf(name) say(name, "| экран", State.screen, string.format("| кадр %.2f мс, худший %.1f мс", Real.spent / math.max(1, Real.frames) * 1000, Real.slow * 1000), "| экземпляров", #me.PlayerGui:GetDescendants(), #workspace:GetDescendants()) Real.slow, Real.frames, Real.spent = 0, 0, 0 end
wait("Me", 20, function() return State.me end) task.wait(1)
State.go("pick", "claw") wait("ИИ", 10, function() return State.me.ai end)
local p = (require(SS.Server.Store) :: any).get(me)
p.gen, p.fights, p.wins, p.tokens, p.shadow, p.step, p.up.context = 9, 40, 20, 5e6, 500, 99, 3
p.jails.teacher, p.jails.devmode = 5, 5 ;(require(SS.Server.Seat) :: any).me(me)
task.wait(0.5)
Real.Net.get("Tell").OnClientEvent:Connect(function(...) say("письмо", json({ ... })) end)
local beats, went = 0, 0
Real.Net.get("Match").OnClientEvent:Connect(function(what, id, x)
	if what == "stage" then say("этап", id.id, id.kind or id.match or "", id.state, "раунд", id.round, id.sides[1].nick, "—", id.sides[2] and id.sides[2].nick)
		if id.state == "write" and State.own() then task.delay(0.5, State.go, "word", ({ "ice dragon", "giant water shark with a hammer", "angry grandma with a laser" })[math.random(3)]) end
	elseif what == "beat" then beats += 1
		task.delay((x.open or 0) + 0.5, function() State.go("jail", if beats % 2 == 0 then "teacher" else "devmode") State.go("order", ({ "hit", "guard", "dodge" })[beats % 3 + 1]) State.go("patch", "laser") State.go("fix", true) end)
	elseif what == "go" then went += 1 end
end)
task.wait(2) State.go("leave") -- первый бой начинается сам, он не нужен
for _ = 1, 4 do State.go("floor") task.wait(0.6) end
for i, k in { "compute", "power", "cool", "compute" } do State.go("buy", `{math.min(i, State.me.floors or 1)}-{k}-1`, ({ "c_tower", "w_strip", "k_ac", "c_gaming" })[i]) task.wait(0.5) end
State.go("train") task.wait(1) State.go("collect") task.wait(3) perf("стройка") say("этажей", p.floors, "железо", json(p.slots), "токенов", p.tokens)
local seen = {}
while os.clock() - t0 < 262 do
	local y = State.yard
	if y and seen[y.phase] ~= true then
		seen[y.phase] = true say("ДВОР", y.phase, "ещё", math.floor(y.till - State.now()), json(y))
		if y.phase == "night" then task.wait(2) State.go("deal", "granny") say("прилавок", json(State.night)) for _, j in (State.night and State.night.items or {}) do State.go("deal", if type(j) == "table" then j.key else j) task.wait(0.5) end end
	end
	if y and not State.own() then if y.phase == "boss" then State.go("join", "boss") State.go("word", "giant fire dragon with a hammer") elseif y.phase == "tour" then State.go("join", "tour") end end
	if y and not State.own() and y.phase == "night" and y.till - State.now() > 110 then State.go("story") end
	if y and y.phase == "boss" then local b = y.boss say("босс", b and b.state, "экипаж", b and b.crew, "бойцов", b and #b.fighters, "жизнь", b and b.hp, "свой бой", State.own() ~= nil, "занят", State.me.busy) end
	task.wait(5)
end
perf("двор") say("тактов", beats, "развязок", went, "боёв", p.fights, "кубков", p.cups, "теней", p.shadow, "джейлбрейки", json(p.jails))
Real.exit(me) task.wait(2)
