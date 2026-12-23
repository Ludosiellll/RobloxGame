--!strict
-- Одна большая кнопка на всех устройствах: E, X на геймпаде, палец или мышь. Что она делает, решает Offer.best.
-- Удержание работает и там, где нужны частые нажатия. Штурвалу хватает одного: дальше крутит сервер, пока человек не отойдёт.

local UserInputService = game:GetService("UserInputService")

local Offer = require("@game/ReplicatedStorage/Shared/core/Offer")
local Button = require("./hud/Button")
local Refuse = require("./hud/Refuse")
local Results = require("./hud/Results")
local Status = require("./hud/Status")
local Store = require("./Store")

type Ctx = Store.Ctx

local Input = {}

local HAND: Store.Offer = { action = "wheel", arg = true, key = "btn.wheel", urgent = false }

-- Как часто повторять, пока кнопку держат. Остальным действиям нужно новое нажатие.
local REPEAT: { [string]: number } = { struggle = 0.2, row = 0.4, cut = 0.25, wheel = 0.4 }
local LIFT = 3 -- середина тела над ступнями у персонажа ростом 5
local LOCK = 0.25 -- двойное нажатие не уходит на сервер дважды
local TRUST = 0.7 -- штурвал уже вертится на экране, пока сервер отвечает

local held: { [any]: boolean } = {} -- чем сейчас держат: клавиша, геймпад, палец
local dropHeld: any = nil
local lastAction: string? = nil
local lastAt = 0
local refusal: Refuse.Refusal? = nil
local known: { [TextButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Где морж и остальные: снимок этого не знает, а Offer и Guide нужно.
function Input.near(ctx: Ctx): Offer.Near
	local pose = ctx.store.pose()
	local players = {}
	for id in ctx.store.snapshot.players do
		local root = ctx.store:root(id)
		if root then
			local at = root.Position
			players[id] = { x = at.X, y = at.Y - LIFT, z = at.Z }
		end
	end
	return { host = if pose.known then { x = pose.x, z = pose.z } else nil, players = players }
end

-- Можно ли положить вещь на пол: то же условие, что у сервера.
function Input.canDrop(ctx: Ctx): boolean
	local me = ctx.store:me()
	return me ~= nil and me.holds ~= nil and me.state == "house" and me.alarm == nil and me.down == nil and ctx.store.snapshot.run.phase ~= "result"
end

-- Крутит ли сейчас штурвал сам.
function Input.turning(ctx: Ctx): boolean
	local me = ctx.store:me()
	return me ~= nil and (me.turning == true or (lastAction == "wheel" and ctx.store.now() - lastAt < TRUST))
end

-- Почему предложить нечего: Hud рисует серую кнопку, нажатие объясняет словами.
function Input.refusal(): Refuse.Refusal?
	return refusal
end

local function send(ctx: Ctx, offer: Store.Offer, now: number)
	if offer.action == "wheel" and Input.turning(ctx) then
		return -- второе нажатие ничего не меняет
	end
	lastAction, lastAt = offer.action, now
	ctx.press(offer.action, offer.arg)
end

local function down(ctx: Ctx, source: any)
	held[source] = true
	Button.press(true)
	if not ctx.store:ready() then
		return
	end
	if ctx.store.snapshot.run.phase == "result" then
		Results.again(ctx)
		return
	end
	local offer, now = ctx.store.offer, ctx.store.now()
	-- постукивать можно быстрее, чем повторяет удержание
	local tapped = offer ~= nil and (offer.action == "struggle" or offer.action == "row")
	if offer and (tapped or offer.action ~= lastAction or now - lastAt > LOCK) then
		send(ctx, offer, now)
	elseif not offer and refusal then
		Status.notice(refusal.key, now)
		Button.nudge(now)
	end
end

local function up(source: any)
	held[source] = nil
	if next(held) == nil then
		Button.press(false)
	end
end

local function drop(ctx: Ctx, source: any)
	if ctx.store:ready() and Input.canDrop(ctx) then
		dropHeld = source
		Button.press(true, true)
		ctx.press("drop")
	end
end

-- Палец — свой у каждого касания, мышь одна.
local function pointer(input: InputObject): any
	return if input.UserInputType == Enum.UserInputType.Touch
		then input
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then Enum.UserInputType.MouseButton1
		else nil
end

local function released(input: InputObject)
	local source = pointer(input) or input.KeyCode
	if held[source] then
		up(source)
	end
	if dropHeld == source then
		dropHeld = nil
		Button.press(false, true)
	end
end

local function listen(hit: TextButton?, press: (source: any) -> ())
	if hit and not known[hit] then
		known[hit] = true
		hit.InputBegan:Connect(function(input)
			local source = pointer(input)
			if source then
				press(source)
			end
		end)
	end
end

function Input.start(ctx: Ctx)
	UserInputService.InputBegan:Connect(function(input, busy)
		if busy then
			return -- печатает в чате или нажал на интерфейс
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			down(ctx, input.KeyCode)
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonY then
			drop(ctx, input.KeyCode)
		end
	end)
	UserInputService.InputEnded:Connect(released)
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(held)
		dropHeld = nil
		Button.press(false)
		Button.press(false, true)
	end)
	-- из ванны, пока она стоит, выходят прыжком
	UserInputService.JumpRequest:Connect(function()
		if not ctx.store:ready() then
			return
		end
		local me, tub = ctx.store:me(), ctx.store.snapshot.tub
		if me and me.state == "tub" and tub.state ~= "sailing" and ctx.store.now() - lastAt > LOCK then
			lastAction, lastAt = "stand", ctx.store.now()
			ctx.press("stand")
		end
	end)
end

function Input.step(ctx: Ctx, _dt: number)
	-- кнопки рисуются заново при повороте экрана, поэтому смотрим каждый кадр
	local big, small = Button.hits()
	listen(big, function(source)
		down(ctx, source)
	end)
	listen(small, function(source)
		drop(ctx, source)
	end)
	local store = ctx.store
	local body = store:root(store.id)
	local now = store.now()
	local offer: Store.Offer?, why: Refuse.Refusal? = nil, nil
	if body and store:ready() and store:me() then
		local h = body.Parent and body.Parent:FindFirstChildOfClass("Humanoid")
		local feet = body.Position.Y - body.Size.Y / 2 - (if h then h.HipHeight else 2)
		local id, at, near = tonumber(store.id) or 0, body.Position, Input.near(ctx)
		offer = Offer.best(store.snapshot, id, at.X, feet, at.Z, now, near)
		local me = store:me()
		if not offer and me and me.turning then
			offer = HAND -- уже крутит: нового действия нет, но ход штурвала видно
		elseif not offer then
			why = Refuse.why(store.snapshot, id, at.X, feet, at.Z, now, near)
		end
	end
	store.offer = offer
	refusal = why

	if next(held) ~= nil and offer then
		local every = REPEAT[offer.action]
		if every and now - lastAt >= every then
			send(ctx, offer, now)
		end
	end
end

return Input
