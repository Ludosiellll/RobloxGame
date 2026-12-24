--!strict
-- Меню: каждая клавиша сразу говорит, что внутри сейчас.
local Social = require("../Social")
local State = require("../State")
local Story = require("@game/ReplicatedStorage/Shared/data/Story") :: any
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local t = State.now()
	local rung = Story.at(me.rung)
	local goods = 0
	for _ in me.goods or {} do
		goods += 1
	end
	local place = nil
	for i, x in if State.week then State.week.top else {} do
		if x.user == State.user then
			place = i
		end
	end
	local list = {
		{ "album", "album", "Альбом", tr("бойцов: {n}", { n = #me.album }) },
		{ "ladder", "ladder", "Лестница", tr(rung.nick) },
		{ "daily", "day", "Задание дня", if me.daily.done then tr("решено") else tr("награда {n}", { n = 150 }), not me.daily.done and me.gen >= 5 },
		{ "week", "war", "Неделя", if place then tr("ты на {n} месте", { n = place }) else tr("твои очки: {n}", { n = me.points }) },
		{ "gift", "gift", "Подарок дня", if t >= me.daily.gift then tr("можно забрать") else Ui.clock(me.daily.gift - t), t >= me.daily.gift },
		{ "cage", "cage", "Клетка", if me.prisoner then me.prisoner.nick elseif me.gen >= 4 then tr("пусто") else tr("с поколения {n}", { n = 4 }) },
		{ "looks", "crown", "Облики", tr("ИИ, база, победа") },
		{ "shop", "shop", "Лавка", if goods > 0 then tr("товаров: {n}", { n = goods }) else tr("пока закрыта") },
		{ "codes", "code", "Код", tr("ввести код") },
		{ "invite", "friend", "Позвать друга", tr("играть вместе") },
		{ "settings", "gear", "Настройки", tr("звук, ИИ") },
	}
	-- два ряда: сверху пять главных, снизу шесть
	local gap = 8
	local rows = { 5, 6 }
	local h = math.min(150, (P.h - gap) / 2)
	local i = 0
	for r, n in rows do
		local w = (P.w - gap * (n - 1)) / n
		for k = 1, n do
			i += 1
			local x = list[i]
			local b = Ui.button(P.f, (k - 1) * (w + gap), (r - 1) * (h + gap), w, h, "", "plain", function()
				if x[1] == "invite" then
					Social.invite()
				else
					P.open(x[1])
				end
			end, { name = "menu-" .. x[1] :: any })
			local cap = b:FindFirstChild("Cap") :: Frame
			Ui.icon(cap, 14, 14, 38, x[2] :: any, State.color())
			Ui.text(cap, 14, h - 60, w - 20, 26, tr(x[3] :: any), Ui.fit(tr(x[3] :: any), w - 24, 18, "bold", 13), C.text, "bold")
			Ui.text(cap, 14, h - 36, w - 20, 20, x[4] :: any, Ui.fit(x[4] :: any, w - 24, 14, "body", 11), if x[5] then State.color() else C.dim)
		end
	end
end

return { title = "Меню", draw = draw }
