-- Сценарий: бои со слепленными бойцами. Развитый игрок пишет промпты по-русски, ждём лепку, выход, подмену соперника, жалобу.
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local t0 = os.clock()
local function say(...) print(string.format("[%5.1f]", os.clock() - t0), ...) end
local Real = require(RS.Real) :: any
local me = Real.join(100 + math.random(1, 1e6), "Probe")
task.spawn(function() local ok, e = pcall(require, SS.Server.Main) if not ok then say("СЕРВЕР НЕ ПОДНЯЛСЯ", e) end end)
task.spawn(function() local ok, e = pcall(require, RS.Client.Main) if not ok then say("ЭКРАН НЕ ПОДНЯЛСЯ", e) end end)
local State = require(RS.Client.State) :: any
local Http = game:GetService("HttpService")
local function json(x) local ok, s = pcall(function() return Http:JSONEncode(x):sub(1, 260) end) return if ok then s else "?" end
local function wait(what, s, f) local till = os.clock() + s while os.clock() < till do if f() then return true end task.wait(0.1) end say("НЕ ДОЖДАЛСЯ:", what, "экран", State.screen) return false end
local function perf(name) say(name, "| экран", State.screen, string.format("| кадр %.2f мс, худший %.1f мс", Real.spent / math.max(1, Real.frames) * 1000, Real.slow * 1000), "| экземпляров", #workspace:GetDescendants()) Real.slow, Real.frames, Real.spent = 0, 0, 0 end
wait("Me", 20, function() return State.me end) task.wait(1)
State.go("pick", "claw") wait("ИИ", 10, function() return State.me.ai end)
local p = (require(SS.Server.Store) :: any).get(me)
p.gen, p.fights, p.wins, p.tokens, p.step, p.up.context = 9, 40, 20, 5e6, 6, 3
;(require(SS.Server.Seat) :: any).me(me)
local Doll = require(RS.Shared.rig.Doll) :: any
local dreams, hidden = nil, {}
task.spawn(function()
	dreams = RS:WaitForChild("Dreams", 60)
	if not dreams then say("ПАПКИ Dreams НЕТ") return end
	local function got(m)
		task.wait(0.5)
		local list, tris = {}, 0
		for _, x in m:GetChildren() do if x:IsA("BasePart") then table.insert(list, string.format("%s %.1fx%.1fx%.1f", x.Name, x.Size.X, x.Size.Y, x.Size.Z)) end end
		say("МОДЕЛЬ", m.Name, json(m:GetAttributes()), table.concat(list, "; "))
	end
	for _, m in dreams:GetChildren() do task.spawn(got, m) end
	dreams.ChildAdded:Connect(got)
end)
Real.Net.get("Tell").OnClientEvent:Connect(function(...) local a = { ... } if a[1] == "hide" then hidden[a[2]] = true say("СПРЯТАНА", a[2]) end end)
local beats, went, foe, looks = 0, 0, nil, {}
Real.Net.get("Match").OnClientEvent:Connect(function(what, id, x, y, z, k)
	if what == "dream" then say("лепка: боец", x, y, "через", math.floor(((z or 0) - State.now()) * 10) / 10, "вышло", k)
	elseif what == "open" then
		local m = if type(id) == "table" then id else x
		for _, r in { m.a, m.b } do say("рецепт", json({ r.prompt, r.dream, r.way, r.face, r.trick, r.size, r.user })) table.insert(looks, r) if r.user ~= me.UserId then foe = r.dream end end
	elseif what == "beat" then beats += 1 task.delay((x.open or 0) + 0.5, function() State.go("order", ({ "hit", "guard", "dodge" })[beats % 3 + 1]) end)
	elseif what == "go" then went += 1 end
end)
local function dolls(name)
	local on = {}
	for k, s in Doll.seats do table.insert(on, k) end
	say(name, "кукол примерено", #on, table.concat(on, " "))
end
task.wait(2) State.go("leave") task.wait(1)
for n, words in { "злая бабушка на метле", "толстый кот в костюме супергероя", "шаурма с крыльями" } do
	if os.clock() - t0 > 200 then break end
	State.go("story") wait("поле для промпта", 25, function() return State.screen == "write" end) task.wait(0.8)
	say("====", words) State.go("word", words)
	wait("бой начался", 40, function() return State.screen == "fight" end) perf("выход")
	local was = went
	wait("первая развязка", 50, function() return went > was end) dolls("ринг") perf("первая стычка")
	if n == 1 then if foe then State.go("report", foe) task.wait(3) say("жалоба", foe, "спрятана", hidden[foe]) else say("у соперника лепки нет") end end
	local till = os.clock() + 70
	while os.clock() < till and State.screen ~= "base" do
		if State.screen == "write" then task.wait(0.4) State.go("word", words) task.wait(2) end
		task.wait(0.2)
	end
	State.go("skip") task.wait(1) State.go("leave") task.wait(1.5)
	say("тактов", beats, "развязок", went, "боёв", State.me.fights) perf("бой")
end
dolls("конец")
Real.exit(me) task.wait(2)
