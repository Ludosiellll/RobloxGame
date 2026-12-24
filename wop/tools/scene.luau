-- Собирает крышу на настоящем сервере и возвращает список деталей. Запускает models/scene.py: он подставляет модули в need(…).
local World, Stock = need("World"), need("Stock")
local Places, Hardware = need("Places"), need("Hardware")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local began = os.clock()
World.start()
local FLOORS = { 2, 1, 3, 1, 4, 1, 2, 6 }
-- соседи: базы строит World.step по снимкам участков
local Seat, AI = need("Seat"), { "gpd", "claw", "deep", "gem", "grok" }
for i = 1, Places.PLOTS - 1 do
	Seat.sent[i] = { floors = 1, nick = `PLAYER {i}`, gen = i * 3, ai = AI[i % 5 + 1], looks = {} }
end
World.step()
for i = 1, Places.PLOTS do -- этажи выросли, пока модели ещё грузятся
	Seat.sent[i] = Seat.sent[i] or if i == 8 then { floors = 1, nick = "PLAYER 8", gen = 24, ai = "grok", looks = {} } else nil
	Seat.sent[i].floors, Seat.sent[i].looks = FLOORS[i], { base = if i == 3 then "gold" else nil, name = if i == 3 then "gold" else nil }
end
World.step()
while Stock.left > 0 and os.clock() - began < 90 do
	task.wait(0.2)
end
print(`склад: {string.format("%.1f", os.clock() - began)} с, моделей {#ReplicatedStorage.Props:GetChildren()}`)
task.wait(0.5)
World.step()

-- железо: у каждой базы по этажам, как у игрока этой высоты
local kinds = {}
for _, it in Hardware.list do
	kinds[it.kind] = kinds[it.kind] or {}
	table.insert(kinds[it.kind], it)
end
local things = Instance.new("Folder")
things.Name = "Things"
things.Parent = workspace.World
local function stand(name, at)
	local from = ReplicatedStorage.Props:FindFirstChild(name)
	if from then
		local m = from:Clone()
		m:PivotTo(at)
		m.Parent = things
	else
		warn("нет " .. name)
	end
end
for i = 1, Places.PLOTS do
	local plot = Places.plot(i)
	for n, id in Places.slots(FLOORS[i]) do
		local s = Places.parse(id)
		local list = kinds[s.kind]
		local it = list[if s.kind == "decor" then (n * 5 + i * 3) % #list + 1 else math.clamp((s.floor - 1) * 2 + (s.n % 3) + (i % 3), 1, #list)]
		if (n + i) % 7 ~= 0 then
			stand(it.model, plot * Places.mount(Places.slot(s.floor, s.kind, s.n), it.mount))
		end
	end
	for k, id in { "core_gpd", "core_claw", "core_deep", "core_gem", "core_grok" } do
		if i % 2 == 0 then
			stand(id, plot * Places.core(k))
		end
	end
end
stand("npc_cash", Places.dealers[1] * CFrame.new(5, 0, 0.6))
-- то, что в игре зажигает client/Sky
for _, v in { { "#4dff96", 2.4, 17, CFrame.new(-2, 4.4, 1.4) }, { "#ffc27d", 3, 18, CFrame.new(0, 6.6, 4) } } do
	local p = Instance.new("Part")
	p.Transparency, p.Anchored, p.CFrame = 1, true, Places.dealers[1] * v[4]
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range = Color3.fromHex(v[1]), v[2], v[3]
	l.Parent = p
	p.Parent = things
end
stand("npc_granny", Places.dealers[1] * CFrame.new(-5.6, 0, 1.2))
stand("drone", Places.plot(1) * Places.spot("drop") * CFrame.new(0, 14, 0))
stand("box", Places.plot(1) * Places.spot("drop"))
stand("box_open", Places.plot(2) * Places.spot("drop"))

local r = function(x)
	return math.floor(x * 1000 + 0.5) / 1000
end
local out, tris, count = {}, 0, 0
for _, p in workspace.World:GetDescendants() do
	if p:IsA("BasePart") then
		count += 1
		local c = { p.CFrame:GetComponents() }
		for n, x in c do
			c[n] = r(x)
		end
		local line = { p.Name, if p:IsA("MeshPart") then p.Parent:GetAttribute("Prop") or p.Parent.Name else "", if p:IsA("Part") then p.Shape.Name else "", c, { r(p.Size.X), r(p.Size.Y), r(p.Size.Z) }, p.Color:ToHex(), p.Material.Name, r(p.Transparency), r(p.Reflectance) }
		local l = p:FindFirstChildWhichIsA("Light")
		if l then
			line[10] = { l.ClassName, l.Color:ToHex(), r(l.Brightness), r(l.Range), if l:IsA("SpotLight") then l.Angle else 0 }
		end
		local g = p:FindFirstChildWhichIsA("SurfaceGui")
		local text = g and g:FindFirstChildWhichIsA("TextLabel")
		if text then
			line[11] = { text.Text, text.TextColor3:ToHex() }
		end
		if p.Transparency < 1 or l or text then
			table.insert(out, line)
		end
	end
end
print(`деталей {count}, видимых {#out}`)
return game:GetService("HttpService"):JSONEncode(out)
