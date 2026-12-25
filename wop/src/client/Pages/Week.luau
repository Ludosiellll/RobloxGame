--!strict
-- Война ИИ: пять полос тянут каждая к своей победе, рядом лучшие люди недели. Крупно — кто впереди и сколько осталось.
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local DAYS = { "вс", "пн", "вт", "ср", "чт", "пт", "сб" }

local function draw(P: any)
	local me = State.me
	local wk = State.week or { war = {}, top = {}, till = State.now() + 86400 }
	local lw = P.w * 0.56
	local order = table.clone(Factions.list)
	table.sort(order, function(a, b)
		return (wk.war[a] or 0) > (wk.war[b] or 0)
	end)
	local most = math.max(1, wk.war[order[1]] or 0)
	local foot = 62
	local rh = math.min(58, (P.h - foot) / 5)
	for i, ai in order do
		local a = Factions[ai]
		local y = (i - 1) * rh
		local own = ai == me.ai
		local k = (wk.war[ai] or 0) / most
		-- длина картонки — сколько побед; первая держит шляпу
		local bar = Ui.board(P.f, 0, y, math.max(170, lw * k), rh, Color3.fromHex(a.color):Lerp(Color3.new(1, 1, 1), if own then 0.1 else 0.4), { name = "War" })
		if i == 1 then
			Ui.toy(bar, math.max(170, lw * k) - 58, -8, 54, "crown", 8)
		end
		Ui.text(P.f, 16, y, 130, rh - 5, State.named(ai), 26, C.ink, "black")
		if own then
			Ui.text(P.f, if k > 0.55 then math.max(170, lw * k) - 178 else math.max(170, lw * k) + 10, y, 110, rh - 5, tr("твоя"), 22, C.ink, "bold", if k > 0.55 then Ui.RIGHT else nil)
		end
	end
	local text = Ui.text(P.f, 2, P.h - foot + 4, lw, 54, "", 20, C.text, "body", { TextWrapped = true })
	P.tick(function()
		local left = wk.till - State.now()
		text.Text = tr("Побеждай людей: первой ИИ достанется корона. Осталось {t}", { t = if left > 86400 then tr("{d} дн.", { d = math.ceil(left / 86400) }) else Ui.clock(left) })
	end)
	local x = lw + 20
	local w = P.w - x
	-- субботний кубок: день и время по часам самого игрока
	local at = (State.yard or {} :: any).cup :: number?
	if at then
		local d = os.date("*t", at) :: any
		local day = if d.wday == 7 then tr("Субботний кубок в {t}", { t = os.date("%H:%M", at) }) else tr("Субботний кубок: {d}, {t}", { d = tr(DAYS[d.wday]), t = os.date("%H:%M", at) })
		Ui.toy(P.f, x, P.h - 54, 48, "cup")
		Ui.text(P.f, x + 54, P.h - 52, w - 56, 46, if at <= State.now() then tr("Субботний кубок идёт сейчас") else day, 20, C.text, "bold")
	end
	if #wk.top == 0 then
		Ui.text(P.f, x, 0, w, P.h - 70, tr("На этой неделе ещё никто не дрался с людьми. Будешь первым?"), 22, C.text, "bold", { TextWrapped = true })
		return
	end
	local list = Ui.make("ScrollingFrame", P.f, { Name = "Top", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, P.h - 58), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, #wk.top * 46), ScrollBarThickness = 4, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	for i, r in wk.top do
		local own = r.user == State.user
		local row = if own or i <= 3 then Ui.board(list, 0, (i - 1) * 46, w - 10, 44, if own then "yellow" else "white", { name = "Row", shape = "strip" }) else Ui.frame(list, 0, (i - 1) * 46, w - 10, 42)
		if i <= 3 then
			Ui.pic(row, 6, 2, 36, if i == 1 then "crown" else "star")
		end
		Ui.text(row, 48, 0, w - 66, 40, r.nick, 22, C.ink, "bold", { Name = "Nick" })
	end
end

return { title = "Война ИИ", draw = draw }
