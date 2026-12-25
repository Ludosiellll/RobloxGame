--!strict
-- Базы в мире: железо на местах, коробка с дроном, жар и искры, мелкие дела, охранник, пленный, ночной силуэт.
local Body = require("./Body")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Crate = require("./Crate")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy") :: any
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Mess = require("./Mess")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("./Portrait")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe") :: any
local State = require("./State")
local Talk = require("./Talk")

type Thing = { id: string, body: Body.Body, at: CFrame, born: number, glow: { BasePart }, spin: { { part: BasePart, at: CFrame, back: CFrame, axis: Vector3 } }, tier: number, off: boolean, still: boolean }
type Plot = { things: { [string]: Thing }, folder: Folder, guard: any, guardKey: string, prisoner: any, prisonerKey: string, at: CFrame, core: Body.Body?, coreKey: string }

local Base = {}
local plots: { [number]: Plot } = {}
local clock = 0
local root = Instance.new("Folder")
root.Name = "Bases"
root.Parent = workspace

------------------------------------------------------------------------- железо
local function place(i: number, id: string): CFrame
	local s = Places.parse(id) :: any
	return Places.plot(i) * Places.slot(s.floor, s.kind, s.n)
end
local function erect(p: Plot, i: number, slot: string, id: string)
	local it = Hardware.byId[id]
	local at = place(i, slot)
	if it and it.kind == "decor" then
		at = Places.mount(at, it.mount)
	end
	local m = Portrait.thing(id)
	local t: Thing = { id = id, body = Body.of(m), at = at, born = clock, glow = {}, spin = {}, tier = if it then it.tier else 1, off = false, still = false }
	Body.put(t.body, at)
	for _, x in m:GetDescendants() do
		if x:IsA("BasePart") then
			x.Anchored, x.CanCollide = true, false
			if x.Material == Enum.Material.Neon or x.Name:find("glow") then
				table.insert(t.glow, x)
			elseif x.Name:find("^spin") then
				table.insert(t.spin, { part = x, at = x.CFrame, back = x.PivotOffset, axis = if id == "k_fan" or id == "k_ac" then Vector3.zAxis else Vector3.yAxis })
			end
		end
	end
	m.Parent = p.folder
	p.things[slot] = t
end

local function fresh(i: number): Plot
	local f = Instance.new("Folder")
	f.Name = `Base{i}`
	f.Parent = root
	return { things = {}, folder = f, guard = nil, guardKey = "", prisoner = nil, prisonerKey = "", at = Places.plot(i), core = nil, coreKey = "" }
end

------------------------------------------------------------------ живые: охранник, пленный
local Puppet: any = nil
local function fighter(prompt: string, unit: number, parent: Instance, face: any?): any
	if not Puppet then
		local m = script.Parent:FindFirstChild("Puppet")
		Puppet = if m then (require :: any)(m) else false
	end
	if not Puppet then
		return nil
	end
	local ok, p = pcall(function()
		return Puppet.new(Recipe.build(Recipe.new(prompt, { me = if face then true else nil, avatar = face })), unit, parent)
	end)
	return if ok then p else nil
end
local function drop(p: any)
	if p then
		Puppet.destroy(p)
	end
end

-- Ядро своей ИИ на полке. Облик — перекраска без текстуры.
local function brain(p: Plot, ai: string?, skin: string)
	local key = if ai then ai .. skin else ""
	if key == p.coreKey then
		return
	end
	p.coreKey = key
	Body.drop(p.core)
	p.core = nil
	if not ai then
		return
	end
	local m = Portrait.thing(Factions[ai].core)
	for _, look in Goods.looks do
		local colors = look.colors
		if look.kind == "skin" and look.key == skin and colors then
			for _, x in m:GetDescendants() do
				if x:IsA("SurfaceAppearance") then
					x:Destroy()
				elseif x:IsA("MeshPart") and x.Material ~= Enum.Material.Neon then
					x.TextureID, x.Color = "", Color3.fromHex(colors[1])
					x.Material = if skin == "gold" or skin == "chrome" or skin == "war" then Enum.Material.Metal else Enum.Material.SmoothPlastic
					x.Reflectance = if skin == "chrome" then 0.35 elseif skin == "gold" then 0.18 else 0
				end
			end
		end
	end
	local b = Body.of(m)
	Body.put(b, p.at * Places.core(3))
	Body.show(b, p.folder)
	p.core = b
end

