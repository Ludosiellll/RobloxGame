--!strict
-- Неделя: пять ИИ тянут каждая свою полосу, рядом двадцать лучших людей.
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local wk = State.week or { war = {}, top = {}, till = State.now() + 86400 }
	P.title(tr("Неделя войны"))
	local lw = P.w * 0.55
	local order = table.clone(Factions.list)
	table.sort(order, function(a, b)
		return (wk.war[a] or 0) > (wk.war[b] or 0)
	end)
	local most = math.max(1, wk.war[order[1]] or 0)
	local rh = math.min(52, (P.h - 54) / 5)
	for i, ai in order do
		local a = Factions[ai]
		local y = (i - 1) * rh
		local color = Color3.fromHex(a.color)
		local n = wk.war[ai] or 0
		local own = ai == me.ai
		Ui.frame(P.f, 0, y, lw, rh - 6, C.plate2, 4)
		local bar = Ui.frame(P.f, 0, y, math.max(8, lw * n / most), rh - 6, color, 4)
		bar.BackgroundTransparency = if own then 0 else 0.45
		local wide = lw * n / most > 230
		Ui.text(P.f, 16, y, 200, rh - 6, a.name, 20, if wide and own then C.ink else C.text, "black")
		Ui.text(P.f, lw - 130, y, 118, rh - 6, Ui.num(n), 18, if n / most > 0.95 and own then C.ink else C.text, "bold", Ui.RIGHT)
	end
	local foot = Ui.text(P.f, 2, P.h - 44, lw, 40, "", 15, C.dim, "body", { TextWrapped = true })
	P.tick(function()
		local left = wk.till - State.now()
		foot.Text = tr("Бой с человеком приносит очки твоей ИИ. До конца недели {t}. Победившей достанется корона.", { t = if left > 86400 then tr("{d} дн. {h} ч", { d = left // 86400, h = left % 86400 // 3600 }) else Ui.clock(left) })
	end)
	local x = lw + 20
	local w = P.w - x
	local list = Ui.make("ScrollingFrame", P.f, { Name = "Top", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, P.h - 50), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, #wk.top * 32), ScrollBarThickness = 3, ScrollBarImageColor3 = C.dim, ScrollingDirection = Enum.ScrollingDirection.Y })
	local mine = false
	for i, r in wk.top do
		local own = r.user == State.user
		mine = mine or own
		local row = Ui.frame(list, 0, (i - 1) * 32, w - 8, 30, if own then State.color() else nil, 4)
		local ink = if own then C.ink else C.text
		Ui.text(row, 8, 0, 30, 30, tostring(i), 16, if own then C.ink elseif i <= 3 then State.color() else C.dim, "black")
		Ui.text(row, 42, 0, w - 130, 30, r.nick, 16, ink, "bold")
		Ui.text(row, w - 88, 0, 72, 30, Ui.num(r.points), 16, ink, "bold", Ui.RIGHT)
	end
	if #wk.top == 0 then
		Ui.text(P.f, x, 0, w, P.h - 60, tr("На этой неделе ещё никто не дрался с людьми. Будешь первым?"), 18, C.dim, "bold", { TextWrapped = true })
	end
	local row = Ui.frame(P.f, x, P.h - 44, w - 8, 38, C.plate2, 4)
	Ui.text(row, 12, 0, w - 110, 38, if mine then tr("Ты в таблице") else tr("Твои очки"), 16, C.dim, "bold")
	Ui.text(row, w - 100, 0, 80, 38, Ui.num(me.points), 18, C.text, "black", Ui.RIGHT)
end

return { title = "Неделя войны", draw = draw }
