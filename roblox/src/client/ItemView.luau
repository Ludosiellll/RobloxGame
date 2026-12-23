--!strict
-- Где сейчас каждая вещь: на месте, в руках, на полу, на воде, в ванне, у моржа. Переезды — короткие прыжки по дуге.
-- На своё нажатие вещь отвечает в том же кадре: догадка живёт полсекунды, потом решает снимок.
-- Здесь же то, что просит подать хозяин: у него своё состояние, snapshot.favour.

local Workspace = game:GetService("Workspace")

local Hold = require("@game/ReplicatedStorage/Shared/core/Hold")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Look = require("@game/ReplicatedStorage/Shared/Look")
local Water = require("@game/ReplicatedStorage/Shared/core/Water")
local Burst = require("./Burst")
local Ease = require("./Ease")
local HostView = require("./HostView")
local Hot = require("./Hot")
local Items = require("./Items")
local Lens = require("./Lens")
local Shapes = require("./Shapes")
local Store = require("./Store")
local TubView = require("./TubView")

type Ctx = Store.Ctx
type State = { state: string, by: number?, x: number, y: number, z: number }
type Guess = { state: string, by: number?, x: number, y: number, z: number, untilAt: number }
type View = {
	id: string,
	size: string,
	home: CFrame,
	group: Shapes.Group,
	spin: number, -- свой разворот на полу, чтобы вещи не лежали строем
	key: string, -- состояние и хозяин, как нарисовано
	since: number,
	from: CFrame,
	time: number,
	arc: number,
	cf: CFrame,
	guess: Guess?,
	pull: number, -- когда человек дёрнул вещь
	gait: number,
}

local ItemView = {}

local FOLD = { small = 0.72, medium = 0.62, large = 0.5, heart = 0.75 } -- в ванне вещи мельче, иначе не влезут
local GUESS = 0.5
local FAR = 16 -- дальше вещь не летит через полдома, а пропадает и появляется на месте
local HANDED = 2.1 -- поданное ещё видно у хозяина в лапе: потом он прячет его за пазуху
local AWAY = 15 -- потом он с ним занят, и вскоре вещь снова на своём месте
local views: { View } = {}
local byId: { [string]: View } = {}
local pearls: { { group: Shapes.Group, gem: BasePart?, home: CFrame, gone: number? } } = {}
local smileUntil = 0
local favours: { [string]: boolean } = {}
local handed: { [string]: number } = {} -- когда подали

local function flat(cf: CFrame): CFrame
	local look = cf.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	return if dir.Magnitude > 0.01 then CFrame.lookAt(cf.Position, cf.Position + dir) else CFrame.new(cf.Position)
end

-- Небольшая вещь перед грудью. tall — её высота, sway — покачивание на ходу.
function ItemView.inHands(root: BasePart, tall: number, sway: number): CFrame
	return flat(root.CFrame) * CFrame.new(0, 0.95 - tall / 2 + sway, -1.9)
end

-- Вещь в руках. Начало вещи — её низ.
local function held(ctx: Ctx, view: View, by: number?, dt: number): CFrame?
	local store = ctx.store
	local id = tostring(by)
	local root = store:root(id)
	if not root then
		return nil
	end
	local p = store.snapshot.players[id]
	local tall = Items.height[view.id]
	local base = flat(root.CFrame)
	local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	view.gait += math.min(speed, 20) * dt
	local now = store.now()
	local smiling = (p ~= nil and p.smile ~= nil and now < p.smile) or (id == store.id and now < smileUntil)
	if smiling and view.size ~= "large" then
		return base * CFrame.new(0, 0.5 - tall / 2, 1.25) * CFrame.Angles(0, math.pi, 0)
	end
	if view.size == "large" then
		local mate = if p and p.helper then store:root(p.helper) else nil
		if mate then
			local a, b = root.Position, mate.Position
			local mid = (a + b) / 2
			local across = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local turn = if across.Magnitude > 0.5 then CFrame.lookAt(Vector3.zero, across) * CFrame.Angles(0, math.pi / 2, 0) else base.Rotation
			return CFrame.new(mid - Vector3.new(0, 2, 0)) * turn * CFrame.Angles(0.03 * math.sin(view.gait * 0.9), 0, 0)
		end
		-- один: переваливает с боку на бок по полу
		local rock = math.sin(view.gait * 0.8)
		local hop = math.min(speed, 6) / 6
		return base * CFrame.new(0, -2.9 + 0.35 * math.abs(rock) * hop, -3.4) * CFrame.Angles(0, 0, math.rad(9) * rock * hop)
	end
	local sway = 0.12 * math.sin(view.gait * 0.75)
	if view.size == "medium" then
		return base * CFrame.new(0, 0.7 - tall / 2 + sway, -2.1)
	end
	return ItemView.inHands(root, tall, sway)
