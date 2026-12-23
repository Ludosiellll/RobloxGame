--!strict
-- Стол хозяина: чайник, чашка, перечница. Чашку и перечницу берут в руки, потом они сами возвращаются на стол.
-- И гонг, который качается от удара.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Burst = require("./Burst")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Hot = require("./Hot")
local ItemView = require("./ItemView")
local Items = require("./Items")
local Loose = require("./Loose")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx
-- Посуда, которую носят: где стоит, как называется её нынешнее место и откуда она туда едет.
type Ware = { group: Shapes.Group, home: CFrame, key: string, since: number, from: CFrame, at: CFrame }

local Tea = {}

local C = Look.color
local S = Layout.spots
local KETTLE = CFrame.new(S.kettle.x, S.kettle.y, S.kettle.z) * CFrame.Angles(0, 0.5, 0)
local CUP = CFrame.new(S.kettle.x + 2.4, S.kettle.y, S.kettle.z + 1.6) * CFrame.Angles(0, -0.6, 0)
local PEPPER = CFrame.new(S.pepper.x, S.pepper.y, S.pepper.z)
local GONG = Vector3.new(S.gong.x, 9, 3)

local FAR = 16 -- дальше посуда не летит через полдома, а просто оказывается на столе
local GUESS = 0.5 -- столько верим своему нажатию, пока сервер не ответил
local GRIND = 0.9

local kettle: Shapes.Group
local lid: Shapes.Group?
local fire: Shapes.Group
local cup: Ware
local mill: Ware
local gong: Loose.Swing?
local steamAt = 0
local grabbed = -100 -- нажал «взять чай»
local potted = -100 -- нажал «взять перечницу»
local ground = -100
local grinder = ""
local struck = -100

local function ware(id: string, home: CFrame, holder: Instance): Ware
	return { group = Items.new(id, holder), home = home, key = "", since = -100, from = home, at = home }
end

function Tea.start(ctx: Ctx)
	local store = ctx.store
	local holder = Instance.new("Model")
	holder.Name = "Table"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	kettle = Items.new("kettle", holder)
	Shapes.place(kettle, KETTLE)
	if not Shapes.source("kettle") then
		lid = Shapes.group("Lid", { Shapes.egg(1.5, 0.6, 1.5, 0, 0, 0, C.gold), Shapes.ball(0.45, 0, 0.35, 0, C.leather) }, holder)
	end
	fire = Shapes.group("Fire", {
		Shapes.glow(Shapes.rod(1.7, 0.2, 0, 0.12, 0, C.ember)),
	}, ctx.view)
	Shapes.place(fire, KETTLE)
	cup = ware("cup", CUP, holder)
	mill = ware("pepper", PEPPER, holder)

	store:onPress(function(action)
		if action == "tea" then
			grabbed = store.now()
		elseif action == "pot" then
			potted = store.now()
		elseif action == "pepper" then
			ground, grinder = store.now(), store.id
		elseif action == "gong" then
			struck = store.now()
		end
	end)
	store:onEvent("pepper", function(e)
		if tostring(e.id) ~= store.id then
			ground, grinder = store.now(), tostring(e.id)
		end
	end)
	store:onEvent("gong", function(e)
		-- свой удар уже показан в кадр нажатия
		if tostring(e.id) ~= store.id then
			struck = store.now()
		end
	end)
	store:onEvent("teaReady", function()
		Burst.spray("steam", 8, (KETTLE * CFrame.new(0, 2.4, -2.1)).Position, Vector3.new(0, 6, 0), 3)
	end)
end

-- lift: чашку руки держат ниже остального (Body.arms).
local function inHands(ctx: Ctx, id: string, tall: number, lift: number): CFrame?
	local root = ctx.store:root(id)
	return if root then ItemView.inHands(root, tall, lift) else nil
end

-- Поставить посуду на новое место прыжком. target nil — её не видно.
local function move(w: Ware, key: string, target: CFrame?, now: number)
	if key ~= w.key then
		local seen = w.key ~= "" and w.group.shown
		w.from = w.at
		w.since = if seen and target and (target.Position - w.at.Position).Magnitude < FAR then now else -100
		w.key = key
	end
	Shapes.show(w.group, target ~= nil)
	if not target then
		w.at = w.home
		return
	end
	local k = (now - w.since) / 0.3
	w.at = if k < 1 then w.from:Lerp(target, Ease.backOut(k)) + Vector3.yAxis * 1.4 * math.sin(math.pi * k) else target
	Shapes.place(w.group, w.at)
