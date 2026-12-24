--!strict
-- Запуск сервера.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Data = require("./Data")
local Desk = require("./Desk")
local Duel = require("./Duel")
local Fights = require("./Fights")
local Game = require("./Game")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Shop = require("./Shop")
local World = require("./World")

World.build()
Net.start()
Data.start()
Shop.start()
Game.start()

Players.PlayerAdded:Connect(Game.join)
Players.PlayerRemoving:Connect(Game.leave)
for _, player in Players:GetPlayers() do
	task.spawn(Game.join, player)
end

RunService.Heartbeat:Connect(function()
	Fights.step()
	Duel.step()
	Desk.step()
end)