function Base.sync()
	for i = 1, Places.PLOTS do
		local v = State.plots[i]
		local p = plots[i]
		if not v then
			if p then
				drop(p.guard)
				drop(p.prisoner)
				p.folder:Destroy()
				plots[i] = nil
			end
			continue
		end
		if not p then
			p = fresh(i)
			plots[i] = p
		end
		local mine = i == State.mine
		-- своя база рисуется по Me: он приходит раньше участка
		local slots: { [string]: string } = if mine and State.me then State.me.base.slots else v.slots
		local off = if mine and State.me then State.me.base.off or {} else {}
		for slot, t in p.things do
			if slots[slot] ~= t.id or (mine and Crate.waiting[slot]) then
				Body.drop(t.body)
				p.things[slot] = nil
			end
		end
		for slot, id in slots do
			if not p.things[slot] and not (mine and Crate.waiting[slot]) and Hardware.byId[id] and Places.parse(slot) then
				erect(p, i, slot, id)
			end
			local t = p.things[slot]
			if t then
				t.off = off[slot] == true
			end
		end
		-- пока игрок выбирает ИИ, на полке стоят все пять
		brain(p, if mine and State.screen == "pick" then nil else v.ai, v.looks.skin or "own")
		local g, c = v.guard or "", v.prisoner or ""
		local a: any = (v :: any).face -- охранник — сам игрок
		local key = if a then `{g} {a.skin or ""} {a.shirt or ""} {a.pants or ""} {a.style or ""}` else g
		if key ~= p.guardKey then
			drop(p.guard)
			p.guardKey, p.guard = key, if g ~= "" then fighter(g, 1.5, p.folder, a) else nil
		end
		if c ~= p.prisonerKey then
			drop(p.prisoner)
			p.prisonerKey, p.prisoner = c, if c ~= "" then fighter(c, 1.1, p.folder) else nil
			if p.prisoner then
				Puppet.mood(p.prisoner, "scared")
			end
		end
	end
	Mess.sync()
end

--------------------------------------------------------------------- каждый кадр
local function bounce(t: number): number -- 0 → 1 с отскоком
	t = math.clamp(t, 0, 1)
	return 1 - math.exp(-6 * t) * math.cos(t * 11)
end
local slow = 0
function Base.step(dt: number)
	clock += dt
	slow += dt
	Crate.step(clock, dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	local blink = slow > 0.18
	if blink then
		slow = 0
	end
	for i, p in plots do
		local far = (p.at.Position - eye).Magnitude
		if far > 170 then
			continue
		end
		for _, t in p.things do
			local age = clock - t.born
			if age < 0.7 then
				Body.put(t.body, t.at, math.max(0.05, 0.55 + 0.45 * bounce(age / 0.7)))
			elseif not t.still then
				t.still = true
				Body.put(t.body, t.at)
				for _, r in t.spin do
					r.at = r.part.CFrame * r.back
				end
			end
			if t.still and not t.off and far < 90 then
				for _, r in t.spin do
					local a: Vector3 = r.axis * clock * 14
					r.part.CFrame = r.at * CFrame.Angles(a.X, a.Y, a.Z) * r.back:Inverse()
				end
			end
			-- огоньки: мерцают вразнобой, без света не горят
			if blink and far < 110 then
				for n, g in t.glow do
					local on = not t.off and (math.noise(clock * 2.3, n * 3.7, t.born) > -0.32)
					local want = if on then 0 else 0.75
					if g.Transparency ~= want then
						g.Transparency = want
					end
				end
			end
		end
		if p.guard and far < 120 then
			local w = clock * 0.12 % 2
			local walk = if w < 1 then w else 2 - w
			local turn = if w < 1 then math.pi / 2 else -math.pi / 2
			local at = p.at * Places.spot("guard") * CFrame.new(-walk * 7, 0, 0) * CFrame.Angles(0, -turn, 0)
			Puppet.move(p.guard, 0.6)
			Puppet.step(p.guard, at, dt)
		end
		if p.prisoner and far < 120 then
			Puppet.step(p.prisoner, p.at * Places.spot("cage") * CFrame.new(0, 0.3, 0), dt)
		end
	end
	local own = if State.mine then plots[State.mine] else nil
	if own and own.core and Talk.kind then
		Body.put(own.core, own.at * Places.core(3) * CFrame.new(0, Talk.nod, 0), 1 + Talk.nod * 0.5)
	end
	Mess.step(clock, dt)
end

-- Что поставить дальше: первое пустое место каждого вида.
function Base.empty(): { [string]: string }
	local out_: { [string]: string } = {}
	local me = State.me
	if me and me.ai then
		for _, id in Places.slots(me.base.floors) do
			local s = Places.parse(id) :: any
			if not me.base.slots[id] and not out_[s.kind] then
				out_[s.kind] = id
			end
		end
	end
	return out_
end
function Base.tier(kind: string): number
	return Economy.tier(kind, State.me.base.floors)
end

Crate.changed = Base.sync

return Base
