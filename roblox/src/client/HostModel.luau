--!strict
-- Морж из файла: ReplicatedStorage.Models.Walrus, движения — модуль WalrusClips, пасть — Models.Maw.
-- Здесь места и сцепки: где он стоит, как сидит в воде, что в лапах. Какой клип — решает HostClips, кости двигает WalrusRig.

local Workspace = game:GetService("Workspace")

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local HostClips = require("./HostClips")
local HostProps = require("./HostProps")
local Shapes = require("./Shapes")
local Store = require("./Store")
local WalrusMaw = require("./WalrusMaw")
local WalrusRig = require("./WalrusRig")

export type Body = {
	model: Model,
	rig: WalrusRig.Rig,
	maw: WalrusMaw.Maw?,
	clips: HostClips.Clips,
	props: HostProps.Props,
	wave: PointLight,
	ground: CFrame, -- точка на полу под ним, лицом по LookVector
	hand: CFrame, -- правая ладонь, а с ношей — место, где её держать
	handLeft: CFrame,
	hands: CFrame?, -- между ладонями; nil — гармонь рисуем сами, половинками
	mouth: CFrame,
	core: CFrame, -- где в раскрытой пасти Сердце
	open: number, -- насколько раскрыта
	top: Vector3,
	wet: boolean, -- вода выше пояса
	step: Vector3?, -- в этом кадре сюда ступил
	yaw: number,
	turned: number,
	floor: number, -- поправка, чтобы лежачие клипы не уходили в пол
	base: number?,
	shiftX: number,
	shiftZ: number,
	chasing: boolean, -- бьёт, плывя за ванной
	back: number, -- насколько отодвинут назад, чтобы лапы не вошли в ванну
	soles: { [string]: boolean },
	took: number?,
	put: number?,
	attack: Store.Attack?,
	off: { () -> () },
}

local HostModel = {}

local HEIGHT = 13
local FLOAT = 4 -- клипы ждут поверхность на такой высоте над основанием; столько же у сервера
local SEAT = 4 -- на такую высоту сервер сажает его в кресло
local FORWARD = 0.4
local LATE = 0.15 -- настолько в прошлом поза из Store
local REACH = Config.host.reach
local CHAIR = Layout.spots.hostChair
local PAWS = { "Hand.L", "Hand.R", "Mouth" }
-- Борт ванны с запасом на пальцы.
local RIM_X, RIM_Z = Config.tub.width / 2 + 1.2, Config.tub.length / 2 + 1.2
local SPINS: { [string]: boolean } = { look = true, search = true, stare = true, hiccup = true }
local FACES: { [string]: boolean } = { look = true, search = true, stare = true }
-- Насколько он приподнимается и ныряет вокруг удара с плаву: { секунда клипа, стадов }.
local LIFT: { [string]: { { number } } } = {
	special = { { 0, 0 }, { 0.45, -1.2 }, { 0.8, -1.5 }, { 1.12, 2.4 }, { 1.2, 2.4 }, { 1.3, -2.4 }, { 1.4, -2.8 }, { 1.75, 0.5 }, { 2.1, 0 } },
	attack = { { 0, 0 }, { 0.4, -0.9 }, { 0.57, -0.9 }, { 0.7, 0.9 }, { 0.85, 0.7 }, { 1.3, -0.3 }, { 1.7, 0 } },
}

local homes: { [string]: { x: number, z: number } } = {}
for _, item in Layout.items do
	homes[item.id] = { x = item.x, z = item.z }
end

local clamp, max, min, abs, exp = math.clamp, math.max, math.min, math.abs, math.exp

