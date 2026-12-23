--!strict
-- Верх экрана: планка куртки с пуговицами, ванна с суммой, часы со стены моржа, голоса за гонг,
-- бирка с одной строкой и канат, из которого вырываешься.

local Art = require("./Art")
local Ink = require("./Ink")
local Place = require("./Place")
local Shape = require("./Shape")
local Stage = require("./Stage")
local Tag = require("./Tag")
local Store = require("../Store")

type Ctx = Store.Ctx
type Strand = { whole: Ink.Cord, left: Ink.Cord, right: Ink.Cord }
type Flying = { face: Frame, edge: Frame, x: number, y: number, vx: number, vy: number, start: number }

local Status = {}

local EDGE = 10
local HINT = 30 -- размер букв подсказки
local NOTICE = 2.5
local FLY = 1.3

local root: Frame? = nil
local unit = 1
local buttons: { { whole: Frame, crack: Frame, threads: Frame, x: number, y: number } } = {}
local flying: { Flying } = {}
local cracked: number? = nil
local cloth: Frame? = nil
local clothFor = 0
local clock: { holder: Frame, x: number, band: Path2D, hand: Path2D, cx: number, cy: number, s: number }? = nil
local clockStep = -1
local tub: { holder: Frame, sum: TextLabel, y: number }? = nil
local lastSum = 0
local bounceAt = 0
local gong: { holder: Frame, votes: { Frame }, empty: { Frame } }? = nil
local gongFor = 0
local hint: Tag.Tag? = nil
local notice: { key: string, left: number, last: number }? = nil -- ответ на нажатие: показать, как только место свободно
local noticeAt = 0
local rope: { holder: Frame, strands: { Strand }, x: number, y: number, have: number }? = nil
local kickAt = 0
local width, height = 0, 0

local edge: Ink.Picture = {
	{ round = { 50, 50, 13, 42 }, fill = "leatherDark", ink = 7 },
}

-- Полоса охры с кожаным кантом и строчкой: кусок куртки моржа.
local function strip(parent: Instance, x: number, y: number, w: number, h: number): Frame
	local holder = Ink.holder(parent, "Coat", x, y, w, h, 2)
	local m = 4
	local bite = h * 0.16
	Ink.paint(holder, {
		{
			d = `M{m} {m} C{w * 0.3} {m - 2} {w * 0.7} {m + 2} {w - m} {m} C{w - m - bite} {h * 0.35} {w - m - bite} {h * 0.6} {w - m} {h - m} C{w * 0.7} {h - m + 2} {w * 0.3} {h - m - 2} {m} {h - m} Z`,
			fill = "ochre",
			shade = "mustard",
			cut = { 0, h * 0.24 },
			ink = 4.4,
		},
		{ d = `M{m} {m} L{m + h * 0.16} {m} L{m + h * 0.16} {h - m} L{m} {h - m} Z`, fill = "leather", ink = 3 },
	}, 1)
	-- строчка
	for i = 0, math.floor((w - h * 0.55) / 11) do
		local sx = m + h * 0.3 + i * 11
		if sx + 6 < w - bite - m then
			Ink.path(holder, Ink.color.mustard, 1.6, 40, { sx, m + 6, sx + 6, m + 6.4 })
		end
	end
	return holder
end

local function buildButtons(count: number)
	if cloth then
		cloth:Destroy()
	end
	buttons = {}
	clothFor = count
	local size = 34 * unit
	local h = math.round(48 * unit)
	local w = math.round(h * 0.42 + count * size * 1.16 + 12 * unit)
	local holder = strip(root :: Frame, EDGE, 6, w, h)
	cloth = holder
	for i = 1, count do
		local x, y = h * 0.34 + (i - 1) * size * 1.16, (h - size) / 2
		local whole = Ink.draw(holder, Art.button, x, y, size / 100, 50)
		local crack = Ink.draw(holder, Art.crack, x, y, size / 100, 52)
		local threads = Ink.draw(holder, Art.threads, x, y, size / 100, 50)
		crack.Visible, threads.Visible = false, false
		table.insert(buttons, { whole = whole, crack = crack, threads = threads, x = x + EDGE, y = y + 6 })
	end
end

local function buildClock()
	local s = 74 * unit / 100
	local size = 100 * s
	local x = width - size - EDGE
	local holder = Ink.holder(root :: Frame, "Clock", x, 4, size, size, 2)
	Ink.paint(holder, Art.clock, s)
	local cx, cy = 50 * s, 52 * s
	local band = Ink.path(holder, Ink.color.gold, 6.4 * s, 60)
	local hand = Ink.path(holder, Ink.color.ink, 5 * s, 61)
	Ink.disc(holder, Ink.color.ink, cx, cy, 5 * s, 62)
	clock = { holder = holder, x = x, band = band, hand = hand, cx = cx, cy = cy, s = s }
	clockStep = -1
end