end

local function floating(water: any, view: View, state: State, finish: number?, now: number): CFrame
	local surface = Water.at(water, now, state.x, state.z)
	local w = now * 1.6 + view.spin
	local y = state.y
	local tilt = 0
	if surface > y + 1 then
		y = surface - Items.height[view.id] * 0.45 + 0.25 * math.sin(w)
		tilt = 0.22
	end
	if finish then
		-- последние секунды пузырится и уходит под воду
		local left = finish - now
		y -= 4 * Ease.smooth(1 - left / 2)
	end
	return CFrame.new(state.x, y, state.z)
		* CFrame.Angles(tilt * math.sin(w * 0.9), view.spin + now * 0.25, tilt * math.cos(w * 0.7))
end

local HAND = CFrame.new(0, -1.6, -0.6)

-- Точка, к которой привязана вещь в этом состоянии. nil — её не видно.
local function anchor(ctx: Ctx, view: View, state: State, finish: number?, now: number, dt: number): CFrame?
	local s = state.state
	if s == "held" then
		return held(ctx, view, state.by, dt)
	elseif s == "tub" then
		return TubView.slot(view.id)
	elseif s == "host" then
		if not HostView.known() then
			return nil
		end
		if view.id == "accordion" and ctx.store.snapshot.host.act == "chore" then
			local hands = HostView.hands()
			local squeeze = 0.12 * math.sin(now * 3)
			return hands and hands * CFrame.new(0, -1.2, -0.5) * CFrame.Angles(0, 0, squeeze)
		end
		return HostView.hand() * HAND
	elseif s == "float" then
		return floating(ctx.store.snapshot.water, view, state, finish, now)
	elseif s == "floor" then
		return CFrame.new(state.x, state.y, state.z) * CFrame.Angles(0, view.spin, 0)
	elseif s == "shelf" or s == "locked" or s == "chest" then
		return view.home
	end
	return nil
end

-- Начать переезд из того места, где вещь нарисована сейчас.
local function hop(view: View, now: number, time: number, arc: number)
	view.from = view.cf
	view.since = now
	view.time = time
	view.arc = arc
end

local function keyOf(state: string, by: number?): string
	return `{state}:{by or 0}`
end

-- Вещь из просьбы: лежит на своём месте, едет в руках, подана или у хозяина в деле.
local function asked(ctx: Ctx, view: View, now: number): State
	local f = ctx.store.snapshot.favour
	local state, by = "shelf", nil
	if f and f.id == view.id then
		if f.state == "held" then
			state, by = "held", f.by
		end
	else
		local since = now - (handed[view.id] or -100)
		if since < AWAY then
			state = if since < HANDED then "host" else "away"
		end
	end
	return { state = state, by = by, x = 0, y = 0, z = 0 }
end

