--!strict
-- Пропуска, подписка и товары. Что куплено навсегда, спрашиваем у Roblox; разовое выдаём ровно один раз и вместе с записью.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local Actions = require("./Actions")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Seat = require("./Seat")
local Store = require("./Store")

local Shop = {}
local owns: { [Player]: { [string]: boolean } } = {}
local known: { [Player]: { [string]: boolean } } = {} -- на что Roblox уже ответил
local strict: { [Player]: boolean } = {}
local lates: { (player: Player, key: string) -> () } = {}
local prices: { [string]: number } = {}
local closed: { [string]: boolean } = {} -- снято с продажи на сайте
local grants: { [string]: (player: Player, p: Store.Profile, item: Goods.Item) -> () } = {}

-- Кто выдаёт товар: пишет только в p, ничего не ждёт. Запись сделает магазин.
function Shop.on(key: string, fn: (player: Player, p: Store.Profile, item: Goods.Item) -> ())
	grants[key] = fn
end

function Shop.has(player: Player, key: string): boolean
	local mine = owns[player]
	return mine ~= nil and mine[key] == true
end

-- Ответил ли Roblox, есть ли пропуск. Пока нет, ничего за его отсутствие не отнимаем.
function Shop.knows(player: Player, key: string): boolean
	local mine = known[player]
	return Goods.id(key) == nil or mine ~= nil and mine[key] == true
end
-- Пропуск нашёлся уже после входа: наверстать то, что при входе посчитали без него.
function Shop.late(fn: (player: Player, key: string) -> ())
	table.insert(lates, fn)
end

-- Потратить купленное из запаса: «Снова на босса», «Дождь»… false — нет в запасе.
function Shop.take(player: Player, key: string): boolean
	local p = Store.get(player)
	if not p or (p.credits[key] or 0) < 1 then
		return false
	end
	p.credits[key] = if p.credits[key] > 1 then p.credits[key] - 1 else nil :: any
	Seat.me(player)
	return true
end

-- Нельзя ли этому игроку случайное, купленное за деньги. Roblox не ответил — считаем, что нельзя.
function Shop.strict(player: Player): boolean
	return strict[player] ~= false
end

-- На частном сервере подписчика нет предела слов.
function Shop.free(): boolean
	if game.PrivateServerId == "" or game.PrivateServerOwnerId == 0 then
		return false
	end
	local owner = Players:GetPlayerByUserId(game.PrivateServerOwnerId)
	return owner ~= nil and Shop.has(owner, "plus")
end

