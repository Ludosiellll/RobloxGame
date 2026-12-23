--!strict
-- Морж говорит: бирка со словами над головой, рядом знак вещи, которую он просит. Что и когда сказать, решает Voice.

local Workspace = game:GetService("Workspace")

local Geo = require("@game/ReplicatedStorage/Shared/core/Geo")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local HostView = require("../HostView")
local Store = require("../Store")
local Badge = require("./Badge")
local Ink = require("./Ink")
local Letters = require("./Letters")
local Place = require("./Place")
local Stage = require("./Stage")
local Tag = require("./Tag")
local Voice = require("./Voice")

type Ctx = Store.Ctx

local Speech = {}

local FONT = 34
local WIDE = 300 -- длиннее — в две строки
local FACE = 2.6 -- столько от середины головы до края щеки
local HEAD = 8 -- закрывает его только то, что выше этого и ещё трёх стадов: до потолка
local GAP = 10

-- Изнутри него слышно только то, что меняет дело для проглоченных
local INSIDE: { [string]: boolean } = { hiccup = true, inhale = true, sneeze = true, swallow = true, rage = true, insist = true }
-- Занятие моржа → что при этом говорит
local ACTS: { [string]: string } = { search = "search", hiccup = "hiccup", stun = "stun", miss = "miss", gulp = "swallow", grabmiss = "grabmiss", farewell = "lose" }

local voice = Voice.new(Text.keys(), function(): number
	return math.random()
end)
local root: Frame? = nil
local tag: Tag.Tag? = nil
local want: Badge.Badge? = nil
local speaking = false
local greeted: number? = nil
local visits = 0
local words = ""
local wordsAt = 0
local beside = false -- слова висят сбоку от головы

-- Где его голова на экране: точка, видна ли, далеко ли, за стеной ли.
local function sight(ctx: Ctx): (Vector3, boolean, number, boolean)
	local camera = Workspace.CurrentCamera
	local top = HostView.top()
	if not camera then
		return Vector3.zero, false, math.huge, true
	end
	-- второе значение здесь — «на экране»; голова выше экрана тоже считается, поэтому смотрим на глубину
	local at = camera:WorldToViewportPoint(top)
	local view = camera.ViewportSize
	local onScreen = at.Z > 0 and at.X > 0 and at.X < view.X and at.Y < view.Y
	local body = ctx.store:root(ctx.store.id)
	local eye = camera.CFrame.Position
	local distance = ((if body then body.Position else eye) - top).Magnitude
	return at, onScreen, distance, Geo.hidden(eye.X, eye.Z, top.X, HEAD, top.Z, Layout.occluders)
end

local function say(ctx: Ctx, name: string, finish: number?): boolean
	local me = ctx.store:me()
	if not me or not ctx.store.pose().known then
		return false
	end
	if me.state == "hold" then
		if not INSIDE[(name:gsub("%..*$", ""))] then
			return false
		end
	else
		local _, onScreen, distance, hidden = sight(ctx)
		if not Voice.heard(Voice.must(name), distance, onScreen, hidden) then
			return false
		end
	end
	return voice:say(ctx.store.now(), name, finish)
end

function Speech.start(ctx: Ctx)
	local store = ctx.store
	for _, kind in { "alarm", "polite", "yawn", "sneeze", "gong", "free", "shelf" } do
		store:onEvent(kind, function()
			say(ctx, kind)
		end)
	end
	store:onEvent("caught", function(e)
		if say(ctx, "caught") and e.button then
			voice:after("button")
		end
	end)
	store:onEvent("take", function(e)
		if e.id == nil then
			say(ctx, "found") -- поднял брошенное сам
		end
	end)
	store:onEvent("give", function()
		say(ctx, "tea")
	end)
	store:onEvent("inhale", function(e)
		say(ctx, "inhale", e.finish)
	end)
	store:onEvent("loud", function(e)
		if say(ctx, `rage.{e.reason}`) then
			voice:after("insist")
		end
	end)
	store:onEvent("favour", function(e)
		say(ctx, `favour.{e.favour}`)
	end)
	store:onEvent("favourOver", function()
		say(ctx, "late")
	end)
	store:onEvent("served", function(e)
		if say(ctx, "thanks") and e.button then
			voice:after("sew")
		end
	end)
	store:changed("host", function(host, before)
		if before and host.act == before.act and host.start == before.start then
			return
		end
		local name = ACTS[host.act]
		-- канат порвали: об этом он уже сказал по событию
		if name and not (name == "stun" and host.why == "rope") then
			if say(ctx, name) and name == "grabmiss" then
				voice:after("win")
			end
		end
	end)
