--!strict
-- Лестница: слева следующий соперник тенью и его реплика, справа вся глава. Пройденная глава открывает страницу истории.
local Portrait = require("../Portrait")
local State = require("../State")
local Story = require("@game/ReplicatedStorage/Shared/data/Story") :: any
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local look: number? = nil -- какую главу листаем
local at = -1

local function draw(P: any)
	local me = State.me
	local now = Story.at(me.rung)
	if at ~= me.rung then
		-- босс побеждён: сначала страница истории его главы
		at, look = me.rung, if P.arg == "page" and now.ch > 1 then now.ch - 1 else nil
	end
	local ch: number = look or now.ch
	local chapter = Story.chapters[ch]
	local open = ch <= now.ch
	P.title(tr("Глава {n}. {name}", { n = ch, name = tr(chapter.name) }))

	-- слева: кто следующий, а в пройденной главе — страница истории
	local lw = P.w * 0.53
	local left = Ui.frame(P.f, 0, 0, lw, P.h - 76, C.plate2, 6, { ClipsDescendants = true })
	if ch == now.ch then
		local ph = P.h - 76
		local pw = math.min(210, lw * 0.44)
		Ui.frame(left, 0, 0, pw, ph, State.deep(now.ai))
		Portrait.prompt(left, now.prompts[1][if State.lang == "ru" then 1 else 2], now.ai, 0, 4, pw, ph - 8, { dark = true })
		local x, w = pw + 16, lw - pw - 28
		local nick = tr(now.nick)
		Ui.text(left, x, 10, w, 30, nick, Ui.fit(nick, w, 23, "black", 14), C.text, "black")
		Ui.text(left, x, 42, w, 44, tr(now.who), 14, C.dim, "body", Ui.WRAP)
		-- реплика — тем же шрифтом, что пишут ИИ
		Ui.text(left, x, 92, w, ph - 98, `— {tr(now.before)}`, 16, C.text, "mono", Ui.WRAP)
	else
		local page = if ch < now.ch then tr(chapter.page) else tr("Эта глава откроется, когда победишь босса предыдущей.")
		Ui.text(left, 18, 12, lw - 34, P.h - 100, page, 17, if ch < now.ch then C.text else C.dim, if ch < now.ch then "mono" else "body", Ui.WRAP)
	end
	Ui.button(P.f, 0, P.h - 66, lw, 62, if ch == now.ch then tr("Написать промпт") else tr("Вернуться к своей ступени"), if ch == now.ch then "main" else "plain", function()
		if ch == now.ch then
			P.close()
			State.go("story")
		else
			look = nil
			P.redraw()
		end
	end, { name = "fight", icon = if ch == now.ch then "pen" else nil, size = 21 })

	-- справа ступени главы, снизу вверх, босс наверху
	local x = lw + 16
	local w = P.w - x
	local n = #chapter.list
	local rh = math.min(46, (P.h - 66) / n)
	for i, r in chapter.list do
		local y = (n - i) * rh
		local won, mine = r.n <= me.rung, r.n == me.rung + 1
		local row = Ui.frame(P.f, x + (i - 1) * 7, y, w - (i - 1) * 7, rh - 4, if mine then State.color() else C.plate2, 4)
		local ink = if mine then C.ink elseif won then C.text else C.dim
		Ui.icon(row, 10, (rh - 4 - 22) / 2, 22, if won then "check" elseif r.boss then "boss" elseif mine then "next" else "lock", ink)
		local name = if won or mine or not r.boss then tr(r.nick) else tr("Босс: {name}", { name = tr(r.nick) })
		Ui.text(row, 42, 0, w - (i - 1) * 7 - 90, rh - 4, if open then name else "···", 16, ink, "bold")
		Ui.text(row, w - (i - 1) * 7 - 46, 0, 36, rh - 4, tostring(r.n), 15, ink, "bold", Ui.RIGHT)
	end
	Ui.button(P.f, x, P.h - 60, 60, 54, "", "plain", function()
		look = math.max(1, ch - 1)
		P.redraw()
	end, { icon = "back", name = "prev", off = ch == 1 })
	Ui.text(P.f, x + 60, P.h - 60, w - 120, 50, tr("глава {a} из {b}", { a = ch, b = #Story.chapters }), 16, C.dim, "bold", Ui.MIDDLE)
	Ui.button(P.f, x + w - 60, P.h - 60, 60, 54, "", "plain", function()
		look = math.min(#Story.chapters, ch + 1)
		P.redraw()
	end, { icon = "next", name = "next", off = ch == #Story.chapters })
end

return { title = "Лестница", draw = draw }
