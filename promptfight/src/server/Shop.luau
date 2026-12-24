--!strict
-- Подписки, пропуска и токены. Что куплено, спрашиваем у Roblox и держим в памяти.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Config = require("@game/ReplicatedStorage/Shared/Config")
local Data = require("./Data")

local Shop = {}
Shop.onChange = function(_player: Player) end

local owns: { [Player]: { [string]: boolean } } = {}
local byKey: { [string]: Config.Item } = {}
for _, item in Config.shop do
	byKey[item.key] = item
end

local function real(item: Config.Item): boolean
	return item.id ~= 0 and item.id ~= ""
end

local function ask(player: Player, item: Config.Item): boolean
	local ok, has = pcall(function(): boolean
		if item.kind == "sub" then
			return (MarketplaceService:GetUserSubscriptionStatusAsync(player, item.id) :: any).IsSubscribed == true
		end
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.id)
	end)
	return ok and has == true
end

function Shop.load(player: Player)
	local mine = {}
	owns[player] = mine
	for key, item in byKey do
		if item.kind ~= "product" and real(item) and ask(player, item) then
			mine[key] = true
		end
	end
end
function Shop.forget(player: Player)
	owns[player] = nil
end

function Shop.has(player: Player, key: string): boolean
	local mine = owns[player]
	if not mine then
		return false
	end
	return mine[key] == true or mine.ultra == true and (key == "plus" or key == "skins")
end
function Shop.list(player: Player): { [string]: boolean }
	local out = {}
	for key in byKey do
		if Shop.has(player, key) then
			out[key] = true
		end
	end
	return out
end

-- Свой сервер подписчика «Ультра»: предел слов снят для всех, кто на нём.
function Shop.free(): boolean
	if game.PrivateServerId == "" or game.PrivateServerOwnerId == 0 then
		return false
	end
	local owner = Players:GetPlayerByUserId(game.PrivateServerOwnerId)
	return owner ~= nil and Shop.has(owner, "ultra")
end

function Shop.buy(player: Player, key: string)
	local item = byKey[key]
	if not item or not real(item) or Shop.has(player, key) then
		return
	end
	if item.kind == "sub" then
		MarketplaceService:PromptSubscriptionPurchase(player, item.id)
	elseif item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.id)
	else
		MarketplaceService:PromptProductPurchase(player, item.id)
	end
end

local function grant(player: Player, key: string)
	if owns[player] then
		owns[player][key] = true
		Shop.onChange(player)
	end
end

function Shop.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: any, id: number, bought: boolean)
		for key, item in byKey do
			if bought and item.kind == "pass" and item.id == id then
				grant(player, key)
			end
		end
	end)
	-- подписку мог и продлить, и бросить: состояние спрашиваем заново
	Players.UserSubscriptionStatusChanged:Connect(function(player: Player, id: string)
		for key, item in byKey do
			if item.kind == "sub" and item.id == id and owns[player] then
				owns[player][key] = ask(player, item) or nil
				Shop.onChange(player)
			end
		end
	end)
	-- Токены отдаём один раз и подтверждаем, только когда они записаны.
	MarketplaceService.ProcessReceipt = function(receipt: any): Enum.ProductPurchaseDecision
		local later = Enum.ProductPurchaseDecision.NotProcessedYet
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local profile = if player then Data.get(player) else nil
		if not player or not profile or not Data.safe(player) then
			return later
		end
		local id = tostring(receipt.PurchaseId)
		if not table.find(profile.receipts, id) then
			local tokens = 0
			for _, item in Config.shop do
				if item.kind == "product" and item.id == receipt.ProductId then
					tokens = item.tokens or 0
				end
			end
			if tokens == 0 then
				return later
			end
			profile.coins += tokens
			table.insert(profile.receipts, id)
			while #profile.receipts > 40 do
				table.remove(profile.receipts, 1)
			end
			Data.touch(player)
			Shop.onChange(player)
		end
		return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else later
	end
end

return Shop
