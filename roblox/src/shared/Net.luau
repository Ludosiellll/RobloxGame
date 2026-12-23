--!strict
-- Каналы между сервером и клиентами: папка ReplicatedStorage.Net. Создаёт сервер, клиент ждёт.
--   State   сервер → клиент: изменившиеся разделы снимка, раздел целиком.
--           false вместо раздела значит «его больше нет»: nil по сети не передать.
--   Events  сервер → клиент: список событий { { k = ..., at = ..., ... } }
--   Pose    сервер → клиент, без гарантии доставки: buffer из core/Codec
--   Press   клиент → сервер: action, arg
--   Profile сервер → клиент: монеты, полка, уровень (см. server/Data)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type Name = "State" | "Events" | "Pose" | "Press" | "Profile"

local Net = {}

local FOLDER = "Net"
local CLASS: { [string]: string } = {
	State = "RemoteEvent",
	Events = "RemoteEvent",
	Pose = "UnreliableRemoteEvent",
	Press = "RemoteEvent",
	Profile = "RemoteEvent",
}

-- Сервер: создать всё сразу, пока никто не вошёл.
function Net.start()
	assert(RunService:IsServer(), "Net.start is server-only")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for name, class in CLASS do
		local remote = Instance.new(class :: any) :: Instance
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

-- Pose — UnreliableRemoteEvent, но события и методы у него те же, поэтому тип один на всех.
function Net.get(name: Name): RemoteEvent
	assert(CLASS[name], "unknown remote")
	local folder = ReplicatedStorage:WaitForChild(FOLDER)
	return folder:WaitForChild(name) :: any
end

return Net
