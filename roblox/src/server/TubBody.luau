--!strict
-- Ванна: одно незакреплённое тело, которое ограничители ведут по линии Layout.rail. Владеет им сервер.
-- Стоять в ней нельзя, только сидеть: сиденье приварено, поэтому людей не сносит на ходу.
-- Рисует ванну клиент поверх Workspace.Tub.Body.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Build = require("@game/ReplicatedStorage/Shared/Build")
local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Types = require("@game/ReplicatedStorage/Shared/core/Types")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Seats = require("@game/ReplicatedStorage/Shared/Seats")

local Characters = require("./Characters")

local TubBody = {}

local T = Config.tub
local RAIL = Layout.rail
local LENGTH = Geo.railLength(RAIL)
local DRAFT = 1.2 -- на столько ванна сидит в воде
local SPAN = 4 -- нос и корма: по ним считаются поворот и наклон
local BOB = 0.12 -- лёгкая качка; заодно движок не усыпляет неподвижное тело
local SEAT_Y = 1.1
local RESEAT = 0.5

local body: Part
local block: Part -- пока ванна стоит в зале, её нельзя пройти насквозь
local align: AlignPosition
local turn: AlignOrientation
local seats: { Seat } = {}
local settled: { [Player]: boolean } = {} -- сидел в ванне в прошлом шаге
local lastTry: { [Player]: Seat } = {}
local nextTry: { [Player]: number } = {}

-- Точка на линии; до начала и после конца линия продолжается прямо.
local function railPoint(s: number): (number, number)
	local p = Geo.railAt(RAIL, math.clamp(s, 0, LENGTH))
	local over = s - math.clamp(s, 0, LENGTH)
	local fx, fz = Geo.forward(p.yaw)
	return p.x + fx * over, p.z + fz * over
end

local function bottomAt(x: number, z: number, water: Types.Water, now: number): number
	local floor = if z > Layout.door.z then Water.slip(z) else 0
	return math.max(floor, Water.at(water, now, x, z) - DRAFT)
end

-- Где середина тела ванны, проехавшей s.
function TubBody.pose(s: number, water: Types.Water, now: number): CFrame
	local ax, az = railPoint(s - SPAN)
	local bx, bz = railPoint(s + SPAN)
	local back = Vector3.new(ax, bottomAt(ax, az, water, now), az)
	local front = Vector3.new(bx, bottomAt(bx, bz, water, now), bz)
	return CFrame.lookAt((back + front) / 2, front) * CFrame.new(0, T.height / 2, 0)
end

local function own()
	if not body.Anchored then
		body:SetNetworkOwner(nil)
	end
end

local function makeSeat(i: number, model: Model): Seat
	local seat = Instance.new("Seat")
	seat.Name = `Seat{i}`
	seat.Size = Vector3.new(2, 0.4, 2)
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false -- садятся только по кнопке, а не задев сиденье
	seat.CanQuery = false
	seat.Massless = true
	seat.Disabled = true
	seat.CollisionGroup = Build.group.tub
	local x = if i % 2 == 1 then -2 else 2
	local z = if i <= 2 then -3 else 3
	local offset = CFrame.new(x, SEAT_Y - T.height / 2, z)
	seat.CFrame = body.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = body
	weld.Part1 = seat
	weld.C0 = offset
	weld.Parent = seat
	seat.Parent = model
	-- сел или встал — сборка тел другая, хозяина надо назначить снова
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		task.defer(own)
	end)
	return seat
end