local function smooth(a: number, b: number, v: number): number
	local k = clamp((v - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

local function curve(list: { { number } }, t: number): number
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if t < b[1] then
			return a[2] + (b[2] - a[2]) * smooth(a[1], b[1], t)
		end
	end
	return list[#list][2]
end

local function say(text: string)
	warn("[Морж] " .. text)
end

-- Модуль с движениями: в сборке он в папке, а вставленный руками может лежать где угодно в ReplicatedStorage.
local function motions(storage: Instance): any
	local module = storage:FindFirstChild("WalrusClips", true)
	if not module or not module:IsA("ModuleScript") then
		say("Models.Walrus есть, а движений нет: собери игру там, где лежит папка roblox/local, — нужен WalrusClips. Пока показываю заглушку")
		return nil
	end
	local ok, clips = pcall(require, module)
	if not ok then
		say(`WalrusClips не запускается: {clips}. Собери его заново: tools/walrus/export.py. Пока показываю заглушку`)
		return nil
	end
	return clips
end

-- nil — модель не подошла, причина уже в журнале одной строкой.
function HostModel.new(source: Instance, maw: Instance?, storage: Instance, view: Instance, store: Store.Store): Body?
	local clips = motions(storage)
	if not clips then
		return nil
	end
	local copy = source:Clone()
	local model: Model
	if copy:IsA("Model") then
		model = copy
	else
		model = Instance.new("Model")
		copy.Parent = model
	end
	model.Name = "Host"
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Humanoid") then
			d:Destroy()
		end
	end
	model.Parent = view
	local rig = WalrusRig.new(model, clips, { height = HEIGHT })
	if not rig then
		model:Destroy()
		return nil
	end
	local mouth: WalrusMaw.Maw? = nil
	if maw then
		mouth = WalrusMaw.new(rig, clips, maw, model)
	else
		say("в Models нет Maw: морж играет без пасти и пуговиц. Импортируй roblox/local/maw.glb под именем Maw")
	end
	rig:glow(0) -- свет заводится сразу, а не когда возьмут Сердце
	-- волна на спине нарисована на самой куртке, отдельной детали нет: в громкой части подсвечиваем спину
	local wave = Shapes.light(rig:attachment("Back"), Look.color.glow, 0, 20)
	wave.Name = "Wave"
	local self: Body = {
		model = model,
		rig = rig,
		maw = mouth,
		clips = HostClips.new(function(name: string): boolean
			return rig:has(name)
		end),
		props = HostProps.new(view, true),
		wave = wave,
		ground = CFrame.identity,
		hand = CFrame.identity,
		handLeft = CFrame.identity,
		hands = CFrame.identity,
		mouth = CFrame.identity,
		core = CFrame.identity,
		open = 0,
		top = Vector3.zero,
		wet = false,
		step = nil,
		yaw = store.pose().yaw,
		turned = 0,
		floor = 0,
		base = nil,
		shiftX = 0,
		shiftZ = 0,
		chasing = false,
		back = 0,
		soles = { L = true, R = true },
		took = nil,
		put = nil,
		attack = nil,
		off = {},
	}
	table.insert(self.off, store:onEvent("take", function(e)
		-- с id — вещь взял гость, без него — он сам
		if e.id == nil then
			self.took = e.at
		end
	end))
	table.insert(self.off, store:onEvent("shelf", function(e)
		self.put = e.at
	end))
	return self
end

-- Через сколько секунд дотянется: до человека или брошенной вещи, когда отбирает, и до полки, когда ставит.
local function reach(store: Store.Store, x: number, z: number, now: number): number?
	local snapshot = store.snapshot
	local host = snapshot.host
	local best: number? = nil
	local function near(px: number, pz: number)
		local d = Geo.distance(x, z, px, pz)
		best = min(best or d, d)
	end
	local speed = Config.host.angryWalk
	if host.act == "take" then
		local root = if host.target then store:root(host.target) else nil
		if root then
			near(root.Position.X, root.Position.Z)
		else
			for _, item in snapshot.items do
				if item.state == "floor" then
					near(item.x, item.z)
				end
			end
		end
	elseif host.act == "putback" then
		speed = Config.host.walk
		for id, item in snapshot.items do
			if item.state == "host" and homes[id] then
				near(homes[id].x, homes[id].z)
			end
		end
	end
	local d: number? = best
	return if d then max((d - REACH) / speed - LATE, 0) else nil
end

-- Где он на самом деле в миг удара: поза приходит с опозданием, а рисунок удара и попадание — на часах сервера.
local function strike(self: Body, x: number, z: number, now: number, act: string, dt: number)
	local a = self.attack
	local wantX, wantZ, weight = 0, 0, 0
	if a and a.kind == "ram" and now < a.hit then
		self.chasing = Geo.distance(x, z, a.x, a.z) > 2 -- на слипе он замахивается на ходу и никуда не бросается
	end
	if a and act == a.kind and a.kind ~= "rope" and not (a.kind == "ram" and self.chasing) then
		local after = max(now - a.hit, 0)
		local gone = if a.kind == "ram" then min(a.len, Config.attack.ram.speed * after) else 0
		local fx, fz = Geo.forward(a.yaw)
		weight = smooth(a.hit - 0.3, a.hit, now)
		wantX, wantZ = a.x + fx * gone - x, a.z + fz * gone - z
	end
	if weight > 0 then
		self.shiftX, self.shiftZ = wantX * weight, wantZ * weight
	else
		local k = exp(-9 * dt)
		self.shiftX *= k
		self.shiftZ *= k
	end
end

-- Тело отстаёт от взгляда: сначала поворачивается голова, корпус догоняет.
-- Сервер держит между ним и ванной своё расстояние, а в броске он тянется вперёд дальше: отступает ровно настолько,
-- чтобы лапы и морда остались у борта. Кости от места не зависят, поэтому поправка успевает в тот же кадр.
local function clear(self: Body, base: CFrame, fx: number, fz: number, outside: boolean, dt: number)
	local want = 0
	local model = if outside then Workspace:FindFirstChild("Tub") else nil
	local tub = if model then model:FindFirstChild("Body") else nil
	if tub and tub:IsA("BasePart") then
		local d = tub.CFrame:VectorToObjectSpace(Vector3.new(-fx, 0, -fz))
		local a = (d.X / RIM_X) ^ 2 + (d.Z / RIM_Z) ^ 2
		for _, point in PAWS do
			local p = tub.CFrame:PointToObjectSpace(self.rig:where(point).Position)
			local b = p.X * d.X / RIM_X ^ 2 + p.Z * d.Z / RIM_Z ^ 2
			local c = (p.X / RIM_X) ^ 2 + (p.Z / RIM_Z) ^ 2 - 1
			if c < 0 and a > 1e-6 then
				want = max(want, (math.sqrt(b * b - a * c) - b) / a)
			end
		end
	end
	self.back = max(want, self.back * exp(-5 * dt))
	if self.back > 0.01 then
		local off = Vector3.new(-fx, 0, -fz) * self.back
		self.ground += off
		self.rig:place(base + off)
	end
end

local function turnBody(self: Body, yaw: number, loose: boolean, stiff: number, dt: number)
	local before = self.yaw
	local d = Geo.angleDiff(before, yaw)
	local slack = if loose then math.rad(68) else 0
	local excess = max(0, abs(d) - slack) * math.sign(d)
	self.yaw = before + excess * (1 - exp(-dt * stiff))
	self.turned = Geo.angleDiff(before, self.yaw) / max(dt, 1e-3)
end

-- Поставить основание: пол, вода и сам клип, который может лежать ниже своих ступней.
local function height(self: Body, floor: number, level: number, name: string?, time: number, dt: number): number
	local float = level - FLOAT
	local want = max(float, floor)
	local base = self.base or want
	base += clamp(want - base, -14 * dt, 14 * dt)
	base += (want - base) * (1 - exp(-dt * 10))
	self.base = base
	local lift = if name then LIFT[name] else nil
	if lift then
		return base + curve(lift, time) * clamp((level - floor - FLOAT) / 2.5, 0, 1)
	end
	return base + self.floor
end

local LOW = { "Sole.L", "Sole.R", "Hand.L", "Hand.R", "Belly", "Mouth" }

-- Насколько тело ушло под пол: лежачие клипы сделаны для глубокой воды. Садится мягко, поднимается быстро.
local function sunk(self: Body, floor: number, slope: CFrame, dt: number)
	local lowest = 0
	for _, point in LOW do
		local p = self.rig:where(point).Position
		local under = slope:PointToObjectSpace(p).Y - self.floor
		lowest = min(lowest, under + 0.3)
	end
	local want = -max(lowest, -3)
	self.floor += (want - self.floor) * (1 - exp(-dt * (if want > self.floor then 16 else 5)))
end

local function gaze(self: Body, store: Store.Store, act: string, floor: number)
	local host = store.snapshot.host
	local rig = self.rig
	local root = if host.target then store:root(host.target) else nil
	local name = rig:playing(store.now())
	if name == "ram" or name == "special" or name == "surge" then
		rig:look(nil)
		return
	end
	if root and act ~= "take" and act ~= "sneeze" and act ~= "inhale" then
		local p = root.Position
		rig:look(p.X, p.Y + 1.5, p.Z, 1)
	elseif FACES[act] then
		-- смотрит ровно туда, куда светит клин, и вниз: гости маленькие
		local pose = store.pose()
		local fx, fz = Geo.forward(pose.yaw)
		local eyes = self.ground.Position
		rig:look(eyes.X + fx * 16, floor + 4, eyes.Z + fz * 16, 1)
	else
		rig:look(nil)
	end
end

-- Что в лапах на этой секунде клипа.
local function carry(self: Body, store: Store.Store, name: string?, time: number, upper: string?, at: number, now: number)
	local rig, held = self.rig, {} :: HostProps.Held
	local host = store.snapshot.host
	for i, clip in { name or "", upper or "" } do
		local second = if i == 1 then time else at
		for _, h in WalrusMaw.HELD[clip] or {} do
			if h[1] ~= "item" and second >= h[2] and second <= h[3] then
				held[h[1]] = WalrusMaw.grip(rig, h[1])
			end
		end
	end
	if store.snapshot.tea.state == "drinking" and host.act ~= "yawn" then
		held.cup = WalrusMaw.grip(rig, "cup") -- несёт её в кресло
	end
	local palm = rig:where("Hand.R")
	self.hand, self.handLeft = palm, rig:where("Hand.L")
	self.hands = CFrame.new((palm.Position + self.handLeft.Position) / 2) * self.ground.Rotation
	local key = held.key
	if key then
		-- ключ торчит из часов: кисть его только поворачивает
		local forward = self.ground.LookVector
		local up = key.UpVector - forward * key.UpVector:Dot(forward)
		if up.Magnitude > 0.05 then
			held.key = CFrame.fromMatrix(key.Position, forward:Cross(up).Unit, up.Unit)
		end
	end
	local a = host.attack
	if a and a.kind == "rope" and host.act == "rope" and now < a.hit then
		local w = (now - a.start) * 13
		held.loop = CFrame.new(palm.Position) * CFrame.new(math.cos(w) * 0.9, 2, math.sin(w) * 0.9) * CFrame.Angles(0.25 * math.sin(w), -w, 0.25 * math.cos(w))
	end
	HostProps.show(self.props, held)
	if held.accordionR then
		self.hands = nil
	elseif held.cup then
		self.hand = held.cup
	elseif host.act == "take" or host.act == "putback" or host.act == "thanks" or (upper and upper ~= "ask") then
		-- ItemView ставит низ вещи на 1,6 ниже и на 0,6 впереди от этой точки: сводим его с ладонью
		self.hand = WalrusMaw.grip(rig, "item") * CFrame.new(0, 1.6 - 0.65, 0.6)
	end
end

local function footfalls(self: Body, floor: number, speed: number)
	self.step = nil
	for side, down in self.soles do
		local p = self.rig:where("Sole." .. side).Position
		local above = p.Y - floor
		if down and above > 0.55 then
			self.soles[side] = false
		elseif not down and above < 0.3 then
			self.soles[side] = true
			if speed > 2 then
				self.step = p
			end
		end
	end
end

-- Раз в кадр.
function HostModel.drive(self: Body, store: Store.Store, dt: number)
	local snapshot, pose, now = store.snapshot, store.pose(), store.now()
	local host, rig = snapshot.host, self.rig
	local act = host.act
	if host.attack then
		self.attack = host.attack
	end
	strike(self, pose.x, pose.z, now, act, dt)
	-- в кресле чуть ближе к краю: иначе пятки уходят в сиденье
	local cx, cz = Geo.forward(CHAIR.yaw)
	local near = if pose.y > 0.1 and Geo.distance(pose.x, pose.z, CHAIR.x, CHAIR.z) < 7 then FORWARD * clamp(pose.y / SEAT, 0, 1) else 0
	local x, z = pose.x + self.shiftX + cx * near, pose.z + self.shiftZ + cz * near
	local floor = Water.floorAt(x, z, 0)
	local level = Water.at(snapshot.water, now, x, z)
	local depth = max(level - floor, 0)
	-- y в позе — посадка в кресло только возле кресла, в воде это глубина
	local seat = if depth < 1.5 and Geo.distance(pose.x, pose.z, CHAIR.x, CHAIR.z) < 7 then clamp(pose.y / SEAT, 0, 1) else 0
	self.wet = depth > 3
	local slip = z > Layout.door.z and depth < 3

	local ahead = pose.ahead
	local favour = snapshot.favour
	local scene: HostClips.Scene = {
		now = now,
		act = act,
		start = host.start,
		finish = host.finish,
		chore = host.chore,
		why = host.why,
		target = host.target ~= nil,
		attack = host.attack :: any, -- HostClips не тянет типы сервера, ему нужна часть полей
		speed = pose.speed,
		depth = depth,
		slip = slip,
		seat = seat,
		side = host.side,
		reach = reach(store, x, z, now),
		took = self.took,
		put = self.put,
		asked = if favour and favour.state == "wait" and favour.chore == host.chore then favour.start else nil,
	}
	local full, upper = HostClips.choose(self.clips, scene)
	if full then
		rig:play(full.name, full)
	else
		rig:rest(false, 0.25)
	end
	if upper then
		rig:play(upper.name, upper)
	else
		rig:rest(true, 0.25)
	end

	local name, time = rig:playing(now)
	local yaw = pose.yaw
	if host.attack and act == host.attack.kind then
		yaw += Geo.angleDiff(yaw, host.attack.yaw) * smooth(host.attack.start, host.attack.start + 0.5, now)
	elseif not SPINS[act] then
		yaw += clamp(ahead * 0.5, -0.35, 0.35)
	end
	turnBody(self, yaw, SPINS[act] == true and seat == 0, if seat > 0 then 16 else 9, dt)

	-- на слипе лежит вдоль склона
	local fx, fz = Geo.forward(self.yaw)
	local slope = if slip then (Water.slip(z + fz * 4) - Water.slip(z - fz * 4)) / 8 else 0
	local turn = CFrame.Angles(0, self.yaw, 0) * CFrame.Angles(math.atan(slope), 0, 0)
	local y = height(self, floor, level, name, time, dt)
	self.ground = CFrame.new(x, max(floor, y - self.floor), z) * CFrame.Angles(0, self.yaw, 0)
	local base = CFrame.new(x, y, z) * turn
	rig:place(base)
	rig:locomotion(if seat > 0.05 then 0 else pose.speed, if name or seat > 0 then 0 else self.turned)
	gaze(self, store, act, floor)
	rig:step(now, dt)
	if seat > 0 or (name and LIFT[name] and depth > FLOAT) then
		self.floor *= exp(-8 * dt)
	else
		sunk(self, floor, CFrame.new(x, floor, z) * turn, dt)
	end
	clear(self, base, fx, fz, z > Layout.door.z, dt)

	local maw = self.maw
	if maw then
		maw:step()
		self.open = min(maw.open, 1)
		self.mouth = maw:mouth()
		self.core = maw:core()
	else
		self.open = if name == "yawn" then smooth(0.6, 1.2, time) * (1 - smooth(5.4, 6, time)) else 0
		self.mouth = rig:where("Mouth")
		self.core = self.mouth * CFrame.new(0, 0, -0.4)
	end
	self.top = rig:where("Crown").Position + Vector3.new(0, 1.2, 0)
	local handling, at = rig:handling(now)
	carry(self, store, name, time, handling, at, now)
	footfalls(self, floor, pose.speed)
end

-- Сколько пуговиц держится. Ответ — место той, что оторвалась или пришита.
function HostModel.buttons(self: Body, count: number): CFrame?
	local maw = self.maw
	if not maw then
		return self.ground * CFrame.new(1.6, 7.5, -3)
	end
	local before = maw.buttons
	maw.buttons = clamp(count, 0, 3)
	if maw.buttons == before then
		return nil
	end
	return maw:button(clamp(if maw.buttons < before then 3 - maw.buttons else 4 - maw.buttons, 1, 3))
end

function HostModel.loud(self: Body, on: boolean)
	self.wave.Brightness = if on then 2 else 0
end

function HostModel.gold(self: Body, amount: number)
	self.rig:glow(amount)
end

function HostModel.destroy(self: Body)
	for _, off in self.off do
		off()
	end
	HostProps.destroy(self.props)
	if self.maw then
		self.maw:destroy()
	end
	self.rig:destroy()
	self.model:Destroy()
end

return HostModel
