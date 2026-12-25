# Чужие данные в игре

Списки слов `src/shared/data/LangEn.luau`, `LangRu.luau` и `LangKind.luau` собраны `tools/lang/build.py` из открытых источников. Все разрешают коммерческое использование.

| Что взято | Откуда | Лицензия |
| --- | --- | --- |
| Какие английские слова — предметы, какие — понятия, род предмета (человек, зверь, одежда) | WordNet 3.1, Princeton University, пакет npm `wordnet-db` 3.1.14 | WordNet License: бесплатно для любых целей, сохранять текст лицензии (`licenses/wordnet.txt`) |
| Русские названия предметов и их английские имена | Wikidata, предметы с номером WordNet (свойство P8814), подписи и другие имена | CC0: без условий |
| Остальные обычные английские слова | Hunspell en_US (SCOWL), npm `dictionary-en` 4.0.0 | MIT и BSD (`licenses/hunspell-en.txt`) |
| Остальные обычные русские слова | Hunspell ru_RU, А. Лебедев, npm `dictionary-ru` 3.0.0 | BSD-3-Clause (`licenses/hunspell-ru.txt`) |
| Перевод частых предметов, видимые свойства, список неточных имён | свои: `tools/lang/own.txt`, `tools/lang/more.txt`, `tools/lang/kinds.txt`, `tools/lang/approx.txt` | наши |

Только для отбора, самих данных в игре нет:

- `wordfreq` (PyPI; код Apache-2.0, данные CC BY-SA 4.0): порог «слово не слишком редкое».
- OpenRussian (github.com/Badestrand/russian-dictionary, CC BY-SA 4.0): сверка, какое из значений Wikidata верное. Его переводов в файлах нет: CC BY-SA потребовала бы открыть наш словарь на тех же условиях.

Тексты лицензий хранить рядом с исходниками. Имя Princeton University в рекламе игры не использовать.

Пересобрать: как получить папку с источниками, написано в начале `tools/lang/build.py`; после правок `Nouns` и `Aliases` — ещё `tools/lang/clash.luau`.
