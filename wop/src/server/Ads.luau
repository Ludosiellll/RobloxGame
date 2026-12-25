--!strict
-- Реклама за награду, одно место: ещё четверть того, что база накопила без хозяина. Раз в сутки, силы в бою не даёт.
-- Больше нельзя: ежедневный зритель не должен идти быстрее чем на 15 % — считает tests/Economy.spec.
-- Награда — товар bank2: его выдаёт магазин по чеку, рекламному или обычному. Нет номера в data/Ids — предложения нет.
-- Условия Roblox: create.roblox.com/docs/production/promotion/rewarded-video-ads
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")

local Actions = require("./Actions")
local Base = require("./Base")
local Log = require("./Log")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

local Ads = {}
Ads.SHARE = 0.25
Ads.LEAST, Ads.AWAY = 20, 30 -- ради мелочи и после короткой отлучки не предлагаем: токенов и минут
local KEY = "bank2"
local open: { [Player]: number } = {} -- сколько токенов добавит
local watching: { [Player]: boolean } = {}

local function today(): number
	return Economy.day(workspace:GetServerTimeNow())
end

local function watch(c: Actions.Ctx)
	local player, id = c.player, Goods.id(KEY)
	if not id or not open[player] or watching[player] or c.seat.busy then
		return
	end
	watching[player] = true
	local ok, result = pcall(function(): any
		local AdService = game:GetService("AdService") :: any
		return AdService:ShowRewardedVideoAdAsync(player, AdService:CreateAdRewardFromDevProductId(id))
	end)
	if Seat.of(player) ~= c.seat then
		return
	end
	watching[player] = nil
	local seen = ok and result == Enum.ShowAdResult.ShowCompleted
	Log.event(player, if seen then "ad_seen" else "ad_failed")
	if not seen then
		Seat.toast(player, "Ролик не досмотрен: прибавки не будет")
	end
end

function Ads.start()
	Actions.on("ad", watch)
	-- Пишет только в p: зовёт магазин. Предложение уже закрылось, а чек пришёл — отдаём последнее обещанное или четверть полной копилки.
	Shop.on(KEY, function(player, p)
		local n = tonumber(p.more.ad) or 0
		Base.give(player, if n > 0 then n else math.max(Ads.LEAST, math.floor(Base.sum(player).cap * Ads.SHARE)), KEY)
		p.more.ad, p.more.adDay = nil, today()
		open[player] = nil
	end)
	Shop.gate(KEY, function(player)
		return open[player] ~= nil
	end)
	Seat.view(function(player, _, me)
		me.ad = if open[player] then { tokens = open[player] } else nil
	end)
end

function Ads.join(player: Player, _seat: Seat.Seat, p: Store.Profile)
	local got, minutes = Base.away(player)
	local n = math.floor(got * Ads.SHARE * Base.mult(player, p))
	if Goods.id(KEY) and n >= Ads.LEAST and minutes >= Ads.AWAY and p.more.adDay ~= today() then
		p.more.ad, open[player] = n, n
	end
end
function Ads.leave(player: Player)
	open[player], watching[player] = nil, nil
end

return Ads