local function buildTub()
	local s = 42 * unit
	local y = 6 + 48 * unit + 6
	local holder = Ink.holder(root :: Frame, "Tub", EDGE, y, s + 90 * unit, s, 2)
	Ink.draw(holder, Art.tub, 0, -s * 0.15, s / 100, 1)
	local sum = Ink.text(holder, s + 8, 0, 90 * unit, s, math.round(38 * unit), Ink.color.cream, 2, 3)
	sum.TextXAlignment = Enum.TextXAlignment.Left
	tub = { holder = holder, sum = sum, y = y }
	lastSum = -1
end

-- Канат из четырёх прядей. Порванная прядь расходится, концы торчат в стороны.
local STRANDS = 4
local function buildRope(stage: Stage.Stage)
	local w, h = 280 * unit, 76 * unit
	local _, top = Place.action(stage.screen)
	local y = if stage.screen.touch then height - h - 24 else top - h - 62 * unit
	local holder = Ink.holder(root :: Frame, "Rope", (width - w) / 2, y, w, h, 4)
	local strands = {}
	for i = 1, STRANDS do
		local function at(k: number): number
			return h / 2 + math.sin(k * math.pi * 5 + i * math.pi / 2) * 11 * unit
		end
		local whole, left, right = {}, {}, {}
		for n = 0, 40 do
			table.insert(whole, w * n / 40)
			table.insert(whole, at(n / 40))
		end
		local flare = (i - (STRANDS + 1) / 2) * 15 * unit
		local cut = 0.36 + i * 0.03
		for n = 0, 16 do
			local k = n / 16
			local away = k * k * k * flare
			table.insert(left, w * cut * k)
			table.insert(left, at(cut * k) + away)
			table.insert(right, w - w * cut * k)
			table.insert(right, at(1 - cut * k) - away)
		end
		local tint = if i % 2 == 0 then Ink.color.rope else Ink.color.ropeDark
		local width0 = 11 * unit
		table.insert(strands, {
			whole = Ink.cord(holder, tint, width0, 2.4, i * 2, whole),
			left = Ink.cord(holder, tint, width0, 2.4, i * 2, left),
			right = Ink.cord(holder, tint, width0, 2.4, i * 2, right),
		})
	end
	rope = { holder = holder, strands = strands, x = (width - w) / 2, y = y, have = 0 }
	holder.Visible = false
end

local function showCord(cord: Ink.Cord, on: boolean)
	cord.under.Visible, cord.over.Visible = on, on
end

local function buildGong(need: number)
	if gong then
		gong.holder:Destroy()
	end
	gongFor = need
	-- в верхнем ряду сразу за пуговицами: посередине он закрывал и моржа, и пасть
	local s = 44 * unit
	local step = 24 * unit
	local w = s + 6 + need * step
	local plank = if cloth then cloth.Position.X.Offset + cloth.Size.X.Offset else EDGE
	local holder = Ink.holder(root :: Frame, "Gong", plank + 8, 8, w, s, 3)
	Ink.draw(holder, Art.action.gong, 0, 0, s / 100, 1)
	local votes, empty = {}, {}
	for i = 1, need do
		local x = s + 6 + (i - 1) * step
		table.insert(empty, Ink.draw(holder, Art.mallet, x, s * 0.24, 28 * unit / 100, 2, { rope = "dim", ropeDark = "dimDark", plank = "dimDark" }))
		table.insert(votes, Ink.draw(holder, Art.mallet, x, s * 0.24, 28 * unit / 100, 3))
	end
	gong = { holder = holder, votes = votes, empty = empty }
end

function Status.build(stage: Stage.Stage)
	if root then
		root:Destroy()
	end
	flying, gong, cloth = {}, nil, nil
	gongFor, clothFor = 0, 0
	unit = stage.screen.unit
	width, height = stage.screen.w, stage.screen.h
	root = Ink.holder(stage.hud, "Status", 0, 0, width, height, 1)
	hint = Tag.new(root :: Frame, "Hint", "hint", 3)
	buildClock()
	buildTub()
	buildRope(stage)
end

local function pop(i: number)
	local b, home = buttons[i], root
	if not b or not home then
		return
	end
	local size = 46 * unit
	local faceUp = Ink.draw(home, Art.button, b.x, b.y, size / 100, 9)
	local edgeOn = Ink.draw(home, edge, b.x, b.y, size / 100, 9)
	table.insert(flying, { face = faceUp, edge = edgeOn, x = b.x, y = b.y, vx = 190 * unit, vy = -120 * unit, start = os.clock() })
end

function Status.start(ctx: Ctx)
	ctx.store:onEvent("caught", function(e)
		local run = ctx.store.snapshot.run
		if not run then
			return
		end
		if e.button then
			-- снимок может прийти и раньше, и позже события: отлетает первая из ещё целых на экране
			for i = #buttons, 1, -1 do
				if buttons[i].whole.Visible or i == run.buttons + 1 then
					pop(i)
					break
				end
			end
		else
			cracked = run.buttons
		end
	end)
	ctx.store:changed("run", function(run, before)
		if before == nil or run.id ~= before.id then
			cracked = nil
		end
	end)
end

-- Почему нажатие ничего не дало. Пока говорит морж, ответ ждёт, но не дольше четырёх секунд.
function Status.notice(key: string, now: number)
	if not notice or notice.key ~= key then
		notice, noticeAt = { key = key, left = NOTICE, last = now + 4 }, now
	end
