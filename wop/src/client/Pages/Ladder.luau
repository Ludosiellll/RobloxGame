--!strict
-- Лестница: слева следующий соперник тенью и его реплика, справа вся глава. Пройденная глава открывает страницу истории.
local Climb = require("@game/ReplicatedStorage/Shared/core/Climb")
local Conds = require("@game/ReplicatedStorage/Shared/data/Conds")
local Portrait = require("../Portrait")
local State = require("../State")
local Story = require("@game/ReplicatedStorage/Shared/data/Story") :: any
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local look: number? = nil -- какую главу листаем
local at = -1

local function draw(P: any)
	local me = State.me
	local step = Climb.at(me.models or 0, me.rung)
	local now: any = step.foe
	if at ~= me.rung then
		-- босс побеждён: сначала страница истории его главы
		at, look = me.rung, if P.arg == "page" and step.ch > 1 then step.ch - 1 else nil
	end
	local ch: number = look or step.ch
	local chapter = Story.chapters[ch]
	local open = ch <= step.ch
	P.title(tr(chapter.name))
	-- прошёл всё — открыта бесконечная лестница
	local free = me.endless ~= nil and me.endless.open and ch == step.ch

	-- слева: кто следующий, а в пройденной главе — страница истории
	local lw = P.w * 0.56
	local ph = P.h - 80
	local left = Ui.board(P.f, 0, 0, lw, ph, "white", { name = "Foe" })
	if ch == step.ch then
		local pw = 170
		Ui.frame(left, 8, 8, pw - 8, ph - 20, C.blue, 2)
		Portrait.prompt(left, now.prompts[1][if State.lang == "ru" then 1 else 2], now.ai, 8, 10, pw - 8, ph - 24, { dark = true })
		local x, w = pw + 16, lw - pw - 26
		local nick = tr(now.nick)
		local lines = Ui.lines(nick, 26, "black", w)
		Ui.text(left, x, 8, w, lines * 33, nick, 26, C.text, "black", { TextWrapped = true })
		-- реплика — тем же шрифтом, что пишут ИИ
		local foot = 0
		if step.conds then
			-- «Новая модель»: условие своё в каждом раунде, видно заранее
			local names = {}
			for i, key in step.conds do
				names[i] = if State.lang == "ru" then Conds.by[key].ru else Conds.by[key].en
			end
			local text = tr("Условия: {list}", { list = table.concat(names, ", ") })
			foot = Ui.lines(text, 20, "bold", w) * 26
			Ui.text(left, x, ph - foot - 8, w, foot + 2, text, 20, C.red, "bold", { TextWrapped = true })
		end
		Ui.story(left, x, 12 + lines * 33, w, ph - lines * 33 - 26 - foot, `— {tr(now.before)}`, 24, C.text, "mono")
	else
		Ui.story(left, 18, 12, lw - 34, ph - 24, if ch < step.ch then tr(chapter.page) else tr("Эта глава откроется, когда победишь босса предыдущей."), 22, C.text, if ch < step.ch then "mono" else "bold")
	end
	local bw = if free then (lw - 10) / 2 else lw
	if me.rung >= Climb.LAST and ch == step.ch then
		bw = -10 -- всё пройдено: остаётся одна большая кнопка
	else
		Ui.button(P.f, 0, P.h - 70, bw, 66, if ch == step.ch then tr("Написать промпт") else tr("К моей ступени"), if ch == step.ch then "main" else "plain", function()
		if ch == step.ch then
			P.close()
			State.go("story")
		else
			look = nil
			P.redraw()
		end
	end, { name = "fight", icon = if ch == step.ch then "pen" else nil, size = 26, under = ch == step.ch })

	end
	if free then
		Ui.button(P.f, bw + 10, P.h - 70, if bw < 0 then lw else bw, 66, tr("Без конца"), if bw < 0 then "main" else "plain", function()
			P.open("endless")
		end, { name = "endless", icon = "ladder", size = 24, paint = "green" })
	end

	-- справа ступени главы, снизу вверх, босс наверху
	local x = lw + 16
	local w = P.w - x
	local n = #chapter.list
	local rh = math.min(50, (P.h - 70) / n)
	local order = Climb.order(me.models or 0)
	for i, place in chapter.list do
		local r = order[place.n] -- после «Новой модели» соперники перемешаны
		local won, mine = place.n <= me.rung, place.n == me.rung + 1
		local row = Ui.board(P.f, x + (if mine then 0 else 8), (n - i) * rh, w - (if mine then 0 else 16), rh + 2, if mine then "yellow" elseif won then "white" else "off", { name = "Rung", shape = "strip" })
		local ink = if mine then C.ink elseif won then C.text else C.quiet
		if won then
			Ui.mark(row, 8, (rh - 34) / 2, 30, 26, "tick", C.good)
		else
			Ui.icon(row, 11, (rh - 6 - 24) / 2, 24, if place.boss then "boss" elseif mine then "next" else "lock", ink)
		end
		local name = if open then tr(r.nick) else "···"
		Ui.text(row, 44, 0, w - 70, rh - 2, name, Ui.fit(name, w - 72, 22, "bold", 20), ink, "bold", { Name = "Nick" })
	end
	Ui.button(P.f, x, P.h - 64, w / 2 - 5, 60, "", "plain", function()
		look = math.max(1, ch - 1)
		P.redraw()
	end, { icon = "back", name = "prev", off = ch == 1, size = 24 })
	Ui.button(P.f, x + w / 2 + 5, P.h - 64, w / 2 - 5, 60, "", "plain", function()
		look = math.min(#Story.chapters, ch + 1)
		P.redraw()
	end, { icon = "next", name = "next", off = ch == #Story.chapters, size = 24 })
end

return { title = "Лестница", draw = draw }
