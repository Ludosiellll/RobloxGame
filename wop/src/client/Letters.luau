--!strict
-- Письма сервера игроку (Tell): тосты, награды, предложения. Новую награду дописывай сюда.
local Call = require("./Call")
local Crate = require("./Crate")
local Cup = require("./Cup")
local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Hud = require("./Hud")
local Jails = require("@game/ReplicatedStorage/Shared/data/Jails")
local Marks = require("@game/ReplicatedStorage/Shared/data/Marks")
local Mess = require("./Mess")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Rooms = require("@game/ReplicatedStorage/Shared/data/Rooms")
local Round = require("./Round")
local State = require("./State")
local Ui = require("./Ui")
local Weeks = require("@game/ReplicatedStorage/Shared/data/Weeks")

local tr = State.tr
local Letters = {}
Letters.refresh = function() end -- ставит Main: пересчитать экран сейчас
Letters.later = function() end -- и в конце кадра
local cage: any = nil -- клетка занята: спросим, как только игрок вернётся на базу
local tale: number? = nil -- страница истории после босса

-- Какую страницу пора открыть на базе. nil — никакую.
function Letters.page(): (string?, any)
	if tale then
		tale = nil
		return "ladder", "page"
	elseif cage then
		local x = cage
		cage = nil
		return "cage", x
	end
	return nil, nil
end

local WHY: { [string]: string } = { bank = "из копилки", chore = "за помощь", daily = "подарок дня", code = "код принят", season = "ступень сезона" }

function Letters.take(kind: string, a: any, b: any, ...: any)
	if kind == "toast" then
		if a == Round.NEWS and State.me.gen < Round.GEN then
			return -- идёт обучение
		elseif a == Round.BOOKED and State.own() then
			return -- в бою это говорит полоса раунда
		end
		Hud.toast(tr(a, b))
		State.play("chime", 0.9, 0.5)
	elseif kind == "reward" and type(a) == "table" then
		if a.kind == "box" then
			Crate.deliver(a.slot, a.item)
			if Hud.page == "buy" then
				Hud.back()
			end
		elseif a.kind == "floor" then
			State.play("learn")
			Hud.drop()
			Letters.refresh()
			Hud.toast(tr("Этаж {n} готов", { n = a.floor }), "floor")
		elseif a.kind == "room" then
			State.play("learn")
			Hud.drop()
			Letters.refresh()
			Hud.toast(tr("Построено: {name}", { name = tr(Rooms.by[a.key].name) }), "up")
		elseif a.kind == "gift" and a.from then
			Hud.toast(tr("{n} дарит всем двойные токены", { n = a.from }), "gift")
			State.play("chime")
		elseif a.kind == "wake" then
			Mess.reveal(a.word)
		elseif a.kind == "away" then
			Hud.toast(tr("Пока тебя не было, база накопила {n}", { n = Ui.num(a.tokens) }), "bag")
		elseif a.kind == "gen" then
			State.play("learn")
			Hud.toast(tr("ИИ доучилась до поколения {n}", { n = a.gen }), "learn")
		elseif a.kind == "model" then
			State.play("learn")
			Hud.toast(tr("Новая модель. Токенов теперь на {n} % больше", { n = a.models * 10 }), "up")
		elseif a.kind == "shop" then
			State.play("chime")
			Hud.toast(tr("Спасибо! {name} уже у тебя", { name = tr(Goods.by[a.key].name) }), "check")
		elseif a.kind == "star" then
			Hud.toast(tr("Слово «{w}»: звёзд {n} из 5", { w = Hud.word(a.word), n = a.stars }), "star")
		elseif a.kind == "jail" then
			State.play("chime")
			local j = Jails.by[a.key]
			Hud.toast(tr("Фраза «{w}» теперь у тебя", { w = if State.lang == "ru" then j.ru else j.en }), "shadow")
		elseif a.kind == "tour" then
			Cup.won(a)
			if Hud.page ~= "tour" and a.cups > 0 then -- на странице турнира награда уже видна
				Hud.toast(tr("Турнир: +{n} к кубкам", { n = a.cups }), "cup")
			end
		elseif a.kind == "party" then
			State.play("chime")
			Hud.toast(tr(if a.place == "best" then "Лучший боец раунда: +{n} токенов" elseif a.place == "moment" then "Лучший момент раунда: +{n} токенов" else "Самый смешной боец: +{n} токенов", { n = a.tokens }), "token")
		elseif a.kind == "mark" then
			State.play("learn")
			Letters.refresh()
			Hud.toast(tr("Большая веха: {name}", { name = tr(Marks.by[a.key].name) }), "crown")
		elseif a.kind == "poster" then
			State.play("chime")
			Hud.toast(tr("Плакат «{w}» уже у толпы", { w = a.text }), "star")
		elseif a.kind == "week" then
			Hud.toast(tr("Новые слова недели: {name}", { name = tr(Weeks.at(a.n).name) }), "star")
		elseif a.kind == "weekword" then
			State.play("chime")
			Hud.toast(tr("Слово недели «{w}»: звёзд {n} из 5", { w = if State.lang == "ru" then a.ru else a.en, n = a.stars }), "star")
		elseif a.kind == "weekly" then
			State.play("chime")
			Hud.toast(tr("Все слова недели собраны: +{n} теневых монет", { n = a.shadow }), "shadow")
		elseif a.kind == "invited" then
			State.play("chime")
			Hud.toast(if a.nick then tr("Облик «Напарники» теперь у тебя и у {n}", { n = a.nick }) else tr("Облик «Напарники» теперь у тебя и у друга"), "friend")
		elseif a.kind == "invite" then
			State.play("chime")
			Hud.toast(tr(if a.n == 1 then "Друг сыграл первый бой: облик «Напарники» у вас обоих" elseif a.key then "Друзей приведено: {n}. Новый титул в обликах" else "Друзей приведено: {n}. Плюс {s} теневых монет", { n = a.n, s = a.shadow }), "friend")
		elseif a.kind == "season" and not a.tokens then
			State.play("chime")
			Hud.toast(tr("Ступень сезона: награда уже у тебя"), "cup")
		elseif a.kind ~= "lesson" then -- fight, bank, daily, code, chore, goal и свои у боёв
			a.why = if a.kind == "goal" then a.text else a.why or WHY[a.kind]
			tale = a.page or tale
			Hud.reward(a)
			if a.record then
				Hud.toast(tr("Новый рекорд: {n} подряд", { n = a.best }), "cup")
			end
		end
	end
	State.told(kind, a, b, ...)
end

function Letters.start(refresh: () -> (), later: () -> ())
	Letters.refresh, Letters.later = refresh, later
	Net.get("Tell").OnClientEvent:Connect(Letters.take)
	State.tell("say", Hud.toast)
	State.tell("offer", function(o: any)
		if o.kind == "night" then
			State.night = o
			State.version += 1
			Letters.later()
		elseif o.kind == "cage" then
			cage = o
			Letters.later()
		elseif o.kind == "challenge" or o.kind == "live" then
			Call.show(o)
		end
	end)
end

return Letters
