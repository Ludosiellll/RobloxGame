--!strict
-- Знаки в мире: глаз над собой, «!» над замеченным, чашка, пасть и Сердце над друзьями, стрелка к цели,
-- знак над вещью, которую просит хозяин, и над тем, кто её несёт.

local Workspace = game:GetService("Workspace")

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Art = require("./Art")
local Badge = require("./Badge")
local Ink = require("./Ink")
local Place = require("./Place")
local Stage = require("./Stage")
local HostView = require("../HostView")
local Store = require("../Store")

type Ctx = Store.Ctx
type Head = { holder: Frame, signs: { [string]: Frame }, shown: string? }

local Signs = {}

local SIGN_TIME = 4
local ABOVE = 3.4 -- знак висит настолько выше середины тела
local BELLY = 3.5 -- живот ниже пасти
local THING = 2.4 -- знак над просимой вещью
local TURNS = 16 -- положений стрелки по кругу

local PICTURE: { [string]: Ink.Picture } = {
	alarm = Art.alarm,
	tea = Art.cup,
	dive = Art.mouth,
	heart = Art.heart,
	help = Art.action.help,
	rope = Art.action.struggle,
	look = Art.action.take,
}
PICTURE.pepper = Art.action.pepper
for id, picture in Art.favour do
	PICTURE[id] = picture
end
for i, picture in Art.eye do
	PICTURE[`eye{i}`] = picture
end

local root: Frame? = nil
local size = 50
local under = 110 -- выше этой линии верхний ряд интерфейса
local above = 300 -- ниже этой — кнопка с подписью
local heads: { [string]: Head } = {}
local said: { [string]: { sign: string, at: number } } = {}
local arrow: { holder: Frame, box: number, turn: number, drawn: { [number]: Frame } }? = nil
local prize: Frame? = nil
local wanted: Badge.Badge? = nil -- над самой вещью, пока за ней не пришли
local own: Vector2? = nil -- где сейчас свой знак

function Signs.build(stage: Stage.Stage)
	if root then
		root:Destroy()
	end
	heads, prize, own = {}, nil, nil
	local view = Stage.viewport()
	root = Ink.holder(stage.world, "Signs", 0, 0, view.X, view.Y, 1)
	size = math.round(52 * stage.screen.unit)
	local box = math.round(84 * stage.screen.unit)
	under, above = Place.bands(stage.screen, view.Y)
	wanted = Badge.new(root :: Frame, "Wanted", math.round(58 * stage.screen.unit), 3)
	local holder = Ink.holder(root :: Frame, "Arrow", 0, 0, box, box, 20)
	arrow = { holder = holder, box = box, turn = -1, drawn = {} }
	holder.Visible = false
end

function Signs.start(ctx: Ctx)
	ctx.store:onEvent("sign", function(e)
		said[tostring(e.id)] = { sign = e.sign, at = ctx.store.now() }
	end)
end

-- Один знак на человека: самый важный.
local function pick(ctx: Ctx, id: string, p: Store.PlayerState, now: number): string?
	if p.alarm then
		return "alarm"
	end
	if id == ctx.store.id then
		local seen = p.seen or 0
		return if seen > 0.02 then `eye{math.clamp(math.ceil(seen * 5), 1, 5)}` else nil
	end
	if p.rope then
		return "rope"
	elseif p.holds == "heart" then
		return "heart"
	end
	local s = said[id]
	if s and now - s.at < SIGN_TIME and PICTURE[s.sign] then
		return s.sign
	end
	local favour = ctx.store.snapshot.favour
	if p.holds == "favour" and favour then
		return favour.id
	end
	return if p.holds == "tea" or p.holds == "pepper" then p.holds else nil
end

