--!strict
-- Сезон: тридцать ступеней дорожкой. Крупно — следующая награда и сколько до конца. Награды выдаёт сервер сам, забирать не нужно.
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Season = require("@game/ReplicatedStorage/Shared/core/Season")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local STEPS = Season.STEPS

-- значок и имя награды
local function what(r: any): (string, string)
	if r.kind == "look" then
		for _, l in Goods.looks do
			if l.kind == r.look and l.key == r.key then
				return if l.kind == "title" then "crown" else "learn", if l.kind == "title" then tr("Титул «{t}»", { t = tr(l.name) }) else tr("Корпус «{t}»", { t = tr(l.name) })
			end
		end
	elseif r.kind == "jail" then
		local j = Jails.by[r.key]
		return "key", tr("Фраза «{w}»", { w = if State.lang == "ru" then j.ru else j.en })
	elseif r.kind == "shadow" then
		return "shadow", tr("Теневые монеты")
	end
	return "token", tr("Токены")
end

local function draw(P: any)
	local s = State.me.season
	if not s then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("Новый сезон скоро начнётся"), 24, C.text, "bold", Ui.MIDDLE)
		return
	end
	P.title(tr(s.name))
	local now = math.clamp(s.step, 0, STEPS)
	local next_ = now + 1
	-- вторая дорожка видна тому, у кого она есть или кому её можно купить
	local plus = Goods.id("plus") ~= nil and (s.has or (State.me.goods or {}).plus ~= nil) -- нет номера в Roblox — дорожки нет совсем
	-- что получу следующим
	local top = Ui.sticker(P.f, 0, 0, P.w, 142, 0, "yellow")
	local x, w = 152, P.w - 168
	if now >= STEPS then
		Ui.mark(top, 24, 26, 104, 92, "tick", C.good)
		Ui.text(top, x, 8, w, 90, tr("Все награды сезона твои"), 28, C.ink, "black", { TextWrapped = true })
	else
		local icon, name = what(Season.reward(s.n, next_, false))
		Ui.pic(top, 18, 10, 118, icon)
		Ui.text(top, x, 8, w, 28, tr("Следующая награда"), 20, C.ink, "bold")
		Ui.text(top, x, 36, w, 40, name, Ui.fit(name, w - 4, 32, "black", 20), C.ink, "black")
		local set, back = Ui.bar(top, x, 84, w, 14, C.blue)
		set(math.max(0.02, (s.points % Season.NEED) / Season.NEED));
		(back:FindFirstChild("Fill") :: Frame).Name = "Progress"
	end
	local time = Ui.text(top, x, 104, w, 30, "", 20, C.ink, "body")
	P.tick(function()
		local left = math.max(0, s.till - State.now())
		local t = { t = if left > 86400 then tr("{d} дн.", { d = math.ceil(left / 86400) }) else Ui.clock(left) }
		time.Text = if s.today >= Season.DAY and now < STEPS then tr("Сегодня хватит, продолжим завтра. Осталось {t}", t) else tr("Полоса растёт за бои. До конца сезона {t}", t)
	end)
	-- дорожка: пройденное с галочкой, следующая ступень выше остальных
	local size, gap = 92, 8
	local h = math.min(P.h - 160 - (if plus and not s.has then 66 else 0), 150)
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Position = UDim2.fromOffset(0, 154), Size = UDim2.fromOffset(P.w, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(STEPS * (size + gap), 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, CanvasPosition = Vector2.new(math.clamp((next_ - 3) * (size + gap), 0, math.max(0, STEPS * (size + gap) - P.w)), 0) })
	local go = list.CanvasPosition
	task.defer(function() -- Roblox может сбросить прокрутку, пока размеры не посчитаны
		list.CanvasPosition = go
	end)
	Ui.frame(list, 0, h / 2 - 3, STEPS * (size + gap) - gap, 6, C.line)
	Ui.frame(list, 0, h / 2 - 3, math.max(0, now * (size + gap) - gap), 6, C.ink)
	for i = 1, STEPS do
		local icon = what(Season.reward(s.n, i, false))
		local got, mine = i <= now, i == next_
		local side = if mine then math.min(h, 118) else math.min(h, 84)
		local box = Ui.board(list, (i - 1) * (size + gap) + (size - math.min(side, size)) / 2, (h - side) / 2, math.min(side, size), side, if mine then "yellow" elseif got then "white" else "card", { name = `step-{i}`, tilt = ({ -1.6, 1.2, 0.8, -1 })[i % 4 + 1] })
		local s_ = if mine then 78 else 58
		if got then
			Ui.mark(box, (math.min(side, size) - 52) / 2, (side - 50) / 2, 52, 46, "tick", C.good)
		else
			Ui.pic(box, (math.min(side, size) - s_) / 2, (side - s_) / 2 - 2, s_, icon)
		end
		if plus then
			local second = what(Season.reward(s.n, i, true))
			Ui.icon(box, math.min(side, size) - 26, side - 26, 22, if s.has then second else "lock", C.ink).Name = "Second"
		end
	end
	if plus and not s.has then
		Ui.button(P.f, P.w - 240, P.h - 60, 240, 60, tr("Вторая дорожка"), "plain", function()
			P.open("shop", "plus")
		end, { name = "plus", icon = "up" })
	end
end

return { title = "Сезон", draw = draw }