local function stepItem(ctx: Ctx, view: View, item: State, finish: number?, now: number, dt: number)
	local guess = view.guess
	if guess and (now > guess.untilAt or keyOf(item.state, item.by) == keyOf(guess.state, guess.by)) then
		view.guess = nil
		guess = nil
	end
	local state: State = guess or item
	local key = keyOf(state.state, state.by)
	if key ~= view.key then
		local first = view.key == ""
		local hidden = not view.group.shown
		view.key = key
		local far = state.state == "shelf" and (view.home.Position - view.cf.Position).Magnitude > FAR
		if first or hidden or far or state.state == "locked" or state.state == "chest" then
			view.since = -1
			if far and not first and not hidden then
				Burst.spray("steam", 5, view.cf.Position + Vector3.yAxis, Vector3.new(0, 3, 0), 3)
			end
		else
			hop(view, now, if state.state == "held" then 0.24 else 0.36, if state.state == "host" then 1 else 2.2)
		end
	end
	local target = anchor(ctx, view, state, finish, now, dt)
	Shapes.show(view.group, target ~= nil)
	if not target then
		return
	end
	local fold = if state.state == "tub" then (FOLD :: any)[view.size] else 1
	local k = if view.since < 0 then 1 else (now - view.since) / view.time
	if k < 1 then
		local e = Ease.backOut(k)
		target = view.from:Lerp(target, e) + Vector3.yAxis * view.arc * math.sin(math.pi * math.clamp(k, 0, 1))
		Shapes.scale(view.group, view.group.scale + (fold - view.group.scale) * Ease.clamp01(k * 1.2))
	else
		Shapes.scale(view.group, fold)
	end
	-- дёрнул, а вещь ещё не поддалась: клонится и возвращается
	local pull = now - view.pull
	if pull < 0.6 then
		target *= CFrame.Angles(0.22 * Ease.ring(pull, 20, 7), 0, 0.12 * Ease.ring(pull, 26, 7))
	end
	view.cf = target
	Shapes.place(view.group, target)
end

local function guess(view: View, now: number, state: string, by: number?, x: number, y: number, z: number)
	view.guess = { state = state, by = by, x = x, y = y, z = z, untilAt = now + GUESS }
end

local function carried(ctx: Ctx): View?
	local me = ctx.store:me()
	return if me and me.holds then byId[me.holds] else nil
end

local function onPress(ctx: Ctx, action: string, arg: any)
	local now = ctx.store.now()
	local mine = tonumber(ctx.store.id)
	local root = ctx.store:root(ctx.store.id)
	if not root then
		return
	end
	if action == "take" or action == "heart" then
		local view = byId[if action == "heart" then "heart" else tostring(arg)]
		local me = ctx.store:me()
		if view and me and me.holds == nil then
			view.pull = now
			local item = ctx.store.snapshot.items[view.id]
			if item and item.state ~= "held" then
				guess(view, now, "held", mine, 0, 0, 0)
			end
		end
	elseif action == "fetch" then
		local f = ctx.store.snapshot.favour
		local view = if f then byId[f.id] else nil
		if view then
			view.pull = now
			guess(view, now, "held", mine, 0, 0, 0)
		end
	elseif action == "serve" then
		local f = ctx.store.snapshot.favour
		local view = if f then byId[f.id] else nil
		if view then
			guess(view, now, "host", nil, 0, 0, 0)
		end
	elseif action == "help" then
		local view = byId[tostring(arg)]
		if view then
			view.pull = now
		end
	elseif action == "put" then
		local view = carried(ctx)
		if view then
			guess(view, now, "tub", nil, 0, 0, 0)
		end
	elseif action == "drop" then
		local view = carried(ctx)
		if view then
			local p = root.Position
			guess(view, now, "floor", nil, p.X, Water.floorAt(p.X, p.Z, p.Y - 3), p.Z)
		end
	elseif action == "polite" then
		smileUntil = now + 0.5
	elseif action == "pearl" then
		local pearl = pearls[tonumber(arg) or 0]
		if pearl and pearl.gone == nil then
			pearl.gone = now
			Burst.spray("spark", 8, pearl.home.Position + Vector3.yAxis, Vector3.new(0, 5, 0), 9)
		end
	end
end

local function stepPearls(ctx: Ctx, now: number)
	local taken = ctx.store.snapshot.pearls
	local root = ctx.store:root(ctx.store.id)
	for i, pearl in pearls do
		local gem = pearl.gem
		if not gem then
			continue
		end
		if taken and taken[i] then
			pearl.gone = pearl.gone or now
		elseif pearl.gone and now - pearl.gone > 0.8 then
			pearl.gone = nil -- сервер не подтвердил, жемчужина на месте
		end
		local gone = pearl.gone
		local k = if gone then math.min(1, (now - gone) / 0.35) else 0
		local transparency = if k >= 1 then 1 else 0
		if gem.Transparency ~= transparency then
			gem.Transparency = transparency
		end
		if k > 0 and k < 1 and root then
			local start = pearl.home * Vector3.new(0, 0.95, -0.1)
			gem.CFrame = CFrame.new(start:Lerp(root.Position, k * k) + Vector3.yAxis * 2 * math.sin(math.pi * k))
		elseif k == 0 then
			gem.CFrame = pearl.home * CFrame.new(0, 0.95, -0.1)
		end
	end