local function show(head: Head, sign: string?)
	if head.shown == sign then
		return
	end
	local old = if head.shown then head.signs[head.shown] else nil
	if old then
		old.Visible = false
	end
	head.shown = sign
	if sign then
		local frame = head.signs[sign]
		if not frame then
			frame = Ink.holder(head.holder, sign, 0, 0, size, size, 1)
			if sign == "heart" then
				Ink.draw(frame, Art.rays, 0, 0, size / 100, 1)
			end
			local big = if sign == "alarm" then 1.5 elseif sign == "rope" then 1.3 else 1
			Ink.draw(frame, PICTURE[sign], -size * (big - 1) / 2, -size * (big - 1), size * big / 100, 2)
			head.signs[sign] = frame
		end
		frame.Visible = true
	end
end

-- Остриё, крылья, древко. Стрелка смотрит вниз, поворачиваем точки, а не рамку: свет остаётся на месте.
local OUTLINE = { 50, 92, 24, 60, 38, 60, 41, 10, 59, 8, 62, 60, 76, 58 }

local function turnArrow(a: any, turn: number)
	if a.turn == turn then
		return
	end
	local old = a.drawn[a.turn]
	if old then
		old.Visible = false
	end
	a.turn = turn
	if not a.drawn[turn] then
		local angle = turn / TURNS * math.pi * 2 -- 0 — вниз, дальше против часовой стрелки
		local c, s = math.cos(angle), math.sin(angle)
		local d = ""
		for i = 1, #OUTLINE, 2 do
			local x, y = OUTLINE[i] - 50, OUTLINE[i + 1] - 50
			d ..= `{if i == 1 then "M" else "L"}{50 + x * c + y * s} {50 + y * c - x * s} `
		end
		a.drawn[turn] = Ink.draw(a.holder, { { d = d .. "Z", fill = "ochre", shade = "mustard", cut = { 7, 5 }, ink = 6 } }, 0, 0, a.box / 100, 1)
	end
	a.drawn[turn].Visible = true
end

local function stepArrow(target: Vector3?, now: number)
	local a, camera = arrow, Workspace.CurrentCamera
	if not a or not camera then
		return
	end
	a.holder.Visible = target ~= nil
	if not target then
		return
	end
	local view = camera.ViewportSize
	local p = camera:WorldToViewportPoint(target)
	local from = camera.CFrame:PointToObjectSpace(target)
	local x, y, angle = Place.arrow(p.X, p.Y, p.Z > 0, from.X, from.Y, view.X, view.Y, under, above, a.box)
	local bob = if Stage.calm() then 0 else math.sin(now * 5) * 5
	x += math.sin(angle) * bob
	y += math.cos(angle) * bob
	local half = a.box / 2
	local turn = math.round(angle / (math.pi * 2) * TURNS) % TURNS
	turnArrow(a, turn)
	a.holder.Position = UDim2.fromOffset(math.round(x - half), math.round(y - half))
end

-- Пасть открыта: рядом цена Сердца. Слева: справа и сверху висят его слова. true — она на экране.
local function stepPrize(ctx: Ctx, camera: Camera): boolean
	local s = ctx.store.snapshot
	local r = root :: Frame
	local open = s.host.act == "yawn" and s.items.heart.state == "chest"
	if open and not prize then
		local w = size * 2.4
		local holder = Ink.holder(r, "Prize", 0, 0, w, size, 4)
		Ink.draw(holder, Art.heart, 0, 0, size / 100, 1)
		local text = Ink.text(holder, size + 6, 0, w - size, size, math.round(size * 0.9), Ink.color.cream, 2, 3)
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Text = tostring(Config.prices.heart)
		prize = holder
	end
	if prize then
		local at, onScreen = camera:WorldToViewportPoint(HostView.mouth().Position)
		-- вблизи пасть больше: цена отходит от неё дальше
		local aside = size * 0.6 + 2.4 * camera.ViewportSize.Y / math.max(6, at.Z)
		prize.Visible = open and onScreen
		prize.Position = UDim2.fromOffset(math.round(at.X - aside - prize.Size.X.Offset), math.round(math.max(under, at.Y - size / 2)))
		return prize.Visible
	end
	return false
