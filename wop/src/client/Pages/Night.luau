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
		-- кто-то под тканью и часы до утра
		Portrait.item(P.f, "cloth", 0, 0, lw, P.h, { turn = 0.25 })
		local ripe = n.till <= State.now()
		Ui.text(P.f, x, 4, w, 40, if ripe then tr("Доучилась") else tr("Учится до утра"), 32, C.text, "black")
		local time = Ui.text(P.f, x, 48, w, 70, "", 52, C.blue, "black")
		P.tick(function()
			local left = n.till - State.now()
			time.Text = if left > 0 then Ui.clock(left) else tr("Пора смотреть")
		end)
		if not ((me.credits or {}).night2 or (me.goods or {}).night2) or not me.nightPick or ripe then
			Ui.text(P.f, x, 122, w, 80, tr("Кто под тканью, увидишь утром. Он выйдет в бой бесплатно и добавит слову звезду."), 22, C.text, "bold", Ui.WRAP)
		end
		if ripe then
			Ui.button(P.f, x, P.h - 76, 340, 70, tr("Сдёрнуть ткань"), "main", function()
				P.close()
				State.go("wake")
			end, { name = "wake", icon = "moon", size = 28, under = true })
			return
		end
		if not me.nightPick or not ((me.credits or {}).night2 or (me.goods or {}).night2) then
			return
		end
	end
	if not me.nightPick then
		Ui.text(P.f, 0, 0, P.w, P.h, tr("ИИ попросит слово с поколения {n}", { n = 4 }), 24, C.text, "bold", Ui.MIDDLE)
		return
	end
	local second = n ~= nil
	if not second then
		P.title(tr("Какое слово выучить за ночь?"))
		Ui.text(P.f, 4, 0, P.w - 8, 30, tr("ИИ сядет над ним до утра. Уходить из игры можно."), 22, C.text, "bold")
	else
		Ui.text(P.f, x, 130, w, 58, if (me.credits or {}).night2 then tr("Второй боец оплачен: выбери ему слово") else tr("Второй боец на эту ночь: \u{E002}{n}", { n = me.goods.night2.price }), 20, C.text, "bold", { TextWrapped = true })
	end
	local gap = 14
	local cw = if second then (w - gap * 2) / 3 else math.min(250, (P.w - gap * 2) / 3)
	local ch = if second then P.h - 204 else P.h - 46
	local from = if second then x else (P.w - cw * 3 - gap * 2) / 2
	local list = {}
	for _, word in me.nightPick do
		if not (second and word == (n :: any).word) then
			table.insert(list, word)
		end
	end
	if second then
		cw = (w - gap * (#list - 1)) / math.max(1, #list)
	end
	for i, word in list do
		local b = Ui.button(P.f, from + (i - 1) * (cw + gap), if second then 198 else 40, cw, ch, "", "plain", function()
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
		end, { name = `night-{i}`, paint = ({ "blue", "yellow", "green" })[i], tilt = ({ -1, 0.7, 1.2 })[i] })
		local cap = b:FindFirstChild("Cap") :: Frame
		if not second then
			Portrait.prompt(cap, tr(word), me.ai, 6, 6, cw - 12, ch - 76, { dark = true })
		end
		local s = tr(word)
		local cost = if second and not (me.credits or {}).night2 then `\u{E002}{me.goods.night2.price}` else nil
		if cost then -- нажатие на слово откроет покупку: цена на самой кнопке
			Ui.text(cap, 6, ch - 40, cw - 12, 28, cost, 20, C.ink, "black", Ui.MIDDLE)
		end
		Ui.text(cap, 6, if second then 0 else ch - 72, cw - 12, if cost then ch - 36 elseif second then ch - 6 else 58, s, Ui.fit(s, cw - 16, 28, "mono", 20), C.ink, "mono", Ui.MIDDLE)
	end
end

return { title = "Ночная учёба", draw = draw }
