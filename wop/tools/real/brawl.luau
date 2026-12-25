-- Сценарий: Свалка ночью (до восьми бойцов, две команды), боец «я», едущий боец. Основа — yard.luau: развитый игрок строит базу, учит ИИ, заходит туда, что идёт во Дворе (босс, турнир, ночь), берёт джейлбрейк в бой.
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
Real.Net.get("World").OnClientEvent:Connect(function(what, kind, id, x)
	if what ~= "brawl" then return end
	if kind == "open" then local m = id local o = {} for i, f in m.f do o[i] = f.team .. ":" .. f.nick .. "=" .. (f.kind or "живой") end say("СВАЛКА open", json(m.teams), table.concat(o, " "), "первый ход через", math.floor(m.first - State.now()))
	elseif kind == "turn" then say("ход", x.n, "замахи", json(x.tell), "поздний", x.late) task.delay(math.max(0, x.at + x.open - State.now()) + 0.5, State.go, "order", ({ "hit", "guard", "dodge" })[x.n % 3 + 1])
	elseif kind == "go" then say("развязка", x.n, "событий", #x.ev, "на ногах", json(x.left), "приказы", json(x.team))
	else say("СВАЛКА", kind, json(x)) end
end)
Real.Net.get("Match").OnClientEvent:Connect(function(what, id, x)
	if what == "stage" then say("этап", id.id, id.kind or id.match or "", id.state, "раунд", id.round, id.sides[1].nick, "—", id.sides[2] and id.sides[2].nick)
		if id.state == "write" and State.own() then task.delay(0.5, State.go, "word", ({ "me riding a shark", "invisible knight on a skateboard", "ninja with a slipper" })[math.random(3)]) end
	elseif what == "beat" then beats += 1
		task.delay((x.open or 0) + 0.5, function() State.go("jail", if beats % 2 == 0 then "teacher" else "devmode") State.go("order", ({ "hit", "guard", "dodge" })[beats % 3 + 1]) State.go("patch", "laser") State.go("fix", true) end)
	elseif what == "go" then went += 1 end
end)
task.wait(2) State.go("leave") -- первый бой начинается сам, он не нужен
for _ = 1, 4 do State.go("floor") task.wait(0.6) end
for i, k in { "compute", "power", "cool", "compute" } do State.go("buy", `{math.min(i, State.me.floors or 1)}-{k}-1`, ({ "c_tower", "w_strip", "k_ac", "c_gaming" })[i]) task.wait(0.5) end
State.go("train") task.wait(1) State.go("collect") task.wait(3) perf("стройка") say("этажей", p.floors, "железо", json(p.slots), "токенов", p.tokens)
local said, voted, last, wrote = "", false, "", 0
while os.clock() - t0 < 262 do
	local y = State.yard
	local r = y and y.party
	if r then
		if r.state ~= last then last, voted = r.state, false say("РАУНД", r.state, "ещё", math.floor(r.till - State.now()), "тема", r.text, "людей", #(r.names or {}), "экран", State.screen, json(r.pairs)) end
		if r.state == "sign" then State.go("join", "party") end
		if r.state == "write" and os.clock() - wrote > 3 then wrote = os.clock() local T = require(RS.Shared.data.Themes) :: any local t = T.list[r.n] State.go("word", if t then t.prompts[1][2] .. " riding a shark" else "tiny ice potato cat") end
		if r.state == "vote" and not voted then voted = true for i, f in r.fighters or {} do say("боец", i, json(f)) end for i, f in r.fighters or {} do if f.user ~= me.UserId then State.go("vote", i) break end end end
	elseif y and y.phase ~= said then said = y.phase say("ДВОР", y.phase, "ещё", math.floor(y.till - State.now())) end
	task.wait(1)
end
perf("раунд") say("тактов", beats, "развязок", went, "боёв", p.fights, "токенов", p.tokens)
Real.exit(me) task.wait(2)
