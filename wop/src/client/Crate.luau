--!strict
-- Доставка: дрон роняет коробку, игрок открывает, деталь сама летит на место и встаёт с отскоком.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Body = require("./Body")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Mess = require("./Mess")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("./Portrait")
local State = require("./State")

local Crate = {}
-- Ждут, пока игрок откроет коробку: место пустое, хотя сервер вещь уже поставил.
Crate.waiting = {} :: { [string]: string }
Crate.auto = 0 -- до этого времени заказанная вещь ставится сама: первый компьютер новичка
Crate.changed = function() end -- ставит Base: перерисовать железо
local root = Instance.new("Folder")
root.Name = "Crates"
root.Parent = workspace

-- Модель из Props по первому подходящему имени, иначе коробка.
local function prop(names: { string }): Body.Body
	local props = ReplicatedStorage:FindFirstChild("Props")
	for _, n in names do
		if props and props:FindFirstChild(n) then
			return Body.of(Portrait.thing(n))
		end
	end
	return Body.of(Portrait.thing(names[1]))
end

type Drop = { slot: string, id: string, state: string, t: number, box: Body.Body, drone: Body.Body?, thing: Body.Body?, to: CFrame?, auto: boolean }
local crates: { Drop } = {}
Crate.onFly = function(_n: number, _auto: boolean) end -- коробка вылетела (+1) или упала (−1); auto — откроется сама
Crate.onSet = function() end -- деталь встала на место
Crate.onBox = function(_at: Vector3?) end -- где лежит коробка: стрелка обучения и плашка «Открой»

local function where(n: number): CFrame
	return Places.plot(State.mine :: number) * Places.spot("drop") * CFrame.new((n - 1) * 3.4, 0, 0)
end
function Crate.deliver(slot: string, id: string)
	if not State.mine or not Hardware.byId[id] or not Places.parse(slot) then
		return
	end
	Crate.waiting[slot] = id
	local auto = Crate.auto > State.now()
	Crate.auto = 0
	Crate.onFly(1, auto)
	local n = #crates + 1
	local box, drone = prop({ "box_new" }), prop({ "drone" })
	local s = (Places.parse(slot) :: any)
	local it = Hardware.byId[id]
	local to = Places.plot(State.mine) * Places.slot(s.floor, s.kind, s.n)
	if it.kind == "decor" then
		to = Places.mount(to, it.mount)
	end
	table.insert(crates, { slot = slot, id = id, state = "fly", t = 0, box = box, drone = drone, to = to, auto = auto })
	Body.put(box, where(n) * CFrame.new(40, 60, -40))
	Body.put(drone, where(n) * CFrame.new(40, 66, -40))
	Body.show(box, root)
	Body.show(drone, root)
	State.play("drone")
	Crate.changed()
end
function Crate.unbox()
	local any = false
	for i, c in crates do
		if c.state == "wait" or c.state == "fall" then
			c.state, c.t = "open", 0
			any = true
			local open = prop({ "box_new_open", "box_new" })
			Body.put(open, where(i))
			Body.show(open, root)
			Body.drop(c.box)
			c.box = open
			c.thing = Body.of(Portrait.thing(c.id))
			State.play("tear")
		end
	end
	if any then
		Crate.onBox(nil)
	end
end
function Crate.pending(): number
	local n = 0
	for _, c in crates do
		n += if c.state == "wait" then 1 else 0
	end
	return n
end

local function out(t: number): number -- мягкая остановка
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end
function Crate.step(clock: number, dt: number)
	for n = #crates, 1, -1 do
		local c = crates[n]
		c.t += dt
		local at = where(n)
		if c.state == "fly" then
			local k = out(c.t / 1.9)
			local from = at * CFrame.new(40, 60, -40)
			local pos = from.Position:Lerp((at * CFrame.new(0, 9, 0)).Position, k)
			local lean = CFrame.Angles((1 - k) * 0.35, 0, (1 - k) * -0.2)
			Body.put(c.box, CFrame.new(pos) * at.Rotation * lean)
			if c.drone then
				Body.put(c.drone, CFrame.new(pos + Vector3.new(0, 3.1 + math.sin(clock * 9) * 0.08, 0)) * at.Rotation * lean)
			end
			if c.t >= 1.9 then
				c.state, c.t = "fall", 0
			end
		elseif c.state == "fall" then
			local h = math.max(0, 9 - 60 * c.t * c.t)
			Body.put(c.box, at * CFrame.new(0, h, 0))
			if h == 0 then
				c.state, c.t = "wait", 0
				State.play("land")
				Crate.onFly(-1, c.auto)
				Mess.dust(at.Position)
				if not c.auto then
					Crate.onBox(at.Position + Vector3.new(0, 3, 0))
				end
			end
		elseif c.state == "wait" then
			-- лёгкое подпрыгивание зовёт нажать
			local k = math.max(0, math.sin(clock * 2.2 + n)) ^ 8
			Body.put(c.box, at * CFrame.new(0, k * 0.5, 0) * CFrame.Angles(0, 0, math.sin(clock * 30) * 0.03 * k))
			if c.t > (if c.auto then 0.3 else 90) then
				Crate.unbox()
			end
		elseif c.state == "open" and c.thing and c.to then
			local m, to = c.thing, c.to
			if c.t < 0.35 then
				if m.model.Parent == nil then
					Body.show(m, root)
				end
				Body.put(m, at * CFrame.new(0, 1 + out(c.t / 0.35) * 3.4, 0) * CFrame.Angles(0, c.t * 6, 0), 0.25 + out(c.t / 0.35) * 0.45)
			else
				local k = math.clamp((c.t - 0.35) / 0.55, 0, 1)
				local a, b = at * CFrame.new(0, 4.4, 0), to
				local pos = a.Position:Lerp(b.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
				Body.put(m, CFrame.new(pos) * a.Rotation:Lerp(b.Rotation, k) * CFrame.Angles(0, (1 - k) * 7, 0), 0.7 + 0.3 * k)
				if k >= 1 then
					Body.drop(m)
					Body.drop(c.box)
					Crate.waiting[c.slot] = nil
					table.remove(crates, n)
					State.play("bolt")
					Crate.onSet()
					Mess.dust(to.Position)
					Crate.changed()
					Mess.flash(to.Position + to.LookVector * -2 + Vector3.new(0, 3, 0))
				end
			end
		end
		-- пустой дрон улетает
		if c.drone and c.state ~= "fly" then
			local d = c.drone
			local k = c.t + (if c.state == "fall" then 0 else 0.4)
			Body.put(d, at * CFrame.new(-k * k * 26, 12 + k * 10, -k * 12) * CFrame.Angles(0.2, 0, 0.3))
			if k > 1.7 then
				Body.drop(d)
				c.drone = nil
			end
		end
	end
end

return Crate
