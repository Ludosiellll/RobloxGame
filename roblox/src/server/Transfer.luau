--!strict
-- Единственное место, где сервер двигает персонажа: вход, глоток, чих, икота, падение.
-- Персонажем владеет клиент игрока. На время переноса забираем его себе, иначе запоздавшие посылки клиента
-- вернут его назад, а скорость падения останется; потом отдаём, проверяем, что он на месте, и повторяем.

local Workspace = game:GetService("Workspace")

local Seats = require("@game/ReplicatedStorage/Shared/Seats")
local Characters = require("./Characters")

local Transfer = {}

Transfer.fade = 0.25 -- за столько экран игрока темнеет (клиент, Mood)

local UNSEAT = 0.5
local TRIES = 5
local LOADS = 4 -- столько раз пробуем загрузить персонажа
local CHECK = 0.1
local NEAR = 6
local FREE = 2.5 -- сколько после переноса не проверять скорость: сюда входит полёт из пасти на клиенте

local latest: { [Player]: number } = {}

function Transfer.forget(player: Player)
	latest[player] = nil
end

-- Кресло приварено к ванне: пока шов цел, вместе с человеком уехала бы и ванна.
local function unseat(humanoid: Humanoid)
	local weld = Seats.weld(humanoid)
	if not weld then
		return
	end
	weld:Destroy()
	humanoid.Sit = false
	local deadline = os.clock() + UNSEAT
	while Seats.sits(humanoid) and os.clock() < deadline do
		task.wait()
	end
end

local function near(player: Player, target: Vector3): boolean
	local body = Characters.body(player)
	return body ~= nil and (body.root.Position - target).Magnitude < NEAR
end

-- Ставит ступни игрока в точку. Ждёт; если за это время пришёл новый перенос, старый прекращается.
-- fade — дать экрану потемнеть. Ответ: на месте ли игрок.
function Transfer.go(player: Player, feet: Vector3, yaw: number, fade: boolean): boolean
	local ticket = (latest[player] or 0) + 1
	latest[player] = ticket
	local function current(): boolean
		return latest[player] == ticket and player.Parent ~= nil
	end
	local started = os.clock()

	local loads = 0
	while not Characters.body(player) and current() and loads < LOADS do
		loads += 1
		if not Characters.load(player) then
			task.wait(1)
		end
	end
	local body = Characters.body(player)
	if not body or not current() then
		return false
	end
	unseat(body.humanoid)
	if fade then
		task.wait(math.max(0, Transfer.fade - (os.clock() - started)))
	end
	for _ = 1, TRIES do
		body = Characters.body(player)
		if not body or not current() then
			return false
		end
		local root = body.root
		local target = feet + Vector3.yAxis * Characters.lift(body)
		Characters.allow(player, Workspace:GetServerTimeNow(), FREE)
		root.Anchored = false
		Characters.own(player, false)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = CFrame.new(target) * CFrame.Angles(0, yaw, 0)
		task.wait(CHECK)
		Characters.own(player, true)
		task.wait(CHECK)
		if near(player, target) then
			return true
		end
	end
	return false
end

return Transfer