end

function ItemView.start(ctx: Ctx)
	local holder = Instance.new("Model")
	holder.Name = "Items"
	holder.Parent = ctx.view
	Shapes.outline(holder, Look.color.ink)

	local function add(id: string, size: string, home: CFrame)
		local view: View = {
			id = id,
			size = size,
			home = home,
			group = Items.new(id, holder),
			spin = (#views * 2.4) % (2 * math.pi),
			key = "",
			since = -1,
			from = home,
			time = 0.3,
			arc = 0,
			cf = home,
			guess = nil,
			pull = -10,
			gait = 0,
		}
		Shapes.show(view.group, false)
		table.insert(views, view)
		byId[id] = view
	end
	for _, item in Layout.loot do
		add(item.id, item.size, CFrame.new(item.x, item.y, item.z) * CFrame.Angles(0, Items.facing[item.id] or 0, 0))
	end
	for _, f in Layout.favours do
		add(f.id, "small", CFrame.new(f.x, f.y, f.z) * CFrame.Angles(0, Items.facing[f.id] or 0, 0))
		favours[f.id] = true
	end
	local chest = Hold.chest
	add("heart", "heart", CFrame.new(chest.x, chest.y + 1.9, chest.z))
	local glow = Shapes.find(byId.heart.group, "gem")
	if glow then
		Shapes.light(glow, Items.blue, 2, 14)
	end

	for i, p in Hold.pearls do
		local home = CFrame.new(p.x, p.y + 2.5, p.z) * CFrame.Angles(0, if p.x > Layout.hold.origin.x then math.pi / 2 else -math.pi / 2, 0)
		local group = Items.new("pearl", ctx.view)
		Shapes.place(group, home)
		pearls[i] = { group = group, gem = Shapes.find(group, "pearl"), home = home, gone = nil }
	end

	ctx.store:onPress(function(action, arg)
		onPress(ctx, action, arg)
	end)
	ctx.store:onEvent("served", function(e)
		handed[e.favour] = ctx.store.now()
	end)
	ctx.store:onEvent("lost", function(e)
		local view = byId[e.item]
		if view then
			Burst.spray("foam", 6, view.cf.Position + Vector3.yAxis * 2, Vector3.new(0, 8, 0), 6)
		end
	end)
end

-- Своя вещь в руках не заслоняет дом, когда камеру прижало к стене.
local function stepClear(ctx: Ctx)
	local camera = Workspace.CurrentCamera
	local me = ctx.store:me()
	local mine = if me and me.holds then (if me.holds == "favour" and ctx.store.snapshot.favour then ctx.store.snapshot.favour.id else me.holds) else nil
	for _, view in views do
		local close = if camera and view.id == mine then Lens.near((camera.CFrame.Position - view.cf.Position).Magnitude) else 0
		Shapes.clear(view.group, close)
	end
end

function ItemView.step(ctx: Ctx, dt: number)
	local snapshot = ctx.store.snapshot
	local now = ctx.store.now()
	local offer = ctx.store.offer
	local wanted: any = nil
	if offer then
		if offer.action == "take" or offer.action == "help" then
			wanted = offer.arg
		elseif offer.action == "heart" then
			wanted = "heart"
		elseif offer.action == "fetch" and snapshot.favour then
			wanted = snapshot.favour.id
		end
	end
	for _, view in views do
		local item = snapshot.items[view.id]
		if favours[view.id] then
			stepItem(ctx, view, asked(ctx, view, now), nil, now, dt)
		elseif item then
			stepItem(ctx, view, item, item.finish, now, dt)
		elseif view.key ~= "" then
			-- компания поменялась: этой мелочи в новом заходе нет
			view.key = ""
			Shapes.show(view.group, false)
		end
		Hot.set(view.group, view.id == wanted)
	end
	stepClear(ctx)
	stepPearls(ctx, now)
end

-- Для проверок и звука: где нарисована вещь.
function ItemView.at(id: string): CFrame?
	local view = byId[id]
	return if view and view.group.shown then view.cf else nil
end

return ItemView
