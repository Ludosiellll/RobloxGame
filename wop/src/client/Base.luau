--!strict
-- Базы в мире: железо на местах, коробка с дроном, жар и искры, мелкие дела, охранник, пленный, ночной силуэт.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require("@game/ReplicatedStorage/Shared/core/Economy") :: any
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Mess = require("./Mess")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("./Portrait")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe") :: any
local State = require("./State")

type Thing = { id: string, model: Model, at: CFrame, born: number, glow: { BasePart }, spin: { part: BasePart, at: CFrame, axis: Vector3 }?, tier: number, off: boolean, still: boolean }
type Plot = { things: { [string]: Thing }, folder: Folder, guard: any, guardKey: string, prisoner: any, prisonerKey: string, at: CFrame }

local Base = {}
local plots: { [number]: Plot } = {}
local clock = 0
local root = Instance.new("Folder")
root.Name = "Bases"
root.Parent = workspace

-- Поставить модель опорой в точку. Опора — низ, середина.
local function foot(m: Model): CFrame
	local cf, size = m:GetBoundingBox()
	return m:GetPivot():ToObjectSpace(cf * CFrame.new(0, -size.Y / 2, 0)):Inverse()
end
local feet: { [Model]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
function Base.put(m: Model, at: CFrame)
	local f = feet[m]
	if not f then
		local known = m:GetAttribute("Foot") -- у моделей из Props опора уже в начале координат
		f = if known then known :: any else foot(m)
		feet[m] = f
	end
	m:PivotTo(at * f)
end
local put = Base.put

-- Модель из Props по первому подходящему имени, иначе коробка.
function Base.prop(names: { string }): Model
	local props = ReplicatedStorage:FindFirstChild("Props")
	for _, n in names do
		if props and props:FindFirstChild(n) then
			return Portrait.thing(n)
		end
	end
	return Portrait.thing(names[1])
end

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
	local t: Thing = { id = id, model = m, at = at, born = clock, glow = {}, spin = nil, tier = if it then it.tier else 1, off = false, still = false }
	put(m, at)
	for _, x in m:GetDescendants() do
		if x:IsA("BasePart") then
			x.Anchored, x.CanCollide = true, false
			if x.Material == Enum.Material.Neon or x.Name:find("glow") then
				table.insert(t.glow, x)
			elseif x.Name:find("^spin") then
				t.spin = { part = x, at = x.CFrame, axis = if id == "k_fan" then Vector3.zAxis else Vector3.yAxis }
			end
		end
	end
	m.Parent = p.folder
	p.things[slot] = t
end

-- Ждут, пока игрок откроет коробку: место пустое, хотя сервер вещь уже поставил.
local waiting: { [string]: string } = {}
local function fresh(i: number): Plot
	local f = Instance.new("Folder")
	f.Name = `Base{i}`
	f.Parent = root
	return { things = {}, folder = f, guard = nil, guardKey = "", prisoner = nil, prisonerKey = "", at = Places.plot(i) }
end

------------------------------------------------------------------ живые: охранник, пленный
local Puppet: any = nil
local function fighter(prompt: string, unit: number, parent: Instance): any
	if not Puppet then
		local m = script.Parent:FindFirstChild("Puppet")
		Puppet = if m then (require :: any)(m) else false
	end
	if not Puppet then
		return nil
	end
	local ok, p = pcall(function()
		return Puppet.new(Recipe.build(Recipe.new(prompt)), unit, parent)
	end)
	return if ok then p else nil
end
local function drop(p: any)
	if p then
		Puppet.destroy(p)
	end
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
			if slots[slot] ~= t.id or (mine and waiting[slot]) then
				t.model:Destroy()
				p.things[slot] = nil
			end
		end
		for slot, id in slots do
			if not p.things[slot] and not (mine and waiting[slot]) and Hardware.byId[id] and Places.parse(slot) then
				erect(p, i, slot, id)
			end
			local t = p.things[slot]
			if t then
				t.off = off[slot] == true
			end
		end
		local g, c = v.guard or "", v.prisoner or ""
		if g ~= p.guardKey then
			drop(p.guard)
			p.guardKey, p.guard = g, if g ~= "" then fighter(g, 1.5, p.folder) else nil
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

------------------------------------------------------------------- дрон и коробка
type Drop = { slot: string, id: string, state: string, t: number, box: Model, drone: Model?, thing: Model?, to: CFrame? }
local crates: { Drop } = {}
Base.onBox = function(_at: Vector3?) end -- где лежит коробка: стрелка обучения и плашка «Открой»

local function where(n: number): CFrame
	return Places.plot(State.mine :: number) * Places.spot("drop") * CFrame.new((n - 1) * 3.4, 0, 0)
end
function Base.deliver(slot: string, id: string)
	if not State.mine or not Hardware.byId[id] or not Places.parse(slot) then
		return
	end
	waiting[slot] = id
	local n = #crates + 1
	local box, drone = Base.prop({ "box", "crate", "carton" }), Base.prop({ "drone" })
	local s = (Places.parse(slot) :: any)
	local it = Hardware.byId[id]
	local to = Places.plot(State.mine) * Places.slot(s.floor, s.kind, s.n)
	if it.kind == "decor" then
		to = Places.mount(to, it.mount)
	end
	table.insert(crates, { slot = slot, id = id, state = "fly", t = 0, box = box, drone = drone, to = to })
	put(box, where(n) * CFrame.new(40, 60, -40))
	put(drone, where(n) * CFrame.new(40, 66, -40))
	box.Parent, drone.Parent = root, root
	State.play("drone")
	Base.sync()
end
function Base.unbox()
	local any = false
	for _, c in crates do
		if c.state == "wait" or c.state == "fall" then
			c.state, c.t = "open", 0
			any = true
			local open = Base.prop({ "box_open", "crate_open", "carton_open", "box" })
			put(open, c.box:GetPivot() * (feet[c.box] or CFrame.identity):Inverse())
			open.Parent = root
			c.box:Destroy()
			c.box = open
			c.thing = Portrait.thing(c.id)
			State.play("tear")
		end
	end
	if any then
		Base.onBox(nil)
	end
end
function Base.pending(): number
	local n = 0
	for _, c in crates do
		n += if c.state == "wait" then 1 else 0
	end
	return n
end

local function out(t: number): number -- мягкая остановка
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end
local function bounce(t: number): number -- 0 → 1 с отскоком
	t = math.clamp(t, 0, 1)
	return 1 - math.exp(-6 * t) * math.cos(t * 11)
end
local function fly(dt: number)
	for n = #crates, 1, -1 do
		local c = crates[n]
		c.t += dt
		local at = where(n)
		if c.state == "fly" then
			local k = out(c.t / 1.9)
			local from = at * CFrame.new(40, 60, -40)
			local pos = from.Position:Lerp((at * CFrame.new(0, 9, 0)).Position, k)
			local lean = CFrame.Angles((1 - k) * 0.35, 0, (1 - k) * -0.2)
			put(c.box, CFrame.new(pos) * at.Rotation * lean)
			if c.drone then
				put(c.drone, CFrame.new(pos + Vector3.new(0, 3.1 + math.sin(clock * 9) * 0.08, 0)) * at.Rotation * lean)
			end
			if c.t >= 1.9 then
				c.state, c.t = "fall", 0
			end
		elseif c.state == "fall" then
			local h = math.max(0, 9 - 60 * c.t * c.t)
			put(c.box, at * CFrame.new(0, h, 0))
			if h == 0 then
				c.state, c.t = "wait", 0
				State.play("land")
				Mess.dust(at.Position)
				Base.onBox(at.Position + Vector3.new(0, 3, 0))
			end
		elseif c.state == "wait" then
			-- лёгкое подпрыгивание зовёт нажать
			local k = math.max(0, math.sin(clock * 2.2 + n)) ^ 8
			put(c.box, at * CFrame.new(0, k * 0.5, 0) * CFrame.Angles(0, 0, math.sin(clock * 30) * 0.03 * k))
			if c.t > 90 then
				Base.unbox()
			end
		elseif c.state == "open" and c.thing and c.to then
			local m, to = c.thing, c.to
			if c.t < 0.35 then
				if m.Parent == nil then
					m.Parent = root
				end
				m:ScaleTo(0.25 + out(c.t / 0.35) * 0.45)
				put(m, at * CFrame.new(0, 1 + out(c.t / 0.35) * 3.4, 0) * CFrame.Angles(0, c.t * 6, 0))
			else
				local k = math.clamp((c.t - 0.35) / 0.55, 0, 1)
				local a, b = at * CFrame.new(0, 4.4, 0), to
				local pos = a.Position:Lerp(b.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
				m:ScaleTo(0.7 + 0.3 * k)
				put(m, CFrame.new(pos) * a.Rotation:Lerp(b.Rotation, k) * CFrame.Angles(0, (1 - k) * 7, 0))
				if k >= 1 then
					m:Destroy()
					c.box:Destroy()
					waiting[c.slot] = nil
					table.remove(crates, n)
					State.play("bolt")
					Mess.dust(to.Position)
					Base.sync()
					Mess.flash(to.Position + to.LookVector * -2 + Vector3.new(0, 3, 0))
				end
			end
		end
		-- пустой дрон улетает
		if c.drone and c.state ~= "fly" then
			local d = c.drone
			local k = c.t + (if c.state == "fall" then 0 else 0.4)
			put(d, at * CFrame.new(-k * k * 26, 12 + k * 10, -k * 12) * CFrame.Angles(0.2, 0, 0.3))
			if k > 1.7 then
				d:Destroy()
				c.drone = nil
			end
		end
	end
end

--------------------------------------------------------------------- каждый кадр
local slow = 0
function Base.step(dt: number)
	clock += dt
	slow += dt
	fly(dt)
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
				t.model:ScaleTo(math.max(0.05, 0.55 + 0.45 * bounce(age / 0.7)))
				put(t.model, t.at)
			elseif not t.still then
				t.still = true
				t.model:ScaleTo(1)
				put(t.model, t.at)
				if t.spin then
					t.spin.at = t.spin.part.CFrame
				end
			end
			if t.spin and t.still and not t.off and far < 90 then
				local a: Vector3 = t.spin.axis * clock * 14
				t.spin.part.CFrame = t.spin.at * CFrame.Angles(a.X, a.Y, a.Z)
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

return Base