end

-- Вещь ждёт на своём месте. Если к ней уже ведёт стрелка, знака не нужно.
local function stepWanted(ctx: Ctx, camera: Camera, target: Vector3?, now: number)
	local badge, f, me = wanted, ctx.store.snapshot.favour, ctx.store:me()
	if not badge then
		return
	end
	local shown = false
	if f and f.state == "wait" and me and me.state == "house" and ctx.store.snapshot.host.act ~= "yawn" then
		local at = Vector3.new(f.x, f.y + THING, f.z)
		if not target or (target - at).Magnitude > 6 then
			local p, ahead = camera:WorldToViewportPoint(at)
			shown = ahead
			local sway = if Stage.calm() then 0 else math.sin(now * 4) * 4
			Badge.place(badge, p.X - badge.size / 2, math.max(under, p.Y - badge.size) + sway)
		end
	end
	Badge.show(badge, if shown and f then f.id else nil, if f then (f.finish - now) / math.max(1, f.finish - f.start) else nil)
end

function Signs.step(ctx: Ctx, target: Vector3?)
	local r, camera = root, Workspace.CurrentCamera
	local players, run = ctx.store.snapshot.players, ctx.store.snapshot.run
	if not r or not camera or not players or not run then
		return
	end
	r.Visible = run.phase ~= "result"
	if not r.Visible then
		return
	end
	local now = ctx.store.now()
	for id, head in heads do
		if not players[id] then
			head.holder:Destroy()
			heads[id] = nil
			said[id] = nil
		end
	end
	local me = players[ctx.store.id]
	local inside = me ~= nil and me.state == "hold"
	local swallowed = 0
	for id, p in players do
		local sign = pick(ctx, id, p, now)
		if sign and not heads[id] then
			heads[id] = { holder = Ink.holder(r, "Head", 0, 0, size, size, if id == ctx.store.id then 10 else 5), signs = {}, shown = nil }
		end
		local head = heads[id]
		if head then
			local body = if sign then ctx.store:root(id) else nil
			local at, ahead = Vector3.zero, false
			local far = (p.state == "hold") ~= inside
			if body and far and not inside then
				-- трюм стоит далеко за домом, но для тех, кто в зале, друг сидит в морже
				at, ahead = camera:WorldToViewportPoint(HostView.mouth().Position - Vector3.yAxis * BELLY)
				at += Vector3.xAxis * swallowed * size
				swallowed += 1
			elseif body and not far then
				at, ahead = camera:WorldToViewportPoint(body.Position + Vector3.yAxis * ABOVE)
			end
			head.holder.Visible = ahead
			show(head, sign)
			if id == ctx.store.id and not ahead then
				own = nil
			end
			if ahead then
				-- «!» и глаз подпрыгивают, остальные висят спокойно
				local hop = if sign == "alarm" and not Stage.calm() then math.abs(math.sin(now * 9)) * 7 else 0
				-- под верхний ряд интерфейса знак не прячется
				local x, y = at.X - size / 2, math.max(at.Y - size, under)
				local eye = own
				if id == ctx.store.id then
					own = Vector2.new(x, y)
				elseif eye and math.abs(x - eye.X) < size and math.abs(y - eye.Y) < size then
					x = eye.X + (if x < eye.X then -size else size) -- свой глаз важнее, друг отходит в сторону
				end
				head.holder.Position = UDim2.fromOffset(math.round(x), math.round(y - hop))
			end
		end
	end
	-- на открытую пасть уже показывает цена, стрелка её только закроет
	local there = stepPrize(ctx, camera) and target ~= nil and (target - HostView.mouth().Position).Magnitude < 8
	stepArrow(if there then nil else target, now)
	stepWanted(ctx, camera, target, now)
end

return Signs
