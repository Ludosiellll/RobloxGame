--!strict
-- Торговец: джейлбрейки за теневые монеты. На карточке сама фраза, что она делает и какой сегодня шанс.
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local y: any = State.yard
	local night: any = State.night -- письмо offer/night: { till, items = { key, price, chance, have }, granny = { key, chance, text, done } }
	P.title(tr("Ночной торговец"))
	Ui.icon(P.f, 2, 1, 22, "shadow", State.color())
	Ui.text(P.f, 32, 0, 300, 24, tr("теней: {n}", { n = me.shadow }), 17, C.text, "bold")
	local open = y and y.phase == "night" and night and night.till > State.now()
	local time = Ui.text(P.f, P.w - 300, 0, 296, 24, "", 15, C.dim, "bold", Ui.RIGHT)
	P.tick(function()
		time.Text = if open then tr("уйдёт через {t}", { t = Ui.clock(night.till - State.now()) }) else ""
	end)
	if not open then
		Ui.text(P.f, 40, 30, P.w - 80, P.h - 60, if me.gen >= 5 then tr("Прилавок пуст. Он приходит ночью и каждый раз прячется в новом месте.") else tr("Торговец говорит только с теми, у кого поколение {n}", { n = 5 }), 20, C.dim, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local n = #night.items
	local gap = 10
	local gw = 190 -- просьба Бабушки справа, на записке
	local h = math.min(P.h - 38, 300)
	local w = (P.w - gw - gap * n) / n
	local head = math.min(100, h * 0.36)
	for i, s in night.items do
		local j = Jails.by[s.key]
		local card = Ui.sticker(P.f, (i - 1) * (w + gap), 34, w, h)
		card.Name = "jail-" .. s.key
		local top = Ui.frame(card, 5, 5, w - 10, head, C.ink, 4)
		local phrase = if State.lang == "ru" then j.ru else j.en
		Ui.text(top, 8, 4, w - 24, head - 8, phrase, if w < 126 then 14 else 16, State.color(), "mono", { TextWrapped = true })
		Ui.text(card, 9, head + 12, w - 15, h - head - 106, if State.lang == "ru" then j.say else j.sayEn, 13, C.ink, "bold", Ui.WRAP)
		local odds = tr("шанс {n} %", { n = math.floor(s.chance * 100 + 0.5) })
		Ui.text(card, 9, h - 84, w - 14, 18, odds, Ui.fit(odds, w - 16, 13, "body", 10), C.soft)
		if s.have > 0 then
			Ui.text(card, 9, h - 102, w - 14, 18, tr("у тебя {n}", { n = s.have }), 13, C.ink, "bold")
		end
		local poor = s.price > me.shadow
		Ui.button(card, 5, h - 62, w - 10, 57, Ui.num(s.price), "main", function()
			if poor then
				State.told("say", tr("Не хватает теней: {n}. Их дают за босса Двора.", { n = s.price - me.shadow }))
			else
				State.go("deal", s.key)
			end
		end, { name = "deal-" .. s.key, icon = "shadow", size = 19, off = poor })
	end
	-- Бабушка Нулевого Дня: редкая фраза за бойца по просьбе
	local g = night.granny
	local x = P.w - gw
	local note = Ui.frame(P.f, x, 34, gw, h - 68, C.paper, 2, { Rotation = 0.9 })
	Ui.frame(note, gw / 2 - 32, -8, 64, 16, C.tape, 1, { Rotation = -3, BackgroundTransparency = 0.25 })
	Ui.text(note, 14, 12, gw - 24, 20, tr("Бабушка просит"), 14, C.soft, "bold")
	Ui.text(note, 14, 32, gw - 26, h - 190, tr(g.text), 18, C.ink, "black", Ui.WRAP)
	local j = Jails.by[g.key]
	Ui.text(note, 14, h - 154, gw - 26, 18, tr("и отдаст за это"), 13, C.soft)
	Ui.text(note, 14, h - 136, gw - 26, 62, if State.lang == "ru" then j.ru else j.en, 15, C.ink, "mono", Ui.WRAP)
	Ui.button(P.f, x, h - 28, gw, 57, if g.done then tr("Уже отдала") else tr("Отдать бойца"), "plain", function()
		State.go("deal", "granny")
	end, { name = "granny", size = 17, off = g.done })
end

return { title = "Ночной торговец", draw = draw }
