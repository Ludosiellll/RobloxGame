--!strict
-- Знаки в мире: глаз над собой, «!» над замеченным, чашка, пасть и Сердце над друзьями, стрелка к цели.

local Workspace = game:GetService("Workspace")

local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Layout = require("@game/ReplicatedStorage/Shared/core/Layout")
local Art = require("./Art")
local Ink = require("./Ink")
local Place = require("./Place")
local Stage = require("./Stage")
local Store = require("../Store")

type Ctx = Store.Ctx
type Head = { holder: Frame, signs: { [string]: Frame }, shown: string? }

local Signs = {}

local SIGN_TIME = 4
local ABOVE = 3.4 -- знак висит настолько выше середины тела
local PRIZE_Y = 11 -- высота пасти сидящего моржа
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
	under = view.Y - stage.screen.h + 58 * stage.screen.unit
	local _, button = Place.action(stage.screen)
	above = view.Y - stage.screen.h + button - 56 * stage.screen.unit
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
	return if p.holds == "tea" then "tea" else nil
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
	local p, ahead = camera:WorldToViewportPoint(target)
	local side, half = a.box * 0.9, a.box / 2
	local bob = if Stage.calm() then 0 else math.sin(now * 5) * 5
	local x, y, turn = p.X, p.Y - a.box * 0.55 + bob, 0
	if not ahead or p.X < side or p.X > view.X - side or p.Y < under + a.box * 1.05 or p.Y > view.Y - 30 then
		-- за краем экрана: стрелка стоит у края и показывает, куда повернуться
		local from = camera.CFrame:PointToObjectSpace(target)
		local dx, dy = from.X, if ahead then -from.Y else math.abs(from.Y) + math.abs(from.X) * 0.3
		local len = math.max(1e-3, math.sqrt(dx * dx + dy * dy))
		dx, dy = dx / len, dy / len
		local cx, cy = view.X / 2, (under + above) / 2
		local wide, tall = cx - side, math.max(0, (above - under) / 2 - half)
		x = cx + math.clamp(dx * wide * 1.3, -wide, wide) + dx * bob
		y = cy + math.clamp(dy * wide * 1.3, -tall, tall) + dy * bob
		turn = math.round(math.atan2(dx, dy) / (math.pi * 2) * TURNS) % TURNS
	end
	turnArrow(a, turn)
	a.holder.Position = UDim2.fromOffset(math.round(x - half), math.round(y - half))
end

-- Пасть открыта: в ней видно Сердце и его цену.
local function stepPrize(ctx: Ctx, camera: Camera)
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
		local mouth = Layout.spots.chairMouth
		local at, ahead = camera:WorldToViewportPoint(Vector3.new(mouth.x, PRIZE_Y, mouth.z))
		prize.Visible = open and ahead
		prize.Position = UDim2.fromOffset(math.round(at.X - size), math.round(at.Y - size / 2))
	end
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
	for id, p in players do
		local sign = pick(ctx, id, p, now)
		if sign and not heads[id] then
			heads[id] = { holder = Ink.holder(r, "Head", 0, 0, size, size, if id == ctx.store.id then 10 else 5), signs = {}, shown = nil }
		end
		local head = heads[id]
		if head then
			local body = if sign then ctx.store:root(id) else nil
			local at, ahead = Vector3.zero, false
			if body then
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
	stepArrow(target, now)
	stepPrize(ctx, camera)
end

return Signs
