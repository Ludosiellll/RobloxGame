--!strict
-- Порядок запуска: мир и свет, каналы, сохранение, игра. Клиент ждёт только каналы, поэтому дом должен появиться раньше них.

local Lighting = game:GetService("Lighting")

local Build = require("@game/ReplicatedStorage/Shared/Build")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Net = require("@game/ReplicatedStorage/Shared/Net")

local Data = require("./Data")
local Game = require("./Game")
local Placeholder = require("./Placeholder")

for name, value in Look.lighting do
	(Lighting :: any)[name] = value
end
local world, bare = Build.start()
if bare then
	Placeholder.start(world)
end
Net.start()
Data.start()
Game.start()
