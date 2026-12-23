--!strict
-- Интерфейс целиком: собирает части из hud и раздаёт им состояние. Рисунки — hud/Art, перо — hud/Ink.

local StarterGui = game:GetService("StarterGui")

local Guide = require("@game/ReplicatedStorage/Shared/core/Guide")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Button = require("./hud/Button")
local Ink = require("./hud/Ink")
local Results = require("./hud/Results")
local Signs = require("./hud/Signs")
local Stage = require("./hud/Stage")
local Status = require("./hud/Status")
local Input = require("./Input")
local Store = require("./Store")

type Ctx = Store.Ctx

local Hud = {}

local WORDS = 5 -- больше слов сразу на экране не бывает
-- Что кнопка уже сказала, строка не повторяет: подсказка → действие.
local SAME: { [string]: string } = {
	["guide.spoon"] = "take",
	["guide.grab"] = "take",
	["guide.put"] = "put",
	["guide.tea"] = "tea",
	["guide.give"] = "give",
	["guide.dive"] = "dive",
	["guide.heart"] = "heart",
	["guide.bell"] = "bell",
	["guide.wheel"] = "wheel",
	["guide.tub"] = "sit",
	["guide.row"] = "row",
}
local LARGE: { [string]: boolean } = {}
for _, item in Layout.items do
	LARGE[item.id] = item.size == "large"
end

local built = -1
local lesson: number? = nil -- номер захода, который человек начал новичком

function Hud.start(ctx: Ctx)
	for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(kind, false)
		end)
	end
	task.spawn(Ink.loadFont)
	Status.start(ctx)
	Signs.start(ctx)
	Results.start(ctx)
end

-- Сколько осталось у срочного дела: доля полосы вокруг кнопки.
local function share(ctx: Ctx, offer: Store.Offer, me: Store.PlayerState, now: number): number?
	local s = ctx.store.snapshot
	if offer.action == "polite" and me.alarm then
		return (me.alarm.finish - now) / (me.alarm.finish - me.alarm.start)
	elseif offer.action == "dive" and s.host.act == "yawn" and s.host.finish then
		return (s.host.finish - now) / (s.host.finish - s.host.start)
	elseif offer.action == "wheel" then
		return s.wheel.progress
	end
	return nil
end

local function words(text: string): number
	local n = 0
	for _ in text:gmatch("%S+") do
		n += 1
	end
	return n
end

-- Одна строка вверху: сначала то, что мешает прямо сейчас, потом шаг проводника.
local function line(ctx: Ctx, stage: Stage.Stage, me: Store.PlayerState?, offer: Store.Offer?, goal: string?): string?
	local s = ctx.store.snapshot
	local key = goal
	if not me or s.run.phase == "result" then
		return nil
	elseif me.state == "wait" then
		key = "hint.late"
	elseif me.alarm and not me.alarm.trust then
		key = "hint.hide"
	elseif me.turning and s.wheel.freeAt and ctx.store.now() < s.wheel.freeAt then
		key = "hint.wheelLocked"
	elseif me.holds and LARGE[me.holds] and not me.helper and s.run.count > 1 and not me.rope then
		key = "hint.heavy"
	end
	if not key or (offer and SAME[key] == offer.action) then
		return nil
	end
	local text = stage.say(key)
	return if offer and words(text) + words(stage.say(offer.key)) > WORDS then nil else text
end

function Hud.step(ctx: Ctx, _dt: number)
	local stage = Stage.get(ctx.player)
	Stage.refresh(ctx.player)
	if stage.screen.w < 1 or not ctx.store:ready() then
		return
	end
	if built ~= stage.version then
		built = stage.version
		Status.build(stage)
		Signs.build(stage)
		Button.build(stage)
	end

	local store = ctx.store
	local me = store:me()
	local result = store.snapshot.run.phase == "result"
	local offer = if result or not me then nil else store.offer
	Button.show(offer and offer.action, if offer then stage.say(offer.key) else "", offer and offer.urgent)
	Button.time(if offer and me then share(ctx, offer, me, store.now()) else nil, offer ~= nil and offer.action == "wheel")
	Button.step(store.now())
	Button.showDrop(Input.canDrop(ctx))

	local run = store.snapshot.run
	if me and me.newcomer then
		lesson = run.id
	end
	local body = store:root(store.id)
	local goal = if body and me and not result
		then Guide.step(store.snapshot, tonumber(store.id) or 0, store.now(), body.Position.X, body.Position.Y - 3, body.Position.Z, Input.near(ctx), lesson == run.id)
		else nil
	Status.hint(line(ctx, stage, me, offer, goal and goal.key))
	Status.step(ctx)
	Signs.step(ctx, if goal then Vector3.new(goal.x, goal.y, goal.z) else nil)
	Results.step(ctx, stage)
end

return Hud
