--!strict
-- Вид игрока на время сеанса: по нему рисуется боец «я». Ждать его никто не ждёт: не пришёл — боец обычный человек.
-- Берём только цвета тела: у волос и одежды в HumanoidDescription номера моделей, а чужие модели не грузим.
local Look = require("@game/ReplicatedStorage/Shared/core/Avatar")
local Players = game:GetService("Players")
local Seat = require("./Seat")

local Avatar = {}
Avatar.TRIES, Avatar.PAUSE = 3, 5
local looks: { [Player]: Look.Look } = {}
local TOP = { Enum.AccessoryType.TShirt, Enum.AccessoryType.Shirt, Enum.AccessoryType.Jacket, Enum.AccessoryType.Sweater, Enum.AccessoryType.DressSkirt }
local LEGS = { Enum.AccessoryType.Pants, Enum.AccessoryType.Shorts, Enum.AccessoryType.DressSkirt }

function Avatar.of(player: Player): Look.Look?
	return looks[player]
end

local function read(d: HumanoidDescription): Look.Look?
	local worn = {}
	for _, a in d:GetAccessories(true) :: { any } do
		worn[a.AccessoryType] = true
	end
	local function any(list: { Enum.AccessoryType }): boolean
		for _, kind in list do
			if worn[kind] then
				return true
			end
		end
		return false
	end
	local function hex(c: Color3): string
		return "#" .. c:ToHex()
	end
	local skin = hex(d.HeadColor)
	local shirt, pants = hex(d.TorsoColor), hex(d.LeftLegColor)
	return Look.clean({
		skin = skin,
		style = if d.HairAccessory == "" and not worn[Enum.AccessoryType.Hair] then "bald" else nil,
		-- одежды нет, а тело другого цвета: так рисуют футболку и штаны
		shirt = if d.Shirt == 0 and d.GraphicTShirt == 0 and shirt ~= skin and not any(TOP) then shirt else nil,
		pants = if d.Pants == 0 and pants ~= skin and not any(LEGS) then pants else nil,
	})
end

function Avatar.start()
	Seat.view(function(player, _, me)
		me.avatar = looks[player] -- свой альбом
	end)
end
function Avatar.join(player: Player)
	task.spawn(function()
		for try = 1, Avatar.TRIES do
			local ok, look = pcall(function()
				return read(Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId))
			end)
			if player.Parent ~= Players then
				return
			elseif ok then
				looks[player] = look
				Seat.me(player)
				return
			end
			task.wait(Avatar.PAUSE * try)
			if player.Parent ~= Players then
				return
			end
		end
	end)
end
function Avatar.leave(player: Player)
	looks[player] = nil
end

return Avatar
