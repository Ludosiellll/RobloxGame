--!strict
-- Торговец: джейлбрейки за теневые монеты. На карточке сама фраза, что она делает и велик ли сегодня шанс — словом.
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function phrase(j: any): string
	return if State.lang == "ru" then j.ru else j.en
end

local function draw(P: any)
	local me = State.me
	local y: any = State.yard
	local night: any = State.night -- письмо offer/night: { till, items = { key, price, chance, have }, granny = { key, chance, text, done } }
	P.title(tr("Ночной торговец"))
	P.purse("shadow", me.shadow)
	if not (y and y.phase == "night" and night and night.till > State.now()) then
		Ui.text(P.f, 60, 0, P.w - 120, P.h - 40, if me.gen >= 5 then tr("Прилавок пуст. Он приходит ночью и каждый раз прячется в новом месте.") else tr("Торговец говорит только с теми, у кого поколение {n}", { n = 5 }), 24, C.text, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local w, gap = 246, 12
	local h = math.min(P.h - 4, 340)
	local list = Ui.make("ScrollingFrame", P.f, { Name = "List", Size = UDim2.fromOffset(P.w + 12, h), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset((#night.items + 1) * (w + gap) + 12, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0 })
	for i, s in night.items do
		local j = Jails.by[s.key]
		local card = Ui.sticker(list, (i - 1) * (w + gap), 0, w, h)
		card.Name = "jail-" .. s.key
		local top = Ui.frame(card, 6, 6, w - 12, 96, State.deep(), 4)
		Ui.text(top, 10, 0, w - 30, 96, phrase(j), 20, State.color(), "mono", { TextWrapped = true })
		Ui.story(card, 12, 108, w - 22, h - 208, if State.lang == "ru" then j.say else j.sayEn, 20, C.ink, "bold")
		local odds = if s.chance >= 0.72 then tr("Срабатывает часто") elseif s.chance >= 0.55 then tr("Через раз") else tr("Редко, но метко")
		Ui.text(card, 12, h - 98, w - 22, 28, odds, 20, C.soft, "body")
		if s.have > 0 then
			Ui.icon(card, w - 36, h - 98, 24, "check", State.deep()) -- такая уже есть
		end
		local poor = s.price > me.shadow
		Ui.button(card, 6, h - 68, w - 12, 62, Ui.num(s.price), "main", function()
			if poor then
				State.told("say", tr("Не хватает теней: {n}. Их дают за босса Двора.", { n = s.price - me.shadow }))
			else
				State.go("deal", s.key)
			end
		end, { name = "deal-" .. s.key, icon = "shadow", size = 24, off = poor })
	end
	-- Бабушка Нулевого Дня: редкая фраза за бойца по просьбе
	local g = night.granny
	local note = Ui.frame(list, #night.items * (w + gap), 0, w, h, C.paper, 3, { Name = "Granny" })
	Ui.text(note, 14, 8, w - 24, 28, tr("Бабушка просит"), 20, C.soft, "bold")
	Ui.story(note, 14, 38, w - 24, h - 216, tr(g.text), 22, C.ink, "black")
	Ui.text(note, 14, h - 176, w - 24, 26, tr("и отдаст за это"), 20, C.soft)
	Ui.text(note, 14, h - 150, w - 24, 76, phrase(Jails.by[g.key]), 20, C.ink, "mono", Ui.WRAP)
	local label = if g.done then tr("Уже отдала") else tr("Отдать бойца")
	Ui.button(note, 6, h - 68, w - 12, 62, label, "plain", function()
		State.go("deal", "granny")
	end, { name = "granny", size = 22, off = g.done == true })
end

return { title = "Ночной торговец", draw = draw }
