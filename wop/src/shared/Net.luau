--!strict
-- Каналы между сервером и клиентами. Что по ним ходит — docs/CONTRACT.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Name = "Do" | "Me" | "World" | "Match" | "Tell"
local Net = {}
local NAMES: { Name } = { "Do", "Me", "World", "Match", "Tell" }

function Net.start()
	local folder = Instance.new("Folder")
	folder.Name = "Net"
	for _, name in NAMES do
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