-- nil — Roblox не ответил
local function ask(player: Player, item: Goods.Item): boolean?
	local id = Goods.id(item.key)
	local ok, has = pcall(function(): boolean
		if item.kind == "sub" then
			return (MarketplaceService:GetUserSubscriptionStatusAsync(player, id) :: any).IsSubscribed == true
		end
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return if ok then has == true else nil
end
-- пропуск могли купить на сайте: золото надеваем само, пока человек не выбрал другое
local function wear(player: Player, p: Store.Profile)
	if Shop.has(player, "gold") then
		p.looks.base, p.looks.name = p.looks.base or "gold", p.looks.name or "gold"
	end
end

local joined: { [Player]: boolean } = {}
function Shop.load(player: Player)
	local mine, sure = {}, {}
	owns[player], known[player] = mine, sure
	local waiting = 0
	for _, item in Goods.list do
		if item.kind ~= "product" and Goods.id(item.key) then
			waiting += 1
			task.spawn(function()
				local has, pause = ask(player, item), 1
				while has == nil and owns[player] == mine do -- одна ошибка сети — не «не куплено»: спрашиваем, пока не ответит
					task.wait(pause)
					pause = math.min(30, pause * 2)
					has = ask(player, item)
				end
				waiting -= 1
				if owns[player] ~= mine then
					return
				end
				sure[item.key] = true
				if has and not mine[item.key] then
					mine[item.key] = true
					local p = Store.get(player)
					if joined[player] and p then
						wear(player, p)
						for _, fn in lates do
							fn(player, item.key)
						end
						Seat.me(player)
					end
				end
			end)
		end
	end
	waiting += 1
	task.spawn(function()
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if owns[player] == mine then
			strict[player] = not (ok and type(info) == "table" and (info :: any).ArePaidRandomItemsRestricted == false)
		end
		waiting -= 1
	end)
	-- Roblox молчит — не держим человека на пороге, ответ дойдёт позже
	local till = os.clock() + 6
	while waiting > 0 and os.clock() < till do
		task.wait(0.1)
	end
	if waiting > 0 then
		task.spawn(function()
			while waiting > 0 do
				task.wait(0.5)
			end
			Seat.me(player)
		end)
	end
end
function Shop.join(player: Player, _seat: Seat.Seat, p: Store.Profile)
	joined[player] = true
	wear(player, p)
end
function Shop.leave(player: Player)
	owns[player], known[player], strict[player], joined[player] = nil, nil, nil, nil
end

-- Товар, который продаётся не всегда: fn решает, есть ли он сейчас.
local gates: { [string]: (Player) -> boolean } = {}
function Shop.gate(key: string, fn: (Player) -> boolean)
	gates[key] = fn
end

-- Можно ли показать и продать этому игроку прямо сейчас. «Доучить» — только пока учится: тогда три карточки, что придут следом, уже видны (Me.next).
local function sells(player: Player, p: Store.Profile, item: Goods.Item): boolean
	local gate = gates[item.key]
	return (not gate or gate(player)) and Goods.id(item.key) ~= nil and not closed[item.key] and not (item.once and p.got[item.key]) and not (item.skip and not p.train)
end
-- nil — сейчас не продаётся
function Shop.price(player: Player, p: Store.Profile, key: string): number?
	local item = Goods.by[key]
	return if sells(player, p, item) then prices[key] or item.price else nil
end

local function prompt(player: Player, item: Goods.Item)
	local id = Goods.id(item.key)
	pcall(function()
		if item.kind == "sub" then
			MarketplaceService:PromptSubscriptionPurchase(player, id)
		elseif item.kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			MarketplaceService:PromptProductPurchase(player, id)
		end
	end)
end

local function granted(player: Player, key: string)
	local mine, p = owns[player], Store.get(player)
	if not mine or mine[key] then
		return
	end
	mine[key], known[player][key] = true, true
	if key == "gold" and p then -- сразу видно, за что заплатил
		p.looks.base, p.looks.name = "gold", "gold"
	end
	Seat.tell(player, "reward", { kind = "shop", key = key })
	Seat.me(player)
end

local later, done = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
-- Чек приходит снова и снова, пока не ответим done. Номер чека лежит в той же записи, что и товар: вместе записались или вместе нет.
-- Невыданный чек Roblox присылает при входе, раньше, чем загрузилась запись, и второй раз спросит нескоро: ждём готовности.
local function receipt(r: any): Enum.ProductPurchaseDecision
	local till = os.clock() + 8
	local player, seat = nil :: Player?, nil :: Seat.Seat?
	repeat
		player = Players:GetPlayerByUserId(r.PlayerId)
		seat = if player then Seat.of(player) else nil
		if not player or seat and seat.ready then
			break
		end
		task.wait(0.1)
	until os.clock() > till
	local p = if player then Store.get(player) else nil
	if not player or not p or not seat or not seat.ready or not Store.safe(player) then
		return later
	end
	local id = tostring(r.PurchaseId)
	if not table.find(p.receipts, id) then
		local item: Goods.Item? = nil
		for _, x in Goods.list do
			if x.kind == "product" and Goods.id(x.key) == r.ProductId then
				item = x
			end
		end
		if not item then
			return later
		end
		local fn = grants[item.key]
		if item.credit then
			p.credits[item.key] = (p.credits[item.key] or 0) + 1
		elseif not fn then
			warn(`[Магазин] некому выдать {item.key}`)
			return later
		end
		if fn then
			fn(player, p, item) -- не ждёт, поэтому второй такой же чек сюда вклиниться не может
		end
		table.insert(p.receipts, id)
		while #p.receipts > 100 do
			table.remove(p.receipts, 1)
		end
		Seat.tell(player, "reward", { kind = "shop", key = item.key })
		Seat.me(player)
	end
	return if Store.save(player) then done else later
end

local function fetchPrices()
	for _, item in Goods.list do
		local id = Goods.id(item.key)
		if id then
			local ok, info: any = pcall(function(): any
				if item.kind == "sub" then
					return MarketplaceService:GetSubscriptionProductInfoAsync(id)
				end
				return MarketplaceService:GetProductInfoAsync(id, if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and type(info) == "table" then
				prices[item.key] = if type(info.PriceInRobux) == "number" then info.PriceInRobux else prices[item.key]
				closed[item.key] = info.IsForSale == false or nil :: any
			end
		end
	end
	for _, s in Seat.list() do
		Seat.me(s.player)
	end
end

function Shop.start()
	Actions.on("shop", function(c, key)
		local item = if type(key) == "string" then Goods.by[key] else nil
		if item and sells(c.player, c.p, item) and not Shop.has(c.player, item.key) then
			prompt(c.player, item)
		end
	end)
	-- Облик: свой, купленный или заслуженный. fav — какой приказ сильнее у слов с двумя звёздами.
	Actions.on("look", function(c, kind, key)
		if kind == "fav" and (key == "hit" or key == "guard" or key == "dodge") then
			c.p.looks.fav = key
			Seat.me(c.player)
			return
		end
		for _, look in Goods.looks do
			if look.kind == kind and look.key == key then
				if (not look.need or Shop.has(c.player, look.need)) and (not look.earn or c.p.got[look.earn]) then
					c.p.looks[look.kind] = look.key
					Seat.me(c.player)
				end
				return
			end
		end
	end)
	Seat.view(function(player, p, me)
		me.owns, me.goods = {}, {}
		for _, item in Goods.list do
			if Shop.has(player, item.key) then
				me.owns[item.key] = true
			end
			if sells(player, p, item) then
				me.goods[item.key] = { price = prices[item.key] or item.price }
			end
		end
		for key in p.got do
			me.owns[key] = true
		end
		me.strict = Shop.strict(player)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: any, id: number, bought: boolean)
		for _, item in Goods.list do
			if bought and item.kind == "pass" and Goods.id(item.key) == id then
				granted(player, item.key)
			end
		end
	end)
	-- подписку мог и продлить, и бросить: спрашиваем заново
	Players.UserSubscriptionStatusChanged:Connect(function(player: Player, id: string)
		local plus = Goods.by.plus
		local mine = owns[player]
		if mine and Goods.id("plus") == id then
			local has = ask(player, plus)
			if has then
				granted(player, "plus")
			elseif has == false then
				mine.plus = nil
				Seat.me(player)
			end
		end
	end)
	MarketplaceService.ProcessReceipt = receipt
	task.spawn(function()
		while true do
			fetchPrices()
			task.wait(600)
		end
	end)
end

return Shop
