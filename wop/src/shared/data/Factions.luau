--!strict
-- Пять ИИ. Имена — только здесь. Пожаловались на них — Config.spareNames = true, и везде встанут запасные (spare).
-- Игроку имя показывает State.named(ai): запасные у русских и английских свои. name — там, где язык неизвестен (вывески, их видят все).
local Config = require("../Config")

local Factions = {
	list = { "gpd", "claw", "deep", "gem", "grok" },
	gpd = { name = "chatGPD", spare = { ru = "Болтун", en = "Chatty" }, color = "#3fd39b", dark = "#0f3b2d", core = "core_gpd", plus = "Выигранный удар на 4 % сильнее", minus = "Сбои случаются чаще" },
	claw = { name = "Clawde", spare = { ru = "Вежливый", en = "Polite" }, color = "#f0834a", dark = "#472011", core = "core_claw", plus = "Раз за матч можно заменить слово после сдачи", minus = "Джейлбрейк удаётся на 5 % реже" },
	deep = { name = "DeepSik", spare = { ru = "Глубина", en = "Depth" }, color = "#4f8dff", dark = "#10254f", core = "core_deep", plus = "Обучение на 15 % дешевле, с третьей стычки шкала растёт быстрее", minus = "В первой стычке думает и копит шкалу медленнее" },
	gem = { name = "Gemeni", spare = { ru = "Близнецы", en = "Twins" }, color = "#35d3dc", dark = "#0e3c44", core = "core_gem", plus = "Двойник смягчает первый проигрыш", minus = "Здоровья на 4 меньше" },
	grok = { name = "Grokk", spare = { ru = "Дерзкий", en = "Sassy" }, color = "#ff4d5e", dark = "#3d1017", core = "core_grok", plus = "Хорошие сбои чаще плохих", minus = "Сбоев больше у обоих" },
}
if Config.spareNames then
	for _, key in Factions.list do
		local a = (Factions :: any)[key]
		a.name = a.spare.en
	end
end
return Factions
