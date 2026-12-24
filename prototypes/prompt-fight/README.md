# Бой промптов — проба в браузере

Игра для Roblox — `promptfight/`. Её словарь и числа собираются отсюда: `node promptfight/tools/gen.mjs` после правок `words.js`, `lexicon.js`, `core.js`, `work.js`.

Черновик, чтобы почувствовать игру до сборки в Roblox. Правила — `core.js` (без графики), словарь — `lexicon.js`, запрос к модели — `prompt.js`, сборка бойца из простых форм — `build.js`, стол — `stage.js`, ход игры — `main.js`.

- Заказы с багами и задания дня — `work.js`
- Проверка правил: `node --test core.test.mjs work.test.mjs`
- Снимки и прогон: `THREE_DIR=<three 0.170> node shot.cjs <папка> 1200 760 "огненный дракон"`; с готовыми ответами модели — `FAKE=fake.json`
- Все существа словаря одним листом: `THREE_DIR=… node sheet.cjs лист.png`
