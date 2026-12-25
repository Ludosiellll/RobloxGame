--!strict
-- Тосты: один за раз и только на свободном месте. Со значком — новость, она ждёт места и конца реплики ИИ. Без значка — ответ на нажатие, он виден сразу.
local Call = require("./Call")
local Panels = require("./Fight/Panels")
local State = require("./State")
local Style = require("./Style")
local Ui = require("./Ui")
local Words = require("./Fight/Words")

local C = Ui.C
local Toast = {}
local LIFE, SHORT = 3.4, 2.4 -- сколько висит; короче, если за ним ждут другие
local over = Ui.layer("Over", 20)

type Item = { text: string, icon: string?, at: number }
type Place = { l: number, r: number, y: number, h: number, page: boolean, cover: boolean? }
local queue: { Item } = {}
local now: { item: Item, frame: Frame, t: number, key: string, cover: boolean, out: number? }? = nil

Toast.card = false -- слева сверху карточка предложения (Offer): тост встаёт ниже
Toast.held = false -- говорит напарник: новость подождёт, ставит Talk
-- Страница говорит, где на её верхней строке свободно: от названия до кошелька или крестика. Ставит Hud.
Toast.room = nil :: (() -> (number, number, number, TextLabel))?

-- Свободная строка во время боя, пока пишут промпт: под плашкой, условием и чужим прошлым промптом. Там же полоса общего раунда.
function Toast.line(s: any, i: number): number
	return if s.cond or s.sides[3 - i].last then 134 else 70
end

local function place(item: Item): Place?
	local W = Ui.size()
	local on, me: any = State.screen, State.me
	if on == "page" then
		local room = Toast.room
		if not room then
			return nil
		end
		local l, r, h = room()
		return { l = l, r = r, y = 0, h = h, page = true }
	elseif on == "write" then
		local s, i = State.own()
		return if s and i and not item.icon then { l = 12, r = W - 12, y = Toast.line(s, i), h = 90, page = false } else nil
	elseif on == "fight" then
		local s = State.own()
		if Panels.kind == "done" then -- на итоге полос жизни нет: встаём у верхнего края, под карточкой предложения, и не касаемся плашки
			if item.icon then
				return nil
			end
			local y = if Toast.card then 88 else 12
			return { l = 110, r = W - 110, y = y, h = select(2, Ui.size()) - Panels.high - 8 - y, page = false }
		end
		return if not item.icon and (not s or s.state == "done" or s.state == "after") then { l = 110, r = W - 110, y = Words.top + 3, h = 90, page = false } else nil
	elseif on ~= "base" or not me then
		return { l = 12, r = W - 12, y = 72, h = 90, page = false }
	end
	local boss = State.yard and (State.yard :: any).boss
	if me.busy == "boss" and boss and boss.state ~= "gather" then
		return { l = 90, r = W - 90, y = Words.top + 6, h = 90, page = false }
	elseif Call.on() then
		return if item.icon then nil else { l = 12, r = W - 284, y = 150, h = 90, page = false }
	end
	-- справа записка, слева бывает обида
	local left = if me.grudge and me.grudge.till > State.now() then 266 elseif Toast.card then 390 else 12
	if W - 284 - left < 250 then
		return { l = 12, r = W - 284, y = if left > 12 then 212 else 72, h = 120, page = false }
	end
	return { l = left, r = W - 284, y = 72, h = 120, page = false }
end
-- Раскладка: где рамка и сколько строк. nil — сейчас негде.
local function fit(item: Item): (Place?, number, number)
	local p = place(item)
	if not p then
		return nil, 0, 0
	end
	local pad = if item.icon then 63 else 34
	local function try(l: number): (number, number, boolean)
		local lines, wide = Ui.lines(item.text, 20, "bold", math.min(p.r - l, 660) - pad)
		local w, h = wide + pad, lines * 26 + (if p.page then 12 else 18)
		return w, h, w <= p.r - l and h <= p.h
	end
	local w, h, good = try(p.l)
	if not good and p.page and not item.icon then -- ответ важнее названия: на три секунды ложится вместо него
		p.l, p.cover = select(1, Ui.top()), true
		w, h, good = try(p.l)
		good = true
	end
	if not good and item.icon then
		return nil, 0, 0
	end
	return p, w, h