end

-- Одна строка вверху. quiet — место занято репликой моржа.
function Status.hint(stage: Stage.Stage, text: string?, quiet: boolean, now: number)
	local tag, n = hint, notice
	if not tag then
		return
	end
	if n then
		if quiet then
			noticeAt = now
		else
			n.left -= now - noticeAt
			noticeAt = now
			text = stage.say(n.key)
		end
		if n.left <= 0 or (quiet and now > n.last) then
			notice = nil
		end
	end
	tag.holder.Visible = text ~= nil and not quiet
	if text and not quiet and Tag.set(tag, { text }, HINT * unit) then
		Tag.place(tag, (width - tag.w) / 2, 6)
	end
end

local function finishOf(ctx: Ctx, me: Store.PlayerState?): (number?, number?)
	local s = ctx.store.snapshot
	local run = s.run
	if me and me.state == "hold" and me.holdFinish then
		return me.holdFinish - 45, me.holdFinish
	elseif s.result then
		return (run and run.start), s.result.finish
	end
	return run and run.start, run and run.finish
end

local function stepClock(ctx: Ctx, me: Store.PlayerState?, now: number)
	local c = clock
	if not c then
		return
	end
	local start, finish = finishOf(ctx, me)
	c.holder.Visible = start ~= nil and finish ~= nil
	if not start or not finish then
		return
	end
	local left = math.clamp((finish - now) / math.max(1, finish - start), 0, 1)
	local last = finish - now < 10
	-- перерисовываем ход стрелки несколько раз в секунду, а не каждый кадр
	local step = math.floor(left * 240)
	if step ~= clockStep then
		clockStep = step
		local a = -left * math.pi * 2
		c.band.Visible = left > 0.01
		if left > 0.01 then
			Ink.setLine(c.band, Shape.arc(c.cx, c.cy, 39 * c.s, a, 0))
		end
		c.band.Color3 = if last then Ink.color.rust else Ink.color.gold
		Ink.setLine(c.hand, { c.cx, c.cy, c.cx + math.sin(a) * 25 * c.s, c.cy - math.cos(a) * 25 * c.s })
	end
	local jitter = if last and not Stage.calm() then math.round(math.sin(now * 40) * 2) else 0
	c.holder.Position = UDim2.fromOffset(math.round(c.x) + jitter, 4)
end

local function stepFlying()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local t = os.clock() - f.start
		if t > FLY then
			f.face:Destroy()
			f.edge:Destroy()
			table.remove(flying, i)
			continue
		end
		local at = UDim2.fromOffset(math.round(f.x + f.vx * t), math.round(f.y + f.vy * t + 460 * unit * t * t))
		f.face.Position, f.edge.Position = at, at
		local flat = math.floor(t * 9) % 2 == 0
		f.face.Visible, f.edge.Visible = flat, not flat
	end
end

function Status.step(ctx: Ctx)
	local s = ctx.store.snapshot
	local run, me = s.run, ctx.store:me()
	if not root or not run then
		return
	end
	local now = ctx.store.now()
	local result = run.phase == "result"
	root.Visible = not result
	stepFlying()
	if result then
		return
	end

	if clothFor ~= run.buttonsMax then
		buildButtons(run.buttonsMax)
	end
	for i, b in buttons do
		b.whole.Visible = i <= run.buttons
		b.threads.Visible = i > run.buttons
		b.crack.Visible = i == cracked and i <= run.buttons
	end

	stepClock(ctx, me, now)

	local t, sum = tub, if s.tub then s.tub.sum else 0
	if t then
		t.holder.Visible = sum > 0
		if sum ~= lastSum then
			if lastSum >= 0 and sum > lastSum then
				bounceAt = os.clock()
			end
			lastSum = sum
			t.sum.Text = tostring(sum)
		end
		local k = math.max(0, 1 - (os.clock() - bounceAt) / 0.35)
		t.holder.Position = UDim2.fromOffset(EDGE, math.round(t.y + math.sin(k * math.pi) * 7))
	end

	local g = run.gong
	if g and g.need > 1 then
		if gongFor ~= g.need or not gong then
			buildGong(g.need)
		end
		for i, vote in (gong :: any).votes do
			vote.Visible = i <= g.have
		end
	end
	if gong then
		gong.holder.Visible = g ~= nil and g.need > 1
	end

	local r, pull = rope, me and me.rope
	if r then
		r.holder.Visible = pull ~= nil
		if pull then
			local torn = math.floor(pull.have / math.max(1, pull.need) * STRANDS + 1e-6)
			for i, strand in r.strands do
				showCord(strand.whole, i > torn)
				showCord(strand.left, i <= torn)
				showCord(strand.right, i <= torn)
			end
			if pull.have ~= r.have then
				r.have = pull.have
				kickAt = os.clock()
			end
			local kick = math.max(0, 1 - (os.clock() - kickAt) / 0.12)
			r.holder.Position = UDim2.fromOffset(math.round(r.x + kick * 7), math.round(r.y))
		end
	end
end

return Status
