--!strict
-- Каналы между сервером и клиентами.
--   Do      клиент → сервер: действие и его данные
--   Me      сервер → клиент: сохранение игрока и то, чем он занят
--   Table   сервер → все: кто за каким ноутбуком и что на большой арене
--   Fight   сервер → все: начало боя, дополнение к промпту, конец
--   Tell    сервер → клиент: короткая весть или итог
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Name = "Do" | "Me" | "Table" | "Fight" | "Tell"
local Net = {}

function Net.start()
	local folder = Instance.new("Folder")
	folder.Name = "Net"
	for _, name in { "Do", "Me", "Table", "Fight", "Tell" } do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Net.get(name: Name): RemoteEvent
	return ReplicatedStorage:WaitForChild("Net"):WaitForChild(name) :: RemoteEvent
end

return Net