end

local function title(show: boolean)
	local room = Toast.room
	if room then
		local _, _, _, label = room()
		if label.Parent then
			label.Visible = show
		end
	end
end
local function draw(item: Item, p: Place, w: number, h: number): Frame
	local W = Ui.size()
	local x = if p.page then p.l else math.clamp((W - w) / 2, p.l, math.max(p.l, p.r - w))
	local f = Ui.board(over, x, if p.page then (p.h - h) / 2 else p.y, w, h, if item.icon then "yellow" else "white", { name = "Toast", tilt = if p.page then 0 else -0.5 })
	local pad = if item.icon then 45 else 16
	if item.icon then
		if Style.toy[item.icon] then
			Ui.toy(f, 6, h / 2 - 20, 36, Style.toy[item.icon])
		else
			Ui.icon(f, 13, h / 2 - 14, 24, item.icon, C.ink)
		end
	end
	Ui.text(f, pad, 0, w - pad - 12, h - 3, item.text, 20, C.text, "bold", { TextWrapped = true })
	return f
end
local function drop()
	if now then
		now.frame:Destroy()
		if now.cover then
			title(true)
		end
		now = nil
	end
end
local function where(): string
	local W, H = Ui.size()
	local l, r = 0, 0
	if State.screen == "page" and Toast.room then
		l, r = Toast.room()
	end
	return `{State.screen}{W}{H}{l // 8}{r // 24}{Call.on()}{Toast.card}{if Panels.kind == "done" then Panels.high else 0}`
end
local function show(item: Item, t: number): boolean
	local p, w, h = fit(item)
	if not p then
		return false
	end
	local f = draw(item, p, w, h)
	now = { item = item, frame = f, t = t, key = where(), cover = p.cover == true }
	if t == 0 then
		local at = f.Position
		f.Position = at - UDim2.fromOffset(0, 70)
		Ui.tween(f, 0.3, { Position = at }, Enum.EasingStyle.Back)
	end
	return true
end

-- Есть ли тост на экране: напарник и окна тогда молчат.
function Toast.on(): boolean
	return now ~= nil
end
function Toast.reset()
	drop()
	table.clear(queue)
end
function Toast.step(dt: number)
	local n = now
	if n then
		n.t += dt
		if n.cover then
			title(false)
		end
		if n.out then
			if n.t > n.out then
				drop()
			end
		elseif n.key ~= where() then -- экран сменился: место другое
			local item, t = n.item, n.t
			drop()
			if not show(item, t) and item.icon then
				table.insert(queue, 1, item)
			end
		elseif n.t > (if #queue > 0 then SHORT else LIFE) then
			n.out = n.t + 0.25
			Ui.tween(n.frame, 0.24, { Position = n.frame.Position - UDim2.fromOffset(0, 130) })
		end
	end
	if now then
		return
	end
	for i, item in queue do
		if not item.icon and os.clock() - item.at > 6 then
			table.remove(queue, i) -- ответ опоздал
			return
		elseif not (item.icon and Toast.held) and show(item, 0) then
			table.remove(queue, i)
			return
		end
	end
end
function Toast.say(text: string, icon: string?)
	for i = #queue, 1, -1 do
		if queue[i].text == text or not icon and not queue[i].icon then
			table.remove(queue, i)
		end
	end
	local n = now
	if n and n.item.text == text and not n.out then
		n.t = math.min(n.t, 0.4)
		return
	end
	table.insert(queue, if icon then #queue + 1 else 1, { text = text, icon = icon, at = os.clock() })
	if #queue > 6 then
		table.remove(queue)
	end
	if n and not icon then -- ответ не ждёт: недочитанная новость вернётся после него
		local item, early = n.item, n.t < 1.5 and not n.out
		drop()
		if item.icon and early then
			table.insert(queue, 2, item)
		end
	end
	Toast.step(0)
end

return Toast