function TubBody.start()
	local model = Instance.new("Model")
	model.Name = "Tub"
	body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(T.width, T.height, T.length)
	body.Anchored = true
	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = false
	body.Transparency = 1
	body.RootPriority = 127
	body.CollisionGroup = Build.group.tub
	body.CustomPhysicalProperties = PhysicalProperties.new(2, 0.3, 0)
	body.CFrame = TubBody.pose(0, { scale = 1 }, 0)
	body.Parent = model
	model.PrimaryPart = body

	local at = Instance.new("Attachment")
	at.Name = "Center"
	at.Parent = body
	align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = at
	align.ApplyAtCenterOfMass = true
	align.MaxForce = math.huge
	align.MaxVelocity = 40
	align.Responsiveness = 40
	align.Position = body.Position
	align.Parent = body
	turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = math.huge
	turn.Responsiveness = 30
	turn.CFrame = body.CFrame.Rotation
	turn.Parent = body

	for i = 1, T.seats do
		seats[i] = makeSeat(i, model)
	end
	block = Instance.new("Part")
	block.Name = "tub"
	block.Size = body.Size
	block.CFrame = body.CFrame
	block.Anchored = true
	block.CanTouch = false
	block.Transparency = 1
	block.CastShadow = false
	block.Parent = Workspace:WaitForChild("World"):WaitForChild("Solid")
	model.Parent = Workspace
end

-- Каждый кадр сервера: s уже досчитано до now. loud — ванна может плыть и сажать.
function TubBody.update(s: number, water: Types.Water, loud: boolean, now: number)
	local cf = TubBody.pose(s, water, now)
	local afloat = loud and (s > 0 or cf.Y > T.height / 2 + 0.05)
	for _, seat in seats do
		seat.Disabled = not loud
	end
	block.CanCollide = not loud
	block.CanQuery = not loud
	if afloat then
		if body.Anchored then
			body.Anchored = false
			own()
		end
		align.Position = cf.Position + Vector3.yAxis * BOB * math.sin(now * 2.2)
		turn.CFrame = cf.Rotation
	else
		body.Anchored = true
		if (body.Position - cf.Position).Magnitude > 0.01 then
			body.CFrame = cf
		end
		align.Position = cf.Position
		turn.CFrame = cf.Rotation
	end
end

local function seatOf(humanoid: Humanoid): Seat?
	for _, seat in seats do
		if seat.Occupant == humanoid then
			return seat
		end
	end
	return nil
end

local function stand(seat: Seat, humanoid: Humanoid)
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	humanoid.Sit = false
end

-- Своё место, а если только что вставал — любое свободное: покинутое сиденье секунды три не принимает того же человека.
local function pick(own: number, again: boolean, wanted: { [number]: Player }): Seat?
	if not again and not seats[own].Occupant then
		return seats[own]
	end
	for i, seat in seats do
		if not seat.Occupant and (i == own or not wanted[i]) and seat ~= lastTry[wanted[own]] then
			return seat
		end
	end
	return if seats[own].Occupant then nil else seats[own]
end

-- Приводит сиденья к снимку: wanted — кто на каком месте должен сидеть.
-- jumped зовётся, когда человек соскочил сам; false — вставать нельзя, сажаем обратно.
function TubBody.seat(wanted: { [number]: Player }, now: number, jumped: (Player) -> boolean)
	local sitting: { [Player]: boolean } = {}
	for i = 1, T.seats do
		local player = wanted[i]
		local who = if player then Characters.body(player) else nil
		if not who then
			continue
		end
		sitting[player] = true
		if seatOf(who.humanoid) then
			settled[player] = true
			lastTry[player] = nil
		elseif settled[player] and jumped(player) then
			sitting[player] = nil
		elseif now >= (nextTry[player] or 0) then
			local seat = pick(i, settled[player] or lastTry[player] ~= nil, wanted)
			if seat then
				nextTry[player] = now + RESEAT
				lastTry[player] = seat
				seat:Sit(who.humanoid)
			end
		end
	end
	for _, seat in seats do
		local humanoid = seat.Occupant
		local player = if humanoid then Players:GetPlayerFromCharacter(humanoid.Parent :: any) else nil
		if humanoid and not (player and sitting[player]) then
			stand(seat, humanoid)
		end
	end
	for player in nextTry do
		if not sitting[player] then
			local who = Characters.body(player)
			if not who or not Seats.sits(who.humanoid) then
				Characters.own(player, true)
				settled[player] = nil
				lastTry[player] = nil
				nextTry[player] = nil
			end
		end
	end
end

return TubBody
