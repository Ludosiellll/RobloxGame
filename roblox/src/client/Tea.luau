--!strict
-- Стол хозяина: чайник, чашка, перечница. И гонг, который качается от удара.

local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Burst = require("./Burst")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Hot = require("./Hot")
local Loose = require("./Loose")
local Shapes = require("./Shapes")
local Store = require("./Store")

type Ctx = Store.Ctx

local Tea = {}

local C = Look.color
local box, egg, ball, rod = Shapes.box, Shapes.egg, Shapes.ball, Shapes.rod
local S = Layout.spots
local KETTLE = CFrame.new(S.kettle.x, S.kettle.y, S.kettle.z) * CFrame.Angles(0, 0.5, 0)
local CUP = CFrame.new(S.kettle.x + 2.4, S.kettle.y, S.kettle.z + 1.6) * CFrame.Angles(0, -0.6, 0)
local PEPPER = CFrame.new(S.pepper.x, S.pepper.y, S.pepper.z)
local GONG = Vector3.new(S.gong.x, 9, 3)

local kettle: Shapes.Group
local lid: Shapes.Group
local fire: Shapes.Group
local cup: Shapes.Group
local mill: Shapes.Group
local gong: Loose.Swing?
local steamAt = 0
local cupAt = CUP
local cupFrom = CUP
local cupSince = -100
local cupKey = ""
local grabbed = -100 -- своё нажатие «взять чай», пока сервер не ответил
local ground = -100
local struck = -100

function Tea.start(ctx: Ctx)
	local store = ctx.store
	local holder = Instance.new("Model")
	holder.Name = "Table"
	holder.Parent = ctx.view
	Shapes.outline(holder, C.ink)
	kettle = Shapes.group("Kettle", {
		rod(2, 0.3, 0, 0.35, 0, C.leather),
		egg(2.7, 2.1, 2.7, 0, 1.4, 0, C.teal),
		rod(2.4, 0.2, 0, 1.2, 0, C.gold),
		rod(0.5, 1.7, 0, 1.75, -1.5, C.gold, -52, 0, 0),
		box(0.3, 0.3, 2, 0, 3.2, 0.1, C.leather),
		rod(0.22, 1.1, 0, 2.7, -0.8, C.gold),
		rod(0.22, 1.1, 0, 2.7, 1, C.gold),
	}, holder)
	Shapes.place(kettle, KETTLE)
	lid = Shapes.group("Lid", { egg(1.5, 0.6, 1.5, 0, 0, 0, C.gold), ball(0.45, 0, 0.35, 0, C.leather) }, holder)
	fire = Shapes.group("Fire", {
		Shapes.glow(rod(1.7, 0.2, 0, 0.12, 0, C.ember)),
	}, ctx.view)
	Shapes.place(fire, KETTLE)
	cup = Shapes.group("Cup", {
		rod(2.2, 0.18, 0, 0.09, 0, C.teal),
		rod(1.5, 1.3, 0, 0.8, 0, C.rope),
		rod(1.25, 0.1, 0, 1.44, 0, C.ochreDark),
		box(0.25, 0.75, 0.8, 0, 0.8, 0.9, C.rope),
		rod(1.56, 0.25, 0, 0.75, 0, C.gold),
	}, holder)
	mill = Shapes.group("Pepper", {
		rod(1.3, 0.6, 0, 0.3, 0, C.leather),
		rod(0.9, 1.4, 0, 1.2, 0, C.plank),
		egg(1.4, 1.1, 1.4, 0, 2.2, 0, C.plankDark),
		ball(0.55, 0, 2.95, 0, C.gold),
		box(1.7, 0.22, 0.3, 0.7, 2.85, 0, C.gold),
	}, holder)
	Shapes.place(mill, PEPPER)

	store:onPress(function(action)
		if action == "tea" then
			grabbed = store.now()
		elseif action == "pepper" then
			ground = store.now()
		elseif action == "gong" then
			struck = store.now()
		end
	end)
	store:onEvent("pepper", function(e)
		if tostring(e.id) ~= store.id then
			ground = store.now()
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

local function inHands(ctx: Ctx, id: string): CFrame?
	local root = ctx.store:root(id)
	return if root then root.CFrame * CFrame.new(0, 0, -1.7) else nil
end

local function stepCup(ctx: Ctx, now: number)
	local tea = ctx.store.snapshot.tea
	local me = ctx.store:me()
	local mine = tea.state == "ready" and now - grabbed < 0.5 and me ~= nil and me.holds == nil
	local by = if tea.state == "held" then tostring(tea.by) elseif mine then ctx.store.id else nil
	local key = if by then `held:{by}` else tea.state
	if key ~= cupKey then
		cupFrom = cupAt
		cupSince = now
		cupKey = key
	end
	local t = now - cupSince
	local target: CFrame? = nil
	if by then
		target = inHands(ctx, by)
	elseif tea.state == "ready" then
		target = CUP
	elseif tea.state == "drinking" and t < 0.35 and HostView.known() then
		target = HostView.hand() -- дальше чашку в лапе рисует HostView
	end
	Shapes.show(cup, target ~= nil)
	if target then
		local k = math.clamp(t / 0.3, 0, 1)
		cupAt = if k < 1 then cupFrom:Lerp(target, Ease.backOut(k)) + Vector3.yAxis * 1.4 * math.sin(math.pi * k) else target
		Shapes.place(cup, cupAt)
	else
		cupAt = CUP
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
	Shapes.place(lid, KETTLE * CFrame.new(0, 2.42 + rattle, 0) * CFrame.Angles(rattle * 0.8, 0, 0))
	Shapes.show(fire, quiet)
	if heat > 0.2 and now >= steamAt then
		steamAt = now + 0.12 / heat
		Burst.spray("steam", 1, (KETTLE * CFrame.new(0, 2.4, -2.1)).Position, KETTLE.LookVector * 4 * heat + Vector3.new(0, 4, 0), 1.2)
	end
	stepCup(ctx, now)

	local t = now - ground
	if t < 1.2 then
		local hop = 0.35 * math.abs(Ease.ring(t, 18, 5))
		Shapes.place(mill, PEPPER * CFrame.new(0, hop, 0) * CFrame.Angles(0, 14 * Ease.smooth(t / 0.9), 0.16 * Ease.ring(t, 26, 4)))
	end

	if not gong and workspace:FindFirstChild("World") then
		gong = Loose.find(GONG, function(at)
			return math.abs(at.Z - GONG.Z) < 0.7 and math.abs(at.X - GONG.X) < 2.8 and at.Y > 3 and at.Y < 9
		end)
	end
	if gong then
		Loose.turn(gong, 0.5 * Ease.ring(now - struck, 7, 1.1) + 0.05 * Ease.ring(now - struck, 70, 3))
	end

	local offer = ctx.store.offer
	local action = if offer then offer.action else ""
	Hot.set(cup, action == "tea")
	Hot.set(mill, action == "pepper")
end

return Tea
