--!strict
-- Ночное слово: ИИ просит одно из трёх. Утром ткань снимают на базе, не здесь.
local State = require("../State")
local Portrait = require("../Portrait")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local me = State.me
	local n = me.night
	local lw = math.min(300, P.w * 0.36)
	local x = lw + 30
	local w = P.w - x - 6
	if n then
		-- силуэт бойца и часы до утра
		Portrait.prompt(P.f, n.word, me.ai, 0, 0, lw, P.h, { dark = true })
		local ripe = n.till <= State.now()
		Ui.text(P.f, x, 4, w, 40, if ripe then tr("Доучилась") else tr("Учится до утра"), 30, C.text, "black")
		local time = Ui.text(P.f, x, 48, w, 70, "", 56, State.color(), "black")
		P.tick(function()
			local left = n.till - State.now()
			time.Text = if left > 0 then Ui.clock(left) else tr("Пора смотреть")
		end)
		Ui.text(P.f, x, 122, w, 48, tr("Кто под тканью, увидишь утром. Он выйдет в бой бесплатно и добавит слову звезду."), 16, C.dim, "body", Ui.WRAP)
		if ripe then
			Ui.button(P.f, x, P.h - 76, 280, 66, tr("Сдёрнуть ткань"), "main", function()
				P.close()
				State.go("wake")
			end, { name = "wake", icon = "moon", size = 21 })
			return
		end
		if not me.nightPick or not ((me.credits or {}).night2 or (me.goods or {}).night2) then
			return
		end
	end
	if not me.nightPick then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("ИИ попросит слово с поколения {n}", { n = 4 }), 20, C.dim, "bold", Ui.MIDDLE)
		return
	end
	local second = n ~= nil
	if not second then
		P.title(tr("Какое слово выучить за ночь?"))
		Ui.text(P.f, 4, 0, P.w - 8, 24, tr("Восемь часов ИИ сидит над одним словом. Уходить из игры можно."), 16, C.dim)
	else
		Ui.text(P.f, x, 176, w, 22, if (me.credits or {}).night2 then tr("Второй боец оплачен: выбери ему слово") else tr("Второй боец на эту ночь: \u{E002}{n}", { n = me.goods.night2.price }), 15, C.text, "bold")
	end
	local gap = 14
	local cw = if second then (w - gap * 2) / 3 else math.min(250, (P.w - gap * 2) / 3)
	local ch = if second then P.h - 206 else P.h - 44
	local from = if second then x else (P.w - cw * 3 - gap * 2) / 2
	for i, word in me.nightPick do
		if second and word == (n :: any).word then
			continue
		end
		local b = Ui.button(P.f, from + (i - 1) * (cw + gap), if second then 202 else 34, cw, ch, "", "label", function()
			if second and not (me.credits or {}).night2 then
				State.go("shop", "night2")
				return
			end
			State.go("night", word)
			State.play("cloth")
			if not second then
				P.close()
				State.told("say", tr("ИИ села за слово «{w}»", { w = tr(word) }), "moon")
			end
		end, { name = `night-{i}` })
		local cap = b:FindFirstChild("Cap") :: Frame
		if not second then
			Portrait.prompt(cap, tr(word), me.ai, 6, 6, cw - 12, ch - 76, { dark = true })
		end
		local s = tr(word)
		Ui.text(cap, 6, ch - 72, cw - 12, 58, s, Ui.fit(s, cw - 20, 26, "mono", 12), C.ink, "mono", Ui.MIDDLE)
	end
end

return { title = "Ночная учёба", draw = draw }
