-- Настоящий сервер Roblox: те же модули и тот же порядок, что в Main, без игроков. Печатает, что сломалось.
local S = game:GetService("ServerScriptService").Server
local t0 = os.clock()
local bad = 0
local FIRST = { World = 1, Shop = 2, Base = 3, Train = 4, Daily = 5, Goals = 6, Chores = 7 }
require(game.ReplicatedStorage.Shared.Net).start()
local list = {}
for _, n in { "Store", "Actions" } do require(S[n]).start() end
for _, c in S:GetChildren() do
	if c:IsA("ModuleScript") then
		local ok, r = pcall(require, c)
		if not ok then bad += 1 print("НЕ ЗАГРУЗИЛСЯ", c.Name, r)
		elseif type(r) == "table" and c.Name ~= "Store" and c.Name ~= "Actions" and c.Name ~= "Seat" then table.insert(list, { c.Name, r }) end
	end
end
table.sort(list, function(a, b) local x, y = FIRST[a[1]] or 99, FIRST[b[1]] or 99 return if x ~= y then x < y else a[1] < b[1] end)
for _, m in list do
	if type(m[2].start) == "function" then
		local at = os.clock()
		local ok, e = pcall(m[2].start)
		if not ok then bad += 1 print("start", m[1], e) end
		if os.clock() - at > 0.5 then print("долго", m[1], os.clock() - at) end
	end
end
print("поднялся за", os.clock() - t0)
local slow = {}
local till = os.clock() + 25
while os.clock() < till do
	for _, m in list do
		for _, f in { "step", "frame" } do
			if type(m[2][f]) == "function" then
				local at = os.clock()
				local ok, e
				if f == "step" then task.spawn(function() ok, e = pcall(m[2].step, workspace:GetServerTimeNow()) if not ok then bad += 1 print("step", m[1], e) end end)
				else ok, e = pcall(m[2].frame, workspace:GetServerTimeNow(), 0.1) if not ok then bad += 1 print("frame", m[1], e) end end
				slow[m[1] .. "." .. f] = math.max(slow[m[1] .. "." .. f] or 0, os.clock() - at)
			end
		end
	end
	task.wait(1)
end
for k, v in slow do if v > 0.005 then print("дольше 5 мс", k, v) end end
local parts, tris, lights = 0, 0, 0
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") then parts += 1 elseif d:IsA("Light") then lights += 1 end
end
print("деталей", parts, "ламп", lights, "моделей на складе", #(game.ReplicatedStorage:FindFirstChild("Props") or S):GetChildren())
print("наборов бойцов", #game.ReplicatedStorage.Kit:GetDescendants())
return bad