end

-- Свободен ли я взять со стола: своё нажатие видно сразу, но только если руки пусты.
local function mine(ctx: Ctx, since: number, now: number): boolean
	local me = ctx.store:me()
	return now - since < GUESS and me ~= nil and me.holds == nil
end

local function stepCup(ctx: Ctx, now: number)
	local tea = ctx.store.snapshot.tea
	local by = if tea.state == "held" then tostring(tea.by) elseif tea.state == "ready" and mine(ctx, grabbed, now) then ctx.store.id else nil
	if by then
		move(cup, `held:{by}`, inHands(ctx, by, Items.height.cup, -0.2), now)
	elseif tea.state == "ready" then
		move(cup, "ready", CUP, now)
	else
		-- дальше чашку в лапе рисует HostView
		local fresh = cup.key ~= "drinking" or now - cup.since < 0.35
		move(cup, tea.state, if tea.state == "drinking" and fresh and HostView.known() then HostView.hand() else nil, now)
	end
end

local function stepMill(ctx: Ctx, now: number)
	local pepper = ctx.store.snapshot.pepper
	local t = now - ground
	if t < GRIND then
		-- мелет ещё в руках, хотя по правилам перечница уже на столе
		local at = inHands(ctx, grinder, Items.height.pepper, 0)
		if at then
			local shake = CFrame.new(0, 0.3 * math.abs(Ease.ring(t, 18, 4)), -0.4) * CFrame.Angles(-0.5 * math.min(1, t * 6), 12 * Ease.smooth(t / GRIND), 0.16 * Ease.ring(t, 26, 3))
			move(mill, `held:{grinder}`, at * shake, now)
			return
		end
	end
	local by = if pepper.state == "held" then tostring(pepper.by) elseif mine(ctx, potted, now) then ctx.store.id else nil
	if by then
		move(mill, `held:{by}`, inHands(ctx, by, Items.height.pepper, 0), now)
	else
		move(mill, "table", PEPPER, now)
	end
end

function Tea.step(ctx: Ctx, _dt: number)
	local snapshot = ctx.store.snapshot
	local now = ctx.store.now()
	local tea = snapshot.tea
	local quiet = snapshot.run.phase == "quiet"

	-- крышка подпрыгивает всё чаще, пока чайник закипает
	local left = if tea.state == "brewing" and tea.at then tea.at - now else 100
	local heat = if not quiet then 0 elseif tea.state == "ready" then 1 else math.clamp(1 - left / 6, 0, 1) * 0.6
	local rattle = heat * 0.16 * math.abs(math.sin(now * 23)) + heat * 0.1 * math.abs(math.sin(now * 37))
	if lid then
		Shapes.place(lid, KETTLE * CFrame.new(0, 2.42 + rattle, 0) * CFrame.Angles(rattle * 0.8, 0, 0))
	else
		Shapes.place(kettle, KETTLE * CFrame.new(0, rattle * 0.5, 0) * CFrame.Angles(rattle * 0.2, 0, 0))
	end
	Shapes.show(fire, quiet)
	if heat > 0.2 and now >= steamAt then
		steamAt = now + 0.12 / heat
		Burst.spray("steam", 1, (KETTLE * CFrame.new(0, 2.4, -2.1)).Position, KETTLE.LookVector * 4 * heat + Vector3.new(0, 4, 0), 1.2)
	end
	stepCup(ctx, now)

	stepMill(ctx, now)

	if not gong and workspace:FindFirstChild("World") then
		gong = Loose.find(GONG, function(at)
			return math.abs(at.Z - GONG.Z) < 0.7 and math.abs(at.X - GONG.X) < 2.8 and at.Y > 3 and at.Y < 9
		end, "gong-disc")
	end
	if gong then
		Loose.turn(gong, 0.5 * Ease.ring(now - struck, 7, 1.1) + 0.05 * Ease.ring(now - struck, 70, 3))
	end

	local offer = ctx.store.offer
	local action = if offer then offer.action else ""
	Hot.set(cup.group, action == "tea")
	Hot.set(mill.group, action == "pot")
end

-- Для проверок и звука: где сейчас чашка ("cup") и перечница ("pepper"). nil — не видно.
function Tea.at(id: string): CFrame?
	local w = if id == "cup" then cup else mill
	return if w and w.group.shown then w.at else nil
end

return Tea
