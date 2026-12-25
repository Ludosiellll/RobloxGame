--!strict
-- «Мой плакат»: живой пример, какие слова можно, сколько висит. Куплено — поле слова открыто сразу, пример меняется, пока пишешь.
local Prompt = require("../Prompt")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local State = require("../State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local LONG = 24 -- как Poster.LONG сервера
local draft = ""
local look = function(_text: string) end -- меняет пример на открытой странице

-- Плакат над головами толпы. Возвращает функцию, которая меняет слово.
local function placard(parent: Frame, w: number, h: number): (string) -> ()
	local f = Ui.frame(parent, 0, 0, w, h, State.deep(), 6, { Name = "Placard", ClipsDescendants = true })
	local head = math.min(h * 0.3, 64)
	for i = -2, 2 do
		Ui.frame(f, w / 2 + i * head * 1.35 - head / 2, h - head * (if i % 2 == 0 then 0.8 else 0.62), head, head, C.plate2, head / 2)
	end
	Ui.frame(f, w / 2 - 5, h * 0.3, 10, h * 0.7, C.wood, 2)
	local bw, bh = math.min(w - 32, h * 1.9), h * 0.58
	local b = Ui.sticker(f, (w - bw) / 2, h * 0.08, bw, bh, -2)
	local label = Ui.text(b, 10, 4, bw - 20, bh - 8, "", 20, C.ink, "mono", { Name = "Say", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	return function(text: string)
		local size = 64
		while size > 20 and (Ui.lines(text, size, "mono", bw - 24) * size * 1.2 > bh - 10 or Ui.lines(text, size, "mono", bw - 24) > #text:split(" ")) do
			size -= 2
		end
		label.Text, label.TextSize = text, size
	end
end

local function draw(P: any)
	local me = State.me
	local mine = ((me.credits or {}).poster or 0) > 0
	local good = (me.goods or {}).poster
	local now = me.poster
	P.title(tr("Мой плакат"))
	local _, H = Ui.size()
	local h = if mine then math.min(P.h, H - 176 - P.f.Position.Y.Offset) else P.h
	local lw = math.floor(math.min(P.w * 0.5, h * 2.2))
	local set = placard(P.f, lw, h)
	local x = lw + 20
	local w = P.w - x
	local sample = if now then now.text else tr("огненный кот")
	set(if draft ~= "" then draft else sample)
	local rule = tr("Одно или два слова из словаря игры. Имена и выдуманные слова не подойдут.")
	local tall = Ui.lines(rule, 20, "bold", w - 4) * 24 + 4
	local hint = Ui.text(P.f, x, 0, w, tall, rule, 20, C.text, "bold", { Name = "Rule", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local term = if now then tr("Сейчас висит «{w}», ещё дней: {n}", { w = now.text, n = math.max(1, math.ceil((now.till - State.now()) / 86400)) }) else tr("Висит неделю во всех твоих боях.")
	Ui.text(P.f, x, tall + 8, w, math.max(24, h - tall - 8 - (if mine then 0 else 84)), term, 20, C.dim, "bold", { Name = "Term", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	if not mine then
		Ui.button(P.f, x, P.h - 74, math.min(w, 280), 74, if good then `{tr("Повесить")}  \u{E002}{good.price}` else tr("Лавка пока закрыта"), "main", function()
			if good then
				State.go("shop", "poster")
			end
		end, { name = "poster-buy", size = 24, off = not good })
		return
	end
	look = function(text: string)
		draft = text
		local clean = Text.clean(text, LONG)
		set(if clean ~= "" then clean else sample)
		local bad = clean ~= "" and not Public.whole(clean)
		hint.Text = if bad then tr("Такого слова в словаре нет. Возьми другое.") else rule
		hint.TextColor3 = if bad then C.bad else C.text
	end
	look(draft)
	if Prompt.is("poster") then
		return -- страница перерисовалась, поле и клавиатура на месте
	end
	Prompt.open({ kind = "poster", title = tr("Слово на плакат"), words = 2, limit = LONG, text = draft, button = tr("Повесить"), keep = function(text: string)
		look(text)
	end, send = function(text: string)
		draft = text
		State.go("use", "poster", text)
		P.close()
	end, back = P.close })
end

return { title = "Мой плакат", draw = draw }
