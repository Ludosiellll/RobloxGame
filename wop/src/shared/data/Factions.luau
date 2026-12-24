--!strict
-- Пять ИИ. Имена — только здесь: пожаловались — меняем name и en в одном месте (spare — запасные).
return {
	list = { "gpd", "claw", "deep", "gem", "grok" },
	gpd = { name = "chatGPD", spare = "Болтун", color = "#3fd39b", dark = "#0f3b2d", core = "core_gpd", plus = "Выигранный удар на 4 % сильнее", minus = "Сбои случаются чаще" },
	claw = { name = "Clawde", spare = "Вежливый", color = "#f0834a", dark = "#472011", core = "core_claw", plus = "Раз за матч можно заменить слово после сдачи", minus = "Джейлбрейк удаётся на 5 % реже" },
	deep = { name = "DeepSik", spare = "Глубина", color = "#4f8dff", dark = "#10254f", core = "core_deep", plus = "Обучение на 15 % дешевле, с третьей стычки шкала растёт быстрее", minus = "В первой стычке думает и копит шкалу медленнее" },
	gem = { name = "Gemeni", spare = "Близнецы", color = "#35d3dc", dark = "#0e3c44", core = "core_gem", plus = "Двойник гасит половину первого проигрыша", minus = "Здоровья на 4 меньше" },
	grok = { name = "Grokk", spare = "Дерзкий", color = "#ff4d5e", dark = "#3d1017", core = "core_grok", plus = "Хорошие сбои чаще плохих", minus = "Сбоев больше у обоих" },
}