end

function Speech.build(stage: Stage.Stage)
	if root then
		root:Destroy()
	end
	local view = Stage.viewport()
	local home = Ink.holder(stage.world, "Speech", 0, 0, view.X, view.Y, 30)
	root = home
	tag = Tag.new(home, "Words", "speech", 2)
	want = Badge.new(home, "Want", math.round(64 * stage.screen.unit), 1)
	words = ""
end

-- Знак просьбы виден у него над головой: стрелка на то же место не нужна.
function Speech.marked(): boolean
	return want ~= nil and want.holder.Visible
end

-- Слова всё ещё на экране: строка подсказки уступает место.
function Speech.speaking(): boolean
	return speaking
end

-- Три кадра, как в рисованном мультфильме: маленькая, с перелётом, обычная.
local function pop(since: number, left: number): number
	if Stage.calm() then
		return 1
	elseif since < 0.05 then
		return 0.7
	elseif since < 0.12 then
		return 1.1
	end
	return if left < 0.07 then 0.8 else 1
end

-- Куда поставить прямоугольник w × h, чтобы он был над точкой at и не закрыл ни верхний ряд, ни кнопки.
-- Над головой нет места — встаёт сбоку: лицо важнее. Третье — с какой стороны прямоугольника голова.
local function over(stage: Stage.Stage, at: Vector3, w: number, h: number, lift: number): (number, number, Tag.Side)
	local view, screen = Stage.viewport(), stage.screen
	local under, above = Place.bands(screen, view.Y)
	local side = (view.X - screen.w) / 2 + GAP
	local left, right = side, view.X - side
	local y = math.min(at.Y - h - lift, above - h)
	if y < under then
		-- в верхнем ряду между планкой пуговиц и часами свободно: подсказка на это время спрятана
		y = math.max(y, view.Y - screen.h + 6)
		left += 160 * screen.unit
		right -= 84 * screen.unit
		local aside = FACE * 0.714 * view.Y / math.max(6, at.Z) + lift
		if at.X + aside + w <= right then
			return at.X + aside, y, "left"
		elseif at.X - aside - w >= left then
			return at.X - aside - w, y, "right"
		end
		-- между планкой и часами не влезло: рядом с головой, но строкой ниже
		y = view.Y - screen.h + 88 * screen.unit
		if at.X + aside + w <= view.X - side then
			return at.X + aside, y, "left"
		elseif at.X - aside - w >= side then
			return at.X - aside - w, y, "right"
		end
	end
	return math.clamp(at.X - w / 2, left, math.max(left, right - w)), y, "down"
end

local function placeWords(ctx: Ctx, stage: Stage.Stage, t: Tag.Tag, font: number, inside: boolean, result: boolean)
	local view, screen = Stage.viewport(), stage.screen
	local lift = 26 * font / FONT
	beside = false
	if inside then
		-- голос со всех сторон: показывать не на кого
		Tag.tail(t, nil, 0, font)
		Tag.place(t, (view.X - t.w) / 2, view.Y - screen.h + 6)
		return
	end
	local camera = Workspace.CurrentCamera :: Camera
	local at, onScreen = sight(ctx)
	if result then
		-- на итоге мир виден только в окне снимка
		local middle, size = Place.window or view / 2, Place.frame or view
		local x = math.clamp(at.X - t.w / 2, middle.X - size.X / 2 + 4, math.max(middle.X - size.X / 2 + 4, middle.X + size.X / 2 - t.w - 4))
		Tag.tail(t, "down", at.X - x, font)
		Tag.place(t, x, math.clamp(at.Y - t.h - lift, middle.Y - size.Y / 2 + 4, math.max(middle.Y - size.Y / 2 + 4, middle.Y + size.Y / 2 - t.h - lift)))
		return
	end
	if onScreen then
		local x, y, side = over(stage, at, t.w, t.h, lift)
		beside = side ~= "down"
		Tag.tail(t, side, if beside then t.h / 2 else at.X - x, font)
		Tag.place(t, x, y)
		return
	end
	local under, above = Place.bands(screen, view.Y)
	local from = camera.CFrame:PointToObjectSpace(HostView.top())
	local side = (view.X - screen.w) / 2 + GAP + lift
	-- ниже счёта ванны и часов
	local top = under + 46 * screen.unit
	local y = math.clamp(under + (above - under) * 0.4 - t.h / 2, top, math.max(top, above - t.h))
	Tag.tail(t, if from.X < 0 then "left" else "right", t.h / 2, font)
	Tag.place(t, if from.X < 0 then side else view.X - side - t.w, y)
end

local function placeWant(ctx: Ctx, stage: Stage.Stage, b: Badge.Badge, favour: any, now: number)
	local share = (favour.finish - now) / math.max(1, favour.finish - favour.start)
	local t = tag
	if speaking and t then
		local at = t.holder.Position
		local x, y = at.X.Offset + t.w + 4, at.Y.Offset + (t.h - b.size) / 2
		local side = (Stage.viewport().X - stage.screen.w) / 2 + GAP
		if beside then
			x, y = at.X.Offset + (t.w - b.size) / 2, at.Y.Offset + t.h + 4 -- рядом с биркой — его голова
		elseif x + b.size > Stage.viewport().X - side then
			x = at.X.Offset - b.size - 4
		end
		Badge.show(b, favour.id, share)
		Badge.place(b, x, y)
		return
	end
	local at, onScreen = sight(ctx)
	Badge.show(b, if onScreen then favour.id else nil, share)
	if onScreen then
		local sway = if Stage.calm() then 0 else math.sin(now * 3) * 3
		local x, y = over(stage, at, b.size, b.size, 6)
		Badge.place(b, x, y + sway)
	end
end

function Speech.step(ctx: Ctx, stage: Stage.Stage)
	local r, t, b = root, tag, want
	local s, me = ctx.store.snapshot, ctx.store:me()
	if not r or not t or not b then
		return
	end
	local now = ctx.store.now()
	local run = s.run
	if run.phase == "door" and greeted ~= run.id and me and now - run.start > 0.6 then
		if say(ctx, if visits == 0 then "door" else "again") then
			greeted = run.id
			visits += 1
		end
	end
	local line = voice:line(now)
	local inside = me ~= nil and me.state == "hold"
	local camera = Workspace.CurrentCamera
	speaking = line ~= nil and camera ~= nil and me ~= nil
	t.holder.Visible = speaking
	if line and speaking then
		local text, big = Voice.shown(line, stage.say(line.key), now)
		if text ~= words then
			words, wordsAt = text, now
		end
		local result = run.phase == "result"
		local font = FONT * stage.screen.unit * big * (if result then 0.8 else 1)
		local lines = Letters.split(text, font, WIDE * stage.screen.unit)
		font *= pop(now - wordsAt, line.finish - now)
		Tag.set(t, lines, font)
		placeWords(ctx, stage, t, font, inside, result)
	else
		words = ""
	end
	-- зевает — смотреть надо в пасть, а не на знаки просьбы
	if s.favour and camera and not inside and run.phase == "quiet" and s.host.act ~= "yawn" then
		placeWant(ctx, stage, b, s.favour, now)
	else
		Badge.show(b, nil)
	end
end

return Speech
